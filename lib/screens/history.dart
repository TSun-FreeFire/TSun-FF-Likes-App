import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api.dart';
import '../theme.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with AutomaticKeepAliveClientMixin<HistoryScreen> {
  @override
  bool get wantKeepAlive => true;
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

  Future<void> _wipe() async {
    if (await confirmDialog(context, 'Wipe history',
        'Delete ALL history entries? This cannot be undone.', danger: true)) {
      try {
        await ApiClient.instance.deleteJson('/api/history', q: {'all': '1'});
        _offset = 0; _load();
      } on ApiException catch (e) { if (mounted) toast(context, e.message); }
    }
  }

  Widget _filterRow(List<Widget> children) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: 7),
            children[i],
          ],
        ]),
      );

  Future<void> _deleteRow(Map<String, dynamic> r) async {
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
  }

  Widget _entryCard(int i) {
    final r = (_rows[i] as Map).cast<String, dynamic>();
    return FadeIn(index: i, child: Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _HistoryCard(row: r, onDelete: () => _deleteRow(r)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // AutomaticKeepAliveClientMixin
    // The whole page — search bar, both filter DockBoxes, the entries
    // header row, the entry cards and the pagination bar — lives in ONE
    // ListView, so scrolling anywhere scrolls everything. (Previously the
    // header widgets were pinned above a separate entries-only list.)
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, kDockClearance),
        children: [
          Row(children: [
            Expanded(child: TextField(
              controller: _q,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) { _offset = 0; _load(); },
              decoration: InputDecoration(
                hintText: 'Search UID or player…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  icon: const Icon(Icons.arrow_forward_rounded),
                  onPressed: () { _offset = 0; _load(); }),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kRadiusMd)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kRadiusMd),
                    borderSide: BorderSide(color: context.tokens.borderColor,
                        width: context.tokens.borderWidth)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kRadiusMd),
                    borderSide: BorderSide(color: context.scheme.primary, width: 1.8)),
              ),
            )),
            const SizedBox(width: 9),
            IconButton(
              tooltip: 'Export CSV',
              onPressed: _export,
              icon: const Icon(Icons.download_rounded),
              style: IconButton.styleFrom(
                backgroundColor: context.tokens.cardColor,
                side: BorderSide(color: context.tokens.borderColor,
                    width: context.tokens.borderWidth),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(kRadiusMd)),
                padding: const EdgeInsets.all(13),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: DockBox(child: _filterRow([
              PillChoice(label: 'All servers', selected: _server.isEmpty,
                  onTap: () => setState(() { _server = ''; _offset = 0; _load(); })),
              for (final s in kServers)
                PillChoice(label: s, selected: _server == s,
                    onTap: () => setState(() { _server = s; _offset = 0; _load(); })),
            ])),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: DockBox(child: _filterRow([
              for (final src in ['', 'manual', 'job'])
                PillChoice(
                    label: src.isEmpty ? 'Any source' : src,
                    icon: src == 'job' ? Icons.schedule_rounded : src == 'manual' ? Icons.touch_app_rounded : Icons.all_inclusive_rounded,
                    selected: _source == src,
                    onTap: () => setState(() { _source = src; _offset = 0; _load(); })),
              for (final d in [0, 1, 7, 30])
                PillChoice(label: d == 0 ? 'All time' : 'Last ${d}d',
                    selected: _days == d,
                    onTap: () => setState(() { _days = d; _offset = 0; _load(); })),
            ])),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Text('$_total entries', style: context.tt.titleSmall),
            const Spacer(),
            TextButton.icon(
              onPressed: _wipe,
              icon: const Icon(Icons.delete_forever_rounded,
                  color: Color(0xFFE5484D), size: 18),
              label: const Text('Wipe all',
                  style: TextStyle(color: Color(0xFFE5484D))),
            ),
          ]),
          const SizedBox(height: 2),
          if (_loading)
            const ShimmerCards()
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: ErrorView(message: _error!, onRetry: _load),
            )
          else if (_rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: EmptyState(
                  icon: Icons.history_rounded,
                  title: 'No history found',
                  message: 'Try different filters, or send some likes first.'),
            )
          else ...[
            for (var i = 0; i < _rows.length; i++) _entryCard(i),
          ],
          const SizedBox(height: 2),
          Center(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: context.tokens.cardColor,
              borderRadius: BorderRadius.circular(kRadiusMd),
              border: Border.all(color: context.tokens.borderColor,
                  width: context.tokens.borderWidth),
              boxShadow: context.tokens.cardShadow,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                tooltip: 'Previous page',
                onPressed: _offset > 0 ? () { _offset -= _limit; _load(); } : null,
                icon: const Icon(Icons.chevron_left_rounded)),
              Text('Page ${(_offset ~/ _limit) + 1} of '
                  '${((_total + _limit - 1) ~/ _limit).clamp(1, 9999)}',
                  style: context.tt.titleSmall),
              IconButton(
                tooltip: 'Next page',
                onPressed: _offset + _limit < _total
                    ? () { _offset += _limit; _load(); } : null,
                icon: const Icon(Icons.chevron_right_rounded)),
            ]),
          )),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final Map<String, dynamic> row;
  final VoidCallback onDelete;
  const _HistoryCard({required this.row, required this.onDelete});
  @override
  Widget build(BuildContext context) {
    final r = row;
    final ok = asInt(r['ok']) == 1;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AvatarX(uid: asStr(r['uid']), size: 46),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(asStr(r['player'], '—'),
                style: context.tt.titleSmall,
                maxLines: 1, overflow: TextOverflow.ellipsis)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: ok
                    ? const Color(0xFF1FAD6B).withOpacity(0.13)
                    : const Color(0xFFE5484D).withOpacity(0.12),
                borderRadius: BorderRadius.circular(999)),
              child: Text('+${asInt(r['given'])}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800,
                      color: ok ? const Color(0xFF178A54) : const Color(0xFFC62F35))),
            ),
          ]),
          const SizedBox(height: 3),
          Text('${asStr(r['uid'])} • ${asStr(r['server'])} • ${asStr(r['source'])}'
              '${r['job_id'] != null ? ' • job ${r['job_id']}' : ''}',
              style: context.tt.bodySmall),
          Text('${fmtNum(asInt(r['likes_before']))} → ${fmtNum(asInt(r['likes_after']))} • ${fmtTs(r['ts'])}',
              style: context.tt.bodySmall),
          if (asStr(r['detail']).isNotEmpty)
            Text(asStr(r['detail']), style: context.tt.bodySmall,
                maxLines: 2, overflow: TextOverflow.ellipsis),
        ])),
        IconButton(
          tooltip: 'Delete entry',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline_rounded, size: 19),
          visualDensity: VisualDensity.compact,
        ),
      ]),
    );
  }
}
