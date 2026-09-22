final class WhoLmsModel {
  const WhoLmsModel({
    required this.l,
    required this.m,
    required this.s,
    required this.position,
  });

  factory WhoLmsModel.fromJson(Map<String, dynamic> json) {
    final l = json['l'];
    final m = json['m'];
    final s = json['s'];

    final position =
        json['month'] ??
        json['length'] ??
        json['height'];

    if (l is! num || m is! num || s is! num) {
      throw const FormatException(
        'Invalid WHO LMS values.',
      );
    }

    if (position is! num) {
      throw const FormatException(
        'WHO LMS entry does not contain a valid axis value.',
      );
    }

    return WhoLmsModel(
      l: l.toDouble(),
      m: m.toDouble(),
      s: s.toDouble(),
      position: position.toDouble(),
    );
  }

  final double l;
  final double m;
  final double s;
  final double position;
}
