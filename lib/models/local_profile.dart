/// A child profile stored only on this device.
///
/// This deliberately contains identity metadata only. Reading progress and
/// preferences stay in SharedPreferences too, but are namespaced by [id].
class LocalProfile {
  final String id;
  final String name;
  final String avatarId;
  final String avatarPhotoPath;
  final String createdAt;

  const LocalProfile({
    required this.id,
    required this.name,
    required this.avatarId,
    required this.avatarPhotoPath,
    required this.createdAt,
  });

  LocalProfile copyWith({
    String? name,
    String? avatarId,
    String? avatarPhotoPath,
  }) => LocalProfile(
    id: id,
    name: name ?? this.name,
    avatarId: avatarId ?? this.avatarId,
    avatarPhotoPath: avatarPhotoPath ?? this.avatarPhotoPath,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'avatarId': avatarId,
    'avatarPhotoPath': avatarPhotoPath,
    'createdAt': createdAt,
  };

  factory LocalProfile.fromJson(Map<String, dynamic> json) => LocalProfile(
    id: json['id'] as String,
    name: (json['name'] as String?) ?? '',
    avatarId: (json['avatarId'] as String?) ?? 'lion',
    avatarPhotoPath: (json['avatarPhotoPath'] as String?) ?? '',
    createdAt: (json['createdAt'] as String?) ?? '',
  );
}
