import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:permission_handler/permission_handler.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../config.dart';
import 'ai_api.dart';

/// What the live voice page reports back to Flutter.
enum VoiceEventType {
  /// Session phase: connecting / listening / speaking / closed.
  state,

  /// A finished question, transcribed from the user's speech.
  question,

  /// A finished answer, transcribed from what the advisor said aloud.
  answer,

  /// The session failed; the caller falls back to typed questions.
  error,
}

class VoiceEvent {
  const VoiceEvent(this.type, this.value);
  final VoiceEventType type;
  final String value;
}

/// Runs a Gemini Live conversation inside a WebView.
///
/// The whole audio pipeline (mic → Gemini → speaker) lives in JavaScript and
/// only *events* cross into Dart — the same approach the Windows kiosk uses,
/// which keeps one working implementation of the live protocol instead of two.
///
/// The page is served from a tiny loopback HTTP server rather than a `file://`
/// URL, and that detail is load-bearing: only a secure origin may open the
/// microphone or load an ES module, and Chromium counts `http://localhost` as
/// one while `file://` fails at both. The Gemini SDK is bundled as an asset, so
/// the page's only outbound connection is the live session itself.
///
/// Everything here is best-effort: if the microphone is refused or the session
/// drops, an error event is emitted and the user can still type questions.
class VoiceSession {
  VoiceSession();

  HttpServer? _server;

  /// The WebView driving the session. The host must mount a [WebViewWidget]
  /// for it — an Android WebView only runs while it is in the widget tree —
  /// which is why this is exposed rather than kept private.
  WebViewController? controller;

  final StreamController<VoiceEvent> _events = StreamController.broadcast();
  Stream<VoiceEvent> get events => _events.stream;

  /// True once the page is loaded and [start] can be called.
  bool available = false;

  /// True between [start] and [stop] — a live session is (or is becoming) up.
  bool running = false;

  /// Boots the loopback server and loads the voice page. Never throws: returns
  /// false when the WebView or the page could not be brought up.
  Future<bool> init() async {
    if (available) return true;
    try {
      await _serve();
      // Completes once the voice page reports that it loaded.
      final ready = Completer<void>();
      final c = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0x00000000))
        ..addJavaScriptChannel('voice', onMessageReceived: (m) {
          _onMessage(m.message);
        })
        ..setNavigationDelegate(NavigationDelegate(
          onPageFinished: (_) {
            if (!ready.isCompleted) ready.complete();
          },
          onWebResourceError: (e) {
            debugPrint('voice page error: ${e.description}');
            if (!ready.isCompleted) ready.completeError(e.description);
          },
        ));

      final platform = c.platform;
      if (platform is AndroidWebViewController) {
        // The advisor greets the user on its own, so playback must not wait for
        // a gesture inside the page (the tap happens in Flutter).
        await platform.setMediaPlaybackRequiresUserGesture(false);
        // getUserMedia asks the WebView first; the Android runtime permission
        // is requested separately, before the session opens.
        await platform.setOnPlatformPermissionRequest((req) => req.grant());
      }

      await c.loadRequest(
        Uri.parse('http://localhost:${_server!.port}/voice.html'),
      );
      controller = c;
      await ready.future.timeout(const Duration(seconds: 20));
      available = true;
      return true;
    } catch (e) {
      debugPrint('voice session unavailable: $e');
      available = false;
      return false;
    }
  }

  /// Serves the two bundled assets on loopback. Nothing else is reachable, and
  /// the socket is bound to 127.0.0.1 so it is never exposed off the device.
  Future<void> _serve() async {
    if (_server != null) return;
    final server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      AppConfig.voicePort,
      shared: true,
    );
    _server = server;
    server.listen((req) async {
      const assets = {
        '/voice.html': ('assets/web/voice.html', 'text/html; charset=utf-8'),
        '/genai.min.js': (
          'assets/web/genai.min.js',
          'text/javascript; charset=utf-8',
        ),
      };
      final entry = assets[req.uri.path];
      if (entry == null) {
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
        return;
      }
      try {
        final data = await rootBundle.load(entry.$1);
        req.response.headers.set(HttpHeaders.contentTypeHeader, entry.$2);
        req.response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
        req.response.add(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
      } catch (e) {
        debugPrint('voice asset ${entry.$1} failed: $e');
        req.response.statusCode = HttpStatus.internalServerError;
      }
      await req.response.close();
    });
  }

  /// Asks for the Android microphone permission. False means the user said no,
  /// and the caller keeps the app usable through typed questions.
  Future<bool> ensureMic() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  /// Opens a live session with [token]. From here the user simply speaks;
  /// Gemini's own voice-activity detection decides when a question ended.
  Future<void> start(VoiceToken token, {String greeting = ''}) async {
    if (!available || running) return;
    running = true;
    final cfg = jsonEncode({
      'token': token.token,
      'model': token.model,
      'voice': token.voice,
      'language': token.language,
      'greeting': greeting,
    });
    await controller?.runJavaScript('window.startVoice($cfg)');
  }

  /// Pushes a typed question into the running session, so a written message is
  /// answered aloud in the same conversation.
  Future<void> sendText(String text) async {
    if (!running) return;
    await controller?.runJavaScript('window.sendText(${jsonEncode(text)})');
  }

  Future<void> stop() async {
    if (!available || !running) return;
    running = false;
    await controller?.runJavaScript('window.stopVoice()');
  }

  void _onMessage(String raw) {
    Map<String, dynamic> msg;
    try {
      msg = (jsonDecode(raw) as Map).cast<String, dynamic>();
    } catch (_) {
      return;
    }
    final text = msg['text']?.toString() ?? msg['message']?.toString() ?? '';
    switch (msg['type']) {
      case 'state':
        _emit(VoiceEventType.state, msg['value']?.toString() ?? '');
      case 'user':
        _emit(VoiceEventType.question, text);
      case 'ai':
        _emit(VoiceEventType.answer, text);
      case 'error':
        debugPrint('voice JS error: $text');
        _emit(VoiceEventType.error, text);
      case 'log':
        debugPrint('voice JS: $text');
    }
  }

  void _emit(VoiceEventType t, String v) {
    // The server can end a session on its own. Clearing [running] on every
    // route into here is what lets the next tap open a fresh session instead
    // of trying to stop one that is already gone.
    if (t == VoiceEventType.error ||
        (t == VoiceEventType.state && v == 'closed')) {
      running = false;
    }
    if (!_events.isClosed) _events.add(VoiceEvent(t, v));
  }

  /// Pushes an event as though the voice page had posted it, so tests can drive
  /// the states a real session produces without a browser or a mic.
  @visibleForTesting
  void emit(VoiceEvent e) => _emit(e.type, e.value);

  Future<void> dispose() async {
    await _events.close();
    controller = null;
    available = false;
    await _server?.close(force: true);
    _server = null;
  }
}
