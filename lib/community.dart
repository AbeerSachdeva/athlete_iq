import 'package:flutter/material.dart';

const _ink = Color(0xFF233A32);
const _green = Color(0xFF30694D);
const _muted = Color(0xFF829087);
const _line = Color(0xFFE6EAE4);
const _cream = Color(0xFFF7F8F3);

class CommunityApp extends StatelessWidget {
  const CommunityApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Athlete community',
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: _cream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _green,
        surface: Colors.white,
      ),
      fontFamily: 'Helvetica',
      dividerColor: _line,
      textTheme: const TextTheme(bodyMedium: TextStyle(color: _ink)),
    ),
    home: const CommunityHome(),
  );
}

class _Message {
  _Message(
    this.name,
    this.text,
    this.time, {
    this.mine = false,
    this.session = false,
  });
  final String name, text, time;
  final bool mine, session;
}

class _Room {
  _Room(
    this.name,
    this.subtitle,
    this.icon,
    this.color,
    this.members,
    this.messages,
  );
  final String name, subtitle;
  final IconData icon;
  final Color color;
  final int members;
  final List<_Message> messages;
  bool joined = false;
}

class CommunityHome extends StatefulWidget {
  const CommunityHome({super.key});
  @override
  State<CommunityHome> createState() => _CommunityHomeState();
}

class _CommunityHomeState extends State<CommunityHome> {
  final _input = TextEditingController();
  final _search = TextEditingController();
  final _scroll = ScrollController();
  int _nav = 0, _selected = 0;
  String _filter = 'All';
  bool _mobileChat = false;
  final _rooms = [
    _Room(
      'The daily grind',
      'Every session. Every small win.',
      Icons.bolt_rounded,
      const Color(0xFFE5EDDA),
      128,
      [
        _Message(
          'Maya Chen',
          'Morning crew! Who’s getting a session in today? ☀️',
          '7:42 AM',
        ),
        _Message(
          'Jordan Davis',
          'Just finished my first 10K without stopping. Pace wasn’t pretty but we got it done 🙌',
          '7:45 AM',
          session: true,
        ),
        _Message(
          'You',
          'That’s huge, Jordan! The pace will come. Showing up is the hard part.',
          '7:48 AM',
          mine: true,
        ),
        _Message(
          'Alex Rivera',
          'Needed to read this today. Been struggling to stay consistent with work lately. How do you all make time?',
          '7:50 AM',
        ),
        _Message(
          'Maya Chen',
          'Honestly? Shorter sessions. Even 20 minutes counts. You don’t have to go all out every time 💚',
          '7:52 AM',
        ),
      ],
    ),
    _Room(
      'Runners’ corner',
      'Find your stride, together.',
      Icons.directions_run,
      const Color(0xFFF4E7D9),
      246,
      [
        _Message(
          'Liam Brooks',
          'Anyone up for an easy 5K this weekend?',
          'Yesterday',
        ),
      ],
    ),
    _Room(
      'Strength club',
      'Stronger with a little support.',
      Icons.fitness_center,
      const Color(0xFFE5E1F2),
      184,
      [
        _Message(
          'Sam Taylor',
          'Finally got that extra rep. Small wins add up.',
          'Yesterday',
        ),
      ],
    ),
    _Room(
      'Recovery room',
      'Rest is part of the work.',
      Icons.spa_outlined,
      const Color(0xFFDCEBE8),
      92,
      [
        _Message(
          'Nina Patel',
          'Taking a proper rest day today. What helps you switch off?',
          'Yesterday',
        ),
      ],
    ),
    _Room(
      'Off the track',
      'Life beyond the finish line.',
      Icons.coffee_outlined,
      const Color(0xFFF4E7C9),
      310,
      [
        _Message(
          'Alex Rivera',
          'What’s everyone listening to on the way to training?',
          'Yesterday',
        ),
      ],
    ),
  ];
  final List<String> _posts = [
    'First 10K in the books. A reminder that slow progress is still progress. 🏃',
    'A tough session doesn’t mean a bad week. Today I showed up, and that’s enough.',
  ];
  final List<String> _postAuthors = ['Jordan Davis', 'Maya Chen'];
  final Set<int> _likes = {};
  _Room get room => _rooms[_selected];
  @override
  void dispose() {
    _input.dispose();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    if (_input.text.trim().isEmpty) return;
    setState(() {
      room.messages.add(
        _Message(
          'You',
          _input.text.trim(),
          TimeOfDay.now().format(context),
          mine: true,
        ),
      );
      _input.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _create({bool post = false}) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(post ? 'Share your session' : 'Start a conversation'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: post ? 4 : 1,
          decoration: InputDecoration(
            hintText: post
                ? 'How did training go? The highs and the hard parts.'
                : 'Give your group a name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(c, controller.text.trim());
              }
            },
            child: Text(post ? 'Share' : 'Create group'),
          ),
        ],
      ),
    );
    if (value != null && mounted) {
      setState(() {
        if (post) {
          _posts.insert(0, value);
          _postAuthors.insert(0, 'You');
          _likes.clear();
        } else {
          _rooms.add(
            _Room(
              value,
              'Your new space to connect.',
              Icons.people_outline,
              const Color(0xFFE5EDDA),
              1,
              [],
            ),
          );
          _selected = _rooms.length - 1;
          _nav = 0;
          _mobileChat = true;
        }
      });
    }
    // The dialog owns its transition; dispose after it has left the tree.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    controller.dispose();
  }

  Widget _avatar(String name, {double radius = 19}) {
    final colors = [
      const Color(0xFFDFE9DC),
      const Color(0xFFF2DFC9),
      const Color(0xFFE2DEED),
      const Color(0xFFD5E6E9),
    ];
    return CircleAvatar(
      radius: radius,
      backgroundColor: colors[name.codeUnits.fold<int>(0, (a, b) => a + b) % 4],
      child: Text(
        name == 'You' ? 'Y' : name.split(' ').map((e) => e[0]).take(2).join(),
        style: TextStyle(
          color: _ink,
          fontSize: radius * .6,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _badge(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF1E5),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: _green,
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final desktop = box.maxWidth >= 1050;
      final wide = box.maxWidth >= 760;
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              if (wide) _sidebar(),
              Expanded(
                child: Column(
                  children: [
                    _topbar(wide),
                    Expanded(
                      child: _nav == 0
                          ? Row(
                              children: [
                                if (wide || !_mobileChat)
                                  SizedBox(
                                    width: wide ? 310 : box.maxWidth,
                                    child: _conversations(),
                                  ),
                                if (wide || _mobileChat)
                                  Expanded(child: _chat(!wide)),
                                if (desktop)
                                  SizedBox(width: 265, child: _details()),
                              ],
                            )
                          : _nav == 1
                          ? _communities()
                          : _feed(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: _nav,
                onDestinationSelected: (i) => setState(() {
                  _nav = i;
                  _mobileChat = false;
                }),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.chat_bubble_outline),
                    label: 'Chats',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.people_outline),
                    label: 'Communities',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.dynamic_feed_outlined),
                    label: 'Training feed',
                  ),
                ],
              ),
      );
    },
  );
  Widget _sidebar() => Container(
    width: 86,
    decoration: const BoxDecoration(color: _ink),
    child: Column(
      children: [
        const SizedBox(height: 29),
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: const Color(0xFFD9EDAF),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.all_inclusive, color: _ink, size: 29),
        ),
        const SizedBox(height: 50),
        ...List.generate(
          3,
          (i) => Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: IconButton(
              tooltip: ['Chats', 'Communities', 'Training feed'][i],
              onPressed: () => setState(() => _nav = i),
              style: IconButton.styleFrom(
                backgroundColor: _nav == i
                    ? Colors.white.withValues(alpha: .12)
                    : Colors.transparent,
                padding: const EdgeInsets.all(14),
              ),
              icon: Icon(
                [
                  Icons.chat_bubble_outline,
                  Icons.people_outline,
                  Icons.dynamic_feed_outlined,
                ][i],
                color: _nav == i
                    ? const Color(0xFFD9EDAF)
                    : const Color(0xFFA2B3A7),
              ),
            ),
          ),
        ),
        const Spacer(),
        _avatar('You'),
        const SizedBox(height: 25),
      ],
    ),
  );
  Widget _topbar(bool wide) => Container(
    height: wide ? 91 : 125,
    padding: EdgeInsets.symmetric(horizontal: wide ? 30 : 20),
    decoration: const BoxDecoration(
      color: _cream,
      border: Border(bottom: BorderSide(color: _line)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  'Your people. Your pace.',
                  'Find your people.',
                  'Every session has a story.',
                ][_nav],
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.8,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'A little support goes a long way.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
            ],
          ),
        ),
        if (wide) ...[
          _badge('COMMUNITY PREVIEW'),
          const SizedBox(width: 22),
          const Text('Hey, Alex', style: TextStyle(fontSize: 12)),
          const SizedBox(width: 12),
          _avatar('Alex Rivera'),
        ],
      ],
    ),
  );
  Widget _conversations() {
    final results = _rooms
        .where(
          (r) =>
              r.name.toLowerCase().contains(_search.text.toLowerCase()) &&
              (_filter != 'Joined' || r.joined),
        )
        .toList();
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: _line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 25, 12, 10),
            child: Row(
              children: [
                const Text(
                  'Messages',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 21),
                ),
                const SizedBox(width: 8),
                _badge('${_rooms.length}'),
                const Spacer(),
                IconButton(
                  tooltip: 'New conversation',
                  onPressed: _create,
                  icon: const Icon(Icons.edit_square, size: 20, color: _green),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search conversations',
                hintStyle: const TextStyle(fontSize: 12, color: _muted),
                prefixIcon: const Icon(Icons.search, size: 19),
                filled: true,
                fillColor: _cream,
                isDense: true,
                border: OutlineInputBorder(
                  borderSide: BorderSide.none,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
            child: Row(
              children: ['All', 'Joined']
                  .map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(right: 9),
                      child: ChoiceChip(
                        label: Text(f, style: const TextStyle(fontSize: 11)),
                        selected: _filter == f,
                        onSelected: (_) => setState(() => _filter = f),
                        showCheckmark: false,
                        selectedColor: const Color(0xFFE7EEDF),
                        side: BorderSide.none,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(left: 22, bottom: 10),
            child: Text(
              'YOUR CONVERSATIONS',
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 1.8,
                color: _muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? const Center(child: Text('No conversations yet.'))
                : ListView(
                    children: results.map((r) {
                      final selected = r == room;
                      return InkWell(
                        onTap: () => setState(() {
                          _selected = _rooms.indexOf(r);
                          _mobileChat = true;
                        }),
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFFEEF3E9)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 41,
                                height: 41,
                                decoration: BoxDecoration(
                                  color: r.color,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(r.icon, color: _green, size: 22),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            r.name,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          selected ? 'now' : '1d',
                                          style: const TextStyle(
                                            fontSize: 9,
                                            color: _muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 7),
                                    Text(
                                      r.messages.isEmpty
                                          ? 'Say hello to your group'
                                          : r.messages.last.text,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: _muted,
                                        fontSize: 11,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
          Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: _cream,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.favorite_outline, color: _green, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Big goals. Small steps.\nBetter together.',
                    style: TextStyle(fontSize: 11, height: 1.6, color: _green),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chat(bool mobile) => Column(
    children: [
      Container(
        height: 81,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: _line)),
        ),
        child: Row(
          children: [
            if (mobile)
              IconButton(
                tooltip: 'Back to conversations',
                onPressed: () => setState(() => _mobileChat = false),
                icon: const Icon(Icons.arrow_back),
              ),
            Icon(room.icon, color: _green),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${room.members} members · Community group',
                    style: const TextStyle(color: _muted, fontSize: 10),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'About this group',
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (_) => SizedBox(height: 470, child: _details()),
              ),
              icon: const Icon(Icons.info_outline, color: _muted, size: 20),
            ),
          ],
        ),
      ),
      Container(
        width: double.infinity,
        color: const Color(0xFFF0F3E9),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.push_pin_outlined, size: 15, color: _green),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                room.subtitle,
                style: const TextStyle(color: _green, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: ListView(
          controller: _scroll,
          reverse: true,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
          children: [
            if (room.messages.isEmpty)
              const Padding(
                padding: EdgeInsets.all(25),
                child: Text('This is the start of something good. Say hello!'),
              ),
            ...room.messages.reversed.map(_message),
            Center(child: _badge('TODAY')),
            const SizedBox(height: 22),
          ],
        ),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(19, 12, 19, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: _line)),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Share training session',
                  onPressed: () async {
                    await _create(post: true);
                  },
                  icon: const Icon(Icons.add_circle_outline, color: _muted),
                ),
                Expanded(
                  child: TextField(
                    controller: _input,
                    onSubmitted: (_) => _send(),
                    textInputAction: TextInputAction.send,
                    decoration: const InputDecoration(
                      hintText: 'Share a win, ask a question, say hello…',
                      hintStyle: TextStyle(color: _muted, fontSize: 12),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton.filled(
                  tooltip: 'Send message',
                  onPressed: _send,
                  style: IconButton.styleFrom(
                    backgroundColor: _green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_upward, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'A space for encouragement. Keep it kind, keep it real.',
              style: TextStyle(color: _muted, fontSize: 9),
            ),
          ],
        ),
      ),
    ],
  );
  Widget _message(_Message m) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: m.mine
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      children: [
        if (!m.mine) ...[
          _avatar(m.name, radius: 16),
          const SizedBox(width: 10),
        ],
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: m.mine
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      m.name,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Text(
                      m.time,
                      style: const TextStyle(color: _muted, fontSize: 9),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: m.mine ? const Color(0xFFE4EED9) : Colors.white,
                    border: Border.all(
                      color: m.mine ? const Color(0xFFD8E5CB) : _line,
                    ),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.text,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.65,
                          color: _ink,
                        ),
                      ),
                      if (m.session) ...[
                        const SizedBox(height: 13),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _cream,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.directions_run, color: _green),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Morning miles',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      '10.02 km   ·   1h 04m   ·   Easy run',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: _muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (m.mine) ...[const SizedBox(width: 10), _avatar('You', radius: 16)],
      ],
    ),
  );
  Widget _details() => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(left: BorderSide(color: _line)),
    ),
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'ABOUT THIS COMMUNITY',
          style: TextStyle(
            color: _muted,
            fontSize: 9,
            letterSpacing: 1.7,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 26),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: room.color,
              borderRadius: BorderRadius.circular(19),
            ),
            child: Icon(room.icon, color: _green, size: 30),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          room.name,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -.5,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'For the early mornings, the tough days, and the little victories. Whatever your sport, you belong here.',
          style: TextStyle(color: _muted, fontSize: 12, height: 1.8),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _badge('All sports'),
            const SizedBox(width: 6),
            _badge('All levels'),
          ],
        ),
        const SizedBox(height: 22),
        FilledButton(
          onPressed: () => setState(() => room.joined = !room.joined),
          style: FilledButton.styleFrom(
            backgroundColor: room.joined ? _ink : _green,
          ),
          child: Text(
            room.joined ? 'Joined · Leave group' : 'Join community',
            style: const TextStyle(fontSize: 12),
          ),
        ),
        const SizedBox(height: 26),
        const Divider(),
        const SizedBox(height: 18),
        Text(
          'THE PEOPLE  ·  ${room.members}',
          style: const TextStyle(
            fontSize: 9,
            letterSpacing: 1.6,
            color: _muted,
          ),
        ),
        const SizedBox(height: 17),
        ...['Maya Chen', 'Jordan Davis', 'Alex Rivera'].map(
          (name) => Padding(
            padding: const EdgeInsets.only(bottom: 15),
            child: Row(
              children: [
                _avatar(name, radius: 15),
                const SizedBox(width: 10),
                Text(name, style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
        ),
        const Divider(),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cream,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.volunteer_activism_outlined, size: 23, color: _green),
              SizedBox(height: 11),
              Text(
                'Everyone starts somewhere.',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 7),
              Text(
                'Celebrate effort. Share honestly. Support the person behind the athlete.',
                style: TextStyle(fontSize: 11, color: _muted, height: 1.7),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _communities() => ListView(
    padding: const EdgeInsets.all(28),
    children: [
      const Text(
        'There’s a place for your kind of movement.',
        style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 9),
      const Text(
        'Meet athletes who get it. Explore a group and join the conversation.',
        style: TextStyle(color: _muted),
      ),
      const SizedBox(height: 26),
      ..._rooms.map(
        (r) => Card(
          margin: const EdgeInsets.only(bottom: 13),
          elevation: 0,
          color: Colors.white,
          child: ListTile(
            contentPadding: const EdgeInsets.all(15),
            leading: CircleAvatar(
              backgroundColor: r.color,
              child: Icon(r.icon, color: _green),
            ),
            title: Text(
              r.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${r.subtitle}\n${r.members} members',
              style: const TextStyle(fontSize: 12, height: 1.7, color: _muted),
            ),
            trailing: const Icon(Icons.arrow_forward, color: _green),
            onTap: () => setState(() {
              _selected = _rooms.indexOf(r);
              _nav = 0;
              _mobileChat = true;
            }),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: _create,
          icon: const Icon(Icons.add),
          label: const Text('Create a community'),
        ),
      ),
    ],
  );
  Widget _feed() => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 780),
      child: ListView(
        padding: const EdgeInsets.all(26),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'The training journal',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _create(post: true),
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Share'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'The wins, the setbacks, and everything in between.',
            style: TextStyle(color: _muted),
          ),
          const SizedBox(height: 26),
          ...List.generate(
            _posts.length,
            (i) => Card(
              elevation: 0,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _avatar(_postAuthors[i]),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _postAuthors[i],
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        _badge('Training'),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _posts[i],
                      style: const TextStyle(fontSize: 15, height: 1.8),
                    ),
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: () => setState(() {
                        if (!_likes.add(i)) _likes.remove(i);
                      }),
                      icon: Icon(
                        _likes.contains(i)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        size: 18,
                      ),
                      label: Text(
                        _likes.contains(i)
                            ? 'You cheered this on'
                            : 'Cheer them on',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
