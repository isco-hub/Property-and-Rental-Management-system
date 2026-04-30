import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../core/providers/app_state.dart';

class BillingScreen extends ConsumerWidget {
  const BillingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final invoices = state.invoices;
    final theme = Theme.of(context);

    final totalCollected = invoices
        .where((i) => i.status == 'paid')
        .fold(0, (s, i) => s + i.amount);
    final totalOutstanding = invoices
        .where((i) => i.status != 'paid')
        .fold(0, (s, i) => s + i.amount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Invoices & Receipts',
            style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        actions: [
          FilledButton.icon(
            onPressed: () => _showGenerateSheet(context, ref),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Generate Invoice'),
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Summary
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SummaryCard('Total Collected',
                            'UGX ${_fmt(totalCollected)}',
                            Icons.check_circle_outline,
                            const Color(0xFF1B5E20)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _SummaryCard('Outstanding',
                            'UGX ${_fmt(totalOutstanding)}',
                            Icons.money_off,
                            const Color(0xFFB71C1C)),
                      ),
                    ],
                  ),
                ),

                // Invoice list
                Expanded(
                  child: invoices.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.receipt_long_outlined,
                                  size: 56,
                                  color: theme.colorScheme.onSurfaceVariant),
                              const SizedBox(height: 12),
                              Text('No invoices yet',
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant)),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => ref.read(appProvider.notifier).loadAll(),
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: invoices.length,
                            itemBuilder: (_, i) => _InvoiceCard(
                              invoice: invoices[i],
                              onDownload: () => _downloadReceipt(invoices[i]),
                              onMarkPaid: invoices[i].status != 'paid'
                                  ? () => ref
                                      .read(appProvider.notifier)
                                      .markInvoicePaid(invoices[i].id)
                                  : null,
                            ),
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  void _showGenerateSheet(BuildContext context, WidgetRef ref) {
    final state = ref.read(appProvider);
    final leases = state.leases;
    String? selectedLeaseId;
    final amountCtrl = TextEditingController();
    final periodCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Generate Invoice',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),

                // Lease picker
                DropdownButtonFormField<String>(
                  value: selectedLeaseId,
                  decoration: const InputDecoration(
                    labelText: 'Tenant / Lease',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                  items: leases.map((l) => DropdownMenuItem(
                    value: l['id'].toString(),
                    child: Text(
                      '${l['tenant_name'] ?? 'Tenant'} — ${l['unit_number'] ?? ''}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  )).toList(),
                  onChanged: (v) {
                    setModalState(() => selectedLeaseId = v);
                    // Auto-fill amount from lease
                    final lease = leases.firstWhere(
                        (l) => l['id'].toString() == v,
                        orElse: () => {});
                    if (lease.isNotEmpty) {
                      amountCtrl.text = lease['monthly_rent']?.toString() ?? '';
                    }
                  },
                  validator: (v) => v == null ? 'Select a tenant' : null,
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: amountCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Amount (UGX)',
                            prefixIcon: Icon(Icons.payments_outlined),
                            border: OutlineInputBorder()),
                        validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: periodCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Period (e.g. Jul 2025)',
                            prefixIcon: Icon(Icons.calendar_month_outlined),
                            border: OutlineInputBorder()),
                        validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('Generate'),
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      final now = DateTime.now();
                      final dueDate =
                          '${now.year}-${now.month.toString().padLeft(2, '0')}-28';
                      await ref.read(appProvider.notifier).createInvoice({
                        'lease': selectedLeaseId,
                        'amount': int.tryParse(
                                amountCtrl.text.replaceAll(',', '')) ??
                            0,
                        'period': periodCtrl.text.trim(),
                        'due_date': dueDate,
                        'status': 'pending',
                      });
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Invoice generated'),
                            backgroundColor: Colors.green,
                          ),
                        );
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

  Future<void> _downloadReceipt(AppInvoice inv) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('NyumbaHub',
                    style: pw.TextStyle(
                        fontSize: 24, fontWeight: pw.FontWeight.bold)),
                pw.Text(inv.status == 'paid' ? 'RECEIPT' : 'INVOICE',
                    style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: inv.status == 'paid'
                            ? PdfColors.green700
                            : PdfColors.orange700)),
              ],
            ),
            pw.Divider(),
            pw.SizedBox(height: 16),
            _pdfRow('Invoice No', 'INV-${inv.id}'),
            _pdfRow('Tenant', inv.tenantName),
            _pdfRow('Unit', inv.unitName),
            _pdfRow('Period', inv.period),
            _pdfRow('Due Date', inv.dueDate),
            _pdfRow('Status', inv.status.toUpperCase()),
            pw.SizedBox(height: 24),
            pw.Divider(),
            pw.SizedBox(height: 8),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Amount',
                    style: pw.TextStyle(
                        fontSize: 16, fontWeight: pw.FontWeight.bold)),
                pw.Text('UGX ${_fmt(inv.amount)}',
                    style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.green800)),
              ],
            ),
            pw.Divider(),
            pw.SizedBox(height: 32),
            pw.Center(
              child: pw.Text('Thank you for your payment.',
                  style: const pw.TextStyle(color: PdfColors.grey600)),
            ),
          ],
        ),
      ),
    );
    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }

  pw.Widget _pdfRow(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Row(
          children: [
            pw.SizedBox(
              width: 100,
              child: pw.Text(label,
                  style: const pw.TextStyle(color: PdfColors.grey700)),
            ),
            pw.Text(': $value',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ],
        ),
      );
}

// ── Invoice Card ──────────────────────────────────────────────────────────────
class _InvoiceCard extends StatelessWidget {
  final AppInvoice invoice;
  final VoidCallback onDownload;
  final VoidCallback? onMarkPaid;

  const _InvoiceCard({
    required this.invoice,
    required this.onDownload,
    this.onMarkPaid,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = switch (invoice.status) {
      'paid'    => const Color(0xFF1B5E20),
      'overdue' => const Color(0xFFB71C1C),
      _         => Colors.orange,
    };

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: statusColor.withOpacity(0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: statusColor.withOpacity(0.1),
                  child: Text(
                    invoice.tenantName.isNotEmpty
                        ? invoice.tenantName[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                        color: statusColor, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(invoice.tenantName,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                      Text('${invoice.unitName} · ${invoice.period}',
                          style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor.withOpacity(0.3)),
                  ),
                  child: Text(invoice.status.toUpperCase(),
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: statusColor)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('INV-${invoice.id}',
                        style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurfaceVariant)),
                    Text('UGX ${_fmt(invoice.amount)}',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary)),
                  ],
                ),
                const Spacer(),
                if (onMarkPaid != null)
                  OutlinedButton.icon(
                    onPressed: onMarkPaid,
                    icon: const Icon(Icons.check, size: 15),
                    label: const Text('Mark Paid',
                        style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: const Color(0xFF1B5E20),
                      side: const BorderSide(color: Color(0xFF1B5E20)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: onDownload,
                  icon: const Icon(Icons.download_outlined, size: 15),
                  label: Text(
                    invoice.status == 'paid' ? 'Receipt' : 'Invoice',
                    style: const TextStyle(fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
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

// ── Summary Card ──────────────────────────────────────────────────────────────
class _SummaryCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _SummaryCard(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        color: color.withOpacity(0.08),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 11, color: color.withOpacity(0.8))),
                  Text(value,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: color)),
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
