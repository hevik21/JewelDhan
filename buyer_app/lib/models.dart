import 'stock_options.dart';

double? _num(dynamic v) => v is num ? v.toDouble() : null;

class Seller {
  final String id;
  final String name;
  final String? city;
  final bool available;
  bool gstVerified;

  Seller({required this.id, required this.name, this.city, required this.available, this.gstVerified = false});

  factory Seller.fromJson(Map<String, dynamic> j) => Seller(
        id: j['id'] as String,
        name: (j['business_name'] as String?)?.trim().isNotEmpty == true
            ? j['business_name'] as String
            : 'Seller',
        city: j['city'] as String?,
        available: j['is_available'] == true,
      );
}

class Item {
  final String id;
  final String sellerId;
  final String title;
  final String? itemCode;
  final String? description;
  final String? category;
  final String? metal;
  final String? purity;
  final double? grossWeight;
  final double? netWeight;
  final double? wastage;
  final String? huid;
  final String stockType;
  final int quantity;
  final String soldBy; // 'piece' or 'weight' (for weight items, quantity means grams)
  final String status;
  final List<String> photos;

  Item({
    required this.id,
    required this.sellerId,
    required this.title,
    this.itemCode,
    this.description,
    this.category,
    this.metal,
    this.purity,
    this.grossWeight,
    this.netWeight,
    this.wastage,
    this.huid,
    required this.stockType,
    required this.quantity,
    this.soldBy = 'piece',
    required this.status,
    required this.photos,
  });

  bool get inStock => status == 'active' && quantity > 0;
  bool get byWeight => soldBy == 'weight';

  // '12' for pieces, '250 g' for items sold by weight
  String qtyText(int q) => byWeight ? '$q g' : '$q';
  String get stockText => byWeight ? '$quantity g available' : '$quantity in stock';

  // Pure metal in `q` pieces (or q grams for weight items), using purity % + wastage %
  double? fineFor(int q) {
    final pp = purityPercent;
    if (pp == null || wastage == null) return null;
    if (byWeight) return q * (pp + wastage!) / 100;
    if (netWeight == null) return null;
    return netWeight! * q * (pp + wastage!) / 100;
  }

  // Approx. value of the pure metal in `q` pieces / grams at the seller's own rate. Null when we cannot tell.
  double? metalValue(int q, SellerRate? rate) {
    final fine = fineFor(q);
    if (fine == null || rate == null) return null;
    if (metal == 'gold' && rate.goldPer10g != null) return fine * rate.goldPer10g! / 10;
    if (metal == 'silver' && rate.silverPerKg != null) return fine * rate.silverPerKg! / 1000;
    return null;
  }

  // Net metal weight of `q` pieces / grams
  double? netFor(int q) => byWeight ? q.toDouble() : (netWeight == null ? null : netWeight! * q);

  String get spec {
    final parts = <String>[
      if (metal != null && kMetalLabels[metal] != null) kMetalLabels[metal]!,
      if (purity != null && purity!.isNotEmpty) purity!,
      if (netWeight != null) '${_trim(netWeight!)} g',
    ];
    return parts.join(', ');
  }

  // Purity as a percentage of pure metal: 22K -> 91.6, 925 -> 92.5. Null when we cannot tell (e.g. diamond).
  double? get purityPercent {
    if (metal == 'diamond' || metal == 'other') return null;
    final p = (purity ?? '').trim().toLowerCase();
    if (p.isEmpty) return null;
    const karat = {24: 99.9, 22: 91.6, 21: 87.5, 20: 83.3, 18: 75.0, 14: 58.5, 10: 41.7, 9: 37.5};
    final k = RegExp(r'^(\d{1,2})\s*(k|kt|carat|karat)?$').firstMatch(p);
    if (k != null && (k.group(2) != null || (metal == 'gold' || metal == null))) {
      final v = karat[int.parse(k.group(1)!)];
      if (v != null) return v;
    }
    final n = RegExp(r'^(\d{3})$').firstMatch(p);
    if (n != null) return int.parse(n.group(1)!) / 10;
    return null;
  }

  // Pure metal the retailer has to pay for, per piece: net weight x (purity % + wastage %)
  double? get fineWeight {
    final pp = purityPercent;
    if (pp == null || netWeight == null || wastage == null) return null;
    return netWeight! * (pp + wastage!) / 100;
  }

  String get wastageText => wastage == null ? 'Wastage on request' : 'Wastage ${_trim(wastage!)}%';

  factory Item.fromJson(Map<String, dynamic> j) {
    final media = ((j['item_media'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList()
      ..sort((a, b) => ((a['sort_order'] as num?) ?? 0).compareTo((b['sort_order'] as num?) ?? 0));
    return Item(
      id: j['id'] as String,
      sellerId: j['seller_id'] as String,
      title: (j['title'] as String?) ?? 'Item',
      itemCode: j['item_code'] as String?,
      description: j['description'] as String?,
      category: j['category'] as String?,
      metal: j['metal'] as String?,
      purity: j['purity'] as String?,
      grossWeight: _num(j['gross_weight_g']),
      netWeight: _num(j['net_weight_g']),
      wastage: _num(j['wastage_percent']),
      huid: j['huid'] as String?,
      stockType: (j['stock_type'] as String?) ?? 'ready',
      quantity: (j['quantity'] as num?)?.toInt() ?? 0,
      soldBy: (j['sold_by'] as String?) ?? 'piece',
      status: (j['status'] as String?) ?? 'active',
      photos: media.map((m) => m['url'] as String).toList(),
    );
  }
}

String fmtWeight(double v) => v.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');

String _trim(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

class BuyerProfile {
  final String id;
  final String role;
  final String status;
  final String? fullName;
  final String? businessName;
  final String? phone;
  final String? city;
  final String? email;

  BuyerProfile({
    required this.id,
    required this.role,
    required this.status,
    this.fullName,
    this.businessName,
    this.phone,
    this.city,
    this.email,
  });

  factory BuyerProfile.fromJson(Map<String, dynamic> j) => BuyerProfile(
        id: j['id'] as String,
        role: j['role'] as String,
        status: j['status'] as String,
        fullName: j['full_name'] as String?,
        businessName: j['business_name'] as String?,
        phone: j['phone'] as String?,
        city: j['city'] as String?,
        email: j['email'] as String?,
      );
}

class RequestLine {
  final int quantity;
  final double? wastage;
  final String? title;
  final String? itemCode;
  final String? photo;
  final bool byWeight;
  final String? itemId;

  RequestLine({this.itemId, required this.quantity, this.wastage, this.title, this.itemCode, this.photo, this.byWeight = false});

  String get qtyText => byWeight ? '$quantity g' : 'x $quantity';

  factory RequestLine.fromJson(Map<String, dynamic> j) {
    final item = j['items'] is Map ? Map<String, dynamic>.from(j['items'] as Map) : null;
    final media = item == null
        ? <Map<String, dynamic>>[]
        : ((item['item_media'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList()
          ..sort((a, b) => ((a['sort_order'] as num?) ?? 0).compareTo((b['sort_order'] as num?) ?? 0));
    return RequestLine(
      itemId: j['item_id'] as String?,
      quantity: (j['quantity'] as num?)?.toInt() ?? 0,
      wastage: _num(j['wastage_at_request']),
      title: item?['title'] as String?,
      itemCode: item?['item_code'] as String?,
      photo: media.isEmpty ? null : media.first['url'] as String?,
      byWeight: item?['sold_by'] == 'weight',
    );
  }
}

class RequestRow {
  final String id;
  final String sellerId;
  final String status;
  final String? sellerNote;
  final String? message;
  final DateTime expiresAt;
  final DateTime createdAt;
  final List<RequestLine> lines;

  RequestRow({
    required this.id,
    required this.sellerId,
    required this.status,
    this.sellerNote,
    this.message,
    required this.expiresAt,
    required this.createdAt,
    required this.lines,
  });

  bool get expired => status == 'pending' && expiresAt.isBefore(DateTime.now());

  factory RequestRow.fromJson(Map<String, dynamic> j) => RequestRow(
        id: j['id'] as String,
        sellerId: j['seller_id'] as String,
        status: j['status'] as String,
        sellerNote: j['seller_note'] as String?,
        message: j['buyer_message'] as String?,
        expiresAt: DateTime.parse(j['expires_at'] as String).toLocal(),
        createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
        lines: ((j['request_items'] as List?) ?? [])
            .map((e) => RequestLine.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

// The seller's own rate for today (gold per 10 g, silver per kg)
class SellerRate {
  final double? goldPer10g;
  final double? silverPerKg;
  final DateTime updatedAt;
  SellerRate({this.goldPer10g, this.silverPerKg, required this.updatedAt});

  bool get isFresh => DateTime.now().difference(updatedAt).inHours < 24;

  factory SellerRate.fromJson(Map<String, dynamic> j) => SellerRate(
        goldPer10g: _num(j['gold_per_10g']),
        silverPerKg: _num(j['silver_per_kg']),
        updatedAt: DateTime.tryParse(j['updated_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      );
}

// 1234567 -> Rs 12,34,567 (Indian grouping)
String rupeeText(double v) {
  final n = v.round().toString();
  if (n.length <= 3) return '\u20B9$n';
  final last3 = n.substring(n.length - 3);
  var rest = n.substring(0, n.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '\u20B9${parts.join(',')},$last3';
}

String agoText(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 2) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  final days = d.inDays;
  return days == 1 ? 'yesterday' : '$days days ago';
}