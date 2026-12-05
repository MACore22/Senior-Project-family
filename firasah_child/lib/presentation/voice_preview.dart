// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

/// Visual demonstration only: no microphone, audio, network or AI session.
class VoicePreview extends StatefulWidget {
  const VoicePreview({super.key, required this.arabic});
  final bool arabic;
  @override
  State<VoicePreview> createState() => _VoicePreviewState();
}

class _VoicePreviewState extends State<VoicePreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);
  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  String tr(String ar, String en) => widget.arabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('معاينة الصوت', 'Voice preview'))),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr(
                        'معاينة صوتية • للتجربة فقط',
                        'Voice preview • demonstration only',
                      ),
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    CircleAvatar(
                      radius: 64,
                      backgroundColor: colors.primaryContainer,
                      child: Icon(
                        Icons.shield_rounded,
                        size: 68,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    AnimatedBuilder(
                      animation: pulse,
                      builder: (_, _) => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          9,
                          (i) => Container(
                            width: 8,
                            height:
                                14 +
                                30 *
                                    ((i.isEven
                                            ? pulse.value
                                            : 1 - pulse.value) *
                                        (1 - (i - 4).abs() / 7)),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: colors.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      tr(
                        'لا يعمل الميكروفون ولا يوجد اتصال صوتي في هذه المعاينة. يمكنك استخدام المساعد النصي دون اتصال.',
                        'No microphone or audio connection is active in this preview. You can use the offline text assistant.',
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 16,
                      children: [
                        IconButton.filledTonal(
                          onPressed: null,
                          tooltip: tr(
                            'الميكروفون غير متاح',
                            'Microphone unavailable',
                          ),
                          icon: const Icon(Icons.mic_off),
                        ),
                        IconButton.filledTonal(
                          onPressed: null,
                          tooltip: tr('الصوت غير متاح', 'Audio unavailable'),
                          icon: const Icon(Icons.volume_off),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.close),
                      label: Text(tr('إغلاق المعاينة', 'Close preview')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
