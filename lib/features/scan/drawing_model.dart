import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

// The order is part of the weight file format. Retrain after changing it.
enum Motif {
  glasses,
  cup,
  bottle,
  jar,
  vase,
  bowl,
  camera,
  phone,
  book,
  watch,
  clock,
  satchel,
  headphones,
  flower,
  apple,
  leaf,
  mushroom,
  shell,
  star,
  candle,
  lamp,
  ball,
  pen,
  envelope,
  key,
  radio,
  boat,
  umbrella,
  gem,
  heart,
  cat,
  planter,
  monitor,
  box,
  kettle,
  fish,
  butterfly,
  ribbon,
  ring,
  guitar,
  iceCream,
  banana,
  shoe,
  chair,
  hat,
  cutlery,
  ghost,
  mouse,
  keyboard,
  laptop,
  remote,
  gamepad,
}

enum PaintId {
  air,
  body,
  accent,
  glass,
  glint,
  ink,
  light,
  shade,
  cream,
  stem,
  gold,
}

const grid = 32, knots = 4, units = knots * knots;
const inkCount = 11;
const cells = grid * grid;
const stride = cells * inkCount;

// Gaussian radial basis hidden layer. Both shape features range from 0 to 1.
Float64List basis(double u, double v) {
  final output = Float64List(units);
  for (var i = 0; i < units; i++) {
    final dx = u * (knots - 1) - i % knots, dy = v * (knots - 1) - i ~/ knots;
    output[i] = exp(-.92 * (dx * dx + dy * dy));
  }
  return output;
}

/// Class-conditioned decoder. Each output pixel has categorical logits over
/// materials, so the network can draw e.g. new glass and reflections even
/// where the photo contains background. No camera raster enters this model.
class DrawingModel {
  factory DrawingModel(Uint8List compressed) {
    final bytes = Uint8List.fromList(zlib.decode(compressed));
    final split = Motif.values.length * units * stride;
    if (bytes.length != split + PatchNet.size * 4) {
      throw const FormatException('Versi model gambar tidak cocok.');
    }
    return DrawingModel._(
      Int8List.view(bytes.buffer, 0, split),
      PatchNet(Float32List.view(bytes.buffer, split)),
    );
  }
  DrawingModel._(this.weights, this.patches);
  final Int8List weights;
  final PatchNet patches;

  Uint8List draw(Motif motif, double u, double v) {
    final a = basis(u, v);
    final scores = Float32List(stride);
    for (var i = 0; i < units; i++) {
      final start = (motif.index * units + i) * stride;
      for (var j = 0; j < stride; j++) {
        scores[j] += a[i] * weights[start + j];
      }
    }
    final output = Uint8List(cells);
    for (var i = 0; i < cells; i++) {
      final start = i * inkCount;
      var best = 0;
      for (var j = 1; j < inkCount; j++) {
        if (scores[start + j] > scores[start + best]) best = j;
      }
      output[i] = best;
    }
    return output;
  }
}

// Local decoder for objects without a named head. Input is a 16x16 layout
// of three region coverages (silhouette, contrasting colour, dark detail).
// A shared MLP paints four pixels per neighbourhood, without any RGB input.
class PatchNet {
  PatchNet(this.weights);
  final Float32List weights;
  static const materials = [
    PaintId.air,
    PaintId.body,
    PaintId.accent,
    PaintId.ink,
    PaintId.light,
    PaintId.shade,
  ];
  static const width = grid ~/ 2, channels = 5, inputs = 31, hidden = 32;
  static const outputs = 4 * 6, head = inputs * hidden;
  static const size = head + (hidden + 1) * outputs;

  static Float32List features(
    Float32List regions,
    int x,
    int y, {
    double relief = 1,
  }) {
    final values = Float32List(inputs);
    var i = 0;
    for (int dy = -1; dy <= 1; dy++) {
      for (int dx = -1; dx <= 1; dx++) {
        final offset = ((y + dy) * width + x + dx) * channels;
        for (int c = 0; c < 3; c++) {
          values[i++] = regions[offset + c];
        }
      }
    }
    final center = (y * width + x) * channels;
    values[i++] = regions[center + 3];
    values[i++] = regions[center + 4];
    values[i++] = relief;
    values[i] = 1;
    return values;
  }

  void predict(Float32List input, Float32List layer, Float32List logits) {
    for (int h = 0; h < hidden; h++) {
      var sum = 0.0;
      for (int i = 0; i < inputs; i++) {
        sum += weights[h * inputs + i] * input[i];
      }
      layer[h] = max(0.0, sum);
    }
    layer[hidden] = 1;
    for (int k = 0; k < outputs; k++) {
      double sum = 0;
      for (int h = 0; h <= hidden; h++) {
        sum += weights[head + k * (hidden + 1) + h] * layer[h];
      }
      logits[k] = sum;
    }
  }

  Uint8List draw(Float32List regions, {bool shaded = true}) {
    final pixels = Uint8List(cells);
    final layer = Float32List(hidden + 1), logits = Float32List(outputs);
    for (int y = 1; y < width - 1; y++) {
      for (int x = 1; x < width - 1; x++) {
        final input = features(regions, x, y, relief: shaded ? 1 : 0);
        if (input[12] == 0) continue;
        predict(input, layer, logits);
        for (int p = 0; p < 4; p++) {
          final start = p * materials.length;
          var best = 0;
          for (int m = 1; m < materials.length; m++) {
            if (logits[start + m] > logits[start + best]) best = m;
          }
          pixels[(y * 2 + p ~/ 2) * grid + x * 2 + p % 2] =
              materials[best].index;
        }
      }
    }
    // Resolve single-pixel teeth at the seams between adjacent 2x2 outputs.
    // Keep narrow continuous parts such as scissor blades and handles.
    final clean = Uint8List.fromList(pixels);
    for (int i = 2 * grid; i < cells - 2 * grid; i++) {
      if (pixels[i] == 0) continue;
      final across = [
        i - 1,
        i + 1,
        i - grid,
        i + grid,
      ].where((k) => pixels[k] != 0);
      if (across.length > 1) continue;
      if (across.isEmpty) {
        if ([
          i - grid - 1,
          i - grid + 1,
          i + grid - 1,
          i + grid + 1,
        ].every((k) => pixels[k] == 0)) {
          clean[i] = 0;
        }
        continue;
      }
      final j = across.first;
      final step = (i - j).abs() == 1 ? grid : 1;
      if (pixels[j - step] != 0 && pixels[j + step] != 0) clean[i] = 0;
    }
    return clean;
  }
}
