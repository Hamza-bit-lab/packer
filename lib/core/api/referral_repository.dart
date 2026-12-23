import 'api_client.dart';

class ReferralFriend {
  ReferralFriend({required this.name, required this.verified});

  final String name;
  final bool verified;
}

class ReferralInfo {
  ReferralInfo({
    required this.code,
    required this.invitedCount,
    required this.verifiedCount,
    required this.friends,
  });

  factory ReferralInfo.fromJson(Map<String, dynamic> json) {
    return ReferralInfo(
      code: json['code'] as String? ?? '',
      invitedCount: json['invited_count'] as int? ?? 0,
      verifiedCount: json['verified_count'] as int? ?? 0,
      friends: [
        for (final f in (json['friends'] as List<dynamic>? ?? const []))
          ReferralFriend(
            name: (f as Map<String, dynamic>)['name'] as String? ?? '',
            verified: f['verified'] as bool? ?? false,
          ),
      ],
    );
  }

  final String code;
  final int invitedCount;
  final int verifiedCount;
  final List<ReferralFriend> friends;
}

class ReferralRepository {
  ReferralRepository(this._client);

  final ApiClient _client;

  Future<ReferralInfo> fetch() async =>
      ReferralInfo.fromJson(await _client.get('/referral'));
}
