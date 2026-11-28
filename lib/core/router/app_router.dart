import 'package:go_router/go_router.dart';
import 'page_transitions.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/onboarding/presentation/onboarding_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/signup_page.dart';
import '../../features/auth/presentation/forgot_password_page.dart';
import '../../features/auth/presentation/complete_profile_page.dart';
import '../../features/auth/presentation/otp_page.dart';
import '../../features/mandal_selection/presentation/mandal_selection_page.dart';
import '../../features/mandal_selection/presentation/create_mandal_page.dart';
import '../../features/mandal_selection/presentation/join_mandal_page.dart';
import '../../features/dashboard/presentation/mandal_home_page.dart';
import '../../features/admin_actions/presentation/record_payment_page.dart';
import '../../features/admin_actions/presentation/disburse_loan_page.dart';
import '../../features/admin_actions/presentation/repay_loan_page.dart';
import '../../features/admin_actions/presentation/reschedule_cycle_page.dart';
import '../../features/admin_actions/presentation/settlement_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/settings/presentation/change_phone_page.dart';

final appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        child: const SplashScreen(),
      ),
    ),
    GoRoute(
      path: '/onboarding',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        child: const OnboardingPage(),
      ),
    ),
    GoRoute(
      path: '/',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        child: const MandalSelectionPage(),
      ),
    ),
    GoRoute(
      path: '/auth/login',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        child: const LoginPage(),
      ),
    ),
    GoRoute(
      path: '/auth/signup',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        child: const SignUpPage(),
      ),
    ),
    GoRoute(
      path: '/auth/forgot-password',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        child: const ForgotPasswordPage(),
      ),
    ),
    GoRoute(
      path: '/auth/complete-profile',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        child: const CompleteProfilePage(),
      ),
    ),
    GoRoute(
      path: '/auth/otp',
      pageBuilder: (context, state) {
        final phone = state.extra as String? ?? '';
        return buildSmoothPageTransition(
          context: context,
          state: state,
          child: OtpPage(phoneNumber: phone),
        );
      },
    ),
    GoRoute(
      path: '/create-mandal',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        slideFromBottom: true,
        child: const CreateMandalPage(),
      ),
    ),
    GoRoute(
      path: '/join-mandal',
      pageBuilder: (context, state) {
        final code = state.uri.queryParameters['code'];
        return buildSmoothPageTransition(
          context: context,
          state: state,
          slideFromBottom: true,
          child: JoinMandalPage(initialCode: code),
        );
      },
    ),
    GoRoute(
      path: '/mandal/:id',
      pageBuilder: (context, state) {
        final tabParam = state.uri.queryParameters['tab'];
        final initialTab = tabParam == 'member' ? 1 : 0;
        return buildSmoothPageTransition(
          context: context,
          state: state,
          child: MandalHomePage(
            mandalId: state.pathParameters['id']!,
            initialTabIndex: initialTab,
          ),
        );
      },
    ),
    GoRoute(
      path: '/mandal/:id/record-payment',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        slideFromBottom: true,
        child: RecordPaymentPage(
          mandalId: state.pathParameters['id']!,
          preselectedMemberId: state.extra as String?,
        ),
      ),
    ),
    GoRoute(
      path: '/mandal/:id/disburse-loan',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        slideFromBottom: true,
        child: DisburseLoanPage(
          mandalId: state.pathParameters['id']!,
        ),
      ),
    ),
    GoRoute(
      path: '/mandal/:id/repay-loan',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        slideFromBottom: true,
        child: RepayLoanPage(
          mandalId: state.pathParameters['id']!,
        ),
      ),
    ),
    GoRoute(
      path: '/mandal/:id/reschedule-cycle',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        slideFromBottom: true,
        child: RescheduleCyclePage(
          mandalId: state.pathParameters['id']!,
        ),
      ),
    ),
    GoRoute(
      path: '/mandal/:id/settlement',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        child: SettlementPage(
          mandalId: state.pathParameters['id']!,
        ),
      ),
    ),
    GoRoute(
      path: '/settings',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        child: const SettingsPage(),
      ),
    ),
    GoRoute(
      path: '/settings/change-phone',
      pageBuilder: (context, state) => buildSmoothPageTransition(
        context: context,
        state: state,
        child: const ChangePhonePage(),
      ),
    ),
  ],
);
