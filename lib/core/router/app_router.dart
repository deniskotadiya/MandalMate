import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/login_page.dart';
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

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const MandalSelectionPage(),
    ),
    GoRoute(
      path: '/auth/login',
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: '/auth/otp',
      builder: (context, state) {
        final phone = state.extra as String? ?? '+91 98765 43210';
        return OtpPage(phoneNumber: phone);
      },
    ),
    GoRoute(
      path: '/create-mandal',
      builder: (context, state) => const CreateMandalPage(),
    ),
    GoRoute(
      path: '/join-mandal',
      builder: (context, state) => const JoinMandalPage(),
    ),
    GoRoute(
      path: '/mandal/:id',
      builder: (context, state) => MandalHomePage(
        mandalId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/mandal/:id/record-payment',
      builder: (context, state) => RecordPaymentPage(
        mandalId: state.pathParameters['id']!,
        preselectedMemberId: state.extra as String?,
      ),
    ),
    GoRoute(
      path: '/mandal/:id/disburse-loan',
      builder: (context, state) => DisburseLoanPage(
        mandalId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/mandal/:id/repay-loan',
      builder: (context, state) => RepayLoanPage(
        mandalId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/mandal/:id/reschedule-cycle',
      builder: (context, state) => RescheduleCyclePage(
        mandalId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/mandal/:id/settlement',
      builder: (context, state) => SettlementPage(
        mandalId: state.pathParameters['id']!,
      ),
    ),
  ],
);
