/// All named route paths in one place.
/// WHY: prevents typos in Navigator.pushNamed() / GoRouter.go() calls.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String chat = '/chat';
  static const String search = '/search';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
}
