class AppConstants {
  // App Info
  static const String appName = 'StarStream';
  static const String appVersion = '1.0.0';

  // Firebase Collections
  static const String usersCollection = 'users';
  static const String postsCollection = 'posts';
  static const String photosCollection = 'photos';
  static const String videosCollection = 'videos';
  static const String savedPostsCollection = 'saved_posts';
  static const String challengesCollection = 'challenges';
  static const String challengeSubmissionsCollection = 'challenge_submissions';
  static const String chatsCollection = 'chats';
  static const String messagesCollection = 'messages';
  static const String gameScoresCollection = 'game_scores';
  static const String notificationsCollection = 'notifications';

  // Storage Paths
  static const String profileImagesPath = 'profile_images';
  static const String postImagesPath = 'posts';
  static const String postVideosPath = 'videos';
  static const String chatImagesPath = 'chat_images';
  static const String chatVideosPath = 'chat_videos';

  // Points System
  static const int pointsPerPost = 2;
  static const int pointsPerLike = 1;
  static const int pointsPerSave = 1;
  static const int pointsPerChallengeApproved = 10;

  // Game Constants
  static const int pointsPerCorrectMatch = 10;
  static const int pointsPerStreakBonus = 5;
  static const int streakThreshold = 3;
  static const int postsPerGame = 10;
  static const int scorePerLevel = 100;

  // SwipeMatch Categories
  static const List<String> swipeMatchCategories = [
    'Design',
    'Fashion',
    'Photography',
    'Art',
  ];

  // Time Limits
  static const int minCSPerson = 1;
  static const int maxCSHoursWeekday = 8;
  static const int maxCSHoursSaturday = 7;
  static const int minCSSession = 3;

  // Media Types
  static const String imageType = 'image';
  static const String textType = 'text';

  // Challenge Status
  static const String pendingStatus = 'Pending';
  static const String approvedStatus = 'Approved';
  static const String rejectedStatus = 'Rejected';
}

class AppRoutes {
  static const String authWrapper = '/auth-wrapper';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String home = '/home';
  static const String feed = '/feed';
  static const String postDetail = '/post-detail';
  static const String createPost = '/create-post';
  static const String saved = '/saved';
  static const String challengeList = '/challenge-list';
  static const String challengeDetail = '/challenge-detail';
  static const String chatList = '/chat-list';
  static const String chat = '/chat';
  static const String profile = '/profile';
  static const String moderatorPanel = '/moderator-panel';
}
