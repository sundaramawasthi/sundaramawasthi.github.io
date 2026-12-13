import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'data.dart';
import 'firebase_config.dart';

bool fbReady = false;

typedef Doc = QueryDocumentSnapshot<Map<String, dynamic>>;
typedef QS = QuerySnapshot<Map<String, dynamic>>;

bool isAdmin(User? u) => u != null && u.email == adminEmail;

class Note {
  final String id, subjectId, title, url, type;
  final int ts;
  const Note(this.id, this.subjectId, this.title, this.url, this.type, this.ts);

  static Note fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const <String, dynamic>{};
    final t = m['createdAt'];
    return Note(
      d.id,
      str(m, 'subjectId', ''),
      str(m, 'title', 'Untitled'),
      str(m, 'url', ''),
      str(m, 'type', 'link'),
      t is Timestamp ? t.millisecondsSinceEpoch : 1 << 50,
    );
  }
}

/// A folder, PDF, image or link stored for one card ("owner").
class FileEntry {
  final String id, owner, parent, kind, title, url, mime;
  final int chunks, size, ts;
  const FileEntry(this.id, this.owner, this.parent, this.kind, this.title, this.url, this.mime, this.chunks, this.size, this.ts);

  bool get isFolder => kind == 'folder';

  static FileEntry fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const <String, dynamic>{};
    final t = m['createdAt'];
    return FileEntry(
      d.id,
      str(m, 'owner', ''),
      str(m, 'parent', ''),
      str(m, 'kind', 'link'),
      str(m, 'title', 'Untitled'),
      str(m, 'url', ''),
      str(m, 'mime', ''),
      numOf(m, 'chunks', 0).toInt(),
      numOf(m, 'size', 0).toInt(),
      t is Timestamp ? t.millisecondsSinceEpoch : 1 << 50,
    );
  }
}

class Site {
  final Map<String, String> p;
  final Map<String, List<Item>> items;
  final List<Subj> subjects;
  final Map<String, List<Note>> notes;
  final Map<String, List<FileEntry>> files;
  final bool admin;
  const Site(this.p, this.items, this.subjects, this.notes, this.files, this.admin);

  String t(String k) => p[k] ?? '';
  List<Item> of(String section) => items[section] ?? const <Item>[];
  List<String> csv(String k) => t(k).split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  List<String> lines(String k) => t(k).split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  int fileCount(String owner) => (files[owner] ?? const <FileEntry>[]).where((f) => !f.isFolder).length;
  num nextOrder(String section) {
    num m = 0;
    for (final i in of(section)) {
      if (i.order > m) m = i.order;
    }
    return m + 10;
  }

  static Site build(List<Doc> itemDocs, List<Doc> siteDocs, List<Doc> subjDocs, List<Doc> fileDocs, bool admin) {
    final p = Map<String, String>.of(defaultProfile);
    for (final d in siteDocs) {
      if (d.id != 'profile') continue;
      d.data().forEach((k, v) {
        if (v is String) p[k] = v;
      });
    }

    final im = <String, Item>{for (final i in defaultItems) i.id: i};
    for (final d in itemDocs) {
      final m = d.data();
      if (m['hidden'] == true) {
        im.remove(d.id);
        continue;
      }
      final base = im[d.id] ?? Item(id: d.id, section: str(m, 'section', 'projects'), order: 9999);
      im[d.id] = base.merge(m);
    }
    final items = <String, List<Item>>{};
    for (final i in im.values) {
      (items[i.section] ??= <Item>[]).add(i);
    }
    for (final l in items.values) {
      l.sort((a, b) {
        final c = a.order.compareTo(b.order);
        return c != 0 ? c : a.title.compareTo(b.title);
      });
    }

    final sm = <String, Subj>{for (final s in defaultSubjects) s.id: s};
    for (final d in subjDocs) {
      final m = d.data();
      if (m['hidden'] == true) {
        sm.remove(d.id);
        continue;
      }
      final base = sm[d.id] ?? Subj(id: d.id, group: str(m, 'group', 'mtech'), title: d.id, order: 9999);
      sm[d.id] = base.merge(m);
    }
    final subjects = sm.values.toList()
      ..sort((a, b) {
        final c = a.order.compareTo(b.order);
        return c != 0 ? c : a.title.compareTo(b.title);
      });

    final files = <String, List<FileEntry>>{};
    for (final d in fileDocs) {
      final f = FileEntry.fromDoc(d);
      (files[f.owner] ??= <FileEntry>[]).add(f);
    }
    return Site(p, items, subjects, const <String, List<Note>>{}, files, admin);
  }
}
