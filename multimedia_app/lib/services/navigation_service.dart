class NavigationService {
  static String? _currentRoute;

  static String? get currentRoute => _currentRoute;

  static void setCurrentRoute(String? route) {
    _currentRoute = route;
  }

  static void clearCurrentRoute() {
    _currentRoute = null;
  }
}
