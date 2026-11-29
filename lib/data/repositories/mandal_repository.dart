import '../models/user_model.dart';
import '../models/mandal_model.dart';
import '../models/member_model.dart';
import '../models/cycle_model.dart';
import '../models/loan_model.dart';
import '../models/payment_model.dart';
import '../models/dues_model.dart';
import '../models/settlement_model.dart';
import '../models/join_request_model.dart';

abstract class MandalRepository {
  // Email & Password Auth
  Future<UserModel> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  });
  Future<UserModel> signInWithEmail({
    required String email,
    required String password,
  });
  Future<UserModel> signInWithApple({
    required String email,
    required String name,
    required String appleUserId,
  });
  Future<UserModel> signInWithGoogle({
    required String email,
    required String name,
    required String googleId,
  });
  Future<void> sendForgotPasswordEmail(String email);
  Future<void> resendVerificationEmail(String email);
  Future<UserModel> completeProfile({
    required String phoneNumber,
    String? name,
  });
  Future<UserModel> updateProfileName(String name);
  Future<void> deleteAccount();

  // Phone Auth (Legacy / Alternate)
  Future<UserModel> requestOtp(String phoneNumber);
  Future<UserModel> verifyOtp(String phoneNumber, String otp);
  Future<UserModel?> getCurrentUser();

  // Phone number change with verification
  Future<bool> checkPhoneNumberRegistered(String fullPhoneNumber);
  Future<void> requestChangePhoneOtp(String newPhoneNumber);
  Future<UserModel> verifyAndChangePhoneNumber(String newPhoneNumber, String otp);

  Future<List<MandalModel>> getMyMandals();
  Future<MandalModel> getMandalDetails(String mandalId);
  Future<MandalModel> createMandal({
    required String name,
    required double baseUnitAmount,
    required double monthlyInterestRate,
    required int defaultMeetingDay,
    required int adminUnits,
    bool isOngoing = false,
    String? startedAt,
    int currentCycleNumber = 1,
    double previousCollectedPool = 0.0,
    double previousInterestEarned = 0.0,
    List<Map<String, dynamic>>? existingMembers,
  });
  Future<MemberModel> addExistingMember({
    required String mandalId,
    required String name,
    required String phoneNumber,
    required int unitsCount,
    double? activeLoanPrincipal,
    double? monthlyInterestRate,
  });
  Future<Map<String, dynamic>> getMandalPreviewByCode(String inviteCode);
  Future<JoinMandalResult> joinMandalByCode({
    required String inviteCode,
    required int unitsCount,
  });
  Future<List<JoinRequestModel>> getJoinRequests(String mandalId);
  Future<void> respondJoinRequest({
    required String mandalId,
    required String requestId,
    required String action,
    int? unitsCount,
  });
  Future<List<JoinRequestModel>> getMyJoinRequests();

  Future<List<MemberModel>> getMembers(String mandalId);
  Future<MemberModel> addMember({
    required String mandalId,
    required String name,
    required String phoneNumber,
    required int unitsCount,
    required String role,
  });

  Future<CycleModel> getCurrentCycle(String mandalId);
  Future<CycleModel> rescheduleCycle({
    required String mandalId,
    required String cycleId,
    required DateTime newMeetingDate,
    required int multiplier,
    String? notes,
  });

  Future<PaymentModel> recordPayment({
    required String mandalId,
    required String cycleId,
    required String memberId,
    required double contributionAmount,
    required double loanInterestAmount,
    required double loanPrincipalRepaid,
    required String paymentMode,
    String? remarks,
  });
  Future<List<PaymentModel>> getCyclePayments(String mandalId, String cycleId);

  Future<List<LoanModel>> getActiveLoans(String mandalId);
  Future<LoanModel> disburseLoan({
    required String mandalId,
    required String memberId,
    required double amount,
    required double monthlyInterestRate,
    required DateTime disbursedDate,
    bool deductUpfrontInterest = true,
    double? upfrontInterestDeducted,
    double? netDisbursedAmount,
  });
  Future<LoanModel> repayLoan({
    required String mandalId,
    required String loanId,
    required double principalRepaid,
    required double interestRepaid,
    required String paymentMode,
  });

  Future<MemberDuesModel> getMyDues(String mandalId);
  Future<SettlementModel> getSettlementPreview(String mandalId);
}
