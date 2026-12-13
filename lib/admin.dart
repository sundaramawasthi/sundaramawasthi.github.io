import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as im;

import 'data.dart';
import 'docs.dart';
import 'store.dart';
import 'ui.dart';

final _db = FirebaseFirestore.instance;

Future<bool> confirm(BuildContext context, String text) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(text),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes')),
      ],
    ),
  );
  return r == true;
}

Future<void> _save(BuildContext context, Future<void> Function() job) async {
  try {
    await job();
    if (context.mounted) snack(context, 'Saved.');
  } catch (e) {
    if (context.mounted) snack(context, 'Could not save: ' + e.toString());
  }
}

Widget _dialog(BuildContext ctx, String title, List<Widget> fields, {String ok = 'Save'}) {
  return AlertDialog(
    title: Text(title),
    content: SizedBox(
      width: 540,
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final f in fields) Padding(padding: const EdgeInsets.only(bottom: 10), child: f),
        ]),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ok)),
    ],
  );
}

TextField _tf(TextEditingController c, String label, {int lines = 1}) => TextField(
      controller: c,
      minLines: lines,
      maxLines: lines == 1 ? 1 : lines + 4,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
    );

// ---------------------------------------------------------------- Images (free plan: stored in Firestore)

Future<String?> pickImageData({int maxWidth = 1000}) async {
  final r = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
  if (r == null || r.files.isEmpty || r.files.first.bytes == null) return null;
  final decoded = im.decodeImage(r.files.first.bytes!);
  if (decoded == null) throw 'This image format is not supported. Use JPG or PNG.';
  var w = maxWidth;
  var q = 82;
  for (var i = 0; i < 5; i++) {
    final resized = decoded.width > w ? im.copyResize(decoded, width: w) : decoded;
    final out = im.encodeJpg(resized, quality: q);
    if (out.length < 600000) return 'data:image/jpeg;base64,' + base64Encode(out);
    w = (w * 0.75).round();
    q -= 8;
  }
  throw 'The image is too large even after shrinking. Try a smaller one.';
}

class ImageField extends StatefulWidget {
  final ValueNotifier<String> value;
  final String label;
  const ImageField({super.key, required this.value, this.label = 'Image'});
  @override
  State<ImageField> createState() => _ImageFieldState();
}

class _ImageFieldState extends State<ImageField> {
  late final TextEditingController urlC = TextEditingController(text: widget.value.value.startsWith('data:') ? '' : widget.value.value);
  bool busy = false;
  String? err;

  Future<void> upload() async {
    setState(() {
      busy = true;
      err = null;
    });
    try {
      final d = await pickImageData();
      if (d != null) {
        urlC.clear();
        widget.value.value = d;
      }
    } catch (e) {
      err = e.toString();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(widget.label, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      ValueListenableBuilder<String>(
        valueListenable: widget.value,
        builder: (c, v, _) => v.isEmpty
            ? Text('No image: a colour cover is shown instead.', style: TextStyle(color: cs.onSurfaceVariant))
            : ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 140,
                  width: double.infinity,
                  child: appImage(v, fallback: const Center(child: Text('The image could not be loaded.'))),
                ),
              ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: urlC,
        decoration: const InputDecoration(labelText: 'Image web address (optional)', border: OutlineInputBorder(), isDense: true),
        onChanged: (s) => widget.value.value = s.trim(),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        OutlinedButton.icon(onPressed: busy ? null : upload, icon: const Icon(Icons.upload), label: const Text('Upload image')),
        TextButton.icon(
          onPressed: () {
            urlC.clear();
            widget.value.value = '';
          },
          icon: const Icon(Icons.hide_image_outlined),
          label: const Text('Remove image'),
        ),
      ]),
      if (busy) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
      if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: Colors.red))),
    ]);
  }
}

// ---------------------------------------------------------------- Documents inside the edit window

Widget _docsBox(String owner, String title) => Builder(
      builder: (context) {
        final cs = Theme.of(context).colorScheme;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 6),
          const Text('Documents: PDFs, images and links', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Changes here are saved straight away.', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          const SizedBox(height: 8),
          Container(
            height: 420,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: cs.outlineVariant)),
            child: DocsBrowser(owner: owner, title: title, admin: true, embedded: true),
          ),
        ]);
      },
    );

Widget _docsLater() => const Padding(
      padding: EdgeInsets.only(top: 6),
      child: Text('Documents: save this new card first, then click its pencil again to upload PDFs, images or links.'),
    );

// ---------------------------------------------------------------- Cards in every section

const sectionNames = <String, String>{
  'education': 'education',
  'achievements': 'achievement',
  'knowwithme': 'Know With Me edition',
  'experience': 'experience',
  'certs': 'certificate',
  'projects': 'project',
  'research': 'research topic',
  'papers': 'paper',
  'newsletter': 'newsletter edition',
  'videos': 'video',
};

const sectionFields = <String, List<String>>{
  'education': ['Degree or course', 'Institution', 'Dates and details', 'Link (optional)', 'Status, e.g. Pursuing'],
  'achievements': ['Achievement', 'Issued by and date', 'Description', 'Link to proof (optional)', 'Label, e.g. Teaching'],
  'knowwithme': ['Edition title', 'Short line (optional)', 'Summary', 'LinkedIn article link', 'Topic, e.g. Economy'],
  'experience': ['Role', 'Organisation and dates', 'Description', 'Link (optional)', 'Type, e.g. Internship'],
  'certs': ['Certificate', 'Issuer and date', 'Details (optional)', 'Credential link (optional)', 'Label, e.g. SQL'],
  'projects': ['Project name', 'Short line (optional)', 'Description', 'Link (GitHub or live site)', 'Category, e.g. Flutter'],
  'research': ['Research title', 'Status, e.g. In progress', 'Summary', 'Link (optional)', 'Label (optional)'],
  'papers': ['Paper title', 'Authors and year', 'Journal or source', 'Link (optional)', 'Label (optional)'],
  'newsletter': ['Edition title', 'Short line (optional)', 'Summary', 'LinkedIn article link', 'Topic, e.g. NumPy'],
  'videos': ['Video title', 'Short line (optional)', 'Description (optional)', 'YouTube link', 'Topic, e.g. Python'],
};

Future<void> editItem(BuildContext context, Site site, String section, {Item? item}) async {
  final f = sectionFields[section] ?? const ['Title', 'Subtitle', 'Description', 'Link', 'Label'];
  final title = TextEditingController(text: item?.title ?? '');
  final sub = TextEditingController(text: item?.subtitle ?? '');
  final body = TextEditingController(text: item?.body ?? '');
  final url = TextEditingController(text: item?.url ?? '');
  final tag = TextEditingController(text: item?.tag ?? '');
  final order = TextEditingController(text: (item?.order ?? site.nextOrder(section)).toString());
  final img = ValueNotifier<String>(item?.img ?? '');
  final name = sectionNames[section] ?? 'item';
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => _dialog(ctx, (item == null ? 'Add ' : 'Edit ') + name, [
      _tf(title, f[0]),
      _tf(sub, f[1]),
      _tf(body, f[2], lines: 2),
      _tf(url, f[3]),
      _tf(tag, f[4]),
      _tf(order, 'Position (smaller numbers come first)'),
      ImageField(value: img, label: section == 'videos' ? 'Thumbnail (leave empty to use the YouTube one)' : 'Card image'),
      if (item != null) _docsBox('item:' + item.id, item.title) else _docsLater(),
    ]),
  );
  if (ok != true || !context.mounted) return;
  if (title.text.trim().isEmpty) {
    snack(context, 'A title is required.');
    return;
  }
  final data = <String, dynamic>{
    'section': section,
    'title': title.text.trim(),
    'subtitle': sub.text.trim(),
    'body': body.text.trim(),
    'url': url.text.trim(),
    'tag': tag.text.trim(),
    'img': img.value,
    'order': num.tryParse(order.text.trim()) ?? site.nextOrder(section),
    'hidden': false,
    'updatedAt': FieldValue.serverTimestamp(),
  };
  final col = _db.collection('items');
  await _save(context, () async {
    if (item == null) {
      await col.add(data);
    } else {
      await col.doc(item.id).set(data, SetOptions(merge: true));
    }
  });
}

Future<void> deleteItem(BuildContext context, Item item) async {
  if (!await confirm(context, 'Remove "' + item.title + '" from the site?')) return;
  if (!context.mounted) return;
  final ref = _db.collection('items').doc(item.id);
  await _save(context, () async {
    if (item.builtIn) {
      await ref.set({'hidden': true, 'section': item.section}, SetOptions(merge: true));
    } else {
      await ref.delete();
    }
  });
}

// ---------------------------------------------------------------- Profile and headings

const profileFields = <List<String>>[
  ['greeting', 'Greeting'],
  ['name', 'Name'],
  ['roles', 'Rotating roles (comma separated)'],
  ['bio', 'Short bio'],
  ['skills', 'Skills (comma separated)'],
  ['currently', 'Currently (one item per line)'],
  ['newsletterUrl', 'AI/ML newsletter link'],
  ['knowwithmeUrl', 'Know With Me newsletter link'],
  ['github', 'GitHub link'],
  ['linkedin', 'LinkedIn link'],
  ['youtube', 'YouTube link'],
  ['email', 'Contact email'],
  ['footer', 'Footer text'],
];

const _multi = {'bio', 'skills', 'currently'};

Future<void> editProfile(BuildContext context, Site site) async {
  final cs = <String, TextEditingController>{for (final f in profileFields) f[0]: TextEditingController(text: site.t(f[0]))};
  final photo = ValueNotifier<String>(site.t('photo'));
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => _dialog(ctx, 'Edit profile', [
      ImageField(value: photo, label: 'Profile photo'),
      for (final f in profileFields) _tf(cs[f[0]]!, f[1], lines: _multi.contains(f[0]) ? 3 : 1),
    ]),
  );
  if (ok != true || !context.mounted) return;
  final data = <String, dynamic>{for (final e in cs.entries) e.key: e.value.text.trim(), 'photo': photo.value};
  await _save(context, () => _db.collection('site').doc('profile').set(data, SetOptions(merge: true)));
}

Future<void> editHeading(BuildContext context, Site site, String id) async {
  final t = TextEditingController(text: site.t('sec_' + id + '_t'));
  final s = TextEditingController(text: site.t('sec_' + id + '_s'));
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => _dialog(ctx, 'Edit section heading', [_tf(t, 'Heading'), _tf(s, 'Line under the heading', lines: 2)]),
  );
  if (ok != true || !context.mounted) return;
  await _save(
    context,
    () => _db.collection('site').doc('profile').set({'sec_' + id + '_t': t.text.trim(), 'sec_' + id + '_s': s.text.trim()}, SetOptions(merge: true)),
  );
}

// ---------------------------------------------------------------- Subjects and notes

Future<void> editSubject(BuildContext context, Site site, {Subj? s, String group = 'mtech'}) async {
  final t = TextEditingController(text: s?.title ?? '');
  final d = TextEditingController(text: s?.desc ?? '');
  num maxOrder = 0;
  for (final x in site.subjects) {
    if (x.order > maxOrder) maxOrder = x.order;
  }
  final order = TextEditingController(text: (s?.order ?? maxOrder + 10).toString());
  final img = ValueNotifier<String>(s?.img ?? '');
  var g = s?.group ?? group;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => _dialog(ctx, s == null ? 'Add subject' : 'Edit subject', [
        _tf(t, 'Subject title'),
        _tf(d, 'Description', lines: 2),
        DropdownButtonFormField<String>(
          value: g,
          decoration: const InputDecoration(labelText: 'Group', border: OutlineInputBorder()),
          items: [for (final e in groups.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => set(() => g = v ?? g),
        ),
        _tf(order, 'Position (smaller numbers come first)'),
        ImageField(value: img, label: 'Subject image'),
        if (s != null) _docsBox('subj:' + s.id, s.title) else _docsLater(),
      ]),
    ),
  );
  if (ok != true || !context.mounted) return;
  if (t.text.trim().isEmpty) {
    snack(context, 'A title is required.');
    return;
  }
  final id = s?.id ?? 'custom-' + DateTime.now().millisecondsSinceEpoch.toString();
  await _save(
    context,
    () => _db.collection('subjects').doc(id).set({
      'title': t.text.trim(),
      'desc': d.text.trim(),
      'group': g,
      'img': img.value,
      'order': num.tryParse(order.text.trim()) ?? maxOrder + 10,
      'hidden': false,
    }, SetOptions(merge: true)),
  );
}

Future<void> hideSubject(BuildContext context, Subj s) async {
  if (!await confirm(context, 'Remove "' + s.title + '" from the site? Its notes are kept.')) return;
  if (!context.mounted) return;
  await _save(context, () => _db.collection('subjects').doc(s.id).set({'hidden': true}, SetOptions(merge: true)));
}

Future<void> editNote(BuildContext context, String subjectId, {Note? n}) async {
  final t = TextEditingController(text: n?.title ?? '');
  final u = TextEditingController(text: n?.url ?? '');
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => _dialog(ctx, n == null ? 'Add note' : 'Edit note', [
      _tf(t, 'Title'),
      _tf(u, 'Link: Google Drive PDF, GitHub, or any web address'),
      const Text('Tip: upload the PDF to Google Drive, set sharing to "Anyone with the link", and paste the link here.'),
    ]),
  );
  if (ok != true || !context.mounted) return;
  final title = t.text.trim();
  final url = u.text.trim();
  if (title.isEmpty || !url.startsWith('http')) {
    snack(context, 'Enter a title and a full link starting with http.');
    return;
  }
  final type = url.toLowerCase().contains('.pdf') || url.contains('drive.google.com') ? 'pdf' : 'link';
  final col = _db.collection('notes');
  await _save(context, () async {
    if (n == null) {
      await col.add({'subjectId': subjectId, 'title': title, 'url': url, 'type': type, 'createdAt': FieldValue.serverTimestamp()});
    } else {
      await col.doc(n.id).set({'title': title, 'url': url, 'type': type}, SetOptions(merge: true));
    }
  });
}

Future<void> deleteNote(BuildContext context, Note n) async {
  if (!await confirm(context, 'Delete the note "' + n.title + '"?')) return;
  if (!context.mounted) return;
  await _save(context, () => _db.collection('notes').doc(n.id).delete());
}

Future<void> openSubject(BuildContext context, Subj s, bool admin, List<Note> initial) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      Widget list(List<Note> notes) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (s.desc.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(s.desc)),
            if (notes.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('Notes for this subject are coming soon.')),
            for (final n in notes)
              Card(
                child: ListTile(
                  leading: Icon(n.type == 'pdf' ? Icons.picture_as_pdf : Icons.link),
                  title: Text(n.title),
                  subtitle: Text(n.url, maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => openUrl(n.url),
                  trailing: admin
                      ? Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(tooltip: 'Edit note', icon: const Icon(Icons.edit_outlined), onPressed: () => editNote(ctx, s.id, n: n)),
                          IconButton(tooltip: 'Delete note', icon: const Icon(Icons.delete_outline), onPressed: () => deleteNote(ctx, n)),
                        ])
                      : const Icon(Icons.open_in_new),
                ),
              ),
          ]);
      return AlertDialog(
        title: Text(s.title),
        content: SizedBox(
          width: 600,
          child: SingleChildScrollView(
            child: fbReady
                ? StreamBuilder<QS>(
                    stream: _db.collection('notes').where('subjectId', isEqualTo: s.id).snapshots(),
                    builder: (c, snap) {
                      final notes = snap.hasData ? (snap.data!.docs.map(Note.fromDoc).toList()..sort((a, b) => b.ts.compareTo(a.ts))) : initial;
                      return list(notes);
                    },
                  )
                : list(initial),
          ),
        ),
        actions: [
          if (admin) FilledButton.tonalIcon(onPressed: () => editNote(ctx, s.id), icon: const Icon(Icons.note_add_outlined), label: const Text('Add note')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      );
    },
  );
}

// ---------------------------------------------------------------- Sign in

Future<void> loginDialog(BuildContext context) async {
  String? err;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: const Text('Admin sign in'),
        content: SizedBox(
          width: 380,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Sign in with the admin Google account to edit the portfolio.'),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: Colors.red))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton.icon(
            onPressed: () async {
              try {
                await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
                if (ctx.mounted) Navigator.pop(ctx);
              } on FirebaseAuthException catch (e) {
                set(() => err = e.message ?? e.code);
              }
            },
            icon: const Icon(Icons.login),
            label: const Text('Sign in with Google'),
          ),
        ],
      ),
    ),
  );
}
