import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'safety_disclaimer.dart';

/// Kept in sync with the web page at /packer-privacy-policy.html.
const String privacyLastUpdated = 'Last updated: 23 December 2026';

const List<SafetyDisclaimerSection> _privacySections = [
  SafetyDisclaimerSection(
    'The short version',
    'Packer connects travelers with spare luggage space to senders who need something carried abroad. We collect only what the app needs to work. We do not sell your information and we do not use analytics trackers. Packer shows ads in the browse lists, provided by Google AdMob (see "Ads" below). We do not process payments and never see card details. You can delete your account and all your data yourself at any time.',
  ),
  SafetyDisclaimerSection(
    'Who this policy covers',
    'Everyone who uses the Packer app or website, as a traveler, a sender, or both, and receivers who are sent a delivery code or tracking link by a sender. By creating an account you agree to the practices described here.',
  ),
  SafetyDisclaimerSection(
    'Information we collect',
    '• Account: name, email, phone number, country and password (stored only as a one-way hash). If you sign in with Google we receive your name, email and a Google account identifier.\n'
        '• Profile: an optional photo. Your rating and review count come from completed shipments.\n'
        '• Trips: route, dates, airline, spare weight, price per kilogram, delivery and pickup preferences, an optional photo, and, if you upload it, a photo of your flight ticket.\n'
        '• Items: description, weight, reward, up to four photos, who pays the traveler, pickup preference, and the receiver\'s email address so we can send them a delivery code.\n'
        '• Bookings: requests, their status over time, proof photos taken at pickup and delivery, and ratings and comments.\n'
        '• Messages: chat messages and photos. The sender can see when the other person has read a message.\n'
        '• Verification (optional): document type, a photo of your ID and a live selfie.\n'
        '• Safety and feedback: reports, blocked users, feature-board ideas and votes.\n'
        '• Preferences: notification settings, saved route alerts, preferred currency, and your invite code and the code you signed up with.\n'
        '• Automatic: a push-notification token and device type, last-active time, view counts on listings, and standard server logs (IP address, app version, errors) for security and troubleshooting.\n\n'
        'We do not collect card or bank details, your contacts, your microphone, or your precise location. Google AdMob, which serves our ads, may collect device and advertising identifiers, as described under "Ads" below.',
  ),
  SafetyDisclaimerSection(
    'Device permissions',
    '• Camera: for your ID photo, live selfie, and proof photos at pickup and delivery. Face detection for the selfie runs on your phone; we receive only the final photo.\n'
        '• Photos: only pictures you pick yourself, for your profile, trips, items and chat.\n'
        '• Notifications: to alert you about bookings, messages and route matches.\n\n'
        'Each is requested only when needed and can be changed in your phone settings.',
  ),
  SafetyDisclaimerSection(
    'How we use your information',
    '• To run the app: show trips and items, handle booking requests, enable chat, and estimate costs.\n'
        '• To confirm delivery: we email the receiver a one-time code that the traveler enters at handover, and the receiver can open a tracking link showing progress.\n'
        '• To send the notifications and emails the app needs, in line with your settings.\n'
        '• To build trust: show ratings, review counts and verification badges, and review reports.\n'
        '• To keep Packer safe: detect fraud and misuse, enforce our terms, and suspend accounts that break them.\n'
        '• To comply with the law.\n\n'
        'We do not use your personal details (name, ID, messages) to target ads, and we do not make decisions about you by automated profiling.',
  ),
  SafetyDisclaimerSection(
    'What other people can see',
    '• Anyone using the app: your name, country, profile photo, rating, review count, verification badges, and your trips and items with their photos.\n'
        '• The other person, only after a booking request is accepted: your phone number.\n'
        '• Only the person you write to: your chat messages and photos.\n'
        '• Anyone with a shipment\'s tracking link (usually the receiver): the route, the traveler\'s first name, the flight date and delivery progress.\n'
        '• Anyone using the app: your name next to feature-board ideas.\n'
        '• Nobody except our review team: your ID document, selfie and flight ticket.\n'
        '• Never shown: your email address and password.\n\n'
        'Anything in a photo, description or message can be seen by whoever can see that item, so please keep private details out of them.',
  ),
  SafetyDisclaimerSection(
    'Identity and ticket verification',
    'Verification is optional. For an ID check you photograph your document and take a short live selfie following on-screen prompts such as blink or smile. The face and prompt checks run on your phone. Our team compares the selfie with the document and approves or rejects it, and you are told the result. If approved, only an "ID Verified" badge is shown to others.\n\n'
        'Travelers can upload a flight ticket for review to earn a "Ticket checked" badge. The ticket is never shown to others.\n\n'
        'ID documents, selfies and tickets are kept in private storage that is not reachable from the internet and are accessible only to authorised Packer staff. We use them only for verification and safety, never to build face-recognition databases.',
  ),
  SafetyDisclaimerSection(
    'Who we share information with',
    'We do not sell personal information. We share it only with:\n\n'
        '• Other users, as described above.\n'
        '• Service providers that help us run Packer: Google Firebase Cloud Messaging (push notifications), Google Sign-In (only if you use it), Google AdMob (ads, see below), and our web hosting and email provider.\n'
        '• Authorities, when legally required or needed to protect people\'s safety.\n'
        '• A successor, if Packer is ever merged with or acquired. We would tell you first.',
  ),
  SafetyDisclaimerSection(
    'Ads',
    'Packer shows ads between listings in the browse feed. They are provided by Google AdMob. Ads never appear on identity verification, chat, booking or delivery-code screens.\n\n'
        'To show and measure ads, Google may collect your device\'s advertising ID, IP address, device and app information, and how you interact with ads. We do not give Google your name, email, ID documents, messages or trip details.\n\n'
        'Where the law requires it (for example the EEA and UK), we ask for your consent before showing personalised ads, and you can change your choice any time under Profile, "Ad privacy choices". You can also reset or delete your advertising ID in your phone settings. Learn how Google uses data at policies.google.com/technologies/partner-sites.',
  ),
  SafetyDisclaimerSection(
    'How long we keep information',
    'Account, trips, items, bookings, messages and ratings are kept while your account exists. Verification images are kept while your account exists so your badge stays valid, and are deleted with it. Delivery codes are stored only as a one-way hash. Server logs are kept for a limited period. After you delete your account we keep only what the law requires, for example to settle a dispute, and copies in routine backups are overwritten as backups rotate out.',
  ),
  SafetyDisclaimerSection(
    'Deleting your account and data',
    'Go to Settings → Delete Account and enter your password. It takes effect immediately and cannot be undone. This permanently removes your profile, trips, items, bookings, messages, ratings, notifications, saved route alerts, feature-board posts and device tokens, together with every photo you uploaded: profile, trip and item photos, chat photos, proof photos, your ID document, selfie and flight tickets. Shipments in progress are cancelled and the other person is told.\n\n'
        'If you can no longer open the app, email packer@zyntaxes.com from your account address with the subject "Delete my Packer account" and we will delete it within 30 days.',
  ),
  SafetyDisclaimerSection(
    'Your rights',
    'You can see and edit your name, photo, phone number and country in the app, control notifications, reset your password with an emailed code, block or report people, and delete your account. Depending on where you live you may also ask for a copy of your information, ask us to correct it, object to or restrict certain uses, or complain to your local data-protection authority. Email packer@zyntaxes.com and we will reply within 30 days.',
  ),
  SafetyDisclaimerSection(
    'Security',
    'Connections between the app and our servers are encrypted. Passwords and delivery codes are stored as one-way hashes, and ID documents, selfies and tickets are kept in private storage with restricted access. No system is completely secure, so please use a strong, unique password and never share a delivery code except with the person handing you the parcel.',
  ),
  SafetyDisclaimerSection(
    'International use',
    'Packer connects people across borders. Your information may be processed in a country other than where you live and may be visible to a user in another country when you arrange a trip with them.',
  ),
  SafetyDisclaimerSection(
    "Children's privacy",
    'Packer is for people aged 18 and over. We do not knowingly collect information from anyone under 18.',
  ),
  SafetyDisclaimerSection(
    'Changes',
    'We may update this policy. When we make a significant change we will update the date and, where appropriate, tell you in the app.',
  ),
  SafetyDisclaimerSection(
    'Contact',
    'Questions or requests about your privacy: packer@zyntaxes.com',
  ),
];

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                privacyLastUpdated,
                style: TextStyle(fontSize: 12.5, color: AppColors.textTertiary),
              ),
              const SizedBox(height: 16),
              for (final section in _privacySections) ...[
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
