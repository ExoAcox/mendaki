import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:latlong2/latlong.dart';
import 'package:mendaki/core/services/gpx_parser_service.dart';
import 'package:mendaki/core/services/gpx_storage_service.dart';
import 'package:mendaki/core/services/offline_map_service.dart';
import 'package:mendaki/models/mountain.dart';

enum DownloadType { gpx, map }

class DownloadTask {
  final Mountain mountain;
  final DownloadType type;
  double progress;
  bool isCancelled;
  String statusText;
  DateTime lastNotificationTime;
  int lastNotificationProgress;

  DownloadTask({
    required this.mountain,
    required this.type,
    this.progress = 0.0,
    this.isCancelled = false,
    this.statusText = '',
  }) : lastNotificationTime = DateTime.fromMillisecondsSinceEpoch(0),
       lastNotificationProgress = -1;
}

/// Layanan terpusat untuk mengelola unduhan terpisah antara data GPX dan Peta Offline
class DownloadService extends ChangeNotifier {
  DownloadService._internal();
  static final DownloadService instance = DownloadService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  final Map<String, DownloadTask> _tasks = {};
  final Set<String> _recentlyCancelledKeys = {};
  bool _isInitialized = false;
  bool _permissionRequested = false;
  bool _hasShownBlockedPrompt = false;

  /// Menandakan unduhan dimulai saat izin notifikasi diblokir sehingga UI dapat menampilkan ajakan ke Pengaturan.
  final ValueNotifier<bool> blockedNotificationPrompt = ValueNotifier<bool>(false);

  static const MethodChannel _settingsChannel = MethodChannel(
    'ayo.mendaki.bersama/settings',
  );
  static const MethodChannel _fgChannel = MethodChannel(
    'ayo.mendaki.bersama/download_fg',
  );

  static const String channelId = 'mountain_download_channel';
  static const String channelName = 'Unduhan Peta & GPX';
  static const String channelDesc =
      'Menampilkan progress unduhan data GPX dan map offline';

  static const String statusChannelId = 'mountain_download_status_channel';
  static const String statusChannelName = 'Status Unduhan';
  static const String statusChannelDesc =
      'Notifikasi saat unduhan GPX atau map offline selesai atau gagal';

  /// Inisialisasi notifikasi lokal
  Future<void> initialize() async {
    if (_isInitialized) return;
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      _isInitialized = true;
      return;
    }

    try {
      const androidSettings = AndroidInitializationSettings(
        '@drawable/ic_notification',
      );
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );

      await _notificationsPlugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          handleNotificationAction(response.actionId);
        },
      );

      final androidImpl = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidImpl != null) {
        const progressChannel = AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDesc,
          importance: Importance.low,
          enableVibration: false,
          playSound: false,
        );
        const statusChannel = AndroidNotificationChannel(
          statusChannelId,
          statusChannelName,
          description: statusChannelDesc,
          importance: Importance.high,
          enableVibration: true,
          playSound: true,
        );
        await androidImpl.createNotificationChannel(progressChannel);
        await androidImpl.createNotificationChannel(statusChannel);
      }

      _setupForegroundCancelHandler();
      _isInitialized = true;
    } catch (e) {
      debugPrint('DownloadService initialize warning: $e');
    }
  }

  void _setupForegroundCancelHandler() {
    _fgChannel.setMethodCallHandler((call) async {
      if (call.method == 'cancelDownload') {
        final args = call.arguments;
        final actionId = args is Map ? args['actionId'] as String? : null;
        if (actionId != null && actionId.isNotEmpty) {
          handleNotificationAction(actionId);
        } else {
          await cancelAllDownloads();
        }
      }
    });
  }

  /// Menangani actionId tombol aksi pada notifikasi (misal tombol Batal).
  void handleNotificationAction(String? actionId) {
    if (actionId == null) return;
    if (actionId.startsWith('cancel_gpx_')) {
      final mountainId = actionId.replaceFirst('cancel_gpx_', '');
      cancelDownload(mountainId, type: DownloadType.gpx);
    } else if (actionId.startsWith('cancel_map_')) {
      final mountainId = actionId.replaceFirst('cancel_map_', '');
      cancelDownload(mountainId, type: DownloadType.map);
    }
  }

  /// Memastikan izin notifikasi sudah diminta setelah Activity terpasang.
  /// Mengembalikan `true` jika notifikasi aktif, atau `false` jika diblokir/ditolak.
  Future<bool> ensureNotificationPermission() async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return true;
    if (!_isInitialized) {
      await initialize();
    }

    try {
      final androidImpl = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidImpl != null) {
        var enabled = await androidImpl.areNotificationsEnabled() ?? false;
        if (!enabled && !_permissionRequested) {
          _permissionRequested = true;
          enabled = await androidImpl.requestNotificationsPermission() ?? false;
        }
        return enabled;
      }

      final iosImpl = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (iosImpl != null) {
        if (!_permissionRequested) {
          _permissionRequested = true;
          return await iosImpl.requestPermissions(
                alert: true,
                badge: true,
                sound: true,
              ) ??
              false;
        }
        final perms = await iosImpl.checkPermissions();
        return perms?.isEnabled ?? false;
      }
    } catch (e) {
      debugPrint('Notification permission request warning: $e');
    }
    return true;
  }

  /// Membuka halaman pengaturan notifikasi aplikasi di perangkat.
  Future<void> openNotificationSettings() async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    try {
      await _settingsChannel.invokeMethod<void>('openNotificationSettings');
    } catch (e) {
      debugPrint('Failed to open notification settings: $e');
    }
  }

  Future<void> _startForegroundService(String title) async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _fgChannel.invokeMethod<void>('start', {'title': title});
    } catch (e) {
      debugPrint('Start foreground service warning: $e');
    }
  }

  Future<void> _stopForegroundServiceIfIdle() async {
    if (_tasks.isNotEmpty) return;
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _fgChannel.invokeMethod<void>('stop');
    } catch (e) {
      debugPrint('Stop foreground service warning: $e');
    }
  }

  Future<void> _notifyIfPermissionBlocked() async {
    final enabled = await ensureNotificationPermission();
    if (!enabled && !_hasShownBlockedPrompt) {
      _hasShownBlockedPrompt = true;
      blockedNotificationPrompt.value = true;
    }
  }

  String _taskKey(String mountainId, DownloadType type) =>
      '${type.name}_$mountainId';

  int _getNotificationId(String mountainId, DownloadType type) {
    final base = mountainId.hashCode.abs() % 40000;
    return type == DownloadType.gpx ? base + 1000 : base + 50000;
  }

  // ==========================================
  // STATUS CHECKERS
  // ==========================================

  bool isDownloadingGpx(String mountainId) {
    final task = _tasks[_taskKey(mountainId, DownloadType.gpx)];
    return task != null && !task.isCancelled;
  }

  bool isDownloadingMap(String mountainId) {
    final task = _tasks[_taskKey(mountainId, DownloadType.map)];
    return task != null && !task.isCancelled;
  }

  double getGpxProgress(String mountainId) {
    return _tasks[_taskKey(mountainId, DownloadType.gpx)]?.progress ?? 0.0;
  }

  double getMapProgress(String mountainId) {
    return _tasks[_taskKey(mountainId, DownloadType.map)]?.progress ?? 0.0;
  }

  // ==========================================
  // 1. UNDUH HANYA GPX (TIDAK DENGAN MAP)
  // ==========================================

  bool consumeWasCancelled(String mountainId, DownloadType type) {
    return _recentlyCancelledKeys.remove(_taskKey(mountainId, type));
  }

  Future<bool> startGpxDownload(Mountain mountain) async {
    final key = _taskKey(mountain.id, DownloadType.gpx);
    if (_tasks.containsKey(key)) return false;
    _recentlyCancelledKeys.remove(key);

    await _notifyIfPermissionBlocked();

    final task = DownloadTask(
      mountain: mountain,
      type: DownloadType.gpx,
      statusText: 'Mengunduh data GPX...',
    );
    _tasks[key] = task;
    notifyListeners();

    final notifId = _getNotificationId(mountain.id, DownloadType.gpx);

    try {
      await _startForegroundService('Mengunduh GPX ${mountain.name}');
      await _showStartedNotification(task, notifId);
      await _updateNotificationProgress(task, 'Mengunduh data GPX...', 0.0);

      if (task.isCancelled) {
        await _handleCancelled(task, notifId);
        return false;
      }

      await GpxStorageService.downloadAndSaveGpx(
        mountainId: mountain.id,
        isCancelled: () => task.isCancelled,
        onProgress: (progress) {
          if (task.isCancelled) return;
          task.progress = progress;
          task.statusText = 'Mengunduh GPX... ${(progress * 100).toInt()}%';

          final percent = (progress * 100).toInt();
          final now = DateTime.now();
          if (percent - task.lastNotificationProgress >= 10 ||
              now.difference(task.lastNotificationTime).inMilliseconds >= 500 ||
              percent >= 100) {
            task.lastNotificationProgress = percent;
            task.lastNotificationTime = now;
            _updateNotificationProgress(
              task,
              'Mengunduh GPX... $percent%',
              progress,
            );
          }
          notifyListeners();
        },
      );

      if (task.isCancelled) {
        await _cleanupCancelledFiles(task);
        await _handleCancelled(task, notifId);
        return false;
      }

      // Simpan metadata gunung offline
      final updated = mountain.copyWith(isGpxReady: true);
      await GpxStorageService.saveDownloadedMountain(updated);

      _tasks.remove(key);
      notifyListeners();
      await _stopForegroundServiceIfIdle();

      await _showCompletedNotification(
        mountain,
        DownloadType.gpx,
        'GPX Berhasil Diunduh',
        'Data GPX ${mountain.name} berhasil disimpan ke perangkat.',
        notifId,
      );
      return true;
    } catch (e) {
      debugPrint('Error downloading GPX for ${mountain.name}: $e');
      if (task.isCancelled) {
        _recentlyCancelledKeys.add(key);
        await _cleanupCancelledFiles(task);
        await _handleCancelled(task, notifId);
        return false;
      }
      _tasks.remove(key);
      notifyListeners();
      await _stopForegroundServiceIfIdle();
      await _showFailedNotification(mountain, DownloadType.gpx, notifId);
      return false;
    }
  }

  // ==========================================
  // 2. UNDUH HANYA MAP OFFLINE (TIDAK DENGAN GPX)
  // ==========================================

  Future<bool> startMapDownload(Mountain mountain) async {
    final key = _taskKey(mountain.id, DownloadType.map);
    if (_tasks.containsKey(key)) return false;
    _recentlyCancelledKeys.remove(key);

    await _notifyIfPermissionBlocked();

    final task = DownloadTask(
      mountain: mountain,
      type: DownloadType.map,
      statusText: 'Menyiapkan unduhan map...',
    );
    _tasks[key] = task;
    notifyListeners();

    final notifId = _getNotificationId(mountain.id, DownloadType.map);

    try {
      await _startForegroundService('Mengunduh Map ${mountain.name}');
      await _showStartedNotification(task, notifId);
      await _updateNotificationProgress(task, 'Menghitung area map...', 0.0);

      if (task.isCancelled) {
        await _handleCancelled(task, notifId);
        return false;
      }

      // Cari track points jika GPX sudah ada di lokal untuk bounding box akurat
      List<LatLng>? trackPoints;
      final gpxFile = await GpxStorageService.getLocalGpxFile(mountain.id);
      if (gpxFile != null && await gpxFile.exists()) {
        try {
          final gpxData = await GpxParserService.parseFile(gpxFile);
          trackPoints = gpxData.tracks
              .expand((t) => t.trackPoints)
              .map((p) => LatLng(p.latitude, p.longitude))
              .toList();
        } catch (e) {
          debugPrint('Info: parse GPX for map bounding box failed: $e');
        }
      }

      if (task.isCancelled) {
        await _handleCancelled(task, notifId);
        return false;
      }

      await OfflineMapService.downloadOfflineMap(
        mountainId: mountain.id,
        centerLat: mountain.latitude ?? -7.455,
        centerLng: mountain.longitude ?? 110.435,
        trackPoints: trackPoints,
        minZoom: 16,
        maxZoom: 16,
        isCancelled: () => task.isCancelled,
        onProgress: (downloaded, total) {
          if (task.isCancelled) return;
          final currentProgress = total > 0 ? downloaded / total : 0.0;
          final percent = (currentProgress * 100).toInt();

          task.progress = currentProgress;
          task.statusText = 'Mengunduh Map... $percent%';

          final now = DateTime.now();
          if (percent - task.lastNotificationProgress >= 3 ||
              now.difference(task.lastNotificationTime).inMilliseconds >= 400 ||
              percent >= 100) {
            task.lastNotificationProgress = percent;
            task.lastNotificationTime = now;
            _updateNotificationProgress(
              task,
              'Mengunduh map... $percent%',
              currentProgress,
            );
          }
          notifyListeners();
        },
      );

      if (task.isCancelled) {
        await _cleanupCancelledFiles(task);
        await _handleCancelled(task, notifId);
        return false;
      }

      // Tandai map ready
      final updated = mountain.copyWith(isMapReady: true);
      await GpxStorageService.saveDownloadedMountain(updated);

      _tasks.remove(key);
      notifyListeners();
      await _stopForegroundServiceIfIdle();

      await _showCompletedNotification(
        mountain,
        DownloadType.map,
        'Map Berhasil Diunduh',
        'Map ${mountain.name} berhasil disimpan ke perangkat.',
        notifId,
      );
      return true;
    } catch (e) {
      debugPrint('Error downloading map for ${mountain.name}: $e');
      if (task.isCancelled) {
        _recentlyCancelledKeys.add(key);
        await _cleanupCancelledFiles(task);
        await _handleCancelled(task, notifId);
        return false;
      }
      _tasks.remove(key);
      notifyListeners();
      await _stopForegroundServiceIfIdle();
      await _showFailedNotification(mountain, DownloadType.map, notifId);
      return false;
    }
  }

  // ==========================================
  // PEMBATALAN UNDUHAN
  // ==========================================

  Future<void> cancelAllDownloads() async {
    final targets = List<DownloadTask>.from(_tasks.values);
    for (final task in targets) {
      task.isCancelled = true;
      task.statusText = 'Membatalkan unduhan...';
      notifyListeners();

      final notifId = _getNotificationId(task.mountain.id, task.type);
      await _handleCancelled(task, notifId);
    }
  }

  Future<void> cancelDownload(String mountainId, {DownloadType? type}) async {
    final targets = <DownloadTask>[];

    if (type == null || type == DownloadType.gpx) {
      final task = _tasks[_taskKey(mountainId, DownloadType.gpx)];
      if (task != null) targets.add(task);
    }
    if (type == null || type == DownloadType.map) {
      final task = _tasks[_taskKey(mountainId, DownloadType.map)];
      if (task != null) targets.add(task);
    }

    for (final task in targets) {
      task.isCancelled = true;
      task.statusText = 'Membatalkan unduhan...';
      notifyListeners();

      final notifId = _getNotificationId(mountainId, task.type);
      await _handleCancelled(task, notifId);
    }
  }

  Future<void> _cleanupCancelledFiles(DownloadTask task) async {
    if (task.type == DownloadType.gpx) {
      await GpxStorageService.deleteDownloadedMountain(task.mountain.id);
    } else if (task.type == DownloadType.map) {
      await OfflineMapService.deleteOfflineMap(task.mountain.id);
    }
  }

  Future<void> _handleCancelled(DownloadTask task, int notifId) async {
    final key = _taskKey(task.mountain.id, task.type);
    _recentlyCancelledKeys.add(key);
    final wasActive = _tasks.remove(key) != null;
    notifyListeners();
    await _stopForegroundServiceIfIdle();
    await _cleanupCancelledFiles(task);
    if (!wasActive) return;

    try {
      if (Platform.environment.containsKey('FLUTTER_TEST')) return;

      const androidDetails = AndroidNotificationDetails(
        statusChannelId,
        statusChannelName,
        channelDescription: statusChannelDesc,
        icon: '@drawable/ic_notification',
        importance: Importance.high,
        priority: Priority.high,
        autoCancel: true,
        ongoing: false,
        onlyAlertOnce: true,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: false,
      );

      final typeLabel = task.type == DownloadType.gpx ? 'GPX' : 'map';
      await _notificationsPlugin.show(
        id: notifId,
        title: 'Unduhan Dibatalkan',
        body: 'Unduhan $typeLabel ${task.mountain.name} telah dibatalkan.',
        notificationDetails: const NotificationDetails(
          android: androidDetails,
          iOS: darwinDetails,
        ),
      );

      Future.delayed(const Duration(seconds: 3), () async {
        try {
          await _notificationsPlugin.cancel(id: notifId);
        } catch (_) {}
      });
    } catch (e) {
      debugPrint('Notification cancel error: $e');
    }
  }

  Future<void> _showStartedNotification(DownloadTask task, int notifId) async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;

    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final typeLabel = task.type == DownloadType.gpx ? 'GPX' : 'Map';
        final title = 'Mengunduh $typeLabel ${task.mountain.name}';
        final body = task.type == DownloadType.gpx
            ? 'Mulai mengunduh data GPX...'
            : 'Mulai mengunduh map offline...';

        const darwinDetails = DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: false,
        );

        await _notificationsPlugin.show(
          id: notifId,
          title: title,
          body: body,
          notificationDetails: const NotificationDetails(iOS: darwinDetails),
        );
      }
    } catch (e) {
      debugPrint('Started notification error: $e');
    }
  }

  Future<void> _updateNotificationProgress(
    DownloadTask task,
    String body,
    double progress,
  ) async {
    if (task.isCancelled) return;
    task.progress = progress;
    task.statusText = body;

    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;

    try {
      final percent = (progress * 100).clamp(0, 100).toInt();
      final actionId = task.type == DownloadType.gpx
          ? 'cancel_gpx_${task.mountain.id}'
          : 'cancel_map_${task.mountain.id}';
      final title = task.type == DownloadType.gpx
          ? 'Mengunduh GPX ${task.mountain.name}'
          : 'Mengunduh Map ${task.mountain.name}';

      if (task.isCancelled) return;
      await _fgChannel.invokeMethod<void>('update', {
        'title': title,
        'body': body,
        'progress': percent,
        'indeterminate': percent == 0,
        'actionId': actionId,
      });
    } catch (e) {
      debugPrint('Update notification error: $e');
    }
  }

  Future<void> _showCompletedNotification(
    Mountain mountain,
    DownloadType type,
    String title,
    String body,
    int notifId,
  ) async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;

    try {
      const androidDetails = AndroidNotificationDetails(
        statusChannelId,
        statusChannelName,
        channelDescription: statusChannelDesc,
        icon: '@drawable/ic_notification',
        importance: Importance.high,
        priority: Priority.high,
        ongoing: false,
        autoCancel: true,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      await _notificationsPlugin.show(
        id: notifId,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: androidDetails,
          iOS: darwinDetails,
        ),
      );
    } catch (e) {
      debugPrint('Completed notification error: $e');
    }
  }

  Future<void> _showFailedNotification(
    Mountain mountain,
    DownloadType type,
    int notifId,
  ) async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;

    try {
      const androidDetails = AndroidNotificationDetails(
        statusChannelId,
        statusChannelName,
        channelDescription: statusChannelDesc,
        icon: '@drawable/ic_notification',
        importance: Importance.high,
        priority: Priority.high,
        ongoing: false,
        autoCancel: true,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final typeLabel = type == DownloadType.gpx ? 'GPX' : 'Map';
      await _notificationsPlugin.show(
        id: notifId,
        title: 'Unduhan Gagal',
        body: 'Gagal mengunduh $typeLabel ${mountain.name}. Silakan coba lagi.',
        notificationDetails: const NotificationDetails(
          android: androidDetails,
          iOS: darwinDetails,
        ),
      );
    } catch (e) {
      debugPrint('Failed notification error: $e');
    }
  }
}
