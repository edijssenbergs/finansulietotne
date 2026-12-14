import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/email_suggestion.dart';
import '../models/subscription.dart';
import '../services/api_client.dart';
import '../themes/app_theme.dart';
import 'welcome_screen.dart';

String _dateText(DateTime d) {
  final day = d.day.toString().padLeft(2, '0');
  final month = d.month.toString().padLeft(2, '0');
  return '$day.$month.${d.year}';
}

// E-pasta ieteikumi: personīgā adrese un apstiprināmo abonementu saraksts
class SuggestionsScreen extends StatefulWidget {
  const SuggestionsScreen({super.key});

  @override
  State<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends State<SuggestionsScreen> {
  bool _loading = true;
  String? _error;
  String _address = '';
  List<EmailSuggestion> _suggestions = [];
  int? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _goToWelcome() async {
    await ApiClient.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const WelcomeScreen()),
      (route) => false,
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiClient.fetchInboxAddress(),
        ApiClient.fetchSuggestions(),
      ]);
      if (!mounted) return;
      setState(() {
        _address = results[0] as String;
        _suggestions = results[1] as List<EmailSuggestion>;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await _goToWelcome();
        return;
      }
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _accept(EmailSuggestion s, {bool edit = false}) async {
    _EditResult? result;
    if (edit || s.amount == null || s.nextPayment == null) {
      result = await showDialog<_EditResult>(
        context: context,
        builder: (dialogContext) => _EditDialog(suggestion: s),
      );
      if (result == null) return;
    }

    setState(() => _busyId = s.id);
    try {
      await ApiClient.acceptSuggestion(
        s.id,
        name: result?.name,
        amount: result?.amount,
        nextPayment: result?.date,
        category: result?.category,
        remindDays: result?.remindDays,
      );
      if (!mounted) return;
      setState(() {
        _suggestions.removeWhere((x) => x.id == s.id);
        _busyId = null;
      });
      _message('Abonements pievienots');
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await _goToWelcome();
        return;
      }
      if (!mounted) return;
      setState(() => _busyId = null);
      _message(e.message);
    }
  }

  Future<void> _reject(EmailSuggestion s) async {
    setState(() => _busyId = s.id);
    try {
      await ApiClient.rejectSuggestion(s.id);
      if (!mounted) return;
      setState(() {
        _suggestions.removeWhere((x) => x.id == s.id);
        _busyId = null;
      });
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await _goToWelcome();
        return;
      }
      if (!mounted) return;
      setState(() => _busyId = null);
      _message(e.message);
    }
  }

  Future<void> _copyAddress() async {
    await Clipboard.setData(ClipboardData(text: _address));
    if (!mounted) return;
    _message('Adrese nokopēta');
  }

  Widget _addressCard(TextTheme text) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.m),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tava personīgā adrese', style: text.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Pārsūti abonementa apstiprinājuma e-pastu uz šo adresi, '
            'un tas parādīsies zemāk kā ieteikums.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.m),
          SelectableText(
            _address,
            style: text.bodyLarge?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _copyAddress,
              icon: const Icon(Icons.copy, size: 18),
              label: const Text('Kopēt adresi'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _suggestionCard(EmailSuggestion s, TextTheme text) {
    final busy = _busyId == s.id;
    final amountText = s.amount == null
        ? 'Summa nav atrasta'
        : '${s.amount!.toStringAsFixed(2).replaceAll('.', ',')} €';
    final dateText = s.nextPayment == null
        ? 'Datums nav atrasts'
        : 'Nākamais maksājums ${_dateText(s.nextPayment!)}';

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.m),
      padding: const EdgeInsets.all(AppSpacing.m),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.name, style: text.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(amountText, style: text.bodyLarge),
          Text(
            dateText,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.m),
          if (busy)
            const Center(child: CircularProgressIndicator())
          else
            Wrap(
              spacing: AppSpacing.s,
              children: [
                ElevatedButton(
                  onPressed: () => _accept(s),
                  child: Text(
                    s.amount == null || s.nextPayment == null
                        ? 'Papildināt'
                        : 'Apstiprināt',
                  ),
                ),
                OutlinedButton(
                  onPressed: () => _accept(s, edit: true),
                  child: const Text('Labot'),
                ),
                TextButton(
                  onPressed: () => _reject(s),
                  child: const Text(
                    'Noraidīt',
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.l),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _error!,
                            style: const TextStyle(color: AppColors.error),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.m),
                          ElevatedButton(
                            onPressed: _load,
                            child: const Text('Mēģināt vēlreiz'),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.l),
                      children: [
                        Text('E-pasta ieteikumi', style: text.headlineMedium),
                        const SizedBox(height: AppSpacing.m),
                        _addressCard(text),
                        const SizedBox(height: AppSpacing.l),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Ieteikumi (${_suggestions.length})',
                                style: text.titleMedium,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _load,
                              icon: const Icon(Icons.refresh, size: 18),
                              label: const Text('Atjaunot'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.s),
                        if (_suggestions.isEmpty)
                          Text(
                            'Pagaidām ieteikumu nav. Pārsūti apstiprinājuma '
                            'e-pastu uz savu adresi un nospied "Atjaunot".',
                            style: text.bodyMedium
                                ?.copyWith(color: AppColors.textSecondary),
                          )
                        else
                          ..._suggestions.map((s) => _suggestionCard(s, text)),
                      ],
                    ),
                  ),
      ),
    );
  }
}

// Labotie dati no dialoga
class _EditResult {
  final String name;
  final double amount;
  final DateTime date;
  final String category;
  final int remindDays;

  const _EditResult({
    required this.name,
    required this.amount,
    required this.date,
    required this.category,
    required this.remindDays,
  });
}

// Dialogs ieteikuma labošanai pirms apstiprināšanas
class _EditDialog extends StatefulWidget {
  final EmailSuggestion suggestion;

  const _EditDialog({required this.suggestion});

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final TextEditingController _name;
  late final TextEditingController _amount;
  DateTime? _date;
  String _category = 'Cits';
  int _remind = 3;
  String? _error;

  @override
  void initState() {
    super.initState();
    final s = widget.suggestion;
    _name = TextEditingController(text: s.name);
    _amount = TextEditingController(
      text: s.amount == null
          ? ''
          : s.amount!.toStringAsFixed(2).replaceAll('.', ','),
    );
    _date = s.nextPayment;
    if (!subscriptionCategories.contains(_category) &&
        subscriptionCategories.isNotEmpty) {
      _category = subscriptionCategories.first;
    }
    if (!remindOptions.contains(_remind) && remindOptions.isNotEmpty) {
      _remind = remindOptions.first;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date != null && _date!.isAfter(now) ? _date! : now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _submit() {
    final name = _name.text.trim();
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '.'));

    if (name.isEmpty) {
      setState(() => _error = 'Ievadi nosaukumu');
      return;
    }
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Ievadi derīgu summu');
      return;
    }
    if (_date == null) {
      setState(() => _error = 'Izvēlies nākamā maksājuma datumu');
      return;
    }

    Navigator.pop(
      context,
      _EditResult(
        name: name,
        amount: amount,
        date: _date!,
        category: _category,
        remindDays: _remind,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pārbaudi datus'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nosaukums'),
            ),
            const SizedBox(height: AppSpacing.s),
            TextField(
              controller: _amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Summa mēnesī',
                suffixText: '€',
              ),
            ),
            const SizedBox(height: AppSpacing.m),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(
                _date == null
                    ? 'Izvēlies maksājuma datumu'
                    : 'Maksājums ${_dateText(_date!)}',
              ),
            ),
            const SizedBox(height: AppSpacing.m),
            const Text('Kategorija'),
            DropdownButton<String>(
              value: _category,
              isExpanded: true,
              items: subscriptionCategories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _category = v);
              },
            ),
            const SizedBox(height: AppSpacing.s),
            const Text('Atgādināt pirms (dienas)'),
            DropdownButton<int>(
              value: _remind,
              isExpanded: true,
              items: remindOptions
                  .map((d) => DropdownMenuItem(value: d, child: Text('$d')))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _remind = v);
              },
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Atcelt'),
        ),
        TextButton(
          onPressed: _submit,
          child: const Text('Pievienot'),
        ),
      ],
    );
  }
}