import 'dart:async';

import 'package:flutter/foundation.dart';

import 'l10n.dart';
import 'services/ai_api.dart';
import 'services/voice_session.dart';

/// A single message in the advisor conversation.
class ChatMsg {
  const ChatMsg(this.isUser, this.text);
  final bool isUser;
  final String text;
}

/// Phase of the conversation.
enum VoiceStatus { idle, connecting, listening, thinking, speaking }

/// Central, observable state of the advisor: language, the conversation and
/// the live voice session. The screen listens to this and rebuilds.
class AiState extends ChangeNotifier {
  AiState({AiApi? api, VoiceSession? live})
      : _api = api ?? AiApi(),
        live = live ?? VoiceSession() {
    _liveSub = this.live.events.listen(_onLiveEvent);
  }

  Lang lang = Lang.uz;

  final List<ChatMsg> chat = [];

  /// True while a typed question is waiting for the backend's answer.
  bool aiLoading = false;

  VoiceStatus voice = VoiceStatus.idle;

  /// Transient one-line notice under the orb (mic refused, session failed).
  String notice = '';

  final AiApi _api;

  /// The Gemini Live conversation.
  final VoiceSession live;

  StreamSubscription<VoiceEvent>? _liveSub;
  Timer? _noticeTimer;

  bool get voiceBusy => voice != VoiceStatus.idle;

  /// True when the microphone can be offered at all.
  bool get canConverse => live.available;

  /// Prepares the live voice session. Safe to call with no network — it simply
  /// stays unavailable and the user can still type.
  Future<void> initLive() async {
    if (!_api.enabled) return;
    await live.init();
    notifyListeners();
  }

  void _onLiveEvent(VoiceEvent e) {
    switch (e.type) {
      case VoiceEventType.state:
        voice = switch (e.value) {
          'connecting' => VoiceStatus.connecting,
          'listening' => VoiceStatus.listening,
          'speaking' => VoiceStatus.speaking,
          _ => VoiceStatus.idle,
        };
        notifyListeners();
      case VoiceEventType.question:
        chat.add(ChatMsg(true, e.value));
        notifyListeners();
      case VoiceEventType.answer:
        chat.add(ChatMsg(false, e.value));
        notifyListeners();
      case VoiceEventType.error:
        voice = VoiceStatus.idle;
        _flash(Tr(lang).aiVoiceFailed);
    }
  }

  /// Orb tap: the first tap opens the conversation and the user then speaks
  /// freely, a second tap ends it.
  Future<void> tapMic() async {
    if (!live.available || aiLoading) return;
    if (live.running) {
      await live.stop();
      voice = VoiceStatus.idle;
      notifyListeners();
      return;
    }
    if (!await live.ensureMic()) {
      _flash(Tr(lang).aiMicDenied);
      return;
    }
    await _startLive();
  }

  Future<void> _startLive() async {
    voice = VoiceStatus.connecting;
    notice = '';
    notifyListeners();
    try {
      final token = await _api.voiceToken(lang);
      debugPrint('live: token ok, model=${token.model} '
          'voice=${token.voice} modality=${token.modality}');
      await live.start(token, greeting: Tr(lang).aiGreetingPrompt);
    } catch (e) {
      debugPrint('live session failed to start: $e');
      voice = VoiceStatus.idle;
      _flash(Tr(lang).aiVoiceFailed);
    }
  }

  /// A typed question, or a quick-question chip.
  ///
  /// While a live conversation is open the question joins it, so the answer is
  /// spoken in the same session. Otherwise it goes to the backend advisor and
  /// comes back as text.
  Future<void> ask(String text) async {
    final msg = text.trim();
    if (msg.isEmpty || aiLoading) return;

    if (live.running) {
      chat.add(ChatMsg(true, msg));
      notifyListeners();
      await live.sendText(msg);
      return;
    }

    chat.add(ChatMsg(true, msg));
    aiLoading = true;
    voice = VoiceStatus.thinking;
    notice = '';
    notifyListeners();

    chat.add(ChatMsg(false, await _answerFor(msg)));
    aiLoading = false;
    voice = VoiceStatus.idle;
    notifyListeners();
  }

  /// Answers [msg] through the lex.uz-grounded backend advisor. Any failure —
  /// no network, timeout, ungrounded reply — falls back to the localized
  /// offline text so the app never shows a raw error.
  Future<String> _answerFor(String msg) async {
    if (_api.enabled) {
      try {
        final remote = await _api.ask(msg, lang);
        if (remote.text.trim().isNotEmpty) return remote.text;
      } catch (e) {
        debugPrint('avatar/ask failed: $e');
      }
    }
    return Tr(lang).aiOffline;
  }

  void setLang(Lang l) {
    if (l == lang) return;
    lang = l;
    // The live session carries its own language, chosen when the token was
    // minted, so switching mid-conversation ends it rather than leaving the
    // advisor answering in the previous language.
    if (live.running) {
      live.stop();
      voice = VoiceStatus.idle;
    }
    notifyListeners();
  }

  /// Wipes the conversation and ends any live session.
  void clear() {
    if (live.running) live.stop();
    chat.clear();
    aiLoading = false;
    voice = VoiceStatus.idle;
    notice = '';
    _noticeTimer?.cancel();
    notifyListeners();
  }

  void _flash(String text) {
    notice = text;
    notifyListeners();
    _noticeTimer?.cancel();
    _noticeTimer = Timer(const Duration(seconds: 5), () {
      notice = '';
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    _liveSub?.cancel();
    live.dispose();
    super.dispose();
  }
}
