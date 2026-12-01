import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'api_service.dart';

// Latest notice from the owner, shown at the top of Browse. Can be dismissed until the next notice.
final Set<String> _dismissed = <String>{};

class AnnouncementBanner extends StatefulWidget {
  const AnnouncementBanner({super.key});

  @override
  State<AnnouncementBanner> createState() => _AnnouncementBannerState();
}

class _AnnouncementBannerState extends State<AnnouncementBanner> {
  Map<String, dynamic>? _note;

  @override
  void initState() {
    super.initState();
    Api.announcement()
        .then((n) {
          if (mounted && n != null && !_dismissed.contains(n['id'])) {
            setState(() => _note = n);
          }
        })
        .catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final n = _note;
    if (n == null) return const SizedBox.shrink();
    final primary = Theme.of(context).colorScheme.primary;
    final body = (n['body'] as String?) ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.12),
          border: Border.all(color: primary.withValues(alpha: 0.45)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.campaign_rounded, color: primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    n['title'] as String,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: primary,
                    ),
                  ),
                  if (body.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(body, style: const TextStyle(fontSize: 13.5)),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: tr('Dismiss'),
              icon: const Icon(Icons.close_rounded, size: 20),
              onPressed: () {
                _dismissed.add(n['id'] as String);
                setState(() => _note = null);
              },
            ),
          ],
        ),
      ),
    );
  }
}
