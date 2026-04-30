import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/services/receipt_service.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final role = authState.role;
    final state = ref.watch(appProvider);

    if (role == 'tenant') return TenantDashboard(user: user, state: state);
    if (role == 'landlord') return LandlordDashboard(user: user, state: state);
    return AdminDashboard(user: user, state: state);
  }

}

// ── Widgets ───────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  final String? subtitle;
  final VoidCallback? onTap;

  const _StatCard(this.label, this.value, this.icon, this.color, {this.subtitle, this.onTap});

  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        color: color.withOpacity(0.08),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 26),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
                    Text(subtitle ?? label, style: TextStyle(fontSize: 11, color: color.withOpacity(0.8))),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction(this.icon, this.label, this.color, this.onTap);

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 6),
              Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ),
      );
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget? action;
  const _SectionHeader(this.title, this.icon, {this.action});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: 6),
        Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
        const Spacer(),
        if (action != null) action!,
      ],
    );
  }
}

class _OutstandingCard extends StatelessWidget {
  final int amount, count;
  final VoidCallback onTap;
  const _OutstandingCard({required this.amount, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFBF360C), Color(0xFFE64A19)]),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.money_off_rounded, color: Colors.white, size: 36),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Outstanding Rent', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    Text('UGX ${_fmt(amount)}',
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                    Text('$count tenant${count > 1 ? 's' : ''} overdue',
                        style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white70),
            ],
          ),
        ),
      );
}

class _PaymentTile extends StatelessWidget {
  final AppPayment payment;
  const _PaymentTile(this.payment);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Text(
              payment.tenantName.isNotEmpty ? payment.tenantName[0].toUpperCase() : '?',
              style: TextStyle(color: theme.colorScheme.onPrimaryContainer, fontWeight: FontWeight.bold)),
        ),
        title: Text(payment.tenantName.isNotEmpty ? payment.tenantName : 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${payment.unitName} · ${payment.method}',
            style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('UGX ${_fmt(payment.amount)}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
            Text('${payment.date.day}/${payment.date.month}/${payment.date.year}',
                style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String message;
  final IconData icon;
  const _EmptyState(this.message, this.icon);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(32),
        alignment: Alignment.center,
        child: Column(
          children: [
            Icon(icon, size: 40, color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.4)),
            const SizedBox(height: 8),
            Text(message, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      );
}

// ── Lease Expiry Banner (tenant) ─────────────────────────────────────────────
class _PaymentHistoryTile extends StatelessWidget {
  final AppPayment payment;
  const _PaymentHistoryTile(this.payment);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF1B5E20).withOpacity(0.1),
          child: const Icon(Icons.check, color: Color(0xFF1B5E20), size: 18),
        ),
        title: Text('UGX ${_fmt(payment.amount)}',
            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
        subtitle: Text('${payment.method} · ${payment.unitName}',
            style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('${payment.date.day}/${payment.date.month}/${payment.date.year}',
              style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.download_outlined, size: 20),
            color: const Color(0xFF1565C0),
            tooltip: 'Download Receipt',
            onPressed: () => ReceiptService.downloadReceipt(context, payment),
          ),
        ]),
      ),
    );
  }
}

class _LeaseExpiryBanner extends StatelessWidget {
  final int daysLeft;
  const _LeaseExpiryBanner({required this.daysLeft});

  @override
  Widget build(BuildContext context) {
    final expired  = daysLeft < 0;
    final critical = !expired && daysLeft <= 7;
    final color = expired || critical ? const Color(0xFFB71C1C) : const Color(0xFFE65100);
    final icon  = expired ? Icons.error_rounded : critical ? Icons.warning_amber_rounded : Icons.event_busy_outlined;
    final title = expired
        ? 'Lease Expired'
        : daysLeft == 0 ? 'Lease Expires Today!'
        : 'Lease Expiring Soon';
    final sub = expired
        ? 'Your lease expired ${daysLeft.abs()} day${daysLeft.abs() == 1 ? '' : 's'} ago. Contact your landlord immediately.'
        : 'Your lease expires in $daysLeft day${daysLeft == 1 ? '' : 's'}. Please contact your landlord to renew.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14)),
          const SizedBox(height: 2),
          Text(sub, style: TextStyle(color: color.withOpacity(0.85), fontSize: 12)),
        ])),
      ]),
    );
  }
}

// ── Lease Expiry Banner (landlord / admin) ────────────────────────────────────
class _LandlordLeaseExpiryBanner extends StatelessWidget {
  final List<AppTenant> tenants;
  const _LandlordLeaseExpiryBanner({required this.tenants});

  @override
  Widget build(BuildContext context) {
    final critical = tenants.where((t) {
      try { return DateTime.parse(t.leaseEnd).difference(DateTime.now()).inDays <= 7; } catch (_) { return false; }
    }).length;
    final color = critical > 0 ? const Color(0xFFB71C1C) : const Color(0xFFE65100);
    final count = tenants.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.event_busy_outlined, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(child: Text(
            '$count lease${count > 1 ? 's' : ''} expiring within 30 days',
            style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14),
          )),
        ]),
        const SizedBox(height: 8),
        ...tenants.map((t) {
          final days = DateTime.parse(t.leaseEnd).difference(DateTime.now()).inDays;
          final isCrit = days <= 7;
          return Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(children: [
              const SizedBox(width: 32),
              Icon(Icons.circle, size: 6, color: isCrit ? const Color(0xFFB71C1C) : color),
              const SizedBox(width: 8),
              Expanded(child: Text(
                '${t.name} · ${t.unitName}',
                style: TextStyle(fontSize: 12, color: color.withOpacity(0.9)),
              )),
              Text(
                days == 0 ? 'Today' : '$days day${days == 1 ? '' : 's'}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isCrit ? const Color(0xFFB71C1C) : color),
              ),
            ]),
          );
        }),
      ]),
    );
  }
}

String _fmt(int n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}

String _fmtShort(int n) {
  if (n >= 1000000) return 'UGX ${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return 'UGX ${(n / 1000).round()}K';
  return 'UGX $n';
}

// ── Tenant Dashboard ──────────────────────────────────────────────────────────

class TenantDashboard extends StatelessWidget {
  final dynamic user;
  final AppState state;
  const TenantDashboard({super.key, required this.user, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final greeting = now.hour < 12 ? 'Good morning' : now.hour < 17 ? 'Good afternoon' : 'Good evening';

    final tenant = state.tenants.where((t) => t.id == user?.id).firstOrNull;
    final balance = tenant != null ? state.balance(tenant.id) : 0;
    final isPaid = tenant != null ? state.isPaid(tenant.id) : true;
    final myPayments = tenant != null
        ? ([...state.payments.where((p) => p.tenantId == tenant.id)]..sort((a, b) => b.date.compareTo(a.date)))
        : <AppPayment>[];

    // Arrears: unpaid/overdue invoices for this tenant's leases
    final myLeaseIds = state.leases
        .where((l) => l['tenant'].toString() == (user?.id?.toString() ?? ''))
        .map((l) => l['id'] as int)
        .toSet();
    final unpaidInvoices = state.invoices
        .where((i) => myLeaseIds.contains(i.id) && i.status != 'paid')
        .toList();
    final totalArrears = unpaidInvoices.fold(0, (s, i) => s + i.amount);

    // Lease expiry
    DateTime? leaseEnd;
    int? daysLeft;
    if (tenant != null) {
      try { leaseEnd = DateTime.parse(tenant.leaseEnd); } catch (_) {}
      if (leaseEnd != null) daysLeft = leaseEnd.difference(DateTime.now()).inDays;
    }

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        title: Row(children: [
          Icon(Icons.home_work_rounded, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text('NyumbaHub', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () => context.go('/notifications')),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(
                user != null && user.firstName.isNotEmpty ? user.firstName[0].toUpperCase() : 'T',
                style: TextStyle(color: theme.colorScheme.onPrimaryContainer, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

          // Greeting
          Text('$greeting${user != null ? ', ${user.firstName}' : ''} 👋',
              style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 16),

          // ── Lease expiry banner ──────────────────────────────────────────
          if (daysLeft != null && daysLeft <= 30) ...[
            _LeaseExpiryBanner(daysLeft: daysLeft),
            const SizedBox(height: 12),
          ],

          // ── Rent status card ─────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isPaid && totalArrears == 0
                    ? [const Color(0xFF1B5E20), const Color(0xFF388E3C)]
                    : [const Color(0xFFB71C1C), const Color(0xFFE53935)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(children: [
              Icon(isPaid && totalArrears == 0 ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                  color: Colors.white, size: 40),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(isPaid && totalArrears == 0 ? 'Rent Paid ✓' : 'Rent Due',
                      style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  Text('UGX ${_fmt(totalArrears > 0 ? totalArrears : balance)}',
                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                  Text(isPaid && totalArrears == 0 ? 'You are up to date' : 'Please pay your rent',
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: isPaid && totalArrears == 0 ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C),
                ),
                onPressed: () => context.go('/pay'),
                child: Text(isPaid && totalArrears == 0 ? 'Pay Again' : 'Pay Now'),
              ),
            ]),
          ),
          const SizedBox(height: 20),

          // ── Arrears section ──────────────────────────────────────────────
          if (unpaidInvoices.isNotEmpty) ...[
            _SectionHeader('My Arrears', Icons.receipt_long_outlined),
            const SizedBox(height: 8),
            ...unpaidInvoices.map((inv) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
              color: inv.status == 'overdue'
                  ? const Color(0xFFB71C1C).withOpacity(0.06)
                  : const Color(0xFFE65100).withOpacity(0.06),
              child: ListTile(
                leading: Icon(
                  inv.status == 'overdue' ? Icons.error_outline : Icons.pending_outlined,
                  color: inv.status == 'overdue' ? const Color(0xFFB71C1C) : const Color(0xFFE65100),
                ),
                title: Text('UGX ${_fmt(inv.amount)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: inv.status == 'overdue' ? const Color(0xFFB71C1C) : const Color(0xFFE65100),
                    )),
                subtitle: Text('${inv.period} · Due: ${inv.dueDate}',
                    style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: inv.status == 'overdue'
                        ? const Color(0xFFB71C1C).withOpacity(0.12)
                        : const Color(0xFFE65100).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    inv.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: inv.status == 'overdue' ? const Color(0xFFB71C1C) : const Color(0xFFE65100),
                    ),
                  ),
                ),
              ),
            )),
            const SizedBox(height: 12),
          ],

          // ── My Unit info ─────────────────────────────────────────────────
          if (tenant != null) ...[
            _SectionHeader('My Unit', Icons.door_front_door_outlined),
            const SizedBox(height: 10),
            _UnitCard(tenant: tenant),
            const SizedBox(height: 20),
          ],

          // ── Quick actions ────────────────────────────────────────────────
          _SectionHeader('Quick Actions', Icons.flash_on_outlined),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _TenantAction(Icons.payments_outlined,      'Pay Rent',    const Color(0xFF1565C0), () => context.go('/pay'))),
            const SizedBox(width: 10),
            Expanded(child: _TenantAction(Icons.build_outlined,         'Maintenance', const Color(0xFF6A1B9A), () => context.go('/maintenance'))),
            const SizedBox(width: 10),
            Expanded(child: _TenantAction(Icons.history_outlined,       'My Payments', const Color(0xFF1B5E20), () => context.go('/payments'))),
            const SizedBox(width: 10),
            Expanded(child: _TenantAction(Icons.notifications_outlined, 'Alerts',      const Color(0xFF00695C), () => context.go('/notifications'))),
          ]),
          const SizedBox(height: 20),

          // ── Payment history ──────────────────────────────────────────────
          _SectionHeader('My Payment History', Icons.history_rounded,
              action: TextButton(onPressed: () => context.go('/payments'), child: const Text('See all'))),
          const SizedBox(height: 8),
          myPayments.isEmpty
              ? const _EmptyState('No payments recorded yet', Icons.payments_outlined)
              : Column(children: myPayments.take(5).map((p) => _PaymentHistoryTile(p)).toList()),
          const SizedBox(height: 16),

                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Unit Card (formatted dates + lease expiry warning) ─────────────────────────

class _UnitCard extends StatelessWidget {
  final AppTenant tenant;
  const _UnitCard({required this.tenant});

  // Parse ISO date string (2025-01-15) or fallback gracefully
  DateTime? _parse(String raw) {
    try { return DateTime.parse(raw); } catch (_) { return null; }
  }

  // Format DateTime to "15 Jan 2025"
  String _fmtDate(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final now     = DateTime.now();
    final start   = _parse(tenant.leaseStart);
    final end     = _parse(tenant.leaseEnd);
    final daysLeft = end != null ? end.difference(now).inDays : null;

    // Expiry urgency
    final isExpired  = daysLeft != null && daysLeft < 0;
    final isCritical = daysLeft != null && daysLeft >= 0 && daysLeft <= 7;
    final isWarning  = daysLeft != null && daysLeft > 7  && daysLeft <= 30;

    Color? expiryColor;
    IconData? expiryIcon;
    String? expiryMsg;

    if (isExpired) {
      expiryColor = const Color(0xFFB71C1C);
      expiryIcon  = Icons.error_outline;
      expiryMsg   = 'Lease expired ${(-daysLeft!).abs()} day${(-daysLeft).abs() == 1 ? '' : 's'} ago';
    } else if (isCritical) {
      expiryColor = const Color(0xFFB71C1C);
      expiryIcon  = Icons.warning_amber_rounded;
      expiryMsg   = daysLeft == 0 ? 'Lease expires today!' : 'Lease expires in $daysLeft day${daysLeft == 1 ? '' : 's'}!';
    } else if (isWarning) {
      expiryColor = const Color(0xFFE65100);
      expiryIcon  = Icons.event_busy_outlined;
      expiryMsg   = 'Lease expires in $daysLeft days';
    }

    return Column(
      children: [
        // Expiry warning banner — shown only when relevant
        if (expiryMsg != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: expiryColor?.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: expiryColor!.withOpacity(0.35)),
            ),
            child: Row(children: [
              Icon(expiryIcon, color: expiryColor, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(expiryMsg,
                    style: TextStyle(
                        color: expiryColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 13)),
              ),
            ]),
          ),
          const SizedBox(height: 8),
        ],

        // Unit details card
        Card(
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
          child: Column(children: [
            _InfoRow(Icons.apartment_outlined,    'Property',    tenant.propertyName),
            _InfoRow(Icons.meeting_room_outlined, 'Unit',        tenant.unitName),
            _InfoRow(Icons.payments_outlined,     'Monthly Rent','UGX ${_fmt(tenant.rentAmount)}'),
            _InfoRow(Icons.event_available_outlined, 'Lease Start',
                start != null ? _fmtDate(start) : tenant.leaseStart),
            _InfoRow(Icons.event_outlined, 'Lease End',
                end != null ? _fmtDate(end) : tenant.leaseEnd),
            // Days remaining row
            if (daysLeft != null)
              ListTile(
                dense: true,
                leading: Icon(Icons.hourglass_bottom_outlined,
                    size: 18,
                    color: expiryColor ?? theme.colorScheme.primary),
                title: Text('Days Remaining',
                    style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant)),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (expiryColor ?? theme.colorScheme.primary).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isExpired ? 'Expired' : '$daysLeft day${daysLeft == 1 ? '' : 's'}',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: expiryColor ?? theme.colorScheme.primary),
                  ),
                ),
              ),
            if (tenant.phone.isNotEmpty)
              _InfoRow(Icons.phone_outlined, 'Phone', tenant.phone),
          ]),
        ),
      ],
    );
  }
}

class _TenantAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  const _TenantAction(this.icon, this.label, this.color, this.onTap);

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    final effectiveColor = disabled ? color.withOpacity(0.4) : color;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 72,
        decoration: BoxDecoration(
          color: effectiveColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: effectiveColor.withOpacity(0.2)),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: effectiveColor, size: 22),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: effectiveColor), textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _InfoRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 18, color: theme.colorScheme.primary),
      title: Text(label, style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
      trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
    );
  }
}

// ── Landlord Dashboard ────────────────────────────────────────────────────────

class LandlordDashboard extends StatelessWidget {
  final dynamic user;
  final AppState state;
  const LandlordDashboard({super.key, required this.user, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final greeting = now.hour < 12 ? 'Good morning' : now.hour < 17 ? 'Good afternoon' : 'Good evening';

    final stats = state.dashboardStats;
    final totalProperties = stats['total_properties'] ?? state.properties.length;
    final totalUnits = stats['total_units'] ?? state.units.length;
    final occupied = stats['occupied_units'] ?? 0;
    final vacant = stats['vacant_units'] ?? 0;
    final owingTenants = stats['overdue_invoices'] ?? 0;
    final collectedThisMonth = stats['collected_this_month'] ?? 0;
    final recentPayments = [...state.payments]..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        title: Row(children: [
          Icon(Icons.home_work_rounded, color: theme.colorScheme.primary, size: 26),
          const SizedBox(width: 8),
          Text('NyumbaHub', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () => context.go('/notifications')),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(
                user != null && user.firstName.isNotEmpty ? user.firstName[0].toUpperCase() : 'L',
                style: TextStyle(color: theme.colorScheme.onPrimaryContainer, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('$greeting${user != null ? ', ${user.firstName}' : ''} 👋',
              style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 16),

          // Stats
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.2,
            children: [
              _StatCard('Properties', '$totalProperties', Icons.apartment, const Color(0xFF1B5E20), onTap: () => context.go('/properties')),
              _StatCard('Occupied', '$occupied / $totalUnits', Icons.people_alt, const Color(0xFF1565C0), onTap: () => context.go('/properties')),
              _StatCard('Vacant', '$vacant', Icons.door_front_door, const Color(0xFF6A1B9A), onTap: () => context.go('/properties')),
              _StatCard('Collected', _fmtShort(collectedThisMonth), Icons.payments_rounded, const Color(0xFF00695C), subtitle: 'This month', onTap: () => context.go('/payments')),
            ],
          ),
          const SizedBox(height: 20),

          // ── Expiring leases banner ───────────────────────────────────────
          ...() {
            final expiring = state.tenants.where((t) {
              try {
                final d = DateTime.parse(t.leaseEnd).difference(DateTime.now()).inDays;
                return d >= 0 && d <= 30;
              } catch (_) { return false; }
            }).toList();
            if (expiring.isEmpty) return <Widget>[];
            return [
              _LandlordLeaseExpiryBanner(tenants: expiring),
              const SizedBox(height: 20),
            ];
          }(),

          // Quick actions
          _SectionHeader('Quick Actions', Icons.flash_on_outlined),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              _QuickAction(Icons.person_add_outlined, 'Add Tenant', const Color(0xFF1565C0), () => context.go('/tenants')),
              const SizedBox(width: 10),
              _QuickAction(Icons.add_home_outlined, 'Add Property', const Color(0xFF1B5E20), () => context.go('/properties')),
              const SizedBox(width: 10),
              _QuickAction(Icons.receipt_long_outlined, 'New Invoice', const Color(0xFF00695C), () => context.go('/billing')),
              const SizedBox(width: 10),
              _QuickAction(Icons.payments_outlined, 'Record Payment', const Color(0xFF6A1B9A), () => context.go('/payments')),
              const SizedBox(width: 10),
              _QuickAction(Icons.bar_chart_outlined, 'Reports', const Color(0xFF00838F), () => context.go('/reports')),
            ]),
          ),
          const SizedBox(height: 20),

          // Outstanding rent
          if (owingTenants > 0) ...[
            _SectionHeader('Outstanding Rent', Icons.receipt_long_outlined),
            const SizedBox(height: 8),
            _OutstandingCard(
              amount: state.tenants.fold(0, (s, t) => s + state.balance(t.id)),
              count: owingTenants,
              onTap: () => context.go('/payments'),
            ),
            const SizedBox(height: 20),
          ],

          // Recent payments
          _SectionHeader('Recent Payments', Icons.history_rounded,
              action: TextButton(onPressed: () => context.go('/payments'), child: const Text('See all'))),
          const SizedBox(height: 8),
          recentPayments.isEmpty
              ? const _EmptyState('No payments recorded yet', Icons.payments_outlined)
              : Column(children: recentPayments.take(5).map((p) => _PaymentTile(p)).toList()),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ── Admin Dashboard ───────────────────────────────────────────────────────────

class AdminDashboard extends StatelessWidget {
  final dynamic user;
  final AppState state;
  const AdminDashboard({super.key, required this.user, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final greeting = now.hour < 12 ? 'Good morning' : now.hour < 17 ? 'Good afternoon' : 'Good evening';

    final stats = state.dashboardStats;
    final totalProperties = stats['total_properties'] ?? state.properties.length;
    final totalUnits = stats['total_units'] ?? state.units.length;
    final totalTenants = stats['total_tenants'] ?? state.tenants.length;
    final occupied = stats['occupied_units'] ?? 0;
    final vacant = stats['vacant_units'] ?? 0;
    final owingTenants = stats['overdue_invoices'] ?? 0;
    final totalCollected = stats['total_collected'] ?? 0;
    final collectedThisMonth = stats['collected_this_month'] ?? 0;
    final recentPayments = [...state.payments]..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        title: Row(children: [
          Icon(Icons.home_work_rounded, color: theme.colorScheme.primary, size: 26),
          const SizedBox(width: 8),
          Text('NyumbaHub', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () => context.go('/notifications')),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(
                user != null && user.firstName.isNotEmpty ? user.firstName[0].toUpperCase() : 'A',
                style: TextStyle(color: theme.colorScheme.onPrimaryContainer, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Greeting + role badge
          Row(children: [
            Expanded(
              child: Text('$greeting${user != null ? ', ${user.firstName}' : ''} 👋',
                  style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFF1565C0).withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
              child: const Text('Admin', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
            ),
          ]),
          const SizedBox(height: 16),

          // System overview banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF1976D2)]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              const Icon(Icons.shield_outlined, color: Colors.white, size: 36),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('System Overview', style: TextStyle(color: Colors.white70, fontSize: 12)),
                Text('UGX ${_fmtShort(totalCollected)} total collected',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                Text('$totalTenants tenants · $totalProperties properties',
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ])),
            ]),
          ),
          const SizedBox(height: 20),

          // Stats grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.2,
            children: [
              _StatCard('Properties', '$totalProperties', Icons.apartment, const Color(0xFF1B5E20), onTap: () => context.go('/properties')),
              _StatCard('Tenants', '$totalTenants', Icons.people, const Color(0xFF1565C0), onTap: () => context.go('/tenants')),
              _StatCard('Occupied', '$occupied / $totalUnits', Icons.meeting_room, const Color(0xFF00695C), onTap: () => context.go('/properties')),
              _StatCard('Vacant', '$vacant', Icons.door_front_door, const Color(0xFF6A1B9A), onTap: () => context.go('/properties')),
              _StatCard('This Month', _fmtShort(collectedThisMonth), Icons.payments_rounded, const Color(0xFF00838F), onTap: () => context.go('/payments')),
              _StatCard('Owing', '$owingTenants', Icons.warning_amber_rounded, const Color(0xFFB71C1C), subtitle: 'Tenants', onTap: () => context.go('/payments')),
            ],
          ),
          const SizedBox(height: 20),

          // ── Expiring leases banner ───────────────────────────────────────
          ...() {
            final expiring = state.tenants.where((t) {
              try {
                final d = DateTime.parse(t.leaseEnd).difference(DateTime.now()).inDays;
                return d >= 0 && d <= 30;
              } catch (_) { return false; }
            }).toList();
            if (expiring.isEmpty) return <Widget>[];
            return [
              _LandlordLeaseExpiryBanner(tenants: expiring),
              const SizedBox(height: 20),
            ];
          }(),

          // Quick actions
          _SectionHeader('Quick Actions', Icons.flash_on_outlined),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              _QuickAction(Icons.person_add_outlined, 'Add Tenant', const Color(0xFF1565C0), () => context.go('/tenants')),
              const SizedBox(width: 10),
              _QuickAction(Icons.add_home_outlined, 'Add Property', const Color(0xFF1B5E20), () => context.go('/properties')),
              const SizedBox(width: 10),
              _QuickAction(Icons.receipt_long_outlined, 'Billing', const Color(0xFF00695C), () => context.go('/billing')),
              const SizedBox(width: 10),
              _QuickAction(Icons.payments_outlined, 'Payments', const Color(0xFF6A1B9A), () => context.go('/payments')),
              const SizedBox(width: 10),
              _QuickAction(Icons.bar_chart_outlined, 'Reports', const Color(0xFF00838F), () => context.go('/reports')),
              const SizedBox(width: 10),
              _QuickAction(Icons.build_outlined, 'Maintenance', const Color(0xFFE65100), () => context.go('/maintenance')),
            ]),
          ),
          const SizedBox(height: 20),

          // Outstanding rent
          if (owingTenants > 0) ...[
            _SectionHeader('Outstanding Rent', Icons.receipt_long_outlined),
            const SizedBox(height: 8),
            _OutstandingCard(
              amount: state.tenants.fold(0, (s, t) => s + state.balance(t.id)),
              count: owingTenants,
              onTap: () => context.go('/payments'),
            ),
            const SizedBox(height: 20),
          ],

          // Recent payments
          _SectionHeader('Recent Payments', Icons.history_rounded,
              action: TextButton(onPressed: () => context.go('/payments'), child: const Text('See all'))),
          const SizedBox(height: 8),
          recentPayments.isEmpty
              ? const _EmptyState('No payments recorded yet', Icons.payments_outlined)
              : Column(children: recentPayments.take(5).map((p) => _PaymentTile(p)).toList()),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
