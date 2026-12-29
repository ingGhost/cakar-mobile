import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../design_system/cakar_card.dart';
import '../../../design_system/cakar_icons.dart';
import '../../../design_system/cakar_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../data/receipt_picker.dart';
import '../data/transaction_repository.dart';
import 'transaction_view_model.dart';

class PhotoChoice extends ConsumerStatefulWidget {
  const PhotoChoice({
    required this.bytes,
    required this.select,
    this.savedPreview,
    this.removeSaved,
    super.key,
  });
  final Uint8List? bytes;
  final ValueChanged<Uint8List?> select;
  final Widget? savedPreview;
  final VoidCallback? removeSaved;
  @override
  ConsumerState<PhotoChoice> createState() => _PhotoChoiceState();
}

class _PhotoChoiceState extends ConsumerState<PhotoChoice> {
  bool picking = false, failed = false;
  bool retried = false;

  Future<void> pick(bool camera) async {
    if (picking) return;
    setState(() {
      picking = true;
      failed = false;
      retried = true;
    });
    try {
      final picker = ref.read(receiptPickerProvider);
      await ref
          .read(interruptedReceiptProvider.future)
          .then<void>((_) {}, onError: (Object _, StackTrace _) {});
      if (!mounted) return;
      final bytes = await picker.pick(camera: camera);
      if (mounted && bytes != null) widget.select(bytes);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> replace() async {
    final s = AppLocalizations.of(context)!;
    final camera = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(CakarIcons.resolve('camera')),
              title: Text(s.receiptCamera),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              leading: Icon(CakarIcons.resolve('image')),
              title: Text(s.receiptGallery),
              onTap: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );
    if (mounted && camera != null) await pick(camera);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final preview = widget.bytes != null
        ? ReceiptThumbnail(widget.bytes!)
        : widget.savedPreview;
    final theme = Theme.of(context);
    final interrupted = ref.watch(interruptedReceiptProvider).asData?.value;
    return CakarCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.receiptTitle, style: theme.textTheme.titleSmall),
          if (preview != null) ...[const SizedBox(height: 12), preview],
          Wrap(
            spacing: 8,
            children: [
              if (preview == null)
                for (final camera in [true, false])
                  TextButton.icon(
                    onPressed: picking ? null : () => pick(camera),
                    icon: Icon(CakarIcons.resolve(camera ? 'camera' : 'image')),
                    label: Text(camera ? s.receiptCamera : s.receiptGallery),
                  )
              else ...[
                TextButton.icon(
                  onPressed: picking ? null : replace,
                  icon: Icon(CakarIcons.resolve('image')),
                  label: Text(s.receiptReplace),
                ),
                TextButton.icon(
                  onPressed: picking
                      ? null
                      : widget.bytes == null
                      ? widget.removeSaved
                      : () => widget.select(null),
                  icon: Icon(CakarIcons.resolve('trash-2')),
                  label: Text(s.receiptDelete),
                ),
              ],
            ],
          ),
          if (picking) const LinearProgressIndicator(),
          if (!retried && interrupted == true)
            Semantics(liveRegion: true, child: Text(s.receiptPickInterrupted)),
          if (failed)
            Semantics(
              liveRegion: true,
              child: Text(
                s.receiptInvalid,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}

class ReceiptThumbnail extends StatelessWidget {
  const ReceiptThumbnail(this.bytes, {super.key});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Tooltip(
      message: s.receiptView,
      excludeFromSemantics: true,
      child: Semantics(
        label: s.receiptView,
        child: Material(
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(CakarGeometry.cardRadius),
          color: theme.colorScheme.surfaceContainerHighest,
          child: InkWell(
            onTap: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(s.receiptView),
                content: _Preview(bytes),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      MaterialLocalizations.of(context).closeButtonLabel,
                    ),
                  ),
                ],
              ),
            ),
            child: SizedBox(
              width: 112,
              height: 88,
              child: ExcludeSemantics(child: _Preview(bytes, thumbnail: true)),
            ),
          ),
        ),
      ),
    );
  }
}

class _Preview extends StatefulWidget {
  const _Preview(this.bytes, {this.thumbnail = false});
  final Uint8List bytes;
  final bool thumbnail;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  ImageProvider<Object> _image(_Preview preview) => ResizeImage(
    MemoryImage(preview.bytes),
    width: preview.thumbnail ? 336 : 1280,
    height: preview.thumbnail ? 264 : 1600,
    policy: ResizeImagePolicy.fit,
  );
  @override
  void didUpdateWidget(_Preview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bytes != widget.bytes ||
        oldWidget.thumbnail != widget.thumbnail) {
      _image(oldWidget).evict();
    }
  }

  @override
  void dispose() {
    _image(widget).evict();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final image = Image(
      image: _image(widget),
      fit: widget.thumbnail ? BoxFit.cover : BoxFit.contain,
      semanticLabel: s.receiptView,
      errorBuilder: (_, _, _) => widget.thumbnail
          ? Icon(CakarIcons.resolve('image'))
          : Text(s.receiptUnavailable),
    );
    if (widget.thumbnail) return image;
    return SizedBox(
      height: 240,
      child: InteractiveViewer(maxScale: 6, child: image),
    );
  }
}

final receiptPhotoProvider = FutureProvider.autoDispose
    .family<Uint8List, Entry>((ref, row) async {
      final repo = await ref.watch(transactionRepositoryProvider.future);
      return repo.photo(row);
    }, retry: (_, _) => null);

class ReceiptEditor extends ConsumerStatefulWidget {
  const ReceiptEditor(this.entry, {this.upload, super.key});
  final Entry entry;
  final Uint8List? upload;
  @override
  ConsumerState<ReceiptEditor> createState() => _ReceiptEditorState();
}

class _ReceiptEditorState extends ConsumerState<ReceiptEditor> {
  late Uint8List? draft = widget.upload;
  String key = const Uuid().v4();
  final deleteKey = const Uuid().v4();
  String? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.upload != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            ref.read(identityViewModelProvider).asData?.value.stage ==
                IdentityStage.profile) {
          save(false);
        }
      });
    }
  }

  Future<void> save(bool remove) async {
    if (busy) return;
    final s = AppLocalizations.of(context)!;
    if (remove) {
      final agreed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(s.receiptConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(s.cancelDeletion),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(s.receiptDelete),
            ),
          ],
        ),
      );
      if (!mounted || agreed != true) return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo = await ref.read(transactionRepositoryProvider.future);
      if (!mounted) return;
      if (remove) {
        await repo.removePhoto(widget.entry, deleteKey);
      } else {
        await repo.attach(widget.entry, draft!, key);
      }
      if (!mounted) return;
      ref.invalidate(historyProvider);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final status = e is DioException ? e.response?.statusCode : null;
      setState(
        () => error = switch (status) {
          409 => s.trxChanged,
          413 || 422 => s.receiptInvalid,
          _ => remove ? s.receiptRemoveFailed : s.receiptFailure,
        },
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    if (ref.watch(identityViewModelProvider).asData?.value.stage !=
        IdentityStage.profile) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    ref.watch(transactionRepositoryProvider);
    final prior = widget.entry.receipt != null;
    final provider = receiptPhotoProvider(widget.entry);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(s.receiptTitle)),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: busy,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.upload != null) Text(s.trxSaved),
                PhotoChoice(
                  bytes: draft,
                  savedPreview: prior && draft == null
                      ? ref
                            .watch(provider)
                            .when(
                              data: ReceiptThumbnail.new,
                              loading: () => const LinearProgressIndicator(),
                              error: (_, _) => TextButton.icon(
                                onPressed: () => ref.invalidate(provider),
                                icon: Icon(CakarIcons.resolve('refresh-cw')),
                                label: Text(s.receiptUnavailable),
                              ),
                            )
                      : null,
                  removeSaved: prior ? () => save(true) : null,
                  select: (bytes) => setState(() {
                    draft = bytes;
                    key = const Uuid().v4();
                    error = null;
                  }),
                ),
                const SizedBox(height: 12),
                if (busy) const LinearProgressIndicator(),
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
                if (draft != null)
                  FilledButton.icon(
                    onPressed: busy ? null : () => save(false),
                    icon: Icon(CakarIcons.resolve('paperclip')),
                    label: Text(
                      error == s.receiptFailure
                          ? s.retryIdentity
                          : s.receiptUpload,
                    ),
                  ),
                TextButton(
                  onPressed: busy ? null : () => Navigator.pop(context),
                  child: Text(s.receiptDone),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
