import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.mobileNumber,
    required super.fullName,
    super.email,
    super.profileImageUrl,
    super.isProfileComplete,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      mobileNumber: json['mobileNumber'] as String,
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String?,
      profileImageUrl: json['profileImageUrl'] as String?,
      isProfileComplete: json['isProfileComplete'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'mobileNumber': mobileNumber,
      'fullName': fullName,
      'email': email,
      'profileImageUrl': profileImageUrl,
      'isProfileComplete': isProfileComplete,
    };
  }

  factory UserModel.fromEntity(UserEntity entity) {
    return UserModel(
      id: entity.id,
      mobileNumber: entity.mobileNumber,
      fullName: entity.fullName,
      email: entity.email,
      profileImageUrl: entity.profileImageUrl,
      isProfileComplete: entity.isProfileComplete,
    );
  }
}
