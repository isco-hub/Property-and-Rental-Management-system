import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_state.dart';

class PropertyUnitsScreen extends ConsumerStatefulWidget {
  final String propertyId;
  final String propertyName;

  const PropertyUnitsScreen({super.key, required this.propertyId, required this.propertyName});

  @override
  ConsumerState<PropertyUnitsScreen> createState() => _PropertyUnitsScreenState();
}

class _PropertyUnitsScreenState extends ConsumerState<PropertyUnitsScreen> {
  UnitStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final theme = Theme.of(context);
    final units = state.unitsForProperty(widget.propertyId);
    final filtered = _filter == null ? units : units.where((u) => u.status == _filter).toList();

    int count(UnitStatus s) => units.where((u) => u.status == s).length;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.propertyName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text('${units.length} units · ${count(UnitStatus.occupied)} occupied',
                style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
        actions: [
          FilledButton.icon(
            onPressed: () => _showAddUnitSheet(),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Unit'),
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                _Chip('All', null, units.length, Colors.grey, _filter, (v) => setState(() => _filter = v)),
                const SizedBox(width: 8),
                _Chip('🟢 Occupied', UnitStatus.occupied, count(UnitStatus.occupied), const Color(0xFF1B5E20), _filter, (v) => setState(() => _filter = v)),
                const SizedBox(width: 8),
                _Chip('🔴 Vacant', UnitStatus.vacant, count(UnitStatus.vacant), const Color(0xFFB71C1C), _filter, (v) => setState(() => _filter = v)),
                const SizedBox(width: 8),
                _Chip('🔧 Maintenance', UnitStatus.maintenance, count(UnitStatus.maintenance), Colors.orange, _filter, (v) => setState(() => _filter = v)),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No units match filter'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => _UnitCard(
                      unit: filtered[i],
                      payments: state.payments.where((p) => p.tenantId == filtered[i].tenantId).toList(),
                      onAssign: () => _showAssignSheet(filtered[i]),
                      onEditRent: () => _showEditRentSheet(filtered[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _showAddUnitSheet() {
    final nameCtrl = TextEditingController();
    final rentCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Handle(),
              const SizedBox(height: 16),
              const Text('Add Unit', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Unit Name (e.g. Unit C1)', border: OutlineInputBorder()),
                validator: (v) => v!.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: rentCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Rent Amount (UGX)', prefixIcon: Icon(Icons.payments_outlined), border: OutlineInputBorder()),
                validator: (v) => v!.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  icon: const Icon(Icons.check),
                  label: const Text('Add Unit'),
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    ref.read(appProvider.notifier).addUnitFromModel(AppUnit(
                      id: 'u${DateTime.now().millisecondsSinceEpoch}',
                      name: nameCtrl.text.trim(),
                      propertyId: widget.propertyId,
                      rentAmount: int.tryParse(rentCtrl.text) ?? 0,
                    ));
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAssignSheet(AppUnit unit) {
    final nameCtrl  = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final idCtrl    = TextEditingController();
    final emergencyCtrl = TextEditingController();
    final formKey   = GlobalKey<FormState>();
    DateTime leaseStart = DateTime.now();
    DateTime leaseEnd   = DateTime.now().add(const Duration(days: 365));

    String _fmt(DateTime d) => '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Handle(),
                  const SizedBox(height: 12),
                  Text('Assign Tenant — ${unit.name}',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline), border: OutlineInputBorder()),
                    validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone (+256...)', prefixIcon: Icon(Icons.phone_outlined), border: OutlineInputBorder()),
                    validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email (optional)', prefixIcon: Icon(Icons.email_outlined), border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: idCtrl,
                    decoration: const InputDecoration(labelText: 'National ID (optional)', prefixIcon: Icon(Icons.badge_outlined), border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  // Lease date pickers
                  Row(children: [
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final d = await showDatePicker(context: ctx, initialDate: leaseStart,
                              firstDate: DateTime(2020), lastDate: DateTime(2035));
                          if (d != null) setS(() => leaseStart = d);
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Lease Start', border: OutlineInputBorder()),
                          child: Text(_fmt(leaseStart)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final d = await showDatePicker(context: ctx, initialDate: leaseEnd,
                              firstDate: DateTime(2020), lastDate: DateTime(2035));
                          if (d != null) setS(() => leaseEnd = d);
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Lease End', border: OutlineInputBorder()),
                          child: Text(_fmt(leaseEnd)),
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.check),
                      label: const Text('Assign Tenant'),
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        Navigator.pop(ctx);
                        try {
                          await ref.read(appProvider.notifier).assignTenantToUnit({
                            'unit_id': unit.id,
                            'full_name': nameCtrl.text.trim(),
                            'phone': phoneCtrl.text.trim(),
                            'email': emailCtrl.text.trim(),
                            'national_id': idCtrl.text.trim(),
                            'start_date': _fmt(leaseStart),
                            'end_date': _fmt(leaseEnd),
                            'monthly_rent': unit.rentAmount,
                            'deposit_amount': unit.rentAmount,
                          });
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${nameCtrl.text.trim()} assigned to ${unit.name}'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                            );
                          }
                        }
                      },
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

  void _showEditRentSheet(AppUnit unit) {
    final rentCtrl = TextEditingController(text: unit.rentAmount.toString());
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Handle(),
              const SizedBox(height: 12),
              Text('Edit Rent — ${unit.name}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Current: UGX ${_fmt(unit.rentAmount)}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 16),
              TextFormField(
                controller: rentCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'New Rent (UGX)', prefixIcon: Icon(Icons.payments_outlined), border: OutlineInputBorder()),
                validator: (v) => (v!.isEmpty || int.tryParse(v) == null) ? 'Enter valid amount' : null,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save Rent'),
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    unit.rentAmount; // read before mutate
                    final updated = AppUnit(
                      id: unit.id, name: unit.name, propertyId: unit.propertyId,
                      rentAmount: int.parse(rentCtrl.text),
                      status: unit.status, tenantId: unit.tenantId,
                      tenantName: unit.tenantName, tenantPhone: unit.tenantPhone,
                      leaseStart: unit.leaseStart, leaseEnd: unit.leaseEnd,
                    );
                    ref.read(appProvider.notifier).updateUnit(updated);
                    Navigator.pop(ctx);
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

// ── Unit Card ─────────────────────────────────────────────────────────────────
class _UnitCard extends StatelessWidget {
  final AppUnit unit;
  final List<AppPayment> payments;
  final VoidCallback onAssign;
  final VoidCallback onEditRent;

  const _UnitCard({required this.unit, required this.payments, required this.onAssign, required this.onEditRent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (statusColor, statusIcon, statusLabel) = switch (unit.status) {
      UnitStatus.occupied    => (const Color(0xFF1B5E20), '🟢', 'Occupied'),
      UnitStatus.vacant      => (const Color(0xFFB71C1C), '🔴', 'Vacant'),
      UnitStatus.maintenance => (Colors.orange,           '🔧', 'Maintenance'),
    };

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: statusColor.withOpacity(0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                  child: Text(statusIcon, style: const TextStyle(fontSize: 18)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(unit.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Text(
                        unit.status == UnitStatus.occupied ? unit.tenantName ?? '—' : statusLabel,
                        style: TextStyle(fontSize: 12, color: unit.status == UnitStatus.occupied ? theme.colorScheme.onSurfaceVariant : statusColor),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('UGX ${_fmt(unit.rentAmount)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: theme.colorScheme.primary)),
                    Text('/ month', style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ],
            ),
            if (unit.status == UnitStatus.occupied && unit.leaseStart != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: theme.colorScheme.surfaceVariant, borderRadius: BorderRadius.circular(8)),
                child: Text('Lease: ${unit.leaseStart} → ${unit.leaseEnd}', style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant)),
              ),
            ],
            // Payment history inline
            if (payments.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Text('Recent Payments', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurfaceVariant)),
              const SizedBox(height: 4),
              ...payments.take(2).map((p) => Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${p.date.day}/${p.date.month}/${p.date.year} · ${p.method}', style: const TextStyle(fontSize: 11)),
                        Text('UGX ${_fmt(p.amount)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
                      ],
                    ),
                  )),
            ],
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                _ActionBtn(icon: Icons.person_add_outlined, label: unit.status == UnitStatus.occupied ? 'Reassign' : 'Assign', color: const Color(0xFF1565C0), onTap: onAssign),
                const SizedBox(width: 8),
                _ActionBtn(icon: Icons.edit_outlined, label: 'Edit Rent', color: const Color(0xFF6A1B9A), onTap: onEditRent),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionBtn({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 15, color: color),
          label: Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 8),
            side: BorderSide(color: color.withOpacity(0.4)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      );
}

class _Chip extends StatelessWidget {
  final String label;
  final UnitStatus? value;
  final int count;
  final Color color;
  final UnitStatus? selected;
  final ValueChanged<UnitStatus?> onTap;
  const _Chip(this.label, this.value, this.count, this.color, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == value;
    return GestureDetector(
      onTap: () => onTap(isSelected ? null : value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? color : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text('$label  $count', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : color)),
      ),
    );
  }
}

class _Handle extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
        child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(context).colorScheme.outlineVariant, borderRadius: BorderRadius.circular(2))),
      );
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
