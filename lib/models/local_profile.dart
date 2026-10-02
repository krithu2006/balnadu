import 'avatar_family.dart';

/// Local child identity; portable metadata can follow the parent's account.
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

  AvatarFamily get avatarFamily => AvatarFamily.fromId(avatarId);
  AvatarMode get avatarMode =>
      avatarPhotoPath.isEmpty ? AvatarMode.family : AvatarMode.custom;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'avatarId': avatarFamily.name,
    'avatarMode': avatarMode.name,
    'avatarPhotoPath': avatarPhotoPath,
    'createdAt': createdAt,
  };

  factory LocalProfile.fromJson(Map<String, dynamic> json) => LocalProfile(
    id: json['id'] as String,
    name: (json['name'] as String?) ?? '',
    avatarId: AvatarFamily.fromId(json['avatarId'] as String?).name,
    avatarPhotoPath: (json['avatarPhotoPath'] as String?) ?? '',
    createdAt: (json['createdAt'] as String?) ?? '',
  );
}
