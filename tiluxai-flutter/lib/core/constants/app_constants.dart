abstract final class AppConstants {
  static const String appName = 'TiluxAI';
  static const String tagline = 'Visualize Before You Lay';

  // API (configurable via --dart-define=API_BASE_URL=...)
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );
  static const String wsBaseUrl = String.fromEnvironment(
    'WS_BASE_URL',
    defaultValue: 'ws://localhost:8000',
  );

  // UI
  static const double cardRadius = 16.0;
  static const double buttonRadius = 12.0;
  static const double chipRadius = 8.0;
  static const double pagePadding = 20.0;
  static const double cardSpacing = 12.0;

  // Breakpoints
  static const double mobileBreakpoint = 600.0;
  static const double tabletBreakpoint = 1200.0;

  // Upload limits
  static const int maxTiles = 10;
  static const int maxImageSizeBytes = 10 * 1024 * 1024; // 10MB
  static const int maxImageDimension = 1920;

  // Accepted MIME types
  static const List<String> acceptedImageTypes = ['image/jpeg', 'image/jpg', 'image/png'];

  // WebSocket reconnect
  static const int wsMaxRetries = 3;
  static const int wsReconnectDelayMs = 2000;

  // Moods
  static const List<String> moods = [
    'elegant',
    'bold',
    'serene',
    'warm',
    'cool',
    'dramatic',
    'fresh',
    'cozy',
  ];
}
