import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'basket_store.dart';
import 'home_shell.dart';
import 'models.dart';
import 'request_watcher.dart';
import 'seller_screen.dart';
import 'shared_widgets.dart';

// Items the retailer picked, grouped by seller. One request goes to one seller.
class BasketScreen extends StatefulWidget {
  const BasketScreen({super.key});

  @override
  State<BasketScreen> createState() => _BasketScreenState();
}

class _BasketScreenState extends State<BasketScreen> {
  Map<String, Seller> _sellers = {};
  Map<String, SellerRate> _rates = {};
  final Map<String, TextEditingController> _notes = {};
  final Set<String> _sending = {};

  @override
  void initState() {
    super.initState();
    _loadSellers();
    basket.addListener(_onBasketChange);
  }

  void _onBasketChange() {
    // A new seller may have appeared in the basket: refresh the names
    final missing = basket.bySeller.keys.any((id) => !_sellers.containsKey(id));
    if (missing) _loadSellers();
  }

  Future<void> _loadSellers() async {
    try {
      final s = await Api.sellerMap();
      final r = await Api.rates().catchError((_) => <String, SellerRate>{});
      if (mounted) {
        setState(() {
          _sellers = s;
          _rates = r;
        });
      }
    } catch (_) {
      // Names are only for display; the basket still works without them
    }
  }

  @override
  void dispose() {
    basket.removeListener(_onBasketChange);
    for (final c in _notes.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _noteFor(String sellerId) =>
      _notes.putIfAbsent(sellerId, () => TextEditingController());

  Future<void> _send(String sellerId, List<BasketLine> lines) async {
    final name = _sellers[sellerId]?.name ?? 'this seller';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Send request to $name?'),
        content: const Text(
          'The seller will see your name, shop, phone and city, and will accept or reject. Nothing is paid in the app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send request'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _sending.add(sellerId));
    try {
      await Api.sendRequest(sellerId, lines, _noteFor(sellerId).text);
      basket.clearSeller(sellerId);
      _noteFor(sellerId).clear();
      if (!mounted) return;
      requestsRefresh.value++;
      requestWatcher
          .checkNow(); // remember it as waiting, so its answer is noticed
      homeTab.value = 2;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Request sent. You will see the answer here.'),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    } finally {
      if (mounted) setState(() => _sending.remove(sellerId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: basket,
        builder: (context, _) {
          final groups = basket.bySeller;
          if (groups.isEmpty) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Text(
                    'Basket',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Expanded(
                  child: EmptyNote(
                    icon: Icons.shopping_bag_outlined,
                    title: 'Your basket is empty',
                    body:
                        'Open an item and tap Add to basket. Then send the seller a request.',
                  ),
                ),
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Text(
                'Basket',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                groups.length == 1
                    ? 'One request goes to one seller.'
                    : 'You have items from ${groups.length} sellers. Each seller gets a separate request.',
                style: TextStyle(color: mutedColor(context)),
              ),
              const SizedBox(height: 16),
              for (final entry in groups.entries)
                _group(context, entry.key, entry.value),
            ],
          );
        },
      ),
    );
  }

  Widget _group(BuildContext context, String sellerId, List<BasketLine> lines) {
    final seller = _sellers[sellerId];
    final sending = _sending.contains(sellerId);
    final pieces = lines.fold<int>(
      0,
      (n, l) => n + (l.item.byWeight ? 0 : l.qty),
    );
    final grams = lines.fold<int>(
      0,
      (n, l) => n + (l.item.byWeight ? l.qty : 0),
    );
    final countText = [
      if (pieces > 0) '$pieces ${pieces == 1 ? 'piece' : 'pieces'}',
      if (grams > 0) '$grams g',
    ].join(' + ');
    var netTotal = 0.0;
    var fineTotal = 0.0;
    var fineCount = 0;
    var valueTotal = 0.0;
    var valueCount = 0;
    for (final l in lines) {
      final n = l.item.netFor(l.qty);
      if (n != null) netTotal += n;
      final v = l.item.metalValue(l.qty, _rates[sellerId]);
      if (v != null) {
        valueTotal += v;
        valueCount++;
      }
      final f = l.item.fineFor(l.qty);
      if (f != null) {
        fineTotal += f;
        fineCount++;
      }
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: lineColor(context)),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SellerAvatar(name: seller?.name ?? 'Seller', size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      seller?.name ?? 'Seller',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (seller?.city != null && seller!.city!.isNotEmpty)
                      Text(
                        seller.city!,
                        style: TextStyle(
                          color: mutedColor(context),
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
              Pill(countText, Theme.of(context).colorScheme.primary),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: lineColor(context)),
          const SizedBox(height: 14),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Photo(
                      url: l.item.photos.isEmpty ? null : l.item.photos.first,
                      size: 72,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (l.item.spec.isNotEmpty)
                          Text(
                            l.item.spec,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: mutedColor(context),
                              fontSize: 12,
                            ),
                          ),
                        Text(
                          l.item.wastageText,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        l.item.byWeight
                            ? GramsInput(
                                value: l.qty,
                                max: l.item.quantity,
                                onChanged: (v) => basket.setQty(l.item.id, v),
                              )
                            : QtyStepper(
                                value: l.qty,
                                max: l.item.quantity,
                                onChanged: (v) => basket.setQty(l.item.id, v),
                              ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: tr('Remove'),
                    onPressed: () => basket.remove(l.item.id),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          if (netTotal > 0 || fineCount > 0)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (netTotal > 0)
                    Row(
                      children: [
                        Text(
                          'Total net weight',
                          style: TextStyle(color: mutedColor(context)),
                        ),
                        const Spacer(),
                        Text(
                          '${fmtWeight(netTotal)} g',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  if (fineCount > 0) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          'Total fine weight',
                          style: TextStyle(color: mutedColor(context)),
                        ),
                        const Spacer(),
                        Text(
                          '${fmtWeight(fineTotal)} g',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    if (valueCount > 0) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            'Approx. metal value',
                            style: TextStyle(color: mutedColor(context)),
                          ),
                          const Spacer(),
                          Text(
                            rupeeText(valueTotal),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          "At the seller's posted rate. The seller decides the final price.",
                          style: TextStyle(
                            color: mutedColor(context),
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                    if (fineCount < lines.length)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Some items have no purity or wastage, so they are not counted.',
                          style: TextStyle(
                            color: mutedColor(context),
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          TextField(
            controller: _noteFor(sellerId),
            maxLines: 2,
            decoration: InputDecoration(
              hintText: tr('Message for the seller (optional)'),
              filled: true,
              fillColor: Theme.of(context).scaffoldBackgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: sending ? null : () => _send(sellerId, lines),
              child: Text(sending ? 'Sending...' : 'Send request ($countText)'),
            ),
          ),
        ],
      ),
    );
  }
}
