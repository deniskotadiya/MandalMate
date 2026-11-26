import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/repository_provider.dart';

class AuthState {
  final bool isLoading;
  final UserModel? user;
  final String? phoneNumber;
  final String? error;

  const AuthState({
    this.isLoading = false,
    this.user,
    this.phoneNumber,
    this.error,
  });

  AuthState copyWith({
    bool? isLoading,
    UserModel? user,
    String? phoneNumber,
    String? error,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this.ref) : super(const AuthState()) {
    _checkCurrentUser();
  }

  final Ref ref;

  Future<void> _checkCurrentUser() async {
    final repo = ref.read(mandalRepositoryProvider);
    final user = await repo.getCurrentUser();
    if (user != null) {
      state = state.copyWith(user: user);
    }
  }

  Future<bool> sendOtp(String phoneNumber) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = ref.read(mandalRepositoryProvider);
      final user = await repo.requestOtp(phoneNumber);
      state = state.copyWith(isLoading: false, phoneNumber: phoneNumber, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> verifyOtp(String otp) async {
    final phone = state.phoneNumber ?? '+91 98765 43210';
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = ref.read(mandalRepositoryProvider);
      final user = await repo.verifyOtp(phone, otp);
      state = state.copyWith(isLoading: false, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> checkPhoneNumberAvailable(String fullPhoneNumber) async {
    final repo = ref.read(mandalRepositoryProvider);
    final isRegistered = await repo.checkPhoneNumberRegistered(fullPhoneNumber);
    return !isRegistered;
  }

  Future<bool> sendChangePhoneOtp(String newPhoneNumber) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = ref.read(mandalRepositoryProvider);
      await repo.requestChangePhoneOtp(newPhoneNumber);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> verifyAndChangePhoneNumber(String newPhoneNumber, String otp) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = ref.read(mandalRepositoryProvider);
      final updatedUser = await repo.verifyAndChangePhoneNumber(newPhoneNumber, otp);
      state = state.copyWith(isLoading: false, user: updatedUser);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  void signOut() {
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});
