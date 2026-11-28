import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../../../core/theme/veto_colors.dart';
import '../../../core/widgets/veto_button.dart';
import '../../../core/icons/veto_glyphs.dart';
import '../../../core/widgets/veto_stamp.dart';
import '../../../core/widgets/veto_card.dart';

/// Generates a shareable focus card image and shares via system share sheet.
class ShareCardGenerator extends ConsumerStatefulWidget {
  const ShareCardGenerator({
    super.key,
    required this.focusMinutes,
    required this.streakCount,
    required this.profileName,
  });

  final int focusMinutes;
  final int streakCount;
  final String profileName;

  static Future<void> show(
    BuildContext context, {
    required int focusMinutes,
    required int streakCount,
    required String profileName,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: VetoColors.ink.withValues(alpha: 0.75),
      builder: (context) => ShareCardGenerator(
        focusMinutes: focusMinutes,
        streakCount: streakCount,
        profileName: profileName,
      ),
    );
  }

  @override
  ConsumerState<ShareCardGenerator> createState() =>
      _ShareCardGeneratorState();
}

class _ShareCardGeneratorState extends ConsumerState<ShareCardGenerator> {
  final GlobalKey _cardKey = GlobalKey();
  bool _isSharing = false;

  Future<void> _shareCard() async {
    setState(() => _isSharing = true);
    try {
      final boundary = _cardKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final pngBytes = byteData.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/veto_focus_card.png');
      await file.writeAsBytes(pngBytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'I completed ${widget.focusMinutes} minutes of deep focus with Veto. ${widget.streakCount}-day streak.',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Share failed: $e'),
            backgroundColor: VetoColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: VetoColors.sheet,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: VetoColors.glassBorder, width: 1.5),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
          24, 16, 24, MediaQuery.of(context).padding.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 48,
              height: 4,
              decoration: BoxDecoration(
                color: VetoColors.bone.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'SHARE YOUR FOCUS',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'BigShoulders',
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: VetoColors.bone,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 20),

          // Preview card
          Center(
            child: RepaintBoundary(
              key: _cardKey,
              // A focus receipt: ink paper, perforated edges, a vermilion stamp.
              child: Container(
                width: 290,
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                decoration: BoxDecoration(
                  color: VetoColors.ink,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: VetoColors.ruleStrong),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'VETO',
                          style: TextStyle(
                            fontFamily: 'BigShoulders',
                            fontSize: 26,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            color: VetoColors.bone,
                            letterSpacing: 2,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          _receiptDate(),
                          style: const TextStyle(
                            fontFamily: 'PlexMono',
                            fontSize: 10,
                            color: VetoColors.boneFaint,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const PerforatedRule(),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${widget.focusMinutes}',
                                style: const TextStyle(
                                  fontFamily: 'BigShoulders',
                                  fontSize: 80,
                                  fontWeight: FontWeight.w900,
                                  color: VetoColors.bone,
                                  height: 0.9,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'MINUTES, NO EXCEPTIONS',
                                style: TextStyle(
                                  fontFamily: 'PlexMono',
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  color: VetoColors.boneDim,
                                  letterSpacing: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const VetoStamp(word: 'KEPT', size: 92, color: VetoColors.veto, angle: -0.22),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const PerforatedRule(),
                    const SizedBox(height: 12),
                    _ReceiptLine(label: 'PROFILE', value: widget.profileName),
                    _ReceiptLine(label: 'STREAK', value: '${widget.streakCount} DAYS'),
                    const SizedBox(height: 12),
                    const PerforatedRule(),
                    const SizedBox(height: 12),
                    const Text(
                      'Say no to the scroll.',
                      style: TextStyle(
                        fontFamily: 'BigShoulders',
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: VetoColors.veto,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          VetoButton(
            label: _isSharing ? 'Sharing…' : 'Share receipt',
            icon: VetoGlyphs.share,
            onPressed: _isSharing ? null : _shareCard,
            isExpanded: true,
          ),
          const SizedBox(height: 12),
          VetoButton(
            label: 'Close',
            variant: VetoButtonVariant.secondary,
            onPressed: () => Navigator.pop(context),
            isExpanded: true,
          ),
        ],
      ),
    );
  }
}

String _receiptDate() {
  final d = DateTime.now();
  const m = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
  return '${d.day.toString().padLeft(2, '0')} ${m[d.month - 1]} ${d.year}';
}

class _ReceiptLine extends StatelessWidget {
  const _ReceiptLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontFamily: 'PlexMono', fontSize: 11, letterSpacing: 1.2);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(label, style: style.copyWith(color: VetoColors.boneFaint)),
          const Spacer(),
          Text(value.toUpperCase(), style: style.copyWith(color: VetoColors.bone, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
