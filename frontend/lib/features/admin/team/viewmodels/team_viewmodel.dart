import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../models/iam_models.dart';
import '../repositories/iam_repository.dart';

final iamCatalogProvider = FutureProvider.autoDispose<PermissionCatalog>((ref) {
  ref.keepAlive();
  return ref.read(iamRepositoryProvider).fetchCatalog();
});

String _pendingId() => 'pending-${DateTime.now().microsecondsSinceEpoch}';

class TeamRolesNotifier extends AutoDisposeAsyncNotifier<List<TeamRole>> {
  IamRepository get _repository => ref.read(iamRepositoryProvider);

  @override
  Future<List<TeamRole>> build() {
    ref.keepAlive();
    return _repository.fetchRoles();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => _repository.fetchRoles(forceRefresh: true),
    );
  }

  List<TeamRole> get _roles => state.valueOrNull ?? const [];

  Future<TeamRole> create(Map<String, dynamic> payload) async {
    final previous = _roles;
    final pending = TeamRole(
      id: _pendingId(),
      name: payload['name'] as String,
      description: (payload['description'] as String?) ?? '',
      permissions: List<String>.from(payload['permissions'] as List),
      isActive: (payload['isActive'] as bool?) ?? true,
      isSystem: false,
      isPreset: false,
      memberCount: 0,
      updatedAt: DateTime.now().toIso8601String(),
    );
    state = AsyncData([...previous, pending]);
    try {
      final created = await _repository.createRole(payload);
      state = AsyncData([
        for (final role in _roles) role.id == pending.id ? created : role,
      ]);
      return created;
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    }
  }

  Future<TeamRole> duplicate(TeamRole source) async {
    final previous = _roles;
    final pending = source.copyWith(
      id: _pendingId(),
      name: '${source.name} (copy)',
      isPreset: false,
      memberCount: 0,
    );
    state = AsyncData([...previous, pending]);
    try {
      final created = await _repository.duplicateRole(source.id);
      state = AsyncData([
        for (final role in _roles) role.id == pending.id ? created : role,
      ]);
      return created;
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    }
  }

  Future<TeamRole> save(TeamRole role, Map<String, dynamic> payload) async {
    final previous = _roles;
    final optimistic = role.copyWith(
      name: payload['name'] as String?,
      description: payload['description'] as String?,
      permissions: payload['permissions'] == null
          ? null
          : List<String>.from(payload['permissions'] as List),
      isActive: payload['isActive'] as bool?,
    );
    state = AsyncData([
      for (final item in previous) item.id == role.id ? optimistic : item,
    ]);
    try {
      final saved = await _repository.updateRole(role.id, payload);
      state = AsyncData([
        for (final item in _roles) item.id == role.id ? saved : item,
      ]);
      _refreshMembers();
      return saved;
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> delete(
    TeamRole role, {
    String? reassignToRoleId,
    bool removeFromMembers = false,
  }) async {
    final previous = _roles;
    state = AsyncData([
      for (final item in previous)
        if (item.id != role.id)
          item.id == reassignToRoleId
              ? item.copyWith(memberCount: item.memberCount + role.memberCount)
              : item,
    ]);
    try {
      await _repository.deleteRole(
        role.id,
        reassignToRoleId: reassignToRoleId,
        removeFromMembers: removeFromMembers,
      );
      _refreshMembers();
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    }
  }

  void _refreshMembers() {
    if (ref.exists(teamMembersProvider)) {
      ref.read(teamMembersProvider.notifier).refresh(silent: true);
    }
  }
}

final teamRolesProvider =
    AsyncNotifierProvider.autoDispose<TeamRolesNotifier, List<TeamRole>>(
      TeamRolesNotifier.new,
    );

class TeamMembersState extends Equatable {
  const TeamMembersState({
    this.items = const [],
    this.isLoading = true,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.nextCursor,
    this.errorMessage,
    this.loadMoreError = false,
    this.search = '',
    this.status,
    this.roleId,
  });

  final List<TeamMember> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? nextCursor;
  final String? errorMessage;
  final bool loadMoreError;
  final String search;
  final String? status;
  final String? roleId;

  bool get hasFilters => search.isNotEmpty || status != null || roleId != null;

  TeamMembersState copyWith({
    List<TeamMember>? items,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? nextCursor,
    bool clearCursor = false,
    String? errorMessage,
    bool clearError = false,
    bool? loadMoreError,
    String? search,
    String? status,
    bool clearStatus = false,
    String? roleId,
    bool clearRole = false,
  }) {
    return TeamMembersState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      loadMoreError: loadMoreError ?? this.loadMoreError,
      search: search ?? this.search,
      status: clearStatus ? null : (status ?? this.status),
      roleId: clearRole ? null : (roleId ?? this.roleId),
    );
  }

  @override
  List<Object?> get props => [
    items,
    isLoading,
    isLoadingMore,
    hasMore,
    nextCursor,
    errorMessage,
    loadMoreError,
    search,
    status,
    roleId,
  ];
}

class TeamMembersNotifier extends AutoDisposeNotifier<TeamMembersState> {
  CancelToken? _cancelToken;
  int _generation = 0;

  IamRepository get _repository => ref.read(iamRepositoryProvider);

  @override
  TeamMembersState build() {
    ref.keepAlive();
    ref.onDispose(() => _cancelToken?.cancel());
    Future.microtask(refresh);
    return const TeamMembersState();
  }

  Future<void> refresh({bool silent = false}) async {
    _cancelToken?.cancel();
    final token = _cancelToken = CancelToken();
    final gen = ++_generation;
    state = state.copyWith(
      isLoading: !silent && state.items.isEmpty,
      isLoadingMore: false,
      clearError: true,
      loadMoreError: false,
    );
    try {
      final page = await _repository.fetchMembers(
        search: state.search,
        status: state.status,
        roleId: state.roleId,
        cancelToken: token,
        forceRefresh: !silent && state.items.isNotEmpty,
      );
      if (gen != _generation) return;
      state = state.copyWith(
        items: page.items,
        isLoading: false,
        hasMore: page.hasMore,
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
      );
    } catch (error) {
      if (gen != _generation || _isCancelled(error)) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: AppException.describe(error),
      );
    }
  }

  Future<void> loadMore() async {
    final cursor = state.nextCursor;
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    if (cursor == null) return;
    final gen = _generation;
    state = state.copyWith(isLoadingMore: true, loadMoreError: false);
    try {
      final page = await _repository.fetchMembers(
        search: state.search,
        status: state.status,
        roleId: state.roleId,
        cursor: cursor,
        cancelToken: _cancelToken,
      );
      if (gen != _generation) return;
      final known = {for (final member in state.items) member.uid};
      state = state.copyWith(
        items: [
          ...state.items,
          for (final member in page.items)
            if (!known.contains(member.uid)) member,
        ],
        isLoadingMore: false,
        hasMore: page.hasMore,
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
      );
    } catch (error) {
      if (gen != _generation || _isCancelled(error)) return;
      state = state.copyWith(isLoadingMore: false, loadMoreError: true);
    }
  }

  void setSearch(String value) {
    final search = value.trim();
    if (search == state.search) return;
    state = state.copyWith(search: search);
    refresh();
  }

  void setStatus(String? status) {
    if (status == state.status) return;
    state = status == null
        ? state.copyWith(clearStatus: true)
        : state.copyWith(status: status);
    refresh();
  }

  void setRole(String? roleId) {
    if (roleId == state.roleId) return;
    state = roleId == null
        ? state.copyWith(clearRole: true)
        : state.copyWith(roleId: roleId);
    refresh();
  }

  void _replace(String uid, TeamMember? member) {
    state = state.copyWith(
      items: [
        for (final item in state.items)
          if (item.uid != uid) item else ?member,
      ],
    );
  }

  Future<CreatedMember> create(
    Map<String, dynamic> payload, {
    required List<TeamRoleRef> roles,
  }) async {
    final previous = state.items;
    final pending = TeamMember(
      uid: _pendingId(),
      name: payload['name'] as String,
      email: (payload['email'] as String?) ?? '',
      username: (payload['username'] as String?) ?? '',
      loginEmail: '',
      mobileNumber: (payload['mobileNumber'] as String?) ?? '',
      jobTitle: (payload['jobTitle'] as String?) ?? '',
      roleIds: [for (final role in roles) role.id],
      roles: roles,
      isSuperAdmin: roles.any((role) => role.id == superAdminRoleId),
      isActive: true,
      mustChangePassword: true,
      lastLoginAt: null,
      createdAt: DateTime.now().toIso8601String(),
    );
    state = state.copyWith(items: [pending, ...previous]);
    try {
      final created = await _repository.createMember(payload);
      _replace(pending.uid, created.member);
      _refreshRoles();
      return created;
    } catch (_) {
      state = state.copyWith(items: previous);
      rethrow;
    }
  }

  Future<void> save(
    TeamMember member,
    Map<String, dynamic> payload, {
    List<TeamRoleRef>? roles,
  }) async {
    final previous = state.items;
    _replace(
      member.uid,
      member.copyWith(
        name: payload['name'] as String?,
        email: payload['email'] as String?,
        username: payload['username'] as String?,
        mobileNumber: payload['mobileNumber'] as String?,
        jobTitle: payload['jobTitle'] as String?,
        roleIds: roles == null ? null : [for (final role in roles) role.id],
        roles: roles,
      ),
    );
    try {
      final saved = await _repository.updateMember(member.uid, payload);
      _replace(member.uid, saved);
      if (roles != null) _refreshRoles();
    } catch (_) {
      state = state.copyWith(items: previous);
      rethrow;
    }
  }

  Future<void> setActive(TeamMember member, bool isActive) async {
    final previous = state.items;
    _replace(member.uid, member.copyWith(isActive: isActive));
    try {
      final saved = await _repository.updateMember(member.uid, {
        'accountStatus': isActive ? 'ACTIVE' : 'SUSPENDED',
      });
      _replace(member.uid, saved);
    } catch (_) {
      state = state.copyWith(items: previous);
      rethrow;
    }
  }

  Future<void> delete(TeamMember member) async {
    final previous = state.items;
    _replace(member.uid, null);
    try {
      await _repository.deleteMember(member.uid);
      _refreshRoles();
    } catch (_) {
      state = state.copyWith(items: previous);
      rethrow;
    }
  }

  Future<IssuedCredentials> resetPassword(TeamMember member) =>
      _repository.resetPassword(member.uid);

  Future<void> revokeSessions(TeamMember member) =>
      _repository.revokeSessions(member.uid);

  void _refreshRoles() {
    if (ref.exists(teamRolesProvider)) {
      ref.read(teamRolesProvider.notifier).refresh();
    }
  }

  bool _isCancelled(Object error) =>
      (error is AppException && error.errorCode == 'CANCELLED') ||
      (error is DioException && error.type == DioExceptionType.cancel);
}

final teamMembersProvider =
    NotifierProvider.autoDispose<TeamMembersNotifier, TeamMembersState>(
      TeamMembersNotifier.new,
    );
