import 'package:supabase_flutter/supabase_flutter.dart';
import 'basket_store.dart';
import 'models.dart';
import 'stock_options.dart';

SupabaseClient get supabase => Supabase.instance.client;

const _itemColumns =
    'id, seller_id, item_code, title, description, category, metal, purity, gross_weight_g, net_weight_g, '
    'wastage_percent, huid, stock_type, quantity, sold_by, status, item_media(url, sort_order)';

// All calls to the database in one place. Security is enforced by the database (RLS), not by this app.
class Api {
  static Map<String, Seller>? _sellerCache;
  static DateTime _sellerCacheAt = DateTime.fromMillisecondsSinceEpoch(0);

  static Future<BuyerProfile?> myProfile() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return null;
    final row = await supabase.from('profiles').select().eq('id', uid).maybeSingle();
    return row == null ? null : BuyerProfile.fromJson(row);
  }

  static Future<void> updateProfile({
    required String fullName,
    required String businessName,
    required String phone,
    required String city,
  }) async {
    final uid = supabase.auth.currentUser!.id;
    await supabase.from('profiles').update({
      'full_name': fullName,
      'business_name': businessName,
      'phone': phone,
      'city': city,
    }).eq('id', uid);
  }

  // Every seller, with a flag for "temporarily unavailable" (plan expired). No phone numbers.
  static Future<Map<String, Seller>> sellerMap({bool force = false}) async {
    final fresh = DateTime.now().difference(_sellerCacheAt).inSeconds < 60;
    if (!force && _sellerCache != null && fresh) return _sellerCache!;
    final rows = await supabase.from('seller_directory').select();
    final map = <String, Seller>{};
    for (final r in rows) {
      final s = Seller.fromJson(Map<String, dynamic>.from(r));
      map[s.id] = s;
    }
    // Sellers whose GST number the owner has checked. If this fails the list still loads, just without badges.
    try {
      final ids = await supabase.rpc('gst_verified_sellers');
      if (ids is List) {
        for (final v in ids) {
          final id = v is Map ? v.values.first as String : v as String;
          map[id]?.gstVerified = true;
        }
      }
    } catch (_) {}
    _sellerCache = map;
    _sellerCacheAt = DateTime.now();
    return map;
  }

  // Items per category (only items that can be requested right now)
  static Future<Map<String, int>> categoryCounts() async {
    final counts = <String, int>{};
    for (var from = 0;; from += 1000) {
      final rows = await supabase
          .from('items')
          .select('category, status, quantity')
          .order('id')
          .range(from, from + 999);
      for (final r in rows) {
        if (r['status'] == 'active' && ((r['quantity'] as num?) ?? 0) > 0) {
          final c = (r['category'] as String?) ?? 'Other';
          counts[c] = (counts[c] ?? 0) + 1;
        }
      }
      if (rows.length < 1000) break;
    }
    return counts;
  }

  // For every seller: how many requestable items they have in each category.
  // Result: sellerId -> (category -> count)
  static Future<Map<String, Map<String, int>>> stockSummary() async {
    final out = <String, Map<String, int>>{};
    for (var from = 0;; from += 1000) {
      final rows = await supabase
          .from('items')
          .select('seller_id, category, status, quantity, sold_by')
          .order('id')
          .range(from, from + 999);
      for (final r in rows) {
        if (r['status'] == 'active' && ((r['quantity'] as num?) ?? 0) > 0) {
          final sid = r['seller_id'] as String;
          final cat = (r['category'] as String?) ?? 'Other';
          final perSeller = out.putIfAbsent(sid, () => <String, int>{});
          perSeller[cat] = (perSeller[cat] ?? 0) + _pieces(r);
        }
      }
      if (rows.length < 1000) break;
    }
    return out;
  }

  // Same as stockSummary, but split by metal first.
  // Result: sellerId -> (metal -> (category -> count)). Metal is gold, silver, diamond, platinum or other.
  static Future<Map<String, Map<String, Map<String, int>>>> stockByMetal() async {
    final out = <String, Map<String, Map<String, int>>>{};
    for (var from = 0;; from += 1000) {
      final rows = await supabase
          .from('items')
          .select('seller_id, category, metal, status, quantity, sold_by')
          .order('id')
          .range(from, from + 999);
      for (final r in rows) {
        if (r['status'] == 'active' && ((r['quantity'] as num?) ?? 0) > 0) {
          final sid = r['seller_id'] as String;
          final m = normalMetal(r['metal'] as String?);
          final cat = (r['category'] as String?) ?? 'Other';
          final byCat = out.putIfAbsent(sid, () => <String, Map<String, int>>{}).putIfAbsent(m, () => <String, int>{});
          byCat[cat] = (byCat[cat] ?? 0) + _pieces(r);
        }
      }
      if (rows.length < 1000) break;
    }
    return out;
  }

  // Pieces left. Items sold by weight (stock in grams) count as 1 design.
  static int _pieces(dynamic r) => r['sold_by'] == 'weight' ? 1 : ((r['quantity'] as num?) ?? 0).floor();

  // Items with no metal, or one we do not list, count as "other"
  static String normalMetal(String? m) => (m != null && kMetalLabels.containsKey(m)) ? m : 'other';

  static Map<String, SellerRate>? _rateCache;
  static DateTime _rateCacheAt = DateTime.fromMillisecondsSinceEpoch(0);

  // Today's rate each seller has posted: sellerId -> rate
  static Future<Map<String, SellerRate>> rates({bool force = false}) async {
    final fresh = DateTime.now().difference(_rateCacheAt).inSeconds < 60;
    if (!force && _rateCache != null && fresh) return _rateCache!;
    final rows = await supabase.from('seller_rates').select('seller_id, gold_per_10g, silver_per_kg, updated_at');
    final map = <String, SellerRate>{};
    for (final r in rows) {
      map[r['seller_id'] as String] = SellerRate.fromJson(Map<String, dynamic>.from(r));
    }
    _rateCache = map;
    _rateCacheAt = DateTime.now();
    return map;
  }

  static Future<List<Item>> items({String? category, String? sellerId, String? search, String? metal}) async {
    var q = supabase.from('items').select(_itemColumns);
    if (category != null) q = q.eq('category', category);
    if (sellerId != null) q = q.eq('seller_id', sellerId);
    if (metal == 'other') {
      q = q.or('metal.eq.other,metal.is.null');
    } else if (metal != null) {
      q = q.eq('metal', metal);
    }
    final s = (search ?? '').replaceAll(RegExp(r'[,()%*]'), ' ').trim();
    if (s.isNotEmpty) {
      q = q.or('title.ilike.%$s%,item_code.ilike.%$s%,purity.ilike.%$s%,category.ilike.%$s%');
    }
    final rows = await q.order('created_at', ascending: false).limit(500);
    return rows.map((r) => Item.fromJson(Map<String, dynamic>.from(r))).toList();
  }

  // Sellers this retailer follows
  static Future<Set<String>> followedIds() async {
    final rows = await supabase.from('seller_follows').select('seller_id');
    return {for (final r in rows) r['seller_id'] as String};
  }

  static Future<void> follow(String sellerId) async {
    await supabase.from('seller_follows').upsert(
      {'buyer_id': supabase.auth.currentUser!.id, 'seller_id': sellerId},
      onConflict: 'buyer_id,seller_id',
    );
  }

  static Future<void> unfollow(String sellerId) async {
    await supabase.from('seller_follows').delete().eq('seller_id', sellerId).eq('buyer_id', supabase.auth.currentUser!.id);
  }

  // Items added in the last [days] days that can be requested now, newest first
  static Future<List<Item>> newArrivals({int days = 7}) async {
    final since = DateTime.now().subtract(Duration(days: days)).toUtc().toIso8601String();
    final rows = await supabase
        .from('items')
        .select(_itemColumns)
        .gte('created_at', since)
        .order('created_at', ascending: false)
        .limit(300);
    return rows.map((r) => Item.fromJson(Map<String, dynamic>.from(r))).where((i) => i.inStock).toList();
  }

  // Items this retailer has saved
  static Future<Set<String>> favouriteIds() async {
    final rows = await supabase.from('item_favourites').select('item_id');
    return {for (final r in rows) r['item_id'] as String};
  }

  static Future<void> saveFavourite(String itemId) async {
    await supabase.from('item_favourites').upsert(
      {'buyer_id': supabase.auth.currentUser!.id, 'item_id': itemId},
      onConflict: 'buyer_id,item_id',
    );
  }

  static Future<void> removeFavourite(String itemId) async {
    await supabase.from('item_favourites').delete().eq('item_id', itemId).eq('buyer_id', supabase.auth.currentUser!.id);
  }

  // The saved items, newest saved first. Items a seller has hidden or deleted are not returned.
  static Future<List<Item>> favouriteItems() async {
    final rows = await supabase
        .from('item_favourites')
        .select('created_at, items($_itemColumns)')
        .order('created_at', ascending: false)
        .limit(300);
    final out = <Item>[];
    for (final r in rows) {
      final it = r['items'];
      if (it is Map) out.add(Item.fromJson(Map<String, dynamic>.from(it)));
    }
    return out;
  }

  // Latest notice from the owner for retailers, or null
  static Future<Map<String, dynamic>?> announcement() async {
    final rows = await supabase
        .from('announcements')
        .select('id, title, body')
        .inFilter('audience', ['all', 'buyers'])
        .order('created_at', ascending: false)
        .limit(1);
    if (rows.isEmpty) return null;
    return Map<String, dynamic>.from(rows.first);
  }

  static Future<void> sendRequest(String sellerId, List<BasketLine> lines, String message) async {
    await supabase.rpc('create_request', params: {
      'p_seller': sellerId,
      'p_items': lines.map((l) => {'item_id': l.item.id, 'quantity': l.qty}).toList(),
      'p_message': message.trim().isEmpty ? null : message.trim(),
    });
  }

  static Future<List<RequestRow>> myRequests() async {
    final rows = await supabase
        .from('requests')
        .select(
          'id, seller_id, status, seller_note, buyer_message, expires_at, created_at, '
          'request_items(item_id, quantity, wastage_at_request, items(title, item_code, sold_by, item_media(url, sort_order)))',
        )
        .neq('status', 'cancelled')
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map((r) => RequestRow.fromJson(Map<String, dynamic>.from(r))).toList();
  }

  // Items from an earlier request that can still be ordered (for "Order again")
  static Future<List<Item>> itemsByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    final rows = await supabase.from('items').select(_itemColumns).inFilter('id', ids).eq('status', 'active');
    return rows.map((r) => Item.fromJson(Map<String, dynamic>.from(r))).toList();
  }

  static Future<void> cancelRequest(String id) async {
    await supabase.rpc('cancel_request', params: {'p_request': id});
  }

  // The database only returns this after the seller has accepted
  static Future<Map<String, dynamic>?> sellerContact(String requestId) async {
    final res = await supabase.rpc('get_seller_contact', params: {'p_request': requestId});
    if (res is List && res.isNotEmpty) return Map<String, dynamic>.from(res.first as Map);
    return null;
  }
}

// Turns database messages into plain English for the retailer
String friendlyError(Object e) {
  final m = e is PostgrestException
      ? e.message
      : e is AuthException
          ? e.message
          : e.toString();
  if (m.contains('temporarily unavailable')) return 'This seller is temporarily unavailable.';
  if (m.contains('already answered')) return 'The seller has already answered this request, so it cannot be cancelled.';
  if (m.contains('Request not found')) return 'This request no longer exists. Pull down to refresh.';
  if (m.contains('Quantity barabar nathi') || m.contains('Item available nathi')) {
    return 'Some items are no longer available in that quantity. Refresh and try again.';
  }
  if (m.contains('Invalid login') || m.contains('invalid_credentials')) return 'Email or password is not correct.';
  if (m.contains('already registered') || m.contains('already been registered')) {
    return 'This email is already registered. Sign in instead.';
  }
  if (m.contains('SocketException') || m.contains('ClientException') || m.contains('Failed host lookup')) {
    return 'No internet connection. Please try again.';
  }
  return m;
}