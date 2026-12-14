import 'dart:async';

import 'package:flutter/material.dart';
import '../models/subscription.dart';
import '../services/api_client.dart';
import '../themes/app_theme.dart';
import '../widgets/subscription_card.dart';
import 'add_subscription_screen.dart';
import 'notifications_screen.dart';
import 'subscription_detail_screen.dart';
import 'suggestions_screen.dart';
import 'welcome_screen.dart';

// Četri saraksta stāvokļi
enum SubsState { loading, empty, data, error }

// S-05: Abonementu saraksts (ar S-06, S-13, S-14 stāvokļiem)
class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  SubsState _state = SubsState.loading;
  final List<Subscription> _items = sharedSubscriptions;

  // Cik e-pasta ieteikumu gaida apstiprinājumu
  int _pending = 0;
  Timer? _pendingTimer;

  @override
  void initState() {
    super.initState();
    // Kad e-pasta ieteikums tiek apstiprināts, saraksts ielādējas no jauna
    ApiClient.subscriptionsChanged.addListener(_load);
    // Ik pēc 60 sekundēm pārbauda, vai ir jauni ieteikumi
    _pendingTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _loadPending(),
    );
    _load();
  }

  @override
  void dispose() {
    _pendingTimer?.cancel();
    ApiClient.subscriptionsChanged.removeListener(_load);
    super.dispose();
  }

  void _sort() {
    _items.sort((a, b) => a.nextPayment.compareTo(b.nextPayment));
  }

  // Ielādē neapstiprināto ieteikumu skaitu (kļūdas klusi ignorē)
  Future<void> _loadPending() async {
    try {
      final list = await ApiClient.fetchSuggestions();
      if (!mounted) return;
      if (list.length != _pending) {
        setState(() => _pending = list.length);
      }
    } catch (_) {
      // Josla nav svarīga, tāpēc kļūdas nerādām
    }
  }

  // Ielādē abonementus no servera
  Future<void> _load() async {
    setState(() => _state = SubsState.loading);
    try {
      final loaded = await ApiClient.fetchSubscriptions();
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(loaded);
        _sort();
        _state = _items.isEmpty ? SubsState.empty : SubsState.data;
      });
      _loadPending();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.unauthorized) {
        await ApiClient.logout();
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
          (route) => false,
        );
        return;
      }
      setState(() => _state = SubsState.error);
    }
  }

  double get _total => _items.fold<double>(0, (sum, s) => sum + s.amount);

  String _money(double v) => '€${v.toStringAsFixed(2).replaceAll('.', ',')}';

  String get _subtitle {
    switch (_state) {
      case SubsState.loading:
        return 'Kopā šomēnes: —';
      case SubsState.empty:
        return 'Kopā šomēnes: €0,00';
      case SubsState.data:
        return 'Kopā šomēnes: ${_money(_total)}';
      case SubsState.error:
        return '';
    }
  }

  // Forma pati saglabā serverī un atgriež saglabāto abonementu
  Future<void> _addSubscription() async {
    final saved = await Navigator.push<Subscription>(
      context,
      MaterialPageRoute(builder: (context) => const AddSubscriptionScreen()),
    );
    if (saved == null || !mounted) return;

    setState(() {
      _items.add(saved);
      _sort();
      _state = SubsState.data;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Abonements saglabāts')),
    );
  }

  // Atver e-pasta ieteikumu ekrānu un pēc atgriešanās atjauno skaitu
  Future<void> _openSuggestions() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SuggestionsScreen()),
    );
    if (!mounted) return;
    _loadPending();
  }

  void _openDetails(Subscription item) {
    var current = item;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SubscriptionDetailScreen(
          subscription: current,
          onUpdate: (updated) {
            setState(() {
              final i = _items.indexOf(current);
              if (i != -1) _items[i] = updated;
              current = updated;
              _sort();
            });
          },
          onDelete: () {
            setState(() {
              _items.remove(current);
              if (_items.isEmpty) _state = SubsState.empty;
            });
          },
        ),
      ),
    );
  }

  // Josla ar jauno ieteikumu skaitu
  Widget _suggestionsBanner(TextTheme text) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s),
      child: InkWell(
        onTap: _openSuggestions,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.m),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.accent),
          ),
          child: Row(
            children: [
              const Icon(Icons.mail_outline, color: AppColors.primary),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(
                  'Jauni ieteikumi no e-pasta: $_pending',
                  style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: _state == SubsState.data
          ? FloatingActionButton(
              onPressed: _addSubscription,
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
              shape: const CircleBorder(),
              child: const Icon(Icons.add),
            )
          : null,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_state != SubsState.error)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.l,
                  AppSpacing.m,
                  AppSpacing.l,
                  AppSpacing.s,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('Abonementi', style: text.headlineMedium),
                        ),
                        IconButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const NotificationsScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.notifications_none),
                          color: AppColors.primary,
                          tooltip: 'Paziņojumi',
                        ),
                      ],
                    ),
                    Text(
                      _subtitle,
                      style: text.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (_pending > 0) _suggestionsBanner(text),
                  ],
                ),
              ),
            Expanded(child: _buildBody(text)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(TextTheme text) {
    switch (_state) {
      case SubsState.loading:
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.l),
          itemCount: 4,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.s),
          itemBuilder: (context, index) => const SubscriptionSkeleton(),
        );

      case SubsState.empty:
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Tev vēl nav abonementu',
                  style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.m),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _addSubscription,
                    child: const Text('Pievienot abonementu'),
                  ),
                ),
              ],
            ),
          ),
        );

      case SubsState.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppColors.error,
                  size: 40,
                ),
                const SizedBox(height: AppSpacing.m),
                Text(
                  'Neizdevās ielādēt datus',
                  style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.m),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _load,
                    child: const Text('Mēģināt vēlreiz'),
                  ),
                ),
              ],
            ),
          ),
        );

      case SubsState.data:
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.l,
            AppSpacing.m,
            AppSpacing.l,
            88,
          ),
          itemCount: _items.length,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.s),
          itemBuilder: (context, index) => SubscriptionCard(
            subscription: _items[index],
            onTap: () => _openDetails(_items[index]),
          ),
        );
    }
  }
}