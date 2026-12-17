import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/assets.dart';
import '../../../core/router/notification_navigation.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/notification.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/async_action_button.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _openNotification(
    BuildContext context,
    WidgetRef ref,
    AppNotification notification,
  ) async {
    if (!notification.isRead) {
      await ref.read(notificationRepositoryProvider).markRead(notification.id);
      ref.invalidate(notificationsProvider);
    }
    if (!context.mounted) return;
    final deepLink = notification.deepLink;
    if (deepLink != null) {
      final route = notificationRoute(deepLink);
      if (route != null) {
        Navigator.of(context).pop();
        if (context.mounted) context.push(route);
        return;
      }
    }
    await _openCta(notification.ctaUrl);
  }

  Future<void> _openCta(String? value) async {
    final uri = Uri.tryParse(value ?? '');
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: ColoredBox(
          color: Colors.black.withValues(alpha: 0.25),
          child: Material(
            color: Colors.transparent,
            child: SafeArea(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(notificationsProvider);
                  await ref.read(notificationsProvider.future);
                },
                child: Stack(
                  children: [
                    CustomScrollView(
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(34, 24, 34, 22),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 60,
                                  height: 60,
                                  child: SvgPicture.asset(Assets.notifications),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  'Notifications',
                                  style: AppTypography.displayLarge.copyWith(
                                    color: Colors.white,
                                    fontSize: 36,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        notifications.when(
                          loading: () => const SliverFillRemaining(
                            child: Center(child: CircularProgressIndicator()),
                          ),
                          error: (error, _) => SliverFillRemaining(
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  userFacingError(error),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              ),
                            ),
                          ),
                          data: (items) => items.isEmpty
                              ? const SliverFillRemaining(
                                  child: Center(
                                    child: Text(
                                      'No notifications yet',
                                      style: TextStyle(color: Colors.white70),
                                    ),
                                  ),
                                )
                              : SliverPadding(
                                  padding: const EdgeInsets.fromLTRB(
                                    34,
                                    0,
                                    34,
                                    120,
                                  ),
                                  sliver: SliverList(
                                    delegate: SliverChildBuilderDelegate(
                                      (context, index) => Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 16,
                                        ),
                                        child: _NotificationTile(
                                          notification: items[index],
                                          onTap: () => _openNotification(
                                            context,
                                            ref,
                                            items[index],
                                          ),
                                          onCta: items[index].ctaUrl == null
                                              ? null
                                              : () => _openCta(
                                                  items[index].ctaUrl,
                                                ),
                                        ),
                                      ),
                                      childCount: items.length,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                    Positioned(
                      right: 20,
                      bottom: 24,
                      child: SafeArea(
                        child: AsyncActionButton(
                          onPressed: () async {
                            try {
                              await ref
                                  .read(notificationRepositoryProvider)
                                  .markAllRead();
                              ref.invalidate(notificationsProvider);
                              if (context.mounted) {
                                Navigator.of(context).pop();
                              }
                            } catch (error) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(userFacingError(error))),
                              );
                            }
                          },
                          loadingChild: const _DonePillSpinner(),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(34),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(
                                10,
                                10,
                                22,
                                10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(34),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 32,
                                    height: 32,
                                    child: SvgPicture.asset(Assets.markAsRead),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    'Done',
                                    style: AppTypography.subheading.copyWith(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Spinner shown in the Done pill while `markAllRead` runs. Same
/// rounded silhouette so the pill doesn't jump.
class _DonePillSpinner extends StatelessWidget {
  const _DonePillSpinner();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        ),
        child: const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      ),
    );
  }
}

// ── _NotificationTile (unchanged) ─────────────────────────────

class _NotificationTile extends StatefulWidget {
  const _NotificationTile({
    required this.notification,
    required this.onTap,
    this.onCta,
  });

  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback? onCta;

  @override
  State<_NotificationTile> createState() => _NotificationTileState();
}

class _NotificationTileState extends State<_NotificationTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final notification = widget.notification;
    final onTap = widget.onTap;
    final onCta = widget.onCta;

    final baseAlpha = notification.isRead ? 0.08 : 0.16;
    final hoverAlpha = notification.isRead ? 0.14 : 0.22;
    final borderAlpha = _hovered ? 0.55 : 0.30;

    final color = switch (notification.category) {
      'security' => const Color(0xFFFF9F0A),
      'transactions' => const Color(0xFF34C759),
      'update' => const Color(0xFF0A84FF),
      _ => const Color(0xFFFF375F),
    };

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: Colors.white.withValues(
            alpha: _hovered ? hoverAlpha : baseAlpha,
          ),
          borderRadius: BorderRadius.circular(45),
          border: Border.all(
            color: Colors.white.withValues(alpha: borderAlpha),
          ),
          boxShadow: _hovered
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(45),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(45),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      notification.category == 'security'
                          ? Icons.lock_rounded
                          : notification.category == 'transactions'
                          ? Icons.swap_horiz_rounded
                          : Icons.notifications_rounded,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notification.header,
                          style: AppTypography.bodyStrong.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        if (notification.ctaText != null && onCta != null) ...[
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: onCta,
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              size: 18,
                            ),
                            label: Text(notification.ctaText!),
                          ),
                        ],
                        if (notification.subHeader != null)
                          Text(
                            notification.subHeader!,
                            style: AppTypography.body.copyWith(color: color),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          notification.body,
                          style: AppTypography.body.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppFormat.dateTime(notification.createdAt),
                          style: AppTypography.caption.copyWith(
                            color: Colors.white54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
