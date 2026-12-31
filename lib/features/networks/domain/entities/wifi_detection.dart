import '../../../../core/database/app_database.dart';

/// A detected Wi-Fi SSID awaiting an explicit user decision.
///
/// [matchedNetwork] is the saved profile whose name equals the SSID, or null
/// when the SSID is new. A name match is *never* treated as confirmation.
class WifiDetection {
  final String ssid;
  final Network? matchedNetwork;

  const WifiDetection({required this.ssid, this.matchedNetwork});

  bool get isSaved => matchedNetwork != null;
}
