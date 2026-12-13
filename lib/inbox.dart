import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'admin.dart';
import 'ui.dart';

/// Admin-only inbox for messages sent through the contact form.
Future<void> openInbox(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 640),
        child: const _Inbox(),
      ),
    ),
  );
}

String _when(Timestamp? t) {
  if (t == null) return '';
  final d = t.toDate().toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

class _Inbox extends StatelessWidget {
  const _Inbox();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final q = FirebaseFirestore.instance.collection('messages').orderBy('createdAt', descending: true).limit(200);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
        child: Row(children: [
          Icon(Icons.inbox, color: cs.primary),
          const SizedBox(width: 10),
          const Expanded(child: Text('Messages', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
          IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
        ]),
      ),
      const Divider(height: 1),
      Flexible(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: q.snapshots(),
          builder: (context, snap) {
            if (snap.hasError) {
              return const Padding(padding: EdgeInsets.all(24), child: Text('Could not load messages. Make sure you are signed in as admin.'));
            }
            if (!snap.hasData) {
              return const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()));
            }
            final docs = snap.data!.docs;
            if (docs.isEmpty) {
              return const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('No messages yet.')));
            }
            return ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.all(12),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final d = docs[i];
                final m = d.data();
                final name = (m['name'] ?? '').toString();
                final email = (m['email'] ?? '').toString();
                final text = (m['message'] ?? '').toString();
                final ts = m['createdAt'] is Timestamp ? m['createdAt'] as Timestamp : null;
                return Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(name.isEmpty ? '(no name)' : name, style: const TextStyle(fontWeight: FontWeight.w700))),
                        Text(_when(ts), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                        IconButton(
                          tooltip: 'Reply by email',
                          icon: const Icon(Icons.reply),
                          onPressed: email.isEmpty ? null : () => openUrl('mailto:' + email + '?subject=' + Uri.encodeComponent('Re: your message on my portfolio')),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (!await confirm(context, 'Delete this message from ' + (name.isEmpty ? 'this sender' : name) + '?')) return;
                            await d.reference.delete();
                          },
                        ),
                      ]),
                      if (email.isNotEmpty) SelectableText(email, style: TextStyle(color: cs.primary)),
                      const SizedBox(height: 6),
                      SelectableText(text),
                    ]),
                  ),
                );
              },
            );
          },
        ),
      ),
    ]);
  }
}
