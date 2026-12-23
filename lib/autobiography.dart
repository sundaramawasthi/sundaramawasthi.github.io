// Private autobiography: challenges as questions, daily notes, and a book view.
// Everything lives in the Firestore collection "autobiography" (admin only, see firebase/firestore.rules).
import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:web/web.dart' as web;

import 'admin.dart';
import 'data.dart';
import 'marks.dart';
import 'store.dart';
import 'ui.dart';
import 'writer.dart';

CollectionReference<Map<String, dynamic>> get _col => FirebaseFirestore.instance.collection('autobiography');

const _areas = ['Studies and exams', 'Career', 'Philosophy and thinking', 'Daily life', 'Family and relationships', 'Health', 'Other'];

const _styles = <String, List<String>>{
  'Life stages': ['Childhood and family', 'School days', 'College and higher study', 'Work and career', 'Looking ahead'],
  'Four phases (Wings of Fire)': ['Orientation', 'Creation', 'Propitiation', 'Contemplation'],
  'Experiments (after Gandhi)': ['My experiments in study', 'My experiments in habits', 'My experiments with truth and belief'],
  'Themes': ['Struggles', 'People who shaped me', 'What I believe', 'Turning points'],
};

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String _date(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

int _now() => DateTime.now().millisecondsSinceEpoch;

class _Entry {
  final String id;
  final Map<String, dynamic> m;
  _Entry(this.id, this.m);
  String get title => str(m, 'title', '');
  String get head => str(m, 'head', '');
  String get area => str(m, 'area', 'Other');
  String get answer => str(m, 'answer', '');
  int get order => numOf(m, 'order', 0).toInt();
  List<Map<String, dynamic>> get notes => [for (final n in (m['notes'] as List? ?? const [])) Map<String, dynamic>.from(n as Map)];
}

class _Group {
  final _Entry? head;
  final List<_Entry> items;
  _Group(this.head, this.items);
  String get title => head?.title ?? 'Other chapters';
}

class _Book {
  Map<String, dynamic> meta = {};
  List<_Entry> heads = [], entries = [];

  _Book(Map<String, Map<String, dynamic>> docs) {
    for (final MapEntry(key: id, value: m) in docs.entries) {
      if (id == 'meta') {
        meta = m;
      } else {
        (m['type'] == 'heading' ? heads : entries).add(_Entry(id, m));
      }
    }
    heads.sort((a, b) => a.order.compareTo(b.order));
    entries.sort((a, b) => a.order.compareTo(b.order));
  }

  String get title => str(meta, 'title', 'My Life Book');
  String get author => str(meta, 'author', 'Sundram Awasthi');

  List<_Group> get groups {
    final ids = {for (final h in heads) h.id};
    final loose = entries.where((e) => !ids.contains(e.head)).toList();
    return [
      for (final h in heads) _Group(h, entries.where((e) => e.head == h.id).toList()),
      if (loose.isNotEmpty) _Group(null, loose),
    ];
  }

  String asText() {
    final b = StringBuffer('$title\n$author\n\n');
    if (str(meta, 'preface', '').isNotEmpty) b.writeln('PREFACE\n${str(meta, 'preface', '')}\n');
    b.writeln('CONTENTS');
    for (final g in groups) {
      b.writeln(g.title);
      for (final e in g.items) {
        b.writeln('  - ${e.title}');
      }
    }
    for (final g in groups) {
      b.writeln('\n== ${g.title} ==');
      for (final e in g.items) {
        b.writeln('\n${e.title}\n${e.answer}');
        for (final n in e.notes) {
          b.writeln('\n${_date(numOf(n, 't', 0).toInt())}\n${str(n, 'text', '')}');
        }
      }
    }
    if (str(meta, 'epilogue', '').isNotEmpty) b.writeln('\nEPILOGUE\n${str(meta, 'epilogue', '')}');
    return plainMarks(b.toString());
  }
}

void _download(String text) {
  web.HTMLAnchorElement()
    ..href = 'data:text/plain;charset=utf-8;base64,${base64Encode(utf8.encode(text))}'
    ..download = 'my-life-book.txt'
    ..click();
}

Future<bool> _run(BuildContext context, Future<void> Function() job) async {
  try {
    await job();
    return true;
  } catch (e) {
    if (context.mounted) snack(context, 'Could not save: $e');
    return false;
  }
}

class AutobiographyPage extends StatefulWidget {
  /// Sample data for looking at the page without the database.
  final Map<String, Map<String, dynamic>>? sample;
  const AutobiographyPage({super.key, this.sample});
  @override
  State<AutobiographyPage> createState() => _AutobiographyPageState();
}

class _AutobiographyPageState extends State<AutobiographyPage> {
  // Created once, so that rebuilding the page does not restart the connection.
  final Stream<User?>? _auth = fbReady ? FirebaseAuth.instance.authStateChanges() : null;
  Stream<QS>? _docs;
  // One controller per text box: typed text survives when the database refreshes the page.
  final _text = <String, MarkedController>{};
  final _pages = PageController();
  bool _reading = false, _byDate = false;
  int _page = 0;
  String _newHead = '', _newArea = _areas.first;

  MarkedController _c(String key, [String start = '']) => _text.putIfAbsent(key, () => MarkedController(text: start));

  // Automatic saving: a moment after typing stops, the text goes to the database.
  final _timers = <String, Timer>{};
  final _jobs = <String, Future<void> Function()>{};
  final _status = ValueNotifier<String>('Your writing is saved automatically.');
  int _saving = 0;

  /// A text box that saves itself. An emptied box is not saved by itself, so nothing is wiped by accident.
  MarkedController _auto(String key, String start, Future<void> Function(String) save, {bool allowEmpty = false}) =>
      _text.putIfAbsent(key, () {
        final c = MarkedController(text: start);
        var last = start;
        c.addListener(() {
          if (c.text == last) return;
          last = c.text;
          _cancel(key);
          if (c.text.trim().isEmpty && !allowEmpty) {
            _say('This box is empty. Press its save button if you want to keep it empty.');
            return;
          }
          final text = c.text;
          _say('Saving…');
          _jobs[key] = () => save(text);
          _timers[key] = Timer(const Duration(milliseconds: 1200), () => _flush(key));
        });
        return c;
      });

  /// Shows a status a moment later, because words can also arrive while the page is closing.
  void _say(String text) => scheduleMicrotask(() {
        if (mounted) _status.value = text;
      });

  void _cancel(String key) {
    _timers.remove(key)?.cancel();
    _jobs.remove(key);
  }

  Future<void> _flush(String key) async {
    final job = _jobs[key];
    _cancel(key);
    if (job == null) return;
    _saving++;
    var ok = true;
    try {
      await job();
    } catch (_) {
      ok = false;
    }
    _saving--;
    if (!mounted) return;
    if (!ok) {
      _status.value = 'Could not save. Check your internet and press the save button.';
    } else if (_saving == 0 && _jobs.isEmpty) {
      _status.value = 'All your writing is saved.';
    }
  }

  MarkedController _story(_Entry e) => _auto('a${e.id}', e.answer, (t) => _col.doc(e.id).update({'answer': t}));
  MarkedController _draft(_Entry e) => _auto('n${e.id}', str(e.m, 'draft', ''), (t) => _col.doc(e.id).update({'draft': t}), allowEmpty: true);
  MarkedController _metaText(String key, Map<String, dynamic> meta) =>
      _auto(key, str(meta, key, ''), (t) => _col.doc('meta').set({key: t}, SetOptions(merge: true)));

  @override
  void dispose() {
    for (final k in _jobs.keys.toList()) {
      _flush(k); // leaving the page: save what is still waiting
    }
    _status.dispose();
    for (final c in _text.values) {
      c.dispose();
    }
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Autobiography')),
      body: widget.sample != null
          ? _content(_Book(widget.sample!))
          : !fbReady
              ? const Center(child: Text('The database is not available right now.'))
              : StreamBuilder<User?>(
                  stream: _auth,
                  builder: (context, auth) {
                    if (!isAdmin(auth.data)) return _locked();
                    return StreamBuilder<QS>(
                      stream: _docs ??= _col.snapshots(),
                      builder: (context, snap) {
                        if (snap.hasError) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text('Could not open the book. Check your internet and that the Firestore rules are published.'),
                            ),
                          );
                        }
                        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                        return _content(_Book({for (final d in snap.data!.docs) d.id: d.data()}));
                      },
                    );
                  },
                ),
    );
  }

  Widget _content(_Book book) => Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Write'), icon: Icon(Icons.edit)),
              ButtonSegment(value: true, label: Text('Read my book'), icon: Icon(Icons.menu_book)),
            ],
            selected: {_reading},
            onSelectionChanged: (v) => setState(() {
              _reading = v.first;
              _page = 0;
            }),
          ),
        ),
        if (!_reading)
          ValueListenableBuilder<String>(
            valueListenable: _status,
            builder: (context, v, _) => Text(v, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ),
        Expanded(child: _reading ? _read(book) : _write(book)),
      ]);

  Widget _locked() => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.lock_outline, size: 56),
          const SizedBox(height: 12),
          const Text('This book is private.'),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => loginDialog(context), child: const Text('Sign in')),
        ]),
      );

  // ---------------------------------------------------------------- Write

  Widget _field(MarkedController c, String label, {int lines = 1}) => lines > 1
      ? Writer(controller: c, label: label, lines: lines)
      : Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(key: PageStorageKey('box $label'), controller: c, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder())),
        );

  /// Opens a writing box in a window. Returns true when the text was saved.
  Future<bool> _editText(String title, String start, Future<void> Function(String) save) async {
    final c = MarkedController(text: start);
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false, // a tap outside must not lose the writing
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SizedBox(width: 620, child: SingleChildScrollView(child: Padding(padding: const EdgeInsets.only(top: 6), child: Writer(controller: c, label: 'Your writing', lines: 6)))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (await _run(ctx, () => save(c.text.trim())) && ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) snack(context, 'Saved.');
    return saved == true;
  }

  void _editStory(_Entry e) {
    final draft = _story(e);
    _editText(e.title, draft.text, (t) async {
      await _col.doc(e.id).update({'answer': t});
      draft.text = t;
    });
  }

  void _editMeta(String key, String title, String saved) {
    final draft = _metaText(key, {key: saved});
    _editText(title, draft.text, (t) async {
      await _col.doc('meta').set({key: t}, SetOptions(merge: true));
      draft.text = t;
    });
  }

  void _editNote(String entryId, Map<String, dynamic> note) {
    _editText('Note of ${_date(numOf(note, 't', 0).toInt())}', str(note, 'text', ''), (t) async {
      if (t.isEmpty) throw 'The note is empty. Use the bin button to delete it.';
      final ref = _col.doc(entryId);
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final notes = [for (final n in ((await tx.get(ref)).data()?['notes'] as List? ?? const [])) Map<String, dynamic>.from(n as Map)];
        for (final n in notes) {
          if (n['t'] == note['t']) n['text'] = t;
        }
        tx.update(ref, {'notes': notes});
      });
    });
  }

  Widget _headPicker(_Book book, String value, void Function(String) pick) => DropdownButton<String>(
        isExpanded: true,
        value: book.heads.any((h) => h.id == value) ? value : '',
        items: [
          const DropdownMenuItem(value: '', child: Text('No heading')),
          for (final h in book.heads) DropdownMenuItem(value: h.id, child: Text(h.title)),
        ],
        onChanged: (v) => pick(v ?? ''),
      );

  Future<void> _addHeadings(_Book book, List<String> titles) => _run(context, () async {
        var order = book.heads.isEmpty ? 0 : book.heads.last.order + 1;
        final batch = FirebaseFirestore.instance.batch();
        for (final t in titles) {
          if (book.heads.any((h) => h.title == t)) continue;
          batch.set(_col.doc(), {'type': 'heading', 'title': t, 'order': order++});
        }
        await batch.commit();
      });

  Future<void> _move(_Book book, int i, int step) async {
    final j = i + step;
    if (j < 0 || j >= book.heads.length) return;
    final list = [...book.heads];
    final a = list[i];
    list[i] = list[j];
    list[j] = a;
    await _run(context, () async {
      final batch = FirebaseFirestore.instance.batch();
      for (var k = 0; k < list.length; k++) {
        batch.update(_col.doc(list[k].id), {'order': k});
      }
      await batch.commit();
    });
  }

  Widget _write(_Book book) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: ExpansionTile(
              key: const PageStorageKey('cover'),
              title: const Text('Cover, preface and epilogue'),
              childrenPadding: const EdgeInsets.all(16),
              children: [
                _field(_metaText('title', book.meta), 'Book title'),
                _field(_metaText('author', book.meta), 'Author name'),
                _field(_metaText('preface', book.meta), 'Preface: why I am writing this', lines: 4),
                _field(_metaText('epilogue', book.meta), 'Epilogue: where I am now', lines: 3),
                FilledButton(
                  onPressed: () async {
                    for (final k in ['title', 'author', 'preface', 'epilogue']) {
                      _cancel(k);
                    }
                    final ok = await _run(context, () => _col.doc('meta').set({
                          for (final k in ['title', 'author', 'preface', 'epilogue'])
                            if (_c(k).text.trim().isNotEmpty) k: _c(k).text.trim(),
                        }));
                    if (ok && mounted) snack(context, 'Saved.');
                  },
                  child: const Text('Save these pages'),
                ),
              ],
            ),
          ),
          Card(
            child: ExpansionTile(
              key: const PageStorageKey('headings'),
              title: const Text('Headings and writing styles'),
              childrenPadding: const EdgeInsets.all(16),
              children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final s in _styles.entries) ActionChip(label: Text(s.key), onPressed: () => _addHeadings(book, s.value)),
                ]),
                const SizedBox(height: 12),
                _field(_c('heading'), 'Your own heading'),
                FilledButton.tonal(
                  onPressed: () async {
                    final t = _c('heading').text.trim();
                    if (t.isEmpty) return;
                    await _addHeadings(book, [t]);
                    _c('heading').clear();
                  },
                  child: const Text('Add heading'),
                ),
              ],
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('New challenge', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                _field(_c('question'), 'Your question, e.g. How will I clear my exams?'),
                DropdownButton<String>(
                  isExpanded: true,
                  value: _newArea,
                  items: [for (final a in _areas) DropdownMenuItem(value: a, child: Text(a))],
                  onChanged: (v) => setState(() => _newArea = v ?? _newArea),
                ),
                _headPicker(book, _newHead, (v) => setState(() => _newHead = v)),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () async {
                    final t = _c('question').text.trim();
                    if (t.isEmpty) return;
                    final ok = await _run(context, () => _col.doc().set({'title': t, 'area': _newArea, 'head': _newHead, 'answer': '', 'notes': [], 'order': _now()}));
                    if (ok) _c('question').clear();
                  },
                  child: const Text('Add challenge'),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Text('Table of contents', style: Theme.of(context).textTheme.headlineSmall),
          for (final g in book.groups) ...[
            _headRow(book, g),
            for (final e in g.items) _card(book, e),
          ],
        ]),
      ),
    );
  }

  Widget _headRow(_Book book, _Group g) {
    final h = g.head;
    final i = h == null ? -1 : book.heads.indexWhere((x) => x.id == h.id);
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Row(children: [
        Expanded(child: Text(g.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
        if (h != null) ...[
          IconButton(tooltip: 'Move up', icon: const Icon(Icons.arrow_upward), onPressed: () => _move(book, i, -1)),
          IconButton(tooltip: 'Move down', icon: const Icon(Icons.arrow_downward), onPressed: () => _move(book, i, 1)),
          IconButton(tooltip: 'Rename', icon: const Icon(Icons.edit), onPressed: () => _rename(h)),
          IconButton(
            tooltip: 'Delete heading',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              if (await confirm(context, 'Delete this heading? Its challenges are kept.') && mounted) {
                await _run(context, () => _col.doc(h.id).delete());
              }
            },
          ),
        ],
      ]),
    );
  }

  Future<void> _rename(_Entry e) async {
    var value = e.title;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename'),
        content: TextFormField(initialValue: e.title, autofocus: true, onChanged: (v) => value = v),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && value.trim().isNotEmpty && mounted) {
      await _run(context, () => _col.doc(e.id).update({'title': value.trim()}));
    }
  }

  Widget _card(_Book book, _Entry e) {
    final story = _story(e);
    final note = _draft(e);
    return Card(
      child: ExpansionTile(
        key: PageStorageKey(e.id),
        title: Text(e.title),
        subtitle: Text('${e.area} · ${e.notes.length} daily ${e.notes.length == 1 ? 'note' : 'notes'}'),
        childrenPadding: const EdgeInsets.all(16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _headPicker(book, e.head, (v) => _run(context, () => _col.doc(e.id).update({'head': v}))),
          const SizedBox(height: 8),
          _field(story, 'My story: the challenge and how I plan to face it', lines: 4),
          FilledButton(
            onPressed: () async {
              _cancel('a${e.id}');
              final ok = await _run(context, () => _col.doc(e.id).update({'answer': story.text.trim()}));
              if (ok && mounted) {
                _status.value = 'All your writing is saved.';
                snack(context, 'Saved.');
              }
            },
            child: const Text('Save my story'),
          ),
          const SizedBox(height: 16),
          _field(note, 'Today: what did I do? What was hard? What next?', lines: 3),
          FilledButton.tonal(
            onPressed: () async {
              final t = note.text.trim();
              if (t.isEmpty) return;
              _cancel('n${e.id}');
              final ok = await _run(context, () => _col.doc(e.id).update({
                    'draft': '',
                    'notes': FieldValue.arrayUnion([
                      {'t': _now(), 'text': t}
                    ])
                  }));
              if (ok) note.clear();
            },
            child: const Text("Add today's note"),
          ),
          for (final n in e.notes)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_date(numOf(n, 't', 0).toInt())),
              subtitle: MarkedText(str(n, 'text', ''), style: TextStyle(fontSize: 15, height: 1.45, color: Theme.of(context).colorScheme.onSurface), accent: Theme.of(context).colorScheme.secondary),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(tooltip: 'Edit note', icon: const Icon(Icons.edit_outlined), onPressed: () => _editNote(e.id, n)),
                IconButton(
                tooltip: 'Delete note',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await confirm(context, 'Delete this note?') && mounted) {
                    await _run(context, () => _col.doc(e.id).update({
                          'notes': FieldValue.arrayRemove([n])
                        }));
                  }
                },
                ),
              ]),
            ),
          Wrap(spacing: 8, children: [
            TextButton(onPressed: () => _rename(e), child: const Text('Change question')),
            TextButton(
              onPressed: () async {
                if (await confirm(context, 'Delete this challenge and all its notes for good?') && mounted) {
                  _cancel('a${e.id}');
                  _cancel('n${e.id}');
                  await _run(context, () => _col.doc(e.id).delete());
                }
              },
              child: const Text('Delete challenge'),
            ),
          ]),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- Read

  static const _paper = Color(0xFFFBF6EA), _ink = Color(0xFF2B241B), _leather = Color(0xFF6B2D1A), _gold = Color(0xFFE9C77B);

  TextStyle _serif(double size, {FontWeight? weight, FontStyle? style, Color color = _ink}) =>
      GoogleFonts.ebGaramond(fontSize: size, height: 1.55, fontWeight: weight, fontStyle: style, color: color);

  Widget _heading(String text, {double size = 30}) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Text(text, textAlign: TextAlign.center, style: _serif(size, weight: FontWeight.w700)),
      );

  Widget _label(String text) => Text(text.toUpperCase(), textAlign: TextAlign.center, style: _serif(14, color: _leather).copyWith(letterSpacing: 2));

  Widget _para(String text, {VoidCallback? onEdit}) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          MarkedText(text, style: _serif(19), accent: _leather),
          if (onEdit != null)
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(tooltip: 'Edit', iconSize: 18, color: _leather, icon: const Icon(Icons.edit_outlined), onPressed: onEdit),
            ),
        ]),
      );

  Widget _cover(_Book book) => Container(
        margin: const EdgeInsets.fromLTRB(10, 20, 20, 20),
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(border: Border.all(color: _gold, width: 2)),
        child: Container(
          decoration: BoxDecoration(border: Border.all(color: _gold)),
          alignment: Alignment.center,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              Text(book.title, textAlign: TextAlign.center, style: _serif(48, weight: FontWeight.w700, color: _gold).copyWith(height: 1.15)),
              const SizedBox(height: 20),
              Container(width: 90, height: 2, color: _gold),
              const SizedBox(height: 20),
              Text('AN AUTOBIOGRAPHY', textAlign: TextAlign.center, style: _serif(14, color: _gold).copyWith(letterSpacing: 3)),
              const SizedBox(height: 70),
              Text(book.author, textAlign: TextAlign.center, style: _serif(24, color: _gold)),
            ]),
          ),
        ),
      );

  void _turn(int n) => _pages.animateToPage(n, duration: const Duration(milliseconds: 450), curve: Curves.easeInOutCubic);

  Widget _read(_Book book) {
    final preface = str(book.meta, 'preface', ''), epilogue = str(book.meta, 'epilogue', '');
    final chapters = <List<Widget>>[];
    if (_byDate) {
      final all = [
        for (final e in book.entries)
          for (final n in e.notes) (numOf(n, 't', 0).toInt(), e, n)
      ]..sort((a, b) => a.$1.compareTo(b.$1));
      for (final n in all) {
        chapters.add([_label('Diary'), _heading(_date(n.$1)), _label(n.$2.title), const SizedBox(height: 20), _para(str(n.$3, 'text', ''), onEdit: () => _editNote(n.$2.id, n.$3))]);
      }
    } else {
      var number = 0;
      for (final g in book.groups) {
        for (final e in g.items) {
          chapters.add([
            _label(g.title),
            const SizedBox(height: 8),
            _label('Chapter ${++number}'),
            _heading(e.title),
            _para(e.answer.isEmpty ? 'Not written yet.' : e.answer, onEdit: () => _editStory(e)),
            for (final n in e.notes) ...[
              Text(_date(numOf(n, 't', 0).toInt()), style: _serif(17, style: FontStyle.italic, color: _leather)),
              _para(str(n, 'text', ''), onEdit: () => _editNote(e.id, n)),
            ],
          ]);
        }
      }
    }

    final before = preface.isEmpty ? 2 : 3; // cover, preface, contents
    var number = before;
    final contents = <Widget>[
      _heading('Contents'),
      if (!_byDate)
        for (final g in book.groups) ...[
          Padding(padding: const EdgeInsets.only(top: 10), child: Text(g.title, style: _serif(20, weight: FontWeight.w700))),
          for (final e in g.items)
            () {
              final target = number++;
              return InkWell(
                onTap: () => _turn(target),
                child: LayoutBuilder(builder: (_, box) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth * 0.8), child: Text(e.title, style: _serif(18))),
                  Expanded(child: Text(' ' + '. ' * 80, maxLines: 1, softWrap: false, overflow: TextOverflow.clip, style: _serif(18, color: Colors.black26))),
                  Text(' ${target + 1}', style: _serif(18)),
                ])),
              );
            }(),
        ]
      else
        _para('${chapters.length} diary entries, in date order.'),
    ];

    final pages = <List<Widget>>[
      const [], // the cover is drawn by _cover
      if (preface.isNotEmpty) [_heading('Preface'), _para(preface, onEdit: () => _editMeta('preface', 'Preface', preface))],
      contents,
      ...chapters,
      if (epilogue.isNotEmpty) [_heading('Epilogue'), _para(epilogue, onEdit: () => _editMeta('epilogue', 'Epilogue', epilogue))],
    ];
    final shown = _page.clamp(0, pages.length - 1);

    return Column(children: [
      Wrap(spacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
        FilterChip(
          label: const Text('Read by date, like a diary'),
          selected: _byDate,
          onSelected: (v) {
            setState(() {
              _byDate = v;
              _page = 0;
            });
            if (_pages.hasClients) _pages.jumpToPage(0);
          },
        ),
        TextButton.icon(onPressed: () => _download(book.asText()), icon: const Icon(Icons.download), label: const Text('Download')),
      ]),
      Expanded(
        child: PageView.builder(
          controller: _pages,
          itemCount: pages.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (context, i) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680, maxHeight: 900),
              child: Container(
                margin: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: _leather,
                  borderRadius: BorderRadius.all(Radius.circular(10)),
                  boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 24, offset: Offset(0, 10))],
                ),
                padding: const EdgeInsets.only(left: 10),
                child: Container(
                  color: i == 0 ? _leather : _paper,
                  width: double.infinity,
                  height: double.infinity,
                  child: i == 0 ? _cover(book) : SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: pages[i]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(8),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(tooltip: 'Previous page', icon: const Icon(Icons.chevron_left), onPressed: shown == 0 ? null : () => _turn(shown - 1)),
          Text('Page ${shown + 1} of ${pages.length}'),
          IconButton(tooltip: 'Next page', icon: const Icon(Icons.chevron_right), onPressed: shown == pages.length - 1 ? null : () => _turn(shown + 1)),
        ]),
      ),
    ]);
  }
}
