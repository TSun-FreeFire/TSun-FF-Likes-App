import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  List<dynamic> _recent = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final s = await ApiClient.instance.getJson('/api/status');
      final st = await ApiClient.instance.getJson('/api/stats');
      List<dynamic> recent = [];
      try {
        final h = await ApiClient.instance.getJson('/api/history', q: {'limit': '5'});
        recent = ((h as Map)['rows'] as List?) ?? [];
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _status = (s as Map).cast<String, dynamic>();
        _stats = (st as Map).cast<String, dynamic>();
        _recent = recent;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { _error = e.message; _loading = false; });
    }
  }

  Future<void> _refreshTokens(bool force) async {
    HapticFeedback.lightImpact();
    try {
      await ApiClient.instance.postJson('/api/tokens/refresh', {'force': force});
      if (mounted) toast(context, force ? 'Force refresh started' : 'Token refresh started');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _clearCache() async {
    if (await confirmDialog(context, 'Clear cache', 'Clear the liked-players cache?')) {
      try {
        await ApiClient.instance.postJson('/api/clear-cache');
        if (mounted) toast(context, 'Cache cleared');
      } on ApiException catch (e) { if (mounted) toast(context, e.message); }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _status == null) return const ShimmerList(grid: true);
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
    final valid = asInt(tokens['valid']);
    final cached = asInt(tokens['cached']);
    final tokenPct = cached == 0 ? 0.0 : valid / cached;
    final last = (_stats?['last'] as Map?)?.cast<String, dynamic>();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, kDockClearance + 16),
        children: [
          // ---------- HERO bento tile ----------
          FadeIn(index: 0, child: GlassCard(
            gradient: context.tokens.accentGradient,
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.favorite_rounded, color: Colors.white, size: 19),
                const SizedBox(width: 8),
                const Text('LIKES TODAY',
                    style: TextStyle(color: Colors.white, fontSize: 12,
                        fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.22),
                    borderRadius: BorderRadius.circular(999)),
                  child: Text('${fmtNum(asInt(likes['today_runs']))} runs today',
                      style: const TextStyle(color: Colors.white, fontSize: 11.5,
                          fontWeight: FontWeight.w700)),
                ),
              ]),
              const SizedBox(height: 8),
              CountUp(asInt(likes['today']),
                  style: const TextStyle(color: Colors.white, fontSize: 52,
                      fontWeight: FontWeight.w800, letterSpacing: -1.6, height: 1.05)),
              const SizedBox(height: 4),
              Text('of ${fmtNum(asInt(s['daily_limit']))} daily limit • '
                  'total ${fmtNum(asInt(likes['total']))} likes all time',
                  style: TextStyle(color: Colors.white.withOpacity(0.88),
                      fontSize: 13, fontWeight: FontWeight.w600)),
            ]),
          )),
          const SizedBox(height: 12),
          // ---------- Bento row ----------
          FadeIn(index: 1, child: GridView.count(
            crossAxisCount: 2, shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.28,
            children: [
              BentoTile(label: 'Total likes', icon: Icons.all_inclusive_rounded,
                  tint: const Color(0xFF8E44EC), value: asInt(likes['total'])),
              BentoTile(label: 'Total runs', icon: Icons.play_circle_rounded,
                  tint: const Color(0xFF2F9DE4), value: asInt(likes['total_runs']),
                  sub: '${fmtNum(asInt(likes['today_runs']))} today'),
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [
                    const IconBadge(Icons.schedule_rounded,
                        color: Color(0xFFF08A24), size: 36),
                    const Spacer(),
                    Text('${fmtNum(asInt(jobs['total']))} total',
                        style: context.tt.labelSmall),
                  ]),
                  const SizedBox(height: 10),
                  Text('${asInt(jobs['active'])} active',
                      style: context.tt.headlineMedium,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('Cron jobs', style: context.tt.bodySmall),
                ]),
              ),
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [
                    const IconBadge(Icons.key_rounded,
                        color: Color(0xFF1FAD6B), size: 36),
                    const Spacer(),
                    Text('${(tokenPct * 100).round()}%',
                        style: context.tt.labelSmall),
                  ]),
                  const SizedBox(height: 10),
                  CountUp(valid, style: context.tt.headlineMedium),
                  Text('Valid tokens • ${fmtNum(asInt(accounts['total']))} accounts',
                      style: context.tt.bodySmall,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
            ],
          )),
          const SizedBox(height: 20),
          // ---------- Quick actions ----------
          FadeIn(index: 2, child: Column(children: [
            const SectionHeader('Quick actions'),
            Row(children: [
              Expanded(child: _QuickAction(
                icon: Icons.favorite_rounded, label: 'Send likes',
                gradient: true, onTap: widget.onSend)),
              const SizedBox(width: 10),
              Expanded(child: _QuickAction(
                icon: Icons.add_rounded, label: 'New job', onTap: widget.onNewJob)),
              const SizedBox(width: 10),
              Expanded(child: _QuickAction(
                icon: Icons.refresh_rounded, label: 'Tokens',
                onTap: () => _refreshTokens(false))),
              const SizedBox(width: 10),
              Expanded(child: _QuickAction(
                icon: Icons.bolt_rounded, label: 'Force',
                onTap: () => _refreshTokens(true))),
            ]),
          ])),
          const SizedBox(height: 20),
          // ---------- Chart ----------
          FadeIn(index: 3, child: Column(children: [
            const SectionHeader('Activity'),
            GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('Last 7 days', style: context.tt.titleMedium),
                const Spacer(),
                Text('${fmtNum(daily.fold<int>(0, (a, d) => a + asInt((d as Map)['likes'])))} likes',
                    style: context.tt.bodySmall),
              ]),
              const SizedBox(height: 14),
              LikesBarChart(items: [
                for (final d in daily)
                  {'label': asStr((d as Map)['day']).substring(5), 'likes': asInt(d['likes'])}
              ]),
            ])),
          ])),
          const SizedBox(height: 20),
          // ---------- Recent activity timeline ----------
          if (_recent.isNotEmpty) ...[
            FadeIn(index: 4, child: Column(children: [
              const SectionHeader('Recent activity'),
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Column(children: [
                  for (var i = 0; i < _recent.length; i++)
                    _TimelineRow(
                      row: (_recent[i] as Map).cast<String, dynamic>(),
                      last: i == _recent.length - 1),
                ]),
              ),
            ])),
            const SizedBox(height: 20),
          ],
          // ---------- System ----------
          FadeIn(index: 5, child: Column(children: [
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
          if (last != null) ...[
            const SizedBox(height: 12),
            FadeIn(index: 6, child: GlassCard(
              child: Row(children: [
                const IconBadge(Icons.history_rounded, size: 38),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Last run — ${asStr(last['player'], '—')}',
                      style: context.tt.titleSmall,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('+${asInt(last['given'])} likes • ${fmtTs(last['ts'])}',
                      style: context.tt.bodySmall),
                ])),
              ]),
            )),
          ],
          const SizedBox(height: 12),
          FadeIn(index: 7, child: Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _clearCache,
              icon: const Icon(Icons.delete_sweep_rounded, size: 18),
              label: const Text('Clear like cache'),
            ),
          )),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool gradient;
  const _QuickAction({required this.icon, required this.label,
    required this.onTap, this.gradient = false});
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        decoration: BoxDecoration(
          gradient: gradient ? t.accentGradient : null,
          color: gradient ? null : t.cardColor,
          borderRadius: BorderRadius.circular(t.mono ? 6 : 22),
          border: Border.all(color: t.borderColor, width: t.borderWidth),
          boxShadow: gradient && !t.mono
              ? const [BoxShadow(color: Color(0x33D6336C), blurRadius: 16, offset: Offset(0, 8))]
              : t.cardShadow,
        ),
        child: Column(children: [
          Icon(icon, size: 22, color: gradient ? Colors.white : context.scheme.primary),
          const SizedBox(height: 7),
          Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700,
              color: gradient ? Colors.white : null),
              maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final Map<String, dynamic> row;
  final bool last;
  const _TimelineRow({required this.row, required this.last});
  @override
  Widget build(BuildContext context) {
    final ok = asInt(row['ok']) == 1;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Column(children: [
        Container(
          width: 11, height: 11, margin: const EdgeInsets.only(top: 5),
          decoration: BoxDecoration(
            color: ok ? const Color(0xFF1FAD6B) : const Color(0xFFE5484D),
            shape: BoxShape.circle,
            border: Border.all(color: context.tokens.cardColor, width: 2),
          ),
        ),
        if (!last)
          Container(width: 2, height: 44,
              color: context.tokens.mutedText.withOpacity(0.18)),
      ]),
      const SizedBox(width: 13),
      Expanded(child: Padding(
        padding: EdgeInsets.only(bottom: last ? 8 : 14, top: 2),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(
                '${asStr(row['player'], '—')}  •  +${asInt(row['given'])} likes',
                style: context.tt.titleSmall,
                maxLines: 1, overflow: TextOverflow.ellipsis)),
            Text(fmtTs(row['ts']), style: context.tt.labelSmall),
          ]),
          Text('${asStr(row['uid'])} • ${asStr(row['server'])} • ${asStr(row['source'])}',
              style: context.tt.bodySmall),
        ]),
      )),
    ]);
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
