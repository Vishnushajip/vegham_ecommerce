import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../api/api_client.dart';

class PickedImageData {
  const PickedImageData({
    required this.bytes,
    required this.name,
  });

  final Uint8List bytes;
  final String name;
}

class ImageUploadService {
  ImageUploadService(this._apiClient);

  final ApiClient _apiClient;
  final ImagePicker _picker = ImagePicker();

  Future<PickedImageData?> pickImage({ImageSource source = ImageSource.gallery}) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 80,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.length > AppConfig.maxUploadBytes) {
      throw const AppException(
        message: 'Image exceeds maximum allowed size of 5 MB.',
        errorCode: 'FILE_TOO_LARGE',
      );
    }
    return PickedImageData(bytes: bytes, name: file.name);
  }

  Future<String> uploadImage({
    required String folder,
    required Uint8List bytes,
  }) async {
    final base64Data = base64Encode(bytes);
    final res = await _apiClient.post(
      '/uploads/image',
      data: {
        'folder': folder,
        'base64Data': base64Data,
      },
    );
    final data = res['data'] as Map<String, dynamic>;
    return data['path'] as String;
  }
}

final imageUploadServiceProvider = Provider<ImageUploadService>(
  (ref) => ImageUploadService(ref.read(apiClientProvider)),
);
