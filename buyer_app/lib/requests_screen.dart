import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'basket_store.dart';
import 'home_shell.dart';
import 'models.dart';
import 'seller_screen.dart';
import 'shared_widgets.dart';

class _RequestsData {
  final List<RequestRow> rows;
  final Map<String, Seller> sellers;
  _RequestsData(this.rows, this.sellers);
}

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  late Future<_RequestsData> _future = _load();
  String _filter = 'all';

  Future<_RequestsData> _load() async {
    final rows = await Api.myRequests();
    final sellers = await Api.sellerMap(force: true);
    return _RequestsData(rows, sellers);
  }

  @override
  void initState() {
    super.initState();
    homeTab.addListener(_onTab);
    requestsRefresh.addListener(_reloadNow);
  }

  // Reload each time the Requests tab is opened, so answers show up
  void _onTab() {
    if (homeTab.value == 2 && mounted) setState(() { _future = _load(); });
  }

  @override
  void dispose() {
    homeTab.removeListener(_onTab);
    requestsRefresh.removeListener(_reloadNow);
    super.dispose();
  }

  void _reloadNow() {
    if (mounted) setState(() { _future = _load(); });
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() { _future = next; });
    await next.catchError((_) => _RequestsData([], {}));
  }

  // Put the items of an earlier request back into the basket, as far as stock allows
  Future<void> _orderAgain(RequestRow r) async {
    final ids = r.lines.map((l) => l.itemId).whereType<String>().toList();
    try {
      final items = await Api.itemsByIds(ids);
      final byId = {for (final i in items) i.id: i};
      var added = 0;
      var skipped = 0;
      for (final l in r.lines) {
        final it = l.itemId == null ? null : byId[l.itemId!];
        if (it == null || it.quantity <= 0) {
          skipped++;
          continue;
        }
        basket.add(it, l.quantity < 1 ? 1 : (l.quantity > it.quantity ? it.quantity : l.quantity));
        added++;
      }
      if (!mounted) return;
      final msg = added == 0
          ? 'None of these items are available right now.'
          : skipped == 0
              ? '$added ${added == 1 ? 'item' : 'items'} added to basket.'
              : '$added added to basket. $skipped no longer available.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(msg),
            action: added == 0 ? null : SnackBarAction(label: 'View basket', onPressed: () => homeTab.value = 1),
          ),
        );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(e))));
    }
  }

  Future<void> _cancel(RequestRow r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel this request?'),
        content: const Text('The request is removed for you and for the seller. Use this if you added an item by mistake.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep it')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Remove request')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.cancelRequest(r.id);
      await _refresh();
    } catch (e) {
      if (!mounted) return;
      // Already removed earlier: the list was only out of date, so just reload it
      if (e.toString().contains('Request not found')) {
        await _refresh();
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(e))));
    }
  }

  Future<void> _showContact(RequestRow r) async {
    try {
      final c = await Api.sellerContact(r.id);
      if (!mounted) return;
      if (c == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contact is not available yet.')));
        return;
      }
      final phone = (c['phone'] as String?) ?? '';
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text((c['business_name'] as String?) ?? 'Seller', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              if ((c['full_name'] as String?)?.isNotEmpty == true) Text(c['full_name'] as String),
              if ((c['city'] as String?)?.isNotEmpty == true)
                Text(c['city'] as String, style: TextStyle(color: mutedColor(ctx))),
              const SizedBox(height: 12),
              Text(phone.isEmpty ? 'No phone number on file' : phone, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              if (phone.isNotEmpty)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
                    icon: const Icon(Icons.call),
                    label: const Text('Call seller'),
                  ),
                ),
              const SizedBox(height: 8),
              Text('The deal is settled directly with the seller, offline.', style: TextStyle(color: mutedColor(ctx), fontSize: 13)),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(e))));
    }
  }

  (String, Color) _status(BuildContext context, RequestRow r) {
    if (r.expired) return ('Expired', mutedColor(context));
    switch (r.status) {
      case 'pending':
        return ('Waiting for seller', warnColor(context));
      case 'accepted':
        return ('Accepted', okColor(context));
      case 'completed':
        return ('Completed', okColor(context));
      case 'rejected':
        return ('Rejected', badColor(context));
      case 'cancelled':
        return ('Cancelled', mutedColor(context));
      default:
        return (r.status.replaceAll('_', ' '), mutedColor(context));
    }
  }

  bool _matches(RequestRow r) {
    switch (_filter) {
      case 'waiting':
        return r.status == 'pending' && !r.expired;
      case 'accepted':
        return r.status == 'accepted' || r.status == 'completed';
      case 'closed':
        return r.expired || r.status == 'rejected' || r.status == 'cancelled';
      default:
        return true;
    }
  }

  Widget _chips() {
    const options = [('all', 'All'), ('waiting', 'Waiting'), ('accepted', 'Accepted'), ('closed', 'Closed')];
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          for (final o in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(o.$2),
                selected: _filter == o.$1,
                onSelected: (_) => setState(() => _filter = o.$1),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<_RequestsData>(
        future: _future,
        builder: (context, snap) {
          Widget body;
          if (snap.connectionState != ConnectionState.done) {
            body = const Center(child: CircularProgressIndicator());
          } else if (snap.hasError) {
            body = ErrorNote(message: friendlyError(snap.error!), onRetry: _refresh);
          } else if (snap.data!.rows.isEmpty) {
            body = const EmptyNote(
              icon: Icons.receipt_long_outlined,
              title: 'No requests yet',
              body: 'Requests you send to sellers show up here with their answer.',
            );
          } else {
            final data = snap.data!;
            final shown = data.rows.where(_matches).toList();
            body = RefreshIndicator(
              onRefresh: _refresh,
              child: shown.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(
                          height: 300,
                          child: EmptyNote(
                            icon: Icons.filter_list_off_rounded,
                            title: 'Nothing here',
                            body: 'No requests in this group.',
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      children: [for (final r in shown) _card(context, r, data.sellers[r.sellerId])],
                    ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text('Requests', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
              ),
              if (snap.connectionState == ConnectionState.done && !snap.hasError && snap.data!.rows.isNotEmpty) _chips(),
              Expanded(child: body),
            ],
          );
        },
      ),
    );
  }

  Widget _card(BuildContext context, RequestRow r, Seller? seller) {
    final (label, color) = _status(context, r);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
              SellerAvatar(name: seller?.name ?? 'Seller', size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(seller?.name ?? 'Seller', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(when(r.createdAt), style: TextStyle(color: mutedColor(context), fontSize: 12.5)),
                  ],
                ),
              ),
              Pill(label, color),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: lineColor(context)),
          const SizedBox(height: 12),
          for (final l in r.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  ClipRRect(borderRadius: BorderRadius.circular(10), child: Photo(url: l.photo, size: 44)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l.title ?? 'Item no longer listed', maxLines: 1, overflow: TextOverflow.ellipsis)),
                  Text(l.qtyText, style: const TextStyle(fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          if (r.sellerNote != null && r.sellerNote!.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('Seller: ${r.sellerNote}'),
            ),
          if ((r.status == 'pending' && !r.expired) || r.status == 'accepted' || r.status == 'completed')
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: r.status == 'pending'
                    ? OutlinedButton(onPressed: () => _cancel(r), child: const Text('Cancel request'))
                    : FilledButton.icon(
                        onPressed: () => _showContact(r),
                        icon: const Icon(Icons.call),
                        label: const Text('Show seller contact'),
                      ),
              ),
            ),
          if (!(r.status == 'pending' && !r.expired) && r.lines.any((l) => l.itemId != null))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => _orderAgain(r),
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Order again'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}