import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api.dart';
import '../theme.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _q = TextEditingController();
  String _server = '';
  String _source = '';
  int _days = 0;
  List<dynamic> _rows = [];
  int _total = 0;
  int _offset = 0;
  static const int _limit = 25;
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final q = <String, String>{
        'limit': '$_limit', 'offset': '$_offset',
        if (_q.text.trim().isNotEmpty) 'q': _q.text.trim(),
        if (_server.isNotEmpty) 'server': _server,
        if (_source.isNotEmpty) 'source': _source,
        if (_days > 0) 'days': '$_days',
      };
      final d = await ApiClient.instance.getJson('/api/history', q: q);
      if (!mounted) return;
      setState(() {
        _rows = ((d as Map)['rows'] as List?) ?? [];
        _total = asInt(d['total']);
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  Future<void> _export() async {
    try {
      final csv = await ApiClient.instance.getText('/api/history/export');
      if (!mounted) return;
      showDialog(context: context, builder: (_) => AlertDialog(
        title: const Text('History CSV'),
        content: SizedBox(width: double.maxFinite,
          child: SingleChildScrollView(child: SelectableText(csv.length > 4000
              ? '${csv.substring(0, 4000)}\n… (truncated in preview, copy gives full text)'
              : csv))),
        actions: [
          TextButton(onPressed: () {
            Clipboard.setData(ClipboardData(text: csv));
            toast(context, 'CSV copied to clipboard');
          }, child: const Text('Copy CSV')),
          TextButton(onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ]));
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: Column(children: [
        Row(children: [
          Expanded(child: TextField(controller: _q,
            decoration: const InputDecoration(
                labelText: 'Search UID / player', border: OutlineInputBorder()),
            onSubmitted: (_) { _offset = 0; _load(); })),
          const SizedBox(width: 8),
          IconButton(icon: const Icon(Icons.search),
              onPressed: () { _offset = 0; _load(); }),
          IconButton(icon: const Icon(Icons.download), onPressed: _export,
              tooltip: 'Export CSV'),
        ]),
        const SizedBox(height: 8),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          ChoiceChip(label: const Text('All servers'), selected: _server.isEmpty,
              onSelected: (_) => setState(() { _server = ''; _offset = 0; _load(); })),
          for (final s in kServers) Padding(padding: const EdgeInsets.only(left: 6),
            child: ChoiceChip(label: Text(s), selected: _server == s,
                onSelected: (_) => setState(() { _server = s; _offset = 0; _load(); }))),
          const SizedBox(width: 12),
          for (final src in ['', 'manual', 'job'])
            Padding(padding: const EdgeInsets.only(left: 6),
              child: ChoiceChip(label: Text(src.isEmpty ? 'Any source' : src),
                  selected: _source == src,
                  onSelected: (_) => setState(() { _source = src; _offset = 0; _load(); }))),
          const SizedBox(width: 12),
          for (final d in [0, 1, 7, 30])
            Padding(padding: const EdgeInsets.only(left: 6),
              child: ChoiceChip(label: Text(d == 0 ? 'All time' : '${d}d'),
                  selected: _days == d,
                  onSelected: (_) => setState(() { _days = d; _offset = 0; _load(); }))),
        ])),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('$_total entries'),
          TextButton.icon(
            onPressed: () async {
              if (await confirmDialog(context, 'Wipe history',
                  'Delete ALL history entries? This cannot be undone.')) {
                try {
                  await ApiClient.instance.deleteJson('/api/history', q: {'all': '1'});
                  _offset = 0; _load();
                } on ApiException catch (e) { if (mounted) toast(context, e.message); }
              }
            },
            icon: const Icon(Icons.delete_forever, color: Colors.red),
            label: const Text('Wipe all', style: TextStyle(color: Colors.red))),
        ]),
      ])),
      Expanded(child: _loading
          ? const ShimmerList()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(onRefresh: _load,
                  child: ListView.builder(
                    itemCount: _rows.length,
                    itemBuilder: (_, i) {
                      final r = (_rows[i] as Map).cast<String, dynamic>();
                      return GlassCard(child: ListTile(
                        leading: CircleAvatar(
                          backgroundImage: NetworkImage(ApiClient.instance.avatarUrl(asStr(r['uid']))),
                          onBackgroundImageError: (_, __) {},
                          child: const Icon(Icons.person)),
                        title: Text('${asStr(r['player'], '—')} • +${asInt(r['given'])}'),
                        subtitle: Text(
                          '${asStr(r['uid'])} • ${asStr(r['server'])} • ${asStr(r['source'])}'
                          '${r['job_id'] != null ? ' • job ${r['job_id']}' : ''}\n'
                          '${fmtNum(asInt(r['likes_before']))} → ${fmtNum(asInt(r['likes_after']))} • ${fmtTs(r['ts'])}'
                          '${asStr(r['detail']).isNotEmpty ? '\n${asStr(r['detail'])}' : ''}'),
                        isThreeLine: true,
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(asInt(r['ok']) == 1 ? Icons.check_circle : Icons.error,
                              color: asInt(r['ok']) == 1 ? Colors.green : Colors.red),
                          IconButton(icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              if (await confirmDialog(context, 'Delete entry',
                                  'Delete this history entry?')) {
                                try {
                                  await ApiClient.instance.deleteJson('/api/history',
                                      q: {'id': '${r['id']}'});
                                  _load();
                                } on ApiException catch (e) {
                                  if (mounted) toast(context, e.message);
                                }
                              }
                            }),
                        ]),
                      ));
                    }))),
      Padding(padding: const EdgeInsets.all(8), child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          TextButton(onPressed: _offset > 0
              ? () { _offset -= _limit; _load(); } : null,
              child: const Text('‹ Prev')),
          Text('Page ${(_offset ~/ _limit) + 1}'),
          TextButton(onPressed: _offset + _limit < _total
              ? () { _offset += _limit; _load(); } : null,
              child: const Text('Next ›')),
        ])),
    ]);
  }
}
