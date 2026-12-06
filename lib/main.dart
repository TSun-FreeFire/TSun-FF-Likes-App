import 'package:flutter/material.dart';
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
      home: !_ready
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _loggedIn
              ? HomeShell(mono: _mono, onToggleTheme: _toggleTheme,
                  onLogout: () => setState(() => _loggedIn = false))
              : LoginScreen(onLoggedIn: () => setState(() => _loggedIn = true)),
    );
  }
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

  @override
  Widget build(BuildContext context) {
    final pages = [
      OverviewScreen(
        onSend: () => setState(() => _index = 1),
        onNewJob: () {
          setState(() => _index = 2);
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
    final titles = ['Overview', 'Send Likes', 'Jobs', 'History', 'Analytics', 'More'];
    return Scaffold(
      appBar: AppBar(title: Text('TSun • ${titles[_index]}')),
      body: Container(
        decoration: widget.mono
            ? null
            : const BoxDecoration(gradient: LinearGradient(
                colors: [Color(0xFFFDF3F5), Color(0xFFEFF5FF)],
                begin: Alignment.topCenter, end: Alignment.bottomCenter)),
        child: IndexedStack(index: _index, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Overview'),
          NavigationDestination(icon: Icon(Icons.favorite), label: 'Send'),
          NavigationDestination(icon: Icon(Icons.schedule), label: 'Jobs'),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Analytics'),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'More'),
        ],
      ),
    );
  }
}
