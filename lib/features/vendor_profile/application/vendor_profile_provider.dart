import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/vendor_auth_provider.dart';
import '../data/vendor_profile_api.dart';
import '../domain/vendor_profile_models.dart';

/// Cliente REST del perfil del vendor.
final vendorProfileApiProvider = Provider<VendorProfileApi>((ref) {
  final api = VendorProfileApi();
  ref.onDispose(api.dispose);
  return api;
});

/// Ejecuta una petición autenticada y refresca el token una vez ante 401.
Future<T> _authorizedRequest<T>(
  Ref ref,
  Future<T> Function(String accessToken) request,
) async {
  final auth = ref.read(vendorAuthControllerProvider.notifier);
  final token = await auth.validAccessToken();
  if (token == null || token.isEmpty) {
    throw const VendorProfileException(VendorProfileErrorType.unauthorized);
  }

  try {
    return await request(token);
  } on VendorProfileException catch (error) {
    if (error.type != VendorProfileErrorType.unauthorized) rethrow;
    final refreshed = await auth.refresh();
    return request(refreshed.accessToken);
  }
}

/// Perfil completo del vendor autenticado (`GET /vendor/me`).
class VendorProfileController extends AsyncNotifier<VendorMeProfile?> {
  @override
  FutureOr<VendorMeProfile?> build() async {
    final session = ref.watch(vendorAuthControllerProvider).value;
    if (session == null) return null;

    return _authorizedRequest(
      ref,
      (token) => _api.getProfile(accessToken: token),
    );
  }

  VendorProfileApi get _api => ref.read(vendorProfileApiProvider);

  Future<VendorMeProfile> reload() async {
    final profile = await _authorizedRequest(
      ref,
      (token) => _api.getProfile(accessToken: token),
    );
    state = AsyncValue.data(profile);
    return profile;
  }

  Future<VendorMeProfile> updateProfile({
    String? contactFirstName,
    String? contactLastName,
    String? phone,
    String? businessName,
    String? taxId,
    String? avatarUrl,
  }) async {
    try {
      final profile = await _authorizedRequest(
        ref,
        (token) => _api.updateProfile(
          accessToken: token,
          contactFirstName: contactFirstName,
          contactLastName: contactLastName,
          phone: phone,
          businessName: businessName,
          taxId: taxId,
          avatarUrl: avatarUrl,
        ),
      );
      state = AsyncValue.data(profile);
      return profile;
    } catch (error, stack) {
      state = AsyncValue.error(error, stack);
      rethrow;
    }
  }

  Future<VendorMeProfile> changeAvatar(File file) async {
    final contentType = _contentTypeForFile(file, fallback: 'image/jpeg');
    if (!contentType.startsWith('image/')) {
      throw const VendorProfileException(VendorProfileErrorType.invalidFile);
    }

    try {
      final previousAvatarUrl = state.value?.avatarUrl ?? '';
      final upload = await _presignSingle(
        file: file,
        contentType: contentType,
        purpose: UploadPurpose.avatars,
      );
      await _api.uploadFile(
        upload: upload,
        file: file,
        contentType: contentType,
      );
      final profile = await updateProfile(avatarUrl: upload.publicUrl);

      final previousKey = _keyFromPublicUrl(previousAvatarUrl);
      if (previousKey != null && previousKey != upload.key) {
        unawaited(_deleteUploadsBestEffort([previousKey]));
      }
      return profile;
    } catch (error, stack) {
      state = AsyncValue.error(error, stack);
      rethrow;
    }
  }

  Future<VendorAttachment> addAttachment(File file) async {
    final contentType = _contentTypeForFile(
      file,
      fallback: 'application/octet-stream',
    );

    try {
      final upload = await _presignSingle(
        file: file,
        contentType: contentType,
        purpose: UploadPurpose.attachments,
      );
      await _api.uploadFile(
        upload: upload,
        file: file,
        contentType: contentType,
      );

      final attachment = await _authorizedRequest(
        ref,
        (token) => _api.addAttachment(
          accessToken: token,
          fileName: _fileName(file),
          key: upload.key,
          url: upload.publicUrl,
          contentType: contentType,
          size: file.lengthSync(),
        ),
      );

      final current = state.value;
      if (current != null) {
        state = AsyncValue.data(
          current.copyWith(attachments: [...current.attachments, attachment]),
        );
      } else {
        await reload();
      }
      return attachment;
    } catch (error, stack) {
      state = AsyncValue.error(error, stack);
      rethrow;
    }
  }

  Future<void> removeAttachment(String attachmentId) async {
    try {
      final attachments = await _authorizedRequest(
        ref,
        (token) => _api.removeAttachment(
          accessToken: token,
          attachmentId: attachmentId,
        ),
      );
      final current = state.value;
      if (current != null) {
        state = AsyncValue.data(current.copyWith(attachments: attachments));
      } else {
        await reload();
      }
    } catch (error, stack) {
      state = AsyncValue.error(error, stack);
      rethrow;
    }
  }

  Future<PresignedUpload> _presignSingle({
    required File file,
    required String contentType,
    required UploadPurpose purpose,
  }) async {
    final uploads = await _authorizedRequest(
      ref,
      (token) => _api.presignUploads(
        accessToken: token,
        purpose: purpose,
        files: [
          UploadFileRequest(
            filename: _fileName(file),
            contentType: contentType,
            size: file.lengthSync(),
          ),
        ],
      ),
    );
    if (uploads.isEmpty || uploads.first.uploadUrl.isEmpty) {
      throw const VendorProfileException(VendorProfileErrorType.unknown);
    }
    return uploads.first;
  }

  Future<void> _deleteUploadsBestEffort(List<String> keys) async {
    try {
      await _authorizedRequest(
        ref,
        (token) => _api.deleteUploads(accessToken: token, keys: keys),
      );
    } catch (_) {
      // El borrado del avatar anterior no debe bloquear el perfil actualizado.
    }
  }
}

final vendorProfileProvider =
    AsyncNotifierProvider<VendorProfileController, VendorMeProfile?>(
      VendorProfileController.new,
    );

String _fileName(File file) {
  final segments = file.uri.pathSegments;
  return segments.isEmpty ? 'archivo' : Uri.decodeComponent(segments.last);
}

String _contentTypeForFile(File file, {required String fallback}) {
  final name = _fileName(file).toLowerCase();
  if (name.endsWith('.jpg') || name.endsWith('.jpeg')) return 'image/jpeg';
  if (name.endsWith('.png')) return 'image/png';
  if (name.endsWith('.gif')) return 'image/gif';
  if (name.endsWith('.webp')) return 'image/webp';
  if (name.endsWith('.pdf')) return 'application/pdf';
  if (name.endsWith('.doc')) return 'application/msword';
  if (name.endsWith('.docx')) {
    return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
  }
  if (name.endsWith('.xls')) return 'application/vnd.ms-excel';
  if (name.endsWith('.xlsx')) {
    return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
  }
  return fallback;
}

String? _keyFromPublicUrl(String url) {
  if (url.trim().isEmpty) return null;
  final uri = Uri.tryParse(url);
  final path = uri?.path ?? url;
  final normalized = path.startsWith('/') ? path.substring(1) : path;
  return normalized.isEmpty ? null : normalized;
}
