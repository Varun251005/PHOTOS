import 'package:pixora/core/utils/date_formatter.dart';

/// Immutable local user profile persisted on-device.
///
/// Age is always computed dynamically from [dateOfBirth] and never stored.
class UserProfile {
  UserProfile({
    required this.id,
    required this.displayName,
    required DateTime dateOfBirth,
    required this.createdAt,
    this.avatarPath,
  }) : dateOfBirth = DateTime(
          dateOfBirth.year,
          dateOfBirth.month,
          dateOfBirth.day,
        );

  final String id;
  final String displayName;
  final DateTime dateOfBirth;
  final DateTime createdAt;
  final String? avatarPath;

  UserProfile copyWith({
    String? id,
    String? displayName,
    DateTime? dateOfBirth,
    DateTime? createdAt,
    String? avatarPath,
    bool clearAvatarPath = false,
  }) {
    return UserProfile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      createdAt: createdAt ?? this.createdAt,
      avatarPath: clearAvatarPath ? null : (avatarPath ?? this.avatarPath),
    );
  }

  /// Calculates the current age in completed years from [dateOfBirth].
  int calculateAge({DateTime? asOf}) =>
      calculateAgeFor(dateOfBirth, asOf: asOf);

  /// Calculates completed years of age for [dob] relative to [asOf] (or now).
  static int calculateAgeFor(DateTime dob, {DateTime? asOf}) {
    final reference = asOf ?? DateTime.now();
    var age = reference.year - dob.year;
    if (reference.month < dob.month ||
        (reference.month == dob.month && reference.day < dob.day)) {
      age--;
    }
    return age < 0 ? 0 : age;
  }

  /// Returns true if [date] is strictly after today's calendar date.
  static bool isFutureDate(DateTime date, {DateTime? asOf}) {
    final reference = asOf ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final candidate = DateTime(date.year, date.month, date.day);
    return candidate.isAfter(today);
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'displayName': displayName,
      'dateOfBirth': DateFormatter.toIsoDateOnly(dateOfBirth),
      'createdAt': createdAt.toUtc().toIso8601String(),
      if (avatarPath != null) 'avatarPath': avatarPath,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final displayName = json['displayName'];
    final dobRaw = json['dateOfBirth'];
    final createdAtRaw = json['createdAt'];
    final avatarRaw = json['avatarPath'];

    if (id is! String ||
        id.isEmpty ||
        displayName is! String ||
        displayName.trim().isEmpty ||
        dobRaw is! String ||
        createdAtRaw is! String) {
      throw const FormatException('Missing or invalid profile fields.');
    }

    return UserProfile(
      id: id,
      displayName: displayName.trim(),
      dateOfBirth: DateFormatter.parseIsoDateOnly(dobRaw),
      createdAt: DateTime.parse(createdAtRaw),
      avatarPath: avatarRaw is String && avatarRaw.isNotEmpty ? avatarRaw : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProfile &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          displayName == other.displayName &&
          dateOfBirth == other.dateOfBirth &&
          createdAt == other.createdAt &&
          avatarPath == other.avatarPath;

  @override
  int get hashCode =>
      Object.hash(id, displayName, dateOfBirth, createdAt, avatarPath);
}
