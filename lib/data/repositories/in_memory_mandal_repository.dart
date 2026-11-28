import 'dart:math';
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

class InMemoryMandalRepository implements MandalRepository {
  UserModel? _currentUser;

  final List<JoinRequestModel> _joinRequests = [];

  @override
  Future<UserModel> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final user = UserModel(
      id: 'user-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email,
    );
    _currentUser = user;
    return user;
  }

  @override
  Future<UserModel> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final user = UserModel(
      id: 'user-${email.hashCode.abs()}',
      name: email.split('@').first,
      email: email,
    );
    _currentUser = user;
    return user;
  }

  @override
  Future<UserModel> signInWithApple({
    required String email,
    required String name,
    required String appleUserId,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final user = UserModel(
      id: 'user-apple-$appleUserId',
      name: name,
      email: email,
    );
    _currentUser = user;
    return user;
  }

  @override
  Future<UserModel> signInWithGoogle({
    required String email,
    required String name,
    required String googleId,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final user = UserModel(
      id: 'user-google-$googleId',
      name: name,
      email: email,
    );
    _currentUser = user;
    return user;
  }

  @override
  Future<void> sendForgotPasswordEmail(String email) async {
    await Future.delayed(const Duration(milliseconds: 200));
  }

  @override
  Future<void> resendVerificationEmail(String email) async {
    await Future.delayed(const Duration(milliseconds: 200));
  }

  @override
  Future<UserModel> completeProfile({
    required String phoneNumber,
    String? name,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (_currentUser != null) {
      _currentUser = UserModel(
        id: _currentUser!.id,
        email: _currentUser!.email,
        name: name ?? _currentUser!.name,
        phoneNumber: phoneNumber,
      );
      _registeredPhoneNumbers.add(phoneNumber);
      return _currentUser!;
    }
    final user = UserModel(
      id: 'user-new',
      email: 'user@example.com',
      name: name ?? 'Member',
      phoneNumber: phoneNumber,
    );
    _currentUser = user;
    _registeredPhoneNumbers.add(phoneNumber);
    return user;
  }

  @override
  Future<UserModel> updateProfileName(String name) async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(name: name);
      return _currentUser!;
    }
    _currentUser = UserModel(id: 'me', name: name, phoneNumber: '+91 98765 43210');
    return _currentUser!;
  }

  @override
  Future<void> deleteAccount() async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (_currentUser != null) {
      _registeredPhoneNumbers.remove(_currentUser!.phoneNumber);
      _currentUser = null;
    }
  }

  // Set of already registered phone numbers across the app
  final Set<String> _registeredPhoneNumbers = {};

  final List<MandalModel> _mandals = [
    const MandalModel(
      id: 'mandal-1',
      name: 'Friends Bachat Mandal',
      creatorUserId: 'user-denis',
      baseUnitAmount: 1000.0,
      monthlyInterestRate: 1.5,
      defaultMeetingDay: 10,
      inviteCode: 'FRIENDS-2026',
      status: 'ACTIVE',
      totalUnits: 25,
      memberCount: 8,
      totalPoolCollected: 350000.0,
      totalActiveLoans: 120000.0,
      totalInterestEarned: 28500.0,
    ),
    const MandalModel(
      id: 'mandal-2',
      name: 'Sahyog Mitra Mandal',
      creatorUserId: 'user-rajesh',
      baseUnitAmount: 1000.0,
      monthlyInterestRate: 1.5,
      defaultMeetingDay: 5,
      inviteCode: 'SAHYOG-8821',
      status: 'ACTIVE',
      totalUnits: 40,
      memberCount: 15,
      totalPoolCollected: 480000.0,
      totalActiveLoans: 200000.0,
      totalInterestEarned: 45000.0,
    ),
  ];

  final Map<String, List<MemberModel>> _members = {
    'mandal-1': [
      const MemberModel(
        id: 'mem-1',
        mandalId: 'mandal-1',
        userId: 'user-denis',
        name: 'Denis Patel (Admin)',
        phoneNumber: '+91 98765 43210',
        unitsCount: 5, // Denis has 5 names
        role: 'ADMIN',
        activeLoanPrincipal: 20000.0,
        totalContributed: 65000.0,
      ),
      const MemberModel(
        id: 'mem-2',
        mandalId: 'mandal-1',
        userId: 'user-bhavin',
        name: 'Bhavin Shah',
        phoneNumber: '+91 98222 11111',
        unitsCount: 3,
        role: 'MEMBER',
        activeLoanPrincipal: 50000.0,
        totalContributed: 39000.0,
      ),
      const MemberModel(
        id: 'mem-3',
        mandalId: 'mandal-1',
        userId: 'user-chirag',
        name: 'Chirag Desai',
        phoneNumber: '+91 98333 22222',
        unitsCount: 4,
        role: 'MEMBER',
        activeLoanPrincipal: 0.0,
        totalContributed: 52000.0,
      ),
      const MemberModel(
        id: 'mem-4',
        mandalId: 'mandal-1',
        userId: 'user-amit',
        name: 'Amit Prajapati',
        phoneNumber: '+91 98444 33333',
        unitsCount: 2,
        role: 'MEMBER',
        activeLoanPrincipal: 50000.0,
        totalContributed: 26000.0,
      ),
    ],
    'mandal-2': [
      const MemberModel(
        id: 'mem-21',
        mandalId: 'mandal-2',
        userId: 'user-rajesh',
        name: 'Rajesh Bhai (Admin)',
        phoneNumber: '+91 98111 00000',
        unitsCount: 4,
        role: 'ADMIN',
      ),
      const MemberModel(
        id: 'mem-22',
        mandalId: 'mandal-2',
        userId: 'user-denis',
        name: 'Denis Patel',
        phoneNumber: '+91 98765 43210',
        unitsCount: 2, // Denis is just member with 2 units here
        role: 'MEMBER',
      ),
    ],
  };

  final Map<String, CycleModel> _cycles = {
    'mandal-1': CycleModel(
      id: 'cyc-1',
      mandalId: 'mandal-1',
      cycleNumber: 14,
      year: 2026,
      month: 12,
      meetingDate: DateTime(2026, 12, 10),
      multiplier: 1,
      status: 'OPEN',
      notes: null,
    ),
    'mandal-2': CycleModel(
      id: 'cyc-2',
      mandalId: 'mandal-2',
      cycleNumber: 8,
      year: 2026,
      month: 12,
      meetingDate: DateTime(2026, 12, 5),
      multiplier: 1,
      status: 'OPEN',
      notes: null,
    ),
  };

  final Map<String, List<LoanModel>> _loans = {
    'mandal-1': [
      LoanModel(
        id: 'loan-1',
        mandalId: 'mandal-1',
        memberId: 'mem-1',
        memberName: 'Denis Patel',
        originalPrincipal: 40000.0,
        remainingPrincipal: 20000.0,
        monthlyInterestRate: 1.5,
        disbursedDate: DateTime(2026, 8, 10),
        status: 'ACTIVE',
        totalInterestPaid: 2100.0,
      ),
      LoanModel(
        id: 'loan-2',
        mandalId: 'mandal-1',
        memberId: 'mem-2',
        memberName: 'Bhavin Shah',
        originalPrincipal: 50000.0,
        remainingPrincipal: 50000.0,
        monthlyInterestRate: 1.5,
        disbursedDate: DateTime(2026, 10, 10),
        status: 'ACTIVE',
        totalInterestPaid: 1500.0,
      ),
      LoanModel(
        id: 'loan-3',
        mandalId: 'mandal-1',
        memberId: 'mem-4',
        memberName: 'Amit Prajapati',
        originalPrincipal: 50000.0,
        remainingPrincipal: 50000.0,
        monthlyInterestRate: 1.5,
        disbursedDate: DateTime(2026, 11, 10),
        status: 'ACTIVE',
        totalInterestPaid: 750.0,
      ),
    ],
  };

  final List<PaymentModel> _payments = [];

  @override
  Future<UserModel> requestOtp(String phoneNumber) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return UserModel(
      id: 'user-denis',
      email: 'denis@example.com',
      phoneNumber: phoneNumber,
      name: 'Denis Patel',
    );
  }

  @override
  Future<UserModel> verifyOtp(String phoneNumber, String otp) async {
    await Future.delayed(const Duration(milliseconds: 400));
    _currentUser = UserModel(
      id: 'user-denis',
      email: 'denis@example.com',
      phoneNumber: phoneNumber,
      name: 'Denis Patel',
    );
    return _currentUser!;
  }

  @override
  Future<UserModel?> getCurrentUser() async => _currentUser;

  @override
  Future<bool> checkPhoneNumberRegistered(String fullPhoneNumber) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final normalized = fullPhoneNumber.replaceAll(' ', '');
    for (final reg in _registeredPhoneNumbers) {
      if (reg.replaceAll(' ', '') == normalized) {
        // If it belongs to someone else, it is considered already registered
        if (_currentUser != null && _currentUser!.phoneNumber.replaceAll(' ', '') == normalized) {
          return false; // same number as current user
        }
        return true; // registered by someone else
      }
    }
    return false;
  }

  @override
  Future<void> requestChangePhoneOtp(String newPhoneNumber) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final isTaken = await checkPhoneNumberRegistered(newPhoneNumber);
    if (isTaken) {
      throw Exception('This phone number is already registered with another account in our app.');
    }
  }

  @override
  Future<UserModel> verifyAndChangePhoneNumber(String newPhoneNumber, String otp) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final isTaken = await checkPhoneNumberRegistered(newPhoneNumber);
    if (isTaken) {
      throw Exception('This phone number is already registered with another account in our app.');
    }

    if (_currentUser != null) {
      _registeredPhoneNumbers.remove(_currentUser!.phoneNumber);
      _registeredPhoneNumbers.add(newPhoneNumber);

      _currentUser = UserModel(
        id: _currentUser!.id,
        email: _currentUser!.email,
        phoneNumber: newPhoneNumber,
        name: _currentUser!.name,
      );

      // Also update member phone number in all mandals
      _members.forEach((_, list) {
        for (int i = 0; i < list.length; i++) {
          if (list[i].userId == _currentUser!.id) {
            list[i] = MemberModel(
              id: list[i].id,
              mandalId: list[i].mandalId,
              userId: list[i].userId,
              name: list[i].name,
              phoneNumber: newPhoneNumber,
              unitsCount: list[i].unitsCount,
              role: list[i].role,
              activeLoanPrincipal: list[i].activeLoanPrincipal,
              totalContributed: list[i].totalContributed,
              upiId: list[i].upiId,
            );
          }
        }
      });
    }

    return _currentUser!;
  }

  @override
  Future<List<MandalModel>> getMyMandals() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _mandals;
  }

  @override
  Future<MandalModel> getMandalDetails(String mandalId) async {
    await Future.delayed(const Duration(milliseconds: 150));
    return _mandals.firstWhere((m) => m.id == mandalId);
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
    await Future.delayed(const Duration(milliseconds: 400));
    final id = 'mandal-${DateTime.now().millisecondsSinceEpoch}';
    final inviteCode = '${name.substring(0, min(4, name.length)).toUpperCase()}-${Random().nextInt(9000) + 1000}';

    int totalU = adminUnits;
    int memberCount = 1;
    final memList = <MemberModel>[
      MemberModel(
        id: 'mem-${DateTime.now().millisecondsSinceEpoch}',
        mandalId: id,
        userId: _currentUser?.id ?? 'user-admin',
        name: '${_currentUser?.name ?? "Admin"} (Admin)',
        phoneNumber: _currentUser?.phoneNumber ?? '',
        unitsCount: adminUnits,
        role: 'ADMIN',
      )
    ];

    if (existingMembers != null) {
      for (int i = 0; i < existingMembers.length; i++) {
        final em = existingMembers[i];
        final u = em['unitsCount'] as int? ?? 1;
        totalU += u;
        memberCount += 1;
        memList.add(MemberModel(
          id: 'mem-$id-old-$i',
          mandalId: id,
          userId: 'user-ext-$i',
          name: em['name'] as String? ?? 'Member $i',
          phoneNumber: em['phoneNumber'] as String? ?? '',
          unitsCount: u,
          role: 'MEMBER',
          activeLoanPrincipal: (em['activeLoanPrincipal'] as num?)?.toDouble() ?? 0.0,
        ));
      }
    }

    final newMandal = MandalModel(
      id: id,
      name: name,
      creatorUserId: _currentUser?.id ?? 'user-admin',
      baseUnitAmount: baseUnitAmount,
      monthlyInterestRate: monthlyInterestRate,
      defaultMeetingDay: defaultMeetingDay,
      inviteCode: inviteCode,
      status: 'ACTIVE',
      totalUnits: totalU,
      memberCount: memberCount,
      totalPoolCollected: previousCollectedPool,
      totalActiveLoans: 0.0,
      totalInterestEarned: previousInterestEarned,
      isOngoing: isOngoing,
      startedAt: startedAt,
      currentCycleNumber: currentCycleNumber,
      previousCollectedPool: previousCollectedPool,
      previousInterestEarned: previousInterestEarned,
    );

    _mandals.add(newMandal);
    _members[id] = memList;

    final now = DateTime.now();
    _cycles[id] = CycleModel(
      id: 'cyc-${DateTime.now().millisecondsSinceEpoch}',
      mandalId: id,
      cycleNumber: 1,
      year: now.year,
      month: now.month,
      meetingDate: DateTime(now.year, now.month, defaultMeetingDay),
      multiplier: 1,
      status: 'OPEN',
    );

    _loans[id] = [];
    return newMandal;
  }

  @override
  Future<JoinMandalResult> joinMandalByCode({
    required String inviteCode,
    required int unitsCount,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final mandal = _mandals.firstWhere(
      (m) => m.inviteCode.toUpperCase() == inviteCode.toUpperCase().trim(),
      orElse: () => throw Exception('Invalid invite code! Please check with your mandal admin.'),
    );

    final userId = _currentUser?.id ?? 'user-current';
    final isMember = (_members[mandal.id] ?? []).any((m) => m.userId == userId);
    if (isMember) {
      return JoinMandalResult(
        status: 'ALREADY_MEMBER',
        message: 'You are already an active member of ${mandal.name}.',
        mandal: mandal,
      );
    }

    final existingReq = _joinRequests.cast<JoinRequestModel?>().firstWhere(
      (r) => r?.mandalId == mandal.id && r?.userId == userId && r?.status == 'PENDING',
      orElse: () => null,
    );
    if (existingReq != null) {
      return JoinMandalResult(
        status: 'ALREADY_REQUESTED',
        message: 'Your request to join ${mandal.name} is already pending Admin approval.',
        request: existingReq,
        mandal: mandal,
      );
    }

    final newReq = JoinRequestModel(
      id: 'req-${DateTime.now().millisecondsSinceEpoch}',
      mandalId: mandal.id,
      mandalName: mandal.name,
      userId: userId,
      userName: _currentUser?.name ?? 'Member',
      userEmail: _currentUser?.email ?? '',
      unitsCount: unitsCount,
      status: 'PENDING',
      createdAt: DateTime.now().toIso8601String(),
    );
    _joinRequests.add(newReq);

    return JoinMandalResult(
      status: 'PENDING',
      message: 'Join request sent to ${mandal.name} Admin successfully! You will be added once approved.',
      request: newReq,
      mandal: mandal,
    );
  }

  @override
  Future<List<JoinRequestModel>> getJoinRequests(String mandalId) async {
    await Future.delayed(const Duration(milliseconds: 150));
    return _joinRequests.where((r) => r.mandalId == mandalId).toList();
  }

  @override
  Future<void> respondJoinRequest({
    required String mandalId,
    required String requestId,
    required String action,
    int? unitsCount,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final idx = _joinRequests.indexWhere((r) => r.id == requestId);
    if (idx != -1) {
      final req = _joinRequests[idx];
      if (action == 'ACCEPT') {
        final approvedUnits = unitsCount ?? req.unitsCount;
        _joinRequests[idx] = JoinRequestModel(
          id: req.id,
          mandalId: req.mandalId,
          mandalName: req.mandalName,
          userId: req.userId,
          userName: req.userName,
          userEmail: req.userEmail,
          unitsCount: approvedUnits,
          status: 'ACCEPTED',
          createdAt: req.createdAt,
        );

        final membersList = _members[mandalId] ?? [];
        membersList.add(MemberModel(
          id: 'mem-${DateTime.now().millisecondsSinceEpoch}',
          mandalId: mandalId,
          userId: req.userId,
          name: req.userName,
          phoneNumber: req.userEmail,
          unitsCount: approvedUnits,
          role: 'MEMBER',
        ));
        _members[mandalId] = membersList;
      } else {
        _joinRequests[idx] = JoinRequestModel(
          id: req.id,
          mandalId: req.mandalId,
          mandalName: req.mandalName,
          userId: req.userId,
          userName: req.userName,
          userEmail: req.userEmail,
          unitsCount: req.unitsCount,
          status: 'REJECTED',
          createdAt: req.createdAt,
        );
      }
    }
  }

  @override
  Future<List<JoinRequestModel>> getMyJoinRequests() async {
    await Future.delayed(const Duration(milliseconds: 150));
    final userId = _currentUser?.id ?? '';
    return _joinRequests.where((r) => r.userId == userId).toList();
  }

  @override
  Future<List<MemberModel>> getMembers(String mandalId) async {
    await Future.delayed(const Duration(milliseconds: 150));
    return _members[mandalId] ?? [];
  }

  @override
  Future<MemberModel> addMember({
    required String mandalId,
    required String name,
    required String phoneNumber,
    required int unitsCount,
    required String role,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final newMember = MemberModel(
      id: 'mem-${DateTime.now().millisecondsSinceEpoch}',
      mandalId: mandalId,
      userId: 'user-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      phoneNumber: phoneNumber,
      unitsCount: unitsCount,
      role: role,
    );
    final list = _members[mandalId] ?? [];
    list.add(newMember);
    _members[mandalId] = list;

    // Update mandal total units & member count
    final idx = _mandals.indexWhere((m) => m.id == mandalId);
    if (idx != -1) {
      final current = _mandals[idx];
      _mandals[idx] = current.copyWith(
        totalUnits: current.totalUnits + unitsCount,
        memberCount: current.memberCount + 1,
      );
    }
    return newMember;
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
    await Future.delayed(const Duration(milliseconds: 200));
    final memberId = 'mem-${DateTime.now().millisecondsSinceEpoch}';
    final newMember = MemberModel(
      id: memberId,
      mandalId: mandalId,
      userId: 'user-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      phoneNumber: phoneNumber,
      unitsCount: unitsCount,
      role: 'MEMBER',
      activeLoanPrincipal: activeLoanPrincipal ?? 0.0,
    );
    final list = _members[mandalId] ?? [];
    list.add(newMember);
    _members[mandalId] = list;

    final idx = _mandals.indexWhere((m) => m.id == mandalId);
    if (idx != -1) {
      final current = _mandals[idx];
      _mandals[idx] = current.copyWith(
        totalUnits: current.totalUnits + unitsCount,
        memberCount: current.memberCount + 1,
        totalActiveLoans: current.totalActiveLoans + (activeLoanPrincipal ?? 0.0),
      );
    }
    return newMember;
  }

  @override
  Future<Map<String, dynamic>> getMandalPreviewByCode(String inviteCode) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final m = _mandals.firstWhere(
      (x) => x.inviteCode.toUpperCase() == inviteCode.trim().toUpperCase(),
      orElse: () => throw Exception('Mandal not found with code $inviteCode'),
    );
    return {
      'id': m.id,
      'name': m.name,
      'baseUnitAmount': m.baseUnitAmount,
      'monthlyInterestRate': m.monthlyInterestRate,
      'defaultMeetingDay': m.defaultMeetingDay,
      'totalUnits': m.totalUnits,
      'memberCount': m.memberCount,
      'inviteCode': m.inviteCode,
    };
  }

  @override
  Future<CycleModel> getCurrentCycle(String mandalId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _cycles[mandalId] ??
        CycleModel(
          id: 'cyc-fallback',
          mandalId: mandalId,
          cycleNumber: 1,
          year: DateTime.now().year,
          month: DateTime.now().month,
          meetingDate: DateTime.now().add(const Duration(days: 7)),
        );
  }

  @override
  Future<CycleModel> rescheduleCycle({
    required String mandalId,
    required String cycleId,
    required DateTime newMeetingDate,
    required int multiplier,
    String? notes,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final current = _cycles[mandalId];
    if (current != null) {
      final updated = current.copyWith(
        meetingDate: newMeetingDate,
        multiplier: multiplier,
        notes: notes,
      );
      _cycles[mandalId] = updated;
      return updated;
    }
    throw Exception('Cycle not found');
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
    await Future.delayed(const Duration(milliseconds: 400));
    final memberList = _members[mandalId] ?? [];
    final member = memberList.firstWhere((m) => m.id == memberId);

    final payment = PaymentModel(
      id: 'pay-${DateTime.now().millisecondsSinceEpoch}',
      cycleId: cycleId,
      memberId: memberId,
      memberName: member.name,
      unitsCount: member.unitsCount,
      contributionAmount: contributionAmount,
      loanInterestAmount: loanInterestAmount,
      loanPrincipalRepaid: loanPrincipalRepaid,
      paymentMode: paymentMode,
      status: 'PAID',
      recordedAt: DateTime.now(),
      remarks: remarks,
    );
    _payments.add(payment);

    // Update member's loan principal if repaid
    if (loanPrincipalRepaid > 0) {
      final loanList = _loans[mandalId] ?? [];
      for (int i = 0; i < loanList.length; i++) {
        if (loanList[i].memberId == memberId && loanList[i].status == 'ACTIVE') {
          final newPrincipal = max(0.0, loanList[i].remainingPrincipal - loanPrincipalRepaid);
          loanList[i] = loanList[i].copyWith(
            remainingPrincipal: newPrincipal,
            totalInterestPaid: loanList[i].totalInterestPaid + loanInterestAmount,
            status: newPrincipal <= 0 ? 'PAID_OFF' : 'ACTIVE',
          );
          break;
        }
      }
    }

    // Update mandal pool totals
    final idx = _mandals.indexWhere((m) => m.id == mandalId);
    if (idx != -1) {
      final current = _mandals[idx];
      _mandals[idx] = current.copyWith(
        totalPoolCollected: current.totalPoolCollected + contributionAmount,
        totalInterestEarned: current.totalInterestEarned + loanInterestAmount,
        totalActiveLoans: max(0.0, current.totalActiveLoans - loanPrincipalRepaid),
      );
    }

    return payment;
  }

  @override
  Future<List<PaymentModel>> getCyclePayments(String mandalId, String cycleId) async {
    await Future.delayed(const Duration(milliseconds: 150));
    return _payments.where((p) => p.cycleId == cycleId).toList();
  }

  @override
  Future<List<LoanModel>> getActiveLoans(String mandalId) async {
    await Future.delayed(const Duration(milliseconds: 150));
    return (_loans[mandalId] ?? []).where((l) => l.status == 'ACTIVE').toList();
  }

  @override
  Future<LoanModel> disburseLoan({
    required String mandalId,
    required String memberId,
    required double amount,
    required double monthlyInterestRate,
    required DateTime disbursedDate,
  }) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final memberList = _members[mandalId] ?? [];
    final member = memberList.firstWhere((m) => m.id == memberId);

    final loan = LoanModel(
      id: 'loan-${DateTime.now().millisecondsSinceEpoch}',
      mandalId: mandalId,
      memberId: memberId,
      memberName: member.name,
      originalPrincipal: amount,
      remainingPrincipal: amount,
      monthlyInterestRate: monthlyInterestRate,
      disbursedDate: disbursedDate,
      status: 'ACTIVE',
    );

    final list = _loans[mandalId] ?? [];
    list.add(loan);
    _loans[mandalId] = list;

    // Update member's active principal
    final memIdx = memberList.indexWhere((m) => m.id == memberId);
    if (memIdx != -1) {
      memberList[memIdx] = memberList[memIdx].copyWith(
        activeLoanPrincipal: memberList[memIdx].activeLoanPrincipal + amount,
      );
    }

    // Update mandal totalActiveLoans
    final mIdx = _mandals.indexWhere((m) => m.id == mandalId);
    if (mIdx != -1) {
      final cur = _mandals[mIdx];
      _mandals[mIdx] = cur.copyWith(
        totalActiveLoans: cur.totalActiveLoans + amount,
      );
    }

    return loan;
  }

  @override
  Future<LoanModel> repayLoan({
    required String mandalId,
    required String loanId,
    required double principalRepaid,
    required double interestRepaid,
    required String paymentMode,
  }) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final list = _loans[mandalId] ?? [];
    final idx = list.indexWhere((l) => l.id == loanId);
    if (idx == -1) throw Exception('Loan not found');

    final curLoan = list[idx];
    final newPrincipal = max(0.0, curLoan.remainingPrincipal - principalRepaid);
    final updated = curLoan.copyWith(
      remainingPrincipal: newPrincipal,
      totalInterestPaid: curLoan.totalInterestPaid + interestRepaid,
      status: newPrincipal <= 0 ? 'PAID_OFF' : 'ACTIVE',
    );
    list[idx] = updated;

    // Also reduce mandal totalActiveLoans
    final mIdx = _mandals.indexWhere((m) => m.id == mandalId);
    if (mIdx != -1) {
      final curMandal = _mandals[mIdx];
      _mandals[mIdx] = curMandal.copyWith(
        totalActiveLoans: max(0.0, curMandal.totalActiveLoans - principalRepaid),
        totalInterestEarned: curMandal.totalInterestEarned + interestRepaid,
      );
    }

    return updated;
  }

  @override
  Future<MemberDuesModel> getMyDues(String mandalId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final mandal = _mandals.firstWhere((m) => m.id == mandalId);
    final members = _members[mandalId] ?? [];
    final currentMember = members.firstWhere(
      (m) => m.userId == _currentUser?.id,
      orElse: () => members.isNotEmpty ? members.first : const MemberModel(
        id: 'fallback',
        mandalId: 'mandal-1',
        userId: 'user-denis',
        name: 'Denis Patel',
        phoneNumber: '+91 98765 43210',
        unitsCount: 5,
        role: 'ADMIN',
      ),
    );

    final cycle = await getCurrentCycle(mandalId);
    final userLoans = (_loans[mandalId] ?? [])
        .where((l) => l.memberId == currentMember.id && l.status == 'ACTIVE')
        .toList();

    double totalInterestDue = 0.0;
    for (final loan in userLoans) {
      totalInterestDue += loan.currentMonthlyInterest;
    }

    final contributionDue = currentMember.unitsCount * mandal.baseUnitAmount * cycle.multiplier;
    final totalDue = contributionDue + totalInterestDue;

    return MemberDuesModel(
      memberId: currentMember.id,
      memberName: currentMember.name,
      unitsCount: currentMember.unitsCount,
      baseAmount: mandal.baseUnitAmount,
      multiplier: cycle.multiplier,
      contributionDue: contributionDue,
      activeLoans: userLoans,
      totalLoanInterestDue: totalInterestDue,
      totalDueThisMonth: totalDue,
      nextMeetingDate: cycle.meetingDate,
      meetingNotice: cycle.notes,
      isDoubleMonth: cycle.isDoubleMonth,
    );
  }

  @override
  Future<SettlementModel> getSettlementPreview(String mandalId) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final mandal = _mandals.firstWhere((m) => m.id == mandalId);
    final members = _members[mandalId] ?? [];

    int totalActiveUnits = 0;
    for (final m in members) {
      totalActiveUnits += m.unitsCount;
    }
    if (totalActiveUnits == 0) totalActiveUnits = 1;

    final netPool = mandal.totalPoolCollected + mandal.totalInterestEarned;
    final dividendPerUnit = netPool / totalActiveUnits;

    final payouts = members.map((m) {
      final grossShare = dividendPerUnit * m.unitsCount;
      final unpaidLoan = m.activeLoanPrincipal;
      final net = grossShare - unpaidLoan;
      return MemberSettlementPayout(
        memberId: m.id,
        memberName: m.name,
        unitsCount: m.unitsCount,
        totalCapitalContributed: m.totalContributed,
        grossDividendShare: grossShare,
        unpaidLoanPrincipal: unpaidLoan,
        netPayout: net,
      );
    }).toList();

    return SettlementModel(
      mandalId: mandalId,
      mandalName: mandal.name,
      totalContributionsCollected: mandal.totalPoolCollected,
      totalInterestEarned: mandal.totalInterestEarned,
      totalExpenses: 2500.0,
      netPoolBalance: netPool - 2500.0,
      totalActiveUnits: totalActiveUnits,
      dividendPerUnit: dividendPerUnit,
      payouts: payouts,
    );
  }
}
