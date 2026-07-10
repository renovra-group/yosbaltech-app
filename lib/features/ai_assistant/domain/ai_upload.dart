import 'dart:typed_data';

/// Archivo que se enviará al endpoint de presign del chat IA.
class AiUploadFileRequest {
  const AiUploadFileRequest({
    required this.filename,
    required this.contentType,
    required this.size,
  });

  final String filename;
  final String contentType;
  final int size;

  Map<String, dynamic> toJson() => {
    'filename': filename,
    'contentType': contentType,
    'size': size,
  };
}

/// Respuesta del endpoint de presign para subir imágenes directo a S3.
class AiPresignedUpload {
  const AiPresignedUpload({
    required this.filename,
    required this.key,
    required this.uploadUrl,
    required this.method,
    required this.headers,
    required this.publicUrl,
    required this.expiresIn,
  });

  factory AiPresignedUpload.fromJson(Map<String, dynamic> json) {
    final rawHeaders = json['headers'];
    return AiPresignedUpload(
      filename: json['filename'] as String? ?? '',
      key: json['key'] as String? ?? '',
      uploadUrl: json['uploadUrl'] as String? ?? '',
      method: json['method'] as String? ?? 'PUT',
      headers: rawHeaders is Map
          ? rawHeaders.map((key, value) => MapEntry('$key', '$value'))
          : const {},
      publicUrl: json['publicUrl'] as String? ?? '',
      expiresIn: (json['expiresIn'] as num?)?.toInt() ?? 0,
    );
  }

  final String filename;
  final String key;
  final String uploadUrl;
  final String method;
  final Map<String, String> headers;
  final String publicUrl;
  final int expiresIn;
}

/// Imagen seleccionada localmente antes de enviarse al asistente.
class AiPendingImage {
  const AiPendingImage({
    required this.id,
    required this.filename,
    required this.contentType,
    required this.bytes,
    this.key,
    this.publicUrl,
  });

  final String id;
  final String filename;
  final String contentType;
  final Uint8List bytes;
  final String? key;
  final String? publicUrl;

  int get size => bytes.lengthInBytes;

  bool get isUploaded =>
      key != null &&
      key!.isNotEmpty &&
      publicUrl != null &&
      publicUrl!.isNotEmpty;

  AiPendingImage copyWith({
    String? filename,
    String? contentType,
    Uint8List? bytes,
    String? key,
    String? publicUrl,
  }) {
    return AiPendingImage(
      id: id,
      filename: filename ?? this.filename,
      contentType: contentType ?? this.contentType,
      bytes: bytes ?? this.bytes,
      key: key ?? this.key,
      publicUrl: publicUrl ?? this.publicUrl,
    );
  }
}
