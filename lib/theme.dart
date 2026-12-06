import 'package:flutter/material.dart';

ThemeData pastelTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFFF2A7BB),
    brightness: Brightness.light,
  ).copyWith(
    surface: const Color(0xFFFFFBFC),
    primary: const Color(0xFFD6336C),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFFDF3F5),
    fontFamily: 'Roboto',
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white.withOpacity(0.82),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      foregroundColor: Color(0xFF3A2430),
      titleTextStyle: TextStyle(
          color: Color(0xFF3A2430), fontSize: 20, fontWeight: FontWeight.w800),
    ),
    chipTheme: ChipThemeData(shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999))),
  );
}

ThemeData monoTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Colors.black,
    brightness: Brightness.light,
  ).copyWith(
    surface: const Color(0xFFFDFCF8),
    primary: Colors.black,
    onPrimary: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFFDFCF8),
    fontFamily: 'monospace',
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: const BorderSide(color: Color(0xFF1C1C1C)),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFFDFCF8),
      elevation: 0,
      foregroundColor: Color(0xFF1C1C1C),
      titleTextStyle: TextStyle(
          color: Color(0xFF1C1C1C),
          fontSize: 19,
          fontWeight: FontWeight.w700,
          fontFamily: 'monospace'),
    ),
    chipTheme: ChipThemeData(shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4))),
  );
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const GlassCard({super.key, required this.child,
    this.padding = const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(padding: padding, child: child),
      );
}

class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const StatTile({super.key, required this.label, required this.value,
    required this.icon});
  @override
  Widget build(BuildContext context) => GlassCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 20),
          const SizedBox(height: 8),
          Text(value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ]),
      );
}

Future<bool> confirmDialog(BuildContext context, String title, String body) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm')),
      ],
    ),
  );
  return r ?? false;
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorView({super.key, required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off, size: 44),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ]),
        ),
      );
}

class ShimmerList extends StatelessWidget {
  const ShimmerList({super.key});
  @override
  Widget build(BuildContext context) => ListView.builder(
        itemCount: 6,
        itemBuilder: (_, __) => GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(height: 14, width: 160, color: Colors.black12),
            const SizedBox(height: 8),
            Container(height: 12, width: 240, color: Colors.black12),
          ]),
        ),
      );
}

/// Simple bar chart drawn with containers — no chart dependency.
class SimpleBarChart extends StatelessWidget {
  final List<Map<String, dynamic>> items; // {label, likes}
  const SimpleBarChart({super.key, required this.items});
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const Text('No data');
    var maxV = 1;
    for (final i in items) {
      final v = i['likes'] is int ? i['likes'] as int : 0;
      if (v > maxV) maxV = v;
    }
    final show = items.length > 14 ? items.sublist(items.length - 14) : items;
    return SizedBox(
      height: 170,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final i in show)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('${i['likes']}',
                    style: const TextStyle(fontSize: 9),
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Container(
                  height: 100 * ((i['likes'] as int) / maxV) + 2,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 4),
                Text((i['label'] ?? '').toString(),
                    style: const TextStyle(fontSize: 8),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center),
              ]),
            ),
          ),
      ]),
    );
  }
}
