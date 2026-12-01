import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'gst_badge.dart';
import 'item_list_screen.dart';
import 'new_arrivals_screen.dart';
import 'saved_items_screen.dart';
import 'announcement_banner.dart';
import 'models.dart';
import 'seller_screen.dart';
import 'shared_widgets.dart';

class _BrowseData {
  final List<Seller> sellers;
  final Map<String, Map<String, int>> stock;
  _BrowseData(this.sellers, this.stock);

  int totalFor(String sellerId) => (stock[sellerId] ?? const <String, int>{})
      .values
      .fold(0, (a, b) => a + b);
}

// Home of the app: the list of sellers using the platform.
class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  late Future<_BrowseData> _future = _load();
  final _search = TextEditingController();
  String _query = '';

  Future<_BrowseData> _load({bool force = false}) async {
    final results = await Future.wait([
      Api.sellerMap(force: force),
      Api.stockSummary(),
    ]);
    final sellers = (results[0] as Map<String, Seller>).values.toList();
    final stock = results[1] as Map<String, Map<String, int>>;
    final data = _BrowseData(sellers, stock);
    // Available sellers first, then those with more stock, then by name
    sellers.sort((a, b) {
      if (a.available != b.available) return a.available ? -1 : 1;
      final byStock = data.totalFor(b.id).compareTo(data.totalFor(a.id));
      if (byStock != 0) return byStock;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return data;
  }

  Future<void> _refresh() async {
    final next = _load(force: true);
    setState(() {
      _future = next;
    });
    await next.catchError((_) => _BrowseData([], {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // Pressing search on the keyboard looks for items across all sellers
  void _searchItems(String text) {
    final q = text.trim();
    if (q.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ItemListScreen(title: 'Search: $q', search: q),
      ),
    );
  }

  void _openSeller(Seller s, _BrowseData data) {
    if (!s.available) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('${s.name} is temporarily unavailable.')),
        );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SellerScreen(
          seller: s,
          categoryCounts: data.stock[s.id] ?? const {},
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<_BrowseData>(
          future: _future,
          builder: (context, snap) {
            final header = <Widget>[
              const AnnouncementBanner(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Text(
                  'Wholesale jewellery',
                  style: TextStyle(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Text(
                  'Choose a seller',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                  onSubmitted: _searchItems,
                  decoration: InputDecoration(
                    hintText: tr('Find a seller, or search items'),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: tr('Search items'),
                            icon: const Icon(Icons.arrow_forward_rounded),
                            onPressed: () => _searchItems(_search.text),
                          ),
                    filled: true,
                    fillColor: scheme.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: lineColor(context)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: lineColor(context)),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: _QuickLink(
                        icon: Icons.new_releases_rounded,
                        label: 'New arrivals',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const NewArrivalsScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuickLink(
                        icon: Icons.favorite_rounded,
                        label: 'Saved items',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SavedItemsScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ];

            Widget body;
            if (snap.connectionState != ConnectionState.done) {
              body = const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              );
            } else if (snap.hasError) {
              body = SizedBox(
                height: 360,
                child: ErrorNote(
                  message: friendlyError(snap.error!),
                  onRetry: _refresh,
                ),
              );
            } else {
              final data = snap.data!;
              final shown = data.sellers.where((s) {
                if (_query.isEmpty) return true;
                return s.name.toLowerCase().contains(_query) ||
                    (s.city ?? '').toLowerCase().contains(_query);
              }).toList();
              if (data.sellers.isEmpty) {
                body = const SizedBox(
                  height: 360,
                  child: EmptyNote(
                    icon: Icons.storefront_outlined,
                    title: 'No sellers yet',
                    body:
                        'Sellers will appear here as soon as they join. Pull down to refresh.',
                  ),
                );
              } else if (shown.isEmpty) {
                body = SizedBox(
                  height: 300,
                  child: EmptyNote(
                    icon: Icons.search_off_rounded,
                    title: 'No seller found',
                    body:
                        'Press search on the keyboard to look for "${_search.text.trim()}" in all items.',
                  ),
                );
              } else {
                body = Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          '${shown.length} ${shown.length == 1 ? 'seller' : 'sellers'}',
                          style: TextStyle(
                            color: mutedColor(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      for (final s in shown)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _SellerCard(
                            seller: s,
                            categories: data.stock[s.id] ?? const {},
                            total: data.totalFor(s.id),
                            onTap: () => _openSeller(s, data),
                          ),
                        ),
                    ],
                  ),
                );
              }
            }

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [...header, body],
            );
          },
        ),
      ),
    );
  }
}

class _SellerCard extends StatelessWidget {
  final Seller seller;
  final Map<String, int> categories;
  final int total;
  final VoidCallback onTap;
  const _SellerCard({
    required this.seller,
    required this.categories,
    required this.total,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final names = categories.keys.toList()
      ..sort((a, b) => categories[b]!.compareTo(categories[a]!));
    final preview = names.take(3).toList();
    final more = names.length - preview.length;

    return Opacity(
      opacity: seller.available ? 1 : 0.62,
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: lineColor(context)),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SellerAvatar(name: seller.name, size: 54),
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
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          if (seller.gstVerified) ...[
                            const SizedBox(height: 2),
                            const GstBadge(),
                            const SizedBox(height: 4),
                          ],
                          if (seller.city != null && seller.city!.isNotEmpty)
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 15,
                                  color: mutedColor(context),
                                ),
                                const SizedBox(width: 2),
                                Flexible(
                                  child: Text(
                                    seller.city!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: mutedColor(context),
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: mutedColor(context),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (!seller.available)
                  Pill('Temporarily unavailable', warnColor(context))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Pill(
                        total == 0
                            ? 'No stock yet'
                            : '$total ${total == 1 ? 'item' : 'items'}',
                        total == 0 ? mutedColor(context) : okColor(context),
                      ),
                      for (final c in preview) _MiniChip(c),
                      if (more > 0) _MiniChip('+$more more'),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String text;
  const _MiniChip(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: mutedColor(context),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _QuickLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Material(
      color: primary.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
