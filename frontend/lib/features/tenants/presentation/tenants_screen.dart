import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/app_state.dart';

class TenantsScreen extends ConsumerStatefulWidget {
  const TenantsScreen({super.key});

  @override
  ConsumerState<TenantsScreen> createState() => _TenantsScreenState();
}

class _TenantsScreenState extends ConsumerState<TenantsScreen> {
  String _search = '';
  String _filter = 'All'; // All | Paid | Owing

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final theme = Theme.of(context);

    final tenants = state.tenants.where((t) {
      final matchSearch = t.name.toLowerCase().contains(_search.toLowerCase()) ||
          t.phone.contains(_search) ||
          t.unitName.toLowerCase().contains(_search.toLowerCase());
      final isPaid = state.isPaid(t.id);
      final matchFilter = _filter == 'All' || (_filter == 'Paid' && isPaid) || (_filter == 'Owing' && !isPaid);
      return matchSearch && matchFilter;
    }).toList();

    final paidCount  = state.tenants.where((t) => state.isPaid(t.id)).length;
    final owingCount = state.tenants.where((t) => !state.isPaid(t.id)).length;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        title: const Text('Tenants', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          FilledButton.icon(
            onPressed: () => _showAddSheet(),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Tenant'),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: 'Search by name, phone or unit…',
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                filled: true,
                fillColor: theme.colorScheme.surfaceVariant,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                _FilterChip('All', state.tenants.length, Colors.grey, _filter, (v) => setState(() => _filter = v)),
                const SizedBox(width: 8),
                _FilterChip('Paid', paidCount, const Color(0xFF1B5E20), _filter, (v) => setState(() => _filter = v)),
                const SizedBox(width: 8),
                _FilterChip('Owing', owingCount, const Color(0xFFB71C1C), _filter, (v) => setState(() => _filter = v)),
              ],
            ),
          ),
          Expanded(
            child: tenants.isEmpty
                ? const Center(child: Text('No tenants found'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: tenants.length,
                    itemBuilder: (_, i) {
                      final t = tenants[i];
                      final bal = state.balance(t.id);
                      final isPaid = state.isPaid(t.id);
                      return _TenantCard(
                        tenant: t,
                        balance: bal,
                        isPaid: isPaid,
                        onTap: () => context.go('/tenants/${t.id}', extra: t),
                        onEdit: () => _showEditSheet(t),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showEditSheet(AppTenant tenant) {
    final nameCtrl  = TextEditingController(text: tenant.name);
    final phoneCtrl = TextEditingController(text: tenant.phone);
    final emailCtrl = TextEditingController(text: tenant.email ?? '');
    final rentCtrl  = TextEditingController(text: tenant.rentAmount.toString());
    final idCtrl    = TextEditingController(text: tenant.nationalId ?? '');
    final leaseStartCtrl = TextEditingController(text: tenant.leaseStart);
    final leaseEndCtrl   = TextEditingController(text: tenant.leaseEnd);
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Handle(),
                const SizedBox(height: 16),
                const Text('Edit Tenant', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextFormField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline), border: OutlineInputBorder()), validator: (v) => v!.trim().isEmpty ? 'Required' : null),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: TextFormField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone', prefixIcon: Icon(Icons.phone_outlined), border: OutlineInputBorder()), validator: (v) => v!.trim().isEmpty ? 'Required' : null)),
                  const SizedBox(width: 12),
                  Expanded(child: TextFormField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email (optional)', border: OutlineInputBorder()))),
                ]),
                const SizedBox(height: 12),
                TextFormField(controller: rentCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Rent (UGX)', prefixIcon: Icon(Icons.payments_outlined), border: OutlineInputBorder()), validator: (v) => v!.trim().isEmpty ? 'Required' : null),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: TextFormField(controller: leaseStartCtrl, decoration: const InputDecoration(labelText: 'Lease Start', border: OutlineInputBorder()))),
                  const SizedBox(width: 12),
                  Expanded(child: TextFormField(controller: leaseEndCtrl, decoration: const InputDecoration(labelText: 'Lease End', border: OutlineInputBorder()))),
                ]),
                const SizedBox(height: 12),
                TextFormField(controller: idCtrl, decoration: const InputDecoration(labelText: 'National ID (optional)', prefixIcon: Icon(Icons.badge_outlined), border: OutlineInputBorder())),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.check),
                    label: const Text('Save Changes'),
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      Navigator.pop(ctx);
                      final ok = await ref.read(appProvider.notifier).updateTenant(tenant.id, {
                        'full_name': nameCtrl.text.trim(),
                        'phone': phoneCtrl.text.trim(),
                        'email': emailCtrl.text.trim(),
                        'national_id': idCtrl.text.trim(),
                        'start_date': leaseStartCtrl.text.trim(),
                        'end_date': leaseEndCtrl.text.trim(),
                        'monthly_rent': int.tryParse(rentCtrl.text) ?? tenant.rentAmount,
                      });
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(ok ? 'Tenant updated' : 'Failed to update tenant'),
                          backgroundColor: ok ? const Color(0xFF1B5E20) : Colors.grey,
                        ));
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddSheet() {
    final nameCtrl  = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final rentCtrl  = TextEditingController();
    final idCtrl    = TextEditingController();
    final formKey   = GlobalKey<FormState>();
    String? selectedUnitId;
    DateTime leaseStart = DateTime.now();
    DateTime leaseEnd   = DateTime.now().add(const Duration(days: 365));

    String _fmtDate(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        final state = ref.read(appProvider);
        final vacantUnits = state.units.where((u) => u.status == UnitStatus.vacant).toList();

        return StatefulBuilder(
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
                    const SizedBox(height: 16),
                    const Text('Add Tenant', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),

                    // Full name
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline), border: OutlineInputBorder()),
                      validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),

                    // Phone + Email
                    Row(children: [
                      Expanded(child: TextFormField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Phone (+256...)', prefixIcon: Icon(Icons.phone_outlined), border: OutlineInputBorder()),
                        validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                      )),
                      const SizedBox(width: 12),
                      Expanded(child: TextFormField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Email (optional)', border: OutlineInputBorder()),
                      )),
                    ]),
                    const SizedBox(height: 12),

                    // National ID — highlighted as important
                    TextFormField(
                      controller: idCtrl,
                      decoration: InputDecoration(
                        labelText: 'National ID',
                        hintText: 'e.g. CM90012345XXXX',
                        prefixIcon: const Icon(Icons.badge_outlined),
                        border: const OutlineInputBorder(),
                        helperText: 'Recommended for real tenants — leave blank to auto-generate',
                        helperStyle: TextStyle(color: Colors.orange.shade700, fontSize: 11),
                        suffixIcon: idCtrl.text.trim().isEmpty
                            ? Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700, size: 18)
                            : const Icon(Icons.check_circle_outline, color: Color(0xFF1B5E20), size: 18),
                      ),
                      onChanged: (_) => setS(() {}),
                    ),
                    const SizedBox(height: 12),

                    // Unit picker
                    DropdownButtonFormField<String>(
                      value: selectedUnitId,
                      decoration: const InputDecoration(labelText: 'Assign Unit', prefixIcon: Icon(Icons.door_front_door_outlined), border: OutlineInputBorder()),
                      items: vacantUnits.map((u) {
                        final prop = state.properties.firstWhere((p) => p.id == u.propertyId,
                            orElse: () => AppProperty(id: '', name: 'Unknown', location: '', type: ''));
                        return DropdownMenuItem(value: u.id, child: Text('${u.name} · ${prop.name}', overflow: TextOverflow.ellipsis));
                      }).toList(),
                      onChanged: (v) => setS(() {
                        selectedUnitId = v;
                        final u = vacantUnits.firstWhere((u) => u.id == v);
                        rentCtrl.text = u.rentAmount.toString();
                      }),
                      validator: (v) => v == null ? 'Select a unit' : null,
                    ),
                    const SizedBox(height: 12),

                    // Rent
                    TextFormField(
                      controller: rentCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Monthly Rent (UGX)', prefixIcon: Icon(Icons.payments_outlined), border: OutlineInputBorder()),
                      validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),

                    // Lease date pickers
                    Row(children: [
                      Expanded(child: InkWell(
                        onTap: () async {
                          final d = await showDatePicker(context: ctx, initialDate: leaseStart,
                              firstDate: DateTime(2020), lastDate: DateTime(2035));
                          if (d != null) setS(() => leaseStart = d);
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Lease Start', prefixIcon: Icon(Icons.event_outlined), border: OutlineInputBorder()),
                          child: Text(_fmtDate(leaseStart), style: const TextStyle(fontSize: 14)),
                        ),
                      )),
                      const SizedBox(width: 12),
                      Expanded(child: InkWell(
                        onTap: () async {
                          final d = await showDatePicker(context: ctx, initialDate: leaseEnd,
                              firstDate: DateTime(2020), lastDate: DateTime(2035));
                          if (d != null) setS(() => leaseEnd = d);
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Lease End', prefixIcon: Icon(Icons.event_busy_outlined), border: OutlineInputBorder()),
                          child: Text(_fmtDate(leaseEnd), style: const TextStyle(fontSize: 14)),
                        ),
                      )),
                    ]),
                    const SizedBox(height: 20),

                    // Submit
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Add Tenant'),
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          Navigator.pop(ctx);
                          try {
                            await ref.read(appProvider.notifier).assignTenantToUnit({
                              'unit_id': selectedUnitId,
                              'full_name': nameCtrl.text.trim(),
                              'phone': phoneCtrl.text.trim(),
                              'email': emailCtrl.text.trim(),
                              'national_id': idCtrl.text.trim(),
                              'start_date': _fmtDate(leaseStart),
                              'end_date': _fmtDate(leaseEnd),
                              'monthly_rent': int.tryParse(rentCtrl.text) ?? 0,
                              'deposit_amount': int.tryParse(rentCtrl.text) ?? 0,
                            });
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('${nameCtrl.text.trim()} added successfully'), backgroundColor: const Color(0xFF1B5E20)),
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
        );
      },
    );
  }
}

class _TenantCard extends ConsumerWidget {
  final AppTenant tenant;
  final int balance;
  final bool isPaid;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  const _TenantCard({required this.tenant, required this.balance, required this.isPaid, required this.onTap, required this.onEdit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final statusColor = isPaid ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: statusColor.withOpacity(0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tappable info row
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: statusColor.withOpacity(0.1),
                    child: Text(tenant.name[0], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: statusColor)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tenant.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        Text(tenant.phone, style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
                        Text('${tenant.unitName} · ${tenant.propertyName}', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant), overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                        child: Text(isPaid ? '✅ Paid' : '⚠️ Owing', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isPaid ? 'UGX ${_fmt(tenant.rentAmount)}' : 'Bal: UGX ${_fmt(balance)}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: statusColor),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Action buttons
            Row(
              children: [
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: const Text('Edit'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF1565C0),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (dlgCtx) => AlertDialog(
                        title: const Text('Delete Tenant'),
                        content: Text('Remove ${tenant.name} from the system? This cannot be undone.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(dlgCtx, false), child: const Text('Cancel')),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB71C1C)),
                            onPressed: () => Navigator.pop(dlgCtx, true),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      final ok = await ref.read(appProvider.notifier).deleteTenant(tenant.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(ok ? 'Tenant deleted' : 'Failed to delete tenant'),
                          backgroundColor: ok ? const Color(0xFFB71C1C) : Colors.grey,
                        ));
                      }
                    }
                  },
                  icon: const Icon(Icons.delete_outline, size: 15),
                  label: const Text('Delete'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFB71C1C),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.chevron_right, size: 15),
                  label: const Text('View profile'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final String selected;
  final ValueChanged<String> onTap;
  const _FilterChip(this.label, this.count, this.color, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == label;
    return GestureDetector(
      onTap: () => onTap(label),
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
