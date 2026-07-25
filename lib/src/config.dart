/// Static configuration for the AI advisor app.
class AppConfig {
  const AppConfig._();

  /// Origin of the qabulhona backend that answers AI questions.
  static const String backendOrigin = 'https://qabulxona.gennis.uz';

  /// API path prefix on that backend.
  static const String apiPrefix = '/api';

  /// Full API base, e.g. `https://qabulxona.gennis.uz/api`. Empty => offline.
  static String get apiBase =>
      backendOrigin.isEmpty ? '' : '$backendOrigin$apiPrefix';

  /// Gemini speaker for the live advisor, requested when minting a token.
  ///
  /// This must be a real voice name — the backend's own default is `auto`,
  /// which Gemini rejects outright, closing the session the moment it opens.
  static const String aiVoice = 'Aoede';

  /// Port the bundled voice page is served from. `localhost` is a secure
  /// origin, which is what makes the microphone and ES modules legal in the
  /// Android WebView.
  static const int voicePort = 8754;
}
