import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'app_theme.dart';
import 'models.dart';

String when(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} hr ago';
  return '${d.inDays} ${d.inDays == 1 ? 'day' : 'days'} ago';
}

class Photo extends StatelessWidget {
  final String? url;
  final double? size;
  // Small version of the photo (about 360 px). Used in lists and grids so they load fast.
  final bool thumb;
  const Photo({super.key, this.url, this.size, this.thumb = false});

  // New uploads have a thumbnail next to the photo: name.webp -> name_t.webp
  static String thumbOf(String u) =>
      u.endsWith('.webp') ? '${u.substring(0, u.length - 5)}_t.webp' : u;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      child: Icon(
        Icons.diamond_outlined,
        color: mutedColor(context).withValues(alpha: 0.5),
      ),
    );
    if (url == null) return placeholder;
    final small = thumb || (size != null && size! <= 200);
    Widget load(String u, {Widget Function()? onError}) => Image.network(
      u,
      width: size,
      height: size,
      fit: BoxFit.cover,
      cacheWidth: small ? 400 : null,
      errorBuilder: (_, __, ___) => onError != null ? onError() : placeholder,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : placeholder,
    );
    if (!small) return load(url!);
    // Older photos have no thumbnail: fall back to the full photo
    return load(thumbOf(url!), onError: () => load(url!));
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  const Pill(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class EmptyNote extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const EmptyNote({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 48,
              color: mutedColor(context).withValues(alpha: 0.6),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(color: mutedColor(context)),
            ),
          ],
        ),
      ),
    );
  }
}

class ErrorNote extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorNote({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 44, color: mutedColor(context)),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

class QtyStepper extends StatelessWidget {
  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  const QtyStepper({
    super.key,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove),
          visualDensity: VisualDensity.compact,
        ),
        SizedBox(
          width: 40,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        IconButton.outlined(
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add),
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

// One item in a list or grid
class ItemCard extends StatelessWidget {
  final Item item;
  final String? sellerName;
  final VoidCallback onTap;
  const ItemCard({
    super.key,
    required this.item,
    this.sellerName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final inStock = item.inStock;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: lineColor(context)),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Opacity(
                      opacity: inStock ? 1 : 0.5,
                      child: Photo(
                        url: item.photos.isEmpty ? null : item.photos.first,
                        thumb: true,
                      ),
                    ),
                    if (!inStock)
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Pill('Out of stock', warnColor(context)),
                      )
                    else if (item.wastage != null)
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${item.wastage! == item.wastage!.roundToDouble() ? item.wastage!.toStringAsFixed(0) : item.wastage}% wastage',
                            style: TextStyle(
                              color: scheme.onPrimary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (item.spec.isNotEmpty)
                      Text(
                        item.spec,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mutedColor(context),
                          fontSize: 12.5,
                        ),
                      ),
                    if (item.wastage == null)
                      Text(
                        'Wastage on request',
                        style: TextStyle(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    if (sellerName != null)
                      Text(
                        sellerName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mutedColor(context),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Shows a grid of items, used by several screens
class ItemGrid extends StatelessWidget {
  final List<Item> items;
  final Map<String, Seller> sellers;
  final void Function(Item) onOpen;
  const ItemGrid({
    super.key,
    required this.items,
    required this.sellers,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.72,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) => ItemCard(
        item: items[i],
        sellerName: sellers[items[i].sellerId]?.name,
        onTap: () => onOpen(items[i]),
      ),
    );
  }
}

// For items sold by weight: type the grams, or tap +/- to change by 10 g
class GramsInput extends StatefulWidget {
  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  const GramsInput({
    super.key,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  @override
  State<GramsInput> createState() => _GramsInputState();
}

class _GramsInputState extends State<GramsInput> {
  late final _c = TextEditingController(text: '${widget.value}');

  @override
  void didUpdateWidget(covariant GramsInput old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && _c.text != '${widget.value}')
      _c.text = '${widget.value}';
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _set(int v) {
    final next = v.clamp(1, widget.max);
    _c.text = '$next';
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.max >= 100 ? 10 : 1;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          onPressed: widget.value > 1 ? () => _set(widget.value - step) : null,
          icon: const Icon(Icons.remove),
          visualDensity: VisualDensity.compact,
        ),
        SizedBox(
          width: 72,
          child: TextField(
            controller: _c,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            decoration: const InputDecoration(
              isDense: true,
              suffixText: ' g',
              border: InputBorder.none,
            ),
            onSubmitted: (t) => _set(int.tryParse(t) ?? widget.value),
            onTapOutside: (_) => _set(int.tryParse(_c.text) ?? widget.value),
          ),
        ),
        IconButton.outlined(
          onPressed: widget.value < widget.max
              ? () => _set(widget.value + step)
              : null,
          icon: const Icon(Icons.add),
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}
