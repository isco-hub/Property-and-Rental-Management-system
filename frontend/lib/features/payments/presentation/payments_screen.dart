import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/receipt_service.dart';

class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String _selectedMethod = 'Cash';
  String _filter = 'This Month';
  AppTenant? _selectedTenant;

  static const _methods = ['Cash', 'Mobile Money', 'MTN MoMo', 'Airtel Money', 'Bank'];

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _recordPayment() {
    if (!_formKey.currentState!.validate() || _selectedTenant == null) return;
    final amount = int.tryParse(_amountController.text.replaceAll(',', '')) ?? 0;
    ref.read(appProvider.notifier).recordPaymentFromModel(AppPayment(
      id: 'pay${DateTime.now().millisecondsSinceEpoch}',
      tenantId: _selectedTenant!.id,
      tenantName: _selectedTenant!.name,
      unitName: _selectedTenant!.unitName,
      method: _selectedMethod,
      amount: amount,
      date: _selectedDate,
    ));
    setState(() {
      _amountController.clear();
      _selectedDate = DateTime.now();
      _selectedMethod = 'Cash';
      _selectedTenant = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Payment recorded'), backgroundColor: Color(0xFF1B5E20)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final theme = Theme.of(context);
    final authState = ref.watch(authProvider);
    final isTenant = authState.isTenant;
    final myTenant = isTenant
        ? state.tenants.where((t) => t.id == authState.user?.id).firstOrNull
        : null;

    final allPayments = isTenant && myTenant != null
        ? state.payments.where((p) => p.tenantId == myTenant.id).toList()
        : state.payments;
    final filtered = _filter == 'This Month'
        ? allPayments.where((p) => p.date.month == DateTime.now().month && p.date.year == DateTime.now().year).toList()
        : allPayments;

    final totalThisMonth = filtered.where((p) => p.status == 'Completed').fold(0, (s, p) => s + p.amount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payments', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Summary ──────────────────────────────────────────────
            Row(
              children: [
                Expanded(child: _SummaryCard('Collected', 'UGX ${_fmt(totalThisMonth)}', Icons.check_circle_outline, const Color(0xFF1B5E20))),
                const SizedBox(width: 12),
                if (!isTenant)
                  Expanded(child: _SummaryCard('Owing Tenants', '${state.tenants.where((t) => !state.isPaid(t.id)).length}', Icons.warning_amber_rounded, const Color(0xFFB71C1C))),
              ],
            ),
            const SizedBox(height: 20),

            // ── Record Payment (landlord/admin only) ──────────────────
            if (!isTenant) ...[
              Text('Record Payment', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Card(
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      // Tenant dropdown from real list
                      DropdownButtonFormField<AppTenant>(
                        value: _selectedTenant,
                        decoration: const InputDecoration(labelText: 'Tenant', prefixIcon: Icon(Icons.person_outline), border: OutlineInputBorder()),
                        items: state.tenants.map((t) {
                          final bal = state.balance(t.id);
                          final isPaid = state.isPaid(t.id);
                          final statusColor = isPaid ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C);
                          return DropdownMenuItem(
                            value: t,
                            child: Text(
                              '${t.name} · ${t.unitName}  |  ${isPaid ? 'Paid' : 'UGX ${_fmt(bal)}'}',
                              style: TextStyle(
                                fontSize: 13,
                                color: isPaid ? null : statusColor,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (v) {
                          setState(() {
                            _selectedTenant = v;
                            if (v != null) {
                              final bal = state.balance(v.id);
                              _amountController.text = bal > 0 ? bal.toString() : v.rentAmount.toString();
                            }
                          });
                        },
                        validator: (_) => _selectedTenant == null ? 'Select a tenant' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Amount (UGX)', prefixIcon: Icon(Icons.attach_money), border: OutlineInputBorder()),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Date', prefixIcon: Icon(Icons.calendar_today), border: OutlineInputBorder()),
                          child: Text('${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _selectedMethod,
                        decoration: const InputDecoration(labelText: 'Payment Method', prefixIcon: Icon(Icons.payment), border: OutlineInputBorder()),
                        items: _methods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                        onChanged: (v) => setState(() => _selectedMethod = v!),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _recordPayment,
                          icon: const Icon(Icons.check),
                          label: const Text('Record Payment'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ],
            const SizedBox(height: 24),

            // ── Payment History ───────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Payment History', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'This Month', label: Text('This Month')),
                    ButtonSegment(value: 'All Time', label: Text('All Time')),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (s) => setState(() => _filter = s.first),
                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                ),
              ],
            ),
            const SizedBox(height: 12),

            filtered.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(32),
                    alignment: Alignment.center,
                    child: Text('No payments for ${_filter == 'This Month' ? 'this month' : 'all time'}',
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  )
                : Card(
                    elevation: 0,
                    clipBehavior: Clip.antiAlias,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: MaterialStateProperty.all(
                          theme.colorScheme.primaryContainer.withOpacity(0.4),
                        ),
                        columns: const [
                          DataColumn(label: Text('Tenant',  style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Unit',    style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Amount',  style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Date',    style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Method',  style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Status',  style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Receipt', style: TextStyle(fontWeight: FontWeight.bold))),
                        ],
                        rows: filtered.map((p) {
                          final isCompleted = p.status == 'Completed';
                          return DataRow(cells: [
                            DataCell(Text(p.tenantName)),
                            DataCell(Text(p.unitName)),
                            DataCell(Text('UGX ${_fmt(p.amount)}',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)))),
                            DataCell(Text('${p.date.day}/${p.date.month}/${p.date.year}')),
                            DataCell(Text(p.method)),
                            DataCell(Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isCompleted ? Colors.green : Colors.orange,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(p.status, style: const TextStyle(color: Colors.white, fontSize: 11)),
                            )),
                            DataCell(IconButton(
                              icon: const Icon(Icons.download_outlined, size: 18),
                              color: const Color(0xFF1565C0),
                              tooltip: 'Download Receipt',
                              onPressed: () => ReceiptService.downloadReceipt(context, p),
                            )),
                          ]);
                        }).toList(),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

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
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 11, color: color.withOpacity(0.8))),
                  Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
                ],
              ),
            ],
          ),
        ),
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
