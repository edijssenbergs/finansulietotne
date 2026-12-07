import 'dart:async';
import 'package:flutter/material.dart';
import 'api_client.dart';

// Cik ilgi bez pieskārieniem lietotne izraksta lietotāju (S-12 drošība)
const Duration inactivityLimit = Duration(minutes: 15);

// Aptver visu lietotni, redz katru pieskārienu un skaita neaktivitāti
class InactivityGuard extends StatefulWidget {
  final Widget child;
  final VoidCallback onTimeout;

  const InactivityGuard({
    super.key,
    required this.child,
    required this.onTimeout,
  });

  @override
  State<InactivityGuard> createState() => _InactivityGuardState();
}

class _InactivityGuardState extends State<InactivityGuard>
    with WidgetsBindingObserver {
  Timer? _timer;
  DateTime _lastActivity = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restartTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  void _restartTimer() {
    _lastActivity = DateTime.now();
    _timer?.cancel();
    _timer = Timer(inactivityLimit, _onTimerFired);
  }

  void _onTimerFired() {
    if (ApiClient.token != null) {
      widget.onTimeout();
    }
    _restartTimer();
  }

  // Lietotājs kaut ko darīja (pieskārās, velk, ritina)
  void _onActivity() {
    // Neatiestatām taimeri biežāk kā reizi sekundē
    if (DateTime.now().difference(_lastActivity) <
        const Duration(seconds: 1)) {
      return;
    }
    _restartTimer();
  }

  // Ja lietotne ilgi bijusi fonā, pārbauda, vai laiks jau beidzies
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final idle = DateTime.now().difference(_lastActivity);
      if (idle >= inactivityLimit) {
        _onTimerFired();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _onActivity(),
      onPointerMove: (_) => _onActivity(),
      onPointerSignal: (_) => _onActivity(),
      child: widget.child,
    );
  }
}