import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';

// Small "GST verified" badge shown next to a seller's name. On the dark seller header use onDark: true.
class GstBadge extends StatelessWidget {
  final bool onDark;
  const GstBadge({super.key, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final color = onDark
        ? const Color(0xFFFBEAB0)
        : Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: onDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_rounded, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            'GST verified',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
