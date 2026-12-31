import 'package:material_ui/material_ui.dart';

/// Displays [text] progressively word by word using an [AnimationController].
///
/// Uses an internal [initialDelayMs] via [Interval] so the animation begins
/// visibly after the route/modal opens while remaining compatible with
/// `tester.pumpAndSettle()` in widget tests.
class TypewriterText extends StatefulWidget {
  const TypewriterText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.msPerWord = 240,
    this.initialDelayMs = 250,
    this.cursorColor,
    this.showCursorWhileTyping = true,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final int msPerWord;
  final int initialDelayMs;
  final Color? cursorColor;
  final bool showCursorWhileTyping;

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<String> _words;
  late double _startFraction;

  @override
  void initState() {
    super.initState();
    _words = _splitWords(widget.text);
    final totalMs = _totalDurationMs(_words.length);
    _startFraction = totalMs == 0
        ? 0.0
        : (widget.initialDelayMs / totalMs).clamp(0.0, 0.45);
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant TypewriterText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.msPerWord != widget.msPerWord ||
        oldWidget.initialDelayMs != widget.initialDelayMs) {
      _words = _splitWords(widget.text);
      final totalMs = _totalDurationMs(_words.length);
      _startFraction = totalMs == 0
          ? 0.0
          : (widget.initialDelayMs / totalMs).clamp(0.0, 0.45);
      _controller
        ..duration = Duration(milliseconds: totalMs)
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<String> _splitWords(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return const [];
    return trimmed.split(RegExp(r'\s+'));
  }

  int _totalDurationMs(int wordCount) {
    final count = wordCount < 1 ? 1 : wordCount;
    final delay = widget.initialDelayMs < 0 ? 0 : widget.initialDelayMs;
    return delay + (count * widget.msPerWord);
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations || _words.isEmpty) {
      return Text(
        widget.text,
        style: widget.style,
        textAlign: widget.textAlign,
        maxLines: widget.maxLines,
        overflow: widget.overflow,
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final total = _words.length;
        final isDone = _controller.isCompleted;
        final progress = _startFraction >= 1.0
            ? 1.0
            : ((_controller.value - _startFraction) / (1.0 - _startFraction))
                .clamp(0.0, 1.0);

        final visibleCount = isDone
            ? total
            : (progress == 0.0
                ? 0
                : (progress * total).ceil().clamp(1, total));
        final displayed = isDone
            ? widget.text
            : (visibleCount == 0
                ? ''
                : _words.take(visibleCount).join(' '));

        if (!widget.showCursorWhileTyping || isDone) {
          return Text(
            displayed,
            style: widget.style,
            textAlign: widget.textAlign,
            maxLines: widget.maxLines,
            overflow: widget.overflow,
          );
        }

        final caretColor = widget.cursorColor ??
            widget.style?.color ??
            const Color(0xFF1F1A17);
        return Text.rich(
          TextSpan(
            text: displayed,
            style: widget.style,
            children: [
              TextSpan(
                text: displayed.isEmpty ? '▍' : ' ▍',
                style: widget.style?.copyWith(color: caretColor) ??
                    TextStyle(color: caretColor),
              ),
            ],
          ),
          textAlign: widget.textAlign,
          maxLines: widget.maxLines,
          overflow: widget.overflow,
        );
      },
    );
  }
}
