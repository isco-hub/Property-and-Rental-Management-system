import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/providers/auth_provider.dart';

class MaintenanceScreen extends ConsumerWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final requests = state.maintenanceRequests;
    final theme = Theme.of(context);

    final open       = requests.where((r) => r.status == 'open').length;
    final inProgress = requests.where((r) => r.status == 'in_progress').length;
    final resolved   = requests.where((r) => r.status == 'resolved').length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Maintenance', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        actions: [
          FilledButton.icon(
            onPressed: () => _showAddSheet(context, ref, state),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('New Request'),
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(children: [
            _Chip('Open', open, Colors.orange),
            const SizedBox(width: 8),
            _Chip('In Progress', inProgress, Colors.blue),
            const SizedBox(width: 8),
            _Chip('Resolved', resolved, Colors.green),
          ]),
        ),
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : requests.isEmpty
                  ? Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.build_outlined, size: 48, color: theme.colorScheme.onSurfaceVariant),
                        const SizedBox(height: 8),
                        Text('No maintenance requests', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                      ]),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: requests.length,
                      itemBuilder: (_, i) => _RequestCard(
                        request: requests[i],
                        onResolve: requests[i].status != 'resolved'
                            ? () => ref.read(appProvider.notifier).resolveMaintenanceRequest(requests[i].id)
                            : null,
                      ),
                    ),
        ),
      ]),
    );
  }

  void _showAddSheet(BuildContext context, WidgetRef ref, AppState state) {
    final titleCtrl = TextEditingController();
    final descCtrl  = TextEditingController();
    final formKey   = GlobalKey<FormState>();
    String priority = 'medium';

    final userId = ref.read(authProvider).user?.id;
    final myTenant = state.tenants.where((t) => t.id == userId).firstOrNull;
    final isTenant = myTenant != null;
    String? selectedUnitId = isTenant ? myTenant.unitId : null;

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
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(child: Container(width: 40, height: 4,
                    decoration: BoxDecoration(color: Theme.of(ctx).colorScheme.outlineVariant, borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 16),
                const Text('New Maintenance Request', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                if (isTenant)
                  InputDecorator(
                    decoration: const InputDecoration(labelText: 'Unit', prefixIcon: Icon(Icons.door_front_door_outlined), border: OutlineInputBorder()),
                    child: Text('${myTenant.unitName} · ${myTenant.propertyName}',
                        style: const TextStyle(fontSize: 14)),
                  )
                else
                  DropdownButtonFormField<String>(
                    value: selectedUnitId,
                    decoration: const InputDecoration(labelText: 'Unit', prefixIcon: Icon(Icons.door_front_door_outlined), border: OutlineInputBorder()),
                    items: state.units.map((u) => DropdownMenuItem(value: u.id, child: Text(u.name))).toList(),
                    onChanged: (v) => setS(() => selectedUnitId = v),
                    validator: (v) => v == null ? 'Select a unit' : null,
                  ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Issue Title', border: OutlineInputBorder()),
                  validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
                  validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: priority,
                  decoration: const InputDecoration(labelText: 'Priority', border: OutlineInputBorder()),
                  items: ['low', 'medium', 'high', 'urgent']
                      .map((p) => DropdownMenuItem(value: p, child: Text(p[0].toUpperCase() + p.substring(1))))
                      .toList(),
                  onChanged: (v) => setS(() => priority = v!),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.check),
                    label: const Text('Submit Request'),
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      Navigator.pop(ctx);
                      await ref.read(appProvider.notifier).addMaintenanceRequest({
                        'unit': selectedUnitId,
                        'title': titleCtrl.text.trim(),
                        'description': descCtrl.text.trim(),
                        'priority': priority,
                      });
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Request submitted'), backgroundColor: Colors.green),
                        );
                      }
                    },
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final MaintenanceRequest request;
  final VoidCallback? onResolve;
  const _RequestCard({required this.request, this.onResolve});

  (Color, IconData) get _style => switch (request.status) {
        'open'        => (Colors.orange,           Icons.schedule),
        'in_progress' => (Colors.blue,             Icons.autorenew),
        'resolved'    => (Colors.green,            Icons.check_circle_outline),
        _             => (Colors.grey,             Icons.help_outline),
      };

  (Color, IconData) get _priority => switch (request.priority) {
        'urgent' => (Colors.red,    Icons.priority_high),
        'high'   => (Colors.orange, Icons.arrow_upward),
        'medium' => (Colors.blue,   Icons.remove),
        _        => (Colors.grey,   Icons.arrow_downward),
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (sColor, sIcon) = _style;
    final (pColor, pIcon) = _priority;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: sColor.withOpacity(0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(radius: 20, backgroundColor: sColor.withOpacity(0.1),
                child: Icon(sIcon, color: sColor, size: 18)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(request.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Text('${request.unitName} · ${request.propertyName}',
                  style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: pColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(pIcon, size: 12, color: pColor),
                const SizedBox(width: 4),
                Text(request.priority, style: TextStyle(fontSize: 11, color: pColor, fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          Text(request.description, style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface)),
          const SizedBox(height: 8),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: sColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Text(request.status.replaceAll('_', ' '),
                  style: TextStyle(fontSize: 11, color: sColor, fontWeight: FontWeight.w600)),
            ),
            const Spacer(),
            if (onResolve != null)
              TextButton.icon(
                onPressed: onResolve,
                icon: const Icon(Icons.check, size: 14),
                label: const Text('Resolve', style: TextStyle(fontSize: 12)),
              ),
          ]),
        ]),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _Chip(this.label, this.count, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
        child: Text('$label  $count',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
      );
}
