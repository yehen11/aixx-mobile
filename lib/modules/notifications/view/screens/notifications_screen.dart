import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../themes/utils.dart';

/// Notifications screen, opened from the bell icon on the Hub.
/// There is no notification feature on the server yet, so it only shows the
/// empty state. When notifications exist, replace the body with the list.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: canvasBase,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: canvasBase.withValues(alpha: 0.8),
                border: Border(bottom: BorderSide(color: glossOutline)),
              ),
              child: Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => context.pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        shape: BoxShape.circle,
                        border: Border.all(color: glossOutline),
                      ),
                      child: Icon(
                        Icons.arrow_back,
                        size: 20,
                        color: onSurfaceColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'Notifications',
                    style: TextStyle(
                      color: onSurfaceColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: surfaceCards,
                        shape: BoxShape.circle,
                        border: Border.all(color: glossOutline),
                      ),
                      child: Icon(
                        Icons.notifications_none,
                        size: 30,
                        color: mutedTextColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No notifications',
                      style: TextStyle(
                        color: onSurfaceColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}