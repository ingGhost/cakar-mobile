import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../design_system/cakar_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../identity/presentation/identity_view_model.dart';
import '../data/receipt_picker.dart';
import '../data/transaction_repository.dart';
import 'transaction_view_model.dart';

class PhotoChoice extends ConsumerStatefulWidget {
  const PhotoChoice({required this.bytes, required this.select, super.key});
  final Uint8List? bytes;
  final ValueChanged<Uint8List?> select;
  @override
  ConsumerState<PhotoChoice> createState() => _PhotoChoiceState();
}

class _PhotoChoiceState extends ConsumerState<PhotoChoice> {
  bool picking = false, failed = false;

  Future<void> pick(bool camera) async {
    if (picking) return;
    setState(() {
      picking = true;
      failed = false;
    });
    try {
      final bytes = await ref.read(receiptPickerProvider).pick(camera: camera);
      if (mounted && bytes != null) widget.select(bytes);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return Column(
      children: [
        Text(s.receiptTitle),
        if (widget.bytes != null) _Preview(widget.bytes!),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (final camera in [true, false])
              TextButton.icon(
                onPressed: picking ? null : () => pick(camera),
                icon: Icon(CakarIcons.resolve(camera ? 'camera' : 'image')),
                label: Text(camera ? s.receiptCamera : s.receiptGallery),
              ),
            if (widget.bytes != null)
              TextButton.icon(
                onPressed: () => widget.select(null),
                icon: Icon(CakarIcons.resolve('x')),
                label: Text(s.receiptDelete),
              ),
          ],
        ),
        if (failed) Semantics(liveRegion: true, child: Text(s.receiptInvalid)),
      ],
    );
  }
}

class _Preview extends StatefulWidget {
  const _Preview(this.bytes);
  final Uint8List bytes;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  ImageProvider<Object> get image => ResizeImage(
    MemoryImage(widget.bytes),
    width: 1280,
    height: 1600,
    policy: ResizeImagePolicy.fit,
  );
  @override
  void didUpdateWidget(_Preview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bytes != widget.bytes) {
      ResizeImage(
        MemoryImage(oldWidget.bytes),
        width: 1280,
        height: 1600,
        policy: ResizeImagePolicy.fit,
      ).evict();
    }
  }

  @override
  void dispose() {
    image.evict();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return SizedBox(
      height: 240,
      child: InteractiveViewer(
        maxScale: 6,
        child: Image(
          image: image,
          fit: BoxFit.contain,
          semanticLabel: s.receiptView,
          errorBuilder: (_, _, _) => Text(s.receiptInvalid),
        ),
      ),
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
                if (prior && draft == null)
                  ref
                      .watch(provider)
                      .when(
                        data: (bytes) => _Preview(bytes),
                        loading: () => const LinearProgressIndicator(),
                        error: (_, _) => TextButton.icon(
                          onPressed: () => ref.invalidate(provider),
                          icon: Icon(CakarIcons.resolve('refresh-cw')),
                          label: Text(s.receiptUnavailable),
                        ),
                      ),
                PhotoChoice(
                  bytes: draft,
                  select: (bytes) => setState(() {
                    draft = bytes;
                    key = const Uuid().v4();
                    error = null;
                  }),
                ),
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
                          : prior
                          ? s.receiptReplace
                          : s.receiptUpload,
                    ),
                  )
                else if (prior)
                  TextButton.icon(
                    onPressed: busy ? null : () => save(true),
                    icon: Icon(CakarIcons.resolve('trash-2')),
                    label: Text(s.receiptDelete),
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
