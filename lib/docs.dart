// Folders, PDFs, images and links attached to any card. Works on Firebase's
// free plan: uploaded files are split into pieces stored in Firestore.
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as im;
import 'package:web/web.dart' as web;

import 'admin.dart' show confirm;
import 'data.dart';
import 'store.dart';
import 'ui.dart';

FirebaseFirestore get _db => FirebaseFirestore.instance;
const _chunk = 700000;
const _maxPdf = 25 * 1048576;

String _fmtSize(int b) => b >= 1048576 ? (b / 1048576).toStringAsFixed(1) + ' MB' : (b / 1024).toStringAsFixed(0) + ' KB';

Future<int> _writeChunks(String fileId, String b64, void Function(double) progress) async {
  final n = math.max(1, (b64.length / _chunk).ceil());
  for (var i = 0; i < n; i++) {
    final end = math.min(b64.length, (i + 1) * _chunk);
    await _db.collection('fileChunks').doc(fileId + '_' + i.toString()).set({
      'fileId': fileId,
      'i': i,
      'data': b64.substring(i * _chunk, end),
    });
    progress((i + 1) / n);
  }
  return n;
}

Future<Uint8List> loadBytes(FileEntry f) async {
  final b = StringBuffer();
  for (var i = 0; i < f.chunks; i++) {
    final d = await _db.collection('fileChunks').doc(f.id + '_' + i.toString()).get();
    b.write(str(d.data() ?? const <String, dynamic>{}, 'data', ''));
  }
  return base64Decode(b.toString());
}

final Map<String, Future<String>> _thumbs = {};

Future<String> loadThumb(String id) => _thumbs.putIfAbsent(id, () async {
      final d = await _db.collection('fileChunks').doc(id + '_thumb').get();
      return str(d.data() ?? const <String, dynamic>{}, 'data', '');
    });

void _showBytes(Uint8List bytes, String mime, String name, web.Window? w) {
  final blob = web.Blob(<JSAny>[bytes.toJS].toJS, web.BlobPropertyBag(type: mime));
  final url = web.URL.createObjectURL(blob);
  if (w != null) {
    w.location.href = url;
  } else {
    final a = web.HTMLAnchorElement()
      ..href = url
      ..download = name;
    web.document.body?.appendChild(a);
    a.click();
    a.remove();
  }
}

Future<void> openDocuments(BuildContext context, {required String owner, required String title, required bool admin}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.all(20),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(width: 1000, height: 720, child: DocsBrowser(owner: owner, title: title, admin: admin)),
    ),
  );
}

class DocsBrowser extends StatefulWidget {
  final String owner, title;
  final bool admin, embedded;
  const DocsBrowser({super.key, required this.owner, required this.title, required this.admin, this.embedded = false});
  @override
  State<DocsBrowser> createState() => _DocsBrowserState();
}

class _DocsBrowserState extends State<DocsBrowser> {
  final List<FileEntry> path = [];
  String busy = '';
  double prog = 0;
  Stream<QS>? stream;

  @override
  void initState() {
    super.initState();
    if (fbReady) stream = _db.collection('files').where('owner', isEqualTo: widget.owner).snapshots();
  }

  String get parent => path.isEmpty ? '' : path.last.id;

  void _status(String s, [double p = 0]) {
    if (mounted) {
      setState(() {
        busy = s;
        prog = p;
      });
    }
  }

  Future<void> _guard(Future<void> Function() job) async {
    try {
      await job();
    } catch (e) {
      if (mounted) snack(context, 'Something went wrong: ' + e.toString());
    } finally {
      _status('');
    }
  }

  Map<String, dynamic> _base(String kind, String title) => {
        'owner': widget.owner,
        'parent': parent,
        'kind': kind,
        'title': title,
        'createdAt': FieldValue.serverTimestamp(),
      };

  Future<String?> _ask(String title, {String initial = '', String label = 'Name'}) async {
    final c = TextEditingController(text: initial);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: TextField(controller: c, autofocus: true, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder())),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    final v = c.text.trim();
    return ok == true && v.isNotEmpty ? v : null;
  }

  Future<void> newFolder() async {
    final t = await _ask(path.isEmpty ? 'New folder' : 'New subfolder in ' + path.last.title, label: 'Folder name');
    if (t == null) return;
    await _guard(() async {
      await _db.collection('files').add(_base('folder', t));
    });
  }

  Future<void> rename(FileEntry f) async {
    final t = await _ask('Rename', initial: f.title, label: 'Name');
    if (t == null) return;
    await _guard(() => _db.collection('files').doc(f.id).update({'title': t}));
  }

  Future<void> editLink(FileEntry? f) async {
    final t = TextEditingController(text: f?.title ?? '');
    final u = TextEditingController(text: f?.url ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(f == null ? 'Add link' : 'Edit link'),
        content: SizedBox(
          width: 460,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: t, decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: u, decoration: const InputDecoration(labelText: 'Link (Google Drive, GitHub or any web address)', border: OutlineInputBorder())),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok != true) return;
    final url = u.text.trim();
    final title = t.text.trim().isEmpty ? url : t.text.trim();
    if (!url.startsWith('http')) {
      if (mounted) snack(context, 'Enter a full link starting with http.');
      return;
    }
    await _guard(() async {
      if (f == null) {
        await _db.collection('files').add({..._base('link', title), 'url': url});
      } else {
        await _db.collection('files').doc(f.id).update({'title': title, 'url': url});
      }
    });
  }

  Future<void> uploadPdf() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf'], withData: true, allowMultiple: true);
    if (r == null) return;
    await _guard(() async {
      for (final f in r.files) {
        final bytes = f.bytes;
        if (bytes == null) continue;
        if (bytes.length > _maxPdf) {
          if (mounted) snack(context, f.name + ' is larger than 25 MB, so it was skipped.');
          continue;
        }
        final ref = _db.collection('files').doc();
        _status('Uploading ' + f.name, 0);
        final n = await _writeChunks(ref.id, base64Encode(bytes), (p) => _status('Uploading ' + f.name, p));
        final title = f.name.toLowerCase().endsWith('.pdf') ? f.name.substring(0, f.name.length - 4) : f.name;
        await ref.set({..._base('pdf', title), 'chunks': n, 'size': bytes.length, 'mime': 'application/pdf'});
      }
    });
  }

  Future<void> uploadImages() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image, withData: true, allowMultiple: true);
    if (r == null) return;
    await _guard(() async {
      for (final f in r.files) {
        final bytes = f.bytes;
        if (bytes == null) continue;
        _status('Preparing ' + f.name, 0);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        final img = im.decodeImage(bytes);
        if (img == null) {
          if (mounted) snack(context, f.name + ' is not a supported image.');
          continue;
        }
        final full = im.encodeJpg(img.width > 1800 ? im.copyResize(img, width: 1800) : img, quality: 85);
        final thumb = im.encodeJpg(im.copyResize(img, width: math.min(img.width, 420)), quality: 70);
        final ref = _db.collection('files').doc();
        await _db.collection('fileChunks').doc(ref.id + '_thumb').set({'fileId': ref.id, 'data': 'data:image/jpeg;base64,' + base64Encode(thumb)});
        final n = await _writeChunks(ref.id, base64Encode(full), (p) => _status('Uploading ' + f.name, p));
        final dot = f.name.lastIndexOf('.');
        await ref.set({..._base('image', dot > 0 ? f.name.substring(0, dot) : f.name), 'chunks': n, 'size': full.length, 'mime': 'image/jpeg'});
      }
    });
  }

  Future<void> remove(FileEntry f, List<FileEntry> all) async {
    final victims = <FileEntry>[f];
    if (f.isFolder) {
      var frontier = <String>[f.id];
      while (frontier.isNotEmpty) {
        final kids = all.where((x) => frontier.contains(x.parent)).toList();
        victims.addAll(kids);
        frontier = kids.where((x) => x.isFolder).map((x) => x.id).toList();
      }
    }
    final msg = f.isFolder
        ? 'Delete the folder "' + f.title + '" and everything inside it (' + (victims.length - 1).toString() + ' items)? This cannot be undone.'
        : 'Delete "' + f.title + '"? This cannot be undone.';
    if (!await confirm(context, msg)) return;
    await _guard(() async {
      for (final v in victims) {
        _status('Deleting ' + v.title);
        for (var i = 0; i < v.chunks; i++) {
          await _db.collection('fileChunks').doc(v.id + '_' + i.toString()).delete();
        }
        if (v.kind == 'image') await _db.collection('fileChunks').doc(v.id + '_thumb').delete();
        await _db.collection('files').doc(v.id).delete();
      }
    });
  }

  Future<void> open(FileEntry f) async {
    if (f.isFolder) {
      setState(() => path.add(f));
      return;
    }
    if (f.kind == 'link') {
      await openUrl(f.url);
      return;
    }
    if (f.kind == 'image') {
      await _preview(f);
      return;
    }
    final w = web.window.open('', '_blank');
    _status('Opening ' + f.title, 0);
    try {
      final bytes = await loadBytes(f);
      _showBytes(bytes, f.mime.isEmpty ? 'application/pdf' : f.mime, f.title + '.pdf', w);
    } catch (e) {
      w?.close();
      if (mounted) snack(context, 'Could not open the file: ' + e.toString());
    } finally {
      _status('');
    }
  }

  Future<void> _preview(FileEntry f) {
    final future = loadBytes(f);
    return showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        clipBehavior: Clip.antiAlias,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            title: Text(f.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                tooltip: 'Download',
                icon: const Icon(Icons.download),
                onPressed: () async => _showBytes(await future, 'image/jpeg', f.title + '.jpg', null),
              ),
              IconButton(tooltip: 'Close', icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
            ]),
          ),
          Flexible(
            child: FutureBuilder<Uint8List>(
              future: future,
              builder: (c, s) => s.hasData
                  ? InteractiveViewer(maxScale: 5, child: Image.memory(s.data!, fit: BoxFit.contain))
                  : const Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator()),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _crumb(String t, VoidCallback onTap) => TextButton(
        style: TextButton.styleFrom(foregroundColor: Colors.white),
        onPressed: onTap,
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        decoration: BoxDecoration(gradient: LinearGradient(colors: [cs.primary, cs.tertiary])),
        child: Row(children: [
          if (path.isNotEmpty)
            IconButton(tooltip: 'Back', color: Colors.white, icon: const Icon(Icons.arrow_back), onPressed: () => setState(() => path.removeLast()))
          else
            const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.folder_open, color: Colors.white)),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _crumb(widget.title, () => setState(() => path.clear())),
                for (var i = 0; i < path.length; i++) ...[
                  const Icon(Icons.chevron_right, color: Colors.white70),
                  _crumb(path[i].title, () => setState(() => path.removeRange(i + 1, path.length))),
                ],
              ]),
            ),
          ),
          if (!widget.embedded) IconButton(tooltip: 'Close', color: Colors.white, icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
        ]),
      ),
      if (widget.admin)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.tonalIcon(onPressed: busy.isEmpty ? newFolder : null, icon: const Icon(Icons.create_new_folder_outlined), label: Text(path.isEmpty ? 'New folder' : 'New subfolder')),
            FilledButton.tonalIcon(onPressed: busy.isEmpty ? uploadPdf : null, icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('Upload PDF')),
            FilledButton.tonalIcon(onPressed: busy.isEmpty ? uploadImages : null, icon: const Icon(Icons.add_photo_alternate_outlined), label: const Text('Upload images')),
            FilledButton.tonalIcon(onPressed: busy.isEmpty ? () => editLink(null) : null, icon: const Icon(Icons.add_link), label: const Text('Add link')),
          ]),
        ),
      if (busy.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(busy),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: prog > 0 && prog < 1 ? prog : null),
          ]),
        ),
      Expanded(
        child: stream == null
            ? _grid(const <FileEntry>[])
            : StreamBuilder<QS>(
                stream: stream,
                builder: (c, s) {
                  if (!s.hasData) return const Center(child: CircularProgressIndicator());
                  return _grid(s.data!.docs.map(FileEntry.fromDoc).toList());
                },
              ),
      ),
    ]);
  }

  Widget _grid(List<FileEntry> all) {
    final cs = Theme.of(context).colorScheme;
    final here = all.where((f) => f.parent == parent).toList()
      ..sort((a, b) {
        if (a.isFolder != b.isFolder) return a.isFolder ? -1 : 1;
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      });
    if (here.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.folder_off_outlined, size: 56, color: cs.outline),
            const SizedBox(height: 12),
            Text(
              widget.admin ? 'This folder is empty. Use the buttons above to add folders, PDFs, images or links.' : 'Nothing here yet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
          ]),
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Wrap(spacing: 14, runSpacing: 14, children: [
        for (var i = 0; i < here.length; i++) Reveal(delayMs: (i % 6) * 50, child: _tile(here[i], all)),
      ]),
    );
  }

  Widget _tile(FileEntry f, List<FileEntry> all) {
    final cs = Theme.of(context).colorScheme;
    final count = f.isFolder ? all.where((x) => x.parent == f.id).length : 0;
    IconData icon;
    Color color;
    String sub;
    switch (f.kind) {
      case 'folder':
        icon = Icons.folder;
        color = const Color(0xFFF59E0B);
        sub = count.toString() + (count == 1 ? ' item' : ' items');
        break;
      case 'pdf':
        icon = Icons.picture_as_pdf;
        color = const Color(0xFFEF4444);
        sub = 'PDF · ' + _fmtSize(f.size);
        break;
      case 'image':
        icon = Icons.image;
        color = const Color(0xFF10B981);
        sub = 'Image · ' + _fmtSize(f.size);
        break;
      default:
        icon = Icons.link;
        color = const Color(0xFF3B82F6);
        sub = 'Link';
    }
    final plain = Container(color: color.withValues(alpha: 0.12), alignment: Alignment.center, child: Icon(icon, size: 52, color: color));
    final Widget top = f.kind == 'image'
        ? FutureBuilder<String>(
            future: loadThumb(f.id),
            builder: (c, s) => (s.data ?? '').isEmpty ? plain : appImage(s.data!, fallback: plain),
          )
        : plain;
    return SizedBox(
      width: 176,
      child: Hover(
        onTap: busy.isEmpty ? () => open(f) : null,
        builder: (h) => AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: h ? color : cs.outlineVariant),
            boxShadow: [BoxShadow(color: color.withValues(alpha: h ? 0.25 : 0), blurRadius: 18, offset: const Offset(0, 8))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 108,
              width: double.infinity,
              child: Stack(fit: StackFit.expand, children: [
                top,
                if (widget.admin)
                  Positioned(
                    top: 2,
                    right: 2,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.45),
                      shape: const CircleBorder(),
                      child: PopupMenuButton<String>(
                        tooltip: 'More',
                        icon: const Icon(Icons.more_vert, color: Colors.white, size: 20),
                        onSelected: (v) {
                          if (v == 'edit') {
                            if (f.kind == 'link') {
                              editLink(f);
                            } else {
                              rename(f);
                            }
                          } else {
                            remove(f, all);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Rename or edit')),
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(f.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(sub, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
