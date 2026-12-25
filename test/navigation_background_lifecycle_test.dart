import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mendaki/core/services/navigation_session_service.dart';
import 'package:mendaki/models/mountain.dart';
import 'package:mendaki/models/route.dart';
import 'package:mendaki/screens/navigation_screen.dart';

Position _fakePosition({
  required double latitude,
  required double longitude,
  required double altitude,
  double heading = 0.0,
  double accuracy = 5.0,
}) {
  return Position(
    latitude: latitude,
    longitude: longitude,
    timestamp: DateTime(2026, 12, 24, 21, 50),
    accuracy: accuracy,
    altitude: altitude,
    altitudeAccuracy: 5.0,
    heading: heading,
    headingAccuracy: 5.0,
    speed: 1.0,
    speedAccuracy: 0.5,
  );
}

void main() {
  const testRoute = HikingRoute(
    id: 'merbabu_selo',
    name: 'Selo',
    basecampName: 'Basecamp Selo',
    distanceKm: 6.0,
    estimatedDuration: '5-7 Jam',
    elevationGainMeters: 1856,
    difficulty: 'Sedang',
    hasWater: true,
  );

  const testMountain = Mountain(
    id: 'merbabu',
    name: 'Gunung Merbabu',
    elevation: 3145,
    location: 'Boyolali & Magelang',
    province: 'Jawa Tengah',
    difficulty: 3,
    estimatedTime: '2D1N',
    latitude: -7.4542,
    longitude: 110.4397,
    routes: [testRoute],
  );

  tearDown(() async {
    await NavigationSessionService.clearActiveSession();
  });

  group('NavigationScreen.buildLocationSettings Tests', () {
    test('Android uses ForegroundNotificationConfig without wake/wifi lock', () {
      final settings = NavigationScreen.buildLocationSettings(
        mountainName: 'Gunung Merbabu',
        platformOverride: TargetPlatform.android,
      );

      expect(settings, isA<AndroidSettings>());
      final android = settings as AndroidSettings;
      expect(android.accuracy, LocationAccuracy.high);
      expect(android.distanceFilter, 15);
      expect(android.intervalDuration, const Duration(seconds: 10));

      final fg = android.foregroundNotificationConfig;
      expect(fg, isNotNull);
      expect(fg!.notificationTitle, 'Gunung Merbabu');
      expect(fg.notificationText, 'Sesi navigasi aktif');
      expect(fg.notificationIcon.name, 'ic_notification');
      expect(fg.notificationIcon.defType, 'drawable');
      expect(fg.enableWakeLock, isFalse);
      expect(fg.enableWifiLock, isFalse);
      expect(fg.setOngoing, isTrue);
    });

    test('iOS enables background fitness location updates', () {
      final settings = NavigationScreen.buildLocationSettings(
        mountainName: 'Gunung Merbabu',
        platformOverride: TargetPlatform.iOS,
      );

      expect(settings, isA<AppleSettings>());
      final apple = settings as AppleSettings;
      expect(apple.accuracy, LocationAccuracy.high);
      expect(apple.activityType, ActivityType.fitness);
      expect(apple.distanceFilter, 15);
      expect(apple.pauseLocationUpdatesAutomatically, isFalse);
      expect(apple.showBackgroundLocationIndicator, isTrue);
      expect(apple.allowBackgroundLocationUpdates, isTrue);
    });

    test('Other platforms fall back to LocationSettings', () {
      final settings = NavigationScreen.buildLocationSettings(
        mountainName: 'Gunung Merbabu',
        platformOverride: TargetPlatform.linux,
      );

      expect(settings.runtimeType, LocationSettings);
      expect(settings.accuracy, LocationAccuracy.high);
      expect(settings.distanceFilter, 15);
    });
  });

  group('NavigationScreen Background Lifecycle Tests', () {
    testWidgets(
      'Stops pulse animation and timer scheduling on pause, resumes cleanly',
      (tester) async {
        final binding = tester.binding;
        addTearDown(() => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));

        await tester.pumpWidget(
          const MaterialApp(
            home: NavigationScreen(
              mountain: testMountain,
              selectedRoute: testRoute,
              mockDistanceKm: 2.0,
            ),
          ),
        );
        await tester.pump();

        expect(binding.hasScheduledFrame, isTrue);

        // Enter background
        binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(binding.hasScheduledFrame, isFalse);

        // Waiting while paused should not trigger animation/timer frames
        await tester.pump(const Duration(seconds: 3));
        expect(binding.hasScheduledFrame, isFalse);

        // Resume -> pulse animation restarts and schedules frames again
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        expect(binding.hasScheduledFrame, isTrue);
      },
    );

    testWidgets(
      'Records GPS breadcrumbs in background without UI rebuild and syncs on resume',
      (tester) async {
        final binding = tester.binding;
        final controller = StreamController<Position>();
        addTearDown(() async {
          binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await controller.close();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: NavigationScreen(
              mountain: testMountain,
              selectedRoute: testRoute,
              mockDistanceKm: 2.0,
              mockPositionStream: controller.stream,
            ),
          ),
        );
        await tester.pump();

        // 1. Foreground initial position
        controller.add(
          _fakePosition(
            latitude: -7.4542,
            longitude: 110.4397,
            altitude: 2100.0,
          ),
        );
        await tester.pump();
        expect(find.text('2100 mdpl'), findsOneWidget);

        // 2. Enter background (screen locked)
        binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();

        // 3. Emit 2 new positions while in background (~133m and ~267m north)
        controller.add(
          _fakePosition(
            latitude: -7.4530,
            longitude: 110.4397,
            altitude: 2250.0,
          ),
        );
        controller.add(
          _fakePosition(
            latitude: -7.4518,
            longitude: 110.4397,
            altitude: 2400.0,
          ),
        );
        await tester.pump();

        // UI must NOT rebuild while paused
        expect(find.text('2100 mdpl'), findsOneWidget);
        expect(find.text('2400 mdpl'), findsNothing);

        // 4. Resume -> UI syncs all recorded points and updated metrics in one go
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();

        expect(find.text('2400 mdpl'), findsOneWidget);
        expect(find.text('0 m'), findsNothing);

        final polylineLayer = tester.widget<PolylineLayer>(
          find.byType(PolylineLayer),
        );
        final tracePolylines = polylineLayer.polylines
            .where((p) => p.color == const Color(0xFFA33D23))
            .toList();
        expect(tracePolylines, hasLength(1));
        expect(tracePolylines.first.points, hasLength(3));
      },
    );

    testWidgets(
      'Find Me fetches an on-demand GPS position and deduplicates concurrent taps',
      (tester) async {
        int fetchCount = 0;
        Completer<Position>? pendingFetch;

        await tester.pumpWidget(
          MaterialApp(
            home: NavigationScreen(
              mountain: testMountain,
              selectedRoute: testRoute,
              mockDistanceKm: 2.0,
              mockAltitude: 2000.0,
              mockFetchCurrentPosition: () {
                fetchCount++;
                pendingFetch = Completer<Position>();
                return pendingFetch!.future;
              },
            ),
          ),
        );
        await tester.pump();
        expect(find.text('2000 mdpl'), findsOneWidget);

        // Two rapid taps while the first request is in flight -> only 1 fetch
        await tester.tap(find.byIcon(Icons.my_location_rounded));
        await tester.tap(find.byIcon(Icons.my_location_rounded));
        await tester.pump();
        expect(fetchCount, 1);

        // Complete the fetch -> UI updates immediately with fresh GPS position
        pendingFetch!.complete(
          _fakePosition(
            latitude: -7.4535,
            longitude: 110.4397,
            altitude: 2315.0,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('2315 mdpl'), findsOneWidget);
        expect(find.text('2000 mdpl'), findsNothing);

        // After completion, a subsequent tap triggers a new fetch
        await tester.tap(find.byIcon(Icons.my_location_rounded));
        await tester.pump();
        expect(fetchCount, 2);
        pendingFetch!.complete(
          _fakePosition(
            latitude: -7.4530,
            longitude: 110.4397,
            altitude: 2360.0,
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('2360 mdpl'), findsOneWidget);
      },
    );

    testWidgets(
      'Filters out inaccurate GPS spikes from breadcrumb path while still updating position',
      (tester) async {
        final controller = StreamController<Position>();
        addTearDown(controller.close);

        await tester.pumpWidget(
          MaterialApp(
            home: NavigationScreen(
              mountain: testMountain,
              selectedRoute: testRoute,
              mockDistanceKm: 2.0,
              mockPositionStream: controller.stream,
            ),
          ),
        );
        await tester.pump();

        // Accurate initial fix -> recorded as breadcrumb point #1
        controller.add(
          _fakePosition(
            latitude: -7.4542,
            longitude: 110.4397,
            altitude: 2100.0,
            accuracy: 10.0,
          ),
        );
        await tester.pump();

        // Inaccurate spike (> 35m) -> ignored by breadcrumb, UI still updates
        controller.add(
          _fakePosition(
            latitude: -7.4530,
            longitude: 110.4397,
            altitude: 2200.0,
            accuracy: 50.0,
          ),
        );
        await tester.pump();
        expect(find.text('2200 mdpl'), findsOneWidget);

        expect(find.byType(PolylineLayer), findsNothing);

        // Second accurate fix -> recorded as breadcrumb point #2
        controller.add(
          _fakePosition(
            latitude: -7.4518,
            longitude: 110.4397,
            altitude: 2300.0,
            accuracy: 10.0,
          ),
        );
        await tester.pump();

        final layerAfterValid = tester.widget<PolylineLayer>(
          find.byType(PolylineLayer),
        );
        final traceAfterValid = layerAfterValid.polylines
            .where((p) => p.color == const Color(0xFFA33D23))
            .toList();
        expect(traceAfterValid, hasLength(1));
        expect(traceAfterValid.first.points, hasLength(2));
        expect(traceAfterValid.first.points.first.latitude, -7.4542);
        expect(traceAfterValid.first.points.last.latitude, -7.4518);
      },
    );
  });
}

