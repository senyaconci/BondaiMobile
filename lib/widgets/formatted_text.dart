import 'package:flutter/material.dart';

/// Simple formatted text widget - **text** becomes bold, that's it
class FormattedText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  const FormattedText({
    super.key,
    required this.text,
    this.style,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    final defaultStyle = style ?? const TextStyle(fontSize: 14, color: Color(0xFF6B7280));
    final boldStyle = defaultStyle.copyWith(fontWeight: FontWeight.w600, color: const Color(0xFF1C1C1C));

    return RichText(
      textAlign: textAlign ?? TextAlign.start,
      text: TextSpan(
        style: defaultStyle,
        children: _parseText(text, defaultStyle, boldStyle),
      ),
    );
  }

  List<TextSpan> _parseText(String text, TextStyle normalStyle, TextStyle boldStyle) {
    final List<TextSpan> spans = [];
    final regex = RegExp(r'\*\*(.*?)\*\*');
    int lastIndex = 0;

    for (final match in regex.allMatches(text)) {
      // Add text before the match
      if (match.start > lastIndex) {
        spans.add(TextSpan(text: text.substring(lastIndex, match.start)));
      }
      // Add bold text
      spans.add(TextSpan(text: match.group(1), style: boldStyle));
      lastIndex = match.end;
    }

    // Add remaining text after last match
    if (lastIndex < text.length) {
      spans.add(TextSpan(text: text.substring(lastIndex)));
    }

    return spans;
  }
}

/// Parse text with **bold** and newlines into a Column of widgets
class FormattedTextBlock extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const FormattedTextBlock({
    super.key,
    required this.text,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final lines = text.split('\n').where((line) => line.trim().isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines.map((line) {
        final trimmed = line.trim();
        
        // Bullet points
        if (trimmed.startsWith('- ') || trimmed.startsWith('• ')) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('• ', style: TextStyle(color: Color(0xFF9CA3AF))),
                Expanded(
                  child: FormattedText(
                    text: trimmed.substring(2),
                    style: style,
                  ),
                ),
              ],
            ),
          );
        }

        // Regular text
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: FormattedText(text: trimmed, style: style),
        );
      }).toList(),
    );
  }
}


