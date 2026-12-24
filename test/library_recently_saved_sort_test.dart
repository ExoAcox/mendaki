import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mendaki/core/services/gpx_storage_service.dart';
import 'package:mendaki/core/services/mountain_sort_service.dart';
import 'package:mendaki/core/services/offline_map_service.dart';
import 'package:mendaki/models/mountain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  Future<void> seedMountain({
    required String id,
    required String name,
    required DateTime mapDownloadedAt,
    required DateTime mountainJsonModifiedAt,
  }) async {
    final gpxPath = await GpxStorageService.getLocalGpxFilePath(id);
    await File(gpxPath).writeAsString('<gpx></gpx>');

    final mtnPath = await GpxStorageService.getLocalMountainFilePath(id);
    final mountain = Mountain(
      id: id,
      name: name,
      elevation: 3000,
      location: 'Loc',
      province: 'Prov',
      difficulty: 2,
      estimatedTime: '5 Jam',
      isGpxReady: true,
      isMapReady: true,
    );
    final mtnFile = File(mtnPath);
    await mtnFile.writeAsString(jsonEncode(mountain.toJson()));
    await mtnFile.setLastModified(mountainJsonModifiedAt);

    final mapDir = await OfflineMapService.getOfflineTilesDir(id);
    await mapDir.create(recursive: true);
    await OfflineMapService.writeOfflineMapMetadata(
      mountainTilesDir: mapDir,
      mountainId: id,
      totalTiles: 10,
      totalBytes: 1024,
      zoomLevels: const [13, 16],
      now: mapDownloadedAt,
    );
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mendaki_library_sort_');
    GpxStorageService.customGpxDirectoryPath = tempDir.path;
    OfflineMapService.customOfflineBasePath = tempDir.path;
  });

  tearDown(() async {
    GpxStorageService.customGpxDirectoryPath = null;
    OfflineMapService.customOfflineBasePath = null;
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'getDownloadedMountains sorts by map downloadedAt desc regardless of mountain.json lastModified',
    () async {
      await seedMountain(
        id: 'slamet',
        name: 'Gunung Slamet',
        mapDownloadedAt: DateTime.utc(2026, 1, 1, 8, 0),
        mountainJsonModifiedAt: DateTime.utc(2026, 1, 10, 8, 0),
      );
      await seedMountain(
        id: 'prau',
        name: 'Gunung Prau',
        mapDownloadedAt: DateTime.utc(2026, 1, 3, 8, 0),
        mountainJsonModifiedAt: DateTime.utc(2026, 1, 1, 8, 0),
      );
      await seedMountain(
        id: 'merbabu',
        name: 'Gunung Merbabu',
        mapDownloadedAt: DateTime.utc(2026, 1, 2, 8, 0),
        mountainJsonModifiedAt: DateTime.utc(2026, 1, 5, 8, 0),
      );

      final list = await GpxStorageService.getDownloadedMountains(
        onlyFullyReady: true,
      );

      expect(list.map((m) => m.id).toList(), ['prau', 'merbabu', 'slamet']);
    },
  );

  test(
    'saveDownloadedMountain on an older mountain does not change library order',
    () async {
      await seedMountain(
        id: 'slamet',
        name: 'Gunung Slamet',
        mapDownloadedAt: DateTime.utc(2026, 1, 1, 8, 0),
        mountainJsonModifiedAt: DateTime.utc(2026, 1, 1, 8, 0),
      );
      await seedMountain(
        id: 'prau',
        name: 'Gunung Prau',
        mapDownloadedAt: DateTime.utc(2026, 1, 2, 8, 0),
        mountainJsonModifiedAt: DateTime.utc(2026, 1, 2, 8, 0),
      );

      // Simulate DetailScreen online refresh or background GPX sync rewriting .mountain.json
      final slamet = await GpxStorageService.getDownloadedMountain('slamet');
      expect(slamet, isNotNull);
      await GpxStorageService.saveDownloadedMountain(
        slamet!.copyWith(location: 'Purbalingga Updated'),
      );

      final list = await GpxStorageService.getDownloadedMountains(
        onlyFullyReady: true,
      );
      expect(list.map((m) => m.id).toList(), ['prau', 'slamet']);
    },
  );

  test(
    'writeOfflineMapMetadata preserves original downloadedAt on subsequent writes',
    () async {
      final mapDir = await OfflineMapService.getOfflineTilesDir('merbabu');
      await mapDir.create(recursive: true);

      final firstTime = DateTime.utc(2026, 2, 1, 10, 30);
      final laterTime = DateTime.utc(2026, 5, 1, 12, 0);

      await OfflineMapService.writeOfflineMapMetadata(
        mountainTilesDir: mapDir,
        mountainId: 'merbabu',
        totalTiles: 10,
        totalBytes: 2048,
        zoomLevels: const [13, 16],
        now: firstTime,
      );

      await OfflineMapService.writeOfflineMapMetadata(
        mountainTilesDir: mapDir,
        mountainId: 'merbabu',
        totalTiles: 12,
        totalBytes: 4096,
        zoomLevels: const [13, 16],
        now: laterTime,
      );

      final savedTime = await OfflineMapService.getOfflineMapDownloadedAt(
        'merbabu',
      );
      expect(savedTime, firstTime);

      final metaJson =
          jsonDecode(await File('${mapDir.path}/.metadata.json').readAsString())
              as Map<String, dynamic>;
      expect(metaJson['totalTiles'], 12);
      expect(metaJson['totalBytes'], 4096);
    },
  );

  test(
    'getOfflineMapSizeBytes backfill preserves legacy metadata lastModified as downloadedAt',
    () async {
      const mountainId = 'legacy_mtn';
      final mapDir = await OfflineMapService.getOfflineTilesDir(mountainId);
      await mapDir.create(recursive: true);

      final tileFile = File('${mapDir.path}/13/1/1.png');
      await tileFile.parent.create(recursive: true);
      await tileFile.writeAsBytes(List<int>.filled(128, 7));

      final metaFile = File('${mapDir.path}/.metadata.json');
      await metaFile.writeAsString(jsonEncode({'mountainId': mountainId}));

      final legacyTimestamp = DateTime.utc(2025, 12, 15, 6, 0);
      await metaFile.setLastModified(legacyTimestamp);

      final bytes = await OfflineMapService.getOfflineMapSizeBytes(mountainId);
      expect(bytes, greaterThan(128));

      final savedTime = await OfflineMapService.getOfflineMapDownloadedAt(
        mountainId,
      );
      expect(savedTime?.toUtc(), legacyTimestamp);
    },
  );

  test(
    'MountainSortService.sort recentlySaved sorts by mapDownloadedAt desc and keeps original order for ties/null',
    () {
      final t1 = DateTime.utc(2026, 1, 1, 8, 0);
      final t2 = DateTime.utc(2026, 1, 2, 8, 0);
      final mountains = [
        const Mountain(
          id: 'null_first',
          name: 'Null First',
          elevation: 1000,
          location: '',
          province: '',
          estimatedTime: '',
        ),
        Mountain(
          id: 'old',
          name: 'Old',
          elevation: 1000,
          location: '',
          province: '',
          estimatedTime: '',
          mapDownloadedAt: t1,
        ),
        Mountain(
          id: 'tie_a',
          name: 'Tie A',
          elevation: 1000,
          location: '',
          province: '',
          estimatedTime: '',
          mapDownloadedAt: t2,
        ),
        const Mountain(
          id: 'null_second',
          name: 'Null Second',
          elevation: 1000,
          location: '',
          province: '',
          estimatedTime: '',
        ),
        Mountain(
          id: 'tie_b',
          name: 'Tie B',
          elevation: 1000,
          location: '',
          province: '',
          estimatedTime: '',
          mapDownloadedAt: t2,
        ),
      ];

      final sorted = MountainSortService.sort(
        mountains,
        MountainSortOption.recentlySaved,
      );

      expect(sorted.map((m) => m.id).toList(), [
        'tie_a',
        'tie_b',
        'old',
        'null_first',
        'null_second',
      ]);
    },
  );
}

