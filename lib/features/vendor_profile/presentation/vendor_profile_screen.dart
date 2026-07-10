import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/application/vendor_auth_provider.dart';
import '../../auth/presentation/auth_error_messages.dart';
import '../application/vendor_profile_provider.dart';
import '../domain/vendor_profile_models.dart';

/// Perfil editable del vendor autenticado.
class VendorProfileScreen extends ConsumerStatefulWidget {
  const VendorProfileScreen({super.key});

  @override
  ConsumerState<VendorProfileScreen> createState() =>
      _VendorProfileScreenState();
}

class _VendorProfileScreenState extends ConsumerState<VendorProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _taxIdController = TextEditingController();
  final _picker = ImagePicker();

  String? _loadedProfileId;
  bool _isSaving = false;
  bool _isUploadingAvatar = false;
  bool _isUploadingAttachment = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _businessNameController.dispose();
    _taxIdController.dispose();
    super.dispose();
  }

  void _fillForm(VendorMeProfile profile) {
    if (_loadedProfileId == profile.id) return;
    _loadedProfileId = profile.id;
    _firstNameController.text = profile.contactFirstName;
    _lastNameController.text = profile.contactLastName;
    _phoneController.text = profile.phone;
    _businessNameController.text = profile.businessName;
    _taxIdController.text = profile.taxId;
  }

  Future<void> _save(VendorMeProfile profile) async {
    final l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;

    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final phone = _phoneController.text.trim();
    final businessName = _businessNameController.text.trim();
    final taxId = _taxIdController.text.trim();

    final hasChanges =
        firstName != profile.contactFirstName ||
        lastName != profile.contactLastName ||
        phone != profile.phone ||
        businessName != profile.businessName ||
        taxId != profile.taxId;
    if (!hasChanges) {
      AppFeedback.info(context, message: l10n.vendorProfileNoChanges);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final updated = await ref
          .read(vendorProfileProvider.notifier)
          .updateProfile(
            contactFirstName: firstName,
            contactLastName: lastName,
            phone: phone,
            businessName: businessName,
            taxId: taxId,
          );
      _loadedProfileId = null;
      _fillForm(updated);
      if (mounted) {
        await AppFeedback.success(
          context,
          message: l10n.vendorProfileSaved,
        );
      }
    } catch (error) {
      if (mounted) {
        await AppFeedback.error(
          context,
          message: authErrorMessage(l10n, error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _chooseAvatarSource() async {
    final l10n = AppLocalizations.of(context)!;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.darkSurface,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.vendorProfileChooseGallery),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.vendorProfileChooseCamera),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    await _pickAvatar(source);
  }

  Future<void> _pickAvatar(ImageSource source) async {
    final l10n = AppLocalizations.of(context)!;
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 82,
      maxWidth: 1200,
    );
    if (picked == null) return;

    setState(() => _isUploadingAvatar = true);
    try {
      await ref
          .read(vendorProfileProvider.notifier)
          .changeAvatar(File(picked.path));
      if (mounted) {
        await AppFeedback.success(
          context,
          message: l10n.vendorProfileAvatarSaved,
        );
      }
    } catch (error) {
      if (mounted) {
        await AppFeedback.error(
          context,
          message: authErrorMessage(l10n, error),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingAvatar = false);
    }
  }

  Future<void> _pickAttachment() async {
    final l10n = AppLocalizations.of(context)!;
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 86,
      maxWidth: 1600,
    );
    if (picked == null) return;

    setState(() => _isUploadingAttachment = true);
    try {
      await ref
          .read(vendorProfileProvider.notifier)
          .addAttachment(File(picked.path));
      if (mounted) {
        await AppFeedback.success(
          context,
          message: l10n.vendorProfileAttachmentSaved,
        );
      }
    } catch (error) {
      if (mounted) {
        await AppFeedback.error(
          context,
          message: authErrorMessage(l10n, error),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingAttachment = false);
    }
  }

  Future<void> _removeAttachment(VendorAttachment attachment) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.vendorProfileDeleteAttachmentTitle),
        content: Text(l10n.vendorProfileDeleteAttachmentMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.vendorLinksCancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.vendorProfileDeleteButton),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref
          .read(vendorProfileProvider.notifier)
          .removeAttachment(attachment.id);
      if (mounted) {
        await AppFeedback.success(
          context,
          message: l10n.vendorProfileAttachmentDeleted,
        );
      }
    } catch (error) {
      if (mounted) {
        await AppFeedback.error(
          context,
          message: authErrorMessage(l10n, error),
        );
      }
    }
  }

  Future<void> _logout() async {
    await ref.read(vendorAuthControllerProvider.notifier).logout();
    if (mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final profile = ref.watch(vendorProfileProvider);

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.white,
        title: Text(l10n.vendorProfileTitle),
      ),
      body: SafeArea(
        top: false,
        child: profile.when(
          skipLoadingOnRefresh: true,
          data: (profile) {
            if (profile == null) {
              return _ProfileErrorState(
                message: l10n.errorSessionExpired,
                onRetry: () => context.go(AppRoutes.login),
              );
            }
            _fillForm(profile);
            return _ProfileContent(
              profile: profile,
              formKey: _formKey,
              firstNameController: _firstNameController,
              lastNameController: _lastNameController,
              phoneController: _phoneController,
              businessNameController: _businessNameController,
              taxIdController: _taxIdController,
              isSaving: _isSaving,
              isUploadingAvatar: _isUploadingAvatar,
              isUploadingAttachment: _isUploadingAttachment,
              onSave: () => _save(profile),
              onRefresh: () async {
                await ref.read(vendorProfileProvider.notifier).reload();
              },
              onAvatarTap: _chooseAvatarSource,
              onAddAttachment: _pickAttachment,
              onRemoveAttachment: _removeAttachment,
              onLogout: _logout,
            );
          },
          loading: () => const _ProfileLoadingState(),
          error: (error, stack) => _ProfileErrorState(
            message: authErrorMessage(l10n, error),
            onRetry: () => ref.invalidate(vendorProfileProvider),
          ),
        ),
      ),
    );
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({
    required this.profile,
    required this.formKey,
    required this.firstNameController,
    required this.lastNameController,
    required this.phoneController,
    required this.businessNameController,
    required this.taxIdController,
    required this.isSaving,
    required this.isUploadingAvatar,
    required this.isUploadingAttachment,
    required this.onSave,
    required this.onRefresh,
    required this.onAvatarTap,
    required this.onAddAttachment,
    required this.onRemoveAttachment,
    required this.onLogout,
  });

  final VendorMeProfile profile;
  final GlobalKey<FormState> formKey;
  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final TextEditingController phoneController;
  final TextEditingController businessNameController;
  final TextEditingController taxIdController;
  final bool isSaving;
  final bool isUploadingAvatar;
  final bool isUploadingAttachment;
  final VoidCallback onSave;
  final Future<void> Function() onRefresh;
  final VoidCallback onAvatarTap;
  final VoidCallback onAddAttachment;
  final ValueChanged<VendorAttachment> onRemoveAttachment;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ProfileHero(
                profile: profile,
                isUploading: isUploadingAvatar,
                onAvatarTap: onAvatarTap,
              ),
              const SizedBox(height: 24),
              _ProfileCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.vendorProfilePersonalSection,
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _ProfileField(
                      controller: firstNameController,
                      label: l10n.contactFirstNameLabel,
                      textInputAction: TextInputAction.next,
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? l10n.contactFirstNameRequired
                          : null,
                    ),
                    const SizedBox(height: 14),
                    _ProfileField(
                      controller: lastNameController,
                      label: l10n.contactLastNameLabel,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 14),
                    _ProfileField(
                      controller: phoneController,
                      label: l10n.phoneLabel,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _ProfileCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.vendorProfileBusinessSection,
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _ProfileField(
                      controller: businessNameController,
                      label: l10n.businessNameLabel,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 14),
                    _ProfileField(
                      controller: taxIdController,
                      label: l10n.taxIdLabel,
                      textInputAction: TextInputAction.done,
                    ),
                    const SizedBox(height: 18),
                    _ReadonlyInfo(label: l10n.emailLabel, value: profile.email),
                    const SizedBox(height: 10),
                    _ReadonlyInfo(
                      label: l10n.vendorProfileStatusLabel,
                      value: profile.status.isEmpty
                          ? l10n.vendorLinksStatusUnknown
                          : profile.status,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _AttachmentsCard(
                attachments: profile.attachments,
                isUploading: isUploadingAttachment,
                onAdd: onAddAttachment,
                onRemove: onRemoveAttachment,
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: isSaving ? null : onSave,
                child: isSaving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.vendorProfileSaveButton),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onLogout,
                icon: const Icon(Icons.logout_rounded),
                label: Text(l10n.vendorProfileLogoutButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.profile,
    required this.isUploading,
    required this.onAvatarTap,
  });

  final VendorMeProfile profile;
  final bool isUploading;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final initials = _initials(profile.displayName);

    return _ProfileCard(
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 38,
                backgroundColor: AppColors.primary,
                backgroundImage: profile.avatarUrl.isNotEmpty
                    ? NetworkImage(profile.avatarUrl)
                    : null,
                child: profile.avatarUrl.isEmpty
                    ? Text(
                        initials,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : null,
              ),
              Positioned(
                right: -4,
                bottom: -4,
                child: Semantics(
                  button: true,
                  label: l10n.vendorProfileChangeAvatar,
                  child: InkWell(
                    onTap: isUploading ? null : onAvatarTap,
                    borderRadius: BorderRadius.circular(18),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.cyan,
                      child: isUploading
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.camera_alt_rounded,
                              size: 18,
                              color: AppColors.darkBackground,
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.fullName.isNotEmpty
                      ? profile.fullName
                      : profile.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  profile.businessName.isNotEmpty
                      ? profile.businessName
                      : l10n.vendorProfileBusinessEmpty,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.lightGray.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentsCard extends StatelessWidget {
  const _AttachmentsCard({
    required this.attachments,
    required this.isUploading,
    required this.onAdd,
    required this.onRemove,
  });

  final List<VendorAttachment> attachments;
  final bool isUploading;
  final VoidCallback onAdd;
  final ValueChanged<VendorAttachment> onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;

    return _ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.vendorProfileAttachmentsSection,
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: isUploading ? null : onAdd,
                icon: isUploading
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_rounded),
                label: Text(l10n.vendorProfileAddAttachment),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (attachments.isEmpty)
            Text(
              l10n.vendorProfileNoAttachments,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.lightGray.withValues(alpha: 0.72),
              ),
            )
          else
            for (final attachment in attachments) ...[
              _AttachmentTile(
                key: ValueKey(attachment.id),
                attachment: attachment,
                onRemove: () => onRemove(attachment),
              ),
              if (attachment != attachments.last) const Divider(height: 1),
            ],
        ],
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({
    super.key,
    required this.attachment,
    required this.onRemove,
  });

  final VendorAttachment attachment;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.attach_file_rounded, color: AppColors.cyan),
      title: Text(
        attachment.fileName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: AppColors.white),
      ),
      subtitle: Text(_formatBytes(attachment.size)),
      trailing: IconButton(
        tooltip: AppLocalizations.of(context)!.vendorProfileDeleteButton,
        onPressed: onRemove,
        icon: const Icon(Icons.delete_outline_rounded),
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.controller,
    required this.label,
    this.keyboardType,
    this.textInputAction,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      decoration: InputDecoration(labelText: label),
    );
  }
}

class _ReadonlyInfo extends StatelessWidget {
  const _ReadonlyInfo({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Text(
          '$label: ',
          style: textTheme.labelLarge?.copyWith(
            color: AppColors.lightGray.withValues(alpha: 0.72),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelLarge?.copyWith(color: AppColors.white),
          ),
        ),
      ],
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.08)),
      ),
      child: Padding(padding: const EdgeInsets.all(18), child: child),
    );
  }
}

class _ProfileLoadingState extends StatelessWidget {
  const _ProfileLoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (context, index) => Container(
        height: index == 0 ? 112 : 180,
        decoration: BoxDecoration(
          color: AppColors.darkSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.white.withValues(alpha: 0.06)),
        ),
      ),
    );
  }
}

class _ProfileErrorState extends StatelessWidget {
  const _ProfileErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _ProfileCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.cyan,
                size: 42,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.lightGray,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: onRetry,
                child: Text(l10n.vendorLinksRetryButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList(growable: false);
  if (parts.isEmpty) return 'YS';
  if (parts.length == 1) {
    return parts.first.length <= 2
        ? parts.first.toUpperCase()
        : parts.first.substring(0, 2).toUpperCase();
  }
  return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
      .toUpperCase();
}

String _formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
  return '${(kb / 1024).toStringAsFixed(1)} MB';
}
