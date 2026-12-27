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
        color: sky,
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.satellite_alt, size: 36),
            gap,
            Text(
              widget.live ? 'Mencari sinyal GPS…' : 'Belum ada titik GPS',
              style: bold,
            ),
            if (widget.live) const Text('Coba ke tempat terbuka.'),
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
      child: ClipRRect(
        borderRadius: corners,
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
                backgroundColor: sky,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                onPositionChanged: (_, gesture) {
                  if (gesture) follow = false;
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.dimsseung.nemu',
                  tileProvider: tiles,
                  panBuffer: 0,
                  maxNativeZoom: 19,
                ),
                PolylineLayer(
                  polylines: [
                    for (final part in lines)
                      if (part.length > 1)
                        Polyline(
                          points: part,
                          color: mint,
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
                        message: 'Awal',
                        child: Icon(Icons.flag, color: accent, size: 32),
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
                              decoration: BoxDecoration(
                                color: mist,
                                shape: BoxShape.circle,
                              ),
                              child: CustomPaint(painter: _Companion()),
                            )
                          : const Tooltip(
                              message: 'Akhir',
                              child: Icon(
                                Icons.location_on,
                                color: red,
                                size: 36,
                              ),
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
                            message: f.label,
                            child: GestureDetector(
                              onTap: () => widget.inspect(f),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: milk,
                                  borderRadius: corners,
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
                widget.live ? 'Posisi saya' : 'Seluruh jalur',
                widget.live ? Icons.my_location : Icons.fit_screen,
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
                'Jarak · km',
                (t.metres / 1000).toStringAsFixed(2).replaceAll('.', ','),
              ),
              cell('Waktu aktif', timerText(ms ~/ 1000)),
            ],
          ),
          const Divider(height: 22),
          Row(
            children: [
              cell('Pace · menit/km', pace(ms, t.metres)),
              cell(
                'Langkah',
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
