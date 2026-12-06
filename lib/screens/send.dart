import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';

class SendScreen extends StatefulWidget {
  const SendScreen({super.key});
  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  final _uid = TextEditingController();
  String _server = 'PK';
  Map<String, dynamic>? _player;
  Map<String, dynamic>? _result;
  List<dynamic> _recent = [];
  bool _busy = false;
  bool _looking = false;
  String? _error;

  @override
  void initState() { super.initState(); _loadRecent(); }

  Future<void> _loadRecent() async {
    try {
      final d = await ApiClient.instance.getJson('/api/history', q: {'limit': '8'});
      if (mounted) setState(() => _recent = ((d as Map)['rows'] as List?) ?? []);
    } catch (_) {}
  }

  Future<void> _lookup() async {
    final uid = _uid.text.trim();
    if (!RegExp(r'^\d{5,15}$').hasMatch(uid)) {
      setState(() => _error = 'UID must be 5–15 digits.');
      return;
    }
    setState(() { _looking = true; _error = null; });
    try {
      final d = await ApiClient.instance.getJson('/api/player/$uid');
      if (mounted) setState(() => _player = (d as Map).cast<String, dynamic>());
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _looking = false);
    }
  }

  Future<void> _send() async {
    final uid = _uid.text.trim();
    if (!RegExp(r'^\d{5,15}$').hasMatch(uid)) {
      setState(() => _error = 'UID must be 5–15 digits.');
      return;
    }
    setState(() { _busy = true; _error = null; _result = null; });
    try {
      final d = await ApiClient.instance.getJson('/like',
          q: {'uid': uid, 'server_name': _server});
      if (!mounted) return;
      setState(() => _result = (d as Map).cast<String, dynamic>());
      _loadRecent();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return ListView(padding: const EdgeInsets.all(16), children: [
      GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Send likes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        TextField(controller: _uid, keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Player UID', border: const OutlineInputBorder(),
              suffixIcon: IconButton(icon: const Icon(Icons.search),
                  onPressed: _looking ? null : _lookup),
            ),
            onChanged: (_) => setState(() => _player = null)),
        const SizedBox(height: 12),
        Wrap(spacing: 6, children: [
          for (final s in kServers)
            ChoiceChip(label: Text(s), selected: _server == s,
                onSelected: (_) => setState(() => _server = s)),
        ]),
        if (_looking) const Padding(padding: EdgeInsets.all(8),
            child: LinearProgressIndicator()),
        if (_player != null) ...[
          const SizedBox(height: 12),
          ListTile(
            leading: CircleAvatar(
                backgroundImage: NetworkImage(ApiClient.instance.avatarUrl(_uid.text.trim())),
                onBackgroundImageError: (_, __) {},
                child: const Icon(Icons.person)),
            title: Text(asStr(_player!['name'], 'Unknown player')),
            subtitle: Text('UID ${_uid.text.trim()} • $_server'),
          ),
        ],
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8),
            child: Text(_error!, style: const TextStyle(color: Colors.red))),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: _busy ? null : _send,
          icon: _busy
              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.favorite),
          label: Text(_busy ? 'Sending…' : 'Send likes'),
        )),
      ])),
      if (r != null) ...[
        const SizedBox(height: 12),
        GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(asInt(r['status']) == 1 ? '✅ Likes sent' : '⚠️ No likes added',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('${asStr(r['PlayerNickname'], '—')}  •  UID ${asStr(r['UID'])}'),
          Text('${fmtNum(asInt(r['LikesbeforeCommand']))}  →  ${fmtNum(asInt(r['LikesafterCommand']))}'),
          Text('Given by API: ${asInt(r['LikesGivenByAPI'])}  •  External: ${asInt(r['LikesGivenByExternalAPI'])}  •  Local accounts: ${asInt(r['LikesGivenByLocalAccounts'])}'),
          if (r['remains'] != null) Text('Remains: ${r['remains']}'),
          if (r['detail'] != null) Text(asStr(r['detail'])),
          if ((r['external_api'] as Map?) != null)
            Text('External: ${asStr((r['external_api'] as Map)['message'])} ${asStr((r['external_api'] as Map)['error'])}'),
        ])),
      ],
      const SizedBox(height: 16),
      const Text('Recent sends', style: TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      for (final row in _recent)
        GlassCard(child: ListTile(
          dense: true,
          leading: CircleAvatar(
              backgroundImage: NetworkImage(ApiClient.instance.avatarUrl(asStr((row as Map)['uid']))),
              onBackgroundImageError: (_, __) {},
              child: const Icon(Icons.person)),
          title: Text('${asStr(row['player'], '—')} • +${asInt(row['given'])}'),
          subtitle: Text('${asStr(row['uid'])} • ${asStr(row['server'])} • ${fmtTs(row['ts'])} • ${asStr(row['source'])}'),
          trailing: Icon(asInt(row['ok']) == 1 ? Icons.check_circle : Icons.error,
              color: asInt(row['ok']) == 1 ? Colors.green : Colors.red),
        )),
    ]);
  }
}
