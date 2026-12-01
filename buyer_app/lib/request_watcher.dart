import 'dart:async';
import 'package:flutter/foundation.dart';
import 'api_service.dart';

// One answer from a seller, shown to the retailer while the app is open
class RequestAnswer {
  final String sellerName;
  final String status; // accepted or rejected
  RequestAnswer(this.sellerName, this.status);

  String get message => status == 'accepted'
      ? '$sellerName accepted your request'
      : '$sellerName rejected your request';
}

// Checks every 30 seconds whether a seller has answered a waiting request.
// Works while the app is open. Real push notifications need Firebase and a phone to test on.
class RequestWatcher extends ChangeNotifier {
  Timer? _timer;
  Map<String, String>? _known; // request id -> last known status
  bool _busy = false;
  int unseen = 0;
  final StreamController<RequestAnswer> _answers =
      StreamController<RequestAnswer>.broadcast();

  Stream<RequestAnswer> get answers => _answers.stream;

  void start() {
    _timer?.cancel();
    _check();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _check());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _known = null;
    unseen = 0;
  }

  void markSeen() {
    if (unseen == 0) return;
    unseen = 0;
    notifyListeners();
  }

  Future<void> checkNow() => _check();

  Future<void> _check() async {
    if (_busy) return;
    _busy = true;
    try {
      final rows = await Api.myRequests();
      final next = <String, String>{for (final r in rows) r.id: r.status};
      final before = _known;
      _known = next;
      if (before == null) return; // first look: nothing to compare with
      var changed = false;
      final sellers = await Api.sellerMap();
      for (final r in rows) {
        final was = before[r.id];
        final answered = r.status == 'accepted' || r.status == 'rejected';
        if (was == 'pending' && answered) {
          changed = true;
          unseen++;
          _answers.add(
            RequestAnswer(sellers[r.sellerId]?.name ?? 'The seller', r.status),
          );
        }
      }
      if (changed) notifyListeners();
    } catch (_) {
      // Offline or signed out: try again at the next tick
    } finally {
      _busy = false;
    }
  }
}

final RequestWatcher requestWatcher = RequestWatcher();
