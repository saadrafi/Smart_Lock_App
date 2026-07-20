import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/auth/presentation/verify_email_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/verify_reset_code_screen.dart';
import '../../features/auth/presentation/reset_password_screen.dart';
import '../../features/home/presentation/home_placeholder_screen.dart';

/// App route names kept in one place to avoid stringly-typed mistakes.
abstract class AppRoute {
  static const splash = '/';
  static const login = '/login';
  static const signup = '/signup';
  static const verify = '/verify';
  static const forgotPassword = '/forgot-password';
  static const verifyResetCode = '/verify-reset-code';
  static const resetPassword = '/reset-password';
  static const home = '/home';
}

final appRouter = GoRouter(
  initialLocation: AppRoute.splash,
  routes: [
    GoRoute(
      path: AppRoute.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoute.login,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoute.signup,
      builder: (context, state) => const SignupScreen(),
    ),
    GoRoute(
      path: AppRoute.verify,
      builder: (context, state) {
        final email = state.extra as String? ?? '';
        return VerifyEmailScreen(email: email);
      },
    ),
    GoRoute(
      path: AppRoute.forgotPassword,
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: AppRoute.verifyResetCode,
      builder: (context, state) {
        final email = state.extra as String? ?? '';
        return VerifyResetCodeScreen(email: email);
      },
    ),
    GoRoute(
      path: AppRoute.resetPassword,
      builder: (context, state) {
        final resetToken = state.extra as String? ?? '';
        return ResetPasswordScreen(resetToken: resetToken);
      },
    ),
    GoRoute(
      path: AppRoute.home,
      builder: (context, state) => const HomePlaceholderScreen(),
    ),
  ],
);
