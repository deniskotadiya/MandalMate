class ApiEndpoints {
  // Change this to your live server or local network IP (e.g. http://10.0.2.2:3000/api/v1 for Android emulator)
  static const String baseUrl = 'http://localhost:3000/api/v1';

  // Auth
  static const String requestOtp = '/auth/request-otp';
  static const String verifyOtp = '/auth/verify-otp';
  static const String currentUser = '/users/me';
  static const String checkPhone = '/users/check-phone';
  static const String requestChangePhoneOtp = '/users/change-phone/request-otp';
  static const String verifyChangePhoneOtp = '/users/change-phone/verify';

  // Mandals
  static const String mandals = '/mandals';
  static String mandalDetails(String id) => '/mandals/$id';
  static const String joinByCode = '/mandals/join-by-code';

  // Members
  static String mandalMembers(String mandalId) => '/mandals/$mandalId/members';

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
