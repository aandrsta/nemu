import 'dart:math';

import 'package:latlong2/latlong.dart';

class Fix {
  const Fix(this.time, this.position, this.section);
  final int time, section;
  final LatLng position;
  List<num> encode() => [time, position.latitude, position.longitude, section];
  factory Fix.decode(List values) =>
      Fix(values[0], LatLng(values[1], values[2]), values[3]);
}

// Replayed deterministically from the service journal, including after a crash.
// Wall timestamps associate photos. Only monotonic timestamps drive filtering.
class Track {
  final points = <Fix>[];
  int offset = 0, segment = 0, _lastGood = 0, _lastMove = 0;
  double metres = 0, _accuracy = 0;
  int? validAt;
  bool fresh(int now) => validAt != null && (now - validAt!).abs() <= 7000;

  void append(String rows) {
    // Only consume complete rows. After an interrupted write the native
    // service truncates the unfinished row before resuming.
    final end = rows.lastIndexOf('\n') + 1;
    offset += end;
    for (final row in rows.substring(0, end).split('\n')) {
      if (row.isEmpty) continue;
      final v = row.split(',');
      if (v.length != 7) continue;
      final time = int.tryParse(v[0]),
          stamp = int.tryParse(v[1]),
          part = int.tryParse(v[2]);
      final lat = double.tryParse(v[3]),
          lon = double.tryParse(v[4]),
          accuracy = double.tryParse(v[5]),
          speed = double.tryParse(v[6]);
      if (time == null ||
          stamp == null ||
          part == null ||
          lat == null ||
          lon == null ||
          accuracy == null ||
          speed == null ||
          !lat.isFinite ||
          !lon.isFinite ||
          !speed.isFinite) {
        continue;
      }
      final ll = LatLng(lat, lon);
      if (part == segment && stamp <= _lastGood) continue;
      if (!(accuracy > 0 && accuracy <= 20) ||
          speed > 5 ||
          ll.latitude.abs() > 90 ||
          ll.longitude.abs() > 180) {
        validAt = null;
        continue;
      }
      final split = part != segment || stamp - _lastGood > 12000;
      if (!split) {
        final d = const Distance(roundResult: false)
            .as(LengthUnit.Meter, points.last.position, ll);
        final seconds = (stamp - _lastMove) / 1000;
        if (d > seconds * 4.5 + 4) {
          validAt = null;
          continue;
        }
        _lastGood = stamp;
        validAt = time;
        final noise = max(3.5, (accuracy + _accuracy) * .4);
        if ((speed >= 0 && speed < .45) || d < noise) {
          // Keep the anchor fixed while standing still, even with a noisy fix.
          if (speed >= 0 && speed < .45) _lastMove = stamp;
          continue;
        }
        metres += d;
      }
      segment = part;
      _lastMove = _lastGood = stamp;
      validAt = time;
      _accuracy = accuracy;
      points.add(
        Fix(
          time,
          ll,
          points.isEmpty ? 0 : points.last.section + (split ? 1 : 0),
        ),
      );
    }
  }

  // Called at shutter time, before waiting for the camera, crop or classifier.
  int? anchor(int time, int part) =>
      fresh(time) && segment == part ? points.length - 1 : null;
  int closest(int time, int anchor) {
    // A fresh stationary fix can share an older route anchor. Don't move
    // its pin to the first point after the player starts walking again.
    if (time - points[anchor].time > 7000) return anchor;
    var best = anchor;
    for (
      var i = anchor + 1;
      i < points.length && points[i].section == points[anchor].section;
      i++
    ) {
      final delta = (time - points[i].time).abs();
      if (delta > 7000) break;
      if (delta < (time - points[best].time).abs()) best = i;
    }
    return best;
  }
}

String timerText(int seconds) {
  String pad(int n) => n.toString().padLeft(2, '0');
  return '${seconds >= 3600 ? "${seconds ~/ 3600}:" : ""}${pad(seconds ~/ 60 % 60)}:${pad(seconds % 60)}';
}

String pace(int ms, double metres) =>
    metres < 50 || ms <= 0 ? '—' : timerText((ms / metres).round());
