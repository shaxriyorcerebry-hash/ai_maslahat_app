import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/voice_session.dart';

/// Keeps the voice session's WebView alive off-screen.
///
/// An Android WebView only runs while it is in the widget tree, and the whole
/// audio pipeline lives inside it — so the page has to be mounted even though
/// it must never be seen. One logical pixel behind the UI is enough; nothing is
/// drawn on it and it takes no touches.
class VoiceHost extends StatelessWidget {
  const VoiceHost({super.key, required this.live});

  final VoiceSession live;

  @override
  Widget build(BuildContext context) {
    final controller = live.controller;
    if (controller == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: Opacity(
        opacity: 0,
        child: SizedBox(
          width: 1,
          height: 1,
          child: WebViewWidget(controller: controller),
        ),
      ),
    );
  }
}
