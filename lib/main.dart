import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'admin.dart';
import 'autobiography.dart';
import 'data.dart';
import 'docs.dart';
import 'firebase_config.dart';
import 'inbox.dart';
import 'store.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  VisibilityDetectorController.instance.updateInterval = const Duration(milliseconds: 60);
  if (firebaseConfigured) {
    try {
      await Firebase.initializeApp(options: firebaseOptions);
      fbReady = true;
    } catch (_) {}
  }
  runApp(const PortfolioApp());
}

class PortfolioApp extends StatefulWidget {
  const PortfolioApp({super.key});
  @override
  State<PortfolioApp> createState() => _PortfolioAppState();
}

class _PortfolioAppState extends State<PortfolioApp> {
  ThemeMode mode = ThemeMode.system;

  ThemeData _theme(Brightness b) {
    final cs = ColorScheme.fromSeed(seedColor: const Color(0xFF4F46E5), brightness: b, tertiary: const Color(0xFF06B6D4));
    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: cs.surface,
      appBarTheme: AppBarTheme(backgroundColor: cs.surface.withValues(alpha: 0.92), scrolledUnderElevation: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sundram Awasthi | Portfolio',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: mode,
      home: HomePage(onToggle: (bool isDark) => setState(() => mode = isDark ? ThemeMode.light : ThemeMode.dark)),
    );
  }
}

const navItems = <String, String>{
  'about': 'About',
  'achievements': 'Achievements',
  'experience': 'Experience',
  'research': 'Research',
  'projects': 'Projects',
  'writing': 'Newsletter',
  'videos': 'YouTube',
  'documents': 'Documents',
  'autobiography': 'Autobiography',
  'contact': 'Contact',
};

const groupIcons = <String, IconData>{
  'mtech': Icons.school,
  'gate_cs': Icons.memory,
  'gate_da': Icons.insights,
  'net': Icons.menu_book,
};

class HomePage extends StatefulWidget {
  final void Function(bool isDark) onToggle;
  const HomePage({super.key, required this.onToggle});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final keys = <String, GlobalKey>{for (final k in navItems.keys) k: GlobalKey()};
  final scroll = ScrollController();
  final progress = ValueNotifier<double>(0);
  final showTop = ValueNotifier<bool>(false);
  String projectFilter = 'All';
  String videoFilter = 'All';
  String group = 'mtech';
  String query = '';
  Stream<User?>? authS;
  Stream<QS>? itemsS, siteS, subjS, notesS;

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      final p = scroll.position;
      progress.value = p.maxScrollExtent <= 0 ? 0 : (p.pixels / p.maxScrollExtent).clamp(0.0, 1.0).toDouble();
      showTop.value = p.pixels > 700;
    });
    if (fbReady) {
      final db = FirebaseFirestore.instance;
      authS = FirebaseAuth.instance.authStateChanges();
      itemsS = db.collection('items').snapshots();
      siteS = db.collection('site').snapshots();
      subjS = db.collection('subjects').snapshots();
      notesS = db.collection('files').snapshots();
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    progress.dispose();
    showTop.dispose();
    super.dispose();
  }

  void go(String id) {
    if (id == 'autobiography') {
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AutobiographyPage()));
      return;
    }
    final c = keys[id]?.currentContext;
    if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 800), curve: Curves.easeInOutCubic);
  }

  void toTop() => scroll.animateTo(0, duration: const Duration(milliseconds: 800), curve: Curves.easeInOutCubic);

  ColorScheme get cs => Theme.of(context).colorScheme;

  @override
  Widget build(BuildContext context) {
    if (!fbReady) return page(Site.build(const [], const [], const [], const [], false));
    return StreamBuilder<User?>(
      stream: authS,
      builder: (c, a) => StreamBuilder<QS>(
        stream: itemsS,
        builder: (c, i) => StreamBuilder<QS>(
          stream: siteS,
          builder: (c, s) => StreamBuilder<QS>(
            stream: subjS,
            builder: (c, sj) => StreamBuilder<QS>(
              stream: notesS,
              builder: (c, n) => page(Site.build(
                i.data?.docs ?? const [],
                s.data?.docs ?? const [],
                sj.data?.docs ?? const [],
                n.data?.docs ?? const [],
                isAdmin(a.data),
              )),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- Page shell

  Widget page(Site s) {
    final wide = MediaQuery.sizeOf(context).width > 1380;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final initials = s.t('name').split(' ').where((w) => w.isNotEmpty).map((w) => w[0]).take(2).join().toUpperCase();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: InkWell(
          onTap: toTop,
          borderRadius: BorderRadius.circular(10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: LinearGradient(colors: [cs.primary, cs.tertiary]),
              ),
              child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
            ),
            const SizedBox(width: 10),
            Flexible(child: Text(s.t('name'), overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800))),
          ]),
        ),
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
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              transitionBuilder: (c, a) => RotationTransition(turns: a, child: FadeTransition(opacity: a, child: c)),
              child: Icon(isDark ? Icons.light_mode : Icons.dark_mode, key: ValueKey<bool>(isDark)),
            ),
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: ValueListenableBuilder<double>(
            valueListenable: progress,
            builder: (c, v, _) => LinearProgressIndicator(value: v, minHeight: 3, backgroundColor: Colors.transparent),
          ),
        ),
      ),
      floatingActionButton: ValueListenableBuilder<bool>(
        valueListenable: showTop,
        builder: (c, v, _) => AnimatedScale(
          scale: v ? 1 : 0,
          duration: const Duration(milliseconds: 250),
          child: FloatingActionButton.small(onPressed: toTop, tooltip: 'Back to top', child: const Icon(Icons.arrow_upward)),
        ),
      ),
      body: SingleChildScrollView(
        controller: scroll,
        child: Column(children: [
          if (s.admin) adminBanner(s),
          hero(s, initials),
          stats(s),
          about(s),
          achievements(s),
          experience(s),
          research(s),
          certificates(s),
          projects(s),
          newsletter(s),
          videos(s),
          documents(s),
          contact(s),
          footer(s),
        ]),
      ),
    );
  }

  Widget adminBanner(Site s) {
    return Container(
      width: double.infinity,
      color: cs.tertiaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Icon(Icons.admin_panel_settings, color: cs.onTertiaryContainer),
        Text(
          'Admin mode: use the pencil and bin on any card, the Add buttons on each section, and Edit profile at the top.',
          style: TextStyle(color: cs.onTertiaryContainer),
        ),
        FilledButton.tonalIcon(onPressed: () => editProfile(context, s), icon: const Icon(Icons.person), label: const Text('Edit profile')),
        FilledButton.tonalIcon(onPressed: () => openInbox(context), icon: const Icon(Icons.inbox), label: const Text('Messages')),
        TextButton(onPressed: () => FirebaseAuth.instance.signOut(), child: const Text('Sign out')),
      ]),
    );
  }

  Widget section(Site s, String id, IconData icon, Widget child, {bool tint = false, VoidCallback? onAdd, String addLabel = 'Add', String? headingId}) {
    final hid = headingId ?? id;
    final sub = s.t('sec_' + hid + '_s');
    return Container(
      key: headingId == null ? keys[id] : null,
      width: double.infinity,
      color: tint ? cs.primary.withValues(alpha: 0.035) : null,
      padding: EdgeInsets.symmetric(vertical: headingId == null ? 64 : 0, horizontal: headingId == null ? 20 : 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Reveal(
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(colors: [cs.primary, cs.tertiary]),
                    boxShadow: [BoxShadow(color: cs.primary.withValues(alpha: 0.3), blurRadius: 18, offset: const Offset(0, 8))],
                  ),
                  child: Icon(icon, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      s.t('sec_' + hid + '_t'),
                      style: (headingId == null ? Theme.of(context).textTheme.headlineMedium : Theme.of(context).textTheme.titleLarge)?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(sub, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 15))),
                    const Padding(padding: EdgeInsets.only(top: 10), child: GrowBar()),
                  ]),
                ),
              ]),
            ),
            if (s.admin)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  if (onAdd != null) FilledButton.tonalIcon(onPressed: onAdd, icon: const Icon(Icons.add), label: Text(addLabel)),
                  OutlinedButton.icon(onPressed: () => editHeading(context, s, hid), icon: const Icon(Icons.title), label: const Text('Edit heading')),
                ]),
              ),
            const SizedBox(height: 28),
            child,
          ]),
        ),
      ),
    );
  }

  VoidCallback? _edit(Site s, Item i) => s.admin ? () => editItem(context, s, i.section, item: i) : null;
  VoidCallback? _del(Site s, Item i) => s.admin ? () => deleteItem(context, i) : null;
  VoidCallback? _open(String url) => url.isEmpty ? null : () => openUrl(url);

  List<Widget> cards(Site s, List<Item> items, IconData icon, {bool play = false, double aspect = 16 / 9, String footer = ''}) => [
        for (final i in items)
          GridCard(
            title: i.title,
            subtitle: i.subtitle,
            body: i.body,
            tag: i.tag,
            img: i.img.isNotEmpty ? i.img : (play ? ytThumb(i.url) : ''),
            icon: icon,
            seed: seedOf(i.id),
            play: play,
            aspect: aspect,
            footer: i.url.isNotEmpty ? footer : '',
            onTap: _open(i.url) ?? (s.fileCount('item:' + i.id) > 0 ? () => openDocuments(context, owner: 'item:' + i.id, title: i.title, admin: s.admin) : null),
            onEdit: _edit(s, i),
            onDelete: _del(s, i),
            files: s.fileCount('item:' + i.id),
            onFiles: (s.admin || s.fileCount('item:' + i.id) > 0) ? () => openDocuments(context, owner: 'item:' + i.id, title: i.title, admin: s.admin) : null,
          ),
      ];

  Widget emptyNote(String text) => Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(text, style: TextStyle(color: cs.onSurfaceVariant)));

  Widget filterChips(List<String> tags, String current, void Function(String) pick) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        for (final t in ['All', ...tags])
          ChoiceChip(label: Text(t), selected: current == t, onSelected: (_) => setState(() => pick(t))),
      ]),
    );
  }

  // ---------------------------------------------------------------- Hero and stats

  Widget hero(Site s, String initials) {
    return HeroBackdrop(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 72, horizontal: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: LayoutBuilder(builder: (c, box) {
              final wide = box.maxWidth > 820;
              final text = heroText(s, wide);
              final avatar = Reveal(delayMs: 200, child: AvatarRing(photo: s.t('photo'), initials: initials, size: wide ? 300 : 210));
              return wide
                  ? Row(children: [Expanded(child: text), const SizedBox(width: 48), avatar])
                  : Column(children: [avatar, const SizedBox(height: 32), text]);
            }),
          ),
        ),
      ),
    );
  }

  Widget heroText(Site s, bool wide) {
    final roles = s.csv('roles');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Reveal(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(99)),
          child: Text(s.t('greeting'), style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w700)),
        ),
      ),
      const SizedBox(height: 14),
      Reveal(
        delayMs: 120,
        child: ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => LinearGradient(colors: [cs.primary, cs.tertiary, const Color(0xFFEC4899)]).createShader(r),
          child: Text(s.t('name'), style: TextStyle(fontSize: wide ? 60 : 40, fontWeight: FontWeight.w900, height: 1.05, letterSpacing: -1)),
        ),
      ),
      const SizedBox(height: 12),
      if (roles.isNotEmpty)
        Reveal(
          delayMs: 220,
          child: SizedBox(
            height: 34,
            child: RotatingText(words: roles, style: TextStyle(fontSize: wide ? 24 : 19, fontWeight: FontWeight.w700, color: cs.onSurface)),
          ),
        ),
      const SizedBox(height: 14),
      Reveal(
        delayMs: 320,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Text(s.t('bio'), style: TextStyle(fontSize: 17, height: 1.55, color: cs.onSurfaceVariant)),
        ),
      ),
      const SizedBox(height: 24),
      Reveal(
        delayMs: 420,
        child: Wrap(spacing: 10, runSpacing: 10, children: [
          FilledButton.icon(onPressed: () => go('documents'), icon: const Icon(Icons.menu_book), label: const Text('Browse my notes')),
          FilledButton.tonalIcon(onPressed: () => go('projects'), icon: const Icon(Icons.rocket_launch), label: const Text('View projects')),
          OutlinedButton.icon(onPressed: () => openUrl(s.t('github')), icon: const Icon(Icons.code), label: const Text('GitHub')),
          OutlinedButton.icon(onPressed: () => openUrl(s.t('linkedin')), icon: const Icon(Icons.work_outline), label: const Text('LinkedIn')),
          OutlinedButton.icon(onPressed: () => openUrl(s.t('youtube')), icon: const Icon(Icons.play_circle_outline), label: const Text('YouTube')),
          if (s.admin) FilledButton.icon(onPressed: () => editProfile(context, s), icon: const Icon(Icons.edit), label: const Text('Edit profile')),
        ]),
      ),
    ]);
  }

  Widget stats(Site s) {
    final items = <List<Object>>[
      [s.of('projects').length, 'Projects', Icons.rocket_launch],
      [s.of('newsletter').length + s.of('knowwithme').length, 'Newsletter editions', Icons.auto_stories],
      [s.of('videos').length, 'YouTube videos', Icons.smart_display],
      [s.of('certs').length, 'Certificates', Icons.workspace_premium],
      [s.subjects.length, 'Study subjects', Icons.menu_book],
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: grid(minWidth: 190, gap: 16, [
            for (final i in items)
              Hover(
                builder: (h) => AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      colors: h ? [cs.primary, cs.tertiary] : [cs.primaryContainer, cs.surfaceContainerHigh],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Row(children: [
                    Icon(i[2] as IconData, size: 30, color: h ? Colors.white : cs.primary),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        CountUp(value: i[0] as int, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: h ? Colors.white : cs.onPrimaryContainer)),
                        Text(i[1] as String, style: TextStyle(color: h ? Colors.white : cs.onSurfaceVariant)),
                      ]),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- Sections

  Widget skillsRibbon(Site s) {
    final skills = s.csv('skills');
    if (skills.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Marquee(
        speed: 45,
        children: [
          for (var k = 0; k < skills.length; k++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                gradient: LinearGradient(colors: coverGradients[k % coverGradients.length]),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.auto_awesome, size: 16, color: Colors.white),
                const SizedBox(width: 6),
                Text(skills[k], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              ]),
            ),
        ],
      ),
    );
  }

  Widget achievements(Site s) {
    return section(
      s,
      'achievements',
      Icons.emoji_events,
      tint: true,
      onAdd: () => editItem(context, s, 'achievements'),
      addLabel: 'Add achievement',
      grid(cards(s, s.of('achievements'), Icons.emoji_events, aspect: 2.6, footer: 'View')),
    );
  }

  Widget about(Site s) {
    final skills = s.csv('skills');
    final now = s.lines('currently');
    return section(
      s,
      'about',
      Icons.person,
      onAdd: () => editItem(context, s, 'education'),
      addLabel: 'Add education',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        grid(cards(s, s.of('education'), Icons.school, aspect: 2.6)),
        const SizedBox(height: 28),
        grid(minWidth: 420, [
          _panel('Skills', Icons.bolt, Wrap(spacing: 8, runSpacing: 8, children: [
            for (var k = 0; k < skills.length; k++)
              Reveal(
                delayMs: k * 40,
                child: Hover(
                  scale: 1.08,
                  builder: (h) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: h ? cs.primary : cs.secondaryContainer,
                    ),
                    child: Text(skills[k], style: TextStyle(fontWeight: FontWeight.w600, color: h ? Colors.white : cs.onSecondaryContainer)),
                  ),
                ),
              ),
          ])),
          _panel('Currently', Icons.trending_up, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final l in now)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.arrow_right_alt, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l, style: const TextStyle(height: 1.4))),
                ]),
              ),
          ])),
        ]),
      ]),
    );
  }

  Widget _panel(String title, IconData icon, Widget child) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: cs.primary),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        ]),
        const SizedBox(height: 14),
        child,
      ]),
    );
  }

  Widget experience(Site s) {
    return section(
      s,
      'experience',
      Icons.work,
      onAdd: () => editItem(context, s, 'experience'),
      addLabel: 'Add experience',
      grid(cards(s, s.of('experience'), Icons.work, aspect: 2.4)),
    );
  }

  Widget certificates(Site s) {
    return section(
      s,
      'certs',
      Icons.workspace_premium,
      onAdd: () => editItem(context, s, 'certs'),
      addLabel: 'Add certificate',
      grid(minWidth: 260, cards(s, s.of('certs'), Icons.workspace_premium, aspect: 2.4, footer: 'View credential')),
    );
  }

  Widget projects(Site s) {
    final all = s.of('projects');
    final tags = <String>{for (final p in all) if (p.tag.isNotEmpty) p.tag}.toList();
    final shown = projectFilter == 'All' ? all : all.where((p) => p.tag == projectFilter).toList();
    return section(
      s,
      'projects',
      Icons.rocket_launch,
      tint: true,
      onAdd: () => editItem(context, s, 'projects'),
      addLabel: 'Add project',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        filterChips(tags, projectFilter, (t) => projectFilter = t),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: KeyedSubtree(
            key: ValueKey<String>(projectFilter + shown.length.toString()),
            child: shown.isEmpty ? emptyNote('No projects in this category yet.') : grid(cards(s, shown, Icons.code, footer: 'Open project')),
          ),
        ),
      ]),
    );
  }

  Widget research(Site s) {
    return section(
      s,
      'research',
      Icons.science,
      onAdd: () => editItem(context, s, 'research'),
      addLabel: 'Add research',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        grid(minWidth: 420, cards(s, s.of('research'), Icons.science, aspect: 2.6)),
        const SizedBox(height: 48),
        section(
          s,
          'research',
          Icons.article,
          headingId: 'papers',
          onAdd: () => editItem(context, s, 'papers'),
          addLabel: 'Add paper',
          grid(minWidth: 320, cards(s, s.of('papers'), Icons.article, aspect: 3.2)),
        ),
      ]),
    );
  }

  Widget newsletter(Site s) {
    return section(
      s,
      'writing',
      Icons.auto_stories,
      tint: true,
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final n in [
          ['newsletter', 'newsletterUrl', Icons.psychology, true, 0],
          ['knowwithme', 'knowwithmeUrl', Icons.public, true, 1],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Reveal(
              child: NewsletterPanel(
                title: s.t('sec_' + (n[0] as String) + '_t'),
                subtitle: s.t('sec_' + (n[0] as String) + '_s'),
                url: s.t(n[1] as String),
                icon: n[2] as IconData,
                colors: coverGradients[(n[4] as int) == 0 ? 0 : 6],
                initiallyOpen: n[3] as bool,
                count: s.of(n[0] as String).length,
                cards: cards(s, s.of(n[0] as String), n[2] as IconData, aspect: 2.2, footer: 'Read the article'),
                adminActions: s.admin
                    ? [
                        FilledButton.tonalIcon(onPressed: () => editItem(context, s, n[0] as String), icon: const Icon(Icons.add), label: const Text('Add edition')),
                        OutlinedButton.icon(onPressed: () => editHeading(context, s, n[0] as String), icon: const Icon(Icons.title), label: const Text('Edit name')),
                      ]
                    : const <Widget>[],
              ),
            ),
          ),
      ]),
    );
  }

  Widget videos(Site s) {
    final all = s.of('videos');
    final tags = <String>{for (final v in all) if (v.tag.isNotEmpty) v.tag}.toList();
    final shown = videoFilter == 'All' ? all : all.where((v) => v.tag == videoFilter).toList();
    return section(
      s,
      'videos',
      Icons.smart_display,
      onAdd: () => editItem(context, s, 'videos'),
      addLabel: 'Add video',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF0033), foregroundColor: Colors.white),
          onPressed: () => openUrl(s.t('youtube')),
          icon: const Icon(Icons.play_circle_fill),
          label: const Text('Open the channel'),
        ),
        const SizedBox(height: 20),
        filterChips(tags, videoFilter, (t) => videoFilter = t),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: KeyedSubtree(
            key: ValueKey<String>(videoFilter + shown.length.toString()),
            child: shown.isEmpty ? emptyNote('No videos in this topic yet.') : grid(minWidth: 280, cards(s, shown, Icons.smart_display, play: true)),
          ),
        ),
      ]),
    );
  }

  Widget documents(Site s) {
    final q = query.trim().toLowerCase();
    final list = s.subjects.where((x) => x.group == group && (q.isEmpty || (x.title + ' ' + x.desc).toLowerCase().contains(q))).toList();
    return section(
      s,
      'documents',
      Icons.menu_book,
      tint: true,
      onAdd: () => editSubject(context, s, group: group),
      addLabel: 'Add subject',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (final e in groups.entries)
            ChoiceChip(
              avatar: Icon(groupIcons[e.key], size: 18),
              label: Text(e.value + ' (' + s.subjects.where((x) => x.group == e.key).length.toString() + ')'),
              selected: group == e.key,
              onSelected: (_) => setState(() => group = e.key),
            ),
          SizedBox(
            width: 300,
            child: TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search subjects', border: OutlineInputBorder(), isDense: true),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
        ]),
        const SizedBox(height: 24),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: KeyedSubtree(
            key: ValueKey<String>(group + q + list.length.toString()),
            child: list.isEmpty
                ? emptyNote('No subjects match.')
                : grid(minWidth: 260, [
                    for (final x in list)
                      GridCard(
                        title: x.title,
                        body: x.desc,
                        tag: groups[x.group] ?? '',
                        img: x.img,
                        icon: groupIcons[x.group] ?? Icons.menu_book,
                        seed: seedOf(x.id),
                        aspect: 2.4,
                        footer: s.fileCount('subj:' + x.id) == 0 ? (s.admin ? 'Open to add notes' : 'Notes coming soon') : (s.fileCount('subj:' + x.id).toString() + ' files · open'),
                        onTap: () => openDocuments(context, owner: 'subj:' + x.id, title: x.title, admin: s.admin),
                        files: s.fileCount('subj:' + x.id),
                        onFiles: () => openDocuments(context, owner: 'subj:' + x.id, title: x.title, admin: s.admin),
                        onEdit: s.admin ? () => editSubject(context, s, s: x) : null,
                        onDelete: s.admin ? () => hideSubject(context, x) : null,
                      ),
                  ]),
          ),
        ),
      ]),
    );
  }

  Widget contact(Site s) {
    return section(
      s,
      'contact',
      Icons.mail,
      grid(minWidth: 420, [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(20)),
          child: ContactForm(email: s.t('email')),
        ),
        Column(children: [
          for (final c in [
            [Icons.alternate_email, 'Email', s.t('email'), 'mailto:' + s.t('email')],
            [Icons.work_outline, 'LinkedIn', 'Connect with me', s.t('linkedin')],
            [Icons.code, 'GitHub', 'See my code', s.t('github')],
            [Icons.smart_display, 'YouTube', 'TechGS with Sundram', s.t('youtube')],
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Hover(
                onTap: () => openUrl(c[3] as String),
                builder: (h) => AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: h ? cs.primaryContainer : cs.surfaceContainerLow,
                  ),
                  child: Row(children: [
                    CircleAvatar(backgroundColor: cs.primary, foregroundColor: Colors.white, child: Icon(c[0] as IconData)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(c[1] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(c[2] as String, style: TextStyle(color: cs.onSurfaceVariant)),
                      ]),
                    ),
                    AnimatedSlide(
                      offset: h ? const Offset(0.2, 0) : Offset.zero,
                      duration: const Duration(milliseconds: 220),
                      child: const Icon(Icons.arrow_forward),
                    ),
                  ]),
                ),
              ),
            ),
        ]),
      ]),
    );
  }

  Widget footer(Site s) {
    final u = fbReady ? FirebaseAuth.instance.currentUser : null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: cs.outlineVariant))),
      child: Column(children: [
        Text(s.t('footer'), textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
        const SizedBox(height: 6),
        if (fbReady && u == null) TextButton(onPressed: () => loginDialog(context), child: const Text('Admin login')),
        if (fbReady && u != null)
          TextButton(
            onPressed: () => FirebaseAuth.instance.signOut(),
            child: Text('Sign out (' + (u.email ?? '') + (s.admin ? ')' : ', not an admin)')),
          ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- Newsletter panel

class NewsletterPanel extends StatefulWidget {
  final String title, subtitle, url;
  final int count;
  final IconData icon;
  final List<Color> colors;
  final List<Widget> cards;
  final List<Widget> adminActions;
  final bool initiallyOpen;
  const NewsletterPanel({
    super.key,
    required this.title,
    required this.subtitle,
    required this.url,
    required this.count,
    required this.icon,
    required this.colors,
    required this.cards,
    this.adminActions = const <Widget>[],
    this.initiallyOpen = false,
  });
  @override
  State<NewsletterPanel> createState() => _NewsletterPanelState();
}

class _NewsletterPanelState extends State<NewsletterPanel> {
  late bool open = widget.initiallyOpen;
  final sc = ScrollController();

  @override
  void dispose() {
    sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
        boxShadow: [BoxShadow(color: widget.colors.first.withValues(alpha: open ? 0.25 : 0.1), blurRadius: open ? 30 : 14, offset: const Offset(0, 10))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => setState(() => open = !open),
            child: Ink(
              decoration: BoxDecoration(gradient: LinearGradient(colors: widget.colors, begin: Alignment.topLeft, end: Alignment.bottomRight)),
              padding: const EdgeInsets.all(22),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.2)),
                  child: Icon(widget.icon, color: Colors.white, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 21)),
                    if (widget.subtitle.isNotEmpty)
                      Padding(padding: const EdgeInsets.only(top: 4), child: Text(widget.subtitle, style: TextStyle(color: Colors.white.withValues(alpha: 0.85)))),
                    const SizedBox(height: 10),
                    Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(99)),
                        child: Text(widget.count.toString() + ' editions', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: widget.colors.first),
                        onPressed: () => openUrl(widget.url),
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: const Text('Subscribe'),
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: open ? 'Close' : 'Open',
                  child: AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 350),
                    child: const Icon(Icons.expand_more, color: Colors.white, size: 36),
                  ),
                ),
              ]),
            ),
          ),
        ),
        if (widget.adminActions.isNotEmpty)
          Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 0), child: Wrap(spacing: 8, runSpacing: 8, children: widget.adminActions)),
        AnimatedSize(
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child: open
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
                  child: Scrollbar(
                    controller: sc,
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      controller: sc,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        for (var i = 0; i < widget.cards.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(right: 16),
                            child: SizedBox(width: 300, child: Reveal(delayMs: (i % 4) * 90, child: widget.cards[i])),
                          ),
                      ]),
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- Contact form

class ContactForm extends StatefulWidget {
  final String email;
  const ContactForm({super.key, required this.email});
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
      await openUrl('mailto:' + widget.email + '?subject=' + Uri.encodeComponent('Portfolio message from ' + name.text.trim()) + '&body=' + Uri.encodeComponent(msg.text.trim()));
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
      setState(() => status = 'Could not send. Please email ' + widget.email + ' instead.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Send me a message', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      const SizedBox(height: 14),
      TextField(controller: name, maxLength: 100, decoration: const InputDecoration(labelText: 'Your name', border: OutlineInputBorder())),
      const SizedBox(height: 6),
      TextField(controller: email, maxLength: 150, decoration: const InputDecoration(labelText: 'Your email', border: OutlineInputBorder())),
      const SizedBox(height: 6),
      TextField(controller: msg, maxLength: 2000, minLines: 4, maxLines: 8, decoration: const InputDecoration(labelText: 'Message', border: OutlineInputBorder())),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: busy ? null : send, icon: const Icon(Icons.send), label: const Text('Send message')),
      if (status.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(status)),
    ]);
  }
}
