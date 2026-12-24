import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mendaki/core/services/navigation_session_service.dart';
import 'package:mendaki/core/theme/app_snack_bar.dart';
import 'package:mendaki/models/mountain.dart';
import 'package:mendaki/models/route.dart';
import 'package:mendaki/screens/navigation_screen.dart';
import 'package:mendaki/widgets/navigation/navigation_gps_notice.dart';

Position _fakePosition({
  required double latitude,
  required double longitude,
  required double altitude,
}) {
  return Position(
    latitude: latitude,
    longitude: longitude,
    timestamp: DateTime(2026, 12, 24, 22, 20),
    accuracy: 5.0,
    altitude: altitude,
    altitudeAccuracy: 5.0,
    heading: 0.0,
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
    AppSnackBar.hide();
    await NavigationSessionService.clearActiveSession();
  });

  group('NavigationScreen GPS Permission & Service Handling Tests', () {
    testWidgets(
      'serviceDisabled shows GPS nonaktif banner, pill and Find Me dialog open location settings',
      (tester) async {
        final openedIssues = <NavigationGpsIssue>[];

        await tester.pumpWidget(
          MaterialApp(
            home: NavigationScreen(
              mountain: testMountain,
              selectedRoute: testRoute,
              mockDistanceKm: 2.0,
              mockCheckGpsAccess: ({required requestPermission}) async =>
                  NavigationGpsIssue.serviceDisabled,
              mockOpenGpsSettings: (issue) async {
                openedIssues.add(issue);
                return true;
              },
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('GPS nonaktif'), findsOneWidget);
        expect(find.text('Aktifkan'), findsOneWidget);

        // Tap banner pill directly -> opens location settings immediately
        await tester.tap(find.byKey(const Key('gps_issue_action_button')));
        await tester.pump();
        expect(openedIssues, [NavigationGpsIssue.serviceDisabled]);

        // Tap Find Me -> shows liquid-glass dialog, Buka Pengaturan opens settings
        await tester.tap(find.byIcon(Icons.my_location_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('GPS Nonaktif'), findsOneWidget);
        expect(find.text('Buka Pengaturan'), findsOneWidget);

        await tester.tap(find.text('Buka Pengaturan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(openedIssues, [
          NavigationGpsIssue.serviceDisabled,
          NavigationGpsIssue.serviceDisabled,
        ]);
      },
    );

    testWidgets(
      'permissionDenied re-requests permission on Izinkan, shows snackbar when still denied, clears when granted',
      (tester) async {
        int permissionStateCall = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: NavigationScreen(
              mountain: testMountain,
              selectedRoute: testRoute,
              mockDistanceKm: 2.0,
              mockCheckGpsAccess: ({required requestPermission}) async {
                permissionStateCall++;
                // Calls 1 (init) & 2 (first Izinkan) remain denied; call 3+ granted
                return permissionStateCall <= 2
                    ? NavigationGpsIssue.permissionDenied
                    : null;
              },
              mockFetchCurrentPosition: () async => _fakePosition(
                latitude: -7.4542,
                longitude: 110.4397,
                altitude: 2210.0,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Izin lokasi ditolak'), findsOneWidget);
        expect(find.text('Izinkan'), findsOneWidget);

        // First retry: still denied -> shows snackbar
        await tester.tap(find.byKey(const Key('gps_issue_action_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.text('Izin lokasi diperlukan untuk melacak posisi Anda'),
          findsOneWidget,
        );
        expect(find.text('Izin lokasi ditolak'), findsOneWidget);

        // Dismiss top snackbar before tapping the banner pill again
        AppSnackBar.hide();
        await tester.pump();

        // Second retry: granted -> banner disappears and position updates
        await tester.tap(find.byKey(const Key('gps_issue_action_button')));
        await tester.pump();
        await tester.pump();

        expect(find.text('Izin lokasi ditolak'), findsNothing);
        expect(find.text('2210 mdpl'), findsOneWidget);

        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets(
      'permissionDeniedForever shows banner and Find Me opens Izin Lokasi Diblokir dialog',
      (tester) async {
        final openedIssues = <NavigationGpsIssue>[];

        await tester.pumpWidget(
          MaterialApp(
            home: NavigationScreen(
              mountain: testMountain,
              selectedRoute: testRoute,
              mockDistanceKm: 2.0,
              mockCheckGpsAccess: ({required requestPermission}) async =>
                  NavigationGpsIssue.permissionDeniedForever,
              mockOpenGpsSettings: (issue) async {
                openedIssues.add(issue);
                return true;
              },
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Izin lokasi diblokir'), findsOneWidget);
        expect(find.text('Pengaturan'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.my_location_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Izin Lokasi Diblokir'), findsOneWidget);
        await tester.tap(find.text('Buka Pengaturan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(openedIssues, [NavigationGpsIssue.permissionDeniedForever]);
      },
    );

    testWidgets(
      'Auto-recovers from permissionDeniedForever on app resume once permission is granted',
      (tester) async {
        final binding = tester.binding;
        addTearDown(
          () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
        );

        NavigationGpsIssue? currentIssue =
            NavigationGpsIssue.permissionDeniedForever;

        await tester.pumpWidget(
          MaterialApp(
            home: NavigationScreen(
              mountain: testMountain,
              selectedRoute: testRoute,
              mockDistanceKm: 2.0,
              mockCheckGpsAccess: ({required requestPermission}) async =>
                  currentIssue,
              mockFetchCurrentPosition: () async => _fakePosition(
                latitude: -7.4540,
                longitude: 110.4397,
                altitude: 2450.0,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Izin lokasi diblokir'), findsOneWidget);

        // User leaves to Settings, grants permission, and returns
        binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        currentIssue = null;
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        await tester.pump();

        expect(find.text('Izin lokasi diblokir'), findsNothing);
        expect(find.text('2450 mdpl'), findsOneWidget);
      },
    );

    testWidgets(
      'Stream LocationServiceDisabledException shows GPS nonaktif banner immediately',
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
        expect(find.text('GPS nonaktif'), findsNothing);

        controller.addError(const LocationServiceDisabledException());
        await tester.pump();

        expect(find.text('GPS nonaktif'), findsOneWidget);
        expect(find.text('Aktifkan'), findsOneWidget);
      },
    );

    testWidgets(
      'Recovery on resume clears GPS banner even if initial fix throws TimeoutException',
      (tester) async {
        final binding = tester.binding;
        addTearDown(
          () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
        );

        NavigationGpsIssue? currentIssue = NavigationGpsIssue.serviceDisabled;

        await tester.pumpWidget(
          MaterialApp(
            home: NavigationScreen(
              mountain: testMountain,
              selectedRoute: testRoute,
              mockDistanceKm: 2.0,
              mockCheckGpsAccess: ({required requestPermission}) async =>
                  currentIssue,
              mockFetchCurrentPosition: () async =>
                  throw TimeoutException('GPS fix timed out'),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('GPS nonaktif'), findsOneWidget);

        binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        currentIssue = null;
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        await tester.pump();

        expect(find.text('GPS nonaktif'), findsNothing);
      },
    );

    testWidgets(
      'Find Me shows info snackbar when GPS fix times out without any position yet',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: NavigationScreen(
              mountain: testMountain,
              selectedRoute: testRoute,
              mockDistanceKm: 2.0,
              mockCheckGpsAccess: ({required requestPermission}) async => null,
              mockFetchCurrentPosition: () async =>
                  throw TimeoutException('GPS fix timed out'),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        // Init timed out -> no snackbar yet since user didn't tap Find Me
        expect(
          find.text(
            'Sinyal GPS belum ditemukan. Pastikan berada di area terbuka.',
          ),
          findsNothing,
        );

        // User taps Find Me -> snackbar informs user clearly
        await tester.tap(find.byIcon(Icons.my_location_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.text(
            'Sinyal GPS belum ditemukan. Pastikan berada di area terbuka.',
          ),
          findsOneWidget,
        );

        AppSnackBar.hide();
        await tester.pump(const Duration(seconds: 4));
      },
    );
  });
}
