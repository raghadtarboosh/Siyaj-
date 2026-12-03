import 'package:cloudflare_turnstile/cloudflare_turnstile.dart';
import 'package:flutter/material.dart';

const String siyajTurnstileSiteKey = '0x4AAAAAAGWxOw3So7aT9oH8';

class SiyajTurnstile extends StatelessWidget {
  const SiyajTurnstile({
    super.key,
    required this.onTokenReceived,
    required this.onTokenExpired,
  });

  final ValueChanged<String> onTokenReceived;
  final VoidCallback onTokenExpired;

  @override
  Widget build(BuildContext context) {
    return CloudflareTurnstile(
      siteKey: siyajTurnstileSiteKey,
      options: TurnstileOptions(language: 'ar', retryAutomatically: false),
      onTokenReceived: onTokenReceived,
      onTokenExpired: onTokenExpired,
    );
  }
}

