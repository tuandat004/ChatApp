import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_image_compress/flutter_image_compress.dart';
import '../core/constants/app_constants.dart';

/// Handles file uploads to Cloudinary (Replaces Firebase Storage).
///
/// WHY Cloudinary?
/// → Firebase Storage requires a Blaze plan (credit card) for some features.
/// → Cloudinary provides a generous free tier (25GB) with no CC required.
/// → It supports unsigned uploads via REST API, making it easy to integrate.
class StorageService {
  // Đã cập nhật Cloud Name của bạn. Vui lòng tạo Upload Preset (Unsigned) và điền vào đây:
  static const String cloudName = 'dlkkvmvkyn';
  static const String uploadPreset = 'ChatApp'; // Đổi cái này thành tên preset bạn vừa tạo

  final String _uploadUrl = 'https://api.cloudinary.com/v1_1/$cloudName/image/upload';

  StorageService();

  // ─── Avatar Upload ────────────────────────────────────────────

  /// Compresses [file] then uploads to Cloudinary.
  /// Returns the public download URL.
  Future<String> uploadAvatar({
    required File file,
    required String uid,
  }) async {
    final compressed = await _compressImage(
      file: file,
      maxKb: AppConstants.avatarMaxSizeKb,
    );
    
    return _uploadToCloudinary(compressed, folder: 'avatars');
  }

  // ─── Chat Image Upload ────────────────────────────────────────

  /// Uploads a chat image to Cloudinary. Returns the download URL.
  Future<String> uploadChatImage({
    required File file,
    required String conversationId,
  }) async {
    final compressed = await _compressImage(
      file: file,
      maxKb: AppConstants.chatImageMaxSizeKb,
    );
    
    return _uploadToCloudinary(compressed, folder: 'chat_images/$conversationId');
  }

  // ─── Delete ───────────────────────────────────────────────────

  Future<void> deleteFile(String downloadUrl) async {
    // Unsigned uploads cannot be deleted via the client-side REST API for security.
    // In a real production app, you would call your backend, which uses the 
    // Cloudinary SDK with your API Secret to delete the file.
    // For this free alternative, we leave the file or let Cloudinary auto-purge.
  }

  // ─── Private Helpers ─────────────────────────────────────────

  Future<String> _uploadToCloudinary(File file, {required String folder}) async {
    if (cloudName == 'YOUR_CLOUD_NAME') {
      throw Exception('Cloudinary not configured. Please add your cloudName and uploadPreset in storage_service.dart');
    }

    final request = http.MultipartRequest('POST', Uri.parse(_uploadUrl))
      ..fields['upload_preset'] = uploadPreset
      ..fields['folder'] = folder
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();

    if (response.statusCode == 200) {
      final responseData = await response.stream.bytesToString();
      final jsonMap = jsonDecode(responseData);
      // 'secure_url' is the https link to the uploaded image
      return jsonMap['secure_url'] as String;
    } else {
      final errorData = await response.stream.bytesToString();
      throw Exception('Failed to upload image to Cloudinary: ${response.statusCode} - $errorData');
    }
  }

  Future<File> _compressImage({
    required File file,
    required int maxKb,
  }) async {
    final targetPath =
        '${file.parent.path}/${DateTime.now().millisecondsSinceEpoch}_compressed.jpg';

    final result = await FlutterImageCompress.compressAndGetFile(
      file.absolute.path,
      targetPath,
      quality: AppConstants.imageQuality,
      minWidth: 1080,
      minHeight: 1080,
    );
    // Fall back to original if compression failed
    return result != null ? File(result.path) : file;
  }
}
