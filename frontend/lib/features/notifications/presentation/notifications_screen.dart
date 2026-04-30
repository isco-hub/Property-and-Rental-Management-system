import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_state.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  (Color, IconData) _style(String type) => switch (type) {
        'payment'     => (const Color(0xFF1B5E20), Icons.check_circle_outline),
        'invoice'     => (Colors.orange,           Icons.receipt_long_outlined),
        'lease'       => (const Color(0xFF1565C0), Icons.event_busy),
        'maintenance' => (const Color(0xFF6A1B9A), Icons.build_circle_outlined),
        _             => (Colors.grey,             Icons.notifications_outlined),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final notifs = state.notifications;
    final unread = notifs.where((n) => !n.isRead).toList();
    final read   = notifs.where((n) => n.isRead).toList();
    final theme  = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          const Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
          if (state.unreadNotifications > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(12)),
              child: Text('${state.unreadNotifications} new',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          ],
        ]),
        elevation: 0,
        actions: [
          if (state.unreadNotifications > 0)
            TextButton(
              onPressed: () => ref.read(appProvider.notifier).markAllRead(),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : notifs.isEmpty
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.notifications_none, size: 48, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(height: 8),
                    Text('No notifications yet', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                  ]),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    if (unread.isNotEmpty) ...[
                      _GroupLabel('New'),
                      ...unread.map((n) => _NotifCard(
                            notif: n,
                            style: _style(n.type),
                            onTap: () => ref.read(appProvider.notifier).markNotificationRead(n.id),
                          )),
                      const SizedBox(height: 8),
                    ],
                    if (read.isNotEmpty) ...[
                      _GroupLabel('Earlier'),
                      ...read.map((n) => _NotifCard(notif: n, style: _style(n.type), onTap: () {})),
                    ],
                  ],
                ),
    );
  }
}

class _NotifCard extends StatelessWidget {
  final AppNotification notif;
  final (Color, IconData) style;
  final VoidCallback onTap;
  const _NotifCard({required this.notif, required this.style, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (color, icon) = style;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      color: notif.isRead ? null : color.withOpacity(0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: notif.isRead
            ? theme.colorScheme.outlineVariant.withOpacity(0.5)
            : color.withOpacity(0.25)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: color.withOpacity(0.1),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(notif.title,
                        style: TextStyle(
                            fontWeight: notif.isRead ? FontWeight.w500 : FontWeight.bold,
                            fontSize: 13,
                            color: color)),
                  ),
                  if (!notif.isRead)
                    Container(width: 8, height: 8,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                ]),
                const SizedBox(height: 3),
                Text(notif.message,
                    style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 4),
                Text(
                  '${notif.createdAt.day}/${notif.createdAt.month}/${notif.createdAt.year}',
                  style: TextStyle(fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7)),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  final String label;
  const _GroupLabel(this.label);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );
}
