import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'item_detail_screen.dart';
import 'models.dart';
import 'shared_widgets.dart';

class _ListData {
  final List<Item> items;
  final Map<String, Seller> sellers;
  _ListData(this.items, this.sellers);
}

// Items of one category, one seller, or a search
class ItemListScreen extends StatefulWidget {
  final String title;
  final String? subtitle;
  final String? category;
  final String? sellerId;
  final String? search;
  final String? metal;
  const ItemListScreen({
    super.key,
    required this.title,
    this.subtitle,
    this.category,
    this.sellerId,
    this.search,
    this.metal,
  });

  @override
  State<ItemListScreen> createState() => _ItemListScreenState();
}

class _ItemListScreenState extends State<ItemListScreen> {
  late Future<_ListData> _future = _load();
  final _filter = TextEditingController();
  bool _inStockOnly = false;

  Future<_ListData> _load() async {
    final items = await Api.items(
      category: widget.category,
      sellerId: widget.sellerId,
      search: widget.search,
      metal: widget.metal,
    );
    final sellers = await Api.sellerMap();
    return _ListData(items, sellers);
  }

  void _reload() => setState(() {
    _future = _load();
  });

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  List<Item> _visible(List<Item> all) {
    final q = _filter.text.trim().toLowerCase();
    return all.where((i) {
      if (_inStockOnly && !i.inStock) return false;
      if (q.isEmpty) return true;
      return [
        i.title,
        i.itemCode,
        i.purity,
        i.category,
      ].any((v) => (v ?? '').toLowerCase().contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
            ),
            if (widget.subtitle != null)
              Text(
                widget.subtitle!,
                style: TextStyle(
                  color: mutedColor(context),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ),
      body: FutureBuilder<_ListData>(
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
          final shown = _visible(data.items);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TextField(
                  controller: _filter,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: tr('Filter these items'),
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: lineColor(context)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: lineColor(context)),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('In stock only'),
                      selected: _inStockOnly,
                      onSelected: (v) => setState(() => _inStockOnly = v),
                    ),
                    const Spacer(),
                    Text(
                      '${shown.length} ${shown.length == 1 ? 'item' : 'items'}',
                      style: TextStyle(color: mutedColor(context)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: shown.isEmpty
                    ? const EmptyNote(
                        icon: Icons.search_off_rounded,
                        title: 'Nothing here',
                        body: 'No items match. Try a different search.',
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          _reload();
                          await _future.catchError((_) => _ListData([], {}));
                        },
                        child: ItemGrid(
                          items: shown,
                          sellers: widget.sellerId != null
                              ? const {}
                              : data.sellers,
                          onOpen: (item) => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ItemDetailScreen(
                                item: item,
                                seller: data.sellers[item.sellerId],
                              ),
                            ),
                          ),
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
