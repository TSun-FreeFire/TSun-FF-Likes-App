# Flutter + secure storage defaults are handled by R8; keep plugin registrant.
-keep class io.flutter.plugin.** { *; }
-dontwarn io.flutter.**
