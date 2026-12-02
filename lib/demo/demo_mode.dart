import 'package:shared_preferences/shared_preferences.dart';
import 'package:telcabo/Tools.dart';

/// Demo mode switch.
///
/// Toggled at runtime from the login screen ("Mode démonstration") and saved
/// between launches. The build flag only sets the default for a fresh
/// install:
///   flutter build apk --dart-define=DEMO=true   -> demo on by default
///
/// When enabled, every backend call is served by DemoBackend from an
/// in-memory fake dataset, and GPS / connectivity / geocoding are stubbed,
/// so the app runs fully offline with realistic data. The real offline
/// queue is never sent while demo mode is on.
class DemoMode {
  static const bool defaultEnabled = bool.fromEnvironment('DEMO');
  static const String _prefKey = 'demo_mode';

  static bool enabled = defaultEnabled;

  /// Simulated network latency so loaders are visible during a demo.
  static const Duration latency = Duration(milliseconds: 600);

  /// Fixed demo location (Casablanca, Maârif).
  static const double latitude = 33.5883;
  static const double longitude = -7.6324;
  static const String address = "Bd Zerktouni, 20330 Casablanca, Maroc";

  /// Reads the saved choice (call once at start-up).
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    enabled = prefs.getBool(_prefKey) ?? defaultEnabled;
  }

  /// Switches mode and reloads the reference data for the new source.
  static Future<void> set(bool value) async {
    if (value == enabled) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, value);
    enabled = value;
    await Tools.resetCachedData();
    await Tools.callWSGetEtats();
    await Tools.callWSGetFieldOptions();
  }
}
