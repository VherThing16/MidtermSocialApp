import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String username;
  final String email;
  final String bio;
  final String profileImageUrl;
  final String? profileImageBase64;
  final int points;
  final bool isVerifiedCreator;
  final bool isModerator;
  final bool isSubscribed;
  final bool isDeleted;
  final Timestamp? deletedAt;
  final List<String> following;
  final List<String> followers;
  final Timestamp createdAt;

  UserModel({
    required this.uid,
    required this.username,
    required this.email,
    this.bio = '',
    this.profileImageUrl = '',
    this.profileImageBase64,
    this.points = 0,
    this.isVerifiedCreator = false,
    this.isModerator = false,
    this.isSubscribed = false,
    this.isDeleted = false,
    this.deletedAt,
    this.following = const [],
    this.followers = const [],
    required this.createdAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      username: data['username'] ?? '',
      email: data['email'] ?? '',
      bio: data['bio'] ?? '',
      profileImageUrl: data['profileImageUrl'] ?? '',
      profileImageBase64: data['profileImageBase64'],
      points:
          data['totalPoints'] ??
          data['points'] ??
          0, // Read totalPoints first, fallback to points
      isVerifiedCreator: data['isVerifiedCreator'] ?? false,
      isModerator: data['isModerator'] ?? false,
      isSubscribed: data['isSubscribed'] ?? false,
      isDeleted: data['isDeleted'] ?? false,
      deletedAt: data['deletedAt'],
      following: List<String>.from(data['following'] ?? []),
      followers: List<String>.from(data['followers'] ?? []),
      createdAt: data['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'email': email,
      'bio': bio,
      'profileImageUrl': profileImageUrl,
      'profileImageBase64': profileImageBase64,
      'points': points,
      'isVerifiedCreator': isVerifiedCreator,
      'isModerator': isModerator,
      'isSubscribed': isSubscribed,
      'isDeleted': isDeleted,
      'deletedAt': deletedAt,
      'following': following,
      'followers': followers,
      'createdAt': createdAt,
    };
  }

  UserModel copyWith({
    String? username,
    String? bio,
    String? profileImageUrl,
    String? profileImageBase64,
    int? points,
    bool? isVerifiedCreator,
    bool? isModerator,
    bool? isSubscribed,
    List<String>? following,
    List<String>? followers,
  }) {
    return UserModel(
      uid: uid,
      username: username ?? this.username,
      email: email,
      bio: bio ?? this.bio,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      profileImageBase64: profileImageBase64 ?? this.profileImageBase64,
      points: points ?? this.points,
      isVerifiedCreator: isVerifiedCreator ?? this.isVerifiedCreator,
      isModerator: isModerator ?? this.isModerator,
      isSubscribed: isSubscribed ?? this.isSubscribed,
      following: following ?? this.following,
      followers: followers ?? this.followers,
      createdAt: createdAt,
    );
  }
}
