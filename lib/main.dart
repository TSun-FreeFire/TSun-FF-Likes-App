import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api.dart';
import 'theme.dart';
import 'screens/login.dart';
import 'screens/overview.dart';
import 'screens/send.dart';
import 'screens/jobs.dart';
import 'screens/history.dart';
import 'screens/analytics.dart';
import 'screens/more.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
  ));
  runApp(const TsunApp());
}

class TsunApp extends StatefulWidget {
  const TsunApp({super.key});
  @override
  State<TsunApp> createState() => _TsunAppState();
}

class _TsunAppState extends State<TsunApp> {
  bool _ready = false;
  bool _loggedIn = false;
  bool _mono = false;
  final _storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true));

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await ApiClient.instance.loadPersisted();
    _mono = (await _storage.read(key: 'mono_theme')) == '1';
    ApiClient.instance.onUnauthorized = () {
      if (mounted) setState(() => _loggedIn = false);
    };
    final ok = await ApiClient.instance.checkSession();
    if (mounted) setState(() { _loggedIn = ok; _ready = true; });
  }

  Future<void> _toggleTheme() async {
    setState(() => _mono = !_mono);
    await _storage.write(key: 'mono_theme', value: _mono ? '1' : '0');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TSun Controller',
      debugShowCheckedModeBanner: false,
      theme: _mono ? monoTheme() : pastelTheme(),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: !_ready
            ? const _Splash()
            : _loggedIn
                ? HomeShell(mono: _mono, onToggleTheme: _toggleTheme,
                    onLogout: () => setState(() => _loggedIn = false))
                : LoginScreen(onLoggedIn: () => setState(() => _loggedIn = true)),
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => Scaffold(
        body: MeshBackground(
          child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 84, height: 84,
              decoration: BoxDecoration(
                gradient: context.isMono ? null : context.tokens.accentGradient,
                color: context.isMono ? context.scheme.primary : null,
                borderRadius: BorderRadius.circular(context.isMono ? 10 : 26),
                boxShadow: context.isMono
                    ? context.tokens.cardShadow
                    : const [BoxShadow(color: Color(0x40D6336C),
                        blurRadius: 26, offset: Offset(0, 12))],
              ),
              child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 40),
            ),
            const SizedBox(height: 20),
            Text('TSun Controller', style: context.tt.headlineSmall),
            const SizedBox(height: 6),
            Text('Free Fire Likes Console', style: context.tt.bodySmall),
            const SizedBox(height: 28),
            SizedBox(width: 130, child: LinearProgressIndicator(
              minHeight: 5, borderRadius: BorderRadius.circular(99),
              backgroundColor: context.tokens.accentSoft)),
          ])),
        ),
      );
}

class HomeShell extends StatefulWidget {
  final bool mono;
  final VoidCallback onToggleTheme;
  final VoidCallback onLogout;
  const HomeShell({super.key, required this.mono,
    required this.onToggleTheme, required this.onLogout});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _jobsKey = GlobalKey<JobsScreenState>();

  static const _titles = ['Overview', 'Send Likes', 'Jobs', 'History', 'Analytics', 'More'];
  static const _dockItems = [
    DockItem(Icons.grid_view_rounded, Icons.grid_view_rounded, 'Home'),
    DockItem(Icons.favorite_border_rounded, Icons.favorite_rounded, 'Send'),
    DockItem(Icons.schedule_rounded, Icons.schedule_rounded, 'Jobs'),
    DockItem(Icons.history_rounded, Icons.history_rounded, 'History'),
    DockItem(Icons.bar_chart_rounded, Icons.bar_chart_rounded, 'Stats'),
    DockItem(Icons.more_horiz_rounded, Icons.more_horiz_rounded, 'More'),
  ];

  void _go(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      OverviewScreen(
        onSend: () => _go(1),
        onNewJob: () {
          _go(2);
          WidgetsBinding.instance.addPostFrameCallback(
              (_) => _jobsKey.currentState?.openCreate());
        },
      ),
      const SendScreen(),
      JobsScreen(key: _jobsKey),
      const HistoryScreen(),
      const AnalyticsScreen(),
      MoreScreen(mono: widget.mono,
          onToggleTheme: widget.onToggleTheme, onLogout: widget.onLogout),
    ];
    return Scaffold(
      extendBody: true,
      body: MeshBackground(
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            _Header(
              title: _titles[_index],
              mono: widget.mono,
              onToggleTheme: widget.onToggleTheme,
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.012), end: Offset.zero)
                        .animate(anim),
                    child: child),
                ),
                child: KeyedSubtree(
                  key: ValueKey(_index),
                  child: IndexedStack(index: _index, children: pages),
                ),
              ),
            ),
          ]),
        ),
      ),
      bottomNavigationBar: FloatingDock(
        index: _index, onSelect: _go, items: _dockItems),
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  final bool mono;
  final VoidCallback onToggleTheme;
  const _Header({required this.title, required this.mono, required this.onToggleTheme});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
      child: Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            gradient: mono ? null : context.tokens.accentGradient,
            color: mono ? context.scheme.primary : null,
            borderRadius: BorderRadius.circular(mono ? 6 : 13),
          ),
          child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('TSun Controller', style: context.tt.labelSmall),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Text(title, key: ValueKey(title),
                style: context.tt.headlineSmall,
                maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ])),
        _StatusPill(),
        const SizedBox(width: 8),
        IconButton(
          tooltip: mono ? 'Pastel Glass theme' : 'Mono theme',
          onPressed: () {
            HapticFeedback.selectionClick();
            onToggleTheme();
          },
          icon: Icon(mono
              ? Icons.palette_rounded
              : Icons.contrast_rounded),
          style: IconButton.styleFrom(
            backgroundColor: context.tokens.cardColor,
            side: BorderSide(color: context.tokens.borderColor,
                width: context.tokens.borderWidth),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(mono ? 6 : 14)),
          ),
        ),
      ]),
    );
  }
}

class _StatusPill extends StatefulWidget {
  @override
  State<_StatusPill> createState() => _StatusPillState();
}

class _StatusPillState extends State<_StatusPill> {
  bool? _online;
  @override
  void initState() { super.initState(); _check(); }
  Future<void> _check() async {
    final ok = await ApiClient.instance.checkSession();
    if (mounted) setState(() => _online = ok);
  }

  @override
  Widget build(BuildContext context) {
    final ok = _online;
    final color = ok == null
        ? context.tokens.faintText
        : ok
            ? const Color(0xFF1FAD6B)
            : const Color(0xFFE5484D);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.tokens.cardColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: context.tokens.borderColor,
            width: context.tokens.borderWidth),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 7, height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(ok == null ? '…' : ok ? 'Live' : 'Offline',
            style: context.tt.labelSmall?.copyWith(color: null)),
      ]),
    );
  }
}
