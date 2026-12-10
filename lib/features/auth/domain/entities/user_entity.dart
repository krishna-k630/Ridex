import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  const UserEntity({
    required this.id,
    required this.mobileNumber,
    required this.fullName,
    this.email,
    this.profileImageUrl,
    this.isProfileComplete = false,
  });

  final String id;
  final String mobileNumber;
  final String fullName;
  final String? email;
  final String? profileImageUrl;
  final bool isProfileComplete;

  UserEntity copyWith({
    String? id,
    String? mobileNumber,
    String? fullName,
    String? email,
    String? profileImageUrl,
    bool? isProfileComplete,
  }) {
    return UserEntity(
      id: id ?? this.id,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      isProfileComplete: isProfileComplete ?? this.isProfileComplete,
    );
  }

  @override
  List<Object?> get props => [
        id,
        mobileNumber,
        fullName,
        email,
        profileImageUrl,
        isProfileComplete,
      ];
}
