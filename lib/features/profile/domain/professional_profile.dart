/// Locally configured identity of the pediatric professional using the app.
///
/// Stored on-device and used to personalize the app bar, profile drawer, and
/// optional professional attribution on shared read-only reports.
final class ProfessionalProfile {
  const ProfessionalProfile({
    this.fullName = '',
    this.subtitle = '',
    this.photoPath,
  });

  static const ProfessionalProfile empty = ProfessionalProfile();

  final String fullName;
  final String subtitle;
  final String? photoPath;

  bool get isConfigured =>
      fullName.trim().isNotEmpty ||
      subtitle.trim().isNotEmpty ||
      (photoPath?.trim().isNotEmpty ?? false);

  /// Up to two uppercase initials from [fullName], or null when blank.
  String? get initials {
    final words = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return null;

    if (words.length == 1) {
      return words.first.substring(0, 1).toUpperCase();
    }

    return (words.first.substring(0, 1) + words.last.substring(0, 1))
        .toUpperCase();
  }

  ProfessionalProfile copyWith({
    String? fullName,
    String? subtitle,
    String? photoPath,
    bool clearPhoto = false,
  }) {
    return ProfessionalProfile(
      fullName: fullName ?? this.fullName,
      subtitle: subtitle ?? this.subtitle,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProfessionalProfile &&
          other.fullName == fullName &&
          other.subtitle == subtitle &&
          other.photoPath == photoPath;

  @override
  int get hashCode => Object.hash(fullName, subtitle, photoPath);

  @override
  String toString() =>
      'ProfessionalProfile(fullName: $fullName, subtitle: $subtitle, '
      'hasPhoto: ${photoPath != null})';
}
