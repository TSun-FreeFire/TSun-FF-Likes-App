import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// Fallback app version, used only if the platform channel cannot
/// report the real one. The real version is read at runtime from the
/// installed package (see [getRuntimeVersion]); a unit test keeps
/// these constants in sync with `version:` in pubspec.yaml.
const String kAppVersion = '1.2.0';
const int kAppBuild = 8;

/// Public GitHub repo whose Releases this app checks for updates.
/// No token is used or needed — the repo is public, and no secret
/// of any kind is embedded in the app.
const String kUpdateRepo = 'TSun-FreeFire/TSun-FF-Likes-App';
const String kLatestReleaseUrl =
    'https://api.github.com/repos/$kUpdateRepo/releases/latest';

const _channel = MethodChannel('tsun/updater');

class AppUpdate {
  final String version; // e.g. 1.2.0 (no leading v)
  final String notes;
  final String downloadUrl; // best APK asset for this device, or release page
  final String releaseUrl;
  const AppUpdate({
    required this.version,
    required this.notes,
    required this.downloadUrl,
    required this.releaseUrl,
  });
}

enum UpdateStatus { available, upToDate, failed }

class UpdateOutcome {
  final UpdateStatus status;
  final AppUpdate? update;
  const UpdateOutcome(this.status, [this.update]);
}

// ---------------------------------------------------------------------
// Version parsing / comparison
// ---------------------------------------------------------------------

class ParsedVersion {
  final List<int> core; // 2–4 numeric parts
  final String? pre; // pre-release suffix, null for a clean release
  const ParsedVersion(this.core, this.pre);
}

final _verRe = RegExp(
    r'^v?(\d+)\.(\d+)(?:\.(\d+))?(?:\.(\d+))?(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$');

/// Parses a release tag into a version, or returns null when the tag
/// is not a version at all (e.g. "build99", "latest"). Invalid tags
/// must never be guessed into numbers.
ParsedVersion? tryParseVersion(String v) {
  final m = _verRe.firstMatch(v.trim());
  if (m == null) return null;
  final core = <int>[
    int.parse(m.group(1)!),
    int.parse(m.group(2)!),
    if (m.group(3) != null) int.parse(m.group(3)!),
    if (m.group(4) != null) int.parse(m.group(4)!),
  ];
  return ParsedVersion(core, m.group(5));
}

int _comparePre(String? a, String? b) {
  if (a == null && b == null) return 0;
  if (a == null) return 1; // clean release > pre-release
  if (b == null) return -1;
  final pa = a.split('.'), pb = b.split('.');
  final n = pa.length > pb.length ? pa.length : pb.length;
  for (var i = 0; i < n; i++) {
    if (i >= pa.length) return -1;
    if (i >= pb.length) return 1;
    final na = int.tryParse(pa[i]), nb = int.tryParse(pb[i]);
    if (na != null && nb != null) {
      if (na != nb) return na - nb;
    } else {
      final c = pa[i].compareTo(pb[i]);
      if (c != 0) return c;
    }
  }
  return 0;
}

/// Compares two version strings. Returns a negative number when [a]
/// is older than [b], 0 when equal, positive when newer. Throws
/// [FormatException] when either side is not a valid version tag —
/// callers that read untrusted tags should use [isNewerVersion].
int compareVersions(String a, String b) {
  final va = tryParseVersion(a), vb = tryParseVersion(b);
  if (va == null || vb == null) {
    throw FormatException('Not a version tag: ${va == null ? a : b}');
  }
  final n = va.core.length > vb.core.length ? va.core.length : vb.core.length;
  for (var i = 0; i < n; i++) {
    final x = i < va.core.length ? va.core[i] : 0;
    final y = i < vb.core.length ? vb.core[i] : 0;
    if (x != y) return x - y;
  }
  return _comparePre(va.pre, vb.pre);
}

/// True only when [candidate] is a valid version tag AND newer than
/// [current]. Invalid tags are never newer.
bool isNewerVersion(String candidate, String current) {
  if (tryParseVersion(candidate) == null ||
      tryParseVersion(current) == null) {
    return false;
  }
  return compareVersions(candidate, current) > 0;
}

// ---------------------------------------------------------------------
// Release parsing / asset selection
// ---------------------------------------------------------------------

/// ABI tokens recognised in APK asset names, per Android ABI.
const _abiTokens = <String, List<String>>{
  'arm64-v8a': ['arm64'],
  'armeabi-v7a': ['armeabi', 'armv7', 'v7a'],
  'x86_64': ['x86_64'],
  'x86': ['x86'],
};

bool _nameHasAbiToken(String name) {
  for (final tokens in _abiTokens.values) {
    for (final t in tokens) {
      if (t == 'x86') {
        // Plain "x86" must not match an x86_64 asset.
        if (name.contains('x86') && !name.contains('x86_64')) return true;
      } else if (name.contains(t)) {
        return true;
      }
    }
  }
  return false;
}

/// Picks the download URL for a release's [assets]:
/// 1. the split APK matching the device's first supported ABI that
///    has an asset, in the device's own ABI preference order;
/// 2. the universal APK (named "universal", or with no ABI token);
/// 3. the release page.
///
/// When the installed build is a split build (versionCode carries
/// the +1000-per-ABI offset, so >= 1000) a universal APK would carry
/// a lower versionCode and Android would reject it as a downgrade —
/// in that case the release page is offered instead of the universal
/// asset, so the user can pick the right file manually.
String selectDownloadUrl(List<dynamic> assets, List<String> supportedAbis,
    int installedVersionCode, String releaseUrl) {
  final apks = <MapEntry<String, String>>[]; // (lowercased name, url)
  for (final a in assets) {
    if (a is! Map) continue;
    final name = (a['name'] ?? '').toString().toLowerCase();
    final url = (a['browser_download_url'] ?? '').toString();
    if (name.endsWith('.apk') && url.isNotEmpty) {
      apks.add(MapEntry(name, url));
    }
  }
  if (apks.isEmpty) return releaseUrl;

  for (final abi in supportedAbis) {
    final tokens = _abiTokens[abi];
    if (tokens == null) continue;
    for (final token in tokens) {
      for (final e in apks) {
        final hit = token == 'x86'
            ? (e.key.contains('x86') && !e.key.contains('x86_64'))
            : e.key.contains(token);
        if (hit) return e.value;
      }
    }
  }

  String? universal;
  for (final e in apks) {
    if (e.key.contains('universal') || !_nameHasAbiToken(e.key)) {
      universal = e.value;
      break;
    }
  }
  if (universal != null) {
    if (installedVersionCode >= 1000) return releaseUrl; // downgrade guard
    return universal;
  }
  return releaseUrl;
}

/// Parses a GitHub "latest release" JSON payload. Returns null when
/// the release is a draft/pre-release, its tag is not a valid newer
/// version, or the payload is malformed. Pure — easy to test.
AppUpdate? parseLatestRelease(
  dynamic json,
  String current, {
  List<String> supportedAbis = const ['arm64-v8a'],
  int installedVersionCode = 0,
}) {
  if (json is! Map) return null;
  if (json['draft'] == true || json['prerelease'] == true) return null;
  final tag = (json['tag_name'] ?? '').toString();
  if (tag.isEmpty || !isNewerVersion(tag, current)) return null;
  final version =
      tag.startsWith('v') || tag.startsWith('V') ? tag.substring(1) : tag;
  final releaseUrl = (json['html_url'] ?? '').toString();
  final assets = json['assets'];
  final downloadUrl = assets is List
      ? selectDownloadUrl(assets, supportedAbis, installedVersionCode,
          releaseUrl)
      : releaseUrl;
  return AppUpdate(
    version: version,
    notes: (json['body'] ?? '').toString().trim(),
    downloadUrl: downloadUrl,
    releaseUrl: releaseUrl,
  );
}

// ---------------------------------------------------------------------
// Platform bridge (MainActivity.kt): version, ABIs, open URL
// ---------------------------------------------------------------------

class RuntimeVersion {
  final String name;
  final int code;
  const RuntimeVersion(this.name, this.code);
}

/// The version of the app actually installed, from Android's package
/// manager — this, not a hand-copied constant, drives update checks.
Future<RuntimeVersion> getRuntimeVersion() async {
  try {
    final r = await _channel.invokeMapMethod<String, dynamic>('getVersion');
    final name = (r?['versionName'] ?? '').toString();
    final code = r?['versionCode'];
    if (name.isNotEmpty && code is num) {
      return RuntimeVersion(name, code.toInt());
    }
  } catch (_) {}
  return const RuntimeVersion(kAppVersion, kAppBuild);
}

/// The device's supported ABIs, in Android's preference order.
Future<List<String>> getSupportedAbis() async {
  try {
    final r = await _channel.invokeListMethod<String>('supportedAbis');
    if (r != null && r.isNotEmpty) return r;
  } catch (_) {}
  return const ['arm64-v8a'];
}

/// Opens [url] in the phone's browser. Returns true only when an app
/// actually accepted the intent; false when nothing could open it
/// (the caller then offers the link for manual copy instead).
Future<bool> openExternalUrl(String url) async {
  try {
    final ok = await _channel.invokeMethod<bool>('openUrl', {'url': url});
    return ok ?? false;
  } catch (_) {
    return false;
  }
}

// ---------------------------------------------------------------------
// The check itself — one shared in-flight request, one dialog at a time
// ---------------------------------------------------------------------

Future<UpdateOutcome>? _inFlight;
bool _dialogShowing = false;

/// Checks GitHub for a newer release. Concurrent callers share one
/// in-flight request. The outcome distinguishes "no update" from
/// "check failed" — a failure is never reported as up-to-date.
Future<UpdateOutcome> checkForUpdate({String? current}) async {
  final running = _inFlight;
  if (running != null) return running;
  final fut = _doCheck(current);
  _inFlight = fut;
  try {
    return await fut;
  } finally {
    if (identical(_inFlight, fut)) _inFlight = null;
  }
}

Future<UpdateOutcome> _doCheck(String? current) async {
  try {
    final runtime = await getRuntimeVersion();
    final abis = await getSupportedAbis();
    final r = await http.get(
      Uri.parse(kLatestReleaseUrl),
      headers: const {'Accept': 'application/vnd.github+json'},
    ).timeout(const Duration(seconds: 12));
    if (r.statusCode != 200) return const UpdateOutcome(UpdateStatus.failed);
    final u = parseLatestRelease(
      jsonDecode(r.body),
      current ?? runtime.name,
      supportedAbis: abis,
      installedVersionCode: runtime.code,
    );
    return u == null
        ? const UpdateOutcome(UpdateStatus.upToDate)
        : UpdateOutcome(UpdateStatus.available, u);
  } catch (_) {
    return const UpdateOutcome(UpdateStatus.failed);
  }
}

/// "Update available" dialog with changelog + Update button. Only one
/// can be on screen at a time; extra calls while one is showing are
/// dropped. Android still shows its own install confirmation after
/// download — that step cannot be skipped for sideloaded apps.
Future<void> showUpdateDialog(BuildContext context, AppUpdate u) async {
  if (_dialogShowing) return;
  _dialogShowing = true;
  HapticFeedback.lightImpact();
  try {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update available — v${u.version}'),
        content: SingleChildScrollView(
          child: Text(u.notes.isEmpty
              ? 'A new version of TSun Controller is ready.'
              : u.notes),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Later')),
          FilledButton(
            onPressed: () async {
              // Await the launch result BEFORE closing: if nothing
              // could open the link, keep the link in front of the
              // user with a copy action instead of losing it.
              final ok = await openExternalUrl(u.downloadUrl);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (!ok && context.mounted) {
                await _showLinkFallback(context, u.downloadUrl);
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  } finally {
    _dialogShowing = false;
  }
}

Future<void> _showLinkFallback(BuildContext context, String url) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Couldn\'t open the download'),
      content: SelectableText(url),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close')),
        FilledButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: url));
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(const SnackBar(
                  content: Text('Download link copied.'),
                  duration: Duration(seconds: 2),
                ));
            }
          },
          child: const Text('Copy link'),
        ),
      ],
    ),
  );
}

/// Manual check used by the More / Settings screens: shows progress
/// while checking, the update dialog when one exists, "latest
/// version" only on a successful up-to-date check, and an honest
/// failure message (with Retry) when the check itself failed.
Future<void> checkForUpdateManually(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(
      content: Text('Checking for updates…'),
      duration: Duration(seconds: 15),
    ));
  final outcome = await checkForUpdate();
  if (!context.mounted) return;
  messenger.hideCurrentSnackBar();
  switch (outcome.status) {
    case UpdateStatus.available:
      await showUpdateDialog(context, outcome.update!);
    case UpdateStatus.upToDate:
      messenger.showSnackBar(const SnackBar(
        content: Text('You are on the latest version.'),
        duration: Duration(seconds: 2),
      ));
    case UpdateStatus.failed:
      messenger.showSnackBar(SnackBar(
        content: const Text(
            'Couldn\'t check for updates. Check your connection and try again.'),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Retry',
          onPressed: () {
            if (context.mounted) checkForUpdateManually(context);
          },
        ),
      ));
  }
}
