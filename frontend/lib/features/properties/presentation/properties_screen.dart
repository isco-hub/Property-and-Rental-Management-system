import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/app_state.dart';

class PropertiesScreen extends ConsumerStatefulWidget {
  const PropertiesScreen({super.key});

  @override
  ConsumerState<PropertiesScreen> createState() => _PropertiesScreenState();
}

class _PropertiesScreenState extends ConsumerState<PropertiesScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final theme = Theme.of(context);

    final filtered = state.properties
        .where((p) =>
            p.name.toLowerCase().contains(_search.toLowerCase()) ||
            p.location.toLowerCase().contains(_search.toLowerCase()))
        .toList();

    final totalVacant = state.properties.fold(
      0,
      (s, p) => s + state.unitsForProperty(p.id).where((u) => u.status == UnitStatus.vacant).length,
    );

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        title: const Text('Properties', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          FilledButton.icon(
            onPressed: () => _showAddSheet(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Property'),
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
                hintText: 'Search properties…',
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                filled: true,
                fillColor: theme.colorScheme.surfaceVariant,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _Chip('${state.properties.length} Properties', Icons.apartment, theme.colorScheme.primary),
                const SizedBox(width: 8),
                _Chip('$totalVacant Vacant', Icons.door_front_door_outlined, Colors.orange),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No properties found'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final p = filtered[i];
                      final total    = state.totalUnits(p.id);
                      final occupied = state.occupiedCount(p.id);
                      final pct      = total == 0 ? 0.0 : occupied / total;
                      return _PropertyCard(
                        property: p,
                        total: total,
                        occupied: occupied,
                        pct: pct,
                        onTap: () => context.go('/properties/${p.id}', extra: p.name),
                        onEdit: () => _showEditSheet(context, p),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showEditSheet(BuildContext context, AppProperty property) {
    final nameCtrl     = TextEditingController(text: property.name);
    final locationCtrl = TextEditingController(text: property.location);
    final unitsCtrl    = TextEditingController(text: property.totalUnits.toString());
    final formKey      = GlobalKey<FormState>();
    String type        = property.type[0].toUpperCase() + property.type.substring(1);
    const validTypes   = ['Apartment', 'House', 'Commercial', 'Hostel'];
    if (!validTypes.contains(type)) type = 'Apartment';

    showDialog(
      context: context,
      builder: (ctx) {
        bool saving    = false;
        String? error;
        return StatefulBuilder(
          builder: (ctx, setS) {
            return AlertDialog(
              title: const Text('Edit Property', style: TextStyle(fontWeight: FontWeight.bold)),
              insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              content: SizedBox(
                width: 420,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(labelText: 'Property Name', border: OutlineInputBorder()),
                        validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: locationCtrl,
                        decoration: const InputDecoration(labelText: 'Location', prefixIcon: Icon(Icons.location_on_outlined), border: OutlineInputBorder()),
                        validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: unitsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Number of Units', prefixIcon: Icon(Icons.door_front_door_outlined), border: OutlineInputBorder()),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          if ((int.tryParse(v.trim()) ?? 0) < 1) return 'Enter at least 1';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: type,
                        decoration: const InputDecoration(labelText: 'Type', border: OutlineInputBorder()),
                        items: validTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                        onChanged: (v) => setS(() => type = v!),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 10),
                        Text(error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  icon: saving
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check, size: 18),
                  label: Text(saving ? 'Saving…' : 'Save Changes'),
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setS(() { saving = true; error = null; });
                          final ok = await ref.read(appProvider.notifier).updateProperty(property.id, {
                            'name': nameCtrl.text.trim(),
                            'address': locationCtrl.text.trim(),
                            'property_type': type.toLowerCase(),
                            'total_units': int.parse(unitsCtrl.text.trim()),
                          });
                          if (ctx.mounted) {
                            if (ok) {
                              Navigator.pop(ctx);
                            } else {
                              setS(() { saving = false; error = 'Failed to save. Please try again.'; });
                            }
                          }
                        },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAddSheet(BuildContext context) {
    final nameCtrl     = TextEditingController();
    final locationCtrl = TextEditingController();
    final unitsCtrl    = TextEditingController();
    final formKey      = GlobalKey<FormState>();
    String type        = 'Apartment';

    showDialog(
      context: context,
      builder: (ctx) {
        bool saving    = false;
        String? error;
        return StatefulBuilder(
          builder: (ctx, setS) {
            return AlertDialog(
              title: const Text('Add Property', style: TextStyle(fontWeight: FontWeight.bold)),
              insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              content: SizedBox(
                width: 420,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Property Name', border: OutlineInputBorder()),
                        validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: locationCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Location',
                            prefixIcon: Icon(Icons.location_on_outlined),
                            border: OutlineInputBorder()),
                        validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: unitsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Number of Units',
                            prefixIcon: Icon(Icons.door_front_door_outlined),
                            border: OutlineInputBorder()),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          if ((int.tryParse(v.trim()) ?? 0) < 1) return 'Enter at least 1';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: type,
                        decoration: const InputDecoration(
                            labelText: 'Type', border: OutlineInputBorder()),
                        items: ['Apartment', 'House', 'Commercial', 'Hostel']
                            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) => setS(() => type = v!),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 10),
                        Text(error!,
                            style: const TextStyle(color: Colors.red, fontSize: 13)),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  icon: saving
                      ? const SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check, size: 18),
                  label: Text(saving ? 'Saving…' : 'Save Property'),
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setS(() { saving = true; error = null; });
                          try {
                            await ref.read(appProvider.notifier).addPropertyFromModel(
                              AppProperty(
                                id: '',
                                name: nameCtrl.text.trim(),
                                location: locationCtrl.text.trim(),
                                type: type.toLowerCase(),
                                totalUnits: int.parse(unitsCtrl.text.trim()),
                              ),
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                          } catch (e) {
                            setS(() {
                              saving = false;
                              error  = 'Failed to save. Please try again.';
                            });
                          }
                        },
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// ── Property Card ─────────────────────────────────────────────────────────────

class _PropertyCard extends ConsumerWidget {
  final AppProperty property;
  final int total, occupied;
  final double pct;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  const _PropertyCard({
    required this.property,
    required this.total,
    required this.occupied,
    required this.pct,
    required this.onTap,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme       = Theme.of(context);
    final statusColor = pct == 1.0
        ? const Color(0xFF1B5E20)
        : pct >= 0.7
            ? const Color(0xFF1565C0)
            : Colors.orange;
    final statusLabel = pct == 1.0 ? 'Full' : pct >= 0.7 ? 'Mostly Occupied' : 'Has Vacancies';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10)),
                    child: Icon(Icons.apartment,
                        color: theme.colorScheme.onPrimaryContainer, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(property.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        Row(
                          children: [
                            Icon(Icons.location_on_outlined,
                                size: 12, color: theme.colorScheme.onSurfaceVariant),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Text(property.location,
                                  style: TextStyle(
                                      fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(statusLabel,
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600, color: statusColor)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Stat('Total',    total,            theme.colorScheme.onSurface),
                const SizedBox(width: 16),
                _Stat('Occupied', occupied,         const Color(0xFF1565C0)),
                const SizedBox(width: 16),
                _Stat('Vacant',   total - occupied, Colors.orange),
                const Spacer(),
                Text(property.type,
                    style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 6,
                backgroundColor: theme.colorScheme.surfaceVariant,
                valueColor: AlwaysStoppedAnimation(statusColor),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: const Text('Edit'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (dlgCtx) => AlertDialog(
                        title: const Text('Delete Property'),
                        content: Text('Delete "${property.name}"? All units and data will be removed. This cannot be undone.'),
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
                      final ok = await ref.read(appProvider.notifier).deleteProperty(property.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(ok ? 'Property deleted' : 'Failed to delete property'),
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
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.chevron_right, size: 15),
                  label: const Text('View units'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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

// ── Small widgets ─────────────────────────────────────────────────────────────

class _Stat extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _Stat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$value', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
          Text(label,
              style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      );
}

class _Chip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const _Chip(this.label, this.icon, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration:
            BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      );
}

class _Handle extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2)),
        ),
      );
}
