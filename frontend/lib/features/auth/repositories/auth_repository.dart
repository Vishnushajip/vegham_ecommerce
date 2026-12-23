import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/firebase_bootstrap.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../services/api/api_client.dart';
import '../../shared/models/domain_models.dart';

class AuthSessionProfile {
  const AuthSessionProfile({required this.user, this.shop});

  final AppUser user;
  final ShopModel? shop;
}

class ViewSessionGrant {
  const ViewSessionGrant({
    required this.token,
    required this.shopId,
    required this.expiresAt,
  });

  final String token;
  final String shopId;
  final DateTime expiresAt;

  factory ViewSessionGrant.fromJson(Map<String, dynamic> json) {
    return ViewSessionGrant(
      token: json['token'] as String,
      shopId: json['shopId'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String).toLocal(),
    );
  }
}

class AuthRepository {
  AuthRepository(this._apiClient);

  final ApiClient _apiClient;
  Future<User?> restoreFirebaseUser() async {
    final auth = await FirebaseBootstrap.auth();
    return auth.authStateChanges().first;
  }

  Future<AuthSessionProfile> fetchProfile() async {
    final res = await _apiClient.get('/auth/me');
    final data = res['data'] as Map<String, dynamic>;
    final user = AppUser.fromJson(data['user'] as Map<String, dynamic>);
    final shopJson = data['shop'] as Map<String, dynamic>?;
    return AuthSessionProfile(
      user: user,
      shop: shopJson != null ? ShopModel.fromJson(shopJson) : null,
    );
  }

  Future<AuthSessionProfile> signIn({
    required String identifier,
    required String password,
    bool adminPortal = false,
  }) async {
    final candidates = loginEmailCandidates(
      identifier,
      adminPortal: adminPortal,
    );
    final auth = await FirebaseBootstrap.auth();
    FirebaseAuthException? lastError;
    for (final email in candidates) {
      try {
        await auth.signInWithEmailAndPassword(email: email, password: password);
        return await fetchProfile();
      } on FirebaseAuthException catch (e) {
        lastError = e;
        if (!_rejectedCredentialCodes.contains(e.code)) break;
      }
    }
    final code = lastError?.code ?? 'invalid-credential';
    throw AppException(message: _mapFirebaseAuthError(code), errorCode: code);
  }

  Future<ViewSessionGrant> startShopViewSession(String shopId) async {
    final res = await _apiClient.post('/shops/$shopId/view-session');
    return ViewSessionGrant.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> endShopViewSession() async {
    await _apiClient.post('/shops/view-session/end');
  }

  static const String reSignInRequiredCode = 'RESIGN_IN_REQUIRED';

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final auth = await FirebaseBootstrap.auth();
    final user = auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw const AppException(
        message: 'Your session has ended. Please sign in again.',
        statusCode: 401,
        errorCode: 'NOT_SIGNED_IN',
      );
    }
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: currentPassword),
      );
    } on FirebaseAuthException catch (e) {
      throw AppException(
        message: _rejectedCredentialCodes.contains(e.code)
            ? 'Your current password is incorrect.'
            : _mapFirebaseAuthError(e.code),
        errorCode: e.code,
      );
    }
    await _apiClient.post(
      '/auth/change-password',
      data: {'newPassword': newPassword},
    );
    try {
      await auth.signInWithEmailAndPassword(
        email: email,
        password: newPassword,
      );
    } on FirebaseAuthException {
      throw const AppException(
        message:
            'Your password was changed. Sign in again with your new password.',
        errorCode: reSignInRequiredCode,
      );
    }
  }

  static const Set<String> _rejectedCredentialCodes = {
    'wrong-password',
    'invalid-credential',
    'invalid-login-credentials',
  };

  static String resolveLoginEmail(
    String identifier, {
    bool adminPortal = false,
  }) {
    return loginEmailCandidates(identifier, adminPortal: adminPortal).first;
  }

  static List<String> loginEmailCandidates(
    String identifier, {
    bool adminPortal = false,
  }) {
    final value = identifier.trim().toLowerCase();
    if (value.contains('@')) return [value];
    if (!adminPortal) return ['$value@${AppConstants.staffLoginDomain}'];
    return [
      '$value@${AppConstants.adminLoginDomain}',
      '$value@${AppConstants.staffLoginDomain}',
    ];
  }

  Future<AuthSessionProfile> registerOwner({
    required String name,
    required String email,
    required String mobileNumber,
    required String password,
  }) async {
    User? createdUser;
    try {
      final auth = await FirebaseBootstrap.auth();
      final credential = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      createdUser = credential.user;
      if (createdUser == null) {
        throw const AppException(message: 'Failed to create account.');
      }
      final token = await createdUser.getIdToken(true);
      await _apiClient.post(
        '/auth/register-owner',
        requiresAuth: false,
        headers: {'Authorization': 'Bearer $token'},
        data: {
          'name': name.trim(),
          'email': email.trim().toLowerCase(),
          'mobileNumber': mobileNumber.replaceAll(RegExp(r'[\s-]'), '').trim(),
        },
      );
      return await fetchProfile();
    } on FirebaseAuthException catch (e) {
      throw AppException(
        message: _mapFirebaseAuthError(e.code),
        errorCode: e.code,
      );
    } catch (_) {
      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  String _mapFirebaseAuthError(String code) {
    return switch (code) {
      'user-not-found' => 'No account found with this username or email.',
      'wrong-password' => 'Incorrect password. Please try again.',
      'invalid-credential' => 'Invalid username/email or password.',
      'email-already-in-use' => 'An account already exists with this email.',
      'weak-password' => 'Password is too weak. Use at least 6 characters.',
      'invalid-email' => 'Please enter a valid email address.',
      'user-disabled' => 'This account has been disabled.',
      'too-many-requests' => 'Too many attempts. Please wait and try again.',
      'network-request-failed' =>
        'Network error. Check your internet connection.',
      _ => 'Authentication failed. Please try again.',
    };
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.read(apiClientProvider)),
);
