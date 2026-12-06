import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api.dart';
import '../theme.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  Map<String, dynamic>? _overview;
  Map<String, dynamic>? _periods;
  bool _loading = true;
  String? _error;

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

  Widget _periodCard(String title, Map<String, dynamic> p) => Expanded(
        child: GlassCard(padding: const EdgeInsets.all(12),
          child: Column(children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(fmtNum(asInt(p['likes'])),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text('${asInt(p['runs'])} runs', style: const TextStyle(fontSize: 11)),
            Text(asStr(p['label']), style: const TextStyle(fontSize: 10),
                textAlign: TextAlign.center),
          ])),
      );

  Future<void> _openPeriod(String kind, String key, String label) async {
    try {
      final d = await ApiClient.instance.getJson('/api/analytics/period',
          q: {'kind': kind, 'key': key});
      final m = (d as Map).cast<String, dynamic>();
      final daily = (m['daily'] as List?) ?? (m['days'] as List?) ?? [];
      if (!mounted) return;
      showModalBottomSheet(context: context, isScrollControlled: true,
        builder: (_) => Padding(padding: const EdgeInsets.all(16),
          child: ListView(shrinkWrap: true, children: [
            Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text('Likes: ${fmtNum(asInt(m['likes'] ?? (m['totals'] as Map?)?['likes']))} • Runs: ${asInt(m['runs'] ?? (m['totals'] as Map?)?['runs'])}'),
            const SizedBox(height: 12),
            SimpleBarChart(items: [
              for (final day in daily)
                {'label': asStr((day as Map)['day']).substring(5), 'likes': asInt(day['likes'])}
            ]),
            if ((m['by_uid'] as List?) != null)
              for (final u in (m['by_uid'] as List))
                ListTile(dense: true,
                  title: Text('${asStr((u as Map)['player'], '—')} (${asStr(u['uid'])})'),
                  trailing: Text(fmtNum(asInt(u['likes'] ?? u['all_time'])))),
          ])));
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }

  Future<void> _openUid(Map<String, dynamic> row) async {
    Navigator.push(context, MaterialPageRoute(
        builder: (_) => UidDetailScreen(uid: asStr(row['uid']),
            server: asStr(row['server']))));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const ShimmerList();
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    final o = _overview!;
    final byUid = (o['by_uid'] as List?) ?? [];
    final weeks = (_periods?['weeks'] as List?) ?? [];
    final months = (_periods?['months'] as List?) ?? [];
    return RefreshIndicator(onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(12), children: [
        Row(children: [
          _periodCard('Today', (o['today'] as Map).cast<String, dynamic>()),
          _periodCard('Week', (o['week'] as Map).cast<String, dynamic>()),
        ]),
        Row(children: [
          _periodCard('15 days', (o['period15'] as Map).cast<String, dynamic>()),
          _periodCard('Month', (o['month'] as Map).cast<String, dynamic>()),
        ]),
        GlassCard(child: Text(
            'All time: ${fmtNum(asInt((o['all_time'] as Map)['likes']))} likes • ${fmtNum(asInt((o['all_time'] as Map)['runs']))} runs')),
        const SizedBox(height: 8),
        const Text('Weeks (tap for detail)', style: TextStyle(fontWeight: FontWeight.w800)),
        SimpleBarChart(items: [
          for (final w in weeks)
            {'label': asStr((w as Map)['label']), 'likes': asInt(w['likes'])}
        ]),
        Wrap(spacing: 6, children: [
          for (final w in weeks)
            ActionChip(label: Text(asStr((w as Map)['label'])),
                onPressed: () => _openPeriod('week', asStr(w['key']), asStr(w['label']))),
        ]),
        const SizedBox(height: 12),
        const Text('Months (tap for detail)', style: TextStyle(fontWeight: FontWeight.w800)),
        SimpleBarChart(items: [
          for (final w in months)
            {'label': asStr((w as Map)['label']), 'likes': asInt(w['likes'])}
        ]),
        Wrap(spacing: 6, children: [
          for (final w in months)
            ActionChip(label: Text(asStr((w as Map)['label'])),
                onPressed: () => _openPeriod('month', asStr(w['key']), asStr(w['label']))),
        ]),
        const SizedBox(height: 12),
        const Text('Per player', style: TextStyle(fontWeight: FontWeight.w800)),
        for (final u in byUid)
          GlassCard(child: ListTile(
            leading: CircleAvatar(
              backgroundImage: NetworkImage(ApiClient.instance.avatarUrl(asStr((u as Map)['uid']))),
              onBackgroundImageError: (_, __) {},
              child: const Icon(Icons.person)),
            title: Text('${asStr(u['player'], '—')} • ${asStr(u['uid'])}'),
            subtitle: Text('Today ${asInt(u['today'])} • Week ${asInt(u['week'])} • Month ${asInt(u['month'])} • All ${fmtNum(asInt(u['all_time']))} • ${asInt(u['runs'])} runs'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openUid(u.cast<String, dynamic>()),
          )),
      ]));
  }
}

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

  Future<void> _share() async {
    try {
      final d = await ApiClient.instance.postJson('/api/share',
          {'uid': widget.uid, 'server': widget.server});
      final url = asStr((d as Map)['url']);
      if (!mounted) return;
      showDialog(context: context, builder: (_) => AlertDialog(
        title: const Text('Share link'),
        content: SelectableText(url),
        actions: [
          TextButton(onPressed: () {
            Clipboard.setData(ClipboardData(text: url));
            toast(context, 'Link copied');
          }, child: const Text('Copy link')),
          TextButton(onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ]));
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('UID ${widget.uid}'),
        actions: [IconButton(icon: const Icon(Icons.share), onPressed: _share)]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : ListView(padding: const EdgeInsets.all(16), children: [
                  GlassCard(child: SelectableText(
                      const JsonEncoder.withIndent('  ').convert(_data),
                      style: const TextStyle(fontSize: 12))),
                  const SizedBox(height: 12),
                  FilledButton.icon(onPressed: _share,
                      icon: const Icon(Icons.share), label: const Text('Share this player')),
                ]),
    );
  }
}
