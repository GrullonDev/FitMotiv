import 'package:flutter/foundation.dart';

/// Broadcasts "the refresh token was rejected" so the app can return to the
/// login screen from anywhere. Tokens are already cleared when this fires.
class SessionExpiryNotifier extends ChangeNotifier {
  void notifyExpired() => notifyListeners();
}
