class LevelDefinitions {
  static const List<Map<String, dynamic>> levels = [
    {
      'level': 1,
      'title': 'Reader of the Beginning',
      'description':
          'Level 1 is the entry stage where every user begins their journey. At this level, users are classified as new incarnations who have just entered the StarStream system. Their main objective is to familiarize themselves with the platform by posting ORV-related content, interacting with other users, and trying the Swipe Match game. Because they are still new, their influence is minimal and they do not yet possess any special privileges beyond the standard features available to all users.',
      'pointsRequired': 0,
      'pointsRange': '0 – 199',
      'badge': 'level_1_reader_icon.svg',
      'nextLevelTitle': 'Emerging Narrator',
      'nextLevelPointsRequired': 200,
      'rankName': 'Incarnation',
    },
    {
      'level': 2,
      'title': 'Emerging Narrator',
      'description':
          'At Level 2, users have begun to engage regularly with the platform. Their posts and interactions show that they are actively participating in the StarStream environment. Although they still remain incarnations with limited influence, they are now recognized as developing participants within the community.',
      'pointsRequired': 200,
      'pointsRange': '200 – 599',
      'badge': 'level_2_emerging_icon.svg',
      'nextLevelTitle': 'Developing Storyteller',
      'nextLevelPointsRequired': 600,
      'rankName': 'Incarnation',
    },
    {
      'level': 3,
      'title': 'Developing Storyteller',
      'description':
          'Level 3 indicates that the user has become a consistent participant within the platform. Their posts receive more engagement, and they are likely participating regularly in games and scenario challenges. At this stage, users begin forming stronger connections within the community.',
      'pointsRequired': 600,
      'pointsRange': '600 – 1,499',
      'badge': 'level_3_developing_icon.svg',
      'nextLevelTitle': 'Recognized Incarnation',
      'nextLevelPointsRequired': 1500,
      'rankName': 'Incarnation',
    },
    {
      'level': 4,
      'title': 'Recognized Incarnation',
      'description':
          'Level 4 represents an incarnation who has gained significant recognition through consistent participation and engagement. Their posts are frequently interacted with, and they are likely familiar to many members of the community.',
      'pointsRequired': 1500,
      'pointsRange': '1,500 – 3,999',
      'badge': 'level_4_recognized_icon.svg',
      'nextLevelTitle': 'Story Collector / Fallen Constellation',
      'nextLevelPointsRequired': 4000,
      'rankName': 'Incarnation',
    },
    {
      'level': 5,
      'title': 'Story Collector',
      'description':
          'Level 5 is the highest level an incarnation can reach before ascending into constellation status. At this stage, users are known as Story Collectors, representing individuals who have gathered a large amount of narrative influence within the platform.',
      'pointsRequired': 4000,
      'pointsRange': '4,000 – 9,999',
      'badge': 'level_5_collector_icon.svg',
      'nextLevelTitle': 'Recognized Constellation',
      'nextLevelPointsRequired': 10000,
      'rankName': 'Incarnation',
    },
    {
      'level': 5,
      'title': 'Fallen Constellation',
      'description':
          'This occurs when a user who previously reached Level 6 loses enough points to fall below the Level 6 threshold. While they lose their constellation privileges, they retain the visual mark of their former status and may regain constellation rank once they earn enough points again.',
      'pointsRequired': 4000,
      'pointsRange': '4,000 – 9,999',
      'badge': 'level_5_fallen_icon.svg',
      'nextLevelTitle': 'Recognized Constellation',
      'nextLevelPointsRequired': 10000,
      'rankName': 'Fallen Constellation',
      'isFallen': true,
    },
    {
      'level': 6,
      'title': 'Recognized Constellation',
      'description':
          'Reaching Level 6 marks a major milestone because the user transitions from an Incarnation to a Constellation, becoming a Sponsor within the StarStream ecosystem. This status grants them the ability to influence the progression of other users. When Level 6 users interact with posts, their likes, comments, and saves generate higher point rewards for the content creator. The system also notifies the user that a sponsor has interacted with their story, reinforcing the narrative theme of the platform. Level 6 users also gain the ability to request scenario challenges, though these requests must be approved by moderators and require the constellation to contribute points as a form of sponsorship.',
      'pointsRequired': 10000,
      'pointsRange': '10,000 – 24,999',
      'badge': 'level_6_constellation_icon.svg',
      'nextLevelTitle': 'Star Stream Observer',
      'nextLevelPointsRequired': 25000,
      'rankName': 'Constellation',
    },
    {
      'level': 7,
      'title': 'Star Stream Observer',
      'description':
          'Level 7 users are experienced constellations who have established a strong reputation within the platform. Their presence is widely recognized, and their interactions with other users carry considerable influence. They retain all constellation privileges and may sponsor more complex scenario challenges. The badge for this level represents a constellation watching over multiple stories, symbolizing their role as observers of the StarStream narrative.',
      'pointsRequired': 25000,
      'pointsRange': '25,000 – 59,999',
      'badge': 'level_7_observer_icon.svg',
      'nextLevelTitle': 'Narrative Overseer',
      'nextLevelPointsRequired': 60000,
      'rankName': 'Constellation',
    },
    {
      'level': 8,
      'title': 'Narrative Overseer',
      'description':
          'At Level 8, the user is considered a powerful constellation whose influence extends across many users and stories within the platform. Their participation in events and sponsorship of challenges often attracts significant attention. Their badge design usually depicts multiple stars forming a powerful cluster, representing control over large narrative threads within the StarStream system.',
      'pointsRequired': 60000,
      'pointsRange': '60,000 – 119,999',
      'badge': 'level_8_overseer_icon.svg',
      'nextLevelTitle': 'Story Architect',
      'nextLevelPointsRequired': 120000,
      'rankName': 'Constellation',
    },
    {
      'level': 9,
      'title': 'Story Architect',
      'description':
          'Level 9 users are among the most influential constellations in the system. Their contributions have shaped a large portion of the platform\'s community activity. Their sponsorships and interactions often draw large participation from incarnations. The badge for this level represents a cosmic structure of interconnected stars, symbolizing the user\'s role as an architect of narratives within the StarStream system.',
      'pointsRequired': 120000,
      'pointsRange': '120,000 – 219,999',
      'badge': 'level_9_architect_icon.svg',
      'nextLevelTitle': 'Myth Incarnate',
      'nextLevelPointsRequired': 220000,
      'rankName': 'Constellation',
    },
    {
      'level': 10,
      'title': 'Myth Incarnate',
      'description':
          'Level 10 represents an extremely rare status achieved by only the most active and influential users. These constellations have accumulated vast amounts of points through long-term engagement and participation in all aspects of the platform. Their badge is typically designed to resemble a mythic cosmic formation, reflecting their legendary presence within the StarStream.',
      'pointsRequired': 220000,
      'pointsRange': '220,000 – 499,999',
      'badge': 'level_10_myth_icon.svg',
      'nextLevelTitle': 'The End\'s Fragment',
      'nextLevelPointsRequired': 500000,
      'rankName': 'Constellation',
    },
    {
      'level': 11,
      'title': 'The End\'s Fragment',
      'description':
          'Level 11 is the highest achievable level for ordinary users in the StarStream system. The title "The End\'s Fragment" represents the final stage of narrative influence within the platform. Users who reach this level are considered legendary figures whose presence has shaped the community\'s stories. Their badge is designed to appear cosmic and monumental, symbolizing a fragment of the ultimate narrative conclusion. Despite this immense influence, Level 11 users remain below moderators in authority, as moderators exist outside the standard leveling system and maintain full control over the platform.',
      'pointsRequired': 500000,
      'pointsRange': '500,000+ points',
      'badge': 'level_11_fragment_icon.svg',
      'nextLevelTitle': null,
      'nextLevelPointsRequired': null,
      'rankName': 'Constellation',
    },
  ];

  static const Map<String, int> pointValues = <String, int>{
    'like': 1,
    'comment': 2,
    'save': 3,
    'follow': 5,
    'unfollow': -5,
    'sponsor_like': 2,
    'sponsor_comment': 4,
    'sponsor_save': 6,
    'post_create': 2,
    'challenge_approve': 10,
    'challenge_reject': 5,
    'violation_penalty': -10,
  };

  static const Map<String, int> levelThresholds = <String, int>{
    '1': 0,
    '2': 200,
    '3': 600,
    '4': 1500,
    '5': 4000,
    '6': 10000,
    '7': 25000,
    '8': 60000,
    '9': 120000,
    '10': 220000,
    '11': 500000,
  };

  static const Map<String, String> rankNames = <String, String>{
    '1': 'Incarnation',
    '2': 'Constellation',
  };

  static const List<String> constellationTitles = [
    'Fallen Constellation',
    'Recognized Constellation',
    'Star Stream Observer',
    'Narrative Overseer',
    'Story Architect',
    'Myth Incarnate',
    'The End\'s Fragment',
  ];

  static Map<String, dynamic> getLevelInfo(int level) {
    try {
      var levelData = levels.firstWhere(
        (levelData) => levelData['level'] == level,
      );
      return {
        'level': levelData['level'],
        'title': levelData['title'],
        'description': levelData['description'],
        'pointsRequired': levelData['pointsRequired'],
        'pointsRange': levelData['pointsRange'],
        'badge': levelData['badge'],
        'nextLevelTitle': levelData['nextLevelTitle'],
        'nextLevelPointsRequired': levelData['nextLevelPointsRequired'],
        'rankName': levelData['rankName'],
        'isFallen': levelData['isFallen'] ?? false,
      };
    } catch (e) {
      return {
        'level': 1,
        'title': 'Reader of the Beginning',
        'description':
            'Level 1 is the entry stage where every user begins their journey. At this level, users are classified as new incarnations who have just entered the StarStream system.',
        'pointsRequired': 0,
        'pointsRange': '0 – 199',
        'badge': 'level_1_reader_icon.svg',
        'nextLevelTitle': 'Emerging Narrator',
        'nextLevelPointsRequired': 200,
        'rankName': 'Incarnation',
        'isFallen': false,
      };
    }
  }

  static Map<String, dynamic> getNextLevel(int currentLevel) {
    try {
      int nextLevel = currentLevel + 1;
      if (nextLevel <= levels.length) {
        return levels.firstWhere(
          (levelData) => levelData['level'] == nextLevel,
        );
      }
      return {
        'level': -1,
        'title': 'Max Level Reached',
        'description': 'You have reached the highest level',
        'pointsRequired': 0,
        'pointsRange': 'Max Level',
        'badge': 'max_level_icon.svg',
        'nextLevelTitle': null,
        'nextLevelPointsRequired': null,
        'rankName': 'Constellation',
        'isFallen': false,
      };
    } catch (e) {
      return {
        'level': -1,
        'title': 'Error',
        'description': 'Error getting next level',
        'pointsRequired': 0,
        'pointsRange': 'Error',
        'badge': 'error_icon.svg',
        'nextLevelTitle': null,
        'nextLevelPointsRequired': null,
        'rankName': 'Constellation',
        'isFallen': false,
      };
    }
  }

  static String getRankTitle(int level, {bool isFallen = false}) {
    if (isFallen && level == 6) {
      return 'Fallen Constellation';
    }
    Map<String, dynamic> levelInfo = getLevelInfo(level);
    return levelInfo['rankName'] as String? ?? 'Incarnation';
  }

  static bool isConstellationLevel(int level) {
    return level >= 6 && level <= 11;
  }

  static bool isFallenConstellation(int level, int totalPoints) {
    if (level != 6) return false;
    int? threshold = levelThresholds['6'];
    return threshold != null && totalPoints < threshold;
  }

  static int getLevelThreshold(int level) {
    if (level <= 0) return 0;
    if (level > 11) return levelThresholds['11'] ?? 500000;
    return levelThresholds[level.toString()] ?? 0;
  }

  static int getUserLevel(int totalPoints) {
    if (totalPoints >= 500000) return 11;
    if (totalPoints >= 220000) return 10;
    if (totalPoints >= 120000) return 9;
    if (totalPoints >= 60000) return 8;
    if (totalPoints >= 25000) return 7;
    if (totalPoints >= 10000) return 6;
    if (totalPoints >= 4000) return 5; // Story Collector
    if (totalPoints >= 1500) return 4;
    if (totalPoints >= 600) return 3;
    if (totalPoints >= 200) return 2;
    return 1;
  }

  static Map<String, dynamic> getCurrentLevelInfo(int totalPoints) {
    int currentLevel = getUserLevel(totalPoints);

    // Check if user should be Fallen Constellation
    if (currentLevel == 5 && totalPoints < 10000) {
      return getFallenLevelInfo();
    }

    return getLevelInfo(currentLevel);
  }

  static Map<String, dynamic> getFallenLevelInfo() {
    return levels.firstWhere(
      (levelData) => levelData['level'] == 5 && levelData['isFallen'] == true,
    );
  }

  static bool shouldShowFallenStatus(int currentLevel, int totalPoints) {
    return currentLevel == 6 && totalPoints < 10000;
  }
}
