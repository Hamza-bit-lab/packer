import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'safety_disclaimer.dart';

/// Practical tips shown below the prohibited-items policy.
const List<SafetyDisclaimerSection> _safetyTips = [
  SafetyDisclaimerSection(
    'Meet safely',
    '• Hand over and collect in a busy public place, in daylight where you can, such as an airport, a cafe or a mall.\n'
        '• Tell a friend where you are going and who you are meeting.\n'
        '• Keep chatting inside Packer so there is a record.',
  ),
  SafetyDisclaimerSection(
    'Check before you trust',
    '• Look at the rating, review count and the ID Verified and Ticket checked badges, but remember a badge is not a guarantee.\n'
        '• Be careful with brand-new accounts and anyone who rushes you or avoids questions.\n'
        '• Travelers: open and look at the item together with the sender before you agree to carry it.',
  ),
  SafetyDisclaimerSection(
    'Use the delivery code',
    '• The receiver gets a one-time code by email. Travelers: give the parcel only to the person who can tell you that code.\n'
        '• Never share the code by chat or phone with anyone who is not holding the parcel.',
  ),
  SafetyDisclaimerSection(
    'Money',
    '• Packer does not hold or move money. Agree the price and who pays in the app before you travel.\n'
        '• Never pay a "fee" to release a parcel, and be wary of overpayment or refund stories.\n'
        '• Do not give out bank, card or ID details in chat.',
  ),
  SafetyDisclaimerSection(
    'If something feels wrong',
    '• Say no, and walk away. You never have to carry or hand over anything.\n'
        '• Use Report on the profile or booking so our team can look into it, and Block to stop a person contacting you.\n'
        '• If you are in danger or think a crime is involved, contact local emergency services first.',
  ),
];

/// Permanent Safety Guidelines page, linked from Profile.
class SafetyGuidelinesScreen extends StatelessWidget {
  const SafetyGuidelinesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Safety Guidelines')),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Prohibited items & liability',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              for (final section in safetyDisclaimerSections) ...[
                Text(
                  section.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  section.body,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
              ],
              const SizedBox(height: 4),
              Text(
                'Staying safe',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              for (final section in _safetyTips) ...[
                Text(
                  section.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  section.body,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
