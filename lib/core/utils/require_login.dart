import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/login_screen.dart';

/// Guests can browse freely; call this before any action that needs an
/// account. Returns true when signed in. Otherwise opens the login screen
/// (which closes itself on success) and returns false.
bool requireLogin(BuildContext context) {
  final auth = context.read<AuthProvider>();
  if (auth.status == AuthStatus.authenticated) return true;
  Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const LoginScreen(showClose: true),
    ),
  );
  return false;
}
