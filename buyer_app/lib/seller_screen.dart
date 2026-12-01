import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'gst_badge.dart';
import 'item_list_screen.dart';
import 'models.dart';
import 'shared_widgets.dart';
import 'stock_options.dart';

const Map<String, String> _categoryEmoji = {
  'Ring': '💍',
  'Chain': '⛓️',
  'Bangle': '⭕',
  'Bracelet': '📿',
  'Necklace': '👑',
  'Earrings': '✨',
  'Pendant': '🔮',
  'Anklet': '🦶',
  'Mangalsutra': '🪔',
  'Coin or bar': '🪙',
  'Other': '💎',
};

// Round avatar with the seller's first letter
class SellerAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool onDark;
  const SellerAvatar({super.key, required this.name, this.size = 52, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? 'S' : name.trim().characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        gradient: onDark
            ? null
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Brand.brandDarkMode, Brand.brand],
              ),
        color: onDark ? Colors.white.withValues(alpha: 0.2) : null,
      ),
      child: Text(letter, style: TextStyle(color: onDark ? Colors.white : Brand.onBrand, fontSize: size * 0.42, fontWeight: FontWeight.w800)),
    );
  }
}

// One seller's page: their categories. Tapping a category shows that seller's items in it.
class SellerScreen extends StatefulWidget {
  final Seller seller;
  final Map<String, int> categoryCounts;
  const SellerScreen({super.key, required this.seller, required this.categoryCounts});

  @override
  State<SellerScreen> createState() => _SellerScreenState();
}

class _SellerScreenState extends State<SellerScreen> {
  late Map<String, int> _allCounts = widget.categoryCounts;
  Map<String, Map<String, int>>? _byMetal; // metal -> category -> count (null until loaded)
  String _metal = 'all';
  SellerRate? _rate;
  final _search = TextEditingController();

  // Categories shown right now: everything, or only the chosen metal
  Map<String, int> get _counts => _metal == 'all' ? _allCounts : (_byMetal?[_metal] ?? const <String, int>{});

  @override
  void initState() {
    super.initState();
    _loadMetals();
    _loadRate();
    _loadFollow();
  }

  bool _following = false;

  Future<void> _loadFollow() async {
    try {
      final ids = await Api.followedIds();
      if (mounted) setState(() => _following = ids.contains(widget.seller.id));
    } catch (_) {}
  }

  Future<void> _toggleFollow() async {
    final next = !_following;
    setState(() => _following = next);
    try {
      if (next) {
        await Api.follow(widget.seller.id);
      } else {
        await Api.unfollow(widget.seller.id);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(next ? 'Following ${widget.seller.name}. Their new items show in New arrivals.' : 'Unfollowed ${widget.seller.name}.')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _following = !next);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(friendlyError(e))));
    }
  }

  Future<void> _loadRate() async {
    try {
      final all = await Api.rates(force: true);
      if (mounted) setState(() => _rate = all[widget.seller.id]);
    } catch (_) {
      // The rate is optional, so a failure here is not shown
    }
  }

  Future<void> _loadMetals() async {
    try {
      final all = await Api.stockByMetal();
      final mine = all[widget.seller.id] ?? <String, Map<String, int>>{};
      final total = <String, int>{};
      for (final cats in mine.values) {
        cats.forEach((c, n) => total[c] = (total[c] ?? 0) + n);
      }
      if (mounted) {
        setState(() {
          _byMetal = mine;
          _allCounts = total;
          if (_metal != 'all' && !(mine.containsKey(_metal))) _metal = 'all';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    }
  }

  int _metalTotal(String m) => (_byMetal?[m] ?? const <String, int>{}).values.fold(0, (a, b) => a + b);

  String? get _metalArg => _metal == 'all' ? null : _metal;
  String get _metalPrefix => _metal == 'all' ? '' : '${kMetalLabels[_metal] ?? ''} ';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait([_loadMetals(), _loadRate()]);
  }

  void _openCategory(String name) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ItemListScreen(
          title: '$_metalPrefix$name',
          subtitle: widget.seller.name,
          category: name,
          sellerId: widget.seller.id,
          metal: _metalArg,
        ),
      ),
    );
  }

  void _openAll() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ItemListScreen(
          title: _metal == 'all' ? 'All items' : 'All ${kMetalLabels[_metal] ?? ''} items',
          subtitle: widget.seller.name,
          sellerId: widget.seller.id,
          metal: _metalArg,
        ),
      ),
    );
  }

  void _searchItems(String text) {
    final q = text.trim();
    if (q.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ItemListScreen(
          title: 'Search: $q',
          subtitle: widget.seller.name,
          sellerId: widget.seller.id,
          search: q,
          metal: _metalArg,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final seller = widget.seller;
    final names = <String>[
      ...kCategories.where((c) => (_counts[c] ?? 0) > 0),
      ..._counts.keys.where((c) => !kCategories.contains(c) && (_counts[c] ?? 0) > 0),
    ];
    final total = _counts.values.fold<int>(0, (a, b) => a + b);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        edgeOffset: 90,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _Hero(seller: seller, total: total, categories: names.length, following: _following, onFollow: _toggleFollow)),
            if (_rate != null && (_rate!.goldPer10g != null || _rate!.silverPerKg != null))
              SliverToBoxAdapter(child: _RateStrip(rate: _rate!)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _searchItems,
                  decoration: InputDecoration(
                    hintText: 'Search in ${seller.name}',
                    prefixIcon: const Icon(Icons.search),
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
            ),
            if (_byMetal != null && _metalTotal('gold') + _metalTotal('silver') + _metalTotal('diamond') + _metalTotal('platinum') + _metalTotal('other') > 0)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                    children: [
                      _MetalChip(
                        label: 'All',
                        count: _allCounts.values.fold<int>(0, (a, b) => a + b),
                        selected: _metal == 'all',
                        onTap: () => setState(() => _metal = 'all'),
                      ),
                      for (final m in kMetalLabels.keys)
                        if (_metalTotal(m) > 0 || m == 'gold' || m == 'silver' || m == 'diamond')
                          _MetalChip(
                            label: kMetalLabels[m]!,
                            count: _metalTotal(m),
                            selected: _metal == m,
                            onTap: () => setState(() => _metal = m),
                          ),
                    ],
                  ),
                ),
              ),
            if (names.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyNote(
                  icon: Icons.inventory_2_outlined,
                  title: _metal == 'all' ? 'No stock yet' : 'No ${kMetalLabels[_metal] ?? ''} stock',
                  body: _metal == 'all'
                      ? 'This seller has not listed anything that can be requested right now.'
                      : 'This seller has no ${(kMetalLabels[_metal] ?? '').toLowerCase()} items available right now.',
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(_metal == 'all' ? 'Categories' : '${kMetalLabels[_metal] ?? ''} categories',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      ),
                      TextButton(onPressed: _openAll, child: Text('View all $total')),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 260,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 1.08,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _CategoryTile(
                      name: names[i],
                      count: _counts[names[i]] ?? 0,
                      onTap: () => _openCategory(names[i]),
                    ),
                    childCount: names.length,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final Seller seller;
  final int total;
  final int categories;
  final bool following;
  final VoidCallback onFollow;
  const _Hero({required this.seller, required this.total, required this.categories, required this.following, required this.onFollow});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(8, top + 4, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A2F14), Color(0xFF0B0B10)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                tooltip: tr('Back'),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: onFollow,
                icon: Icon(following ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 18, color: const Color(0xFFFBEAB0)),
                label: Text(following ? 'Following' : 'Follow', style: const TextStyle(color: Color(0xFFFBEAB0), fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: const Color(0xFFFBEAB0).withValues(alpha: 0.6)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Row(
              children: [
                SellerAvatar(name: seller.name, size: 64, onDark: true),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        seller.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.15),
                      ),
                      if (seller.gstVerified) ...[
                        const SizedBox(height: 6),
                        const GstBadge(onDark: true),
                      ],
                      if (seller.city != null && seller.city!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 16, color: Colors.white70),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                seller.city!,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white70, fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Row(
              children: [
                _Stat(value: '$total', label: total == 1 ? 'item' : 'items'),
                const SizedBox(width: 10),
                _Stat(value: '$categories', label: categories == 1 ? 'category' : 'categories'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final String name;
  final int count;
  final VoidCallback onTap;
  const _CategoryTile({required this.name, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(_categoryEmoji[name] ?? '💎', style: const TextStyle(fontSize: 22)),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text('$count ${count == 1 ? 'item' : 'items'}', style: TextStyle(color: mutedColor(context), fontSize: 13)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetalChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  const _MetalChip({required this.label, required this.count, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        label: Text('$label  $count', style: TextStyle(fontWeight: FontWeight.w700, color: selected ? scheme.onPrimary : null)),
        selectedColor: scheme.primary,
        side: BorderSide(color: selected ? scheme.primary : lineColor(context)),
      ),
    );
  }
}

class _RateStrip extends StatelessWidget {
  final SellerRate rate;
  const _RateStrip({required this.rate});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border.all(color: lineColor(context)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (rate.goldPer10g != null) _Rate(label: 'Gold / 10 g', value: rupeeText(rate.goldPer10g!)),
                if (rate.goldPer10g != null && rate.silverPerKg != null) const SizedBox(width: 24),
                if (rate.silverPerKg != null) _Rate(label: 'Silver / kg', value: rupeeText(rate.silverPerKg!)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              rate.isFresh ? "Seller's rate, updated ${agoText(rate.updatedAt)}" : "Seller's rate, last updated ${agoText(rate.updatedAt)}. May have changed.",
              style: TextStyle(fontSize: 12, color: rate.isFresh ? mutedColor(context) : warnColor(context)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Rate extends StatelessWidget {
  final String label;
  final String value;
  const _Rate({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: mutedColor(context), fontWeight: FontWeight.w600)),
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ],
    );
  }
}