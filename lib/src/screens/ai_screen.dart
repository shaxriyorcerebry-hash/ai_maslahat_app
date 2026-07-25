import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ai_state.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/pressable.dart';
import '../widgets/voice_host.dart';

/// The whole app: a voice-first AI advisor. The screen is built around one
/// element — a large, living, translucent "slime" orb. Touch it, speak, and the
/// advisor replies aloud; the exchange is echoed as text below. Anyone who
/// would rather not speak can type instead.
class AiScreen extends StatefulWidget {
  const AiScreen({super.key, required this.state});

  final AiState state;

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> with SingleTickerProviderStateMixin {
  // Master clock for the slime, ripples, sparks and wave bars. All animated
  // frequencies are whole cycles of this loop so the wrap is seamless.
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  AiState get state => widget.state;

  int _seen = 0;

  @override
  void initState() {
    super.initState();
    state.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    state.removeListener(_onStateChanged);
    _clock.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Follow the conversation: every new message scrolls the transcript down.
  void _onStateChanged() {
    if (state.chat.length == _seen) return;
    _seen = state.chat.length;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    state.ask(text);
  }

  String _status(Tr t) {
    if (state.notice.isNotEmpty) return state.notice;
    return switch (state.voice) {
      VoiceStatus.connecting => t.aiConnecting,
      VoiceStatus.listening => t.aiListening,
      VoiceStatus.thinking => t.aiThinking,
      VoiceStatus.speaking => t.aiSpeaking,
      VoiceStatus.idle when state.live.running => t.aiTapToStop,
      VoiceStatus.idle => t.aiTapToSpeak,
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = Tr(state.lang);
    final empty = state.chat.isEmpty;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: AppColors.aiGradient.last,
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppColors.aiGradient,
          ),
        ),
        child: Stack(
          children: [
            // The voice session's page, mounted but invisible.
            VoiceHost(live: state.live),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, box) {
                  // The orb owns the screen while the conversation is empty,
                  // then steps back so the transcript has room — and further
                  // still when the keyboard is up.
                  final base = math.min(box.maxWidth, box.maxHeight);
                  final orbSize = keyboard
                      ? (base * 0.20).clamp(96.0, 140.0)
                      : empty
                          ? (base * 0.62).clamp(200.0, 340.0)
                          : (base * 0.34).clamp(140.0, 220.0);

                  return Column(
                    children: [
                      _Header(state: state, t: t),
                      const SizedBox(height: 4),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        child: _SlimeOrb(
                          clock: _clock,
                          status: state.voice,
                          size: orbSize,
                          onTap: state.tapMic,
                        ),
                      ),
                      SizedBox(
                        height: 30,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: state.voice == VoiceStatus.listening
                              ? _WaveBars(clock: _clock)
                              : const SizedBox(width: double.infinity),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Text(
                            _status(t),
                            key: ValueKey(_status(t)),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: state.notice.isEmpty
                                  ? AppColors.textSoft
                                  : const Color(0xFFF2B8B5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: empty
                            ? _Intro(t: t, onAsk: state.ask)
                            : _Transcript(state: state, scroll: _scroll),
                      ),
                      _InputBar(
                        controller: _input,
                        hint: t.aiInputHint,
                        enabled: !state.aiLoading,
                        onSend: _send,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Title, language switch and the button that wipes the conversation.
class _Header extends StatelessWidget {
  const _Header({required this.state, required this.t});

  final AiState state;
  final Tr t;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.appTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textBright,
                  ),
                ),
                Text(
                  t.orgName,
                  style: const TextStyle(fontSize: 12, color: AppColors.textDim),
                ),
              ],
            ),
          ),
          for (final l in Lang.values)
            Pressable(
              onTap: () => state.setLang(l),
              child: Container(
                margin: const EdgeInsets.only(left: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: l == state.lang
                      ? Colors.white.withValues(alpha: 0.16)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: l == state.lang
                        ? const Color(0x7396BEEB)
                        : Colors.transparent,
                  ),
                ),
                child: Text(
                  l.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: l == state.lang
                        ? AppColors.textBright
                        : AppColors.textDim,
                  ),
                ),
              ),
            ),
          IconButton(
            onPressed: state.chat.isEmpty ? null : state.clear,
            tooltip: t.clearChat,
            icon: const Icon(Icons.refresh_rounded),
            color: AppColors.textDim,
          ),
        ],
      ),
    );
  }
}

/// The invitation shown before the first question, with the quick questions
/// underneath — the fastest way into a conversation.
class _Intro extends StatelessWidget {
  const _Intro({required this.t, required this.onAsk});

  final Tr t;
  final ValueChanged<String> onAsk;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Column(
        children: [
          Text(
            t.aiIntro,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 15, height: 1.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: 20),
          Text(
            t.aiQuickTitle,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: AppColors.textDim,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final q in t.quickQuestions)
                Pressable(
                  onTap: () => onAsk(q),
                  pressedScale: 0.94,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.12),
                          Colors.white.withValues(alpha: 0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0x7396BEEB)),
                    ),
                    child: Text(
                      q,
                      style: const TextStyle(
                          fontSize: 14, color: Color(0xFFDCE8F7)),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The conversation so far: questions on the right, answers on the left.
class _Transcript extends StatelessWidget {
  const _Transcript({required this.state, required this.scroll});

  final AiState state;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final items = state.chat.length + (state.aiLoading ? 1 : 0);
    return ListView.builder(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      itemCount: items,
      itemBuilder: (context, i) {
        if (i >= state.chat.length) {
          return const Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              child: _TypingDots(),
            ),
          );
        }
        final m = state.chat[i];
        return Align(
          alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 5),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.82,
            ),
            decoration: BoxDecoration(
              color: m.isUser
                  ? AppColors.primary.withValues(alpha: 0.30)
                  : Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(m.isUser ? 18 : 4),
                bottomRight: Radius.circular(m.isUser ? 4 : 18),
              ),
              border: Border.all(
                color: m.isUser ? const Color(0x5996BEEB) : const Color(0x2E78A0DC),
              ),
            ),
            child: SelectableText(
              m.text,
              style: TextStyle(
                fontSize: 15,
                height: 1.45,
                color: m.isUser ? AppColors.textSoft : AppColors.textBright,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Text entry for anyone who would rather write than speak.
class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.hint,
    required this.enabled,
    required this.onSend,
  });

  final TextEditingController controller;
  final String hint;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              style: const TextStyle(fontSize: 15, color: AppColors.textBright),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: AppColors.textDim),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.07),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: Color(0x2E78A0DC)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: Color(0x7396BEEB)),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: Color(0x1F78A0DC)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Pressable(
            onTap: enabled ? onSend : () {},
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: enabled
                    ? AppColors.primary.withValues(alpha: 0.85)
                    : AppColors.primary.withValues(alpha: 0.30),
              ),
              child: const Icon(Icons.arrow_upward_rounded,
                  color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

/// The living heart of the screen: layered translucent blobs whose outlines
/// wobble organically like soft slime. Amplitude and tempo follow the voice
/// state — calm breathing at rest, eager wobble while listening, quick simmer
/// while thinking, strong pulse while speaking.
class _SlimeOrb extends StatelessWidget {
  const _SlimeOrb({
    required this.clock,
    required this.status,
    required this.size,
    required this.onTap,
  });

  final Animation<double> clock;
  final VoiceStatus status;
  final double size;
  final VoidCallback onTap;

  IconData get _icon => switch (status) {
        VoiceStatus.idle => Icons.mic_none_rounded,
        VoiceStatus.connecting => Icons.wifi_tethering_rounded,
        VoiceStatus.listening => Icons.mic_rounded,
        VoiceStatus.thinking => Icons.auto_awesome_rounded,
        VoiceStatus.speaking => Icons.graphic_eq_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressedScale: 0.95,
      child: AnimatedBuilder(
        animation: clock,
        builder: (context, _) {
          final t = clock.value;
          return SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size(size, size),
                  painter: _SlimePainter(t: t, status: status),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child)),
                  child: Icon(
                    _icon,
                    key: ValueKey(_icon),
                    color: Colors.white.withValues(alpha: 0.92),
                    size: size * 0.19,
                    shadows: const [
                      Shadow(color: Color(0x662563EB), blurRadius: 24),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SlimePainter extends CustomPainter {
  _SlimePainter({required this.t, required this.status});

  final double t;
  final VoiceStatus status;

  // Whole-cycle tempo per state keeps the 6s loop seamless.
  int get _tempo => switch (status) {
        VoiceStatus.idle => 1,
        VoiceStatus.connecting => 3,
        VoiceStatus.listening => 2,
        VoiceStatus.thinking => 3,
        VoiceStatus.speaking => 4,
      };

  double get _amp => switch (status) {
        VoiceStatus.idle => 0.062,
        VoiceStatus.connecting => 0.070,
        VoiceStatus.listening => 0.095,
        VoiceStatus.thinking => 0.075,
        VoiceStatus.speaking => 0.115,
      };

  /// A closed organic outline: a circle whose radius is modulated by three
  /// travelling sine harmonics — the classic soft-body "slime" silhouette.
  Path _blob(Offset c, double r, double amp, double phase) {
    final tt = t * _tempo;
    final path = Path();
    const n = 140;
    for (var i = 0; i <= n; i++) {
      final th = i / n * 2 * math.pi;
      final w1 = math.sin(3 * th + 2 * math.pi * tt + phase);
      final w2 = math.sin(5 * th - 2 * math.pi * 2 * tt + phase * 1.7);
      final w3 = math.sin(2 * th + 2 * math.pi * tt + phase * 2.3);
      final rr = r * (1 + amp * (0.55 * w1 + 0.28 * w2 + 0.35 * w3));
      final p = c + Offset(math.cos(th), math.sin(th)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.30;
    final active = status != VoiceStatus.idle;

    // Sonar ripples while listening.
    if (status == VoiceStatus.listening) {
      for (var i = 0; i < 3; i++) {
        final p = (t * 2 + i / 3) % 1.0;
        canvas.drawCircle(
          c,
          r * (1.15 + p * 0.55),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..color = const Color(0xFF7FB2E8).withValues(alpha: (1 - p) * 0.36),
        );
      }
    }

    final front = _blob(c, r, _amp, 0);

    // Soft ambient glow beneath everything.
    canvas.drawPath(
      front,
      Paint()
        ..color = AppColors.primary.withValues(alpha: active ? 0.50 : 0.34)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.28),
    );

    // Back and middle layers, out of phase — the translucent depth.
    canvas.drawPath(
      _blob(c, r * 1.12, _amp * 1.25, math.pi / 2),
      Paint()..color = const Color(0xFF7FB2E8).withValues(alpha: 0.16),
    );
    canvas.drawPath(
      _blob(c, r * 1.05, _amp * 1.1, math.pi),
      Paint()..color = const Color(0xFF60A5FA).withValues(alpha: 0.20),
    );

    // Front body: a see-through gel of official blues.
    canvas.drawPath(
      front,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.38),
          colors: [
            const Color(0xFF9DC6F5).withValues(alpha: 0.72),
            AppColors.primary.withValues(alpha: 0.46),
            const Color(0xFF16346E).withValues(alpha: 0.58),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.25)),
    );

    // Glassy rim.
    canvas.drawPath(
      front,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.40),
    );

    // Wandering specular highlights — the "wet" look.
    final hi = c +
        Offset(
          -r * 0.34 + math.sin(2 * math.pi * t) * r * 0.06,
          -r * 0.40 + math.cos(2 * math.pi * t) * r * 0.05,
        );
    canvas.drawCircle(
      hi,
      r * 0.30,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.16),
    );
    canvas.drawCircle(
      hi + Offset(r * 0.10, r * 0.06),
      r * 0.10,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.38)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.05),
    );

    // Three slow sparks orbiting the body — a quiet nod to the state emblem
    // gold among the blues.
    const sparks = [
      (rf: 1.30, speed: 1, phase: 0.0, size: 4.5, color: Color(0xFFB4D2F5)),
      (rf: 1.22, speed: -1, phase: 2.1, size: 3.5, color: Color(0xFF9CC8F0)),
      (rf: 1.38, speed: 1, phase: 4.2, size: 3.0, color: Color(0xFFE8D5A2)),
    ];
    for (final s in sparks) {
      final ang = 2 * math.pi * t * s.speed * _tempo + s.phase;
      final p = c + Offset(math.cos(ang), math.sin(ang)) * r * s.rf;
      canvas.drawCircle(
          p, s.size + 2.5, Paint()..color = s.color.withValues(alpha: 0.30));
      canvas.drawCircle(p, s.size, Paint()..color = s.color);
    }
  }

  @override
  bool shouldRepaint(_SlimePainter old) => old.t != t || old.status != status;
}

/// Slim animated equaliser shown under the orb while listening.
class _WaveBars extends StatelessWidget {
  const _WaveBars({required this.clock});

  final Animation<double> clock;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: clock,
      builder: (context, _) {
        final t = clock.value;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < 21; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              _bar(i, t),
            ],
          ],
        );
      },
    );
  }

  Widget _bar(int i, double t) {
    // Deterministic per-bar character: distinct amplitude, speed and phase.
    final u = (math.sin(i * 12.9898) * 43758.5453).abs() % 1.0;
    final amp = 0.35 + 0.65 * u;
    final cycles = 6 + (u * 5).round();
    final h = 4 + 18 * amp * math.sin(2 * math.pi * (t * cycles + i * 0.13)).abs();
    return Container(
      width: 3,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        color:
            Color.lerp(const Color(0xFF3E6EA8), const Color(0xFFB4D2F5), amp)!,
      ),
    );
  }
}

/// Three softly bouncing dots shown while an answer is being prepared.
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 7),
            _dot(i),
          ],
        ],
      ),
    );
  }

  Widget _dot(int i) {
    final phase = (_c.value - i * 0.18) % 1.0;
    final lift = math.sin((phase.clamp(0.0, 0.6) / 0.6) * math.pi);
    return Transform.translate(
      offset: Offset(0, -6 * lift),
      child: Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color:
              Color.lerp(const Color(0xFF7FB2E8), const Color(0xFFDCE8F7), lift)!,
        ),
      ),
    );
  }
}
