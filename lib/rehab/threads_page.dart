import 'package:flutter/material.dart';

import 'store.dart';
import 'theme.dart';
import 'threads.dart';

void openThreads(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ThreadsPage()));
}

/// Opens the "start a thread" sheet, optionally pre-filled. Returns the thread
/// that was posted, or null if the user cancelled.
Future<Thread?> showNewThreadSheet(
  BuildContext context,
  RehabStore store, {
  String sport = 'General',
  String title = '',
  String body = '',
}) => showModalBottomSheet<Thread>(
  context: context,
  isScrollControlled: true,
  backgroundColor: kCard,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  builder: (_) => _NewThreadSheet(store: store, initialSport: sport, initialTitle: title, initialBody: body),
);

/// Lets the user review, edit and post a summary of what they just did.
Future<void> shareToThreads(BuildContext context, {required String title, required String body}) async {
  final store = RehabScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final nav = Navigator.of(context);
  await store.threads.ensureLoaded();
  if (!context.mounted) return;
  final made = await showNewThreadSheet(context, store, sport: 'Rehab & recovery', title: title, body: body);
  if (made == null) return;
  messenger.showSnackBar(SnackBar(
    content: const Text('Shared to Threads'),
    action: SnackBarAction(
      label: 'View',
      onPressed: () => nav.push(MaterialPageRoute<void>(builder: (_) => ThreadPage(id: made.id))),
    ),
  ));
}

String _me(RehabStore s) => s.name.trim().isEmpty ? 'Athlete' : s.name.trim();

class ThreadsPage extends StatefulWidget {
  const ThreadsPage({super.key});
  @override
  State<ThreadsPage> createState() => _ThreadsPageState();
}

class _ThreadsPageState extends State<ThreadsPage> {
  String? sport; // null = all sports
  ThreadSort sort = ThreadSort.latest;
  final search = TextEditingController();
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      RehabScope.of(context).threads.ensureLoaded();
    }
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _newThread(RehabStore store) async {
    final made = await showNewThreadSheet(context, store, sport: sport ?? 'General');
    if (made != null && mounted) {
      setState(() => sport = null);
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ThreadPage(id: made.id)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = RehabScope.of(context);
    final th = store.threads;
    return Scaffold(
      appBar: AppBar(title: const Text('Threads')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _newThread(store),
        backgroundColor: kLime,
        foregroundColor: kBg,
        icon: const Icon(Icons.edit_outlined),
        label: const Text('New thread', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ListenableBuilder(
        listenable: th,
        builder: (context, _) {
          if (!th.loaded) return const Center(child: CircularProgressIndicator(color: kLime));
          final list = th.visible(sport: sport, query: search.text, sort: sort);
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                children: [
                  TextField(
                    controller: search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search threads',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close),
                              onPressed: () => setState(search.clear),
                            ),
                      filled: true,
                      fillColor: kCard,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _SportChip(label: 'All sports', icon: Icons.apps, color: kLime, selected: sport == null, onTap: () => setState(() => sport = null)),
                        for (final s in sports)
                          _SportChip(
                            label: s.name,
                            icon: s.icon,
                            color: s.color,
                            selected: sport == s.name,
                            onTap: () => setState(() => sport = s.name),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${list.length} ${list.length == 1 ? 'thread' : 'threads'}${sport == null ? '' : ' in $sport'}',
                          style: const TextStyle(color: kMuted),
                        ),
                      ),
                      SegmentedButton<ThreadSort>(
                        showSelectedIcon: false,
                        style: const ButtonStyle(visualDensity: VisualDensity.compact),
                        segments: const [
                          ButtonSegment(value: ThreadSort.latest, label: Text('Latest')),
                          ButtonSegment(value: ThreadSort.popular, label: Text('Popular')),
                          ButtonSegment(value: ThreadSort.active, label: Text('Active')),
                        ],
                        selected: {sort},
                        onSelectionChanged: (v) => setState(() => sort = v.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (list.isEmpty)
                    _Empty(sport: sport, searching: search.text.trim().isNotEmpty, onNew: () => _newThread(store))
                  else
                    for (final t in list) ...[
                      _ThreadCard(t: t, now: th.now(), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ThreadPage(id: t.id)))),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SportChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _SportChip({required this.label, required this.icon, required this.color, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      avatar: Icon(icon, size: 16, color: selected ? kBg : color),
      label: Text(label),
      labelStyle: TextStyle(color: selected ? kBg : kText, fontWeight: FontWeight.w600),
      selectedColor: color,
      backgroundColor: kCard,
      side: const BorderSide(color: kLine),
    ),
  );
}

class _Empty extends StatelessWidget {
  final String? sport;
  final bool searching;
  final VoidCallback onNew;
  const _Empty({required this.sport, required this.searching, required this.onNew});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        const Icon(Icons.forum_outlined, size: 44, color: kMuted),
        const SizedBox(height: 12),
        Text(
          searching ? 'No threads match your search' : 'No threads in ${sport ?? 'this list'} yet',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const SizedBox(height: 6),
        const Text('Be the first to start a conversation.', style: TextStyle(color: kMuted)),
        const SizedBox(height: 16),
        FilledButton.icon(onPressed: onNew, icon: const Icon(Icons.edit_outlined), label: const Text('Start a thread')),
      ],
    ),
  );
}

class _ThreadCard extends StatelessWidget {
  final Thread t;
  final DateTime now;
  final VoidCallback onTap;
  const _ThreadCard({required this.t, required this.now, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final sp = sportNamed(t.sport);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Chip2(sp.name, color: sp.color, icon: sp.icon),
                  const Spacer(),
                  Text(timeAgo(t.at, now), style: const TextStyle(color: kMuted, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 10),
              Text(t.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              if (t.body.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(t.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, height: 1.35)),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Flexible(child: Text(t.mine ? '${t.author} (you)' : t.author, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                  const Spacer(),
                  Icon(t.likedByMe ? Icons.favorite : Icons.favorite_border, size: 16, color: t.likedByMe ? kBad : kMuted),
                  const SizedBox(width: 4),
                  Text('${t.likes}', style: const TextStyle(color: kMuted, fontSize: 12)),
                  const SizedBox(width: 14),
                  const Icon(Icons.chat_bubble_outline, size: 16, color: kMuted),
                  const SizedBox(width: 4),
                  Text('${t.replies.length}', style: const TextStyle(color: kMuted, fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------- new thread

class _NewThreadSheet extends StatefulWidget {
  final RehabStore store;
  final String initialSport, initialTitle, initialBody;
  const _NewThreadSheet({required this.store, required this.initialSport, this.initialTitle = '', this.initialBody = ''});
  @override
  State<_NewThreadSheet> createState() => _NewThreadSheetState();
}

class _NewThreadSheetState extends State<_NewThreadSheet> {
  late final title = TextEditingController(text: widget.initialTitle);
  late final body = TextEditingController(text: widget.initialBody);
  late String sport = widget.initialSport;

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  bool get ok => title.text.trim().length >= 4;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Start a thread', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: sport,
            decoration: const InputDecoration(labelText: 'Sport or topic', border: OutlineInputBorder()),
            dropdownColor: kCard2,
            items: [
              for (final s in sports)
                DropdownMenuItem(value: s.name, child: Row(children: [Icon(s.icon, size: 18, color: s.color), const SizedBox(width: 10), Text(s.name)])),
            ],
            onChanged: (v) => setState(() => sport = v ?? sport),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: title,
            maxLength: maxTitle,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Title', hintText: 'What do you want to discuss?', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: body,
            maxLength: maxBody,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'Details (optional)', border: OutlineInputBorder(), alignLabelWithHint: true),
          ),
          const SizedBox(height: 8),
          const Text(
            'Be kind and stay on topic. Threads are for sharing experience, not medical advice. See a clinician for pain or injury.',
            style: TextStyle(color: kMuted, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: ok
                  ? () {
                      final t = widget.store.threads.create(sport: sport, title: title.text, body: body.text, author: _me(widget.store));
                      Navigator.pop(context, t);
                    }
                  : null,
              child: const Text('Post thread'),
            ),
          ),
        ],
      ),
    ),
  );
}

// ------------------------------------------------------------ thread page

class ThreadPage extends StatefulWidget {
  final String id;
  const ThreadPage({super.key, required this.id});
  @override
  State<ThreadPage> createState() => _ThreadPageState();
}

class _ThreadPageState extends State<ThreadPage> {
  final input = TextEditingController();

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = RehabScope.of(context);
    final th = store.threads;
    return ListenableBuilder(
      listenable: th,
      builder: (context, _) {
        final t = th.byId(widget.id);
        if (t == null) {
          return Scaffold(appBar: AppBar(), body: const Center(child: Text('This thread is no longer available.')));
        }
        final sp = sportNamed(t.sport);
        final now = th.now();
        return Scaffold(
          appBar: AppBar(
            title: Text(sp.name),
            actions: [
              if (t.mine)
                IconButton(
                  tooltip: 'Delete thread',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final yes = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Delete this thread?'),
                        content: const Text('The thread and all its replies will be removed.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
                        ],
                      ),
                    );
                    if (yes == true) {
                      th.delete(t.id);
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                )
              else
                IconButton(
                  tooltip: 'Report and hide',
                  icon: const Icon(Icons.flag_outlined),
                  onPressed: () {
                    th.report(t.id);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thread hidden. Thanks for reporting.')));
                  },
                ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      children: [
                        Text(t.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.2)),
                        const SizedBox(height: 8),
                        Text('${t.mine ? '${t.author} (you)' : t.author} · ${timeAgo(t.at, now)}', style: const TextStyle(color: kMuted, fontSize: 13)),
                        if (t.body.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(t.body, style: const TextStyle(fontSize: 15, height: 1.45)),
                        ],
                        if (t.sport == 'Rehab & recovery') ...[
                          const SizedBox(height: 14),
                          const _Note('Replies are people sharing experience, not medical advice. Check with your clinician before changing your rehab.'),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => th.toggleLike(t.id),
                              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 40)),
                              icon: Icon(t.likedByMe ? Icons.favorite : Icons.favorite_border, size: 18, color: t.likedByMe ? kBad : kMuted),
                              label: Text('${t.likes}'),
                            ),
                          ],
                        ),
                        const Divider(height: 32, color: kLine),
                        Text('${t.replies.length} ${t.replies.length == 1 ? 'reply' : 'replies'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 10),
                        if (t.replies.isEmpty) const Text('No replies yet. Add the first one.', style: TextStyle(color: kMuted)),
                        for (final r in t.replies)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              color: r.mine ? kCard2 : kCard,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('${r.mine ? '${r.author} (you)' : r.author} · ${timeAgo(r.at, now)}', style: const TextStyle(color: kMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 6),
                                          Text(r.text, style: const TextStyle(height: 1.4)),
                                        ],
                                      ),
                                    ),
                                    if (r.mine)
                                      IconButton(
                                        tooltip: 'Delete reply',
                                        icon: const Icon(Icons.close, size: 18, color: kMuted),
                                        onPressed: () => th.deleteReply(t.id, r.id),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  decoration: const BoxDecoration(color: kCard, border: Border(top: BorderSide(color: kLine))),
                  padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: input,
                              maxLength: maxReply,
                              minLines: 1,
                              maxLines: 4,
                              textInputAction: TextInputAction.send,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(hintText: 'Write a reply', counterText: '', border: InputBorder.none),
                            ),
                          ),
                          IconButton.filled(
                            tooltip: 'Send reply',
                            onPressed: input.text.trim().isEmpty
                                ? null
                                : () {
                                    th.reply(t.id, input.text, _me(store));
                                    setState(input.clear);
                                  },
                            icon: const Icon(Icons.send),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Note extends StatelessWidget {
  final String text;
  const _Note(this.text);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: kWarn.withValues(alpha: .12), borderRadius: BorderRadius.circular(14)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, size: 18, color: kWarn),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, height: 1.4))),
      ],
    ),
  );
}
