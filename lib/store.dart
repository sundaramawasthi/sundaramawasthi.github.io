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

class Site {
  final Map<String, String> p;
  final Map<String, List<Item>> items;
  final List<Subj> subjects;
  final Map<String, List<Note>> notes;
  final bool admin;
  const Site(this.p, this.items, this.subjects, this.notes, this.admin);

  String t(String k) => p[k] ?? '';
  List<Item> of(String section) => items[section] ?? const <Item>[];
  List<String> csv(String k) => t(k).split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  List<String> lines(String k) => t(k).split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  num nextOrder(String section) {
    num m = 0;
    for (final i in of(section)) {
      if (i.order > m) m = i.order;
    }
    return m + 10;
  }

  static Site build(List<Doc> itemDocs, List<Doc> siteDocs, List<Doc> subjDocs, List<Doc> noteDocs, bool admin) {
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

    final notes = <String, List<Note>>{};
    for (final d in noteDocs) {
      final n = Note.fromDoc(d);
      (notes[n.subjectId] ??= <Note>[]).add(n);
    }
    for (final l in notes.values) {
      l.sort((a, b) => b.ts.compareTo(a.ts));
    }
    return Site(p, items, subjects, notes, admin);
  }
}
