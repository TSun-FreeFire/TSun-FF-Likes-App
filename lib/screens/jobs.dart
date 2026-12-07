import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    HapticFeedback.mediumImpact();
    try {
      await ApiClient.instance.postJson('/api/jobs/$id/run');
      if (mounted) toast(context, 'Job started');
      load();
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }

  Future<void> _delete(Map job) async {
    if (!await confirmDialog(context, 'Delete job',
        'Delete job for ${asStr(job['player'], asStr(job['uid']))}?',
        danger: true)) return;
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
        builder: (_) => DraggableScrollableSheet(expand: false, initialChildSize: 0.78,
          builder: (_, c) => ListView(controller: c,
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 28), children: [
            Row(children: [
              AvatarX(uid: asStr(job['uid']), size: 42),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Job logs', style: context.tt.titleLarge),
                Text(asStr(job['player'], asStr(job['uid'])),
                    style: context.tt.bodySmall),
              ])),
            ]),
            const SizedBox(height: 14),
            if (logs.isEmpty)
              const EmptyState(icon: Icons.article_rounded,
                  title: 'No logs yet', message: 'Runs of this job will appear here.'),
            for (final l in logs)
              Padding(padding: const EdgeInsets.only(bottom: 9),
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(asInt((l as Map)['ok']) == 1
                        ? Icons.check_circle_rounded : Icons.error_rounded,
                        color: asInt(l['ok']) == 1
                            ? const Color(0xFF1FAD6B) : const Color(0xFFE5484D),
                        size: 19),
                    const SizedBox(width: 10),
                    Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('+${asInt(l['given'])} likes • ${asDouble(l['duration_s'])}s',
                          style: context.tt.titleSmall),
                      Text('${fmtTs(l['ts'])}${asStr(l['detail']).isNotEmpty ? '\n${asStr(l['detail'])}' : ''}',
                          style: context.tt.bodySmall),
                    ])),
                  ]),
                )),
          ])));
    } on ApiException catch (e) { if (mounted) toast(context, e.message); }
  }

  void openCreate([Map<String, dynamic>? job]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => JobFormSheet(job: job),
    ).then((_) => load());
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const ShimmerList();
    if (_error != null) return ErrorView(message: _error!, onRetry: load);
    return Stack(children: [
      RefreshIndicator(onRefresh: load,
        child: _jobs.isEmpty
            ? ListView(children: [
                const SizedBox(height: 90),
                EmptyState(
                  icon: Icons.schedule_rounded,
                  title: 'No jobs yet',
                  message: 'Automate daily likes with a scheduled job.',
                  ctaLabel: 'Create job',
                  onCta: () => openCreate(),
                ),
              ])
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, kDockClearance + 76),
                itemCount: _jobs.length,
                itemBuilder: (_, i) => FadeIn(
                  index: i,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _JobCard(
                      job: (_jobs[i] as Map).cast<String, dynamic>(),
                      onToggle: (v) =>
                          _patch(asInt(_jobs[i]['id']), {'enabled': v}),
                      onRun: () => _run(asInt(_jobs[i]['id'])),
                      onLogs: () => _logs(_jobs[i] as Map),
                      onEdit: () => openCreate(
                          (_jobs[i] as Map).cast<String, dynamic>()),
                      onDelete: () => _delete(_jobs[i] as Map),
                    ),
                  ),
                ))),
      Positioned(
        right: 18, bottom: kDockClearance + 2,
        child: PressScale(
          onTap: () => openCreate(),
          child: Container(
            width: 58, height: 58,
            decoration: BoxDecoration(
              gradient: context.isMono ? null : context.tokens.accentGradient,
              color: context.isMono ? context.scheme.primary : null,
              borderRadius: BorderRadius.circular(context.isMono ? 8 : 19),
              boxShadow: context.isMono
                  ? context.tokens.cardShadow
                  : const [BoxShadow(color: Color(0x40D6336C),
                      blurRadius: 20, offset: Offset(0, 10))],
            ),
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
          ),
        ),
      ),
    ]);
  }
}

class _JobCard extends StatelessWidget {
  final Map<String, dynamic> job;
  final ValueChanged<bool> onToggle;
  final VoidCallback onRun, onLogs, onEdit, onDelete;
  const _JobCard({required this.job, required this.onToggle, required this.onRun,
    required this.onLogs, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final j = job;
    final daily = asStr(j['kind']) == 'daily';
    final schedule = daily
        ? 'Daily ${asStr(j['daily_time'], '09:00')}'
        : 'Every ${asInt(j['interval_minutes'], 60)} min';
    final target = asInt(j['target_likes']);
    final cumulative = asInt(j['total_given'] ?? j['likes_given'] ?? j['given_total']);
    final maxRuns = asInt(j['max_runs']);
    final runsDone = asInt(j['runs_done']);
    double? progress;
    String? progressLabel;
    if (target > 0 && cumulative > 0) {
      progress = cumulative / target;
      progressLabel = '${(progress * 100).round()}%';
    } else if (maxRuns > 0) {
      progress = runsDone / maxRuns;
      progressLabel = '${(progress * 100).round()}%';
    }
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          AvatarX(uid: asStr(j['uid']),
              url: asStr(j['avatar']).isEmpty ? null : asStr(j['avatar']),
              size: 50, heroTag: 'job-${j['id']}'),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(asStr(j['player'], asStr(j['name'], 'UID ${j['uid']}')),
                style: context.tt.titleMedium,
                maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('${asStr(j['uid'])} • ${asStr(j['server'])}',
                style: context.tt.bodySmall),
          ])),
          if (progress != null)
            ProgressRing(progress: progress, size: 46,
                center: Text(progressLabel!,
                    style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800))),
          Switch(value: asBool(j['enabled']), onChanged: onToggle),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 7, runSpacing: 7, children: [
          _Chip(icon: daily ? Icons.calendar_month_rounded : Icons.repeat_rounded,
              label: schedule),
          _Chip(icon: Icons.play_circle_rounded,
              label: 'Runs $runsDone${maxRuns > 0 ? ' / $maxRuns' : ''}'),
          if (target > 0)
            _Chip(icon: Icons.flag_rounded, label: 'Target ${fmtNum(target)}'),
          if (asBool(j['running']))
            const _Chip(icon: Icons.bolt_rounded, label: 'RUNNING', hot: true),
          if (j['last_run'] != null)
            _Chip(icon: Icons.history_rounded,
                label: 'Last +${asInt(j['last_given'])} • ${fmtTs(j['last_run'])}'),
          if (j['expires_at'] != null)
            _Chip(icon: Icons.event_busy_rounded,
                label: 'Expires ${fmtTs(j['expires_at'])}'),
        ]),
        if (asStr(j['note']).isNotEmpty) ...[
          const SizedBox(height: 9),
          Text(asStr(j['note']), style: context.tt.bodySmall),
        ],
        const SizedBox(height: 6),
        Row(children: [
          FilledButton.tonalIcon(
            onPressed: onRun,
            icon: const Icon(Icons.play_arrow_rounded, size: 18),
            label: const Text('Run now'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(context.isMono ? 6 : 999)),
            ),
          ),
          const Spacer(),
          IconButton(tooltip: 'Logs',
              onPressed: onLogs, icon: const Icon(Icons.article_rounded)),
          IconButton(tooltip: 'Edit',
              onPressed: onEdit, icon: const Icon(Icons.edit_rounded)),
          IconButton(tooltip: 'Delete',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_rounded,
                  color: Color(0xFFE5484D))),
        ]),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool hot;
  const _Chip({required this.icon, required this.label, this.hot = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: hot
              ? const Color(0xFF1FAD6B).withOpacity(0.14)
              : context.tokens.accentSoft.withOpacity(0.6),
          borderRadius: BorderRadius.circular(context.isMono ? 4 : 999),
          border: context.isMono
              ? Border.all(color: context.scheme.primary, width: 1) : null,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 12.5,
              color: hot ? const Color(0xFF178A54) : context.scheme.primary),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
              color: hot ? const Color(0xFF178A54) : null)),
        ]),
      );
}

// =====================================================================
// Create / edit form — bottom sheet
// =====================================================================

class JobFormSheet extends StatefulWidget {
  final Map<String, dynamic>? job;
  const JobFormSheet({super.key, this.job});
  @override
  State<JobFormSheet> createState() => _JobFormSheetState();
}

class _JobFormSheetState extends State<JobFormSheet> {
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

  Widget _field(TextEditingController c, String label,
          {TextInputType? kb, IconData? icon}) =>
      Padding(padding: const EdgeInsets.only(bottom: 13),
        child: TextField(controller: c, keyboardType: kb,
            decoration: InputDecoration(
                labelText: label,
                prefixIcon: icon == null ? null : Icon(icon))));

  Widget _groupLabel(String s) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 9),
        child: Text(s.toUpperCase(), style: context.tt.labelSmall));

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.92),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          shrinkWrap: true,
          children: [
            Row(children: [
              Text(widget.job == null ? 'New job' : 'Edit job',
                  style: context.tt.headlineSmall),
              const Spacer(),
              IconButton(tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded)),
            ]),
            _groupLabel('Player'),
            _field(_uid, 'UID (5–15 digits)', kb: TextInputType.number,
                icon: Icons.badge_rounded),
            _field(_name, 'Name (optional)', icon: Icons.person_rounded),
            _groupLabel('Server'),
            PillRow(labels: kServers, selected: _server,
                onChanged: (v) => setState(() => _server = v)),
            _groupLabel('Schedule'),
            PillRow(labels: const ['Interval', 'Daily'],
                values: const ['interval', 'daily'], selected: _kind,
                onChanged: (v) => setState(() => _kind = v)),
            const SizedBox(height: 13),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: _kind == 'interval'
                  ? _field(_interval, 'Interval minutes (1–4320)',
                      kb: TextInputType.number, icon: Icons.repeat_rounded)
                  : _field(_daily, 'Daily time HH:MM (PKT)',
                      icon: Icons.calendar_month_rounded),
            ),
            _groupLabel('Limits'),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _field(_maxRuns, 'Max runs (0 = ∞)',
                  kb: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: _field(_target, 'Target likes (0 = ∞)',
                  kb: TextInputType.number)),
            ]),
            _field(_expires, 'Expires YYYY-MM-DD (optional)',
                icon: Icons.event_rounded),
            _field(_note, 'Note (optional)', icon: Icons.notes_rounded),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Enabled', style: context.tt.titleSmall),
                subtitle: Text('Job runs on its schedule',
                    style: context.tt.bodySmall),
                value: _enabled,
                onChanged: (v) => setState(() => _enabled = v)),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Color(0xFFC62F35),
                  fontWeight: FontWeight.w600, fontSize: 13)),
            ],
            const SizedBox(height: 16),
            GradientButton(
              label: widget.job == null ? 'Create job' : 'Save changes',
              icon: Icons.check_rounded,
              busy: _busy,
              onPressed: _busy ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
