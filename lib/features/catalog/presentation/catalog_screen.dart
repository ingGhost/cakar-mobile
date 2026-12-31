import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_icons.dart';
import '../../../design_system/finance_surfaces.dart';
import '../../../design_system/collection_loading.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../../transactions/presentation/transaction_view_model.dart';
import '../data/catalog_repository.dart';
import 'catalog_view_model.dart';

extension CatalogLabel on CatalogKind {
  String label(AppLocalizations s) => switch (this) {
    CatalogKind.expense => s.catalogExpense,
    CatalogKind.income => s.catalogIncome,
    CatalogKind.merchant => s.catalogPlace,
  };
  String get symbol => switch (this) {
    CatalogKind.expense => 'arrow-up-right',
    CatalogKind.income => 'arrow-down-left',
    CatalogKind.merchant => 'store',
  };
}

/// Without a fixed kind the page manages the catalog. A draft passes its
/// own kind so it cannot select archived or incompatible categories.
class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({this.pick, super.key});
  final CatalogKind? pick;
  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  late CatalogKind kind = widget.pick ?? CatalogKind.expense;
  final search = TextEditingController();
  String query = '';
  bool archived = false;
  Timer? delay;

  @override
  void dispose() {
    delay?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> edit({CatalogItem? item, String? action}) async {
    final result = await showDialog<CatalogItem>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _Editor(
        kind: kind,
        item: item,
        action: action,
        initialName: search.text.trim(),
      ),
    );
    if (result == null || !mounted) return;
    ref.invalidate(catalogPageProvider);
    ref.invalidate(suggestionsProvider);
    if (widget.pick != null) {
      Navigator.of(context).pop(result);
    } else if (item == null) {
      delay?.cancel();
      search.clear();
      setState(() => query = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final picking = widget.pick != null;
    final filter = (kind: kind, query: query, archived: archived);
    final identity = ref.watch(identityViewModelProvider);
    if (identity.asData?.value.stage != IdentityStage.profile) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(picking ? kind.label(s) : s.catalogTitle),
        actions: [
          IconButton(
            onPressed: () => edit(),
            tooltip: s.catalogAdd,
            icon: Icon(CakarIcons.resolve('plus')),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (!picking)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final option in CatalogKind.values)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          avatar: Icon(CakarIcons.resolve(option.symbol)),
                          label: Text(option.label(s)),
                          selected: kind == option,
                          onSelected: (_) {
                            delay?.cancel();
                            search.clear();
                            setState(() {
                              kind = option;
                              archived = false;
                              query = '';
                            });
                          },
                        ),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                controller: search,
                maxLength: 200,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: s.catalogSearch,
                  counterText: '',
                  prefixIcon: Icon(CakarIcons.resolve('search')),
                ),
                onChanged: (text) {
                  delay?.cancel();
                  delay = Timer(
                    const Duration(milliseconds: 300),
                    () => setState(() => query = text.trim()),
                  );
                },
              ),
            ),
            if (!picking && kind != CatalogKind.merchant)
              SwitchListTile(
                title: Text(s.catalogArchived),
                value: archived,
                onChanged: (v) => setState(() => archived = v),
              ),
            if (picking && kind == CatalogKind.merchant)
              TextButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: Icon(CakarIcons.resolve('x')),
                label: Text(s.catalogSkip),
              ),
            Expanded(
              child: _Results(
                key: ValueKey(filter),
                filter: filter,
                picking: picking,
                edit: edit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

typedef _Edit = Future<void> Function({CatalogItem? item, String? action});

class _Results extends ConsumerStatefulWidget {
  const _Results({
    required super.key,
    required this.filter,
    required this.picking,
    required this.edit,
  });
  final CatalogFilter filter;
  final bool picking;
  final _Edit edit;
  @override
  ConsumerState<_Results> createState() => _ResultsState();
}

class _ResultsState extends ConsumerState<_Results> {
  int page = 1;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final rows = <String, CatalogItem>{};
    bool more = false;
    Widget? footer;
    for (int i = 1; i <= page; i++) {
      final provider = catalogPageProvider((filter: widget.filter, page: i));
      final value = ref.watch(provider);
      if (value.hasError) {
        footer = Center(
          child: TextButton.icon(
            onPressed: () => ref.invalidate(provider),
            icon: Icon(CakarIcons.resolve('refresh-cw')),
            label: Text('${s.catalogFailed} ${s.retryIdentity}'),
          ),
        );
        if (i == 1) return footer;
        break;
      }
      if (!value.hasValue) {
        if (i == 1) return CollectionLoading(label: s.catalogLoading);
        footer = Center(
          child: CircularProgressIndicator(semanticsLabel: s.catalogLoading),
        );
        break;
      }
      for (final item in value.requireValue.items) {
        rows[item.id] = item;
      }
      more = value.requireValue.hasMore;
      if (!more) break;
    }
    final filter = widget.filter;
    final suggest =
        widget.picking &&
        filter.kind != CatalogKind.merchant &&
        filter.query.isEmpty;
    final frequent = <String, CatalogItem>{};
    if (suggest) {
      final suggestions = ref
          .watch(suggestionsProvider(filter.kind))
          .asData
          ?.value;
      for (final item in suggestions?.categories ?? const <CatalogItem>[]) {
        if (item.archived || item.kind != filter.kind) continue;
        frequent[item.id] = rows[item.id] ?? item;
        if (frequent.length == 3) break;
      }
      for (final id in frequent.keys) {
        rows.remove(id);
      }
    }
    final items = [...frequent.values, ...rows.values];
    return RefreshIndicator(
      onRefresh: () async {
        setState(() => page = 1);
        ref.invalidate(catalogPageProvider);
        if (suggest) ref.invalidate(suggestionsProvider(filter.kind));
        try {
          await ref.read(
            catalogPageProvider((filter: widget.filter, page: 1)).future,
          );
        } catch (_) {
          /* Inline retry retains the filter. */
        }
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: items.length + 1,
        itemBuilder: (context, index) {
          if (index == items.length) {
            if (footer != null) return footer;
            if (more) {
              final current = page;
              return TextButton.icon(
                onPressed: () {
                  if (current == page) setState(() => page++);
                },
                icon: Icon(CakarIcons.resolve('plus')),
                label: Text(s.catalogMore),
              );
            }
            if (items.isEmpty) {
              return Center(
                child: Text(
                  widget.filter.query.isEmpty
                      ? s.catalogEmpty
                      : s.catalogNoResults,
                ),
              );
            }
            return const SizedBox.shrink();
          }
          final item = items[index];
          final action = item.archived ? 'restore' : 'archive';
          final tile = Material(
            color: Theme.of(context).colorScheme.surface,
            child: Column(
              children: [
                if (index != 0 && index != frequent.length)
                  const Divider(indent: 16, endIndent: 16),
                ListTile(
                  key: ValueKey(item.id),
                  leading: CakarIconTile(
                    CakarIcons.resolve(
                      item.icon,
                      fallback: CakarIconFallback.category,
                    ),
                  ),
                  title: Text(item.name),
                  subtitle: item.archived ? Text(s.walletArchived) : null,
                  onTap: () => widget.picking
                      ? Navigator.pop(context, item)
                      : widget.edit(item: item),
                  trailing: widget.picking
                      ? Icon(CakarIcons.resolve('arrow-up-right'))
                      : IconButton(
                          tooltip: item.archived
                              ? s.catalogRestore
                              : s.catalogArchive,
                          icon: Icon(
                            CakarIcons.resolve(
                              item.archived ? 'archive-restore' : 'archive',
                            ),
                          ),
                          onPressed: () =>
                              widget.edit(item: item, action: action),
                        ),
                ),
              ],
            ),
          );
          if (frequent.isEmpty || (index != 0 && index != frequent.length)) {
            return tile;
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Semantics(
                  header: true,
                  child: Text(
                    index == 0 ? s.catalogFrequent : s.catalogOther,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ),
              tile,
            ],
          );
        },
      ),
    );
  }
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor({
    required this.kind,
    required this.item,
    required this.action,
    required this.initialName,
  });
  final CatalogKind kind;
  final CatalogItem? item;
  final String? action;
  final String initialName;
  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  late final name = TextEditingController(
    text: widget.item?.name ?? widget.initialName,
  );
  late String? icon = widget.item?.icon;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    final s = AppLocalizations.of(context)!;
    final editing = widget.action == null;
    final category = widget.kind != CatalogKind.merchant;
    if (editing &&
        (name.text.trim().isEmpty ||
            (category && !CakarIcons.byKey.containsKey(icon)))) {
      setState(() => error = s.walletRequired);
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final repository = await ref.read(catalogRepositoryProvider.future);
      if (!mounted) return;
      final saved = await repository.save(
        widget.kind,
        item: widget.item,
        name: editing ? name.text.trim() : null,
        icon: editing && category ? icon : null,
        action: widget.action,
      );
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        saving = false;
        error = e is DioException && e.response?.statusCode == 409
            ? s.catalogConflict
            : s.catalogSaveError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    ref.watch(catalogRepositoryProvider);
    final title = switch (widget.action) {
      'restore' => s.catalogRestore,
      'archive' => s.catalogArchive,
      _ => widget.item == null ? s.catalogAdd : s.catalogEdit,
    };
    final icons = CakarIcons.byKey.keys.toList(growable: false);
    return PopScope(
      canPop: !saving,
      child: AlertDialog(
        scrollable: true,
        title: Text('$title · ${widget.kind.label(s)}'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.action != null)
                Text(widget.item!.name)
              else ...[
                TextField(
                  controller: name,
                  maxLength: 200,
                  enabled: !saving,
                  decoration: InputDecoration(labelText: s.catalogName),
                ),
                if (widget.kind != CatalogKind.merchant) ...[
                  Text(s.catalogIcon),
                  SizedBox(
                    height: 164,
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 64,
                          ),
                      itemCount: icons.length,
                      itemBuilder: (_, i) => IconButton(
                        tooltip: icons[i],
                        isSelected: icon == icons[i],
                        style: icon == icons[i]
                            ? IconButton.styleFrom(
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                              )
                            : null,
                        icon: Icon(CakarIcons.resolve(icons[i])),
                        onPressed: saving
                            ? null
                            : () => setState(() => icon = icons[i]),
                      ),
                    ),
                  ),
                ],
              ],
              if (error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            child: Text(s.cancelDeletion),
          ),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(widget.action == null ? s.walletSave : title),
          ),
        ],
      ),
    );
  }
}
