import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../services/api/api_client.dart';
import '../../shared/models/domain_models.dart';

class AuthSessionProfile {
  const AuthSessionProfile({required this.user, this.shop});

  final AppUser user;
  final ShopModel? shop;
}

class AuthRepository {
  AuthRepository(this._apiClient);

  final ApiClient _apiClient;
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  User? get currentFirebaseUser => _firebaseAuth.currentUser;

  Future<User?> restoreFirebaseUser() => _firebaseAuth.authStateChanges().first;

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
    try {
      final resolvedEmail = resolveLoginEmail(
        identifier,
        adminPortal: adminPortal,
      );
      await _firebaseAuth.signInWithEmailAndPassword(
        email: resolvedEmail,
        password: password,
      );
      return await fetchProfile();
    } on FirebaseAuthException catch (e) {
      throw AppException(
        message: _mapFirebaseAuthError(e.code),
        errorCode: e.code,
      );
    }
  }

  static String resolveLoginEmail(
    String identifier, {
    bool adminPortal = false,
  }) {
    final value = identifier.trim().toLowerCase();
    if (value.contains('@')) return value;
    final domain = adminPortal
        ? AppConstants.adminLoginDomain
        : AppConstants.staffLoginDomain;
    return '$value@$domain';
  }

  Future<AuthSessionProfile> registerOwner({
    required String name,
    required String email,
    required String mobileNumber,
    required String password,
  }) async {
    User? createdUser;
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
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
