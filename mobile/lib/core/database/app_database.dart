import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:pixora/core/database/tables.dart';

part 'app_database.g.dart';

/// Centralized Drift SQLite database for Pixora local photo metadata,
/// recoverable import batches/jobs, and future on-device AI tables.
@DriftDatabase(
  tables: [
    ImportedPhotos,
    ImportBatches,
    ProcessingJobs,
    People,
    DetectedFaces,
    FaceRecognitionResults,
    PhotoAiStates,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openDefaultConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          await m.addColumn(detectedFaces, detectedFaces.faceIndex);
          await m.addColumn(detectedFaces, detectedFaces.embeddingModelVersion);
          await m.createTable(photoAiStates);
        }
        if (from < 3) {
          await m.addColumn(
            faceRecognitionResults,
            faceRecognitionResults.assignmentSource,
          );
        }
      },
      beforeOpen: (OpeningDetails details) async {
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }

  static QueryExecutor _openDefaultConnection() {
    return driftDatabase(
      name: 'pixora_metadata',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }
}
