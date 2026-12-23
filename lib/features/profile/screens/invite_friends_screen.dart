import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/api/referral_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_toast.dart';
import '../../auth/providers/auth_provider.dart';

/// "Invite friends": the user's code, a share button, and who joined with it.
class InviteFriendsScreen extends StatefulWidget {
  const InviteFriendsScreen({super.key});

  @override
  State<InviteFriendsScreen> createState() => _InviteFriendsScreenState();
}

class _InviteFriendsScreenState extends State<InviteFriendsScreen> {
  ReferralInfo? _info;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      _info = await ReferralRepository(
        context.read<AuthProvider>().client,
      ).fetch();
    } catch (_) {
      _error = 'Could not load your invite code. Pull down to try again.';
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _copy(String code) {
    Clipboard.setData(ClipboardData(text: code));
    AppToast.show(
      context,
      SnackBar(
        content: const Text('Code copied'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _share(String code) {
    SharePlus.instance.share(
      ShareParams(
        text:
            'Join me on Packer: send a parcel with a traveler already going '
            'there, or earn on your spare luggage space. Use my code $code '
            'when you sign up.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Invite friends')),
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.primary,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _info == null) {
      return Center(child: CircularProgressIndicator(color: AppColors.accent));
    }
    final info = _info;
    if (info == null) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              _error ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(AppRadii.tile),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bring a friend to Packer',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
              ),
              const SizedBox(height: 6),
              Text(
                'Packer works best when more travelers and senders are on it. '
                'Share your code and they can enter it when they sign up.',
                style: TextStyle(color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 18),
              GestureDetector(
                onTap: () => _copy(info.code),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Text(
                        info.code,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap to copy',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: () => _share(info.code),
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: const Text('Share my code'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: _Stat(value: '${info.invitedCount}', label: 'Joined'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Stat(
                value: '${info.verifiedCount}',
                label: 'Email verified',
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        if (info.friends.isEmpty)
          Text(
            'No one has joined with your code yet. Friends you invite will '
            'show up here.',
            style: TextStyle(color: AppColors.textSecondary, height: 1.4),
          )
        else ...[
          const Text(
            'Friends who joined',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 8),
          for (final f in info.friends)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.surfaceMuted,
                child: Text(f.name.isEmpty ? '?' : f.name[0].toUpperCase()),
              ),
              title: Text(f.name),
              subtitle: Text(
                f.verified ? 'Email verified' : 'Not verified yet',
              ),
              trailing: f.verified
                  ? Icon(Icons.check_circle_rounded, color: AppColors.success)
                  : null,
            ),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.tile),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
