import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_state.dart';

const _green = Color(0xFF1B5E20);
const _red   = Color(0xFFB71C1C);
const _blue  = Color(0xFF1565C0);

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state   = ref.watch(appProvider);
    final theme   = Theme.of(context);
    final stats   = state.dashboardStats;

    // ── Summary numbers from live data ────────────────────────────────────────
    final totalCollected    = stats['total_collected']      as int? ?? 0;
    final collectedThisMonth= stats['collected_this_month'] as int? ?? 0;
    final totalUnits        = stats['total_units']          as int? ?? state.units.length;
    final occupiedUnits     = stats['occupied_units']       as int? ?? 0;
    final occupancyPct      = totalUnits == 0 ? 0 : (occupiedUnits / totalUnits * 100).round();

    // ── Monthly collections from dashboard stats ──────────────────────────────
    final monthly = (stats['monthly_collections'] as List?)
            ?.map((m) => (
                  month: (m['month'] as String).split(' ').first,
                  amount: (m['amount'] as num).toInt(),
                ))
            .toList() ??
        [];
    final maxMonthly = monthly.isEmpty
        ? 1
        : monthly.map((m) => m.amount).reduce((a, b) => a > b ? a : b);

    // ── Outstanding: tenants with unpaid invoices ─────────────────────────────
    final outstanding = state.invoices
        .where((i) => i.status == 'pending' || i.status == 'overdue')
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    final totalOutstanding = outstanding.fold(0, (s, i) => s + i.amount);

    // ── Occupancy per property ────────────────────────────────────────────────
    final occupancy = state.properties.map((p) {
      final total    = state.totalUnits(p.id);
      final occupied = state.occupiedCount(p.id);
      return (property: p.name, occupied: occupied, total: total);
    }).where((o) => o.total > 0).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => ref.read(appProvider.notifier).loadAll(),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [

                  // ── Summary cards ───────────────────────────────────────────
                  Row(children: [
                    Expanded(child: _SummaryCard('Total Collected', 'UGX ${_fmtShort(totalCollected)}', Icons.payments_rounded, _green)),
                    const SizedBox(width: 10),
                    Expanded(child: _SummaryCard('This Month', 'UGX ${_fmtShort(collectedThisMonth)}', Icons.calendar_today, _blue)),
                    const SizedBox(width: 10),
                    Expanded(child: _SummaryCard('Occupancy', '$occupancyPct%', Icons.people_alt, _blue)),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _SummaryCard('Outstanding', 'UGX ${_fmtShort(totalOutstanding)}', Icons.money_off, _red)),
                    const SizedBox(width: 10),
                    Expanded(child: _SummaryCard('Overdue', '${outstanding.where((i) => i.status == 'overdue').length}', Icons.warning_amber_rounded, _red)),
                    const SizedBox(width: 10),
                    Expanded(child: _SummaryCard('Vacant', '${totalUnits - occupiedUnits}', Icons.door_front_door_outlined, Colors.orange)),
                  ]),
                  const SizedBox(height: 24),

                  // ── 1. Monthly Income ───────────────────────────────────────
                  _SectionTitle('Monthly Income', Icons.bar_chart, _green),
                  const SizedBox(height: 10),
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: monthly.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: Text('No payment data yet')),
                          )
                        : Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: monthly.map((m) {
                                final pct = maxMonthly == 0 ? 0.0 : m.amount / maxMonthly;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(children: [
                                    SizedBox(
                                      width: 30,
                                      child: Text(m.month,
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: LinearProgressIndicator(
                                          value: pct,
                                          minHeight: 16,
                                          backgroundColor: theme.colorScheme.surfaceVariant,
                                          valueColor: const AlwaysStoppedAnimation(_green),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    SizedBox(
                                      width: 72,
                                      child: Text('UGX ${_fmtShort(m.amount)}',
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                    ),
                                  ]),
                                );
                              }).toList(),
                            ),
                          ),
                  ),
                  const SizedBox(height: 24),

                  // ── 2. Outstanding Balances ─────────────────────────────────
                  _SectionTitle('Outstanding Balances', Icons.warning_amber_rounded, _red),
                  const SizedBox(height: 10),
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: outstanding.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: Text('No outstanding balances 🎉')),
                          )
                        : Column(
                            children: outstanding.asMap().entries.map((e) {
                              final i = e.key;
                              final inv = e.value;
                              final isOverdue = inv.status == 'overdue';
                              return Column(children: [
                                ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: _red.withOpacity(0.1),
                                    child: Text(
                                      inv.tenantName.isNotEmpty ? inv.tenantName[0].toUpperCase() : '?',
                                      style: const TextStyle(color: _red, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  title: Text(inv.tenantName,
                                      style: const TextStyle(fontWeight: FontWeight.w600)),
                                  subtitle: Text('${inv.unitName} · ${inv.period}',
                                      style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text('UGX ${_fmt(inv.amount)}',
                                          style: const TextStyle(fontWeight: FontWeight.bold, color: _red, fontSize: 13)),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: (isOverdue ? _red : Colors.orange).withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(inv.status,
                                            style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: isOverdue ? _red : Colors.orange)),
                                      ),
                                    ],
                                  ),
                                ),
                                if (i < outstanding.length - 1)
                                  const Divider(height: 1, indent: 56),
                              ]);
                            }).toList(),
                          ),
                  ),
                  const SizedBox(height: 24),

                  // ── 3. Occupancy Rate ───────────────────────────────────────
                  _SectionTitle('Occupancy Rate', Icons.apartment, _blue),
                  const SizedBox(height: 10),
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: occupancy.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: Text('No properties yet')),
                          )
                        : Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: occupancy.map((p) {
                                final pct   = p.occupied / p.total;
                                final color = pct == 1.0 ? _green : pct >= 0.7 ? _blue : Colors.orange;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(p.property,
                                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                              overflow: TextOverflow.ellipsis),
                                        ),
                                        Text('${p.occupied}/${p.total}  ${(pct * 100).round()}%',
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value: pct,
                                        minHeight: 10,
                                        backgroundColor: theme.colorScheme.surfaceVariant,
                                        valueColor: AlwaysStoppedAnimation(color),
                                      ),
                                    ),
                                  ]),
                                );
                              }).toList(),
                            ),
                          ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}

// ── Widgets ───────────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _SummaryCard(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        color: color.withOpacity(0.08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
            Text(label, style: TextStyle(fontSize: 10, color: color.withOpacity(0.8))),
          ]),
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  const _SectionTitle(this.title, this.icon, this.color);

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Text(title,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface)),
      ]);
}

// ── Helpers ───────────────────────────────────────────────────────────────────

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
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).round()}K';
  return n.toString();
}
