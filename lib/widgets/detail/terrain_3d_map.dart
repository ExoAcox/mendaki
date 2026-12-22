import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:mendaki/core/services/gpx_parser_service.dart';
import 'package:webview_flutter/webview_flutter.dart';

class Terrain3dMap extends StatefulWidget {
  final LatLng center;
  final GpxData? gpxData;

  const Terrain3dMap({super.key, required this.center, this.gpxData});

  @override
  State<Terrain3dMap> createState() => _Terrain3dMapState();
}

class _Terrain3dMapState extends State<Terrain3dMap> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFE8EEF2))
      ..setOnConsoleMessage((msg) {
        debugPrint('Terrain3dMap JS [${msg.level.name}]: ${msg.message}');
      })
      ..loadHtmlString(_buildHtml(), baseUrl: 'https://localhost');
  }

  @override
  void didUpdateWidget(covariant Terrain3dMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.center != widget.center ||
        oldWidget.gpxData != widget.gpxData) {
      _controller.loadHtmlString(_buildHtml(), baseUrl: 'https://localhost');
    }
  }

  String _buildTrackGeoJson() {
    final features = <Map<String, dynamic>>[];
    final gpx = widget.gpxData;
    if (gpx != null) {
      for (final track in gpx.tracks) {
        if (track.trackPoints.length < 2) continue;
        features.add({
          'type': 'Feature',
          'properties': {'name': track.name},
          'geometry': {
            'type': 'LineString',
            'coordinates': track.trackPoints
                .map((p) => [p.longitude, p.latitude])
                .toList(),
          },
        });
      }
    }
    return jsonEncode({'type': 'FeatureCollection', 'features': features});
  }

  String _buildWaypointsJson() {
    final items = <Map<String, dynamic>>[];
    final gpx = widget.gpxData;
    if (gpx != null) {
      for (final wp in gpx.waypoints) {
        String kind = 'regular';
        if (wp.isSummit) {
          kind = 'summit';
        } else if (wp.isBasecamp) {
          kind = 'basecamp';
        } else if (wp.isDanger) {
          kind = 'danger';
        } else if (wp.isHelipad) {
          kind = 'helipad';
        } else if (wp.isCamp) {
          kind = 'camp';
        }
        items.add({
          'name': wp.name,
          'kind': kind,
          'lng': wp.longitude,
          'lat': wp.latitude,
        });
      }
    }
    return jsonEncode(items);
  }

  String _buildHtml() {
    final trackJson = _buildTrackGeoJson();
    final waypointsJson = _buildWaypointsJson();
    final centerLng = widget.center.longitude;
    final centerLat = widget.center.latitude;

    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <link href="https://unpkg.com/maplibre-gl@4.7.1/dist/maplibre-gl.css" rel="stylesheet" />
  <script src="https://unpkg.com/maplibre-gl@4.7.1/dist/maplibre-gl.js"></script>
  <style>
    html, body, #map {
      margin: 0;
      padding: 0;
      width: 100%;
      height: 100%;
      overflow: hidden;
      background: #e8eef2;
      touch-action: none;
    }
    .wp-wrap {
      display: flex;
      flex-direction: column;
      align-items: center;
      cursor: pointer;
    }
    .wp-label {
      display: none;
      margin-bottom: 3px;
      padding: 2px 6px;
      border-radius: 6px;
      border: 1px solid #ffffff;
      color: #ffffff;
      font-family: -apple-system, BlinkMacSystemFont, sans-serif;
      font-size: 9.5px;
      font-weight: 700;
      letter-spacing: 0.2px;
      line-height: 1.1;
      white-space: nowrap;
      box-shadow: 0 1px 4px rgba(0, 0, 0, 0.35);
    }
    .wp-wrap.selected {
      z-index: 100 !important;
    }
    .wp-wrap.selected .wp-label {
      display: block;
    }
    .wp-pin {
      width: 12px;
      height: 12px;
      border-radius: 50%;
      border: 2px solid #ffffff;
      display: flex;
      align-items: center;
      justify-content: center;
      box-shadow: 0 1px 3px rgba(0, 0, 0, 0.35);
      transition: transform 0.12s ease;
    }
    .wp-pin.regular {
      width: 8px;
      height: 8px;
    }
    .wp-wrap.selected .wp-pin {
      width: 16px;
      height: 16px;
      box-shadow: 0 2px 4px rgba(0, 0, 0, 0.35);
    }

     .wp-wrap.selected .wp-pin.regular {
      width: 12px;
      height: 12px;
    }
  </style>
</head>
<body>
  <div id="map"></div>
  <script>
    const trackData = $trackJson;
    const waypoints = $waypointsJson;

    const map = new maplibregl.Map({
      container: 'map',
      attributionControl: false,
      dragPan: true,
      touchZoomRotate: true,
      touchPitch: true,
      center: [$centerLng, $centerLat],
      zoom: 12.5,
      pitch: 60,
      bearing: -20,
      maxPitch: 85,
      style: {
        version: 8,
        sources: {
          'satellite-tiles': {
            type: 'raster',
            tiles: [
              'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
            ],
            tileSize: 256,
            maxzoom: 18
          },
          'terrain-dem': {
            type: 'raster-dem',
            tiles: [
              'https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png'
            ],
            encoding: 'terrarium',
            tileSize: 256,
            maxzoom: 15
          }
        },
        layers: [
          {
            id: 'satellite-layer',
            type: 'raster',
            source: 'satellite-tiles'
          }
        ],
        terrain: {
          source: 'terrain-dem',
          exaggeration: 1.35
        }
      }
    });

    function getMarkerConfig(kind) {
      if (kind === 'summit') {
        return {
          color: '#BA1A1A',
          svg: '<svg width="11" height="11" viewBox="0 0 24 24" fill="white"><path d="M14.4 6L14 4H5v17h2v-7h5.6l.4 2h7V6z"/></svg>'
        };
      }
      if (kind === 'basecamp') {
        return {
          color: '#1565C0',
          svg: '<svg width="11" height="11" viewBox="0 0 24 24" fill="white"><path d="M10 20v-6h4v6h5v-8h3L12 3 2 12h3v8z"/></svg>'
        };
      }
      if (kind === 'camp') {
        return {
          color: '#2E7D32',
          svg: '<svg width="11" height="11" viewBox="0 0 24 24" fill="white"><path d="M12 2L3 19h18L12 2zm0 5.5l4.2 8.5H7.8L12 7.5z"/></svg>'
        };
      }
      if (kind === 'danger') {
        return {
          color: '#1E1E1E',
          svg: '<svg width="11" height="11" viewBox="0 0 24 24" fill="white"><path d="M1 21h22L12 2 1 21zm12-3h-2v-2h2v2zm0-4h-2v-4h2v4z"/></svg>'
        };
      }
      if (kind === 'helipad') {
        return {
          color: '#1565C0',
          svg: '<svg width="11" height="11" viewBox="0 0 24 24" fill="white"><path d="M7 5h2v6h6V5h2v14h-2v-6H9v6H7V5z"/></svg>'
        };
      }
      return {
        color: '#0F5238',
        svg: '<svg width="10" height="10" viewBox="0 0 24 24" fill="white"><circle cx="12" cy="12" r="5"/></svg>'
      };
    }

    let selectedWrap = null;

    map.on('click', () => {
      if (selectedWrap) {
        selectedWrap.classList.remove('selected');
        selectedWrap = null;
      }
    });

    map.on('load', () => {
      if (trackData.features.length > 0) {
        map.addSource('gpx-track', {
          type: 'geojson',
          data: trackData
        });

        map.addLayer({
          id: 'gpx-track-casing',
          type: 'line',
          source: 'gpx-track',
          layout: {
            'line-join': 'round',
            'line-cap': 'round'
          },
          paint: {
            'line-color': '#ffffff',
            'line-width': 6,
            'line-opacity': 0.85
          }
        });

        map.addLayer({
          id: 'gpx-track-line',
          type: 'line',
          source: 'gpx-track',
          layout: {
            'line-join': 'round',
            'line-cap': 'round'
          },
          paint: {
            'line-color': '#0F5238',
            'line-width': 3.5
          }
        });

        const bounds = new maplibregl.LngLatBounds();
        trackData.features.forEach(f => {
          f.geometry.coordinates.forEach(c => bounds.extend(c));
        });
        if (!bounds.isEmpty()) {
          map.fitBounds(bounds, {
            padding: 40,
            pitch: 60,
            bearing: -20,
            duration: 600
          });
        }
      }

      waypoints.forEach(wp => {
        const cfg = getMarkerConfig(wp.kind);
        const wrap = document.createElement('div');
        wrap.className = 'wp-wrap';

        const label = document.createElement('div');
        label.className = 'wp-label';
        label.style.backgroundColor = cfg.color;
        label.textContent = wp.name;

        const pin = document.createElement('div');
        pin.className = 'wp-pin' + (wp.kind === 'regular' ? ' regular' : '');
        pin.style.backgroundColor = cfg.color;
        pin.innerHTML = cfg.svg;

        wrap.appendChild(label);
        wrap.appendChild(pin);

        wrap.addEventListener('click', (e) => {
          e.stopPropagation();
          if (selectedWrap && selectedWrap !== wrap) {
            selectedWrap.classList.remove('selected');
          }
          wrap.classList.toggle('selected');
          selectedWrap = wrap.classList.contains('selected') ? wrap : null;
        });

        const zIndexMap = {
          danger: '1',
          regular: '2',
          camp: '2',
          helipad: '3',
          basecamp: '4',
          summit: '5',
        };
        wrap.style.zIndex = zIndexMap[wp.kind] || '2';

        new maplibregl.Marker({ element: wrap, anchor: 'bottom' })
          .setLngLat([wp.lng, wp.lat])
          .addTo(map);
      });
    });
  </script>
</body>
</html>
''';
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(
      controller: _controller,
      gestureRecognizers: {
        Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
      },
    );
  }
}
