import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'basket_store.dart';
import 'home_shell.dart';
import 'models.dart';
import 'seller_screen.dart';
import 'shared_widgets.dart';

class ItemDetailScreen extends StatefulWidget {
  final Item item;
  final Seller? seller;
  const ItemDetailScreen({super.key, required this.item, this.seller});

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late int _qty = widget.item.byWeight ? widget.item.quantity.clamp(1, 100) : 1;
  int _page = 0;
  SellerRate? _rate;
  bool _saved = false;

  Future<void> _toggleSaved() async {
    final next = !_saved;
    setState(() => _saved = next);
    try {
      if (next) {
        await Api.saveFavourite(widget.item.id);
      } else {
        await Api.removeFavourite(widget.item.id);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saved = !next);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(friendlyError(e))));
    }
  }

  @override
  void initState() {
    super.initState();
    Api.favouriteIds()
        .then((ids) {
          if (mounted) setState(() => _saved = ids.contains(widget.item.id));
        })
        .catchError((_) {});
    Api.rates()
        .then((m) {
          if (mounted) setState(() => _rate = m[widget.item.sellerId]);
        })
        .catchError((_) {});
  }

  void _addToBasket() {
    basket.add(widget.item, _qty);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: const Text('Added to basket'),
          action: SnackBarAction(
            label: tr('View basket'),
            onPressed: () {
              homeTab.value = 1;
              Navigator.of(context).popUntil((r) => r.isFirst);
            },
          ),
        ),
      );
  }

  // Tap a photo to see it full screen and zoom
  void _zoom(int start) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _PhotoViewer(photos: widget.item.photos, start: start),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final scheme = Theme.of(context).colorScheme;
    final inBasket = basket.qtyOf(item.id);
    final top = MediaQuery.of(context).padding.top;
    final lowStock = item.inStock && item.quantity <= 3;

    final specs = <MapEntry<String, String>>[
      if (item.category != null) MapEntry('Category', item.category!),
      if (item.spec.isNotEmpty) MapEntry('Metal and purity', item.spec),
      if (item.grossWeight != null)
        MapEntry('Gross weight', '${item.grossWeight} g'),
      if (item.netWeight != null) MapEntry('Net weight', '${item.netWeight} g'),
      if (item.itemCode != null && item.itemCode!.isNotEmpty)
        MapEntry('Item code', item.itemCode!),
      if (item.huid != null && item.huid!.isNotEmpty)
        MapEntry('HUID', item.huid!),
      MapEntry(
        'Availability',
        item.stockType == 'made_to_order' ? 'Made to order' : 'Ready stock',
      ),
      if (item.byWeight) const MapEntry('Sold by', 'Weight (grams)'),
    ];

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.zero,
            children: [
              // Photo area
              SizedBox(
                height: 380 + top * 0.3,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    item.photos.isEmpty
                        ? const Photo()
                        : PageView.builder(
                            itemCount: item.photos.length,
                            onPageChanged: (i) => setState(() => _page = i),
                            itemBuilder: (_, i) => GestureDetector(
                              onTap: () => _zoom(i),
                              child: Photo(url: item.photos[i]),
                            ),
                          ),
                    if (item.photos.length > 1)
                      Positioned(
                        bottom: 36,
                        left: 0,
                        right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < item.photos.length; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: i == _page ? 20 : 7,
                                height: 7,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: i == _page
                                      ? Colors.white
                                      : Colors.white54,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              // Details sheet that overlaps the photo
              Transform.translate(
                offset: const Offset(0, -26),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 130),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (!item.inStock)
                            Pill('Out of stock', warnColor(context))
                          else
                            Pill(
                              lowStock && !item.byWeight
                                  ? 'Only ${item.quantity} left'
                                  : item.stockText,
                              lowStock ? warnColor(context) : okColor(context),
                            ),
                          if (item.stockType == 'made_to_order')
                            Pill('Made to order', scheme.primary),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item.title,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                      ),
                      if (widget.seller != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            SellerAvatar(name: widget.seller!.name, size: 34),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.seller!.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (widget.seller!.city != null &&
                                      widget.seller!.city!.isNotEmpty)
                                    Text(
                                      widget.seller!.city!,
                                      style: TextStyle(
                                        color: mutedColor(context),
                                        fontSize: 12.5,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 18),
                      // Wastage is the price in wholesale, so it gets its own highlight
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              scheme.primary.withValues(alpha: 0.16),
                              scheme.primary.withValues(alpha: 0.06),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: scheme.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Wastage',
                                    style: TextStyle(
                                      color: mutedColor(context),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.wastage == null
                                        ? 'On request'
                                        : '${_fmt(item.wastage!)}%',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (item.netWeight != null)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Net weight',
                                    style: TextStyle(
                                      color: mutedColor(context),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_fmt(item.netWeight!)} g',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      if (item.fineFor(item.byWeight ? 100 : 1) != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            border: Border.all(color: lineColor(context)),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.scale_outlined, color: scheme.primary),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.byWeight
                                          ? 'Fine weight per 100 g'
                                          : 'Fine weight',
                                      style: TextStyle(
                                        color: mutedColor(context),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${item.byWeight ? '100' : fmtWeight(item.netWeight!)} g x (${fmtWeight(item.purityPercent!)}% + ${fmtWeight(item.wastage!)}%)',
                                      style: TextStyle(
                                        color: mutedColor(context),
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${fmtWeight(item.fineFor(item.byWeight ? 100 : 1)!)} g',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (item.metalValue(_qty, _rate) != null) ...[
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Approx. metal value for ${item.qtyText(_qty)} at the seller\'s rate',
                                  style: TextStyle(
                                    color: mutedColor(context),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              Text(
                                rupeeText(item.metalValue(_qty, _rate)!),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          border: Border.all(color: lineColor(context)),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < specs.length; i++) ...[
                              if (i > 0)
                                Divider(height: 1, color: lineColor(context)),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 13,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      specs[i].key,
                                      style: TextStyle(
                                        color: mutedColor(context),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Text(
                                        specs[i].value,
                                        textAlign: TextAlign.end,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (item.description != null &&
                          item.description!.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        const Text(
                          'About this item',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.description!,
                          style: TextStyle(
                            height: 1.5,
                            color: mutedColor(context),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Floating back button
          Positioned(
            top: top + 8,
            left: 12,
            child: _RoundButton(
              icon: Icons.arrow_back_rounded,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
          // Save for later
          Positioned(
            top: top + 8,
            right: 12,
            child: _RoundButton(
              icon: _saved
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              onTap: _toggleSaved,
            ),
          ),
          // Bottom bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                12 + MediaQuery.of(context).padding.bottom,
              ),
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border(top: BorderSide(color: lineColor(context))),
              ),
              child: !item.inStock
                  ? Center(
                      child: Pill('Out of stock right now', warnColor(context)),
                    )
                  : Row(
                      children: [
                        item.byWeight
                            ? GramsInput(
                                value: _qty,
                                max: item.quantity,
                                onChanged: (v) => setState(() => _qty = v),
                              )
                            : QtyStepper(
                                value: _qty,
                                max: item.quantity,
                                onChanged: (v) => setState(() => _qty = v),
                              ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 54,
                            child: FilledButton.icon(
                              onPressed: _addToBasket,
                              icon: const Icon(Icons.shopping_bag_outlined),
                              label: Text(
                                inBasket > 0
                                    ? 'Add more (${item.qtyText(inBasket)} in basket)'
                                    : 'Add to basket',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

String _fmt(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.38),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: Colors.white),
        ),
      ),
    );
  }
}

class _PhotoViewer extends StatelessWidget {
  final List<String> photos;
  final int start;
  const _PhotoViewer({required this.photos, required this.start});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: PageView.builder(
        controller: PageController(initialPage: start),
        itemCount: photos.length,
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: Center(child: Image.network(photos[i], fit: BoxFit.contain)),
        ),
      ),
    );
  }
}
