import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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
import '../models/join_request_model.dart';
import 'mandal_repository.dart';

class RemoteMandalRepository implements MandalRepository {
  final ApiClient apiClient;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  RemoteMandalRepository({required this.apiClient});

  @override
  Future<UserModel> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final res = await apiClient.dio.post(
        ApiEndpoints.signUp,
        data: {
          'name': name,
          'email': email,
          'password': password,
        },
      );
      final token = res.data['token'] as String;
      await apiClient.saveAuthToken(token);
      final user = UserModel.fromJson(res.data['user'] as Map<String, dynamic>);
      await _storage.write(key: 'current_user_data', value: jsonEncode(user.toJson()));
      return user;
    } on DioException catch (e) {
      if (e.response != null && e.response?.data is Map) {
        final err = e.response?.data['error'] ?? e.response?.data['message'];
        if (err != null) throw Exception(err);
      }
      rethrow;
    }
  }

  @override
  Future<UserModel> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final res = await apiClient.dio.post(
        ApiEndpoints.signIn,
        data: {
          'email': email,
          'password': password,
        },
      );
      final token = res.data['token'] as String;
      await apiClient.saveAuthToken(token);
      final user = UserModel.fromJson(res.data['user'] as Map<String, dynamic>);
      await _storage.write(key: 'current_user_data', value: jsonEncode(user.toJson()));
      return user;
    } on DioException catch (e) {
      if (e.response != null && e.response?.data is Map) {
        final err = e.response?.data['error'] ?? e.response?.data['message'];
        if (err != null) throw Exception(err);
      }
      rethrow;
    }
  }

  @override
  Future<UserModel> signInWithApple({
    required String email,
    required String name,
    required String appleUserId,
  }) async {
    try {
      final res = await apiClient.dio.post(
        ApiEndpoints.appleSignIn,
        data: {
          'email': email,
          'name': name,
          'appleUserId': appleUserId,
        },
      );
      final token = res.data['token'] as String;
      await apiClient.saveAuthToken(token);
      final user = UserModel.fromJson(res.data['user'] as Map<String, dynamic>);
      await _storage.write(key: 'current_user_data', value: jsonEncode(user.toJson()));
      return user;
    } on DioException catch (e) {
      if (e.response != null && e.response?.data is Map) {
        final err = e.response?.data['error'] ?? e.response?.data['message'];
        if (err != null) throw Exception(err);
      }
      rethrow;
    }
  }

  @override
  Future<UserModel> signInWithGoogle({
    required String email,
    required String name,
    required String googleId,
  }) async {
    try {
      final res = await apiClient.dio.post(
        ApiEndpoints.googleSignIn,
        data: {
          'email': email,
          'name': name,
          'googleId': googleId,
        },
      );
      final token = res.data['token'] as String;
      await apiClient.saveAuthToken(token);
      final user = UserModel.fromJson(res.data['user'] as Map<String, dynamic>);
      await _storage.write(key: 'current_user_data', value: jsonEncode(user.toJson()));
      return user;
    } on DioException catch (e) {
      if (e.response != null && e.response?.data is Map) {
        final err = e.response?.data['error'] ?? e.response?.data['message'];
        if (err != null) throw Exception(err);
      }
      rethrow;
    }
  }

  @override
  Future<void> sendForgotPasswordEmail(String email) async {
    try {
      await apiClient.dio.post(
        ApiEndpoints.forgotPassword,
        data: {'email': email},
      );
    } on DioException catch (e) {
      if (e.response != null && e.response?.data is Map) {
        final err = e.response?.data['error'] ?? e.response?.data['message'];
        if (err != null) throw Exception(err);
      }
      rethrow;
    }
  }

  @override
  Future<void> resendVerificationEmail(String email) async {
    try {
      await apiClient.dio.post(
        ApiEndpoints.resendVerificationEmail,
        data: {'email': email},
      );
    } on DioException catch (e) {
      if (e.response != null && e.response?.data is Map) {
        final err = e.response?.data['error'] ?? e.response?.data['message'];
        if (err != null) throw Exception(err);
      }
      rethrow;
    }
  }

  @override
  Future<UserModel> completeProfile({
    required String phoneNumber,
    String? name,
  }) async {
    try {
      final res = await apiClient.dio.post(
        ApiEndpoints.completeProfile,
        data: {
          'phoneNumber': phoneNumber,
          if (name != null) 'name': name,
        },
      );
      final user = UserModel.fromJson(res.data['user'] as Map<String, dynamic>);
      await _storage.write(key: 'current_user_data', value: jsonEncode(user.toJson()));
      return user;
    } on DioException catch (e) {
      if (e.response != null && e.response?.data is Map) {
        final err = e.response?.data['error'] ?? e.response?.data['message'];
        if (err != null) throw Exception(err);
      }
      rethrow;
    }
  }

  @override
  Future<UserModel> updateProfileName(String name) async {
    try {
      final res = await apiClient.dio.post(
        ApiEndpoints.updateProfile,
        data: {'name': name},
      );
      final user = UserModel.fromJson(res.data['user'] as Map<String, dynamic>);
      await _storage.write(key: 'current_user_data', value: jsonEncode(user.toJson()));
      await _storage.write(key: 'user_name', value: user.name);
      return user;
    } on DioException catch (e) {
      if (e.response != null && e.response?.data is Map) {
        final err = e.response?.data['error'] ?? e.response?.data['message'];
        if (err != null) throw Exception(err);
      }
      rethrow;
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await apiClient.dio.delete(ApiEndpoints.deleteAccount);
      await apiClient.clearAuthToken();
      await _storage.delete(key: 'current_user_data');
    } on DioException {
      try {
        await apiClient.dio.post('${ApiEndpoints.deleteAccount}/delete');
        await apiClient.clearAuthToken();
        await _storage.delete(key: 'current_user_data');
      } catch (_) {}
    }
  }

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
    final user = UserModel.fromJson(res.data['user'] as Map<String, dynamic>);
    await _storage.write(key: 'current_user_data', value: jsonEncode(user.toJson()));
    return user;
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final token = await apiClient.getAuthToken();
    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      final res = await apiClient.dio.get(ApiEndpoints.currentUser);
      final userJson = res.data['user'];
      if (userJson != null) {
        final user = UserModel.fromJson(userJson as Map<String, dynamic>);
        await _storage.write(key: 'current_user_data', value: jsonEncode(user.toJson()));
        return user;
      }
    } catch (_) {}

    // Fallback to locally cached user if offline or server temporarily unreachable
    try {
      final cached = await _storage.read(key: 'current_user_data');
      if (cached != null && cached.isNotEmpty) {
        return UserModel.fromJson(jsonDecode(cached) as Map<String, dynamic>);
      }
    } catch (_) {}

    return null;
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
    bool isOngoing = false,
    String? startedAt,
    int currentCycleNumber = 1,
    double previousCollectedPool = 0.0,
    double previousInterestEarned = 0.0,
    List<Map<String, dynamic>>? existingMembers,
  }) async {
    final res = await apiClient.dio.post(
      ApiEndpoints.mandals,
      data: {
        'name': name,
        'baseUnitAmount': baseUnitAmount,
        'monthlyInterestRate': monthlyInterestRate,
        'defaultMeetingDay': defaultMeetingDay,
        'adminUnits': adminUnits,
        'isOngoing': isOngoing,
        if (startedAt != null) 'startedAt': startedAt,
        'currentCycleNumber': currentCycleNumber,
        'previousCollectedPool': previousCollectedPool,
        'previousInterestEarned': previousInterestEarned,
        if (existingMembers != null) 'existingMembers': existingMembers,
      },
    );
    return MandalModel.fromJson(res.data['mandal'] as Map<String, dynamic>);
  }

  @override
  Future<MemberModel> addExistingMember({
    required String mandalId,
    required String name,
    required String phoneNumber,
    required int unitsCount,
    double? activeLoanPrincipal,
    double? monthlyInterestRate,
  }) async {
    final res = await apiClient.dio.post(
      ApiEndpoints.addExistingMember(mandalId),
      data: {
        'name': name,
        'phoneNumber': phoneNumber,
        'unitsCount': unitsCount,
        if (activeLoanPrincipal != null) 'activeLoanPrincipal': activeLoanPrincipal,
        if (monthlyInterestRate != null) 'monthlyInterestRate': monthlyInterestRate,
      },
    );
    return MemberModel.fromJson(res.data['member'] as Map<String, dynamic>);
  }

  @override
  Future<Map<String, dynamic>> getMandalPreviewByCode(String inviteCode) async {
    final res = await apiClient.dio.get(ApiEndpoints.mandalPreview(inviteCode.trim().toUpperCase()));
    return Map<String, dynamic>.from(res.data as Map);
  }

  @override
  Future<JoinMandalResult> joinMandalByCode({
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
    final data = res.data;
    return JoinMandalResult(
      status: data['status'] as String? ?? 'PENDING',
      message: data['message'] as String? ?? 'Request submitted',
      mandal: data['mandal'] != null ? MandalModel.fromJson(data['mandal'] as Map<String, dynamic>) : null,
      request: data['request'] != null ? JoinRequestModel.fromJson(data['request'] as Map<String, dynamic>) : null,
    );
  }

  @override
  Future<List<JoinRequestModel>> getJoinRequests(String mandalId) async {
    final res = await apiClient.dio.get(ApiEndpoints.mandalJoinRequests(mandalId));
    final list = res.data['requests'] as List<dynamic>;
    return list.map((e) => JoinRequestModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<void> respondJoinRequest({
    required String mandalId,
    required String requestId,
    required String action,
    int? unitsCount,
  }) async {
    await apiClient.dio.post(
      ApiEndpoints.respondJoinRequest(mandalId, requestId),
      data: {
        'action': action,
        if (unitsCount != null) 'unitsCount': unitsCount,
      },
    );
  }

  @override
  Future<List<JoinRequestModel>> getMyJoinRequests() async {
    try {
      final res = await apiClient.dio.get(ApiEndpoints.myJoinRequests);
      final list = res.data['requests'] as List<dynamic>? ?? [];
      return list.map((e) => JoinRequestModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException {
      return [];
    }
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
    bool deductUpfrontInterest = true,
    double? upfrontInterestDeducted,
    double? netDisbursedAmount,
  }) async {
    final upfront = upfrontInterestDeducted ?? (deductUpfrontInterest ? (amount * (monthlyInterestRate / 100.0)).roundToDouble() : 0.0);
    final inHand = netDisbursedAmount ?? (amount - upfront);

    final res = await apiClient.dio.post(
      ApiEndpoints.disburseLoan(mandalId),
      data: {
        'memberId': memberId,
        'amount': amount,
        'monthlyInterestRate': monthlyInterestRate,
        'disbursedDate': disbursedDate.toIso8601String(),
        'deductUpfrontInterest': deductUpfrontInterest,
        'upfrontInterestDeducted': upfront,
        'netDisbursedAmount': inHand,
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
