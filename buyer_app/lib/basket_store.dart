import 'package:flutter/foundation.dart';
import 'models.dart';

class BasketLine {
  final Item item;
  int qty;
  BasketLine(this.item, this.qty);
}

// The retailer's basket. A request goes to ONE seller, so lines are grouped by seller.
class BasketStore extends ChangeNotifier {
  final Map<String, BasketLine> _lines = {};

  List<BasketLine> get lines => _lines.values.toList();
  int get count => _lines.length;

  Map<String, List<BasketLine>> get bySeller {
    final map = <String, List<BasketLine>>{};
    for (final l in _lines.values) {
      map.putIfAbsent(l.item.sellerId, () => []).add(l);
    }
    return map;
  }

  int qtyOf(String itemId) => _lines[itemId]?.qty ?? 0;

  void add(Item item, int qty) {
    final current = _lines[item.id];
    final next = ((current?.qty ?? 0) + qty).clamp(1, item.quantity);
    _lines[item.id] = BasketLine(item, next);
    notifyListeners();
  }

  void setQty(String itemId, int qty) {
    final l = _lines[itemId];
    if (l == null) return;
    if (qty <= 0) {
      _lines.remove(itemId);
    } else {
      l.qty = qty.clamp(1, l.item.quantity);
    }
    notifyListeners();
  }

  void remove(String itemId) {
    _lines.remove(itemId);
    notifyListeners();
  }

  void clearSeller(String sellerId) {
    _lines.removeWhere((_, l) => l.item.sellerId == sellerId);
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    notifyListeners();
  }
}

final basket = BasketStore();
