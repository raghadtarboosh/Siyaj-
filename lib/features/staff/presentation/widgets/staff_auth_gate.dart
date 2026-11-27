import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/staff_auth_service.dart';
import '../pages/staff_inbox_page.dart';
import '../pages/staff_login_page.dart';

class StaffAuthGate extends StatefulWidget {
  const StaffAuthGate({super.key});

  @override
  State<StaffAuthGate> createState() => _StaffAuthGateState();
}

class _StaffAuthGateState extends State<StaffAuthGate> {
  StreamSubscription<AuthState>? _subscription;

  bool _isChecking = true;
  bool _isAuthorized = false;

  @override
  void initState() {
    super.initState();

    _checkSession();

    _subscription = StaffAuthService.authStateChanges.listen((_) {
      _checkSession();
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _checkSession() async {
    final valid = await StaffAuthService.hasValidStaffSession();

    if (!mounted) return;

    setState(() {
      _isAuthorized = valid;
      _isChecking = false;
    });
  }

  Future<void> _handleLogin(String email, String password) async {
    await StaffAuthService.signInAsStaff(email, password);

    if (!mounted) return;

    setState(() {
      _isAuthorized = true;
      _isChecking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundSoft,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryDark),
        ),
      );
    }

    if (!_isAuthorized) {
      return StaffLoginPage(onLogin: _handleLogin);
    }

    return const StaffInboxPage();
  }
}
