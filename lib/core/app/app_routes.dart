import 'package:material_ui/material_ui.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';

  /// Routes that do not require a session.
  static const public = {splash, login, register};
}

/// Remembers the name of the top-most named route.
class RouteTracker extends NavigatorObserver {
  String? current;

  void _update(Route<dynamic>? route) {
    final name = route?.settings.name;
    if (name != null) current = name;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _update(newRoute);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(previousRoute);
}
