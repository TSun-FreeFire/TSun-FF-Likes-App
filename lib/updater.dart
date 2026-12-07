import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// App version shown in the UI and used for update checks.
/// Keep in sync with `version:` in pubspec.yaml on every release.
const String kAppVersion = '1.2.0';
const int kAppBuild = 8;

/// Public GitHub repo whose Releases this app checks for updates.
/// No token is used or needed — the repo is public, and no secret
/// of any kind is embedded in the app.
const String kUpdateRepo = 'TSun-FreeFire/TSun-FF-Likes-App';
const String kLatestReleaseUrl =
    'https://api.github.com/repos/$kUpdateRepo/releases/latest';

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

/// Compares two dotted versions (an optional leading "v" and any
/// "+build" / "-beta" suffix are handled). Returns a negative number
/// when [a] is older than [b], 0 when equal, positive when newer.
int compareVersions(String a, String b) {
  List<int> parts(String v) {
    var s = v.trim();
    if (s.startsWith('v') || s.startsWith('V')) s = s.substring(1);
    s = s.split('+').first;
    // A pre-release (1.2.0-beta.1) sorts before its clean release.
    final pre = s.contains('-');
    s = s.split('-').first;
    final nums = s
        .split('.')
        .map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();
    while (nums.length < 3) {
      nums.add(0);
    }
    return [...nums, pre ? 0 : 1];
  }

  final pa = parts(a), pb = parts(b);
  for (var i = 0; i < pa.length; i++) {
    if (pa[i] != pb[i]) return pa[i] - pb[i];
  }
  return 0;
}

bool isNewerVersion(String candidate, String current) =>
    compareVersions(candidate, current) > 0;

/// Parses a GitHub "latest release" JSON payload. Returns null when
/// the release is not newer than [current]. Pure — easy to test.
AppUpdate? parseLatestRelease(dynamic json, String current) {
  if (json is! Map) return null;
  if (json['draft'] == true || json['prerelease'] == true) return null;
  final tag = (json['tag_name'] ?? '').toString();
  if (tag.isEmpty || !isNewerVersion(tag, current)) return null;
  final version =
      tag.startsWith('v') || tag.startsWith('V') ? tag.substring(1) : tag;
  final releaseUrl = (json['html_url'] ?? '').toString();
  var downloadUrl = releaseUrl;
  final assets = json['assets'];
  if (assets is List) {
    String? arm64, anyApk;
    for (final a in assets) {
      if (a is! Map) continue;
      final name = (a['name'] ?? '').toString().toLowerCase();
      final url = (a['browser_download_url'] ?? '').toString();
      if (!name.endsWith('.apk') || url.isEmpty) continue;
      anyApk ??= url;
      if (name.contains('arm64')) arm64 ??= url;
    }
    // Prefer the small arm64 APK (the phones this app runs on),
    // falling back to a universal APK asset, then the release page.
    downloadUrl = arm64 ?? anyApk ?? releaseUrl;
  }
  return AppUpdate(
    version: version,
    notes: (json['body'] ?? '').toString().trim(),
    downloadUrl: downloadUrl,
    releaseUrl: releaseUrl,
  );
}

/// Checks GitHub for a newer release. Returns null when up to date,
/// offline, or on any error — update checks must never break the app.
Future<AppUpdate?> checkForUpdate({String current = kAppVersion}) async {
  try {
    final r = await http.get(
      Uri.parse(kLatestReleaseUrl),
      headers: const {'Accept': 'application/vnd.github+json'},
    ).timeout(const Duration(seconds: 12));
    if (r.statusCode != 200) return null;
    return parseLatestRelease(jsonDecode(r.body), current);
  } catch (_) {
    return null;
  }
}

const _channel = MethodChannel('tsun/updater');

/// Opens [url] in the phone's browser (native intent, no extra deps).
Future<void> openExternalUrl(String url) async {
  try {
    await _channel.invokeMethod('openUrl', {'url': url});
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: url));
  }
}

/// Mono-styled "update available" dialog with changelog + Update button.
/// Android still shows its own install confirmation after download —
/// that step cannot be skipped for sideloaded apps.
Future<void> showUpdateDialog(BuildContext context, AppUpdate u) async {
  HapticFeedback.lightImpact();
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
          onPressed: () {
            Navigator.pop(ctx);
            openExternalUrl(u.downloadUrl);
          },
          child: const Text('Update'),
        ),
      ],
    ),
  );
}

/// Manual check used by the More / Settings screens: shows the update
/// dialog when one exists, otherwise confirms the app is current.
Future<void> checkForUpdateManually(BuildContext context) async {
  final u = await checkForUpdate();
  if (!context.mounted) return;
  if (u == null) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text('You are on the latest version.'),
        duration: Duration(seconds: 2),
      ));
  } else {
    await showUpdateDialog(context, u);
  }
}
