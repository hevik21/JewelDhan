import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'app_theme.dart';
import 'gst_badge.dart';
import 'models.dart';
import 'seller_screen.dart';

// One seller as a card: used to group New arrivals and Saved items by seller.
class SellerGroupCard extends StatelessWidget {
  final Seller seller;
  final String headline; // e.g. "12 new items"
  final String? detail; // e.g. "Ring, Chain, Bangle +2"
  final VoidCallback onTap;
  const SellerGroupCard({
    super.key,
    required this.seller,
    required this.headline,
    this.detail,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: lineColor(context)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              SellerAvatar(name: seller.name, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      seller.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (seller.city != null && seller.city!.isNotEmpty)
                      Text(
                        seller.city!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mutedColor(context),
                          fontSize: 13,
                        ),
                      ),
                    if (seller.gstVerified) ...[
                      const SizedBox(height: 4),
                      const GstBadge(),
                    ],
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        headline,
                        style: TextStyle(
                          color: scheme.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    if (detail != null && detail!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        detail!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mutedColor(context),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: mutedColor(context)),
            ],
          ),
        ),
      ),
    );
  }
}

// "Ring, Chain, Bangle +2" for a list of categories, most items first
String categorySummary(Iterable<String?> cats, {int show = 3}) {
  final counts = <String, int>{};
  for (final c in cats) {
    final k = (c == null || c.isEmpty) ? 'Other' : c;
    counts[k] = (counts[k] ?? 0) + 1;
  }
  final names = counts.keys.toList()
    ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  if (names.length <= show) return names.join(', ');
  return '${names.take(show).join(', ')} +${names.length - show}';
}
