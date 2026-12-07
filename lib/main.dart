import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api.dart';
import 'theme.dart';
import 'updater.dart';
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
  bool _updateChecked = false;
  final _navKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await ApiClient.instance.loadPersisted();
    ApiClient.instance.onUnauthorized = () {
      if (mounted) setState(() => _loggedIn = false);
    };
    final ok = await ApiClient.instance.checkSession();
    if (mounted) setState(() { _loggedIn = ok; _ready = true; });
    _checkUpdateOnce();
  }

  /// One quiet GitHub release check per app launch. Only an
  /// "available" outcome shows anything — up-to-date and failed
  /// checks stay silent at startup and never block boot.
  Future<void> _checkUpdateOnce() async {
    if (_updateChecked) return;
    _updateChecked = true;
    final outcome = await checkForUpdate();
    if (outcome.status != UpdateStatus.available || !mounted) return;
    // Wait until the first real screen is on the navigator.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final ctx = _navKey.currentContext;
    if (ctx != null && ctx.mounted) {
      await showUpdateDialog(ctx, outcome.update!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TSun Controller',
      navigatorKey: _navKey,
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: !_ready
            ? const _Splash()
            : _loggedIn
                ? HomeShell(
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
        body: PaperBackground(
          child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 84, height: 84,
              decoration: BoxDecoration(
                color: context.scheme.primary,
                borderRadius: BorderRadius.circular(kRadiusLg),
                boxShadow: context.tokens.cardShadow,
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
  final VoidCallback onLogout;
  const HomeShell({super.key, required this.onLogout});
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
      MoreScreen(onLogout: widget.onLogout),
    ];
    return Scaffold(
      extendBody: true,
      body: PaperBackground(
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            _Header(title: _titles[_index]),
            // All tab screens stay mounted in an IndexedStack: switching
            // tabs only changes which one is visible, so each screen's
            // State (and its already-fetched data) survives the switch.
            // (This used to be an AnimatedSwitcher whose child was keyed
            // by tab index — every switch disposed and recreated the whole
            // stack, so each screen refetched from scratch on return.)
            Expanded(child: IndexedStack(index: _index, children: pages)),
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
  const _Header({required this.title});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
      child: Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: context.scheme.primary,
            borderRadius: BorderRadius.circular(kRadiusMd),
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
