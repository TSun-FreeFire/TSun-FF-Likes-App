import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api.dart';
import '../theme.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with AutomaticKeepAliveClientMixin<AnalyticsScreen> {
  @override
  bool get wantKeepAlive => true;
  Map<String, dynamic>? _overview;
  Map<String, dynamic>? _periods;
  bool _loading = true;
  String? _error;
  String _weekKey = '';
  String _monthKey = '';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final d = await ApiClient.instance.getJson('/api/analytics');
      if (!mounted) return;
      setState(() {
        _overview = ((d as Map)['overview'] as Map).cast<String, dynamic>();
        _periods = (d['periods'] as Map).cast<String, dynamic>();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  Future<void> _openPeriod(String kind, String key, String label) async {
    try {
      final d = await ApiClient.instance.getJson('/api/analytics/period',
          q: {'kind': kind, 'key': key});
      final m = (d as Map).cast<String, dynamic>();
      final daily = (m['daily'] as List?) ?? (m['days'] as List?) ?? [];
      if (!mounted) return;
      showModalBottomSheet(context: context, isScrollControlled: true,
        builder: (_) => DraggableScrollableSheet(expand: false, initialChildSize: 0.8,
          builder: (_, c) => ListView(controller: c,
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 28), children: [
            Text(label, style: context.tt.headlineSmall),
            const SizedBox(height: 4),
            Text('Detailed breakdown', style: context.tt.bodySmall),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: GlassCard(padding: const EdgeInsets.all(14),
                child: Column(children: [
                  CountUp(asInt(m['likes'] ?? (m['totals'] as Map?)?['likes']),
                      style: context.tt.headlineMedium),
                  Text('likes', style: context.tt.bodySmall),
                ]))),
              const SizedBox(width: 12),
              Expanded(child: GlassCard(padding: const EdgeInsets.all(14),
                child: Column(children: [
                  CountUp(asInt(m['runs'] ?? (m['totals'] as Map?)?['runs']),
                      style: context.tt.headlineMedium),
                  Text('runs', style: context.tt.bodySmall),
                ]))),
            ]),
            const SizedBox(height: 14),
            GlassCard(child: LikesBarChart(bars: [
              for (final day in daily)
                ChartBar(
                    date: parseChartDate((day as Map)['day']),
                    likes: asInt(day['likes']))
            ])),
            if ((m['by_uid'] as List?) != null) ...[
              const SizedBox(height: 16),
              const SectionHeader('By player'),
              for (final u in (m['by_uid'] as List))
                Padding(padding: const EdgeInsets.only(bottom: 9),
                  child: GlassCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(children: [
                      AvatarX(uid: asStr((u as Map)['uid']), size: 40),
                      const SizedBox(width: 11),
                      Expanded(child: Text(
                          '${asStr(u['player'], '—')} (${asStr(u['uid'])})',
                          style: context.tt.titleSmall,
                          maxLines: 1, overflow: TextOverflow.ellipsis)),
                      Text(fmtNum(asInt(u['likes'] ?? u['all_time'])),
                          style: context.tt.titleSmall),
                    ]),
                  )),
            ],
          ])));
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }

  Widget _periodTile(String title, Map<String, dynamic> p, IconData icon) =>
      GlassCard(
        padding: const EdgeInsets.all(15),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            IconBadge(icon, size: 34),
            const Spacer(),
            Flexible(child: Text(asStr(p['label']), style: context.tt.labelSmall,
                maxLines: 1, overflow: TextOverflow.ellipsis)),
          ]),
          const SizedBox(height: 10),
          CountUp(asInt(p['likes']), style: context.tt.headlineMedium),
          Text('$title • ${fmtNum(asInt(p['runs']))} runs',
              style: context.tt.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      );

  Widget _periodExplorer(String title, List periods, String kind, String selectedKey,
      ValueChanged<String> onKey) {
    Map<String, dynamic>? sel;
    for (final p in periods) {
      if (asStr((p as Map)['key']) == selectedKey) sel = p.cast<String, dynamic>();
    }
    sel ??= periods.isEmpty ? null : (periods.last as Map).cast<String, dynamic>();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title),
      GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LikesBarChart(
          labelMode: kind == 'month'
              ? ChartLabelMode.monthYear
              : ChartLabelMode.dayNumbers,
          bars: [
            for (final p in periods)
              ChartBar(
                  date: periodStartDate(p as Map),
                  likes: asInt(p['likes']),
                  tooltip: asStr(p['label']),
                  label: asStr(p['label']))
          ],
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final p in periods) ...[
              PillChoice(
                label: asStr((p as Map)['label']),
                selected: sel != null && asStr(p['key']) == asStr(sel['key']),
                onTap: () => onKey(asStr(p['key'])),
              ),
              const SizedBox(width: 7),
            ],
          ]),
        ),
        if (sel != null) ...[
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: Text(
                '${fmtNum(asInt(sel['likes']))} likes • ${fmtNum(asInt(sel['runs']))} runs',
                style: context.tt.titleSmall)),
            FilledButton.tonalIcon(
              onPressed: () => _openPeriod(kind, asStr(sel!['key']), asStr(sel['label'])),
              icon: const Icon(Icons.open_in_full_rounded, size: 16),
              label: const Text('Detail'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 38),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(kRadiusMd))),
            ),
          ]),
        ],
      ])),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // AutomaticKeepAliveClientMixin
    if (_loading) return const ShimmerList(grid: true);
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    final o = _overview!;
    final byUid = (o['by_uid'] as List?) ?? [];
    final weeks = (_periods?['weeks'] as List?) ?? [];
    final months = (_periods?['months'] as List?) ?? [];
    final allTime = (o['all_time'] as Map).cast<String, dynamic>();
    return RefreshIndicator(onRefresh: _load,
      child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, kDockClearance + 16),
          children: [
        FadeIn(index: 0, child: GlassCard(
          dark: true,
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('ALL-TIME LIKES',
                  style: TextStyle(color: Colors.white, fontSize: 11.5,
                      fontWeight: FontWeight.w800, letterSpacing: 1.1)),
              const SizedBox(height: 6),
              CountUp(asInt(allTime['likes']),
                  style: const TextStyle(color: Colors.white, fontSize: 42,
                      fontWeight: FontWeight.w800, letterSpacing: -1.2, height: 1.05)),
              Text('${fmtNum(asInt(allTime['runs']))} runs total',
                  style: TextStyle(color: Colors.white.withOpacity(0.88),
                      fontSize: 12.5, fontWeight: FontWeight.w600)),
            ])),
            Container(
              width: 62, height: 62,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(kRadiusMd)),
              child: const Icon(Icons.emoji_events_rounded,
                  color: Colors.white, size: 30),
            ),
          ]),
        )),
        const SizedBox(height: 12),
        FadeIn(index: 1, child: GridView.count(
          crossAxisCount: 2, shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.3,
          children: [
            _periodTile('Today', (o['today'] as Map).cast<String, dynamic>(),
                Icons.today_rounded),
            _periodTile('This week', (o['week'] as Map).cast<String, dynamic>(),
                Icons.date_range_rounded),
            _periodTile('15 days', (o['period15'] as Map).cast<String, dynamic>(),
                Icons.calendar_view_week_rounded),
            _periodTile('This month', (o['month'] as Map).cast<String, dynamic>(),
                Icons.calendar_month_rounded),
          ],
        )),
        const SizedBox(height: 20),
        if (weeks.isNotEmpty)
          FadeIn(index: 2, child: _periodExplorer('Weeks', weeks, 'week', _weekKey,
              (k) => setState(() => _weekKey = k))),
        if (weeks.isNotEmpty) const SizedBox(height: 20),
        if (months.isNotEmpty)
          FadeIn(index: 3, child: _periodExplorer('Months', months, 'month', _monthKey,
              (k) => setState(() => _monthKey = k))),
        const SizedBox(height: 20),
        FadeIn(index: 4, child: Column(children: [
          const SectionHeader('Per player'),
          if (byUid.isEmpty)
            const EmptyState(icon: Icons.group_rounded,
                title: 'No player data', message: 'Send likes to see per-player stats.')
          else
            for (var i = 0; i < byUid.length; i++)
              Padding(padding: const EdgeInsets.only(bottom: 10),
                child: _PlayerCard(
                  row: (byUid[i] as Map).cast<String, dynamic>(),
                  rank: i + 1,
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => UidDetailScreen(
                          uid: asStr(byUid[i]['uid']),
                          server: asStr(byUid[i]['server'])))),
                )),
        ])),
      ]));
  }
}

class _PlayerCard extends StatelessWidget {
  final Map<String, dynamic> row;
  final int rank;
  final VoidCallback onTap;
  const _PlayerCard({required this.row, required this.rank, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final u = row;
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        SizedBox(width: 26, child: Text('#$rank',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13,
                color: context.tokens.faintText))),
        AvatarX(uid: asStr(u['uid']), size: 46, heroTag: 'uid-${u['uid']}'),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(asStr(u['player'], '—'), style: context.tt.titleSmall,
              maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('Today ${asInt(u['today'])} • Week ${asInt(u['week'])} • Month ${asInt(u['month'])} • ${asInt(u['runs'])} runs',
              style: context.tt.bodySmall,
              maxLines: 1, overflow: TextOverflow.ellipsis),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(fmtNum(asInt(u['all_time'])), style: context.tt.titleMedium),
          Text('all time', style: context.tt.labelSmall),
        ]),
        const SizedBox(width: 4),
        Icon(Icons.chevron_right_rounded, color: context.tokens.faintText, size: 20),
      ]),
    );
  }
}

// =====================================================================
// UID detail
// =====================================================================

class UidDetailScreen extends StatefulWidget {
  final String uid;
  final String server;
  const UidDetailScreen({super.key, required this.uid, required this.server});
  @override
  State<UidDetailScreen> createState() => _UidDetailScreenState();
}

class _UidDetailScreenState extends State<UidDetailScreen> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final d = await ApiClient.instance.getJson('/api/analytics/uid',
          q: {'uid': widget.uid, if (widget.server.isNotEmpty) 'server': widget.server});
      if (mounted) setState(() { _data = (d as Map).cast<String, dynamic>(); _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  static const _monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  /// Unix timestamp → "11 Nov, 5:01 AM" (year added when not the current
  /// year). Values > 1e12 are milliseconds, anything smaller is seconds.
  String _fmtTs(int v) {
    if (v <= 0) return '—';
    final ms = v > 1000000000000 ? v : v * 1000;
    final dt = DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
    var hour = dt.hour % 12;
    if (hour == 0) hour = 12;
    final ampm = dt.hour < 12 ? 'AM' : 'PM';
    final min = dt.minute.toString().padLeft(2, '0');
    final year = dt.year == DateTime.now().year ? '' : ' ${dt.year}';
    return '${dt.day} ${_monthNames[dt.month - 1]}$year, $hour:$min $ampm';
  }

  String _prettifyKey(String key) {
    final words = key.replaceAll('_', ' ').trim();
    if (words.isEmpty) return key;
    return words[0].toUpperCase() + words.substring(1);
  }

  /// Human label for a raw stats-map key ("first_ts" → "First run").
  String _statLabel(String key) {
    const known = {
      'first_ts': 'First run',
      'last_ts': 'Last run',
      'period15': 'Last 15 days',
      'month': 'This month',
      'week': 'This week',
      'today': 'Today',
      'all_time': 'All time',
      'totals': 'Total',
      'runs': 'Runs',
    };
    if (key.endsWith(' runs')) {
      final base = key.substring(0, key.length - ' runs'.length);
      return '${known[base] ?? _prettifyKey(base)} runs';
    }
    return known[key] ?? _prettifyKey(key);
  }

  Widget _statTile(String key, int value) {
    final isDate = key.endsWith('_ts');
    return GlassCard(
      padding: const EdgeInsets.all(15),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center, children: [
        if (isDate)
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
            child: Text(_fmtTs(value), style: context.tt.titleLarge,
                maxLines: 1))
        else
          CountUp(value, style: context.tt.headlineMedium),
        Text(_statLabel(key), style: context.tt.bodySmall,
            maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    );
  }

  Future<void> _share() async {
    try {
      final d = await ApiClient.instance.postJson('/api/share',
          {'uid': widget.uid, 'server': widget.server});
      final url = asStr((d as Map)['url']);
      if (!mounted) return;
      showDialog(context: context, builder: (_) => _ShareLinkDialog(url: url));
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('UID ${widget.uid}'),
        actions: [IconButton(icon: const Icon(Icons.share_rounded), onPressed: _share)]),
      body: PaperBackground(child: SafeArea(top: false, child: _body())),
    );
  }

  Widget _body() {
    if (_loading) return const ShimmerList();
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    final d = _data!;
    final name = asStr(d['player'] ?? d['name'] ?? d['nickname'], '');
    final daily = (d['daily'] as List?) ?? (d['days'] as List?) ?? [];
    // Numeric headline stats, wherever the API puts them.
    final stats = <String, int>{};
    void collect(Map m, [String prefix = '']) {
      m.forEach((k, v) {
        if (v is num) stats['$prefix$k'] = v.toInt();
      });
    }

    collect(d);
    for (final key in ['today', 'week', 'period15', 'month', 'all_time', 'totals']) {
      final v = d[key];
      if (v is Map) {
        if (v['likes'] is num) stats[key] = (v['likes'] as num).toInt();
        if (v['runs'] is num) stats['$key runs'] = (v['runs'] as num).toInt();
      }
    }
    final scalars = d.entries
        .where((e) => e.value is String || e.value is bool)
        .where((e) => !['player', 'name', 'nickname'].contains(e.key))
        .toList();
    return ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 32), children: [
      GlassCard(
        dark: true,
        child: Row(children: [
          AvatarX(uid: widget.uid, size: 62, heroTag: 'uid-${widget.uid}'),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name.isEmpty ? 'UID ${widget.uid}' : name,
                style: const TextStyle(color: Colors.white, fontSize: 19,
                    fontWeight: FontWeight.w800),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('UID ${widget.uid}${widget.server.isNotEmpty ? ' • ${widget.server}' : ''}',
                style: TextStyle(color: Colors.white.withOpacity(0.88),
                    fontSize: 12.5, fontWeight: FontWeight.w600)),
          ])),
        ]),
      ),
      const SizedBox(height: 14),
      if (stats.isNotEmpty)
        GridView.count(
          crossAxisCount: 2, shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.55,
          children: [
            for (final e in stats.entries.take(6)) _statTile(e.key, e.value),
          ],
        ),
      if (daily.isNotEmpty) ...[
        const SizedBox(height: 16),
        GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Daily likes', style: context.tt.titleMedium),
          const SizedBox(height: 12),
          LikesBarChart(bars: [
            for (final day in daily)
              ChartBar(
                  date: parseChartDate((day as Map)['day'] ?? day['label']),
                  likes: asInt(day['likes']))
          ]),
        ])),
      ],
      if (scalars.isNotEmpty) ...[
        const SizedBox(height: 16),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Column(children: [
            for (final e in scalars)
              Padding(padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  Expanded(child: Text(e.key.replaceAll('_', ' '),
                      style: context.tt.titleSmall)),
                  Flexible(child: Text('${e.value}', style: context.tt.bodyMedium,
                      textAlign: TextAlign.right)),
                ])),
          ]),
        ),
      ],
      const SizedBox(height: 18),
      PrimaryButton(label: 'Share this player', icon: Icons.share_rounded,
          onPressed: _share),
    ]);
  }
}

/// Share-link dialog in the app's Mono style: white paper surface, ink
/// border, kRadiusLg corners and the single hard shadow — header with a
/// bordered icon badge, the URL in a bordered inset box, a solid-ink
/// Copy button and an outlined Close button.
class _ShareLinkDialog extends StatelessWidget {
  final String url;
  const _ShareLinkDialog({required this.url});
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      clipBehavior: Clip.none,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(kRadiusLg),
          border: Border.all(color: t.borderColor, width: t.borderWidth),
          boxShadow: t.cardShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              const IconBadge(Icons.share_rounded, size: 40),
              const SizedBox(width: 12),
              Text('Share link', style: context.tt.titleLarge),
            ]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              decoration: BoxDecoration(
                color: t.accentSoft,
                borderRadius: BorderRadius.circular(kRadiusSm),
                border: Border.all(color: t.borderColor, width: 1.2),
              ),
              child: SelectableText(url,
                  style: const TextStyle(fontFamily: 'monospace',
                      fontSize: 13, fontWeight: FontWeight.w600, height: 1.35)),
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Copy link',
              icon: Icons.content_copy_rounded,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: url));
                toast(context, 'Link copied');
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }
}
