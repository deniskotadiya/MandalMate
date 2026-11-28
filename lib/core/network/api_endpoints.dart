class ApiEndpoints {
  // Primary endpoint:
  // - Physical Phone on Local Wi-Fi: 'http://192.168.1.16:3000/api/v1' (Mac's Local IP)
  // - USB Connected Physical Phone: 'http://127.0.0.1:3000/api/v1' (via adb reverse tcp:3000 tcp:3000)
  // - Android Emulator: 'http://10.0.2.2:3000/api/v1'
  // - iOS Simulator / Web: 'http://localhost:3000/api/v1'
  static const String baseUrl = 'http://192.168.1.16:3000/api/v1';

  // Candidate Base URLs attempted automatically on connection error
  static const List<String> candidateBaseUrls = [
    'http://192.168.1.16:3000/api/v1',
    'http://127.0.0.1:3000/api/v1',
    'http://192.168.1.18:3000/api/v1',
    'http://10.0.2.2:3000/api/v1',
    'http://localhost:3000/api/v1',
  ];

  // Auth
  static const String signIn = '/auth/signin';
  static const String signUp = '/auth/signup';
  static const String forgotPassword = '/auth/forgot-password';
  static const String appleSignIn = '/auth/apple';
  static const String googleSignIn = '/auth/google';
  static const String resendVerificationEmail = '/auth/resend-verification-email';
  static const String completeProfile = '/users/me/complete-profile';
  static const String updateProfile = '/users/me/update-profile';
  static const String requestOtp = '/auth/request-otp';
  static const String verifyOtp = '/auth/verify-otp';
  static const String currentUser = '/users/me';
  static const String deleteAccount = '/users/me';
  static const String checkPhone = '/users/check-phone';
  static const String requestChangePhoneOtp = '/users/change-phone/request-otp';
  static const String verifyChangePhoneOtp = '/users/change-phone/verify';

  // Mandals
  static const String mandals = '/mandals';
  static String mandalDetails(String id) => '/mandals/$id';
  static String mandalPreview(String code) => '/mandals/preview?code=$code';
  static const String joinByCode = '/mandals/join-by-code';
  static String mandalJoinRequests(String mandalId) => '/mandals/$mandalId/join-requests';
  static String respondJoinRequest(String mandalId, String requestId) =>
      '/mandals/$mandalId/join-requests/$requestId/respond';
  static const String myJoinRequests = '/users/me/join-requests';

  // Members
  static String mandalMembers(String mandalId) => '/mandals/$mandalId/members';
  static String addExistingMember(String mandalId) => '/mandals/$mandalId/members/add-existing';

  // Cycles & Collections
  static String mandalCycles(String mandalId) => '/mandals/$mandalId/cycles';
  static String currentCycle(String mandalId) => '/mandals/$mandalId/cycles/current';
  static String recordPayment(String mandalId, String cycleId) =>
      '/mandals/$mandalId/cycles/$cycleId/record-payment';
  static String rescheduleCycle(String mandalId, String cycleId) =>
      '/mandals/$mandalId/cycles/$cycleId/reschedule';

  // Loans
  static String mandalLoans(String mandalId) => '/mandals/$mandalId/loans';
  static String disburseLoan(String mandalId) => '/mandals/$mandalId/loans/disburse';
  static String repayLoan(String mandalId, String loanId) =>
      '/mandals/$mandalId/loans/$loanId/repay';

  // Member Personal Dues
  static String myDues(String mandalId) => '/mandals/$mandalId/my-dues';

  // Final Settlement
  static String settlementPreview(String mandalId) =>
      '/mandals/$mandalId/settlement-preview';
}
