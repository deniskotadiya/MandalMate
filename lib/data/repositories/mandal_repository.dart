import '../models/user_model.dart';
import '../models/mandal_model.dart';
import '../models/member_model.dart';
import '../models/cycle_model.dart';
import '../models/loan_model.dart';
import '../models/payment_model.dart';
import '../models/dues_model.dart';
import '../models/settlement_model.dart';

abstract class MandalRepository {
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
  });
  Future<MandalModel> joinMandalByCode({
    required String inviteCode,
    required int unitsCount,
  });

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
