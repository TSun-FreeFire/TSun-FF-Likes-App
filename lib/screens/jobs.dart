import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';

class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key});
  @override
  State<JobsScreen> createState() => JobsScreenState();
}

class JobsScreenState extends State<JobsScreen> {
  List<dynamic> _jobs = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final d = await ApiClient.instance.getJson('/api/jobs');
      if (!mounted) return;
      setState(() { _jobs = ((d as Map)['jobs'] as List?) ?? []; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  Future<void> _patch(int id, Map<String, dynamic> body) async {
    try {
      await ApiClient.instance.patchJson('/api/jobs/$id', body);
      load();
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }

  Future<void> _run(int id) async {
    try {
      await ApiClient.instance.postJson('/api/jobs/$id/run');
      if (mounted) toast(context, 'Job started');
      load();
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }

  Future<void> _delete(Map job) async {
    if (!await confirmDialog(context, 'Delete job',
        'Delete job for ${asStr(job['player'], asStr(job['uid']))}?')) return;
    try {
      await ApiClient.instance.deleteJson('/api/jobs/${job['id']}');
      load();
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }

  Future<void> _logs(Map job) async {
    try {
      final d = await ApiClient.instance.getJson('/api/jobs/${job['id']}/logs',
          q: {'limit': '50'});
      final logs = ((d as Map)['logs'] as List?) ?? [];
      if (!mounted) return;
      showModalBottomSheet(context: context, isScrollControlled: true,
        builder: (_) => DraggableScrollableSheet(expand: false, initialChildSize: 0.75,
          builder: (_, c) => ListView(controller: c, padding: const EdgeInsets.all(16), children: [
            Text('Logs — ${asStr(job['player'])}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            if (logs.isEmpty) const Text('No logs yet'),
            for (final l in logs)
              ListTile(dense: true,
                leading: Icon(asInt((l as Map)['ok']) == 1 ? Icons.check_circle : Icons.error,
                    color: asInt(l['ok']) == 1 ? Colors.green : Colors.red),
                title: Text('+${asInt(l['given'])} likes • ${asDouble(l['duration_s'])}s'),
                subtitle: Text('${fmtTs(l['ts'])}\n${asStr(l['detail'])}'),
                isThreeLine: true),
          ])));
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }

  void openCreate([Map<String, dynamic>? job]) {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => JobFormScreen(job: job),
    )).then((_) => load());
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const ShimmerList();
    if (_error != null) return ErrorView(message: _error!, onRetry: load);
    return Scaffold(
      body: RefreshIndicator(onRefresh: load,
        child: _jobs.isEmpty
            ? ListView(children: const [SizedBox(height: 120),
                Center(child: Text('No jobs yet. Tap + to create one.'))])
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _jobs.length,
                itemBuilder: (_, i) {
                  final j = (_jobs[i] as Map).cast<String, dynamic>();
                  final schedule = asStr(j['kind']) == 'daily'
                      ? 'Daily at ${asStr(j['daily_time'], '09:00')}'
                      : 'Every ${asInt(j['interval_minutes'], 60)} min';
                  return GlassCard(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ListTile(
                      leading: CircleAvatar(
                        backgroundImage: NetworkImage(
                            asStr(j['avatar'], ApiClient.instance.avatarUrl(asStr(j['uid'])))),
                        onBackgroundImageError: (_, __) {},
                        child: const Icon(Icons.person)),
                      title: Text(asStr(j['player'], asStr(j['name'], 'UID ${j['uid']}'))),
                      subtitle: Text('${asStr(j['uid'])} • ${asStr(j['server'])} • $schedule'),
                      trailing: Switch(value: asBool(j['enabled']),
                          onChanged: (v) => _patch(asInt(j['id']), {'enabled': v})),
                    ),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'Runs: ${asInt(j['runs_done'])}${asInt(j['max_runs']) > 0 ? ' / ${asInt(j['max_runs'])}' : ''}'
                        ' • Last: +${asInt(j['last_given'])} ${j['last_run'] != null ? '• ${fmtTs(j['last_run'])}' : ''}'
                        '${asBool(j['running']) ? ' • RUNNING' : ''}'
                        '${asInt(j['target_likes']) > 0 ? ' • Target ${fmtNum(asInt(j['target_likes']))}' : ''}'
                        '${j['expires_at'] != null ? ' • Expires ${fmtTs(j['expires_at'])}' : ''}')),
                    if (asStr(j['note']).isNotEmpty)
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          child: Text(asStr(j['note']))),
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      TextButton.icon(onPressed: () => _run(asInt(j['id'])),
                          icon: const Icon(Icons.play_arrow), label: const Text('Run now')),
                      TextButton.icon(onPressed: () => _logs(j),
                          icon: const Icon(Icons.article), label: const Text('Logs')),
                      TextButton.icon(onPressed: () => openCreate(j),
                          icon: const Icon(Icons.edit), label: const Text('Edit')),
                      TextButton.icon(onPressed: () => _delete(j),
                          icon: const Icon(Icons.delete), label: const Text('Delete')),
                    ]),
                  ]));
                })),
      floatingActionButton: FloatingActionButton(
          onPressed: () => openCreate(), child: const Icon(Icons.add)),
    );
  }
}

class JobFormScreen extends StatefulWidget {
  final Map<String, dynamic>? job;
  const JobFormScreen({super.key, this.job});
  @override
  State<JobFormScreen> createState() => _JobFormScreenState();
}

class _JobFormScreenState extends State<JobFormScreen> {
  late final TextEditingController _uid;
  late final TextEditingController _name;
  late final TextEditingController _interval;
  late final TextEditingController _daily;
  late final TextEditingController _maxRuns;
  late final TextEditingController _target;
  late final TextEditingController _note;
  late final TextEditingController _expires;
  String _server = 'PK';
  String _kind = 'interval';
  bool _enabled = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final j = widget.job ?? {};
    _uid = TextEditingController(text: asStr(j['uid']));
    _name = TextEditingController(text: asStr(j['name']));
    _interval = TextEditingController(text: '${asInt(j['interval_minutes'], 60)}');
    _daily = TextEditingController(text: asStr(j['daily_time'], '10:00'));
    _maxRuns = TextEditingController(text: '${asInt(j['max_runs'])}');
    _target = TextEditingController(text: '${asInt(j['target_likes'])}');
    _note = TextEditingController(text: asStr(j['note']));
    _expires = TextEditingController();
    if (j['server'] != null) _server = asStr(j['server']);
    if (j['kind'] != null) _kind = asStr(j['kind']);
    _enabled = widget.job == null ? true : asBool(j['enabled']);
  }

  String? _validate() {
    if (!RegExp(r'^\d{5,15}$').hasMatch(_uid.text.trim())) return 'UID must be 5–15 digits.';
    if (_kind == 'interval') {
      final v = int.tryParse(_interval.text.trim());
      if (v == null || v < 1 || v > 4320) return 'Interval must be 1–4320 minutes.';
    } else {
      if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d(:[0-5]\d)?$').hasMatch(_daily.text.trim())) {
        return 'Daily time must be HH:MM (24h).';
      }
    }
    final mr = int.tryParse(_maxRuns.text.trim());
    if (mr == null || mr < 0 || mr > 10000) return 'Max runs must be 0–10000.';
    final tg = int.tryParse(_target.text.trim());
    if (tg == null || tg < 0 || tg > 100000000) return 'Target likes must be 0–100000000.';
    if (_expires.text.trim().isNotEmpty &&
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(_expires.text.trim())) {
      return 'Expires date must be YYYY-MM-DD.';
    }
    return null;
  }

  Future<void> _save() async {
    final err = _validate();
    if (err != null) { setState(() => _error = err); return; }
    setState(() { _busy = true; _error = null; });
    final payload = <String, dynamic>{
      'uid': _uid.text.trim(), 'server': _server, 'name': _name.text.trim(),
      'kind': _kind,
      'interval_minutes': int.tryParse(_interval.text.trim()) ?? 60,
      'daily_time': _daily.text.trim(),
      'max_runs': int.tryParse(_maxRuns.text.trim()) ?? 0,
      'target_likes': int.tryParse(_target.text.trim()) ?? 0,
      'note': _note.text.trim(),
      'enabled': _enabled,
      'expires_at': _expires.text.trim().isEmpty ? null : _expires.text.trim(),
    };
    try {
      if (widget.job != null) {
        await ApiClient.instance.patchJson('/api/jobs/${widget.job!['id']}', payload);
      } else {
        await ApiClient.instance.postJson('/api/jobs', payload);
      }
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String label, {TextInputType? kb}) =>
      Padding(padding: const EdgeInsets.only(bottom: 12),
        child: TextField(controller: c, keyboardType: kb,
            decoration: InputDecoration(labelText: label, border: const OutlineInputBorder())));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.job == null ? 'New job' : 'Edit job')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      _field(_uid, 'UID (5–15 digits)', kb: TextInputType.number),
      _field(_name, 'Name (optional)'),
      const Text('Server'),
      Wrap(spacing: 6, children: [
        for (final s in kServers)
          ChoiceChip(label: Text(s), selected: _server == s,
              onSelected: (_) => setState(() => _server = s))]),
      const SizedBox(height: 12),
      const Text('Schedule kind'),
      Wrap(spacing: 6, children: [
        ChoiceChip(label: const Text('Interval'), selected: _kind == 'interval',
            onSelected: (_) => setState(() => _kind = 'interval')),
        ChoiceChip(label: const Text('Daily'), selected: _kind == 'daily',
            onSelected: (_) => setState(() => _kind = 'daily')),
      ]),
      const SizedBox(height: 12),
      if (_kind == 'interval') _field(_interval, 'Interval minutes (1–4320)', kb: TextInputType.number),
      if (_kind == 'daily') _field(_daily, 'Daily time HH:MM (PKT)'),
      _field(_maxRuns, 'Max runs (0 = unlimited)', kb: TextInputType.number),
      _field(_target, 'Target likes (0 = unlimited)', kb: TextInputType.number),
      _field(_expires, 'Expires date YYYY-MM-DD (optional)'),
      _field(_note, 'Note (optional)'),
      SwitchListTile(title: const Text('Enabled'), value: _enabled,
          onChanged: (v) => setState(() => _enabled = v)),
      if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
      const SizedBox(height: 8),
      FilledButton(onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Saving…' : 'Save job')),
    ]),
  );
}
