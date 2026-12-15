import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local SQLite database opener and schema migration manager for StepUp.
///
/// The database starts completely empty with zero seed/demo rows.
class StepDatabase {
  const StepDatabase._();

  static const String databaseName = 'stepup.db';
  static const int currentVersion = 2;

  static const String tableDailySteps = 'daily_steps';
  static const String tableSensorCheckpoint = 'sensor_checkpoint';

  static Future<Database> open({
    DatabaseFactory? factory,
    String? pathOverride,
  }) async {
    final dbFactory = factory ?? databaseFactory;
    final dbPath =
        pathOverride ?? p.join(await getDatabasesPath(), databaseName);

    return dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: currentVersion,
        onCreate: createV2Schema,
        onUpgrade: migrateSchema,
      ),
    );
  }

  static Future<void> createV2Schema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableDailySteps (
        date_key TEXT PRIMARY KEY,
        sensor_steps INTEGER NOT NULL DEFAULT 0,
        manual_steps INTEGER NOT NULL DEFAULT 0,
        goal_steps INTEGER NOT NULL DEFAULT 10000,
        note TEXT,
        updated_at INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_daily_steps_updated_at
      ON $tableDailySteps (updated_at)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableSensorCheckpoint (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        active_date_key TEXT NOT NULL,
        last_raw_boot_steps INTEGER,
        day_baseline_raw_steps INTEGER,
        accumulated_before_reset INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  /// Creates the original v1 schema (used in migration verification tests).
  static Future<void> createV1Schema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableDailySteps (
        date_key TEXT PRIMARY KEY,
        sensor_steps INTEGER NOT NULL DEFAULT 0,
        manual_steps INTEGER NOT NULL DEFAULT 0,
        goal_steps INTEGER NOT NULL DEFAULT 10000
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableSensorCheckpoint (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        active_date_key TEXT NOT NULL,
        last_raw_boot_steps INTEGER,
        day_baseline_raw_steps INTEGER,
        accumulated_before_reset INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  static Future<void> migrateSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2 && newVersion >= 2) {
      await _addColumnIfMissing(
        db,
        table: tableDailySteps,
        column: 'note',
        definition: 'TEXT',
      );
      await _addColumnIfMissing(
        db,
        table: tableDailySteps,
        column: 'updated_at',
        definition: 'INTEGER NOT NULL DEFAULT 0',
      );
      await _addColumnIfMissing(
        db,
        table: tableSensorCheckpoint,
        column: 'updated_at',
        definition: 'INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_daily_steps_updated_at
        ON $tableDailySteps (updated_at)
      ''');
    }
  }

  static Future<void> _addColumnIfMissing(
    Database db, {
    required String table,
    required String column,
    required String definition,
  }) async {
    final columns = await db.rawQuery('PRAGMA table_info($table)');
    final exists = columns.any((row) => row['name'] == column);
    if (!exists) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
    }
  }
}
