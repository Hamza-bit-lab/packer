import 'api_client.dart';

/// A report the signed-in user filed, with its status and our team's reply.
class MyReport {
  MyReport({
    required this.id,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.reportedUserName,
    this.details,
    this.adminResponse,
  });

  factory MyReport.fromJson(Map<String, dynamic> json) => MyReport(
    id: json['id'] as int,
    reason: json['reason'] as String,
    status: json['status'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    reportedUserName: json['reported_user_name'] as String?,
    details: json['details'] as String?,
    adminResponse: json['admin_response'] as String?,
  );

  final int id;
  final String reason;
  final String status; // pending, reviewed, dismissed
  final DateTime createdAt;
  final String? reportedUserName;
  final String? details;
  final String? adminResponse;
}

class ReportRepository {
  ReportRepository(this._client);

  final ApiClient _client;

  Future<List<MyReport>> fetchMine() async {
    final response = await _client.get('/reports');
    return (response['data'] as List)
        .map((item) => MyReport.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> reportUser(
    int userId, {
    required String reason,
    String? details,
    int? bookingId,
  }) {
    return _client.post('/users/$userId/reports', {
      'reason': reason,
      if (details != null && details.trim().isNotEmpty)
        'details': details.trim(),
      if (bookingId != null) 'booking_id': bookingId,
    });
  }
}
