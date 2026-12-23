import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../services/api/api_client.dart';
import '../../../services/cache/app_cache_service.dart';
import '../../../services/session/session_service.dart';
import '../../../services/session/view_session_service.dart';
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
  bool _switchingViewSession = false;

  @override
  AuthState build() {
    ref.listen<ViewSessionCredentials?>(viewSessionProvider, (previous, next) {
      if (previous != null && next == null && !_switchingViewSession) {
        _onViewSessionEnded();
      }
    });
    Future.microtask(_restoreSession);
    return const AuthState();
  }

  Future<void> _onViewSessionEnded() async {
    await refreshProfile();
    state = state.copyWith(noticeMessage: 'The shop view session has ended.');
  }

  Future<String?> enterViewSession(String shopId) async {
    final repo = ref.read(authRepositoryProvider);
    final sessions = ref.read(viewSessionProvider.notifier);
    _switchingViewSession = true;
    try {
      final grant = await repo.startShopViewSession(shopId);
      sessions.start(
        ViewSessionCredentials(
          token: grant.token,
          shopId: grant.shopId,
          expiresAt: grant.expiresAt,
        ),
      );
      final profile = await repo.fetchProfile();
      if (!profile.user.isViewSession) {
        sessions.clear();
        await refreshProfile();
        return 'The shop account could not be opened. Please try again.';
      }
      state = state.copyWith(user: profile.user, shop: profile.shop);
      return null;
    } on AppException catch (e) {
      sessions.clear();
      return e.message;
    } catch (e) {
      sessions.clear();
      return AppException.describe(e);
    } finally {
      _switchingViewSession = false;
    }
  }

  Future<void> exitViewSession({bool notifyServer = true}) async {
    if (ref.read(viewSessionProvider) == null) return;
    _switchingViewSession = true;
    try {
      if (notifyServer) {
        try {
          await ref.read(authRepositoryProvider).endShopViewSession();
        } catch (_) {}
      }
      ref.read(viewSessionProvider.notifier).clear();
      ref.read(appCacheServiceProvider).clearAll();
      await refreshProfile();
    } finally {
      _switchingViewSession = false;
    }
  }

  Future<void> _restoreSession() async {
    final session = ref.read(sessionServiceProvider);
    final repo = ref.read(authRepositoryProvider);
    ref.read(apiClientProvider).warmUp();
    final notice = await session.consumePendingNotice();
    User? firebaseUser;
    try {
      firebaseUser = await repo.restoreFirebaseUser();
    } catch (_) {
      firebaseUser = null;
    }

    if (firebaseUser == null) {
      state = AuthState(isInitializing: false, noticeMessage: notice);
      return;
    }

    try {
      final profile = await repo.fetchProfile();
      state = AuthState(
        isInitializing: false,
        user: profile.user,
        shop: profile.shop,
      );
    } on AppException catch (e) {
      state = AuthState(
        isInitializing: false,
        noticeMessage: notice ?? (e.isUnauthorized ? e.message : null),
      );
    } catch (_) {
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

  void clearMessages({bool keepNotice = false}) {
    if (state.errorMessage == null &&
        (keepNotice || state.noticeMessage == null)) {
      return;
    }
    state = state.copyWith(clearError: true, clearNotice: !keepNotice);
  }

  Future<bool> refreshProfile() async {
    try {
      final profile = await ref.read(authRepositoryProvider).fetchProfile();
      state = AuthState(
        isInitializing: false,
        user: profile.user,
        shop: profile.shop,
        noticeMessage: state.noticeMessage,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> completePasswordSetup({
    required String currentPassword,
    required String newPassword,
  }) async {
    final error = await changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    if (error != null) return error;
    final refreshed = await refreshProfile();
    if (!refreshed) {
      final user = state.user;
      if (user != null) {
        state = state.copyWith(user: user.copyWith(mustChangePassword: false));
      }
    }
    return null;
  }

  void setShop(ShopModel shop) {
    final currentUser = state.user;
    state = state.copyWith(
      shop: shop,
      user: currentUser?.copyWith(shopId: shop.id),
    );
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await ref
          .read(authRepositoryProvider)
          .changePassword(
            currentPassword: currentPassword,
            newPassword: newPassword,
          );
      return null;
    } on AppException catch (e) {
      if (e.errorCode == AuthRepository.reSignInRequiredCode) {
        await ref
            .read(sessionServiceProvider)
            .handleUnauthorized(reason: e.message);
      }
      return e.message;
    } catch (e) {
      return AppException.describe(e);
    }
  }

  Future<void> logout() async {
    await ref.read(sessionServiceProvider).logout();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
