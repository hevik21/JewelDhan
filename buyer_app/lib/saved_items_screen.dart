import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'item_detail_screen.dart';
import 'models.dart';
import 'seller_group_card.dart';
import 'shared_widgets.dart';

class _SavedData {
  final List<Item> items;
  final Map<String, Seller> sellers;
  _SavedData(this.items, this.sellers);
}

// Step 1: sellers you saved items from. Tap a seller, then a category, to see the items you saved.
class SavedItemsScreen extends StatefulWidget {
  const SavedItemsScreen({super.key});

  @override
  State<SavedItemsScreen> createState() => _SavedItemsScreenState();
}

class _SavedItemsScreenState extends State<SavedItemsScreen> {
  late Future<_SavedData> _future = _load();

  Future<_SavedData> _load() async {
    final results = await Future.wait([Api.favouriteItems(), Api.sellerMap()]);
    return _SavedData(
      results[0] as List<Item>,
      results[1] as Map<String, Seller>,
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
          'Saved items',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
        ),
      ),
      body: FutureBuilder<_SavedData>(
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
          final bySeller = <String, List<Item>>{};
          for (final i in data.items) {
            if (!data.sellers.containsKey(i.sellerId)) continue;
            bySeller.putIfAbsent(i.sellerId, () => []).add(i);
          }
          final ids = bySeller.keys.toList();
          if (ids.isEmpty) {
            return const EmptyNote(
              icon: Icons.favorite_border_rounded,
              title: 'Nothing saved yet',
              body:
                  'Tap the heart on an item to save it here and come back to it later.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future.catchError((_) => _SavedData([], {}));
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: ids.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, k) {
                final seller = data.sellers[ids[k]]!;
                final items = bySeller[ids[k]]!;
                return SellerGroupCard(
                  seller: seller,
                  headline:
                      '${items.length} saved ${items.length == 1 ? 'item' : 'items'}',
                  detail: categorySummary(items.map((i) => i.category)),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => _SellerSavedScreen(seller: seller),
                      ),
                    );
                    // Hearts may have been removed inside
                    if (mounted) _reload();
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}

String _cat(Item i) =>
    (i.category == null || i.category!.isEmpty) ? 'Other' : i.category!;

// Step 2: the categories you saved items in, for one seller
class _SellerSavedScreen extends StatefulWidget {
  final Seller seller;
  const _SellerSavedScreen({required this.seller});

  @override
  State<_SellerSavedScreen> createState() => _SellerSavedScreenState();
}

class _SellerSavedScreenState extends State<_SellerSavedScreen> {
  late Future<List<Item>> _future = _load();

  Future<List<Item>> _load() async {
    final all = await Api.favouriteItems();
    return all.where((i) => i.sellerId == widget.seller.id).toList();
  }

  void _reload() => setState(() {
    _future = _load();
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.seller.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
            ),
            Text(
              'Saved items',
              style: TextStyle(
                color: mutedColor(context),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: FutureBuilder<List<Item>>(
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
          final items = snap.data!;
          if (items.isEmpty) {
            return const EmptyNote(
              icon: Icons.favorite_border_rounded,
              title: 'No saved items from this seller',
              body: 'Go back to see your other saved items.',
            );
          }
          final byCat = <String, List<Item>>{};
          for (final i in items) {
            byCat.putIfAbsent(_cat(i), () => []).add(i);
          }
          final cats = byCat.keys.toList()
            ..sort((a, b) => byCat[b]!.length.compareTo(byCat[a]!.length));
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: cats.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, k) {
              final c = cats[k];
              final n = byCat[c]!.length;
              return Material(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => _CategorySavedScreen(
                          seller: widget.seller,
                          category: c,
                        ),
                      ),
                    );
                    if (mounted) _reload();
                  },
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
                          '$n saved',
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
          );
        },
      ),
    );
  }
}

// Step 3: the items you saved in one category of one seller
class _CategorySavedScreen extends StatefulWidget {
  final Seller seller;
  final String category;
  const _CategorySavedScreen({required this.seller, required this.category});

  @override
  State<_CategorySavedScreen> createState() => _CategorySavedScreenState();
}

class _CategorySavedScreenState extends State<_CategorySavedScreen> {
  late Future<List<Item>> _future = _load();

  Future<List<Item>> _load() async {
    final all = await Api.favouriteItems();
    return all
        .where(
          (i) => i.sellerId == widget.seller.id && _cat(i) == widget.category,
        )
        .toList();
  }

  void _reload() => setState(() {
    _future = _load();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.category,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
            ),
            Text(
              widget.seller.name,
              style: TextStyle(
                color: mutedColor(context),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: FutureBuilder<List<Item>>(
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
          final items = snap.data!;
          if (items.isEmpty) {
            return const EmptyNote(
              icon: Icons.favorite_border_rounded,
              title: 'No saved items here',
              body: 'Go back to see your other saved items.',
            );
          }
          return ItemGrid(
            items: items,
            sellers: const {},
            onOpen: (item) async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      ItemDetailScreen(item: item, seller: widget.seller),
                ),
              );
              if (mounted) _reload();
            },
          );
        },
      ),
    );
  }
}
