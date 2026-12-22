import 'good.dart';
import 'trip.dart';
import 'user.dart';

enum BookingStatus {
  pending,
  accepted,
  inTransit,
  arrivedAtDestination,
  completed,
  rejected,
  cancelled,
}

BookingStatus _statusFromString(String value) {
  return switch (value) {
    'in_transit' => BookingStatus.inTransit,
    'arrived_at_destination' => BookingStatus.arrivedAtDestination,
    _ => BookingStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => BookingStatus.pending,
    ),
  };
}

enum Payer { sender, receiver }

Payer _payerFromString(String value) =>
    value == 'receiver' ? Payer.receiver : Payer.sender;

class Booking {
  Booking({
    required this.id,
    required this.status,
    required this.estimatedCost,
    required this.payer,
    required this.trip,
    required this.good,
    required this.sender,
    required this.traveler,
    required this.senderPhoneNumber,
    required this.travelerPhoneNumber,
    required this.inspectionConfirmedAt,
    this.deliveryProofPhotoUrl,
    this.pickupProofPhotoUrl,
    this.myRatingGiven = false,
    this.timeline = const BookingTimelineData(),
    required this.createdAt,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'] as int,
      status: _statusFromString(json['status'] as String),
      estimatedCost: (json['estimated_cost'] as num).toDouble(),
      payer: _payerFromString(json['payer'] as String? ?? 'sender'),
      trip: Trip.fromJson(json['trip'] as Map<String, dynamic>),
      good: Good.fromJson(json['good'] as Map<String, dynamic>),
      sender: User.fromJson(json['sender'] as Map<String, dynamic>),
      traveler: User.fromJson(json['traveler'] as Map<String, dynamic>),
      senderPhoneNumber: json['sender_phone_number'] as String?,
      travelerPhoneNumber: json['traveler_phone_number'] as String?,
      inspectionConfirmedAt: json['inspection_confirmed_at'] == null
          ? null
          : DateTime.parse(json['inspection_confirmed_at'] as String),
      deliveryProofPhotoUrl: json['delivery_proof_photo_url'] as String?,
      pickupProofPhotoUrl: json['pickup_proof_photo_url'] as String?,
      myRatingGiven: json['my_rating_given'] as bool? ?? false,
      timeline: json['timeline'] is Map<String, dynamic>
          ? BookingTimelineData.fromJson(
              json['timeline'] as Map<String, dynamic>,
            )
          : const BookingTimelineData(),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final int id;
  final BookingStatus status;
  final double estimatedCost;
  final Payer payer;
  final Trip trip;
  final Good good;
  final User sender;
  final User traveler;
  final String? senderPhoneNumber;
  final String? travelerPhoneNumber;
  final DateTime? inspectionConfirmedAt;
  final String? deliveryProofPhotoUrl;
  final String? pickupProofPhotoUrl;
  final bool myRatingGiven;
  final BookingTimelineData timeline;
  final DateTime createdAt;

  bool isMineAsSender(int userId) => sender.id == userId;

  bool isMineAsTraveler(int userId) => traveler.id == userId;
}

/// When each step of a booking happened (null until it does).
class BookingTimelineData {
  const BookingTimelineData({
    this.requestedAt,
    this.acceptedAt,
    this.inTransitAt,
    this.arrivedAt,
    this.completedAt,
    this.cancelledAt,
  });

  factory BookingTimelineData.fromJson(Map<String, dynamic> json) {
    DateTime? at(String key) =>
        json[key] == null ? null : DateTime.parse(json[key] as String);
    return BookingTimelineData(
      requestedAt: at('requested_at'),
      acceptedAt: at('accepted_at'),
      inTransitAt: at('in_transit_at'),
      arrivedAt: at('arrived_at'),
      completedAt: at('completed_at'),
      cancelledAt: at('cancelled_at'),
    );
  }

  final DateTime? requestedAt;
  final DateTime? acceptedAt;
  final DateTime? inTransitAt;
  final DateTime? arrivedAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
}
