import '../../../../core/database/app_database.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// Represents a session along with its associated network metadata.
class SessionWithNetwork {
  final Session session;
  final Network? network;

  const SessionWithNetwork({
    required this.session,
    this.network,
  });

  /// True when this record was manually created by the user (MAN-04).
  bool get isManual => session.recordType == 'manual';

  /// True when this record was restored after an unexpected monitoring interruption (NFR-07).
  bool get isRecovered =>
      session.recordType == 'recovered' ||
      (session.sourceUuid != null && session.sourceUuid!.endsWith('_recovered'));

  /// True when this is an automatic live monitoring session.
  bool get isMeasured => !isManual && !isRecovered;

  /// True when this record is eligible for network reassignment (PD-01: only
  /// measured unassigned sessions can be reassigned; recovered records are
  /// unverified and read-only, and manual records are edited directly).
  bool get canReassign => session.networkId == null && isMeasured;

  /// True when the session has user-provided or measured start/end time.
  /// False for date-only manual entries.
  bool get hasExactTimestamps => session.hasExactTimestamps;

  /// User notes, if any.
  String? get notes => session.notes;

  /// Displays the saved network name, `Unassigned` when the session has no
  /// network, or a fallback when the referenced network was deleted.
  String get networkName {
    if (session.networkId == null) {
      if (isRecovered) return 'Unassigned (Recovered)';
      if (isManual) return 'Unassigned (Manual)';
      return 'Unassigned';
    }
    return network?.name ?? 'Unknown Network';
  }

  /// Localized network display name for UI surfaces.
  String localizedNetworkName(AppLocalizations l10n) {
    if (session.networkId == null) {
      if (isRecovered) return l10n.unassignedRecovered;
      if (isManual) return l10n.unassignedManual;
      return l10n.unassigned;
    }
    return network?.name ?? l10n.unknownNetwork;
  }
}
