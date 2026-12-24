import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:mendaki/core/config/supabase_config.dart';
import 'package:mendaki/core/services/gpx_parser_service.dart';
import 'package:mendaki/core/services/image_cache_manager.dart';
import 'package:mendaki/core/services/offline_map_service.dart';
import 'package:mendaki/models/mountain.dart';
import 'package:path_provider/path_provider.dart';

class GpxStorageService {
  @visibleForTesting
  static String? customGpxDirectoryPath;

  static final Map<String, bool> _gpxDownloadedCache = {};

  /// Mengambil status download GPX dari memori cache (sinkron tanpa async disk I/O)
  static bool? isGpxDownloadedCached(String mountainId) {
    return _gpxDownloadedCache[mountainId];
  }

  /// Menyimpan status download GPX ke memori cache
  static void setGpxDownloadedCache(String mountainId, bool isDownloaded) {
    _gpxDownloadedCache[mountainId] = isDownloaded;
  }

  /// Mendapatkan path direktori penyimpanan GPX offline
  static Future<String> getGpxDirectoryPath() async {
    if (customGpxDirectoryPath != null) {
      final gpxDir = Directory('$customGpxDirectoryPath/gpx');
      if (!await gpxDir.exists()) {
        await gpxDir.create(recursive: true);
      }
      return gpxDir.path;
    }

    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      final gpxDir = Directory('${Directory.systemTemp.path}/gpx');
      if (!await gpxDir.exists()) {
        await gpxDir.create(recursive: true);
      }
      return gpxDir.path;
    }

    Directory targetDir;
    try {
      targetDir = await getApplicationDocumentsDirectory();
    } catch (e) {
      debugPrint(
        'path_provider belum ter-link di binary yang berjalan. Menggunakan fallback direktori sistem: $e',
      );
      targetDir = Directory.systemTemp;
    }

    final gpxDir = Directory('${targetDir.path}/gpx');
    if (!await gpxDir.exists()) {
      await gpxDir.create(recursive: true);
    }
    return gpxDir.path;
  }

  /// Mendapatkan path file GPX lokal untuk suatu gunung
  static Future<String> getLocalGpxFilePath(String mountainId) async {
    final dirPath = await getGpxDirectoryPath();
    return '$dirPath/$mountainId.gpx';
  }

  /// Mendapatkan path file metadata GPX untuk caching dan versioning (ETag)
  static Future<String> getLocalMetadataFilePath(String mountainId) async {
    final dirPath = await getGpxDirectoryPath();
    return '$dirPath/$mountainId.meta.json';
  }

  /// Mendapatkan path file data gunung lokal (JSON)
  static Future<String> getLocalMountainFilePath(String mountainId) async {
    final dirPath = await getGpxDirectoryPath();
    return '$dirPath/$mountainId.mountain.json';
  }

  /// Mendapatkan path file foto gunung lokal
  static Future<String> getLocalImageFilePath(String mountainId) async {
    final dirPath = await getGpxDirectoryPath();
    return '$dirPath/$mountainId.image.jpg';
  }

  /// Menghitung total ukuran berkas GPX (.gpx dan .mountain.json) offline (dalam bytes)
  static Future<int> getTotalGpxSizeBytes() async {
    try {
      final dirPath = await getGpxDirectoryPath();
      final dir = Directory(dirPath);
      if (!await dir.exists()) return 0;

      int totalBytes = 0;
      await for (final entity
          in dir.list(recursive: false, followLinks: false)) {
        if (entity is File) {
          // Hanya hitung berkas GPX dan data metadata (tidak termasuk foto)
          if (!entity.path.endsWith('.image.jpg')) {
            totalBytes += await entity.length();
          }
        }
      }
      return totalBytes;
    } catch (e) {
      debugPrint('Error calculating total GPX size: $e');
      return 0;
    }
  }

  /// Menghitung total ukuran berkas foto/gambar gunung offline (dalam bytes)
  static Future<int> getTotalImagesSizeBytes() async {
    int totalBytes = 0;
    try {
      // 1. Gambar gunung yang diunduh offline (.image.jpg)
      final dirPath = await getGpxDirectoryPath();
      final dir = Directory(dirPath);
      if (await dir.exists()) {
        await for (final entity
            in dir.list(recursive: false, followLinks: false)) {
          if (entity is File && entity.path.endsWith('.image.jpg')) {
            totalBytes += await entity.length();
          }
        }
      }

      // 2. Cache gambar network (MountainImageCacheManager)
      try {
        final tempDir = await getTemporaryDirectory();
        final cacheDir = Directory('${tempDir.path}/mountain_image_cache');
        if (await cacheDir.exists()) {
          await for (final entity
              in cacheDir.list(recursive: true, followLinks: false)) {
            if (entity is File) {
              totalBytes += await entity.length();
            }
          }
        }
      } catch (_) {}

      return totalBytes;
    } catch (e) {
      debugPrint('Error calculating total images size: $e');
      return totalBytes;
    }
  }

  /// Menyimpan data Mountain lengkap beserta routes & foto secara offline
  static Future<void> saveDownloadedMountain(Mountain mountain) async {
    try {
      String? localImagePath;

      // Unduh & simpan foto gunung secara offline jika ada URL
      if (mountain.imageUrl != null && mountain.imageUrl!.isNotEmpty) {
        final imgPath = await getLocalImageFilePath(mountain.id);
        final imgFile = File(imgPath);
        if (!await imgFile.exists() || await imgFile.length() == 0) {
          final client = HttpClient();
          try {
            final request = await client.getUrl(Uri.parse(mountain.imageUrl!));
            final response = await request.close();
            if (response.statusCode == 200) {
              final sink = imgFile.openWrite();
              await response.pipe(sink);
              localImagePath = imgPath;
            }
          } catch (e) {
            debugPrint('Gagal mengunduh foto gunung ${mountain.id} offline: $e');
          } finally {
            client.close();
          }
        } else {
          localImagePath = imgPath;
        }
      }

      final isMap = await OfflineMapService.isOfflineMapDownloaded(mountain.id);
      final isGpx = await isGpxDownloaded(mountain.id);

      final mountainToSave = mountain.copyWith(
        isGpxReady: isGpx || mountain.isGpxReady,
        isMapReady: isMap || mountain.isMapReady,
        localImagePath: localImagePath ?? mountain.localImagePath,
      );

      final filePath = await getLocalMountainFilePath(mountain.id);
      final file = File(filePath);
      await file.writeAsString(jsonEncode(mountainToSave.toJson()));
      debugPrint('✅ Data gunung & rute ${mountain.id} berhasil disimpan offline di $filePath');
    } catch (e) {
      debugPrint('Error menyimpan data gunung offline: $e');
    }
  }

  /// Mengambil data Mountain dari penyimpanan lokal offline
  static Future<Mountain?> getDownloadedMountain(String mountainId) async {
    try {
      final filePath = await getLocalMountainFilePath(mountainId);
      final file = File(filePath);
      if (await file.exists()) {
        final content = await file.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        var m = Mountain.fromJson(json);

        // Periksa apakah foto lokal ada
        final imgPath = await getLocalImageFilePath(mountainId);
        if (await File(imgPath).exists()) {
          m = m.copyWith(localImagePath: imgPath);
        }
        final isGpx = await isGpxDownloaded(mountainId);
        final isMap = await OfflineMapService.isOfflineMapDownloaded(mountainId);
        final mapDownloadedAt = isMap
            ? await OfflineMapService.getOfflineMapDownloadedAt(mountainId)
            : null;
        return m.copyWith(
          isGpxReady: isGpx,
          isMapReady: isMap,
          mapDownloadedAt: mapDownloadedAt,
        );
      }
    } catch (e) {
      debugPrint('Error membaca data gunung offline untuk $mountainId: $e');
    }
    return null;
  }

  /// Mengambil semua daftar Mountain yang sudah tersimpan offline di perangkat.
  /// Jika [onlyFullyReady] bernilai true, hanya mengembalikan gunung yang kedua-duanya
  /// (berkas GPX dan paket peta offline) sudah siap di perangkat.
  static Future<List<Mountain>> getDownloadedMountains({
    bool onlyFullyReady = true,
  }) async {
    final List<Mountain> list = [];
    final Set<String> processedIds = {};

    try {
      final dirPath = await getGpxDirectoryPath();
      final dir = Directory(dirPath);
      if (!await dir.exists()) return [];

      final files = dir.listSync();
      files.sort((a, b) {
        final aTime = a is File
            ? a.lastModifiedSync()
            : DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b is File
            ? b.lastModifiedSync()
            : DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });

      // 1. Baca semua file .mountain.json
      for (final entity in files) {
        if (entity is File && entity.path.endsWith('.mountain.json')) {
          try {
            final content = await entity.readAsString();
            final json = jsonDecode(content) as Map<String, dynamic>;
            var m = Mountain.fromJson(json);
            final imgPath = await getLocalImageFilePath(m.id);
            if (await File(imgPath).exists()) {
              m = m.copyWith(localImagePath: imgPath);
            }
            final isGpx = await isGpxDownloaded(m.id);
            final isMap = await OfflineMapService.isOfflineMapDownloaded(m.id);

            if (onlyFullyReady && (!isGpx || !isMap)) {
              continue;
            }

            final mapDownloadedAt = isMap
                ? await OfflineMapService.getOfflineMapDownloadedAt(m.id)
                : null;
            list.add(
              m.copyWith(
                isGpxReady: isGpx,
                isMapReady: isMap,
                mapDownloadedAt: mapDownloadedAt,
              ),
            );
            processedIds.add(m.id);
          } catch (e) {
            debugPrint('Error parse ${entity.path}: $e');
          }
        }
      }

      // 2. Pemulihan otomatis: jika file .gpx ada di disk tapi belum ada file .mountain.json
      for (final entity in files) {
        if (entity is File && entity.path.endsWith('.gpx')) {
          final fileName = entity.uri.pathSegments.last;
          final mountainId = fileName.substring(0, fileName.length - 4);
          if (!processedIds.contains(mountainId) && await entity.length() > 0) {
            try {
              final isMap =
                  await OfflineMapService.isOfflineMapDownloaded(mountainId);
              if (onlyFullyReady && !isMap) {
                continue;
              }
              final gpxData = await GpxParserService.parseFile(entity);
              final mapDownloadedAt = isMap
                  ? await OfflineMapService.getOfflineMapDownloadedAt(mountainId)
                  : null;
              final m = Mountain(
                id: mountainId,
                name: gpxData.name.isNotEmpty
                    ? gpxData.name
                    : Mountain.formatRouteName(mountainId),
                elevation: 0,
                location: '',
                province: '',
                difficulty: 3,
                estimatedTime: '',
                isGpxReady: true,
                isMapReady: isMap,
                mapDownloadedAt: mapDownloadedAt,
              );
              list.add(m);
              processedIds.add(mountainId);
              saveDownloadedMountain(m);
            } catch (e) {
              debugPrint('Error recovering mountain from gpx $fileName: $e');
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error getDownloadedMountains: $e');
    }

    final indexed = list.asMap().entries.toList();
    indexed.sort((a, b) {
      final aTime = a.value.mapDownloadedAt;
      final bTime = b.value.mapDownloadedAt;
      if (aTime != null && bTime == null) return -1;
      if (aTime == null && bTime != null) return 1;
      if (aTime != null && bTime != null) {
        final cmp = bTime.compareTo(aTime);
        if (cmp != 0) return cmp;
      }
      return a.key.compareTo(b.key);
    });
    return indexed.map((entry) => entry.value).toList();
  }

  /// Menghitung total gunung yang sudah tersimpan offline lengkap di perangkat
  static Future<int> getDownloadedMountainsCount({
    bool onlyFullyReady = true,
  }) async {
    final list = await getDownloadedMountains(onlyFullyReady: onlyFullyReady);
    return list.length;
  }

  /// Menghapus semua berkas GPX dan data gunung offline (.gpx, .json)
  static Future<void> deleteAllGpxFiles() async {
    _gpxDownloadedCache.clear();
    try {
      final dirPath = await getGpxDirectoryPath();
      final dir = Directory(dirPath);
      if (!await dir.exists()) return;

      final entities = dir.listSync(recursive: false, followLinks: false);
      for (final entity in entities) {
        if (entity is File) {
          // Jangan hapus gambar jika user hanya menghapus kategori GPX
          if (!entity.path.endsWith('.image.jpg')) {
            try {
              entity.deleteSync();
            } catch (e) {
              debugPrint('Error deleting GPX file ${entity.path}: $e');
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error deleting all GPX files: $e');
    }
  }

  /// Menghapus semua foto gunung lokal dan mengosongkan cache gambar network
  static Future<void> deleteAllImages() async {
    try {
      // 1. Hapus gambar lokal .image.jpg di folder gpx
      final dirPath = await getGpxDirectoryPath();
      final dir = Directory(dirPath);
      if (await dir.exists()) {
        final entities = dir.listSync(recursive: false, followLinks: false);
        for (final entity in entities) {
          if (entity is File && entity.path.endsWith('.image.jpg')) {
            try {
              entity.deleteSync();
            } catch (e) {
              debugPrint('Error deleting image file ${entity.path}: $e');
            }
          }
        }
      }

      // 2. Kosongkan cache manager gambar network
      try {
        await MountainImageCacheManager.instance.emptyCache();
      } catch (e) {
        debugPrint('Error emptying MountainImageCacheManager: $e');
      }

      // 3. Bersihkan direktori temporary cache jika ada
      try {
        final tempDir = await getTemporaryDirectory();
        final cacheDir = Directory('${tempDir.path}/mountain_image_cache');
        if (await cacheDir.exists()) {
          await cacheDir.delete(recursive: true);
        }
      } catch (_) {}
    } catch (e) {
      debugPrint('Error deleting all images: $e');
    }
  }

  /// Menghapus paket data gunung offline (gpx, metadata, mountain json, foto)
  static Future<void> deleteDownloadedMountain(String mountainId) async {
    _gpxDownloadedCache[mountainId] = false;
    try {
      final gpxPath = await getLocalGpxFilePath(mountainId);
      final metaPath = await getLocalMetadataFilePath(mountainId);
      final mtnPath = await getLocalMountainFilePath(mountainId);
      final imgPath = await getLocalImageFilePath(mountainId);

      for (final p in [gpxPath, '$gpxPath.tmp', metaPath, mtnPath, imgPath]) {
        final f = File(p);
        if (await f.exists()) {
          await f.delete();
        }
      }
    } catch (e) {
      debugPrint('Error deleting downloaded mountain $mountainId: $e');
    }
  }

  /// Membaca metadata GPX lokal
  static Future<Map<String, dynamic>?> getLocalMetadata(String mountainId) async {
    try {
      final metaPath = await getLocalMetadataFilePath(mountainId);
      final metaFile = File(metaPath);
      if (await metaFile.exists()) {
        final content = await metaFile.readAsString();
        return jsonDecode(content) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('Error membaca metadata untuk $mountainId: $e');
    }
    return null;
  }

  /// Menyimpan metadata GPX lokal (ETag, Last-Modified, size)
  static Future<void> saveLocalMetadata({
    required String mountainId,
    String? etag,
    String? lastModified,
    int? contentLength,
  }) async {
    try {
      final metaPath = await getLocalMetadataFilePath(mountainId);
      final metaFile = File(metaPath);
      final data = {
        'etag': etag,
        'lastModified': lastModified,
        'contentLength': contentLength,
        'updatedAt': DateTime.now().toIso8601String(),
      };
      await metaFile.writeAsString(jsonEncode(data));
    } catch (e) {
      debugPrint('Error menyimpan metadata untuk $mountainId: $e');
    }
  }

  /// Mengecek apakah file GPX untuk gunung ini sudah tersimpan di perangkat
  static Future<bool> isGpxDownloaded(String mountainId) async {
    try {
      final filePath = await getLocalGpxFilePath(mountainId);
      final file = File(filePath);
      if (await file.exists()) {
        final length = await file.length();
        final ready = length > 0;
        _gpxDownloadedCache[mountainId] = ready;
        return ready;
      }
      _gpxDownloadedCache[mountainId] = false;
      return false;
    } catch (_) {
      _gpxDownloadedCache[mountainId] = false;
      return false;
    }
  }

  /// Mengambil objek File GPX lokal jika ada
  static Future<File?> getLocalGpxFile(String mountainId) async {
    final filePath = await getLocalGpxFilePath(mountainId);
    final file = File(filePath);
    if (await file.exists() && await file.length() > 0) {
      return file;
    }
    return null;
  }

  /// Mengecek apakah ada pembaruan GPX di Supabase Storage via HTTP HEAD (ETag / Last-Modified).
  /// Jika terdeteksi file baru atau belum ada di lokal, otomatis mengunduh dan mengembalikan File yang baru.
  /// Jika file lokal sudah yang terbaru, mengembalikan null.
  static Future<File?> checkAndSyncGpx({
    required String mountainId,
    void Function(double progress)? onProgress,
  }) async {
    final url =
        '${SupabaseConfig.supabaseUrl}/storage/v1/object/authenticated/${SupabaseConfig.gpxBucket}/$mountainId.gpx';

    final client = HttpClient();
    try {
      // 1. Kirim HTTP HEAD request (ringan, 0 byte payload)
      final request = await client.openUrl('HEAD', Uri.parse(url));
      if (SupabaseConfig.supabaseAnonKey.isNotEmpty) {
        request.headers.set('apikey', SupabaseConfig.supabaseAnonKey);
        request.headers.set(
          'Authorization',
          'Bearer ${SupabaseConfig.supabaseAnonKey}',
        );
      }
      final response = await request.close();

      if (response.statusCode != 200) {
        debugPrint(
          'HTTP HEAD untuk $mountainId.gpx status ${response.statusCode}',
        );
        return null;
      }

      final remoteEtag = response.headers.value('etag');
      final remoteLastModified = response.headers.value('last-modified');
      final remoteContentLength = response.contentLength;

      // 2. Bandingkan dengan metadata lokal
      final localFile = await getLocalGpxFile(mountainId);
      final localMeta = await getLocalMetadata(mountainId);

      if (localFile != null && localMeta != null) {
        final localEtag = localMeta['etag'];
        final localLastMod = localMeta['lastModified'];

        // Jika ETag cocok (atau fallback last-modified cocok), file lokal sudah versi terbaru
        final isMatch = (remoteEtag != null && remoteEtag == localEtag) ||
            (remoteEtag == null &&
                remoteLastModified != null &&
                remoteLastModified == localLastMod &&
                localFile.lengthSync() == remoteContentLength);

        if (isMatch) {
          debugPrint(
            '✅ File GPX $mountainId sudah up-to-date (ETag cocok: $remoteEtag)',
          );
          return null;
        }
      }

      // 3. ETag berbeda atau metadata belum ada -> download pembaruan
      debugPrint(
        '🔄 Versi baru GPX terdeteksi di Supabase untuk $mountainId (Remote ETag: $remoteEtag, Local: ${localMeta?['etag']}). Mengunduh versi terbaru...',
      );

      final updatedFile = await downloadAndSaveGpx(
        mountainId: mountainId,
        onProgress: onProgress,
      );

      return updatedFile;
    } catch (e) {
      debugPrint('Error saat sinkronisasi GPX $mountainId: $e');
      return null;
    } finally {
      client.close();
    }
  }

  /// Mengunduh file GPX dari Supabase Storage dengan streaming progress (0.0 - 1.0)
  /// dan otomatis menyimpan metadata ETag untuk sinkronisasi berikutnya
  static Future<File?> downloadAndSaveGpx({
    required String mountainId,
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final finalPath = await getLocalGpxFilePath(mountainId);
    final tempPath = '$finalPath.tmp';
    final tempFile = File(tempPath);

    // Hapus file sementara jika ada dari proses sebelumnya yang terputus
    if (await tempFile.exists()) {
      await tempFile.delete();
    }

    final url =
        '${SupabaseConfig.supabaseUrl}/storage/v1/object/authenticated/${SupabaseConfig.gpxBucket}/$mountainId.gpx';

    final client = HttpClient();
    IOSink? sink;

    try {
      final request = await client.getUrl(Uri.parse(url));
      if (SupabaseConfig.supabaseAnonKey.isNotEmpty) {
        request.headers.set('apikey', SupabaseConfig.supabaseAnonKey);
        request.headers.set(
          'Authorization',
          'Bearer ${SupabaseConfig.supabaseAnonKey}',
        );
      }
      final response = await request.close();

      if (response.statusCode != 200) {
        String serverMessage = '';
        try {
          final errorBody = await response.transform(utf8.decoder).join();
          if (errorBody.isNotEmpty) {
            final json = jsonDecode(errorBody);
            serverMessage =
                (json is Map) ? (json['message'] ?? json['error'] ?? '') : '';
          }
        } catch (_) {}

        final detail = serverMessage.isNotEmpty ? ': $serverMessage' : '';
        throw HttpException(
          'Gagal mengunduh file GPX (HTTP ${response.statusCode}$detail)',
          uri: Uri.parse(url),
        );
      }

      final etag = response.headers.value('etag');
      final lastModified = response.headers.value('last-modified');
      final totalBytes = response.contentLength;
      int receivedBytes = 0;

      final activeSink = tempFile.openWrite();
      sink = activeSink;

      await for (final chunk in response) {
        if (isCancelled?.call() == true) {
          await activeSink.close();
          sink = null;
          if (await tempFile.exists()) {
            await tempFile.delete();
          }
          client.close(force: true);
          return null;
        }
        activeSink.add(chunk);
        receivedBytes += chunk.length;

        if (totalBytes > 0 && onProgress != null) {
          final progress = (receivedBytes / totalBytes).clamp(0.0, 1.0);
          onProgress(progress);
        }
      }

      if (isCancelled?.call() == true) {
        await activeSink.close();
        sink = null;
        if (await tempFile.exists()) {
          await tempFile.delete();
        }
        return null;
      }

      await activeSink.flush();
      await activeSink.close();
      sink = null;

      // Pindahkan dari temp ke final file secara atomik
      final finalFile = File(finalPath);
      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await tempFile.rename(finalPath);

      // Simpan metadata ETag & Last-Modified untuk auto-update
      await saveLocalMetadata(
        mountainId: mountainId,
        etag: etag,
        lastModified: lastModified,
        contentLength: totalBytes,
      );

      _gpxDownloadedCache[mountainId] = true;

      if (onProgress != null) {
        onProgress(1.0);
      }

      return finalFile;
    } catch (e) {
      debugPrint('Error saat mengunduh GPX: $e');
      if (sink != null) {
        try {
          await sink.close();
        } catch (_) {}
      }
      if (await tempFile.exists()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
      rethrow;
    } finally {
      client.close();
    }
  }
}
