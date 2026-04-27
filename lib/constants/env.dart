// DO NOT commit real keys — use --dart-define at build time
// flutter run --dart-define=MAPS_API_KEY=xxx --dart-define=GEMINI_API_KEY=xxx

class Env {
  static const mapsApiKey   = String.fromEnvironment('MAPS_API_KEY');
  static const geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');
}
