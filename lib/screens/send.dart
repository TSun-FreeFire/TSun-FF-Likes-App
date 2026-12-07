import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    setState(() { _busy = true; _error = null; });
    try {
      final d = await ApiClient.instance.getJson('/like',
          q: {'uid': uid, 'server_name': _server});
      if (!mounted) return;
      final result = (d as Map).cast<String, dynamic>();
      HapticFeedback.heavyImpact();
      setState(() => _busy = false);
      _loadRecent();
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => _ResultSheet(result: result, server: _server),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, kDockClearance + 16),
      children: [
        FadeIn(index: 0, child: GlassCard(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('Send likes', style: context.tt.headlineSmall),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: context.tokens.accentSoft,
                  borderRadius: BorderRadius.circular(999)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.bolt_rounded, size: 13, color: context.scheme.primary),
                  const SizedBox(width: 4),
                  Text('Instant', style: context.tt.labelSmall),
                ]),
              ),
            ]),
            const SizedBox(height: 6),
            Text('Enter a player UID, pick a server, send.',
                style: context.tt.bodySmall),
            const SizedBox(height: 18),
            TextField(
              controller: _uid,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _lookup(),
              onChanged: (_) => setState(() => _player = null),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800,
                  letterSpacing: 0.6),
              decoration: InputDecoration(
                labelText: 'Player UID',
                hintText: 'e.g. 123456789',
                suffixIcon: IconButton(
                  tooltip: 'Look up player',
                  icon: _looking
                      ? const SizedBox(width: 19, height: 19,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.search_rounded),
                  onPressed: _looking ? null : _lookup,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('SERVER', style: context.tt.labelSmall),
            const SizedBox(height: 9),
            PillRow(
              labels: kServers, selected: _server,
              onChanged: (v) => setState(() => _server = v),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              child: _player == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: context.tokens.accentSoft.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(
                              context.isMono ? 6 : 20),
                          border: context.isMono
                              ? Border.all(color: context.scheme.primary, width: 1.2)
                              : null,
                        ),
                        child: Row(children: [
                          AvatarX(uid: _uid.text.trim(), size: 52,
                              heroTag: 'player-${_uid.text.trim()}'),
                          const SizedBox(width: 13),
                          Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(asStr(_player!['name'], 'Unknown player'),
                                style: context.tt.titleMedium,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text('UID ${_uid.text.trim()} • $_server',
                                style: context.tt.bodySmall),
                          ])),
                          Icon(Icons.verified_rounded,
                              color: context.scheme.primary, size: 20),
                        ]),
                      ),
                    ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Row(children: [
                const Icon(Icons.error_rounded, color: Color(0xFFE5484D), size: 17),
                const SizedBox(width: 7),
                Expanded(child: Text(_error!,
                    style: const TextStyle(color: Color(0xFFC62F35),
                        fontWeight: FontWeight.w600, fontSize: 13))),
              ]),
            ],
            const SizedBox(height: 20),
            GradientButton(
              label: _busy ? 'Sending…' : 'Send likes',
              icon: Icons.favorite_rounded,
              busy: _busy,
              onPressed: _busy ? null : _send,
            ),
          ]),
        )),
        const SizedBox(height: 22),
        FadeIn(index: 1, child: const SectionHeader('Recent sends')),
        if (_recent.isEmpty)
          FadeIn(index: 2, child: const EmptyState(
            icon: Icons.favorite_border_rounded,
            title: 'No sends yet',
            message: 'Your recent like sends will appear here.'))
        else
          for (var i = 0; i < _recent.length; i++)
            FadeIn(index: i + 2, child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _RecentCard(row: (_recent[i] as Map).cast<String, dynamic>()),
            )),
      ],
    );
  }
}

class _RecentCard extends StatelessWidget {
  final Map<String, dynamic> row;
  const _RecentCard({required this.row});
  @override
  Widget build(BuildContext context) {
    final ok = asInt(row['ok']) == 1;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        AvatarX(uid: asStr(row['uid']), size: 44),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${asStr(row['player'], '—')}',
              style: context.tt.titleSmall,
              maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('${asStr(row['uid'])} • ${asStr(row['server'])} • ${asStr(row['source'])} • ${fmtTs(row['ts'])}',
              style: context.tt.bodySmall,
              maxLines: 1, overflow: TextOverflow.ellipsis),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: ok
                ? const Color(0xFF1FAD6B).withOpacity(0.13)
                : const Color(0xFFE5484D).withOpacity(0.12),
            borderRadius: BorderRadius.circular(999)),
          child: Text('+${asInt(row['given'])}',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800,
                  color: ok ? const Color(0xFF178A54) : const Color(0xFFC62F35))),
        ),
      ]),
    );
  }
}

class _ResultSheet extends StatelessWidget {
  final Map<String, dynamic> result;
  final String server;
  const _ResultSheet({required this.result, required this.server});
  @override
  Widget build(BuildContext context) {
    final r = result;
    final okStatus = asInt(r['status']) == 1;
    final before = asInt(r['LikesbeforeCommand']);
    final after = asInt(r['LikesafterCommand']);
    final given = asInt(r['LikesGivenByAPI']);
    final ext = asInt(r['LikesGivenByExternalAPI']);
    final local = asInt(r['LikesGivenByLocalAccounts']);
    final extApi = (r['external_api'] as Map?)?.cast<String, dynamic>();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 74, height: 74,
            decoration: BoxDecoration(
              gradient: context.isMono ? null : context.tokens.accentGradient,
              color: context.isMono ? context.scheme.primary : null,
              shape: BoxShape.circle,
              boxShadow: context.isMono
                  ? null
                  : const [BoxShadow(color: Color(0x40D6336C),
                      blurRadius: 22, offset: Offset(0, 10))],
            ),
            child: Icon(okStatus ? Icons.favorite_rounded : Icons.heart_broken_rounded,
                color: Colors.white, size: 34),
          ),
          const SizedBox(height: 16),
          Text(okStatus ? 'Likes sent!' : 'No likes added',
              style: context.tt.headlineSmall),
          const SizedBox(height: 4),
          Text('${asStr(r['PlayerNickname'], '—')} • UID ${asStr(r['UID'])} • $server',
              style: context.tt.bodySmall, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          GlassCard(
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Column(children: [
                  Text(fmtNum(before), style: context.tt.titleLarge),
                  Text('before', style: context.tt.bodySmall),
                ]),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Icon(Icons.arrow_forward_rounded,
                      color: context.scheme.primary),
                ),
                Column(children: [
                  Text(fmtNum(after), style: context.tt.titleLarge),
                  Text('after', style: context.tt.bodySmall),
                ]),
                const SizedBox(width: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1FAD6B).withOpacity(0.14),
                    borderRadius: BorderRadius.circular(999)),
                  child: Text('+$given',
                      style: const TextStyle(fontWeight: FontWeight.w800,
                          fontSize: 14, color: Color(0xFF178A54))),
                ),
              ]),
              const SizedBox(height: 16),
              SplitBar(external: ext, local: local),
              const SizedBox(height: 9),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('External API • $ext', style: context.tt.bodySmall),
                Text('Local accounts • $local', style: context.tt.bodySmall),
              ]),
              if (r['remains'] != null) ...[
                const SizedBox(height: 10),
                Text('Remains today: ${r['remains']}', style: context.tt.bodySmall),
              ],
              if (extApi != null &&
                  (asStr(extApi['message']).isNotEmpty || asStr(extApi['error']).isNotEmpty)) ...[
                const SizedBox(height: 6),
                Text('${asStr(extApi['message'])} ${asStr(extApi['error'])}'.trim(),
                    style: context.tt.bodySmall, textAlign: TextAlign.center),
              ],
              if (asStr(r['detail']).isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(asStr(r['detail']), style: context.tt.bodySmall,
                    textAlign: TextAlign.center),
              ],
            ]),
          ),
          const SizedBox(height: 18),
          GradientButton(
            label: 'Done',
            onPressed: () => Navigator.pop(context),
          ),
        ]),
      ),
    );
  }
}
