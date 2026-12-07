import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api.dart';
import '../theme.dart';
import '../updater.dart';

class MoreScreen extends StatefulWidget {
  final VoidCallback onLogout;
  const MoreScreen({super.key, required this.onLogout});
  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen>
    with AutomaticKeepAliveClientMixin<MoreScreen> {
  @override
  bool get wantKeepAlive => true;
  Map<String, dynamic>? _status;

  @override
  void initState() { super.initState(); _loadStatus(); }

  /// Loads the same /api/status payload the Overview System section used.
  /// On failure the System section simply stays hidden.
  Future<void> _loadStatus() async {
    try {
      final s = await ApiClient.instance.getJson('/api/status');
      if (mounted) setState(() => _status = (s as Map).cast<String, dynamic>());
    } on ApiException {
      // System section stays hidden; the rest of More works offline.
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // AutomaticKeepAliveClientMixin
    final s = _status;
    final tokens = (s?['tokens'] as Map?)?.cast<String, dynamic>() ?? {};
    final worker = (s?['worker'] as Map?)?.cast<String, dynamic>() ?? {};
    final sched = (s?['scheduler'] as Map?)?.cast<String, dynamic>() ?? {};
    final valid = asInt(tokens['valid']);
    final cached = asInt(tokens['cached']);
    return RefreshIndicator(
      onRefresh: _loadStatus,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, kDockClearance + 16),
        children: [
          FadeIn(index: 0, child: GlassCard(
            dark: true,
            child: Row(children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(kRadiusMd)),
                child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 25),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('TSun Controller',
                    style: TextStyle(color: Colors.white, fontSize: 17,
                        fontWeight: FontWeight.w800)),
                Text('v$kAppVersion • owner console',
                    style: TextStyle(color: Colors.white.withOpacity(0.88),
                        fontSize: 12.5, fontWeight: FontWeight.w600)),
              ])),
            ]),
          )),
          const SizedBox(height: 18),
          FadeIn(index: 1, child: Column(children: [
            const SectionHeader('Manage'),
            _MenuCard(
              icon: Icons.group_rounded,
              title: 'Accounts & tokens',
              subtitle: 'Guest accounts and token health',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AccountsScreen())),
            ),
            const SizedBox(height: 10),
            _MenuCard(
              icon: Icons.terminal_rounded,
              title: 'Live logs',
              subtitle: 'Server events as they happen',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const LogsScreen())),
            ),
            const SizedBox(height: 10),
            _MenuCard(
              icon: Icons.settings_rounded,
              title: 'Settings',
              subtitle: 'Server, danger zone',
              onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => SettingsScreen(onLogout: widget.onLogout))),
            ),
            const SizedBox(height: 10),
            _MenuCard(
              icon: Icons.system_update_rounded,
              title: 'App updates',
              subtitle: 'Check GitHub for a newer version',
              onTap: () => checkForUpdateManually(context),
            ),
          ])),
          // ---------- System (moved from Overview) ----------
          if (s != null) ...[
            const SizedBox(height: 18),
            FadeIn(index: 2, child: Column(children: [
              const SectionHeader('System'),
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                child: Column(children: [
                  _SysRow(Icons.verified_rounded, 'Version',
                      '${asStr(s['version'], '—')} • limit ${fmtNum(asInt(s['daily_limit']))}/day'),
                  _SysRow(Icons.memory_rounded, 'Token worker',
                      '${asBool(worker['started']) ? 'Running' : 'Stopped'} • '
                      '${asBool(worker['initial_refresh_done']) ? 'refresh done' : 'refreshing…'}'
                      '${asBool(worker['refresh_busy']) ? ' • busy' : ''}'),
                  _SysRow(Icons.schedule_rounded, 'Scheduler',
                      '${asBool(sched['started']) ? 'Running' : 'Stopped'} • '
                      '${((sched['running_jobs'] as List?) ?? []).length} job(s) running now'),
                  _SysRow(Icons.key_rounded, 'Tokens',
                      'valid $valid • expiring ${asInt(tokens['expiring_soon'])} • '
                      'expired ${asInt(tokens['expired'])} • cached $cached'),
                  _SysRow(Icons.timer_rounded, 'Uptime',
                      '${fmtUptime(asDouble(s['uptime_s']))} • server ${fmtTs(s['server_time'])}',
                      last: true),
                ]),
              ),
            ])),
          ],
        ],
      ),
    );
  }
}

class _SysRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool last;
  const _SysRow(this.icon, this.label, this.value, {this.last = false});
  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(children: [
            IconBadge(icon, size: 34),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: context.tt.titleSmall),
              Text(value, style: context.tt.bodySmall),
            ])),
          ]),
        ),
        if (!last) const Divider(),
      ]);
}

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _MenuCard({required this.icon, required this.title,
    required this.subtitle, required this.onTap});
  @override
  Widget build(BuildContext context) => GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(children: [
          IconBadge(icon, size: 46),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: context.tt.titleMedium),
            Text(subtitle, style: context.tt.bodySmall),
          ])),
          Icon(Icons.chevron_right_rounded, color: context.tokens.faintText),
        ]),
      );
}

// =====================================================================
// Accounts
// =====================================================================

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
    final pct = cached == 0 ? 0.0 : valid / cached;
    return Scaffold(
      appBar: AppBar(title: const Text('Accounts & tokens')),
      body: PaperBackground(child: SafeArea(top: false, child: _loading
          ? const ShimmerList()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(onRefresh: _load,
                  child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 32), children: [
                    FadeIn(index: 0, child: GlassCard(
                      child: Row(children: [
                        ProgressRing(progress: pct, size: 92,
                          center: Text('${(pct * 100).round()}%',
                              style: context.tt.titleLarge)),
                        const SizedBox(width: 18),
                        Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Token health', style: context.tt.titleLarge),
                          const SizedBox(height: 5),
                          _kv('Valid', '$valid'),
                          _kv('Cached', '$cached'),
                          _kv('Expiring soon', '${asInt(tokens['expiring_soon'])}'),
                          _kv('Expired', '${asInt(tokens['expired'])}'),
                        ])),
                      ]),
                    )),
                    const SizedBox(height: 14),
                    FadeIn(index: 1, child: Row(children: [
                      Expanded(child: PrimaryButton(
                        label: 'Refresh tokens', icon: Icons.refresh_rounded,
                        onPressed: () => _refresh(false))),
                      const SizedBox(width: 12),
                      Expanded(child: SizedBox(height: 58,
                        child: OutlinedButton.icon(
                          onPressed: () => _refresh(true),
                          icon: const Icon(Icons.bolt_rounded, size: 19),
                          label: const Text('Force'),
                        ))),
                    ])),
                    const SizedBox(height: 20),
                    const SectionHeader('Account groups'),
                    for (var i = 0; i < groups.length; i++)
                      FadeIn(index: i + 2, child: Padding(
                        padding: const EdgeInsets.only(bottom: 11),
                        child: _GroupCard(g: (groups[i] as Map).cast<String, dynamic>()),
                      )),
                  ])))),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 1.5),
        child: Row(children: [
          Text(k, style: context.tt.bodySmall),
          const Spacer(),
          Text(v, style: context.tt.titleSmall),
        ]),
      );
}

class _GroupCard extends StatelessWidget {
  final Map<String, dynamic> g;
  const _GroupCard({required this.g});
  @override
  Widget build(BuildContext context) {
    final accounts = asInt(g['accounts']);
    final valid = asInt(g['tokens_valid']);
    final p = accounts == 0 ? 0.0 : valid / accounts;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconBadge(Icons.folder_rounded, size: 38),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(asStr(g['label'], asStr(g['file'])), style: context.tt.titleSmall,
                maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(asStr(g['file']), style: context.tt.bodySmall),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: asBool(g['exists'])
                  ? const Color(0xFF1FAD6B).withOpacity(0.13)
                  : const Color(0xFFE5484D).withOpacity(0.12),
              borderRadius: BorderRadius.circular(999)),
            child: Text(asBool(g['exists']) ? 'FILE OK' : 'MISSING',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                    color: asBool(g['exists'])
                        ? const Color(0xFF178A54) : const Color(0xFFC62F35))),
          ),
        ]),
        const SizedBox(height: 13),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: p, minHeight: 9,
            backgroundColor: context.tokens.accentSoft,
            valueColor: AlwaysStoppedAnimation(context.scheme.primary)),
        ),
        const SizedBox(height: 9),
        Text('${((g['servers'] as List?) ?? []).join(', ')} • '
            '$accounts accounts • $valid valid • ${asInt(g['tokens_missing'])} missing',
            style: context.tt.bodySmall),
      ]),
    );
  }
}

// =====================================================================
// Logs
// =====================================================================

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

  Color _levelColor(String lv) => switch (lv.toLowerCase()) {
        'ok' => const Color(0xFF1FAD6B),
        'warn' => const Color(0xFFF08A24),
        'error' => const Color(0xFFE5484D),
        _ => const Color(0xFF2F9DE4),
      };

  @override
  Widget build(BuildContext context) {
    final shown = _level.isEmpty
        ? _logs
        : _logs.where((l) => asStr((l as Map)['level']).toLowerCase() == _level).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Live logs'),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)]),
      body: PaperBackground(child: SafeArea(top: false, child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 6),
          child: Row(children: [
            Expanded(child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final lv in ['', 'info', 'ok', 'warn', 'error']) ...[
                  PillChoice(
                    label: lv.isEmpty ? 'All' : lv,
                    selected: _level == lv,
                    onTap: () => setState(() => _level = lv)),
                  const SizedBox(width: 7),
                ],
              ]),
            )),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Auto', style: context.tt.titleSmall),
              Switch(value: _auto, onChanged: _toggleAuto),
            ]),
          ]),
        ),
        Expanded(child: _loading
            ? const ShimmerList()
            : _error != null
                ? ErrorView(message: _error!, onRetry: _load)
                : shown.isEmpty
                    ? const EmptyState(icon: Icons.terminal_rounded,
                        title: 'No logs', message: 'Nothing at this level yet.')
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                        itemCount: shown.length,
                        itemBuilder: (_, i) {
                          final l = (shown[i] as Map).cast<String, dynamic>();
                          final lv = asStr(l['level']);
                          final text =
                              '${fmtTs(l['ts'])} [$lv] ${asStr(l['src'])}: ${asStr(l['msg'])}';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: GlassCard(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 13, vertical: 10),
                              child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Container(
                                  width: 8, height: 8,
                                  margin: const EdgeInsets.only(top: 5),
                                  decoration: BoxDecoration(
                                      color: _levelColor(lv),
                                      shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 10),
                                Expanded(child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                  Row(children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: _levelColor(lv).withOpacity(0.13),
                                        borderRadius: BorderRadius.circular(999)),
                                      child: Text(lv.toUpperCase(),
                                          style: TextStyle(fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              color: _levelColor(lv))),
                                    ),
                                    const SizedBox(width: 7),
                                    Text('${asStr(l['src'])} • ${fmtTs(l['ts'])}',
                                        style: context.tt.labelSmall),
                                    const Spacer(),
                                    InkWell(
                                      onTap: () {
                                        Clipboard.setData(ClipboardData(text: text));
                                        toast(context, 'Copied');
                                      },
                                      child: Icon(Icons.copy_rounded, size: 15,
                                          color: context.tokens.faintText),
                                    ),
                                  ]),
                                  const SizedBox(height: 4),
                                  Text(asStr(l['msg']),
                                      style: const TextStyle(fontSize: 12.5,
                                          fontWeight: FontWeight.w500, height: 1.35)),
                                ])),
                              ]),
                            ),
                          );
                        })),
      ]))),
    );
  }
}

// =====================================================================
// Settings
// =====================================================================

class SettingsScreen extends StatefulWidget {
  final VoidCallback onLogout;
  const SettingsScreen({super.key, required this.onLogout});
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
    if (!await confirmDialog(context, title, body, danger: true)) return;
    try {
      await ApiClient.instance.postJson(path);
      if (mounted) toast(context, '$title done');
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }

  Widget _row(IconData icon, String title, String? sub, VoidCallback? onTap,
      {bool danger = false}) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(children: [
            IconBadge(icon, size: 38),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: context.tt.titleSmall?.copyWith(
                  color: danger ? const Color(0xFFC62F35) : null)),
              if (sub != null) Text(sub, style: context.tt.bodySmall),
            ])),
            if (onTap != null)
              Icon(Icons.chevron_right_rounded, color: context.tokens.faintText, size: 19),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: PaperBackground(child: SafeArea(top: false,
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 32), children: [
          const SectionHeader('Server'),
          GlassCard(child: Column(children: [
            TextField(controller: _url,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                    labelText: 'Server URL', prefixIcon: Icon(Icons.dns_rounded))),
            const SizedBox(height: 14),
            PrimaryButton(label: 'Save server URL', icon: Icons.save_rounded,
              onPressed: () async {
                await ApiClient.instance.setBaseUrl(_url.text);
                if (mounted) toast(context, 'Server URL saved. Log in again if the session does not carry over.');
              }),
          ])),
          const SizedBox(height: 20),
          const SectionHeader('About'),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Column(children: [
              _row(Icons.phone_android_rounded, 'TSun Controller',
                  'App v$kAppVersion ($kAppBuild)', null),
              const Divider(),
              _row(Icons.system_update_rounded, 'Check for updates',
                  'Latest version on GitHub',
                  () => checkForUpdateManually(context)),
              const Divider(),
              _row(Icons.dns_rounded, 'Server', ApiClient.instance.baseUrl, null),
              if (_status != null) ...[
                const Divider(),
                _row(Icons.verified_rounded, 'Server status',
                    'v${asStr(_status!['version'], '—')} • scheduler '
                    '${asBool((_status!['scheduler'] as Map?)?['started']) ? 'on' : 'off'} • '
                    'uptime ${fmtUptime(asDouble(_status!['uptime_s']))}', null),
              ],
              const Divider(),
              Padding(padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                    'Thin client: this app contains no backend code, no accounts and no keys. It only calls your server over HTTPS with your own login. The password is never stored; only the session cookie is kept in secure storage.',
                    style: context.tt.bodySmall)),
            ]),
          ),
          const SizedBox(height: 20),
          const SectionHeader('Danger zone'),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Column(children: [
              _row(Icons.delete_sweep_rounded, 'Clear liked-players cache', null,
                  () => _danger('Clear cache', 'Clear the liked-players cache?', '/api/clear-cache'), danger: true),
              const Divider(),
              _row(Icons.restart_alt_rounded, 'Reset quotas', null,
                  () => _danger('Reset quotas', 'Reset all daily quota trackers?', '/api/reset-quotas'), danger: true),
              const Divider(),
              _row(Icons.delete_forever_rounded, 'Wipe history', null, () async {
                if (await confirmDialog(context, 'Wipe history',
                    'Delete ALL history entries?', danger: true)) {
                  try {
                    await ApiClient.instance.deleteJson('/api/history', q: {'all': '1'});
                    if (mounted) toast(context, 'History wiped');
                  } on ApiException catch (e) { if (mounted) toast(context, e.message); }
                }
              }, danger: true),
            ]),
          ),
          const SizedBox(height: 22),
          PrimaryButton(
            label: 'Logout', icon: Icons.logout_rounded,
            onPressed: () async {
              await ApiClient.instance.logout();
              widget.onLogout();
              if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
            }),
        ]))),
      );
}
