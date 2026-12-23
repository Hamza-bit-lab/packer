import 'package:flutter_test/flutter_test.dart';
import 'package:pack_and_carry/core/services/deep_link_router.dart';

void main() {
  group('DeepLinkTarget.fromData', () {
    test('push payload (string values) opens the booking', () {
      final t = DeepLinkTarget.fromData({
        'type': 'booking_accepted',
        'booking_id': '64',
        'trip_id': '',
      });
      expect(t?.kind, DeepLinkKind.booking);
      expect(t?.id, 64);
    });

    test('in-app payload (numbers) opens the booking', () {
      final t = DeepLinkTarget.fromData({
        'type': 'booking_requested',
        'booking_id': 7,
      });
      expect(t?.kind, DeepLinkKind.booking);
      expect(t?.id, 7);
    });

    test('a new message opens the chat with the sender', () {
      final t = DeepLinkTarget.fromData({
        'type': 'new_message',
        'sender_id': '12',
        'message_id': '99',
      });
      expect(t?.kind, DeepLinkKind.chat);
      expect(t?.id, 12);
    });

    test('route alerts open the trip or the parcel', () {
      expect(
        DeepLinkTarget.fromData({'trip_id': '5', 'good_id': ''})?.kind,
        DeepLinkKind.trip,
      );
      expect(
        DeepLinkTarget.fromData({'trip_id': '', 'good_id': '8'})?.kind,
        DeepLinkKind.good,
      );
    });

    test('fixed destinations need no id', () {
      expect(
        DeepLinkTarget.fromData({'type': 'id_verification_reviewed'})?.kind,
        DeepLinkKind.idVerification,
      );
      expect(
        DeepLinkTarget.fromData({'type': 'id_verification_submitted'})?.kind,
        DeepLinkKind.idVerification,
      );
      expect(
        DeepLinkTarget.fromData({'type': 'report_resolved'})?.kind,
        DeepLinkKind.myReports,
      );
      expect(
        DeepLinkTarget.fromData({'type': 'feature_request_votes'})?.kind,
        DeepLinkKind.featureRequests,
      );
    });

    test('unknown or empty data goes nowhere instead of crashing', () {
      expect(DeepLinkTarget.fromData({'type': 'test'}), isNull);
      expect(DeepLinkTarget.fromData({}), isNull);
      expect(DeepLinkTarget.fromData({'booking_id': 'abc'}), isNull);
    });
  });
}
