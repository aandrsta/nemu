import 'package:material_ui/material_ui.dart';

// Cool greys stay neutral as the light changes throughout the day.
const graphite = Color(0xff25282e),
    titanium = Color(0xff858c95),
    silver = Color(0xffcbd0d6),
    frost = Color(0xfff5f6f8);

enum Daylight {
  morning(
    'Pagi',
    0xff848b94,
    0xffeef0f3,
    0xffe3e6ea,
    0xff30343a,
    0xff454a51,
    0xff25282e,
    0xfff5f6f8,
  ),
  noon(
    'Siang',
    0xffa5abb3,
    0xffffffff,
    0xffebeef1,
    0xff363a40,
    0xff4b5057,
    0xff292c32,
    0xffffffff,
  ),
  sunset(
    'Senja',
    0xff5e636b,
    0xffd4d7db,
    0xffdcdfe3,
    0xff2a2d33,
    0xff3e4249,
    0xff22252a,
    0xffe6e9ed,
  ),
  night(
    'Malam',
    0xff22252a,
    0xff656a73,
    0xffd0d4da,
    0xff25282e,
    0xff363a40,
    0xff191c21,
    0xffdce0e6,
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
  );
  final String label;
  final int zenith, horizon, page, primary, secondary, ink, neon;
  int beam(int alpha) => (alpha << 24) | (neon & 0xffffff);
  static Daylight at(int hour) => switch (hour) {
    >= 5 && < 11 => morning,
    >= 11 && < 16 => noon,
    >= 16 && < 19 => sunset,
    _ => night,
  };
}

const regionColors = [graphite, Color(0xff40454d), Color(0xff34383f)];
const regionTints = [Color(0xffe6e9ed), Color(0xffdce0e5), silver];
