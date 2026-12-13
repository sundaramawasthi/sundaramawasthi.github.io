import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data.dart';
import 'firebase_config.dart';

bool fbReady = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (firebaseConfigured) {
    try {
      await Firebase.initializeApp(options: firebaseOptions);
      fbReady = true;
    } catch (_) {}
  }
  runApp(const PortfolioApp());
}

Future<void> openUrl(String url) async {
  await launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');
}

bool isAdmin(User? u) => u != null && u.email == adminEmail;

typedef Doc = QueryDocumentSnapshot<Map<String, dynamic>>;

class PortfolioApp extends StatefulWidget {
  const PortfolioApp({super.key});
  @override
  State<PortfolioApp> createState() => _PortfolioAppState();
}

class _PortfolioAppState extends State<PortfolioApp> {
  ThemeMode mode = ThemeMode.system;

  ThemeData _theme(Brightness b) => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F6B5C), brightness: b),
      );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sundram Awasthi | Portfolio',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: mode,
      home: HomePage(
        onToggle: (bool isDark) => setState(() => mode = isDark ? ThemeMode.light : ThemeMode.dark),
      ),
    );
  }
}

const navItems = <String, String>{
  'about': 'About',
  'experience': 'Experience',
  'projects': 'Projects',
  'research': 'Research',
  'writing': 'Newsletter',
  'videos': 'YouTube',
  'documents': 'Documents',
  'contact': 'Contact',
};

class HomePage extends StatefulWidget {
  final void Function(bool isDark) onToggle;
  const HomePage({super.key, required this.onToggle});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final Map<String, GlobalKey> keys = {for (final k in navItems.keys) k: GlobalKey()};

  void go(String id) {
    final c = keys[id]?.currentContext;
    if (c != null) {
      Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    }
  }

  Color get muted => Theme.of(context).colorScheme.onSurfaceVariant;

  Widget block(String id, String title, String? sub, Widget child) {
    return Container(
      key: keys[id],
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: Theme.of(context).dividerColor))),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
              if (sub != null)
                Padding(padding: const EdgeInsets.only(top: 4, bottom: 20), child: Text(sub, style: TextStyle(color: muted)))
              else
                const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }

  Widget infoCard(String title, String body, {String? tag, String? url}) {
    return SizedBox(
      width: 316,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: url == null ? null : () => openUrl(url),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 6),
                Text(body, style: TextStyle(color: muted)),
                if (tag != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Chip(label: Text(tag), visualDensity: VisualDensity.compact),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget entry(String title, String meta) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          Text(meta, style: TextStyle(color: muted)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width > 900;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sundram Awasthi', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (wide)
            for (final e in navItems.entries) TextButton(onPressed: () => go(e.key), child: Text(e.value)),
          if (!wide)
            PopupMenuButton<String>(
              icon: const Icon(Icons.menu),
              onSelected: go,
              itemBuilder: (_) => [for (final e in navItems.entries) PopupMenuItem(value: e.key, child: Text(e.value))],
            ),
          IconButton(
            tooltip: 'Switch light and dark theme',
            onPressed: () => widget.onToggle(isDark),
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _hero(),
            _stats(),
            block(
              'about',
              'About',
              'Education, skills and what I am doing now.',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  entry('M.Tech, Computer Science and Engineering', 'GLA University, Mathura · Jul 2026 – Aug 2028'),
                  entry('Diploma in Elementary Education (D.El.Ed)', 'Ramarpit Mahavidhalaya · Sep 2023 – present'),
                  entry('B.Tech, Computational Science', 'Sagar Institute of Technology and Management, Barabanki · Completed Aug 2022 · CGPA 7.8/10'),
                  const SizedBox(height: 8),
                  const Text('Skills', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final s in ['Python', 'SQL', 'Pandas', 'NumPy', 'Matplotlib', 'Power BI', 'Tableau', 'Data cleaning', 'Statistics', 'Machine learning', 'Flutter', 'Dart', 'Firebase', 'Git', 'HTML and CSS'])
                      Chip(label: Text(s), visualDensity: VisualDensity.compact),
                  ]),
                  const SizedBox(height: 20),
                  const Text('Currently', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                  const SizedBox(height: 6),
                  const Text('• Studying M.Tech subjects and preparing for GATE CS; notes are in Documents below.'),
                  const Text('• Idea-to-Visual AI: research in progress.'),
                  const Text('• Reading literature on AI and machine learning for inflation forecasting.'),
                  const Text('• Publishing the weekly newsletter and lessons on YouTube.'),
                ],
              ),
            ),
            block(
              'experience',
              'Experience and certifications',
              'Internships, freelance work and certificates.',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  entry('Data Science with Python intern', 'Maincrafts Technology · Sep – Dec 2025 · Remote'),
                  entry('AI Writing Evaluator and Trainer', 'Outlier · Aug 2024 – Apr 2025 · Freelance, remote'),
                  entry('Flutter App Developer intern', 'GreetsApp · Dec 2021 – Mar 2022'),
                  const SizedBox(height: 8),
                  Wrap(spacing: 16, runSpacing: 16, children: [for (final c in certs) infoCard(c[0], c[1])]),
                ],
              ),
            ),
            block(
              'projects',
              'Projects',
              'Open source on GitHub. Tap a card to open the repository.',
              Wrap(spacing: 16, runSpacing: 16, children: [
                for (final p in projects) infoCard(p[0], p[1], tag: p[2], url: 'https://github.com/sundaramawasthi/' + p[0]),
              ]),
            ),
            block(
              'research',
              'Research',
              'What I am exploring.',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(spacing: 16, runSpacing: 16, children: [
                    infoCard('Idea-to-Visual AI', 'Research in progress.'),
                    infoCard('AI and machine learning for inflation forecasting', 'A literature review of recent work on forecasting inflation with machine learning, deep learning and generative AI.'),
                  ]),
                  const SizedBox(height: 24),
                  const Text('Literature review: papers read', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                  const SizedBox(height: 8),
                  for (final p in papers) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('• ' + p)),
                ],
              ),
            ),
            block(
              'writing',
              'Newsletter',
              'AI/ML Prerequisites Journey: a weekly newsletter on Python, math, NumPy, Pandas and visualisation.',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FilledButton.icon(
                    onPressed: () => openUrl('https://www.linkedin.com/newsletters/ai-ml-prerequisites-journeyai-7411057843367411712/'),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Open the newsletter on LinkedIn'),
                  ),
                  const SizedBox(height: 16),
                  Wrap(spacing: 16, runSpacing: 16, children: [for (final n in newsletter) infoCard(n[0], n[1], url: n[2])]),
                ],
              ),
            ),
            block(
              'videos',
              'YouTube',
              'TechGS with Sundram: Python, data science, quantitative aptitude and civil services topics.',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FilledButton.icon(
                    onPressed: () => openUrl('https://www.youtube.com/@TechGSwithSundram'),
                    icon: const Icon(Icons.play_circle_outline),
                    label: const Text('Open the channel'),
                  ),
                  const SizedBox(height: 16),
                  Wrap(spacing: 16, runSpacing: 16, children: [
                    for (final v in videos) infoCard(v[1], 'Watch on YouTube', tag: 'Video', url: 'https://www.youtube.com/watch?v=' + v[0]),
                  ]),
                ],
              ),
            ),
            block(
              'documents',
              'Documents',
              'My study notes by subject. Open a subject to see its notes.',
              const DocsSection(),
            ),
            block('contact', 'Contact', 'Open to internships and collaboration in AI/ML and data analytics.', const ContactForm()),
            const AdminFooter(),
          ],
        ),
      ),
    );
  }

  Widget _stats() {
    final scheme = Theme.of(context).colorScheme;
    final items = <List<String>>[
      [projects.length.toString(), 'Projects'],
      ['13', 'Newsletter editions'],
      [videos.length.toString(), 'YouTube videos'],
      [certs.length.toString(), 'Certificates'],
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Wrap(spacing: 16, runSpacing: 16, children: [
            for (final i in items)
              SizedBox(
                width: 190,
                child: Card(
                  color: scheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(i[0], style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: scheme.onPrimaryContainer)),
                      Text(i[1], style: TextStyle(color: scheme.onPrimaryContainer)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _hero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Wrap(
            spacing: 40,
            runSpacing: 24,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CircleAvatar(
                radius: 70,
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                child: Text('SA', style: TextStyle(fontSize: 44, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onPrimaryContainer)),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hello, I am', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700, fontSize: 18)),
                    const SizedBox(height: 4),
                    Text('Sundram Awasthi', style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    Text(
                      'M.Tech CSE student at GLA University working on AI/ML and data analytics. I build with Python, SQL and Flutter, write a weekly learning newsletter, teach on YouTube and share my notes openly.',
                      style: TextStyle(fontSize: 18, color: muted),
                    ),
                    const SizedBox(height: 20),
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      FilledButton(onPressed: () => go('documents'), child: const Text('Browse my notes')),
                      OutlinedButton(onPressed: () => openUrl('https://github.com/sundaramawasthi'), child: const Text('GitHub')),
                      OutlinedButton(onPressed: () => openUrl('https://www.linkedin.com/in/sundram-awasthi-97603b20b/'), child: const Text('LinkedIn')),
                      OutlinedButton(onPressed: () => openUrl('https://www.youtube.com/@TechGSwithSundram'), child: const Text('YouTube')),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Documents

class DocsSection extends StatefulWidget {
  const DocsSection({super.key});
  @override
  State<DocsSection> createState() => _DocsSectionState();
}

class _DocsSectionState extends State<DocsSection> {
  String group = 'mtech';
  String query = '';
  Stream<User?>? authS;
  Stream<QuerySnapshot<Map<String, dynamic>>>? subjectsS;
  Stream<QuerySnapshot<Map<String, dynamic>>>? notesS;

  @override
  void initState() {
    super.initState();
    if (fbReady) {
      authS = FirebaseAuth.instance.authStateChanges();
      subjectsS = FirebaseFirestore.instance.collection('subjects').snapshots();
      notesS = FirebaseFirestore.instance.collection('notes').snapshots();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!fbReady) return _body(const [], const [], false);
    return StreamBuilder<User?>(
      stream: authS,
      builder: (c, a) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: subjectsS,
        builder: (c, s) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: notesS,
          builder: (c, n) => _body(s.data?.docs ?? const [], n.data?.docs ?? const [], isAdmin(a.data)),
        ),
      ),
    );
  }

  int _ts(Doc d) {
    final t = d.data()['createdAt'];
    return t is Timestamp ? t.millisecondsSinceEpoch : 1 << 50;
  }

  Widget _body(List<Doc> sd, List<Doc> nd, bool admin) {
    final m = <String, Subj>{for (final s in defaultSubjects) s.id: s};
    for (final d in sd) {
      final x = d.data();
      if (x['hidden'] == true) {
        m.remove(d.id);
        continue;
      }
      final b = m[d.id];
      m[d.id] = Subj(
        d.id,
        (x['group'] ?? b?.group ?? 'mtech') as String,
        (x['title'] ?? b?.title ?? d.id) as String,
        (x['desc'] ?? b?.desc ?? '') as String,
      );
    }
    final byS = <String, List<Doc>>{};
    for (final d in nd) {
      final sid = (d.data()['subjectId'] ?? '') as String;
      (byS[sid] ??= []).add(d);
    }
    for (final l in byS.values) {
      l.sort((a, b) => _ts(b).compareTo(_ts(a)));
    }
    final q = query.trim().toLowerCase();
    final list = m.values.where((s) => s.group == group && (q.isEmpty || (s.title + ' ' + s.desc).toLowerCase().contains(q))).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in groups.entries)
            ChoiceChip(label: Text(e.value), selected: group == e.key, onSelected: (_) => setState(() => group = e.key)),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          width: 360,
          child: TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search subjects', border: OutlineInputBorder(), isDense: true),
            onChanged: (v) => setState(() => query = v),
          ),
        ),
        if (admin)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: FilledButton.tonalIcon(
              onPressed: () => addSubject(context, group),
              icon: const Icon(Icons.add),
              label: const Text('Add subject'),
            ),
          ),
        const SizedBox(height: 12),
        if (list.isEmpty) const Text('No subjects match.'),
        for (final s in list) SubjectTile(subject: s, notes: byS[s.id] ?? const [], admin: admin),
      ],
    );
  }
}

class SubjectTile extends StatelessWidget {
  final Subj subject;
  final List<Doc> notes;
  final bool admin;
  const SubjectTile({super.key, required this.subject, required this.notes, required this.admin});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        title: Text(subject.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subject.desc),
        trailing: Text(notes.isEmpty ? 'no notes yet' : notes.length.toString() + (notes.length == 1 ? ' note' : ' notes')),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (notes.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('Notes for this subject are coming soon.')),
          for (final d in notes)
            ListTile(
              dense: true,
              leading: Icon(d.data()['type'] == 'pdf' ? Icons.picture_as_pdf : Icons.link),
              title: Text((d.data()['title'] ?? 'Untitled') as String),
              subtitle: Text(d.data()['type'] == 'pdf' ? 'PDF' : 'Link'),
              onTap: () => openUrl((d.data()['url'] ?? '') as String),
              trailing: admin ? IconButton(tooltip: 'Delete note', icon: const Icon(Icons.delete_outline), onPressed: () => deleteNote(context, d)) : null,
            ),
          if (admin)
            Wrap(spacing: 8, children: [
              TextButton.icon(onPressed: () => addNote(context, subject.id), icon: const Icon(Icons.note_add_outlined), label: const Text('Add note')),
              TextButton.icon(onPressed: () => editSubject(context, subject), icon: const Icon(Icons.edit_outlined), label: const Text('Edit title')),
              TextButton.icon(onPressed: () => hideSubject(context, subject), icon: const Icon(Icons.visibility_off_outlined), label: const Text('Hide subject')),
            ]),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Admin actions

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

Future<void> editSubject(BuildContext context, Subj s) async {
  final t = TextEditingController(text: s.title);
  final d = TextEditingController(text: s.desc);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Edit subject'),
      content: SizedBox(
        width: 420,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: t, decoration: const InputDecoration(labelText: 'Title')),
          TextField(controller: d, decoration: const InputDecoration(labelText: 'Description')),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
      ],
    ),
  );
  if (ok == true && t.text.trim().isNotEmpty) {
    await FirebaseFirestore.instance
        .collection('subjects')
        .doc(s.id)
        .set({'title': t.text.trim(), 'desc': d.text.trim(), 'group': s.group, 'hidden': false}, SetOptions(merge: true));
  }
}

Future<void> addSubject(BuildContext context, String group) async {
  final t = TextEditingController();
  final d = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Add subject to ' + (groups[group] ?? group)),
      content: SizedBox(
        width: 420,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: t, decoration: const InputDecoration(labelText: 'Title')),
          TextField(controller: d, decoration: const InputDecoration(labelText: 'Description')),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
      ],
    ),
  );
  if (ok == true && t.text.trim().isNotEmpty) {
    final id = 'custom-' + DateTime.now().millisecondsSinceEpoch.toString();
    await FirebaseFirestore.instance
        .collection('subjects')
        .doc(id)
        .set({'title': t.text.trim(), 'desc': d.text.trim(), 'group': group, 'hidden': false});
  }
}

Future<void> hideSubject(BuildContext context, Subj s) async {
  if (await confirm(context, 'Hide "' + s.title + '" from the site? Its notes are kept.')) {
    await FirebaseFirestore.instance.collection('subjects').doc(s.id).set({'hidden': true}, SetOptions(merge: true));
  }
}

Future<void> deleteNote(BuildContext context, Doc d) async {
  if (!await confirm(context, 'Delete this note? This cannot be undone.')) return;
  final p = d.data()['storagePath'];
  if (p is String && p.isNotEmpty) {
    try {
      await FirebaseStorage.instance.ref(p).delete();
    } catch (_) {}
  }
  await d.reference.delete();
}

Future<void> addNote(BuildContext context, String subjectId) async {
  final title = TextEditingController();
  final url = TextEditingController();
  String mode = 'link';
  PlatformFile? file;
  bool busy = false;
  String? err;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: const Text('Add note'),
        content: SizedBox(
          width: 440,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'link', label: Text('Link'), icon: Icon(Icons.link)),
                ButtonSegment(value: 'pdf', label: Text('Upload PDF'), icon: Icon(Icons.upload_file)),
              ],
              selected: {mode},
              onSelectionChanged: (v) => set(() => mode = v.first),
            ),
            const SizedBox(height: 12),
            if (mode == 'link')
              TextField(controller: url, decoration: const InputDecoration(labelText: 'Link (GitHub, Drive or any web address)'))
            else
              Row(children: [
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf'], withData: true);
                          if (r != null && r.files.isNotEmpty) set(() => file = r.files.first);
                        },
                  child: const Text('Choose PDF'),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(file?.name ?? 'No file chosen', overflow: TextOverflow.ellipsis)),
              ]),
            if (busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(err!, style: const TextStyle(color: Colors.red))),
          ]),
        ),
        actions: [
          TextButton(onPressed: busy ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    final t = title.text.trim();
                    if (t.isEmpty) {
                      set(() => err = 'Enter a title.');
                      return;
                    }
                    set(() {
                      busy = true;
                      err = null;
                    });
                    try {
                      final data = <String, dynamic>{
                        'subjectId': subjectId,
                        'title': t,
                        'createdAt': FieldValue.serverTimestamp(),
                      };
                      if (mode == 'link') {
                        final u = url.text.trim();
                        if (!u.startsWith('http')) throw 'Enter a full web address starting with http.';
                        data['type'] = 'link';
                        data['url'] = u;
                      } else {
                        final f = file;
                        if (f == null || f.bytes == null) throw 'Choose a PDF first.';
                        final path = 'notes/' + subjectId + '/' + DateTime.now().millisecondsSinceEpoch.toString() + '-' + f.name;
                        final ref = FirebaseStorage.instance.ref(path);
                        await ref.putData(f.bytes!, SettableMetadata(contentType: 'application/pdf'));
                        data['type'] = 'pdf';
                        data['url'] = await ref.getDownloadURL();
                        data['storagePath'] = path;
                      }
                      await FirebaseFirestore.instance.collection('notes').add(data);
                      if (ctx.mounted) Navigator.pop(ctx);
                    } catch (e) {
                      set(() {
                        busy = false;
                        err = e.toString();
                      });
                    }
                  },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------- Contact and admin footer

class ContactForm extends StatefulWidget {
  const ContactForm({super.key});
  @override
  State<ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends State<ContactForm> {
  final name = TextEditingController();
  final email = TextEditingController();
  final msg = TextEditingController();
  String status = '';
  bool busy = false;

  Future<void> send() async {
    if (name.text.trim().isEmpty || !email.text.contains('@') || msg.text.trim().isEmpty) {
      setState(() => status = 'Please fill in your name, a valid email and a message.');
      return;
    }
    if (!fbReady) {
      await openUrl('mailto:' + adminEmail + '?subject=' + Uri.encodeComponent('Portfolio message from ' + name.text.trim()) + '&body=' + Uri.encodeComponent(msg.text.trim()));
      return;
    }
    setState(() {
      busy = true;
      status = '';
    });
    try {
      await FirebaseFirestore.instance.collection('messages').add({
        'name': name.text.trim(),
        'email': email.text.trim(),
        'message': msg.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      name.clear();
      email.clear();
      msg.clear();
      setState(() => status = 'Thank you, your message was sent.');
    } catch (_) {
      setState(() => status = 'Could not send. Please email ' + adminEmail + ' instead.');
    } finally {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(controller: name, maxLength: 100, decoration: const InputDecoration(labelText: 'Your name', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        TextField(controller: email, maxLength: 150, decoration: const InputDecoration(labelText: 'Your email', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        TextField(controller: msg, maxLength: 2000, minLines: 4, maxLines: 8, decoration: const InputDecoration(labelText: 'Message', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          FilledButton(onPressed: busy ? null : send, child: const Text('Send message')),
          TextButton(onPressed: () => openUrl('mailto:' + adminEmail), child: Text(adminEmail)),
          TextButton(onPressed: () => openUrl('https://www.linkedin.com/in/sundram-awasthi-97603b20b/'), child: const Text('LinkedIn')),
        ]),
        if (status.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(status)),
      ]),
    );
  }
}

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
            const Text('Sign in with the admin Google account to manage subjects and notes.'),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: Colors.red))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              try {
                await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
                if (ctx.mounted) Navigator.pop(ctx);
              } on FirebaseAuthException catch (e) {
                set(() => err = e.message ?? e.code);
              }
            },
            child: const Text('Sign in with Google'),
          ),
        ],
      ),
    ),
  );
}

class AdminFooter extends StatelessWidget {
  const AdminFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        const Text('© 2026 Sundram Awasthi. Notes are shared for learning; please credit the source.'),
        if (fbReady)
          StreamBuilder<User?>(
            stream: FirebaseAuth.instance.authStateChanges(),
            builder: (c, s) {
              final u = s.data;
              if (u == null) return TextButton(onPressed: () => loginDialog(context), child: const Text('Admin login'));
              return TextButton(onPressed: () => FirebaseAuth.instance.signOut(), child: Text('Sign out (' + (u.email ?? '') + ')'));
            },
          ),
      ]),
    );
  }
}
