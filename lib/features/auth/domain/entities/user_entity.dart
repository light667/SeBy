import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String id;
  final String email;
  final String name;
  final String? avatarUrl;
  final bool isSeller;
  final String? bio;

  const UserEntity({
    required this.id,
    required this.email,
    required this.name,
    this.avatarUrl,
    this.isSeller = false,
    this.bio,
  });

  @override
  List<Object?> get props => [id, email, name, avatarUrl, isSeller, bio];
}
