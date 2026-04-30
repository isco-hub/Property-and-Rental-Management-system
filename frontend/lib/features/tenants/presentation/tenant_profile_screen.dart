import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_state.dart';

class TenantProfileScreen extends ConsumerWidget {
  final AppTenant tenant;
  const TenantProfileScreen({super.key, required this.tenant});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final theme = Theme.of(context);
    final balance = state.balance(tenant.id);
    final isPaid = state.isPaid(tenant.id);
    final statusColor = isPaid ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C);
    final history = state.payments.where((p) => p.tenantId == tenant.id).toList();

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: theme.colorScheme.primary,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [theme.colorScheme.primary, theme.colorScheme.primary.withOpacity(0.75)],
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        child: Text(tenant.name[0], style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                      const SizedBox(height: 10),
                      Text(tenant.name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      Text('${tenant.unitName} · ${tenant.propertyName}', style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Balance card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isPaid
                            ? [const Color(0xFF1B5E20), const Color(0xFF388E3C)]
                            : [const Color(0xFFB71C1C), const Color(0xFFE53935)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(isPaid ? Icons.check_circle_outline : Icons.warning_amber_rounded, color: Colors.white, size: 36),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(isPaid ? 'All Clear' : 'Outstanding Balance', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                            Text(isPaid ? 'UGX 0' : 'UGX ${_fmt(balance)}',
                                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                            Text(isPaid ? 'Rent up to date' : 'Overdue this month', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Personal info
                  _SectionTitle('Personal Info'),
                  const SizedBox(height: 10),
                  _InfoCard(children: [
                    _InfoRow(Icons.phone_outlined, 'Phone', tenant.phone),
                    if (tenant.email != null) _InfoRow(Icons.email_outlined, 'Email', tenant.email!),
                    if (tenant.nationalId != null) _InfoRow(Icons.badge_outlined, 'National ID', tenant.nationalId!),
                    _InfoRow(Icons.door_front_door_outlined, 'Unit', '${tenant.unitName} · ${tenant.propertyName}'),
                    _InfoRow(Icons.payments_outlined, 'Monthly Rent', 'UGX ${_fmt(tenant.rentAmount)}'),
                    _InfoRow(Icons.calendar_today_outlined, 'Lease', '${tenant.leaseStart} → ${tenant.leaseEnd}'),
                  ]),
                  const SizedBox(height: 20),

                  // Payment history
                  _SectionTitle('Payment History'),
                  const SizedBox(height: 10),
                  history.isEmpty
                      ? Container(
                          padding: const EdgeInsets.all(24),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceVariant.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text('No payments recorded yet'),
                        )
                      : _InfoCard(
                          children: history.map((p) {
                            return ListTile(
                              dense: true,
                              leading: CircleAvatar(
                                radius: 16,
                                backgroundColor: const Color(0xFF1B5E20).withOpacity(0.1),
                                child: const Icon(Icons.check, size: 14, color: Color(0xFF1B5E20)),
                              ),
                              title: Text('${p.date.day}/${p.date.month}/${p.date.year}',
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              subtitle: Text(p.method, style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant)),
                              trailing: Text('UGX ${_fmt(p.amount)}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1B5E20))),
                            );
                          }).toList(),
                        ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              icon: const Icon(Icons.payments_rounded),
              label: Text(
                isPaid ? 'Record Payment' : 'Collect  UGX ${_fmt(balance)}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: isPaid ? theme.colorScheme.primary : const Color(0xFFB71C1C),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => _showPaymentSheet(context, ref, state, balance),
            ),
          ),
        ),
      ),
    );
  }

  void _showPaymentSheet(BuildContext context, WidgetRef ref, AppState state, int balance) {
    final amountCtrl = TextEditingController(text: balance > 0 ? balance.toString() : tenant.rentAmount.toString());
    String method = 'MTN MoMo';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(ctx).colorScheme.outlineVariant, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              Text('Collect Payment — ${tenant.name}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (UGX)', prefixIcon: Icon(Icons.payments_outlined), border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: method,
                decoration: const InputDecoration(labelText: 'Payment Method', border: OutlineInputBorder()),
                items: ['MTN MoMo', 'Airtel Money', 'Cash', 'Bank Transfer']
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (v) => setS(() => method = v!),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Confirm Payment'),
                  onPressed: () {
                    final amount = int.tryParse(amountCtrl.text) ?? 0;
                    if (amount > 0) {
                      ref.read(appProvider.notifier).recordPaymentFromModel(AppPayment(
                        id: 'pay${DateTime.now().millisecondsSinceEpoch}',
                        tenantId: tenant.id,
                        tenantName: tenant.name,
                        unitName: tenant.unitName,
                        method: method,
                        amount: amount,
                        date: DateTime.now(),
                      ));
                    }
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Payment recorded for ${tenant.name}'), backgroundColor: const Color(0xFF1B5E20)),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);
  @override
  Widget build(BuildContext context) => Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold));
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});
  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Column(children: children),
      );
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

String _fmt(int n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}
