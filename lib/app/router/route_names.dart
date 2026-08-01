/// Route name constants — used with [GoRouter.goNamed] / [context.goNamed].
///
/// Never hard-code route strings in widget code. Always reference these
/// constants to avoid typos and ease future refactoring.
abstract final class RouteNames {
  static const home = 'home';
  static const devices = 'devices';
  static const deviceDetail = 'device-detail';
  static const groups = 'groups';
  static const groupDetail = 'group-detail';
  static const automation = 'automation';
  static const profile = 'profile';
  static const initializationError = 'initialization-error';

  // Phase 2
  static const signIn = 'sign-in';
  static const register = 'register';
  static const forgotPassword = 'forgot-password';
  static const emailVerification = 'email-verification';

  // Phase 5
  static const addDevice = 'add-device';
  static const deviceSetup = 'device-setup';

  // Phase 7
  static const scenes = 'scenes';

  // Phase 8
  static const notifications = 'notifications';

  // Phase 9
  static const firmware = 'firmware';
  static const diagnostics = 'diagnostics';
}

/// Route path constants — must match the [GoRoute.path] values in [app_router.dart].
abstract final class RoutePaths {
  static const home = '/home';
  static const devices = '/devices';
  static const groups = '/groups';
  static const automation = '/automation';
  static const profile = '/profile';
  static const initializationError = '/initialization-error';

  // Phase 2
  static const signIn = '/sign-in';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const emailVerification = '/email-verification';

  // Phase 5
  static const addDevice = '/devices/add';

  // Phase 7
  static const scenes = '/scenes';

  // Phase 8
  static const notifications = '/notifications';
}
