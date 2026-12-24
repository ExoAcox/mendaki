import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mendaki/widgets/map/map_attribution_badge.dart';
import 'package:mendaki/widgets/navigation/navigation_far_notice.dart';
import 'package:mendaki/widgets/navigation/navigation_finish_button.dart';
import 'package:mendaki/widgets/navigation/navigation_floating_controls.dart';
import 'package:mendaki/widgets/navigation/navigation_gps_notice.dart';

/// Kumpulan layer widget overlay kontrol, tombol, status, dan metrik di atas peta navigasi
class NavigationOverlayControls extends StatelessWidget {
  final bool isFarFromMountain;
  final double? distanceToMountainKm;
  final Duration? elapsedDuration;
  final ValueListenable<Duration>? elapsedDurationListenable;
  final double? currentAltitude;
  final double distanceTraveledKm;
  final double currentRotation;
  final bool showAllLabels;
  final VoidCallback onFinishTap;
  final VoidCallback onCompassTap;
  final VoidCallback onFindMeTap;
  final VoidCallback? onToggleLabelsTap;
  final NavigationGpsIssue? gpsIssue;
  final VoidCallback? onGpsIssueActionTap;

  const NavigationOverlayControls({
    super.key,
    required this.isFarFromMountain,
    this.distanceToMountainKm,
    this.elapsedDuration,
    this.elapsedDurationListenable,
    this.currentAltitude,
    required this.distanceTraveledKm,
    required this.currentRotation,
    this.showAllLabels = false,
    required this.onFinishTap,
    required this.onCompassTap,
    required this.onFindMeTap,
    this.onToggleLabelsTap,
    this.gpsIssue,
    this.onGpsIssueActionTap,
  }) : assert(
         elapsedDuration != null || elapsedDurationListenable != null,
         'Either elapsedDuration or elapsedDurationListenable must be provided',
       );

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final topPadding = mediaQuery.padding.top;
    final bottomPadding = mediaQuery.padding.bottom;
    final hasTopNotice = gpsIssue != null || isFarFromMountain;

    return Stack(
      children: [
        // 1. Floating Notice di atas + Atribusi Peta dengan jarak konsisten
        if (hasTopNotice)
          Positioned(
            top: topPadding + 20,
            left: 16,
            right: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (gpsIssue != null)
                  NavigationGpsNotice(
                    issue: gpsIssue!,
                    onActionTap: onGpsIssueActionTap,
                  )
                else
                  NavigationFarNotice(distanceKm: distanceToMountainKm),
                const SizedBox(height: 10),
                const MapAttributionBadge(),
              ],
            ),
          )
        else
          Positioned(
            top: topPadding + 12,
            left: 16,
            right: 16,
            child: const Align(
              alignment: Alignment.topRight,
              child: MapAttributionBadge(),
            ),
          ),

        // 3. Paling Bawah: Chip gabungan 3 Info Full Width (Elapsed Time, Altitude, Jarak yang dilalui)
        Positioned(
          left: 16,
          right: 16,
          bottom: bottomPadding + 16,
          child: NavigationMetricsChip(
            elapsedDuration: elapsedDuration,
            elapsedDurationListenable: elapsedDurationListenable,
            altitude: currentAltitude,
            distanceKm: distanceTraveledKm,
          ),
        ),

        // 4. Di Atas Chip - Sebelah Kiri: Tombol Selesai (Finish Navigation)
        Positioned(
          left: 16,
          bottom: bottomPadding + 68,
          child: NavigationFinishButton(onTap: onFinishTap),
        ),

        // 5. Di Atas Chip - Sebelah Kanan: Tombol Kompas & Find Me
        Positioned(
          right: 16,
          bottom: bottomPadding + 68,
          child: NavigationFloatingControls(
            currentRotation: currentRotation,
            showAllLabels: showAllLabels,
            onToggleLabelsTap: onToggleLabelsTap,
            onCompassTap: onCompassTap,
            onFindMeTap: onFindMeTap,
          ),
        ),
      ],
    );
  }
}
