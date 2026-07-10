// Modelos de dominio para el perfil master del vendor (`/vendor/me`).
// Ver `VENDOR-ONBOARDING-GUIDE.md` §2.7.

/// Perfil completo de la `VendorAccount` autenticada.
class VendorMeProfile {
  const VendorMeProfile({
    required this.id,
    required this.email,
    required this.businessName,
    required this.contactFirstName,
    required this.contactLastName,
    required this.phone,
    required this.taxId,
    required this.avatarUrl,
    required this.attachments,
    required this.status,
    this.trialEndsAt,
    this.createdAt,
  });

  final String id;
  final String email;
  final String businessName;
  final String contactFirstName;
  final String contactLastName;
  final String phone;
  final String taxId;
  final String avatarUrl;
  final List<VendorAttachment> attachments;
  final String status;
  final DateTime? trialEndsAt;
  final DateTime? createdAt;

  String get fullName {
    return [
      contactFirstName,
      contactLastName,
    ].where((part) => part.trim().isNotEmpty).join(' ').trim();
  }

  String get displayName {
    if (contactFirstName.trim().isNotEmpty) return contactFirstName.trim();
    if (fullName.isNotEmpty) return fullName;
    if (businessName.trim().isNotEmpty) return businessName.trim();
    return 'Yosbal';
  }

  factory VendorMeProfile.fromJson(Map<String, dynamic> json) {
    final rawAttachments = json['attachments'];
    return VendorMeProfile(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      businessName: json['businessName'] as String? ?? '',
      contactFirstName: json['contactFirstName'] as String? ?? '',
      contactLastName: json['contactLastName'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      taxId: json['taxId'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String? ?? '',
      attachments: rawAttachments is List
          ? rawAttachments
                .whereType<Map<String, dynamic>>()
                .map(VendorAttachment.fromJson)
                .toList(growable: false)
          : const [],
      status: json['status'] as String? ?? '',
      trialEndsAt: _parseDate(json['trialEndsAt']),
      createdAt: _parseDate(json['createdAt']),
    );
  }

  VendorMeProfile copyWith({
    String? id,
    String? email,
    String? businessName,
    String? contactFirstName,
    String? contactLastName,
    String? phone,
    String? taxId,
    String? avatarUrl,
    List<VendorAttachment>? attachments,
    String? status,
    DateTime? trialEndsAt,
    DateTime? createdAt,
  }) {
    return VendorMeProfile(
      id: id ?? this.id,
      email: email ?? this.email,
      businessName: businessName ?? this.businessName,
      contactFirstName: contactFirstName ?? this.contactFirstName,
      contactLastName: contactLastName ?? this.contactLastName,
      phone: phone ?? this.phone,
      taxId: taxId ?? this.taxId,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      attachments: attachments ?? this.attachments,
      status: status ?? this.status,
      trialEndsAt: trialEndsAt ?? this.trialEndsAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Archivo adjunto guardado en el perfil del vendor.
class VendorAttachment {
  const VendorAttachment({
    required this.id,
    required this.fileName,
    required this.key,
    required this.url,
    required this.contentType,
    required this.size,
    this.uploadedAt,
  });

  final String id;
  final String fileName;
  final String key;
  final String url;
  final String contentType;
  final int size;
  final DateTime? uploadedAt;

  factory VendorAttachment.fromJson(Map<String, dynamic> json) {
    return VendorAttachment(
      id: json['id'] as String? ?? '',
      fileName:
          json['fileName'] as String? ?? json['filename'] as String? ?? '',
      key: json['key'] as String? ?? '',
      url: json['url'] as String? ?? '',
      contentType: json['contentType'] as String? ?? '',
      size: (json['size'] as num?)?.toInt() ?? 0,
      uploadedAt: _parseDate(json['uploadedAt']),
    );
  }
}

/// Respuesta del endpoint de presign para subir archivos directo a S3.
class PresignedUpload {
  const PresignedUpload({
    required this.filename,
    required this.key,
    required this.uploadUrl,
    required this.method,
    required this.headers,
    required this.publicUrl,
    required this.expiresIn,
  });

  final String filename;
  final String key;
  final String uploadUrl;
  final String method;
  final Map<String, String> headers;
  final String publicUrl;
  final int expiresIn;

  factory PresignedUpload.fromJson(Map<String, dynamic> json) {
    final rawHeaders = json['headers'];
    return PresignedUpload(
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
}

enum UploadPurpose {
  avatars,
  attachments;

  String get apiValue {
    return switch (this) {
      UploadPurpose.avatars => 'avatars',
      UploadPurpose.attachments => 'attachments',
    };
  }
}

enum VendorProfileErrorType {
  unauthorized,
  network,
  forbidden,
  taxIdConflict,
  invalidFile,
  unknown,
}

/// Excepción tipada para la UI del perfil del vendor.
class VendorProfileException implements Exception {
  const VendorProfileException(this.type, [this.message]);

  final VendorProfileErrorType type;
  final String? message;

  @override
  String toString() => 'VendorProfileException($type, $message)';
}

DateTime? _parseDate(Object? value) {
  return value is String ? DateTime.tryParse(value) : null;
}
