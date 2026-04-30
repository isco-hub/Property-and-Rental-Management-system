import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/di/providers.dart';

const _mtnColor    = Color(0xFFFFCC00);
const _airtelColor = Color(0xFFE53935);
const _bankColor   = Color(0xFF1565C0);
const _cashColor   = Color(0xFF2E7D32);
const _green       = Color(0xFF1B5E20);
const _red         = Color(0xFFB71C1C);

bool _isMobileMoney(String m) => m == 'MTN MoMo' || m == 'Airtel Money';

class TenantPayScreen extends ConsumerStatefulWidget {
  const TenantPayScreen({super.key});

  @override
  ConsumerState<TenantPayScreen> createState() => _TenantPayScreenState();
}

class _TenantPayScreenState extends ConsumerState<TenantPayScreen> {
  final _formKey    = GlobalKey<FormState>();
  final _phoneCtrl  = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _refCtrl    = TextEditingController(); // bank reference / receipt no.

  String  _method      = 'MTN MoMo';
  String  _selectedBank = 'Stanbic Bank Uganda';
  int?    _invoiceId;
  String? _leaseId;

  // flow state
  _PayStep _step      = _PayStep.form;
  String?  _referenceId;
  String?  _pollStatus;
  String?  _errorMsg;
  Timer?   _pollTimer;
  int      _pollCount = 0;

  static const _maxPolls = 12;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefill());
  }

  void _prefill() {
    final state  = ref.read(appProvider);
    final tenant = state.tenants.isNotEmpty ? state.tenants.first : null;
    if (tenant == null) return;

    final unpaid = state.invoices
        .where((i) => i.status != 'paid')
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    if (unpaid.isNotEmpty) {
      setState(() {
        _invoiceId = unpaid.first.id;
        _amountCtrl.text = unpaid.first.amount.toString();
      });
    } else {
      _amountCtrl.text = tenant.rentAmount.toString();
    }

    final lease = state.leases.isNotEmpty ? state.leases.first : null;
    if (lease != null) _leaseId = lease['id'].toString();
    if (tenant.phone.isNotEmpty) _phoneCtrl.text = tenant.phone;
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _phoneCtrl.dispose();
    _amountCtrl.dispose();
    _refCtrl.dispose();
    super.dispose();
  }

  // ── Submit ─────────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Offline methods: record locally and show instant confirmation
    if (!_isMobileMoney(_method)) {
      final state  = ref.read(appProvider);
      final tenant = state.tenants.isNotEmpty ? state.tenants.first : null;
      if (tenant == null) return;

      final amount = int.tryParse(_amountCtrl.text.replaceAll(',', '')) ?? 0;
      final refNo  = _refCtrl.text.trim().isNotEmpty
          ? _refCtrl.text.trim()
          : '${_method.replaceAll(' ', '')}-${DateTime.now().millisecondsSinceEpoch}';

      ref.read(appProvider.notifier).recordPaymentFromModel(AppPayment(
        id: 'pay${DateTime.now().millisecondsSinceEpoch}',
        tenantId: tenant.id,
        tenantName: tenant.name,
        unitName: tenant.unitName,
        method: _method,
        amount: amount,
        date: DateTime.now(),
      ));

      setState(() {
        _referenceId = refNo;
        _pollStatus  = 'SUCCESSFUL';
        _step        = _PayStep.result;
      });
      return;
    }

    // Mobile money: API flow
    setState(() { _step = _PayStep.processing; _errorMsg = null; });

    final api    = ref.read(apiServiceProvider);
    final phone  = _phoneCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '')) ?? 0;

    try {
      final result = _method == 'MTN MoMo'
          ? await api.payWithMTNMoMo(phone, amount,
              invoiceId: _invoiceId, leaseId: _leaseId)
          : await api.payWithAirtelMoney(phone, amount,
              invoiceId: _invoiceId, leaseId: _leaseId);

      final ref_ = result['reference_id'] as String?;
      if (ref_ == null) throw Exception(result['error'] ?? 'No reference returned');

      setState(() {
        _referenceId = ref_;
        _pollStatus  = 'PENDING';
        _step        = _PayStep.polling;
        _pollCount   = 0;
      });
      _startPolling();
    } catch (e) {
      setState(() {
        _step     = _PayStep.form;
        _errorMsg = _friendly(e.toString());
      });
    }
  }

  // ── Polling ────────────────────────────────────────────────────────────────
  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      _pollCount++;
      if (_pollCount > _maxPolls) {
        _pollTimer?.cancel();
        setState(() { _step = _PayStep.result; _pollStatus = 'PENDING'; });
        return;
      }
      try {
        final api  = ref.read(apiServiceProvider);
        final data = await api.checkPaymentStatus(_referenceId!);
        final s    = (data['status'] as String? ?? 'PENDING').toUpperCase();
        if (s == 'SUCCESSFUL' || s == 'FAILED') {
          _pollTimer?.cancel();
          if (s == 'SUCCESSFUL') await ref.read(appProvider.notifier).loadAll();
          setState(() { _step = _PayStep.result; _pollStatus = s; });
        }
      } catch (_) {}
    });
  }

  void _reset() {
    _pollTimer?.cancel();
    setState(() {
      _step        = _PayStep.form;
      _referenceId = null;
      _pollStatus  = null;
      _errorMsg    = null;
      _pollCount   = 0;
    });
    _refCtrl.clear();
    _prefill();
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pay Rent', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: switch (_step) {
        _PayStep.form       => _buildForm(),
        _PayStep.processing => _buildProcessing(),
        _PayStep.polling    => _buildPolling(),
        _PayStep.result     => _buildResult(),
      },
    );
  }

  // ── Form ───────────────────────────────────────────────────────────────────
  Widget _buildForm() {
    final state  = ref.watch(appProvider);
    final tenant = state.tenants.isNotEmpty ? state.tenants.first : null;

    final unpaidInvoices = state.invoices
        .where((i) => i.status != 'paid')
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    final isMobile  = _isMobileMoney(_method);
    final isBank    = _method == 'Bank';
    final methodColor = _methodColor(_method);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Rent status banner
          if (tenant != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: state.isPaid(tenant.id)
                    ? _green.withOpacity(0.08)
                    : _red.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: state.isPaid(tenant.id)
                      ? _green.withOpacity(0.3)
                      : _red.withOpacity(0.3),
                ),
              ),
              child: Row(children: [
                Icon(
                  state.isPaid(tenant.id)
                      ? Icons.check_circle_outline
                      : Icons.warning_amber_rounded,
                  color: state.isPaid(tenant.id) ? _green : _red,
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${tenant.unitName} · ${tenant.propertyName}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    state.isPaid(tenant.id)
                        ? 'Rent is up to date ✓'
                        : 'Outstanding: UGX ${_fmt(state.balance(tenant.id))}',
                    style: TextStyle(
                      color: state.isPaid(tenant.id) ? _green : _red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ])),
              ]),
            ),
          const SizedBox(height: 20),

          // Invoice picker
          if (unpaidInvoices.isNotEmpty) ...[
            const Text('Select Invoice', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              value: _invoiceId,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.receipt_long_outlined),
                border: OutlineInputBorder(),
              ),
              items: unpaidInvoices.map((inv) => DropdownMenuItem(
                value: inv.id,
                child: Text(
                  '${inv.period} — UGX ${_fmt(inv.amount)} (${inv.status})',
                  style: TextStyle(fontSize: 13, color: inv.status == 'overdue' ? _red : null),
                ),
              )).toList(),
              onChanged: (v) {
                setState(() => _invoiceId = v);
                final inv = unpaidInvoices.firstWhere((i) => i.id == v);
                _amountCtrl.text = inv.amount.toString();
              },
            ),
            const SizedBox(height: 20),
          ],

          // Method selector — row 1: mobile money
          const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Row(children: [
            _MethodCard('MTN MoMo',     _mtnColor,    Icons.flash_on,       _method, (v) => setState(() => _method = v)),
            const SizedBox(width: 10),
            _MethodCard('Airtel Money', _airtelColor, Icons.phone_android,  _method, (v) => setState(() => _method = v)),
          ]),
          const SizedBox(height: 10),
          // row 2: offline methods
          Row(children: [
            _MethodCard('Bank',  _bankColor, Icons.account_balance_outlined, _method, (v) => setState(() => _method = v)),
            const SizedBox(width: 10),
            _MethodCard('Cash',  _cashColor, Icons.payments_outlined,        _method, (v) => setState(() => _method = v)),
          ]),
          const SizedBox(height: 20),

          // Bank info notice
          if (isBank) ...[
            // Bank selector
            DropdownButtonFormField<String>(
              value: _selectedBank,
              decoration: const InputDecoration(
                labelText: 'Select Bank',
                prefixIcon: Icon(Icons.account_balance_outlined),
                border: OutlineInputBorder(),
              ),
              items: _ugandaBanks.map((b) => DropdownMenuItem(
                value: b.name,
                child: Text(b.name, style: const TextStyle(fontSize: 13)),
              )).toList(),
              onChanged: (v) => setState(() => _selectedBank = v!),
            ),
            const SizedBox(height: 12),
            // Selected bank details
            Builder(builder: (_) {
              final bank = _ugandaBanks.firstWhere((b) => b.name == _selectedBank);
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _bankColor.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _bankColor.withOpacity(0.25)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Row(children: [
                    Icon(Icons.info_outline, color: _bankColor, size: 18),
                    SizedBox(width: 8),
                    Text('Bank Transfer Details', style: TextStyle(fontWeight: FontWeight.bold, color: _bankColor)),
                  ]),
                  const SizedBox(height: 8),
                  _BankDetailRow('Bank',    bank.name),
                  _BankDetailRow('Account', bank.accountNo),
                  _BankDetailRow('Name',    'NyumbaHub Properties Ltd'),
                  _BankDetailRow('Branch',  bank.branch),
                  if (bank.swiftCode != null) _BankDetailRow('SWIFT', bank.swiftCode!),
                ]),
              );
            }),
            const SizedBox(height: 16),
          ],

          // Cash notice
          if (_method == 'Cash') ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _cashColor.withOpacity(0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _cashColor.withOpacity(0.25)),
              ),
              child: const Row(children: [
                Icon(Icons.info_outline, color: _cashColor, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pay cash directly to your landlord or property manager. Enter the receipt number below after payment.',
                    style: TextStyle(color: _cashColor, fontSize: 13),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
          ],

          // Phone field — mobile money only
          if (isMobile) ...[
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Mobile Number',
                hintText: _method == 'MTN MoMo' ? '07XX XXX XXX' : '075X XXX XXX',
                prefixIcon: const Icon(Icons.phone_outlined),
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Enter phone number';
                if (v.trim().replaceAll(RegExp(r'[^0-9]'), '').length < 9) return 'Enter a valid number';
                return null;
              },
            ),
            const SizedBox(height: 16),
          ],

          // Amount
          TextFormField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Amount (UGX)',
              prefixIcon: Icon(Icons.payments_outlined),
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Enter amount';
              if ((double.tryParse(v.replaceAll(',', '')) ?? 0) <= 0) return 'Enter a valid amount';
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Reference / receipt number — offline methods
          if (!isMobile)
            TextFormField(
              controller: _refCtrl,
              decoration: InputDecoration(
                labelText: isBank ? 'Bank Reference / Transaction ID (optional)' : 'Receipt Number (optional)',
                prefixIcon: const Icon(Icons.tag_outlined),
                border: const OutlineInputBorder(),
              ),
            ),

          // Error
          if (_errorMsg != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _red.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _red.withOpacity(0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.error_outline, color: _red, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(_errorMsg!, style: const TextStyle(color: _red, fontSize: 13))),
              ]),
            ),
          ],
          const SizedBox(height: 32),

          // Submit button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _submit,
              icon: Icon(_methodIcon(_method)),
              label: Text(
                isMobile ? 'Pay with $_method' : 'Confirm $_method Payment',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: methodColor,
                foregroundColor: _method == 'MTN MoMo' ? Colors.black87 : Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ]),
          ),
        ),
      ),
    );
  }

  // ── Processing ─────────────────────────────────────────────────────────────
  Widget _buildProcessing() => const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircularProgressIndicator(),
          SizedBox(height: 20),
          Text('Sending payment request…', style: TextStyle(fontSize: 16)),
        ]),
      );

  // ── Polling ────────────────────────────────────────────────────────────────
  Widget _buildPolling() {
    final color = _method == 'MTN MoMo' ? _mtnColor : _airtelColor;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircularProgressIndicator(color: color),
          const SizedBox(height: 24),
          Text('Waiting for approval…',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 12),
          Text(
            'A prompt has been sent to ${_phoneCtrl.text}.\nApprove it on your phone.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 24),
          Text('Ref: $_referenceId',
              style: const TextStyle(fontSize: 11, color: Colors.black38)),
          const SizedBox(height: 32),
          TextButton(onPressed: _reset, child: const Text('Cancel')),
        ]),
      ),
    );
  }

  // ── Result ─────────────────────────────────────────────────────────────────
  Widget _buildResult() {
    final success = _pollStatus == 'SUCCESSFUL';
    final pending = _pollStatus == 'PENDING';
    final color   = success ? _green : pending ? Colors.orange : _red;
    final icon    = success ? Icons.check_circle_rounded
                  : pending ? Icons.hourglass_bottom_rounded
                  : Icons.cancel_rounded;
    final title   = success ? 'Payment Recorded!'
                  : pending ? 'Still Processing…'
                  : 'Payment Failed';

    final isMobile = _isMobileMoney(_method);
    final message = success
        ? isMobile
            ? 'UGX ${_amountCtrl.text} paid via $_method.\nYour rent has been updated.'
            : _method == 'Bank'
                ? 'Your bank payment has been recorded.\nYour landlord will verify and confirm it shortly.'
                : 'Your cash payment has been recorded.\nYour landlord will issue a receipt.'
        : pending
            ? 'We couldn\'t confirm your payment yet.\nCheck back in a few minutes.'
            : 'The payment was not completed.\nPlease try again.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 80, color: color),
          const SizedBox(height: 20),
          Text(title,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.black54)),
          if (_referenceId != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('Ref: $_referenceId',
                  style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
            ),
          ],
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _reset,
              style: FilledButton.styleFrom(backgroundColor: color),
              child: Text(success ? 'Done' : 'Try Again'),
            ),
          ),
        ]),
      ),
    );
  }

  String _friendly(String e) {
    if (e.contains('400')) return 'Payment request rejected. Check your phone number.';
    if (e.contains('401')) return 'Session expired. Please log in again.';
    if (e.contains('SocketException') || e.contains('connection')) return 'Cannot reach server. Check your internet.';
    return 'Something went wrong. Please try again.';
  }
}

// ── Method Card ───────────────────────────────────────────────────────────────
class _MethodCard extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final String selected;
  final ValueChanged<String> onTap;
  const _MethodCard(this.label, this.color, this.icon, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == label;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(label),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 72,
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.12) : Colors.grey.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : Colors.transparent,
              width: 2,
            ),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: isSelected ? color : Colors.grey, size: 22),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? color : Colors.grey,
                ),
                textAlign: TextAlign.center),
          ]),
        ),
      ),
    );
  }
}

// ── Bank detail row ───────────────────────────────────────────────────────────
class _BankDetailRow extends StatelessWidget {
  final String label, value;
  const _BankDetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(children: [
          SizedBox(width: 70, child: Text('$label:', style: const TextStyle(fontSize: 12, color: Colors.black54))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
        ]),
      );
}

// ── Uganda Banks ─────────────────────────────────────────────────────────────
class _UgandaBank {
  final String name, accountNo, branch;
  final String? swiftCode;
  const _UgandaBank(this.name, this.accountNo, this.branch, {this.swiftCode});
}

const _ugandaBanks = [
  _UgandaBank('Stanbic Bank Uganda',          '9030012345678',  'Kampala Main',       swiftCode: 'SBICUGKX'),
  _UgandaBank('Centenary Bank',               '3100098765432',  'Kampala Road',       swiftCode: 'CENBUGKA'),
  _UgandaBank('DFCU Bank',                    '0110056789012',  'Kampala',            swiftCode: 'DFCUUGKA'),
  _UgandaBank('Absa Bank Uganda',             '6008123456789',  'Kampala',            swiftCode: 'BARCUGKX'),
  _UgandaBank('Standard Chartered Uganda',    '0100234567890',  'Speke Road',         swiftCode: 'SCBLUGKX'),
  _UgandaBank('Equity Bank Uganda',           '1003456789012',  'Kampala',            swiftCode: 'EQBLUGKA'),
  _UgandaBank('Housing Finance Bank',         '1020034567890',  'Kampala Road'),
  _UgandaBank('Cairo Bank Uganda',            '0200123456789',  'Kampala'),
  _UgandaBank('Exim Bank Uganda',             '0300234567890',  'Kampala',            swiftCode: 'EXIMUGKA'),
  _UgandaBank('Finance Trust Bank',           '1040056789012',  'Kampala'),
  _UgandaBank('GT Bank Uganda',               '0220012345678',  'Kampala',            swiftCode: 'GTBIUGKA'),
  _UgandaBank('KCB Bank Uganda',              '1170034567890',  'Kampala',            swiftCode: 'KCBLUGKA'),
  _UgandaBank('NC Bank Uganda',               '0280056789012',  'Kampala'),
  _UgandaBank('Opportunity Bank Uganda',      '1060078901234',  'Kampala'),
  _UgandaBank('Post Bank Uganda',             '1080090123456',  'Kampala'),
  _UgandaBank('Pride Microfinance',           '1090012345678',  'Kampala'),
  _UgandaBank('Tropical Bank',                '0310034567890',  'Kampala',            swiftCode: 'TRPIUGKA'),
  _UgandaBank('United Bank for Africa (UBA)', '0330056789012',  'Kampala',            swiftCode: 'UNAFUGKA'),
  _UgandaBank('Ecobank Uganda',               '0340078901234',  'Kampala',            swiftCode: 'ECOCUGKA'),
  _UgandaBank('Bank of Africa Uganda',        '0350090123456',  'Kampala',            swiftCode: 'AFRIUGKA'),
];

enum _PayStep { form, processing, polling, result }

Color _methodColor(String m) => switch (m) {
  'MTN MoMo'    => _mtnColor,
  'Airtel Money' => _airtelColor,
  'Bank'        => _bankColor,
  _             => _cashColor,
};

IconData _methodIcon(String m) => switch (m) {
  'MTN MoMo'    => Icons.flash_on,
  'Airtel Money' => Icons.phone_android,
  'Bank'        => Icons.account_balance_outlined,
  _             => Icons.payments_outlined,
};

String _fmt(int n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}
