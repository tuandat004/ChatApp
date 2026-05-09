import 'dart:io';
import '../services/storage_service.dart';

/// Storage repository — thin wrapper that owns upload business rules.
class StorageRepository {
  final StorageService _storageService;

  StorageRepository({required StorageService storageService})
      : _storageService = storageService;

  Future<String> uploadAvatar({required File file, required String uid}) =>
      _storageService.uploadAvatar(file: file, uid: uid);

  Future<String> uploadChatImage({
    required File file,
    required String conversationId,
  }) =>
      _storageService.uploadChatImage(
          file: file, conversationId: conversationId);

  Future<void> deleteFile(String url) => _storageService.deleteFile(url);
}
