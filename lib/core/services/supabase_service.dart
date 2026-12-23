import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mendaki/core/config/supabase_config.dart';
import 'package:mendaki/core/services/gpx_storage_service.dart';
import 'package:mendaki/core/services/mountain_sort_service.dart';
import 'package:mendaki/models/announcement.dart';
import 'package:mendaki/models/app_version.dart';
import 'package:mendaki/models/mountain.dart';
import 'package:mendaki/models/mountain_category.dart';
import 'package:mendaki/models/route.dart';

/// Hasil query daftar gunung beserta total baris hasil pencarian/filter
class MountainQueryResult {
  final List<Mountain> mountains;
  final int totalCount;

  const MountainQueryResult({
    required this.mountains,
    required this.totalCount,
  });
}

class SupabaseService {
  static bool _isInitialized = false;

  /// Inisialisasi Supabase saat aplikasi dibuka
  static Future<void> initialize() async {
    if (!SupabaseConfig.isConfigured) {
      debugPrint(
        'ℹ️ Supabase belum dikonfigurasi. Buat file .env dari .env.example dan jalankan dengan: flutter run --dart-define-from-file=.env',
      );
      return;
    }

    try {
      await Supabase.initialize(
        url: SupabaseConfig.supabaseUrl,
        publishableKey: SupabaseConfig.supabaseAnonKey,
        debug: kDebugMode,
      );
      _isInitialized = true;
      debugPrint('✅ Supabase berhasil diinisialisasi.');
    } catch (e) {
      debugPrint('❌ Gagal inisialisasi Supabase: $e');
    }
  }

  static bool get isReady => _isInitialized && SupabaseConfig.isConfigured;

  static SupabaseClient get client {
    if (!isReady) {
      throw StateError(
        'Supabase belum diinisialisasi. Pastikan SupabaseConfig telah diisi.',
      );
    }
    return Supabase.instance.client;
  }

  /// Mengambil data versi aplikasi terbaru dari tabel 'version'
  static Future<AppVersion?> getLatestVersion() async {
    if (!isReady) return null;

    try {
      final response = await client
          .from('version')
          .select()
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response == null) return null;
      return AppVersion.fromJson(response);
    } catch (e) {
      debugPrint('❌ Gagal mengambil data versi dari Supabase: $e');
      return null;
    }
  }

  static Future<List<Announcement>>? _announcementsFuture;

  /// Mengambil daftar pengumuman dari tabel 'announcement' (di-cache sekali per sesi)
  static Future<List<Announcement>> getAnnouncements() {
    if (!isReady) return Future.value([]);
    return _announcementsFuture ??= _fetchAnnouncements();
  }

  static Future<List<Announcement>> _fetchAnnouncements() async {
    try {
      final response = await client
          .from('announcement')
          .select('id, message')
          .or('hidden.is.null,hidden.eq.false')
          .order('id', ascending: true);

      return (response as List<dynamic>)
          .map((row) => Announcement.fromJson(Map<String, dynamic>.from(row)))
          .toList();
    } catch (e) {
      _announcementsFuture = null;
      rethrow;
    }
  }

  /// Mengirim feedback atau request ke tabel 'feedback'
  static Future<void> submitFeedback({
    required String type,
    required String comment,
    String? email,
  }) async {
    if (!isReady) {
      throw StateError(
        'Supabase belum diinisialisasi atau belum dikonfigurasi.',
      );
    }

    final data = <String, dynamic>{'type': type, 'comment': comment.trim()};
    if (email != null && email.trim().isNotEmpty) {
      data['email'] = email.trim();
    }

    await client.from('feedback').insert(data);
  }

  /// Mengambil daftar gunung beserta total count dengan pagination (ringan dan cepat)
  static Future<MountainQueryResult> getMountainsResult({
    String? province,
    String? category,
    String? search,
    int page = 1,
    int pageSize = 10,
    MountainSortOption sortOption = MountainSortOption.elevationDesc,
  }) async {
    if (!isReady) {
      throw StateError(
        'Supabase belum diinisialisasi atau belum dikonfigurasi.',
      );
    }

    try {
      final from = (page - 1) * pageSize;
      final to = from + pageSize - 1;

      var query = client.from('mountain').select('*');

      if (search != null && search.isNotEmpty) {
        query = query.ilike('name', '%$search%');
      }

      // Filter kategori langsung di sisi API / Database Supabase
      if (category != null && category.isNotEmpty && category != 'Semua') {
        final catObj = MountainCategory.fromSlugOrTitle(category);
        if (catObj != null) {
          query = query.overlaps('category', [catObj.slug, catObj.title]);
        } else {
          query = query.contains('category', [category]);
        }
      }

      // Filter provinsi langsung di sisi API / Database Supabase
      if (province != null && province.isNotEmpty && province != 'Semua') {
        const sumateraProvinces = [
          'Aceh',
          'Sumatera Utara',
          'Sumatera Barat',
          'Riau',
          'Kepulauan Riau',
          'Jambi',
          'Sumatera Selatan',
          'Bengkulu',
          'Lampung',
          'Kepulauan Bangka Belitung',
        ];
        const baliNusaProvinces = [
          'Bali',
          'Nusa Tenggara Barat',
          'Nusa Tenggara Timur',
        ];

        if (province == 'Sumatera') {
          query = query.overlaps('province', sumateraProvinces);
        } else if (province == 'Bali & Nusa Tenggara') {
          query = query.overlaps('province', baliNusaProvinces);
        } else if (province == 'Lainnya') {
          final excluded = [
            'Jawa Tengah',
            'Jawa Barat',
            'Jawa Timur',
            ...sumateraProvinces,
            ...baliNusaProvinces,
          ].map((p) => '"$p"').join(',');
          query = query.not('province', 'ov', '{$excluded}');
        } else {
          // Kolom province bertipe array TEXT[], gunakan filter contains ('cs')
          query = query.contains('province', [province]);
        }
      }

      // Pengurutan pada level query Supabase jika memungkinkan
      PostgrestTransformBuilder<PostgrestList> orderedQuery;
      switch (sortOption) {
        case MountainSortOption.elevationAsc:
          orderedQuery = query.order('elevation', ascending: true);
          break;
        case MountainSortOption.alphabeticalAsc:
          orderedQuery = query.order('name', ascending: true);
          break;
        case MountainSortOption.alphabeticalDesc:
          orderedQuery = query.order('name', ascending: false);
          break;
        case MountainSortOption.difficultyAsc:
          orderedQuery = query
              .order('difficulty', ascending: true)
              .order('elevation', ascending: true);
          break;
        case MountainSortOption.difficultyDesc:
          orderedQuery = query
              .order('difficulty', ascending: false)
              .order('elevation', ascending: false);
          break;
        case MountainSortOption.elevationDesc:
        default:
          orderedQuery = query.order('elevation', ascending: false);
          break;
      }

      final PostgrestResponse<dynamic> response = await orderedQuery
          .range(from, to)
          .count(CountOption.exact);

      final List<dynamic> mountainRows = response.data as List<dynamic>;
      final int totalCount = response.count;

      var list = mountainRows
          .map((mData) => _mapJsonToMountain(mData as Map<String, dynamic>))
          .toList();

      // Pastikan sorting konsisten di client-side (terutama difficulty & estimated time)
      list = MountainSortService.sort(list, sortOption);

      return MountainQueryResult(mountains: list, totalCount: totalCount);
    } catch (e) {
      debugPrint('Error fetching mountains from Supabase: $e');
      rethrow;
    }
  }

  /// Mengambil daftar gunung dengan pagination (ringan dan cepat)
  static Future<List<Mountain>> getMountains({
    String? province,
    String? category,
    String? search,
    int page = 1,
    int pageSize = 10,
    MountainSortOption sortOption = MountainSortOption.elevationDesc,
  }) async {
    final result = await getMountainsResult(
      province: province,
      category: category,
      search: search,
      page: page,
      pageSize: pageSize,
      sortOption: sortOption,
    );
    return result.mountains;
  }

  /// Mengambil seluruh data gunung untuk ditampilkan sebagai marker di peta Indonesia
  static Future<List<Mountain>> getAllMountainsForMap() async {
    if (!isReady) {
      return await GpxStorageService.getDownloadedMountains(
        onlyFullyReady: false,
      );
    }

    try {
      final response = await client
          .from('mountain')
          .select(
            'id, name, elevation, location, city, province, difficulty, estimated_time, routes, status, image_url',
          )
          .order('elevation', ascending: false);

      return response
          .map((item) => _mapJsonToMountain(item))
          .where((m) => m.latitude != null && m.longitude != null)
          .toList();
    } catch (e) {
      debugPrint('Error fetching all mountains for map: $e');
      return await GpxStorageService.getDownloadedMountains(
        onlyFullyReady: false,
      );
    }
  }

  /// Mengambil detail gunung beserta rutenya dalam 1x hit query
  static Future<Mountain?> getMountainDetail(String mountainId) async {
    if (!isReady) {
      return await GpxStorageService.getDownloadedMountain(mountainId);
    }

    try {
      final mData = await client
          .from('mountain')
          .select('*, route(*)')
          .eq('id', mountainId)
          .maybeSingle();
      if (mData != null) {
        return _mapJsonToMountain(mData);
      }
    } catch (e) {
      debugPrint(
        'Error fetching mountain detail from Supabase, checking offline cache: $e',
      );
    }

    // Fallback data lokal offline jika sedang tidak ada koneksi
    return await GpxStorageService.getDownloadedMountain(mountainId);
  }

  /// Mengambil seluruh URL gambar gunung aktif untuk validasi ETag
  static Future<List<String>> getAllImageUrls() async {
    if (!isReady) return [];
    try {
      final response = await client
          .from('mountain')
          .select('image_url')
          .not('image_url', 'is', null);
      final List<dynamic> data = response as List<dynamic>;
      return data
          .map((row) => row['image_url'] as String?)
          .whereType<String>()
          .where((url) => url.isNotEmpty)
          .toList();
    } catch (e) {
      debugPrint('Error fetching all image URLs: $e');
      return [];
    }
  }

  /// Mapping response JSON dari Supabase (termasuk relasi `route`)
  static Mountain _mapJsonToMountain(Map<String, dynamic> json) {
    final routesJson = (json['route'] as List<dynamic>?) ?? [];
    final List<HikingRoute> routesList = [];
    for (final r in routesJson) {
      final routeMap = r as Map<String, dynamic>;
      final routeName = routeMap['name'] as String? ?? 'Jalur';
      final distanceVal = (routeMap['distance'] as num?)?.toDouble() ?? 0.0;
      final eleGain = (routeMap['elevation'] as num?)?.toInt() ?? 0;
      final hasWater = routeMap['has_water'] as bool? ?? false;
      final cityVal = routeMap['city'] as String?;
      final igLinks =
          (routeMap['ig_link'] as List<dynamic>?)
              ?.map((e) => e.toString().trim().replaceFirst(RegExp(r'^@'), ''))
              .where((e) => e.isNotEmpty)
              .toList() ??
          const <String>[];
      final rawLocationLink = routeMap['location_link']?.toString().trim();
      final locationLink =
          (rawLocationLink != null && rawLocationLink.isNotEmpty)
          ? rawLocationLink
          : null;

      // Estimasi waktu spesifik per rute dari Supabase (dukung estimated_time & estimatedTime)
      String estimatedDuration = '';
      final rawRouteEstimated =
          routeMap['estimated_time'] ?? routeMap['estimatedTime'];
      if (rawRouteEstimated is Map) {
        final eMap = rawRouteEstimated as Map<String, dynamic>;
        final min = eMap['min'];
        final max = eMap['max'];
        if (min != null && max != null) {
          estimatedDuration = '$min - $max Jam';
        }
      } else if (rawRouteEstimated is String) {
        estimatedDuration = rawRouteEstimated.toString();
      }

      routesList.add(
        HikingRoute(
          id: routeMap['id']?.toString() ?? 'route',
          name: routeName,
          basecampName: 'Basecamp $routeName',
          distanceKm: distanceVal,
          estimatedDuration: estimatedDuration,
          elevationGainMeters: eleGain,
          difficulty:
              routeMap['difficulty']?.toString() ??
              (eleGain > 1500 ? 'Sulit' : 'Sedang'),
          hasWater: hasWater,
          city: cityVal,
          igLinks: igLinks,
          locationLink: locationLink,
          waypoints: const [],
        ),
      );
    }

    // Lokasi & Koordinat
    double? latitude;
    double? longitude;
    String locationStr = '';
    if (json['location'] is Map) {
      final loc = json['location'] as Map<String, dynamic>;
      latitude = (loc['latitude'] as num?)?.toDouble();
      longitude = (loc['longitude'] as num?)?.toDouble();
    }

    // Kota / Kabupaten
    final List<String> cities =
        (json['city'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
        const [];
    if (locationStr.isEmpty && cities.isNotEmpty) {
      locationStr = cities.join(', ');
    }
    if (locationStr.isEmpty) {
      locationStr = 'Indonesia';
    }

    // Provinsi
    String provinceStr = 'Indonesia';
    if (json['province'] is List && (json['province'] as List).isNotEmpty) {
      provinceStr = (json['province'] as List<dynamic>).first.toString();
    }

    // Estimasi Waktu (dukung estimated_time baru dan estimatedTime lama)
    String estimatedTimeStr = '';
    final rawEstimatedTime = json['estimated_time'] ?? json['estimatedTime'];
    if (rawEstimatedTime is Map) {
      final eMap = rawEstimatedTime as Map<String, dynamic>;
      final min = eMap['min'];
      final max = eMap['max'];
      final unit = 'Jam';
      estimatedTimeStr = '$min - $max $unit';
    } else if (rawEstimatedTime is String) {
      estimatedTimeStr = rawEstimatedTime;
    }

    // Tingkat Kesulitan: int dari Supabase
    int difficultyVal = 3;
    final rawDiff = json['difficulty'];
    if (rawDiff is num) {
      difficultyVal = rawDiff.toInt();
    } else if (rawDiff is List && rawDiff.isNotEmpty) {
      final first = rawDiff.first;
      difficultyVal = (first is num)
          ? first.toInt()
          : (int.tryParse(first.toString()) ?? 3);
    } else if (rawDiff is String) {
      difficultyVal = int.tryParse(rawDiff.trim()) ?? 3;
    }

    // Routes apa adanya dari tabel mountain (array text)
    final List<String> rawRoutes =
        (json['routes'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
        const [];

    // Urutkan rute sesuai urutan array routes di tabel mountain (API)
    if (rawRoutes.isNotEmpty) {
      routesList.sort((a, b) {
        int getIndex(HikingRoute route) {
          int idx = rawRoutes.indexOf(route.id);
          if (idx != -1) return idx;

          final cleanName = route.name.trim().toLowerCase();
          idx = rawRoutes.indexWhere((o) {
            final cleanO = o.trim().toLowerCase();
            return cleanO == cleanName ||
                cleanO.endsWith('.$cleanName') ||
                cleanO.contains(cleanName);
          });
          return idx != -1 ? idx : 999999;
        }

        return getIndex(a).compareTo(getIndex(b));
      });
    }

    // URL Foto / Banner Gunung
    final String? imageUrl = json['image_url'] as String?;

    // Kategori gunung
    final List<String> categories =
        (json['category'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        (json['categories'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];

    return Mountain(
      id: json['id']?.toString() ?? 'unknown',
      name: json['name'] ?? 'Gunung',
      elevation: (json['elevation'] as num?)?.toInt() ?? 0,
      location: locationStr,
      province: provinceStr,
      difficulty: difficultyVal,
      estimatedTime: estimatedTimeStr,
      routes: routesList,
      rawRoutes: rawRoutes,
      imageUrl: imageUrl,
      status: Mountain.parseStatus(json['status']),
      latitude: latitude,
      longitude: longitude,
      cities: cities,
      categories: categories,
      isGpxReady: false,
      isMapReady: false,
      assetUrl: json['asset_url'],
      allWaypoints: const [],
    );
  }
}
