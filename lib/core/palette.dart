import 'package:material_ui/material_ui.dart';

// Anodized metal remains neutral. The light reflected by it varies with the hour.
const graphite = Color(0xff25282e),
    titanium = Color(0xff858c95),
    silver = Color(0xffcbd0d6),
    frost = Color(0xfff5f6f8);

enum Daylight {
  morning(
    'Pagi',
    0xff499b91,
    0xffc7ffda,
    0xffdce3e2,
    0xff125952,
    0xff273537,
    0xff242b2d,
    0xff55f3cf,
    0xffb3ffdf,
  ),
  noon(
    'Siang',
    0xff389abb,
    0xffc8f8ff,
    0xffdce1e6,
    0xff135769,
    0xff262f39,
    0xff24282e,
    0xff57e8ff,
    0xffb5f6ff,
  ),
  sunset(
    'Senja',
    0xff956597,
    0xffffa67f,
    0xffe5dfdf,
    0xff85415a,
    0xff3a2e3a,
    0xff2c272c,
    0xffffa67f,
    0xffffc0c7,
  ),
  night(
    'Malam',
    0xff312346,
    0xff976fba,
    0xffd9d7e0,
    0xff5e4386,
    0xff322d40,
    0xff26252d,
    0xffc8a5ff,
    0xffe5d7ff,
  );

  const Daylight(
    this.label,
    this.zenith,
    this.horizon,
    this.page,
    this.primary,
    this.secondary,
    this.ink,
    this.neon,
    this.highlight,
  );
  final String label;
  final int zenith, horizon, page, primary, secondary, ink, neon, highlight;
  int beam(int alpha) => (alpha << 24) | (neon & 0xffffff);
  static Daylight at(int hour) => switch (hour) {
    >= 5 && < 11 => morning,
    >= 11 && < 16 => noon,
    >= 16 && < 19 => sunset,
    _ => night,
  };
}

const regionColors = [Color(0xff00665b), Color(0xff155a77), Color(0xff784366)];
const regionTints = [Color(0xffcff3e7), Color(0xffd8ecf6), Color(0xfff2ddeb)];
