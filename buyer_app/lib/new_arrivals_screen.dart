import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'item_detail_screen.dart';
import 'models.dart';
import 'seller_group_card.dart';
import 'shared_widgets.dart';

class _ArrivalsData {
  final List<Item> items;
  final Map<String, Seller> sellers;
  final Set<String> followed;
  _ArrivalsData(this.items, this.sellers, this.followed);
}

String _cat(Item i) =>
    (i.category == null || i.category!.isEmpty) ? 'Other' : i.category!;

// Step 1: sellers who added new items. Tap a seller to see their new items by category.
class NewArrivalsScreen extends StatefulWidget {
  const NewArrivalsScreen({super.key});

  @override
  State<NewArrivalsScreen> createState() => _NewArrivalsScreenState();
}

class _NewArrivalsScreenState extends State<NewArrivalsScreen> {
  late Future<_ArrivalsData> _future = _load();
  bool _onlyFollowed = false;
  int _days = 7;

  Future<_ArrivalsData> _load() async {
    final results = await Future.wait([
      Api.newArrivals(days: _days),
      Api.sellerMap(),
      Api.followedIds().catchError((_) => <String>{}),
    ]);
    return _ArrivalsData(
      results[0] as List<Item>,
      results[1] as Map<String, Seller>,
      results[2] as Set<String>,
    );
  }

  void _reload() => setState(() {
    _future = _load();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'New arrivals',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
        ),
      ),
      body: FutureBuilder<_ArrivalsData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ErrorNote(
              message: friendlyError(snap.error!),
              onRetry: _reload,
            );
          }
          final data = snap.data!;

          // Group by seller, keeping the order of the newest item first
          final bySeller = <String, List<Item>>{};
          for (final i in data.items) {
            final s = data.sellers[i.sellerId];
            if (s == null || !s.available) continue;
            if (_onlyFollowed && !data.followed.contains(i.sellerId)) continue;
            bySeller.putIfAbsent(i.sellerId, () => []).add(i);
          }
          final ids = bySeller.keys.toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('All sellers'),
                      selected: !_onlyFollowed,
                      onSelected: (_) => setState(() => _onlyFollowed = false),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('Following (${data.followed.length})'),
                      selected: _onlyFollowed,
                      onSelected: (_) => setState(() => _onlyFollowed = true),
                    ),
                    const Spacer(),
                    PopupMenuButton<int>(
                      tooltip: tr('Time range'),
                      initialValue: _days,
                      onSelected: (v) {
                        _days = v;
                        _reload();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 3, child: Text('Last 3 days')),
                        PopupMenuItem(value: 7, child: Text('Last 7 days')),
                        PopupMenuItem(value: 30, child: Text('Last 30 days')),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          'Last $_days days',
                          style: TextStyle(
                            color: mutedColor(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ids.isEmpty
                    ? EmptyNote(
                        icon: Icons.new_releases_outlined,
                        title: _onlyFollowed
                            ? 'Nothing new from sellers you follow'
                            : 'No new items yet',
                        body: _onlyFollowed
                            ? 'Follow sellers from their page to see their new items here.'
                            : 'Items added in the last $_days days will show up here.',
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          _reload();
                          await _future.catchError(
                            (_) => _ArrivalsData([], {}, {}),
                          );
                        },
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: ids.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, k) {
                            final seller = data.sellers[ids[k]]!;
                            final items = bySeller[ids[k]]!;
                            return SellerGroupCard(
                              seller: seller,
                              headline:
                                  '${items.length} new ${items.length == 1 ? 'item' : 'items'}',
                              detail: categorySummary(
                                items.map((i) => i.category),
                              ),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => _SellerNewScreen(
                                    seller: seller,
                                    items: items,
                                    days: _days,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// Step 2: one seller's new items, split by category
class _SellerNewScreen extends StatelessWidget {
  final Seller seller;
  final List<Item> items;
  final int days;
  const _SellerNewScreen({
    required this.seller,
    required this.items,
    required this.days,
  });

  @override
  Widget build(BuildContext context) {
    final byCat = <String, List<Item>>{};
    for (final i in items) {
      byCat.putIfAbsent(_cat(i), () => []).add(i);
    }
    final cats = byCat.keys.toList()
      ..sort((a, b) => byCat[b]!.length.compareTo(byCat[a]!.length));
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              seller.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
            ),
            Text(
              'New in the last $days days',
              style: TextStyle(
                color: mutedColor(context),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: cats.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, k) {
          final c = cats[k];
          final list = byCat[c]!;
          return Material(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => _CategoryNewScreen(
                    seller: seller,
                    category: c,
                    items: list,
                  ),
                ),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 18,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: lineColor(context)),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        c,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${list.length} new',
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: mutedColor(context),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// Step 3: the new items of one category
class _CategoryNewScreen extends StatelessWidget {
  final Seller seller;
  final String category;
  final List<Item> items;
  const _CategoryNewScreen({
    required this.seller,
    required this.category,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              category,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
            ),
            Text(
              seller.name,
              style: TextStyle(
                color: mutedColor(context),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: ItemGrid(
        items: items,
        sellers: const {},
        onOpen: (item) => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ItemDetailScreen(item: item, seller: seller),
          ),
        ),
      ),
    );
  }
}
