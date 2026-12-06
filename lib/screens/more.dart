import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api.dart';
import '../theme.dart';

class MoreScreen extends StatelessWidget {
  final bool mono;
  final VoidCallback onToggleTheme;
  final VoidCallback onLogout;
  const MoreScreen({super.key, required this.mono,
    required this.onToggleTheme, required this.onLogout});
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(12),
        children: [
          ListTile(leading: const Icon(Icons.group), title: const Text('Accounts & tokens'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AccountsScreen()))),
          ListTile(leading: const Icon(Icons.article), title: const Text('Live logs'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const LogsScreen()))),
          ListTile(leading: const Icon(Icons.settings), title: const Text('Settings'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => SettingsScreen(mono: mono,
                      onToggleTheme: onToggleTheme, onLogout: onLogout)))),
        ],
      );
}

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});
  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final d = await ApiClient.instance.getJson('/api/accounts');
      if (mounted) setState(() { _data = (d as Map).cast<String, dynamic>(); _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }
  Future<void> _refresh(bool force) async {
    try {
      await ApiClient.instance.postJson('/api/tokens/refresh', {'force': force});
      if (mounted) toast(context, 'Token refresh started');
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }
  @override
  Widget build(BuildContext context) {
    final tokens = (_data?['tokens'] as Map?)?.cast<String, dynamic>() ?? {};
    final groups = (_data?['groups'] as List?) ?? [];
    final valid = asInt(tokens['valid']);
    final cached = asInt(tokens['cached']);
    return Scaffold(
      appBar: AppBar(title: const Text('Accounts & tokens')),
      body: _loading
          ? const ShimmerList()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(onRefresh: _load,
                  child: ListView(padding: const EdgeInsets.all(12), children: [
                    GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Token health', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: cached == 0 ? 0 : valid / cached, minHeight: 10),
                      const SizedBox(height: 8),
                      Text('Valid $valid • Cached $cached • Expiring ${asInt(tokens['expiring_soon'])} • Expired ${asInt(tokens['expired'])}'),
                      const SizedBox(height: 8),
                      Row(children: [
                        FilledButton(onPressed: () => _refresh(false),
                            child: const Text('Refresh tokens')),
                        const SizedBox(width: 8),
                        OutlinedButton(onPressed: () => _refresh(true),
                            child: const Text('Force refresh')),
                      ]),
                    ])),
                    for (final g in groups)
                      GlassCard(child: ListTile(
                        title: Text(asStr((g as Map)['label'], asStr(g['file']))),
                        subtitle: Text(
                          'Servers: ${((g['servers'] as List?) ?? []).join(', ')}\n'
                          'File: ${asStr(g['file'])} • Exists: ${asBool(g['exists'])}\n'
                          'Accounts: ${asInt(g['accounts'])} • Valid tokens: ${asInt(g['tokens_valid'])} • Missing: ${asInt(g['tokens_missing'])}'),
                        isThreeLine: true,
                      )),
                  ])),
    );
  }
}

class LogsScreen extends StatefulWidget {
  const LogsScreen({super.key});
  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  List<dynamic> _logs = [];
  String _level = '';
  bool _auto = false;
  bool _loading = true;
  String? _error;
  Timer? _timer;
  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }
  Future<void> _load() async {
    try {
      final d = await ApiClient.instance.getJson('/api/logs', q: {'limit': '200'});
      if (!mounted) return;
      setState(() { _logs = ((d as Map)['logs'] as List?) ?? []; _loading = false; _error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }
  void _toggleAuto(bool v) {
    setState(() => _auto = v);
    _timer?.cancel();
    if (v) _timer = Timer.periodic(const Duration(seconds: 5), (_) => _load());
  }
  @override
  Widget build(BuildContext context) {
    final shown = _level.isEmpty
        ? _logs
        : _logs.where((l) => asStr((l as Map)['level']).toLowerCase() == _level).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Live logs'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(8), child: Row(children: [
          for (final lv in ['', 'info', 'ok', 'warn', 'error'])
            Padding(padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(label: Text(lv.isEmpty ? 'All' : lv),
                  selected: _level == lv,
                  onSelected: (_) => setState(() => _level = lv))),
          const Spacer(),
          const Text('Auto'),
          Switch(value: _auto, onChanged: _toggleAuto),
        ])),
        Expanded(child: _loading
            ? const ShimmerList()
            : _error != null
                ? ErrorView(message: _error!, onRetry: _load)
                : ListView.builder(itemCount: shown.length, itemBuilder: (_, i) {
                    final l = (shown[i] as Map).cast<String, dynamic>();
                    final text = '${fmtTs(l['ts'])} [${asStr(l['level'])}] ${asStr(l['src'])}: ${asStr(l['msg'])}';
                    return ListTile(dense: true,
                      title: Text(text, style: const TextStyle(fontSize: 12)),
                      trailing: IconButton(icon: const Icon(Icons.copy, size: 16),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: text));
                            toast(context, 'Copied');
                          }));
                  })),
      ]),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  final bool mono;
  final VoidCallback onToggleTheme;
  final VoidCallback onLogout;
  const SettingsScreen({super.key, required this.mono,
    required this.onToggleTheme, required this.onLogout});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _url;
  Map<String, dynamic>? _status;
  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: ApiClient.instance.baseUrl);
    ApiClient.instance.getJson('/api/status').then((d) {
      if (mounted) setState(() => _status = (d as Map).cast<String, dynamic>());
    }).catchError((_) {});
  }
  Future<void> _danger(String title, String body, String path) async {
    if (!await confirmDialog(context, title, body)) return;
    try {
      await ApiClient.instance.postJson(path);
      if (mounted) toast(context, '$title done');
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _url,
              decoration: const InputDecoration(
                  labelText: 'Server URL', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          FilledButton(onPressed: () async {
            await ApiClient.instance.setBaseUrl(_url.text);
            if (mounted) toast(context, 'Server URL saved. Log in again if the session does not carry over.');
          }, child: const Text('Save server URL')),
          SwitchListTile(title: const Text('Mono theme (black & white)'),
              subtitle: const Text('Off = Pastel Glass'),
              value: widget.mono, onChanged: (_) => widget.onToggleTheme()),
          const Divider(),
          const Text('About', style: TextStyle(fontWeight: FontWeight.w800)),
          Text('TSun Controller v1.0.0 (1)'),
          Text('Server: ${ApiClient.instance.baseUrl}'),
          if (_status != null) Text(
              'Server version: ${asStr(_status!['version'], '—')} • Scheduler started: ${asBool((_status!['scheduler'] as Map?)?['started'])} • Uptime: ${fmtUptime(asDouble(_status!['uptime_s']))}'),
          const Text(
              'Thin client: this app contains no backend code, no accounts and no keys. It only calls your server over HTTPS with your own login. The password is never stored; only the session cookie is kept in secure storage.'),
          const Divider(),
          const Text('Danger zone', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.red)),
          ListTile(title: const Text('Clear liked-players cache'),
              onTap: () => _danger('Clear cache', 'Clear the liked-players cache?', '/api/clear-cache')),
          ListTile(title: const Text('Reset quotas'),
              onTap: () => _danger('Reset quotas', 'Reset all daily quota trackers?', '/api/reset-quotas')),
          ListTile(title: const Text('Wipe history'),
              onTap: () async {
                if (await confirmDialog(context, 'Wipe history', 'Delete ALL history entries?')) {
                  try {
                    await ApiClient.instance.deleteJson('/api/history', q: {'all': '1'});
                    if (mounted) toast(context, 'History wiped');
                  } on ApiException catch (e) { if (mounted) toast(context, e.message); }
                }
              }),
          const Divider(),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await ApiClient.instance.logout();
              widget.onLogout();
              if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
            },
            icon: const Icon(Icons.logout), label: const Text('Logout')),
        ]),
      );
}
