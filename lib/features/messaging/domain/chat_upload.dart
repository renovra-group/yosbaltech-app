// Modelos del flujo de presign S3 del chat de usuarios
// (`POST /chat/uploads/presign`, ver `CHAT-USERS-GUIDE.md` §2.5). Mismo
// contrato que el chat IA, pero namespaced para mantener las features
// independientes.

import 'dart:typed_data';

/// Archivo que se enviará al endpoint de presign del chat.
class ChatUploadFileRequest {
  const ChatUploadFileRequest({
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
class ChatPresignedUpload {
  const ChatPresignedUpload({
    required this.filename,
    required this.key,
    required this.uploadUrl,
    required this.method,
    required this.headers,
    required this.publicUrl,
    required this.expiresIn,
  });

  factory ChatPresignedUpload.fromJson(Map<String, dynamic> json) {
    final rawHeaders = json['headers'];
    return ChatPresignedUpload(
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

/// Imagen seleccionada localmente antes de enviarse en un mensaje.
class ChatPendingImage {
  const ChatPendingImage({
    required this.id,
    required this.filename,
    required this.contentType,
    required this.bytes,
  });

  final String id;
  final String filename;
  final String contentType;
  final Uint8List bytes;

  int get size => bytes.lengthInBytes;
}
