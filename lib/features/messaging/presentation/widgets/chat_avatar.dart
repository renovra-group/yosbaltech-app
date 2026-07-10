import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/chat_models.dart';

/// Avatar de un usuario del chat: foto si tiene `avatarUrl` (con fallback a
/// iniciales mientras carga o si falla) y dot de presencia animado.
class ChatAvatar extends StatelessWidget {
  const ChatAvatar({
    super.key,
    required this.user,
    this.radius = 22,
    this.isOnline = false,
    this.showPresence = true,
    this.heroTag,
  });

  final ChatUser user;
  final double radius;
  final bool isOnline;
  final bool showPresence;

  /// Tag opcional para animar el avatar entre lista y conversación.
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = user.avatarUrl;

    Widget avatar = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary.withValues(alpha: 0.18),
      child: ClipOval(
        child: avatarUrl != null && avatarUrl.isNotEmpty
            ? Image.network(
                avatarUrl,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _initials(),
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : _initials(),
              )
            : _initials(),
      ),
    );

    if (heroTag != null) {
      avatar = Hero(tag: heroTag!, child: avatar);
    }

    if (!showPresence) return avatar;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: 0,
          bottom: 0,
          child: AnimatedScale(
            scale: isOnline ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            curve: isOnline ? Curves.easeOutBack : Curves.easeIn,
            child: Container(
              width: radius * 0.55,
              height: radius * 0.55,
              decoration: BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.darkSurface, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _initials() {
    return Center(
      child: Text(
        user.initials,
        style: TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.6,
        ),
      ),
    );
  }
}
