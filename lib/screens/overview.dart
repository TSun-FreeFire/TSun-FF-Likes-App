import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';

class OverviewScreen extends StatefulWidget {
  final VoidCallback onNewJob;
  final VoidCallback onSend;
  const OverviewScreen({super.key, required this.onNewJob, required this.onSend});
  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  Map<String, dynamic>? _status;
  Map<String, dynamic>? _stats;
  String? _error;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final s = await ApiClient.instance.getJson('/api/status');
      final st = await ApiClient.instance.getJson('/api/stats');
      if (!mounted) return;
      setState(() {
        _status = (s as Map).cast<String, dynamic>();
        _stats = (st as Map).cast<String, dynamic>();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { _error = e.message; _loading = false; });
    }
  }

  Future<void> _refreshTokens(bool force) async {
    try {
      await ApiClient.instance.postJson('/api/tokens/refresh', {'force': force});
      if (mounted) toast(context, force ? 'Force refresh started' : 'Token refresh started');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _status == null) return const ShimmerList();
    if (_error != null && _status == null) {
      return ErrorView(message: _error!, onRetry: _load);
    }
    final s = _status ?? {};
    final likes = (s['likes'] as Map?)?.cast<String, dynamic>() ?? {};
    final tokens = (s['tokens'] as Map?)?.cast<String, dynamic>() ?? {};
    final accounts = (s['accounts'] as Map?)?.cast<String, dynamic>() ?? {};
    final jobs = (s['jobs'] as Map?)?.cast<String, dynamic>() ?? {};
    final worker = (s['worker'] as Map?)?.cast<String, dynamic>() ?? {};
    final sched = (s['scheduler'] as Map?)?.cast<String, dynamic>() ?? {};
    final daily = (_stats?['daily'] as List?) ?? [];
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        GridView.count(
          crossAxisCount: 2, shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.45,
          children: [
            StatTile(label: 'Likes today', icon: Icons.favorite,
                value: fmtNum(asInt(likes['today']))),
            StatTile(label: 'Total likes', icon: Icons.all_inclusive,
                value: fmtNum(asInt(likes['total']))),
            StatTile(label: 'Runs today', icon: Icons.play_circle,
                value: fmtNum(asInt(likes['today_runs']))),
            StatTile(label: 'Total runs', icon: Icons.history,
                value: fmtNum(asInt(likes['total_runs']))),
            StatTile(label: 'Active jobs', icon: Icons.schedule,
                value: '${asInt(jobs['active'])} / ${asInt(jobs['total'])}'),
            StatTile(label: 'Accounts', icon: Icons.group,
                value: fmtNum(asInt(accounts['total']))),
            StatTile(label: 'Valid tokens', icon: Icons.key,
                value: fmtNum(asInt(tokens['valid']))),
            StatTile(label: 'Uptime', icon: Icons.timer,
                value: fmtUptime(asDouble(s['uptime_s']))),
          ],
        ),
        const SizedBox(height: 12),
        GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Last 7 days', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          SimpleBarChart(items: [
            for (final d in daily)
              {'label': asStr((d as Map)['day']).substring(5), 'likes': asInt(d['likes'])}
          ]),
        ])),
        const SizedBox(height: 12),
        GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('System', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('Version: ${asStr(s['version'], '—')}  •  Daily limit: ${asInt(s['daily_limit'])}'),
          Text('Worker started: ${asBool(worker['started'])}  •  Initial refresh done: ${asBool(worker['initial_refresh_done'])}  •  Refresh busy: ${asBool(worker['refresh_busy'])}'),
          Text('Scheduler started: ${asBool(sched['started'])}  •  Running jobs: ${((sched['running_jobs'] as List?) ?? []).length}'),
          Text('Tokens — valid ${asInt(tokens['valid'])}, expiring ${asInt(tokens['expiring_soon'])}, expired ${asInt(tokens['expired'])}, cached ${asInt(tokens['cached'])}'),
          Text('Server time: ${fmtTs(s['server_time'])}'),
        ])),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(onPressed: widget.onSend,
              icon: const Icon(Icons.favorite), label: const Text('Send likes')),
          OutlinedButton.icon(onPressed: widget.onNewJob,
              icon: const Icon(Icons.add), label: const Text('New job')),
          OutlinedButton.icon(onPressed: () => _refreshTokens(false),
              icon: const Icon(Icons.refresh), label: const Text('Refresh tokens')),
          OutlinedButton.icon(onPressed: () => _refreshTokens(true),
              icon: const Icon(Icons.bolt), label: const Text('Force refresh')),
          OutlinedButton.icon(onPressed: () async {
            if (await confirmDialog(context, 'Clear cache', 'Clear the liked-players cache?')) {
              try {
                await ApiClient.instance.postJson('/api/clear-cache');
                if (mounted) toast(context, 'Cache cleared');
              } on ApiException catch (e) { if (mounted) toast(context, e.message); }
            }
          }, icon: const Icon(Icons.delete_sweep), label: const Text('Clear cache')),
        ]),
        if (_stats?['last'] != null) ...[
          const SizedBox(height: 12),
          GlassCard(child: Text(
              'Last run: ${asStr((_stats!['last'] as Map)['player'], '—')} • +${asInt((_stats!['last'] as Map)['given'])} likes • ${fmtTs((_stats!['last'] as Map)['ts'])}')),
        ],
      ]),
    );
  }
}
