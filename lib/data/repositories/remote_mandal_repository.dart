import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../models/user_model.dart';
import '../models/mandal_model.dart';
import '../models/member_model.dart';
import '../models/cycle_model.dart';
import '../models/loan_model.dart';
import '../models/payment_model.dart';
import '../models/dues_model.dart';
import '../models/settlement_model.dart';
import 'mandal_repository.dart';

class RemoteMandalRepository implements MandalRepository {
  final ApiClient apiClient;

  RemoteMandalRepository({required this.apiClient});

  @override
  Future<UserModel> requestOtp(String phoneNumber) async {
    final res = await apiClient.dio.post(
      ApiEndpoints.requestOtp,
      data: {'phoneNumber': phoneNumber},
    );
    return UserModel.fromJson(res.data['user'] as Map<String, dynamic>);
  }

  @override
  Future<UserModel> verifyOtp(String phoneNumber, String otp) async {
    final res = await apiClient.dio.post(
      ApiEndpoints.verifyOtp,
      data: {'phoneNumber': phoneNumber, 'otp': otp},
    );
    final token = res.data['token'] as String;
    await apiClient.saveAuthToken(token);
    return UserModel.fromJson(res.data['user'] as Map<String, dynamic>);
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    try {
      final res = await apiClient.dio.get(ApiEndpoints.currentUser);
      return UserModel.fromJson(res.data['user'] as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> checkPhoneNumberRegistered(String fullPhoneNumber) async {
    final res = await apiClient.dio.post(
      ApiEndpoints.checkPhone,
      data: {'phoneNumber': fullPhoneNumber},
    );
    return res.data['isRegistered'] as bool? ?? false;
  }

  @override
  Future<void> requestChangePhoneOtp(String newPhoneNumber) async {
    await apiClient.dio.post(
      ApiEndpoints.requestChangePhoneOtp,
      data: {'newPhoneNumber': newPhoneNumber},
    );
  }

  @override
  Future<UserModel> verifyAndChangePhoneNumber(String newPhoneNumber, String otp) async {
    final res = await apiClient.dio.post(
      ApiEndpoints.verifyChangePhoneOtp,
      data: {'newPhoneNumber': newPhoneNumber, 'otp': otp},
    );
    return UserModel.fromJson(res.data['user'] as Map<String, dynamic>);
  }

  @override
  Future<List<MandalModel>> getMyMandals() async {
    final res = await apiClient.dio.get(ApiEndpoints.mandals);
    final list = res.data['mandals'] as List<dynamic>;
    return list.map((e) => MandalModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<MandalModel> getMandalDetails(String mandalId) async {
    final res = await apiClient.dio.get(ApiEndpoints.mandalDetails(mandalId));
    return MandalModel.fromJson(res.data['mandal'] as Map<String, dynamic>);
  }

  @override
  Future<MandalModel> createMandal({
    required String name,
    required double baseUnitAmount,
    required double monthlyInterestRate,
    required int defaultMeetingDay,
    required int adminUnits,
  }) async {
    final res = await apiClient.dio.post(
      ApiEndpoints.mandals,
      data: {
        'name': name,
        'baseUnitAmount': baseUnitAmount,
        'monthlyInterestRate': monthlyInterestRate,
        'defaultMeetingDay': defaultMeetingDay,
        'adminUnits': adminUnits,
      },
    );
    return MandalModel.fromJson(res.data['mandal'] as Map<String, dynamic>);
  }

  @override
  Future<MandalModel> joinMandalByCode({
    required String inviteCode,
    required int unitsCount,
  }) async {
    final res = await apiClient.dio.post(
      ApiEndpoints.joinByCode,
      data: {
        'inviteCode': inviteCode,
        'unitsCount': unitsCount,
      },
    );
    return MandalModel.fromJson(res.data['mandal'] as Map<String, dynamic>);
  }

  @override
  Future<List<MemberModel>> getMembers(String mandalId) async {
    final res = await apiClient.dio.get(ApiEndpoints.mandalMembers(mandalId));
    final list = res.data['members'] as List<dynamic>;
    return list.map((e) => MemberModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<MemberModel> addMember({
    required String mandalId,
    required String name,
    required String phoneNumber,
    required int unitsCount,
    required String role,
  }) async {
    final res = await apiClient.dio.post(
      ApiEndpoints.mandalMembers(mandalId),
      data: {
        'name': name,
        'phoneNumber': phoneNumber,
        'unitsCount': unitsCount,
        'role': role,
      },
    );
    return MemberModel.fromJson(res.data['member'] as Map<String, dynamic>);
  }

  @override
  Future<CycleModel> getCurrentCycle(String mandalId) async {
    final res = await apiClient.dio.get(ApiEndpoints.currentCycle(mandalId));
    return CycleModel.fromJson(res.data['cycle'] as Map<String, dynamic>);
  }

  @override
  Future<CycleModel> rescheduleCycle({
    required String mandalId,
    required String cycleId,
    required DateTime newMeetingDate,
    required int multiplier,
    String? notes,
  }) async {
    final res = await apiClient.dio.patch(
      ApiEndpoints.rescheduleCycle(mandalId, cycleId),
      data: {
        'newMeetingDate': newMeetingDate.toIso8601String(),
        'multiplier': multiplier,
        'notes': notes,
      },
    );
    return CycleModel.fromJson(res.data['cycle'] as Map<String, dynamic>);
  }

  @override
  Future<PaymentModel> recordPayment({
    required String mandalId,
    required String cycleId,
    required String memberId,
    required double contributionAmount,
    required double loanInterestAmount,
    required double loanPrincipalRepaid,
    required String paymentMode,
    String? remarks,
  }) async {
    final res = await apiClient.dio.post(
      ApiEndpoints.recordPayment(mandalId, cycleId),
      data: {
        'memberId': memberId,
        'contributionAmount': contributionAmount,
        'loanInterestAmount': loanInterestAmount,
        'loanPrincipalRepaid': loanPrincipalRepaid,
        'paymentMode': paymentMode,
        'remarks': remarks,
      },
    );
    return PaymentModel.fromJson(res.data['payment'] as Map<String, dynamic>);
  }

  @override
  Future<List<PaymentModel>> getCyclePayments(String mandalId, String cycleId) async {
    final res = await apiClient.dio.get(
      '${ApiEndpoints.mandalCycles(mandalId)}/$cycleId/payments',
    );
    final list = res.data['payments'] as List<dynamic>;
    return list.map((e) => PaymentModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<List<LoanModel>> getActiveLoans(String mandalId) async {
    final res = await apiClient.dio.get(ApiEndpoints.mandalLoans(mandalId));
    final list = res.data['loans'] as List<dynamic>;
    return list.map((e) => LoanModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<LoanModel> disburseLoan({
    required String mandalId,
    required String memberId,
    required double amount,
    required double monthlyInterestRate,
    required DateTime disbursedDate,
  }) async {
    final res = await apiClient.dio.post(
      ApiEndpoints.disburseLoan(mandalId),
      data: {
        'memberId': memberId,
        'amount': amount,
        'monthlyInterestRate': monthlyInterestRate,
        'disbursedDate': disbursedDate.toIso8601String(),
      },
    );
    return LoanModel.fromJson(res.data['loan'] as Map<String, dynamic>);
  }

  @override
  Future<LoanModel> repayLoan({
    required String mandalId,
    required String loanId,
    required double principalRepaid,
    required double interestRepaid,
    required String paymentMode,
  }) async {
    final res = await apiClient.dio.post(
      ApiEndpoints.repayLoan(mandalId, loanId),
      data: {
        'principalRepaid': principalRepaid,
        'interestRepaid': interestRepaid,
        'paymentMode': paymentMode,
      },
    );
    return LoanModel.fromJson(res.data['loan'] as Map<String, dynamic>);
  }

  @override
  Future<MemberDuesModel> getMyDues(String mandalId) async {
    final res = await apiClient.dio.get(ApiEndpoints.myDues(mandalId));
    return MemberDuesModel.fromJson(res.data['dues'] as Map<String, dynamic>);
  }

  @override
  Future<SettlementModel> getSettlementPreview(String mandalId) async {
    final res = await apiClient.dio.get(ApiEndpoints.settlementPreview(mandalId));
    return SettlementModel.fromJson(res.data['settlement'] as Map<String, dynamic>);
  }
}
