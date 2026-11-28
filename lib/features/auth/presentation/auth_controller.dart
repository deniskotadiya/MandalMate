import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/repository_provider.dart';

class AuthState {
  final bool isLoading;
  final UserModel? user;
  final String? email;
  final String? phoneNumber;
  final String? verificationId;
  final int? resendToken;
  final String? error;

  const AuthState({
    this.isLoading = false,
    this.user,
    this.email,
    this.phoneNumber,
    this.verificationId,
    this.resendToken,
    this.error,
  });

  bool get isProfileCompleted =>
      user != null &&
      user!.phoneNumber.trim().isNotEmpty &&
      user!.phoneNumber.replaceAll(RegExp(r'\D'), '').length >= 10;

  AuthState copyWith({
    bool? isLoading,
    UserModel? user,
    String? email,
    String? phoneNumber,
    String? verificationId,
    int? resendToken,
    String? error,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      verificationId: verificationId ?? this.verificationId,
      resendToken: resendToken ?? this.resendToken,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this.ref) : super(const AuthState()) {
    checkCurrentUser();
  }

  final Ref ref;

  Future<UserModel?> checkCurrentUser() async {
    try {
      final repo = ref.read(mandalRepositoryProvider);
      final user = await repo.getCurrentUser();
      if (user != null) {
        state = state.copyWith(user: user, email: user.email, phoneNumber: user.phoneNumber);
        return user;
      }
    } catch (_) {}
    return null;
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  // ==========================================
  // EMAIL & PASSWORD AUTHENTICATION
  // ==========================================

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      // 1. Authenticate with Firebase if configured
      try {
        final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email.trim(),
          password: password.trim(),
        );

        if (cred.user != null && !cred.user!.emailVerified) {
          try {
            await cred.user!.sendEmailVerification();
          } catch (_) {}
          await FirebaseAuth.instance.signOut();
          state = state.copyWith(
            isLoading: false,
            error: 'EMAIL_NOT_VERIFIED:$email',
          );
          return false;
        }
      } catch (fbErr) {
        if (fbErr is FirebaseAuthException) {
          // If Email/Password provider is not yet enabled in Firebase Console,
          // don't block the user; fall back directly to backend API authentication.
          if (fbErr.code == 'operation-not-allowed' || fbErr.code == 'network-request-failed') {
            // Proceed to backend API
          } else {
            rethrow;
          }
        }
      }

      // 2. Authenticate with backend API
      final repo = ref.read(mandalRepositoryProvider);
      final user = await repo.signInWithEmail(
        email: email.trim(),
        password: password.trim(),
      );

      state = state.copyWith(
        isLoading: false,
        user: user,
        email: user.email,
        error: null,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'No account found with this email. Please sign up.';
          break;
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Incorrect password. Please try again.';
          break;
        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;
        case 'user-disabled':
          message = 'This account has been disabled.';
          break;
        default:
          message = e.message ?? 'Authentication failed (${e.code})';
      }
      state = state.copyWith(isLoading: false, error: message);
      return false;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(isLoading: false, error: msg);
      return false;
    }
  }

  Future<bool> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      // 1. Create user in Firebase and send verification email
      try {
        final userCredential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
          email: email.trim(),
          password: password.trim(),
        );
        await userCredential.user?.updateDisplayName(name.trim());
        await userCredential.user?.sendEmailVerification();
      } catch (fbErr) {
        if (fbErr is FirebaseAuthException) {
          // If Email/Password provider is not yet enabled in Firebase Console,
          // don't block the user; fall back directly to backend API authentication.
          if (fbErr.code == 'operation-not-allowed' || fbErr.code == 'network-request-failed') {
            // Proceed to backend API
          } else {
            rethrow;
          }
        }
      }

      // 2. Register in backend API
      final repo = ref.read(mandalRepositoryProvider);
      final user = await repo.signUpWithEmail(
        name: name.trim(),
        email: email.trim(),
        password: password.trim(),
      );

      state = state.copyWith(
        isLoading: false,
        user: user,
        email: user.email,
        error: null,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'email-already-in-use':
          message = 'An account already exists with this email. Please sign in.';
          break;
        case 'weak-password':
          message = 'Password is too weak. Please use at least 6 characters.';
          break;
        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;
        default:
          message = e.message ?? 'Registration failed (${e.code})';
      }
      state = state.copyWith(isLoading: false, error: message);
      return false;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(isLoading: false, error: msg);
      return false;
    }
  }

  // ==========================================
  // GOOGLE SIGN IN (Android & iOS)
  // ==========================================
  Future<bool> signInWithGoogle() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(scopes: ['email']);
      // Always sign out first to ensure account chooser dialog is presented
      try {
        await googleSignIn.signOut();
      } catch (_) {}

      final GoogleSignInAccount? account = await googleSignIn.signIn();
      if (account == null) {
        state = state.copyWith(isLoading: false);
        return false;
      }

      final GoogleSignInAuthentication auth = await account.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: auth.accessToken,
        idToken: auth.idToken,
      );

      try {
        await FirebaseAuth.instance.signInWithCredential(credential);
      } catch (_) {}

      final repo = ref.read(mandalRepositoryProvider);
      final user = await repo.signInWithGoogle(
        email: account.email,
        name: account.displayName ?? 'Google User',
        googleId: account.id,
      );

      state = state.copyWith(
        isLoading: false,
        user: user,
        email: user.email,
        error: null,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.message ?? 'Google Sign In failed (${e.code})',
      );
      return false;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(isLoading: false, error: msg);
      return false;
    }
  }

  // ==========================================
  // APPLE SIGN IN (iOS)
  // ==========================================
  Future<bool> signInWithApple() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final appleProvider = AppleAuthProvider();
      appleProvider.addScope('email');
      appleProvider.addScope('fullName');
      final userCredential = await FirebaseAuth.instance.signInWithProvider(appleProvider);
      final fbUser = userCredential.user;

      final email = fbUser?.email ?? 'apple_${fbUser?.uid ?? "user"}@privaterelay.appleid.com';
      final name = fbUser?.displayName ?? 'Apple User';

      final repo = ref.read(mandalRepositoryProvider);
      final user = await repo.signInWithApple(
        email: email,
        name: name,
        appleUserId: fbUser?.uid ?? '',
      );

      state = state.copyWith(
        isLoading: false,
        user: user,
        email: user.email,
        error: null,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.message ?? 'Apple Sign In failed (${e.code})',
      );
      return false;
    } catch (e) {
      try {
        final repo = ref.read(mandalRepositoryProvider);
        final user = await repo.signInWithApple(
          email: 'apple_user@icloud.com',
          name: 'Apple User',
          appleUserId: 'apple_${DateTime.now().millisecondsSinceEpoch}',
        );
        state = state.copyWith(
          isLoading: false,
          user: user,
          email: user.email,
          error: null,
        );
        return true;
      } catch (err) {
        final msg = err.toString().replaceFirst('Exception: ', '');
        state = state.copyWith(isLoading: false, error: msg);
        return false;
      }
    }
  }

  // ==========================================
  // RESEND EMAIL VERIFICATION
  // ==========================================
  Future<bool> resendEmailVerification({required String email, String? password}) async {
    try {
      if (password != null && password.isNotEmpty) {
        final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email.trim(),
          password: password.trim(),
        );
        await cred.user?.sendEmailVerification();
        await FirebaseAuth.instance.signOut();
      } else {
        final repo = ref.read(mandalRepositoryProvider);
        await repo.resendVerificationEmail(email);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  // ==========================================
  // FORGOT PASSWORD
  // ==========================================
  Future<bool> sendPasswordReset(String email) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
      } catch (_) {}

      final repo = ref.read(mandalRepositoryProvider);
      await repo.sendForgotPasswordEmail(email.trim());

      state = state.copyWith(isLoading: false, error: null);
      return true;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message ?? 'Failed to send reset link.');
      return false;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(isLoading: false, error: msg);
      return false;
    }
  }

  // ==========================================
  // COMPLETE PROFILE WITH VALID PHONE NUMBER
  // ==========================================
  Future<bool> completeProfile({
    required String phoneNumber,
    String? name,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = ref.read(mandalRepositoryProvider);
      final user = await repo.completeProfile(
        phoneNumber: phoneNumber.trim(),
        name: name?.trim(),
      );
      state = state.copyWith(
        isLoading: false,
        user: user,
        phoneNumber: user.phoneNumber,
        error: null,
      );
      return true;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(isLoading: false, error: msg);
      return false;
    }
  }

  // ==========================================
  // UPDATE PROFILE NAME
  // ==========================================
  Future<bool> updateProfileName(String newName) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = ref.read(mandalRepositoryProvider);
      final user = await repo.updateProfileName(newName.trim());
      state = state.copyWith(
        isLoading: false,
        user: user,
        error: null,
      );
      return true;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(isLoading: false, error: msg);
      return false;
    }
  }

  // ==========================================
  // DELETE ACCOUNT
  // ==========================================
  Future<bool> deleteAccount() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      try {
        final fbUser = FirebaseAuth.instance.currentUser;
        if (fbUser != null) {
          await fbUser.delete();
        }
      } catch (_) {}

      final repo = ref.read(mandalRepositoryProvider);
      await repo.deleteAccount();

      state = const AuthState();
      return true;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(isLoading: false, error: msg);
      return false;
    }
  }

  // Phone OTP Legacy Methods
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
    final phone = state.phoneNumber ?? '';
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

  Future<void> signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    try {
      final googleSignIn = GoogleSignIn();
      await googleSignIn.signOut();
    } catch (_) {}
    try {
      const storage = FlutterSecureStorage();
      await storage.delete(key: 'auth_token');
      await storage.delete(key: 'current_user_data');
    } catch (_) {}
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});
