import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/catalog.dart';
import '../../core/pixels.dart';
import '../../core/illustration.dart';
import '../../core/ui.dart';
import 'track.dart';

Future<void> clearMapCache() async {
  await BuiltInMapCachingProvider.getOrCreateInstance().destroy(
    deleteCache: true,
  );
}

class RouteMap extends StatefulWidget {
  const RouteMap(
    this.points,
    this.finds,
    this.inspect, {
    this.live = false,
    super.key,
  });
  final List<Fix> points;
  final Iterable<Keepsake> finds;
  final ValueChanged<Keepsake> inspect;
  final bool live;
  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends State<RouteMap> {
  final controller = MapController();
  late final tiles = NetworkTileProvider(silenceExceptions: true);
  bool follow = true;
  LatLng? previous;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(RouteMap old) {
    super.didUpdateWidget(old);
    final position = widget.points.lastOrNull?.position;
    if (follow &&
        widget.live &&
        position != null &&
        position != previous &&
        previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && follow) {
          controller.move(position, controller.camera.zoom);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    previous = points.lastOrNull?.position;
    if (points.isEmpty) {
      return Container(
        height: 190,
        color: mist,
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.live ? 'mencari sinyal gps…' : 'belum ada titik gps',
              style: bold,
            ),
            if (widget.live) const Text('coba ke tempat terbuka.'),
          ],
        ),
      );
    }
    final lines = <List<LatLng>>[];
    int? section;
    for (final fix in points) {
      if (fix.section != section) {
        lines.add([]);
        section = fix.section;
      }
      lines.last.add(fix.position);
    }
    final fit = CameraFit.bounds(
      bounds: LatLngBounds.fromPoints([for (final p in points) p.position]),
      padding: const EdgeInsets.all(48),
      maxZoom: 18,
    );
    return SizedBox(
      height: 300,
      child: ClipRect(
        child: Stack(
          children: [
            FlutterMap(
              mapController: controller,
              options: MapOptions(
                initialCenter: points.last.position,
                initialZoom: 17,
                initialCameraFit: widget.live || points.length < 2 ? null : fit,
                minZoom: 3,
                maxZoom: 19,
                backgroundColor: mist,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                onPositionChanged: (_, gesture) {
                  if (gesture) follow = false;
                },
              ),
              children: [
                ColorFiltered(
                  colorFilter: const ColorFilter.mode(
                    Colors.white,
                    BlendMode.saturation,
                  ),
                  child: TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.dimsseung.nemu',
                    tileProvider: tiles,
                    panBuffer: 0,
                    maxNativeZoom: 19,
                  ),
                ),
                PolylineLayer(
                  polylines: [
                    for (final part in lines)
                      if (part.length > 1)
                        Polyline(
                          points: part,
                          color: milk,
                          strokeWidth: 5,
                          borderStrokeWidth: 2,
                          borderColor: accent,
                        ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: points.first.position,
                      alignment: Alignment.topLeft,
                      width: 32,
                      height: 36,
                      child: const Tooltip(
                        message: 'awal',
                        child: GameEmoji('🚩', 28),
                      ),
                    ),
                    Marker(
                      point: points.last.position,
                      alignment: widget.live
                          ? Alignment.center
                          : Alignment.topRight,
                      width: 44,
                      height: 44,
                      child: widget.live
                          ? const DecoratedBox(
                              decoration: BoxDecoration(color: mist),
                              child: CustomPaint(painter: _Companion()),
                            )
                          : const Tooltip(
                              message: 'akhir',
                              child: GameEmoji('📍', 32),
                            ),
                    ),
                    for (final f in widget.finds)
                      if (f.pin != null && f.pin! < points.length)
                        Marker(
                          point: points[f.pin!].position,
                          width: 48,
                          height: 48,
                          alignment: Alignment.bottomCenter,
                          child: Tooltip(
                            message: f.label.toLowerCase(),
                            child: GestureDetector(
                              onTap: () => widget.inspect(f),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: milk,
                                  border: Border.all(color: accent),
                                ),
                                child: keepsakeArt(f),
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
              ],
            ),
            Positioned(
              right: 8,
              top: 8,
              child: hudButton(
                widget.live ? 'posisi saya' : 'seluruh jalur',
                widget.live ? 'posisi' : 'jalur',
                () {
                  follow = true;
                  if (widget.live || points.length < 2) {
                    controller.move(points.last.position, 17);
                  } else {
                    controller.fitCamera(fit);
                  }
                },
              ),
            ),
            const Positioned(
              left: 0,
              bottom: 0,
              child: ColoredBox(
                color: milk,
                child: Padding(
                  padding: EdgeInsets.all(3),
                  child: Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 11, color: char),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Companion extends CustomPainter {
  const _Companion();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(18, 35);
    canvas.scale(1.65);
    Art(canvas).cat();
  }

  @override
  bool shouldRepaint(_Companion old) => false;
}

class WalkStats extends StatelessWidget {
  const WalkStats(this.t, this.ms, {super.key});
  final Trip t;
  final int ms;
  @override
  Widget build(BuildContext context) {
    Widget cell(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: title(25)),
          ),
        ],
      ),
    );
    return CardBox(
      Column(
        children: [
          Row(
            children: [
              cell(
                'jarak · km',
                (t.metres / 1000).toStringAsFixed(2).replaceAll('.', ','),
              ),
              cell('waktu aktif', timerText(ms ~/ 1000)),
            ],
          ),
          const Divider(height: 22),
          Row(
            children: [
              cell('pace · menit/km', pace(ms, t.metres)),
              cell(
                'langkah',
                t.data['counting'] == false && t.steps == 0
                    ? '—'
                    : '${t.steps}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
