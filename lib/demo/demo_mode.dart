/// Demo mode switch.
///
/// Enable with:
///   flutter run --dart-define=DEMO=true
///   flutter build apk --dart-define=DEMO=true
///
/// When enabled, every backend call is served by [DemoBackend] from an
/// in-memory fake dataset, and GPS / connectivity / geocoding are stubbed,
/// so the app runs fully offline with realistic data.
class DemoMode {
  static const bool enabled = bool.fromEnvironment('DEMO');

  /// Simulated network latency so loaders are visible during a demo.
  static const Duration latency = Duration(milliseconds: 600);

  /// Fixed demo location (Casablanca, Maârif).
  static const double latitude = 33.5883;
  static const double longitude = -7.6324;
  static const String address = "Bd Zerktouni, 20330 Casablanca, Maroc";
}
