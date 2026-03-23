import 'package:cloud_firestore/cloud_firestore.dart';

class ChallengeModel {
  final String id;
  final String title;
  final String description;
  final int rewardPoints;
  final Timestamp deadline;
  final Timestamp createdAt;
  final String imageUrl;
  final int participantCount;
  final String type; // 'daily' or 'seasonal'
  final Timestamp? startDate; // When challenge becomes active
  final Timestamp?
  endDate; // When challenge ends (optional - continues until deleted)
  final String? winnerId; // User who won the challenge
  final String? winnerUsername; // Username of the winner
  final Timestamp? winnerAnnouncedAt; // When winner was announced
  final String? announcementPostId; // ID of the announcement post
  final bool isDeliberation; // Whether challenge is in deliberation phase
  final String creatorId; // User who created the challenge

  ChallengeModel({
    required this.id,
    required this.title,
    required this.description,
    required this.rewardPoints,
    required this.deadline,
    required this.createdAt,
    required this.creatorId,
    this.imageUrl = '',
    this.participantCount = 0,
    this.type = 'daily',
    this.startDate,
    this.endDate,
    this.winnerId,
    this.winnerUsername,
    this.winnerAnnouncedAt,
    this.announcementPostId,
    this.isDeliberation = false,
  });

  factory ChallengeModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return ChallengeModel(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      rewardPoints: data['rewardPoints'] ?? 0,
      deadline: data['deadline'] ?? Timestamp.now(),
      createdAt: data['createdAt'] ?? Timestamp.now(),
      creatorId: data['creatorId'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      participantCount: data['participantCount'] ?? 0,
      type: data['type'] ?? 'daily',
      startDate: data['startDate'],
      endDate: data['endDate'],
      winnerId: data['winnerId'],
      winnerUsername: data['winnerUsername'],
      winnerAnnouncedAt: data['winnerAnnouncedAt'],
      announcementPostId: data['announcementPostId'],
      isDeliberation: data['isDeliberation'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'rewardPoints': rewardPoints,
      'deadline': deadline,
      'createdAt': createdAt,
      'creatorId': creatorId,
      'imageUrl': imageUrl,
      'participantCount': participantCount,
      'type': type,
      'startDate': startDate,
      'endDate': endDate,
      'winnerId': winnerId,
      'winnerUsername': winnerUsername,
      'winnerAnnouncedAt': winnerAnnouncedAt,
      'announcementPostId': announcementPostId,
      'isDeliberation': isDeliberation,
    };
  }

  bool get isExpired => Timestamp.now().seconds > deadline.seconds;

  bool get isActive {
    final now = Timestamp.now();

    // If no start date, it's active if not expired
    if (startDate == null) {
      return !isExpired;
    }

    // If has start date, check if it's started and not expired
    bool hasStarted = now.seconds >= startDate!.seconds;
    bool hasEnded = endDate != null && now.seconds > endDate!.seconds;

    // For daily challenges, ignore end date - they can only be stopped by moderator deletion
    if (type == 'daily') {
      return hasStarted && !isExpired;
    }

    // For seasonal challenges, respect end date
    return hasStarted && !hasEnded && !isExpired;
  }

  bool get isUpcoming {
    if (startDate == null) return false;
    return Timestamp.now().seconds < startDate!.seconds;
  }

  bool get hasEnded {
    // Daily challenges never end automatically - only by moderator deletion
    if (type == 'daily') {
      return false;
    }

    // Seasonal challenges end when end date is reached
    if (endDate == null) return false;
    return Timestamp.now().seconds > endDate!.seconds;
  }

  bool get isInDeliberation {
    if (winnerId != null) return false; // Winner already selected

    final now = Timestamp.now();

    // Check if challenge period has ended
    bool challengeEnded = false;
    if (type == 'daily') {
      // Daily challenges end at deadline
      challengeEnded = now.seconds > deadline.seconds;
    } else {
      // Seasonal challenges end at end date or deadline
      challengeEnded =
          (endDate != null && now.seconds > endDate!.seconds) ||
          now.seconds > deadline.seconds;
    }

    if (!challengeEnded) return false;

    // Check if within 1-hour deliberation window
    Timestamp endTime = type == 'daily' ? deadline : (endDate ?? deadline);
    Timestamp deliberationEndTime = Timestamp.fromDate(
      endTime.toDate().add(const Duration(hours: 1)),
    );

    return now.seconds <= deliberationEndTime.seconds;
  }

  bool get isLocked {
    final now = Timestamp.now();

    // If winner is selected, challenge is locked
    if (winnerId != null) return true;

    // If not started yet, posts are locked
    if (!isActive) return true;

    // If in deliberation phase, posts are locked
    if (isInDeliberation) return true;

    // If challenge has ended and deliberation period is over, posts are locked
    if (hasEnded) return true;

    return false;
  }

  bool get hasWinner {
    return winnerId != null && winnerId!.isNotEmpty;
  }

  ChallengeModel copyWith({
    String? id,
    String? title,
    String? description,
    int? rewardPoints,
    Timestamp? deadline,
    Timestamp? createdAt,
    String? creatorId,
    String? imageUrl,
    int? participantCount,
    String? type,
    Timestamp? startDate,
    Timestamp? endDate,
    String? winnerId,
    String? winnerUsername,
    Timestamp? winnerAnnouncedAt,
    String? announcementPostId,
    bool? isDeliberation,
  }) {
    return ChallengeModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      rewardPoints: rewardPoints ?? this.rewardPoints,
      deadline: deadline ?? this.deadline,
      createdAt: createdAt ?? this.createdAt,
      creatorId: creatorId ?? this.creatorId,
      imageUrl: imageUrl ?? this.imageUrl,
      participantCount: participantCount ?? this.participantCount,
      type: type ?? this.type,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      winnerId: winnerId ?? this.winnerId,
      winnerUsername: winnerUsername ?? this.winnerUsername,
      winnerAnnouncedAt: winnerAnnouncedAt ?? this.winnerAnnouncedAt,
      announcementPostId: announcementPostId ?? this.announcementPostId,
      isDeliberation: isDeliberation ?? this.isDeliberation,
    );
  }

  static ChallengeModel empty() {
    return ChallengeModel(
      id: '',
      title: '',
      description: '',
      rewardPoints: 0,
      deadline: Timestamp.now(),
      createdAt: Timestamp.now(),
      creatorId: '',
      type: 'daily',
    );
  }
}
