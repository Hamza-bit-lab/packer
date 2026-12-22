import 'package:share_plus/share_plus.dart';

import '../api/api_client.dart';

/// Opens the system share sheet with a short message and a link to the web
/// page for the listing, which works for people without the app.
Future<void> shareListing({
  required String text,
  required String path, // e.g. /app/trips/12
}) {
  final link = '${ApiClient.webBaseUrl}$path';
  return SharePlus.instance.share(ShareParams(text: '$text\n$link'));
}
