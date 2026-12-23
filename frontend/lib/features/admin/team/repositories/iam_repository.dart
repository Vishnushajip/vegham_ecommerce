import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/api/api_client.dart';
import '../../../../services/cache/app_cache_service.dart';
import '../models/iam_models.dart';

class IamRepository {
  IamRepository(this._apiClient, this._cache);

  final ApiClient _apiClient;
  final AppCacheService _cache;

  static const _catalogCacheKey = 'iam:catalog';
  static const _rolesCacheKey = 'iam:roles';
  static const _membersPrefix = 'iam:members:';

  Map<String, dynamic> _data(Map<String, dynamic> res) =>
      res['data'] as Map<String, dynamic>;

  Future<PermissionCatalog> fetchCatalog({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = _cache.get<PermissionCatalog>(_catalogCacheKey);
      if (cached != null) return cached;
    }
    final res = await _apiClient.get('/iam/catalog');
    final catalog = PermissionCatalog.fromJson(_data(res));
    _cache.set(_catalogCacheKey, catalog, const Duration(minutes: 15));
    return catalog;
  }

  Future<List<TeamRole>> fetchRoles({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = _cache.get<List<TeamRole>>(_rolesCacheKey);
      if (cached != null) return cached;
    }
    final res = await _apiClient.get(
      '/iam/roles',
      queryParameters: {'status': 'all'},
    );
    final roles = [
      for (final role in (res['data'] as List<dynamic>? ?? const []))
        TeamRole.fromJson(role as Map<String, dynamic>),
    ];
    _cache.set(_rolesCacheKey, roles, const Duration(minutes: 2));
    return roles;
  }

  Future<TeamRole> createRole(Map<String, dynamic> payload) async {
    final res = await _apiClient.post('/iam/roles', data: payload);
    _cache.invalidate(_rolesCacheKey);
    return TeamRole.fromJson(_data(res));
  }

  Future<TeamRole> updateRole(String id, Map<String, dynamic> payload) async {
    final res = await _apiClient.patch('/iam/roles/$id', data: payload);
    _cache.invalidate(_rolesCacheKey);
    _cache.invalidatePrefix(_membersPrefix);
    return TeamRole.fromJson(_data(res));
  }

  Future<TeamRole> duplicateRole(String id, {String? name}) async {
    final res = await _apiClient.post(
      '/iam/roles/$id/duplicate',
      data: {if (name != null && name.isNotEmpty) 'name': name},
    );
    _cache.invalidate(_rolesCacheKey);
    return TeamRole.fromJson(_data(res));
  }

  Future<void> deleteRole(
    String id, {
    String? reassignToRoleId,
    bool removeFromMembers = false,
  }) async {
    await _apiClient.post(
      '/iam/roles/$id/delete',
      data: {
        'reassignToRoleId': ?reassignToRoleId,
        if (removeFromMembers) 'removeFromMembers': true,
      },
    );
    _cache.invalidate(_rolesCacheKey);
    _cache.invalidatePrefix(_membersPrefix);
  }

  Future<PaginatedPayload<TeamMember>> fetchMembers({
    String? search,
    String? status,
    String? roleId,
    String? cursor,
    int limit = 24,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  }) async {
    final cacheKey =
        '${_membersPrefix}default:$limit';
    final isDefaultFirstPage =
        (search == null || search.isEmpty) &&
        status == null &&
        roleId == null &&
        cursor == null;
    if (isDefaultFirstPage && !forceRefresh) {
      final cached = _cache.get<PaginatedPayload<TeamMember>>(cacheKey);
      if (cached != null) return cached;
    }
    final params = <String, dynamic>{'limit': limit};
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (status != null) params['status'] = status;
    if (roleId != null) params['roleId'] = roleId;
    if (cursor != null) params['cursor'] = cursor;
    final res = await _apiClient.get(
      '/iam/members',
      queryParameters: params,
      cancelToken: cancelToken,
    );
    final pagination = res['pagination'] as Map<String, dynamic>?;
    final payload = PaginatedPayload<TeamMember>(
      items: [
        for (final member in (res['data'] as List<dynamic>? ?? const []))
          TeamMember.fromJson(member as Map<String, dynamic>),
      ],
      nextCursor: pagination?['nextCursor'] as String?,
      hasMore: (pagination?['hasMore'] as bool?) ?? false,
    );
    if (isDefaultFirstPage) {
      _cache.set(cacheKey, payload, const Duration(seconds: 30));
    }
    return payload;
  }

  Future<CreatedMember> createMember(Map<String, dynamic> payload) async {
    final res = await _apiClient.post('/iam/members', data: payload);
    _cache.invalidate(_rolesCacheKey);
    _cache.invalidatePrefix(_membersPrefix);
    final data = _data(res);
    return CreatedMember(
      member: TeamMember.fromJson(data['member'] as Map<String, dynamic>),
      credentials: IssuedCredentials.fromJson(
        data['credentials'] as Map<String, dynamic>,
      ),
    );
  }

  Future<TeamMember> updateMember(
    String uid,
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.patch('/iam/members/$uid', data: payload);
    _cache.invalidate(_rolesCacheKey);
    _cache.invalidatePrefix(_membersPrefix);
    return TeamMember.fromJson(_data(res));
  }

  Future<IssuedCredentials> resetPassword(String uid) async {
    final res = await _apiClient.post('/iam/members/$uid/reset-password');
    return IssuedCredentials.fromJson(_data(res));
  }

  Future<void> revokeSessions(String uid) async {
    await _apiClient.post('/iam/members/$uid/revoke-sessions');
  }

  Future<void> deleteMember(String uid) async {
    await _apiClient.delete('/iam/members/$uid');
    _cache.invalidate(_rolesCacheKey);
    _cache.invalidatePrefix(_membersPrefix);
  }
}

final iamRepositoryProvider = Provider<IamRepository>(
  (ref) => IamRepository(
    ref.read(apiClientProvider),
    ref.read(appCacheServiceProvider),
  ),
);
