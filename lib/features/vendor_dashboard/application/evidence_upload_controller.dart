import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../auth/application/vendor_auth_provider.dart';
import '../../vendor_profile/application/vendor_profile_provider.dart';
import '../../vendor_profile/data/vendor_profile_api.dart';
import '../../vendor_profile/domain/vendor_profile_models.dart';

class EvidenceUploadState {
  const EvidenceUploadState({
    this.isUploading = false,
    this.total = 0,
    this.uploaded = 0,
    this.errorMessage,
  });

  final bool isUploading;
  final int total;
  final int uploaded;
  final String? errorMessage;

  EvidenceUploadState copyWith({
    bool? isUploading,
    int? total,
    int? uploaded,
    String? errorMessage,
  }) {
    return EvidenceUploadState(
      isUploading: isUploading ?? this.isUploading,
      total: total ?? this.total,
      uploaded: uploaded ?? this.uploaded,
      errorMessage: errorMessage,
    );
  }
}

class PreparedEvidenceImage {
  const PreparedEvidenceImage({
    required this.filename,
    required this.contentType,
    required this.bytes,
  });

  final String filename;
  final String contentType;
  final Uint8List bytes;
}

class EvidenceUploadController extends Notifier<EvidenceUploadState> {
  final _picker = ImagePicker();

  VendorProfileApi get _api => ref.read(vendorProfileApiProvider);

  @override
  EvidenceUploadState build() => const EvidenceUploadState();

  Future<List<String>> pickAndUpload({
    required ImageSource source,
    bool allowMultiple = false,
  }) async {
    final picked = source == ImageSource.gallery && allowMultiple
        ? await _picker.pickMultiImage(imageQuality: 100)
        : [?await _picker.pickImage(source: source, imageQuality: 100)];
    if (picked.isEmpty) return const [];
    return uploadImages(picked);
  }

  Future<List<String>> uploadImages(List<XFile> images) async {
    if (images.isEmpty) return const [];

    state = EvidenceUploadState(isUploading: true, total: images.length);
    final urls = <String>[];
    try {
      for (final image in images) {
        final prepared = await _prepareImage(image);
        final upload = await _presign(prepared);
        await _api.uploadBytes(
          upload: upload,
          bytes: prepared.bytes,
          contentType: prepared.contentType,
        );
        urls.add(upload.publicUrl);
        state = state.copyWith(uploaded: urls.length);
      }
      state = const EvidenceUploadState();
      return urls;
    } catch (error) {
      state = EvidenceUploadState(errorMessage: error.toString());
      rethrow;
    }
  }

  Future<PreparedEvidenceImage> _prepareImage(XFile image) async {
    final bytes = await image.readAsBytes();
    final compressed = await FlutterImageCompress.compressWithList(
      bytes,
      minWidth: 1600,
      minHeight: 1600,
      quality: 80,
      format: CompressFormat.jpeg,
    );

    return PreparedEvidenceImage(
      filename: _jpegFilename(image.name),
      contentType: 'image/jpeg',
      bytes: Uint8List.fromList(compressed),
    );
  }

  Future<PresignedUpload> _presign(PreparedEvidenceImage image) async {
    final uploads = await _authorizedRequest(
      (token) => _api.presignUploads(
        accessToken: token,
        purpose: UploadPurpose.attachments,
        files: [
          UploadFileRequest(
            filename: image.filename,
            contentType: image.contentType,
            size: image.bytes.length,
          ),
        ],
      ),
    );
    if (uploads.isEmpty || uploads.first.uploadUrl.isEmpty) {
      throw const VendorProfileException(VendorProfileErrorType.unknown);
    }
    return uploads.first;
  }

  Future<T> _authorizedRequest<T>(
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
}

final evidenceUploadProvider =
    NotifierProvider.autoDispose<EvidenceUploadController, EvidenceUploadState>(
      EvidenceUploadController.new,
    );

String _jpegFilename(String filename) {
  final dotIndex = filename.lastIndexOf('.');
  final stem = dotIndex <= 0 ? filename : filename.substring(0, dotIndex);
  final normalized = stem.trim().isEmpty ? 'evidencia' : stem.trim();
  return '$normalized.jpg';
}
