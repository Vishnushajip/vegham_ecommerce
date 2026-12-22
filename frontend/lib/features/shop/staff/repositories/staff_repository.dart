import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/api/api_client.dart';

class StaffMemberModel {
  const StaffMemberModel({
    required this.uid,
    required this.username,
    required this.email,
    required this.name,
    required this.mobileNumber,
    required this.staffRole,
    required this.allowedPages,
    required this.shopId,
    required this.accountStatus,
    required this.createdAt,
    required this.updatedAt,
  });

  final String uid;
  final String username;
  final String email;
  final String name;
  final String mobileNumber;
  final String staffRole;
  final List<String> allowedPages;
  final String shopId;
  final String accountStatus;
  final String createdAt;
  final String updatedAt;

  bool get isActive => accountStatus == 'ACTIVE';

  factory StaffMemberModel.fromJson(Map<String, dynamic> json) {
    return StaffMemberModel(
      uid: (json['uid'] ?? '') as String,
      username: (json['username'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      mobileNumber: (json['mobileNumber'] ?? '') as String,
      staffRole: (json['staffRole'] ?? 'Staff') as String,
      allowedPages: (json['allowedPages'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      shopId: (json['shopId'] ?? '') as String,
      accountStatus: (json['accountStatus'] ?? 'ACTIVE') as String,
      createdAt: (json['createdAt'] ?? '') as String,
      updatedAt: (json['updatedAt'] ?? '') as String,
    );
  }
}

class CreatedStaffResult {
  const CreatedStaffResult({required this.staff, this.generatedPassword});

  final StaffMemberModel staff;
  final String? generatedPassword;
}

class StaffRepository {
  StaffRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<StaffMemberModel>> fetchStaff() async {
    final res = await _apiClient.get('/staff');
    final raw = (res['data'] as List<dynamic>? ?? []);
    return raw
        .map((e) => StaffMemberModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CreatedStaffResult> createStaff(Map<String, dynamic> payload) async {
    final res = await _apiClient.post('/staff', data: payload);
    final data = res['data'] as Map<String, dynamic>;
    return CreatedStaffResult(
      staff: StaffMemberModel.fromJson(data['staff'] as Map<String, dynamic>),
      generatedPassword: data['generatedPassword'] as String?,
    );
  }

  Future<StaffMemberModel> updateStaff(
    String uid,
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.patch('/staff/$uid', data: payload);
    return StaffMemberModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<String> resetPassword(String uid) async {
    final res = await _apiClient.post('/staff/$uid/reset-password');
    final data = res['data'] as Map<String, dynamic>;
    return data['generatedPassword'] as String;
  }

  Future<void> deleteStaff(String uid) async {
    await _apiClient.delete('/staff/$uid');
  }
}

final staffRepositoryProvider = Provider<StaffRepository>(
  (ref) => StaffRepository(ref.read(apiClientProvider)),
);
