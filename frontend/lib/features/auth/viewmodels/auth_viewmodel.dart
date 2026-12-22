import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../services/session/session_service.dart';
import '../../shared/models/domain_models.dart';
import '../repositories/auth_repository.dart';

class AuthState extends Equatable {
  const AuthState({
    this.isInitializing = true,
    this.isSubmitting = false,
    this.user,
    this.shop,
    this.errorMessage,
    this.noticeMessage,
  });

  final bool isInitializing;
  final bool isSubmitting;
  final AppUser? user;
  final ShopModel? shop;
  final String? errorMessage;
  final String? noticeMessage;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    bool? isInitializing,
    bool? isSubmitting,
    AppUser? user,
    ShopModel? shop,
    bool clearUser = false,
    bool clearShop = false,
    String? errorMessage,
    bool clearError = false,
    String? noticeMessage,
    bool clearNotice = false,
  }) {
    return AuthState(
      isInitializing: isInitializing ?? this.isInitializing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      user: clearUser ? null : (user ?? this.user),
      shop: clearShop ? null : (shop ?? this.shop),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      noticeMessage: clearNotice ? null : (noticeMessage ?? this.noticeMessage),
    );
  }

  @override
  List<Object?> get props => [
    isInitializing,
    isSubmitting,
    user,
    shop,
    errorMessage,
    noticeMessage,
  ];
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(_restoreSession);
    return const AuthState();
  }

  Future<void> _restoreSession() async {
    final minSplashDelay = Future<void>.delayed(
      const Duration(milliseconds: 900),
    );
    final session = ref.read(sessionServiceProvider);
    final notice = await session.consumePendingNotice();
    final repo = ref.read(authRepositoryProvider);

    if (repo.currentFirebaseUser == null) {
      await minSplashDelay;
      state = AuthState(isInitializing: false, noticeMessage: notice);
      return;
    }

    try {
      final profile = await repo.fetchProfile();
      await minSplashDelay;
      state = AuthState(
        isInitializing: false,
        user: profile.user,
        shop: profile.shop,
      );
    } on AppException catch (e) {
      await minSplashDelay;
      state = AuthState(
        isInitializing: false,
        noticeMessage: notice ?? (e.isUnauthorized ? e.message : null),
      );
    } catch (_) {
      await minSplashDelay;
      state = AuthState(isInitializing: false, noticeMessage: notice);
    }
  }

  Future<bool> login(
    String email,
    String password, {
    bool requireAdmin = false,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearNotice: true,
    );
    try {
      final profile = await ref
          .read(authRepositoryProvider)
          .signIn(
            identifier: email,
            password: password,
            adminPortal: requireAdmin,
          );
      if (requireAdmin && !profile.user.isAdmin) {
        await ref.read(sessionServiceProvider).logout();
        state = const AuthState(
          isInitializing: false,
          errorMessage: 'Administrator credentials are required for /admin.',
        );
        return false;
      }
      state = AuthState(
        isInitializing: false,
        user: profile.user,
        shop: profile.shop,
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> registerOwner({
    required String name,
    required String email,
    required String mobileNumber,
    required String password,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearNotice: true,
    );
    try {
      final profile = await ref
          .read(authRepositoryProvider)
          .registerOwner(
            name: name,
            email: email,
            mobileNumber: mobileNumber,
            password: password,
          );
      state = AuthState(
        isInitializing: false,
        user: profile.user,
        shop: profile.shop,
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    }
  }

  Future<void> refreshProfile() async {
    try {
      final profile = await ref.read(authRepositoryProvider).fetchProfile();
      state = state.copyWith(user: profile.user, shop: profile.shop);
    } catch (_) {}
  }

  void setShop(ShopModel shop) {
    final currentUser = state.user;
    state = state.copyWith(
      shop: shop,
      user: currentUser != null
          ? AppUser(
              uid: currentUser.uid,
              email: currentUser.email,
              name: currentUser.name,
              mobileNumber: currentUser.mobileNumber,
              role: currentUser.role,
              shopId: shop.id,
            )
          : null,
    );
  }

  Future<void> logout() async {
    await ref.read(sessionServiceProvider).logout();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
