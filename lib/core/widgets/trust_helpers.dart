import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../features/profile/screens/id_verification_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../api/api_exception.dart';
import '../models/user.dart' show IdVerificationStatus;
import '../theme/app_theme.dart';
import 'confirm_sheet.dart';

/// If [error] is the server's "verify your ID first" answer, offers the
/// verification screen and returns true so the caller can skip its own
/// error message.
bool handleIdRequired(BuildContext context, Object error) {
  if (error is! ApiException || !error.needsIdVerification) return false;
  _promptIdVerification(context, error.message);
  return true;
}

Future<void> _promptIdVerification(BuildContext context, String message) async {
  final go = await confirmAction(
    context,
    title: 'Verify your ID',
    message: message,
    confirmLabel: 'Verify now',
    icon: Icons.verified_user_rounded,
  );
  if (go && context.mounted) {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const IdVerificationScreen()),
    );
  }
}

/// Camera-only photo, so proof photos are taken on the spot.
Future<String?> takeProofPhoto() async {
  final picked = await ImagePicker().pickImage(
    source: ImageSource.camera,
    imageQuality: 80,
    maxWidth: 1800,
  );
  return picked?.path;
}

final _riskyChat = RegExp(
  r'advance|deposit|iban|account number|western union|crypto|bitcoin|usdt|gift ?card|http|bit\.ly|(send|transfer)\s+(me\s+)?(the\s+)?(money|payment|cash)|\botp\b|\bcode\b',
  caseSensitive: false,
);

/// True when a chat message looks like the usual scam patterns: paying in
/// advance, links, or asking for the delivery code.
bool looksRisky(String text) => _riskyChat.hasMatch(text);

/// One calm line at the top of every chat.
class ChatSafetyBanner extends StatelessWidget {
  const ChatSafetyBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.warningSoft,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Row(
        children: [
          const Icon(Icons.shield_outlined, size: 16, color: AppColors.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Never pay in advance or share your delivery code in chat. Use Report if something feels off.',
              style: TextStyle(color: AppColors.ink, fontSize: 12, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}

/// Items nobody may send or carry. Shown before a request is sent.
class ProhibitedItemsNote extends StatelessWidget {
  const ProhibitedItemsNote({super.key});

  static const items = [
    'Illegal drugs, weapons, explosives, flammable or hazardous goods',
    'Cash, jewellery or other high-value items you cannot declare',
    'Counterfeit goods, stolen goods or anything restricted by customs',
    'Food, medicine or animals without the right permits',
    'Anything the traveler has not seen and checked themselves',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          leading: const Icon(
            Icons.block_rounded,
            color: AppColors.error,
            size: 20,
          ),
          title: const Text(
            'What you cannot send',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6, right: 8),
                      child: Icon(
                        Icons.circle,
                        size: 5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        item,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Posting needs a verified ID. Checked before opening a long form, so
/// nobody fills it in only to be told no. Returns true when allowed.
Future<bool> ensureIdVerified(BuildContext context) async {
  final user = context.read<AuthProvider>().user;
  if (user == null || user.isIdVerified) return true;

  final pending = user.idVerificationStatus == IdVerificationStatus.pending;
  final go = await confirmAction(
    context,
    title: pending ? 'Your ID is under review' : 'Verify your ID first',
    message: pending
        ? 'We are checking your ID. You can post as soon as it is approved.'
        : 'To keep everyone safe, posting needs a quick ID check: a photo of your document and a live selfie. It takes about a minute.',
    confirmLabel: pending ? 'View status' : 'Verify now',
    icon: Icons.verified_user_rounded,
  );
  if (go && context.mounted) {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const IdVerificationScreen()),
    );
  }
  return false;
}
