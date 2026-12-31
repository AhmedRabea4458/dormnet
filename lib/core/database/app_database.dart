import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class Networks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().customConstraint('NOT NULL UNIQUE COLLATE NOCASE')();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Sessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get networkId =>
      integer().nullable().references(Networks, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime()();
  IntColumn get durationSeconds => integer()();
  IntColumn get downloadBytes => integer()();
  IntColumn get uploadBytes => integer()();
  IntColumn get totalBytes => integer()();
  /// UUID assigned by the native service. Used for idempotent import.
  /// Null for sessions created directly from Flutter (Phases 1–6).
  TextColumn get sourceUuid => text().nullable().unique()();
  /// Identifier of the Wi-Fi connection period this segment belongs to.
  ///
  /// A connection period starts when the device joins a Wi-Fi network and ends
  /// when it disconnects or joins another one. One period can contain several
  /// segments (for example "unassigned before confirmation" and "assigned
  /// after confirmation"); grouping them makes it explicit that they describe
  /// the same physical connection. Null for rows imported before v4.
  TextColumn get connectionPeriodId => text().nullable()();

  /// Classification of the session record:
  /// - `measured`: automatically captured live by native monitoring
  /// - `recovered`: restored from an unexpected interruption (NFR-07)
  /// - `manual`: user-entered historical usage (MAN-04)
  TextColumn get recordType => text().withDefault(const Constant('measured'))();

  /// Optional user notes for manual entries.
  TextColumn get notes => text().nullable()();

  /// True when the user supplied specific start and end timestamps.
  /// False for date-only manual entries (where internal startTime anchor is used).
  BoolColumn get hasExactTimestamps => boolean().withDefault(const Constant(true))();
}

/// One successful "reassign unassigned sessions" action.
///
/// A single user action that touches several sessions is stored as one
/// [ReassignmentOps] row plus one [ReassignmentItems] row per session, so it
/// can be undone as a single logical operation.
class ReassignmentOps extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// Network the sessions were moved to (null would mean Unassigned, which the
  /// UI never creates — Unassigned → Unassigned is a no-op).
  IntColumn get targetNetworkId =>
      integer().nullable().references(Networks, #id, onDelete: KeyAction.setNull)();

  /// Set when the operation was undone. Kept forever as local audit history.
  DateTimeColumn get undoneAt => dateTime().nullable()();
}

/// Per-session detail of a reassignment operation.
///
/// The old/new ids are plain integers (no foreign key) so the audit record
/// survives a network deletion. Traffic values are never stored here: they are
/// immutable and live only in [Sessions].
class ReassignmentItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get operationId =>
      integer().references(ReassignmentOps, #id, onDelete: KeyAction.cascade)();
  IntColumn get sessionId =>
      integer().references(Sessions, #id, onDelete: KeyAction.cascade)();
  IntColumn get previousNetworkId => integer().nullable()();
  IntColumn get newNetworkId => integer().nullable()();
}

/// Singleton local configuration for Global Daily Usage Alerts (ALT-01).
///
/// Stored as row `id = 1` with exact integer byte precision for the limit and
/// a JSON-encoded list of unique alert percentage thresholds.
class DailyAlertSettings extends Table {
  IntColumn get id => integer()();
  BoolColumn get alertsEnabled => boolean().withDefault(const Constant(false))();
  IntColumn get dailyLimitBytes => integer().nullable()();
  TextColumn get thresholdsJson =>
      text().withDefault(const Constant('[50,80,100]'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Tracks which daily usage alert thresholds have already been successfully
/// delivered for a given `Africa/Cairo` reporting day (ALT-03).
///
/// Composite primary key `(reportingDay, thresholdPercent)` guarantees at-most-
/// once delivery per day per threshold across app restarts and concurrent runs.
class DailyAlertDeliveries extends Table {
  /// Reporting day key in `YYYY-MM-DD` format (`Africa/Cairo`).
  TextColumn get reportingDay => text()();
  IntColumn get thresholdPercent => integer()();
  IntColumn get notificationId => integer()();
  DateTimeColumn get deliveredAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {reportingDay, thresholdPercent};
}

@DriftDatabase(tables: [
  Networks,
  Sessions,
  ReassignmentOps,
  ReassignmentItems,
  DailyAlertSettings,
  DailyAlertDeliveries,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  static AppDatabase? _instance;
  static AppDatabase get instance => _instance ??= AppDatabase();

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
      },
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          // v1 only had the networks table. Creating `sessions` here yields the
          // current shape, so the later column steps must not run again.
          await m.createTable(sessions);
        } else if (from < 3) {
          // SQLite cannot add a UNIQUE column with `ALTER TABLE ... ADD COLUMN`
          // (it throws "Cannot add a UNIQUE column"), so the table has to be
          // recreated and its rows copied over.
          await m.alterTable(
            TableMigration(
              sessions,
              newColumns: [
                sessions.sourceUuid,
                sessions.connectionPeriodId,
                sessions.recordType,
                sessions.notes,
                sessions.hasExactTimestamps,
              ],
            ),
          );
        } else {
          if (from < 4) {
            // Plain nullable TEXT column — legal for a direct ADD COLUMN.
            await m.addColumn(sessions, sessions.connectionPeriodId);
          }
          if (from < 5) {
            await m.addColumn(sessions, sessions.recordType);
            await m.addColumn(sessions, sessions.notes);
            await m.addColumn(sessions, sessions.hasExactTimestamps);

            // Backfill existing recovered records based on sourceUuid suffix
            await customStatement(
              "UPDATE sessions SET record_type = 'recovered' WHERE source_uuid LIKE '%_recovered'",
            );
          }
        }

        // Every pre-v4 install (v1, v2, and v3) is missing the reassignment
        // audit tables. Creating them outside the branches above ensures no
        // upgrade path skips them while leaving existing v4+ audit data intact.
        if (from < 4) {
          await m.createTable(reassignmentOps);
          await m.createTable(reassignmentItems);
        }

        if (from < 6) {
          await m.createTable(dailyAlertSettings);
        }

        if (from < 7) {
          await m.createTable(dailyAlertDeliveries);
        }
      },
    );
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'dormnet_mini');
  }
}
