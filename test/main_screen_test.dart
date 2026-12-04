import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendaki/core/services/navigation_session_service.dart';
import 'package:mendaki/models/mountain.dart';
import 'package:mendaki/screens/home_screen.dart';
import 'package:mendaki/screens/library_screen.dart';
import 'package:mendaki/screens/main_screen.dart';
import 'package:mendaki/screens/maps_screen.dart';
import 'package:mendaki/widgets/map/map_search_bar.dart';
import 'package:mendaki/screens/more_screen.dart';
import 'package:mendaki/widgets/common/floating_nav_bar.dart';

void main() {
  group('MainScreen Widget Tests', () {
    setUp(() async {
      await NavigationSessionService.clearActiveSession();
    });

    tearDown(() async {
      await NavigationSessionService.clearActiveSession();
    });
    testWidgets('renders FloatingNavBar and defaults to HomeScreen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: MainScreen()));

      // FloatingNavBar is present
      expect(find.byType(FloatingNavBar), findsOneWidget);

      // HomeScreen is active and visible
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Mendaki'), findsWidgets);

      await tester.pump();
    });

    testWidgets('switches to Maps, Library and More tabs correctly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: MainScreen()));
      await tester.pump();

      // Tap Maps tab
      await tester.tap(find.text('Maps'));
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byType(MapsScreen), findsOneWidget);
      expect(find.byType(MapSearchBar), findsOneWidget);

      // Tapping search button on Maps tab keeps Maps tab active and focuses MapSearchBar
      await tester.tap(find.byKey(const Key('nav_search_button')));
      await tester.pump();
      expect(find.byType(MapsScreen), findsOneWidget);
      final mapSearchTextField = tester.widget<TextField>(
        find.descendant(
          of: find.byType(MapSearchBar),
          matching: find.byType(TextField),
        ),
      );
      expect(mapSearchTextField.focusNode?.hasFocus, isTrue);

      // Tap Library tab
      await tester.tap(find.text('Library'));
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byType(LibraryScreen), findsOneWidget);

      // Tap More tab
      await tester.tap(find.text('More'));
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byType(MoreScreen), findsOneWidget);
      expect(find.text('GitHub Repository'), findsOneWidget);

      // System back on More tab returns to Home tab
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(
        tester.widget<IndexedStack>(find.byType(IndexedStack)).index,
        equals(0),
      );

      // System back on Library tab returns to Home tab
      await tester.tap(find.text('Library'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        tester.widget<IndexedStack>(find.byType(IndexedStack)).index,
        equals(2),
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(
        tester.widget<IndexedStack>(find.byType(IndexedStack)).index,
        equals(0),
      );

      // System back on Maps tab (without focused marker) returns to Home tab
      await tester.tap(find.text('Maps'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        tester.widget<IndexedStack>(find.byType(IndexedStack)).index,
        equals(1),
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(
        tester.widget<IndexedStack>(find.byType(IndexedStack)).index,
        equals(0),
      );
    });

    testWidgets('MapsScreen renders mountain markers and shows card on tap', (
      WidgetTester tester,
    ) async {
      const testMountains = [
        Mountain(
          id: 'merbabu',
          name: 'Gunung Merbabu',
          elevation: 3145,
          location: 'Boyolali & Magelang',
          province: 'Jawa Tengah',
          difficulty: 3,
          estimatedTime: '2D1N',
          latitude: -7.455,
          longitude: 110.440,
        ),
        Mountain(
          id: 'rinjani',
          name: 'Gunung Rinjani',
          elevation: 3726,
          location: 'Lombok',
          province: 'Nusa Tenggara Barat',
          difficulty: 4,
          estimatedTime: '3D2N',
          isGpxReady: true,
          latitude: -8.411,
          longitude: 116.457,
        ),
      ];

      await tester.pumpWidget(
        const MaterialApp(
          home: MapsScreen(initialMountains: testMountains),
        ),
      );
      await tester.pump();

      expect(find.byType(MapSearchBar), findsOneWidget);
      expect(find.text('Cari gunung di peta...'), findsOneWidget);
      expect(find.text('2 Gunung'), findsOneWidget);
      expect(
        find.byKey(const Key('map_mountain_marker_merbabu')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('map_mountain_marker_rinjani')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('map_mountain_marker_merbabu')));
      await tester.pump();

      expect(
        find.byKey(const Key('maps_selected_mountain_card')),
        findsOneWidget,
      );
      expect(find.text('Gunung Merbabu'), findsNWidgets(2));
      expect(find.text('Download Data GPX'), findsOneWidget);

      // Test color info button and modal
      await tester.tap(find.byKey(const Key('map_color_info_button')));
      await tester.pumpAndSettle();
      expect(find.text('Bukan Gunung Api Aktif'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byIcon(Icons.close_rounded),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bukan Gunung Api Aktif'), findsNothing);

      // System back unfocuses the selected marker instead of popping the screen
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(
        find.byKey(const Key('maps_selected_mountain_card')),
        findsNothing,
      );
      expect(find.byType(MapsScreen), findsOneWidget);

      // Test predictive search result
      await tester.enterText(find.byType(TextField), 'Rinj');
      await tester.pump();
      expect(find.text('3726 mdpl • Nusa Tenggara Barat'), findsOneWidget);

      await tester.tap(find.text('3726 mdpl • Nusa Tenggara Barat'));
      await tester.pump();
      expect(find.text('Gunung Rinjani'), findsAtLeastNWidgets(2));
      expect(find.text('Lihat Jalur Pendakian'), findsOneWidget);
    });

    testWidgets('tapping search button focuses search bar on HomeScreen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: MainScreen()));
      await tester.pump();

      await tester.tap(find.byKey(const Key('nav_search_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final searchTextFieldFinder = find.byType(TextField);
      expect(searchTextFieldFinder, findsOneWidget);
      final searchTextField = tester.widget<TextField>(searchTextFieldFinder);
      expect(searchTextField.focusNode?.hasFocus, isTrue);
    });
  });
}
