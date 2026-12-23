import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'safety_disclaimer.dart';

/// Plain-language terms, in app wording.
const String termsLastUpdated = 'Last updated: 23 December 2026';

const List<SafetyDisclaimerSection> _termsSections = [
  SafetyDisclaimerSection(
    'Acceptance',
    'By creating an account or using Packer you agree to these terms, our Privacy Policy and our Safety Guidelines. If you do not agree, please do not use the app. You must be at least 18 years old.',
  ),
  SafetyDisclaimerSection(
    'What Packer is',
    'Packer is a marketplace that introduces travelers with spare luggage space to senders who need something carried abroad. We do not transport, inspect, store or handle any item, and we are not a party to the agreement between traveler and sender. That agreement, and the responsibility for the item, is between the two of them.',
  ),
  SafetyDisclaimerSection(
    'Your account',
    'Give accurate information and keep your login secure. You are responsible for what happens under your account. One person, one account. You can delete your account at any time from Settings → Delete Account.',
  ),
  SafetyDisclaimerSection(
    'Posting trips and items',
    'Only post trips you really plan to take and items you really want carried, and describe them accurately, including weight and contents. Photos must be your own and must not show anything unlawful. Travelers may only offer space they actually have on a flight they are booked on.',
  ),
  SafetyDisclaimerSection(
    'Bookings and handover',
    'A booking is agreed when the traveler accepts a request. Meet in a safe public place, check the item together before you travel, and confirm delivery with the one-time code that the receiver gets by email. The traveler should only hand over the parcel to the person who gives the code. If plans change, cancel in the app so the other person is told in time.',
  ),
  SafetyDisclaimerSection(
    'Payments',
    'Packer does not process payments, hold money, or guarantee that anyone will pay or be paid. Travelers and senders agree the price themselves and settle directly with each other, in the way the booking states who pays. Any payment dispute is between the two of you. Take care not to pay or hand over anything you are not comfortable with.',
  ),
  SafetyDisclaimerSection(
    'Prohibited items & liability',
    'It is strictly forbidden to send, request, offer to carry, or carry anything illegal, restricted, or banned by customs, border-control or aviation authorities, including drugs, weapons, explosives, hazardous or counterfeit goods. The traveler must personally inspect what they carry, and the sender must describe it truthfully. See Safety Guidelines for the full policy and where liability rests.',
  ),
  SafetyDisclaimerSection(
    'Verification badges',
    '"ID Verified" and "Ticket checked" mean our team reviewed a document or ticket and found it consistent. They are not a guarantee of anyone\'s character, honesty or conduct, so always use your own judgment.',
  ),
  SafetyDisclaimerSection(
    'Respect and conduct',
    'Be honest and polite. Do not harass, threaten or discriminate against anyone, impersonate others, post fake ratings or reports, spam, scrape the app, or try to get around its security. Do not use Packer for anything unlawful. You can report or block anyone from their profile or a booking.',
  ),
  SafetyDisclaimerSection(
    'Ratings and content',
    'Ratings and comments should reflect a real shipment. You keep ownership of what you post, and give Packer permission to show it in the app so the service works. We may remove content that breaks these terms.',
  ),
  SafetyDisclaimerSection(
    'Suspension and removal',
    'We may warn, suspend or remove accounts and listings that break these terms or our safety rules, for example for carrying prohibited items, fraud, or misuse of reports, messages or ratings, and may report serious cases to the authorities.',
  ),
  SafetyDisclaimerSection(
    'Information accuracy',
    'We take care to keep the app accurate and available, but it is provided "as is" without warranties of any kind. Estimated costs are guides only, and the app may sometimes be unavailable.',
  ),
  SafetyDisclaimerSection(
    'Intellectual property',
    'The Packer name, logo, design and software belong to Packer or its licensors. Nothing here transfers ownership to you.',
  ),
  SafetyDisclaimerSection(
    'Limitation of liability',
    'To the extent the law allows, Packer is not liable for any loss, damage, seizure, fine, delay or injury arising from an item, a trip, a meeting, a payment or a dispute between users, or for indirect or consequential loss from using or being unable to use the app. Nothing in these terms limits any right you have that cannot be limited by law.',
  ),
  SafetyDisclaimerSection(
    'Changes',
    'We may revise these terms. The most recently published version applies, and for significant changes we will update the date above and, where appropriate, tell you in the app. Continuing to use Packer means you accept them.',
  ),
  SafetyDisclaimerSection(
    'Contact',
    'Questions about these terms: packer@zyntaxes.com',
  ),
];

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Terms of Service')),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                termsLastUpdated,
                style: TextStyle(fontSize: 12.5, color: AppColors.textTertiary),
              ),
              const SizedBox(height: 16),
              for (final section in _termsSections) ...[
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
