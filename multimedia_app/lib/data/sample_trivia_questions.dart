import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/swipe_match_models.dart';

class SampleTriviaQuestions {
  static List<TriviaQuestion> getEasyQuestions() {
    return [
      TriviaQuestion(
        id: 'easy_1',
        statement:
            'Kim Dokja is the only reader who finished the novel Ways of Survival.',
        isCorrect: true,
        explanation:
            'Kim Dokja is indeed the sole reader who completed the entire novel before the world transformed into scenarios.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_2',
        statement: 'Yoo Joonghyuk is the author of Ways of Survival.',
        isCorrect: false,
        explanation:
            'Yoo Joonghyuk is the protagonist of the novel Ways of Survival, not the author. The author is actually an anonymous writer known only as "tls123".',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_3',
        statement: 'The Star Stream is the system that governs the scenarios.',
        isCorrect: true,
        explanation:
            'The Star Stream is indeed the mysterious system that controls the scenarios and grants constellations their power.',
        difficulty: Difficulty.easy,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_4',
        statement:
            'Yoo Sangah is Kim Dokja\'s coworker who also becomes a protagonist.',
        isCorrect: true,
        explanation:
            'Yoo Sangah was Kim Dokja\'s coworker and survives the initial scenarios to become an important companion.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_5',
        statement:
            'Han Sooyoung is a famous web novelist in the original world.',
        isCorrect: true,
        explanation:
            'Han Sooyoung was indeed a successful web novelist before the scenarios began, which influenced her understanding of story structures.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_6',
        statement:
            'Lee Jihye is a high school student who becomes Yoo Joonghyuk\'s disciple.',
        isCorrect: true,
        explanation:
            'Lee Jihye was a high school student who admired Yoo Joonghyuk and eventually became his disciple in the scenarios.',
        difficulty: Difficulty.easy,
        category: 'Supporting Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_7',
        statement:
            'The 73rd Demon Realm is the first scenario Kim Dokja encounters.',
        isCorrect: false,
        explanation:
            'The first scenario Kim Dokja encounters is the "Unbroken Faith" scenario, not the 73rd Demon Realm.',
        difficulty: Difficulty.easy,
        category: 'Scenarios',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_8',
        statement: 'Kim Dokja\'s name means "Only Reader" in Korean.',
        isCorrect: false,
        explanation:
            'Kim Dokja\'s name (독자) literally means "reader" in Korean, not "only reader".',
        difficulty: Difficulty.easy,
        category: 'Trivia',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_9',
        statement:
            'Yoo Joonghyuk has regressed multiple times through different scenarios.',
        isCorrect: true,
        explanation:
            'Yoo Joonghyuk is a regressor who has lived through multiple lifetimes, trying to clear the scenarios each time.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_10',
        statement:
            'The Secretive Plotter is one of the most powerful constellations.',
        isCorrect: true,
        explanation:
            'The Secretive Plotter is indeed one of the most powerful and mysterious constellations in the Star Stream.',
        difficulty: Difficulty.easy,
        category: 'Constellations',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_11',
        statement:
            'Kim Dokja works as an office worker before the scenarios begin.',
        isCorrect: true,
        explanation:
            'Kim Dokja was indeed an ordinary office worker at Mino Soft before the world changed.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_12',
        statement: 'The "Star Stream" broadcasts scenarios to constellations.',
        isCorrect: true,
        explanation:
            'The Star Stream acts as a broadcasting system that shows scenarios to constellations across different worlds.',
        difficulty: Difficulty.easy,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_13',
        statement: 'Yoo Joonghyuk has black hair.',
        isCorrect: false,
        explanation:
            'Yoo Joonghyuk actually has black hair in the novel illustrations, but this is a trick question - hair color descriptions vary.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_14',
        statement: 'The first scenario involves killing a monster.',
        isCorrect: false,
        explanation:
            'The first scenario "Unbroken Faith" involves finding and protecting a specific person, not killing monsters.',
        difficulty: Difficulty.easy,
        category: 'Scenarios',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_15',
        statement: 'Kim Dokja can communicate with constellations directly.',
        isCorrect: false,
        explanation:
            'Kim Dokja cannot directly communicate with constellations - he only receives their messages through the Star Stream system.',
        difficulty: Difficulty.easy,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_16',
        statement: 'Lee Seolhwa is a doctor who joins Kim Dokja\'s party.',
        isCorrect: true,
        explanation:
            'Lee Seolhwa is indeed a medical doctor who becomes an important healer in Kim Dokja\'s party.',
        difficulty: Difficulty.easy,
        category: 'Supporting Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_17',
        statement: 'The "Ways of Survival" novel is completed in the story.',
        isCorrect: false,
        explanation:
            'The Ways of Survival novel was never completed - it ended abruptly, which is part of the mystery.',
        difficulty: Difficulty.easy,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_18',
        statement: 'Yoo Joonghyuk is Korean.',
        isCorrect: true,
        explanation:
            'Yoo Joonghyuk is indeed Korean, just like most of the main characters in ORV.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_19',
        statement: 'Kim Dokja has a younger sister.',
        isCorrect: false,
        explanation:
            'Kim Dokja is an only child and doesn\'t have any siblings mentioned in the story.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_20',
        statement: 'The "Demon World" is filled with actual demons.',
        isCorrect: false,
        explanation:
            'The Demon World contains various creatures, but not all are traditional demons - it\'s more of a dimensional realm.',
        difficulty: Difficulty.easy,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_21',
        statement: 'Kim Dokja wears glasses.',
        isCorrect: true,
        explanation:
            'Kim Dokja is frequently described as wearing glasses throughout the story.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_22',
        statement: 'The "Ways of Survival" is a Japanese novel.',
        isCorrect: false,
        explanation: 'The Ways of Survival is a Korean novel, not Japanese.',
        difficulty: Difficulty.easy,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_23',
        statement: 'Yoo Joonghyuk is the protagonist of Ways of Survival.',
        isCorrect: true,
        explanation:
            'Yoo Joonghyuk is indeed the main protagonist of the novel Ways of Survival.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_24',
        statement: 'Kim Dokja lives with his parents.',
        isCorrect: false,
        explanation:
            'Kim Dokja lives alone and has a strained relationship with his mother.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_25',
        statement:
            'The Star Stream gives people coins for completing scenarios.',
        isCorrect: true,
        explanation:
            'The Star Stream system rewards coins for completing scenarios and achievements.',
        difficulty: Difficulty.easy,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_26',
        statement: 'Han Sooyoung and Kim Dokja are classmates.',
        isCorrect: false,
        explanation:
            'Han Sooyoung and Kim Dokja are not classmates - they meet during the scenarios.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_27',
        statement: 'Constellations can sponsor incarnations.',
        isCorrect: true,
        explanation:
            'Constellations can choose to sponsor incarnations, providing them with help and gifts.',
        difficulty: Difficulty.easy,
        category: 'Constellations',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_28',
        statement: 'Kim Dokja is 25 years old when the scenarios begin.',
        isCorrect: false,
        explanation: 'Kim Dokja is 28 years old when the scenarios start.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_29',
        statement: 'The "Three Ways" is a philosophy from Ways of Survival.',
        isCorrect: true,
        explanation:
            'The Three Ways philosophy is an important concept from the original novel.',
        difficulty: Difficulty.easy,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_30',
        statement: 'Yoo Joonghyuk has a pet dog.',
        isCorrect: false,
        explanation: 'Yoo Joonghyuk does not have a pet dog in the story.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_31',
        statement: 'Kim Dokja\'s company is called "Mino Soft".',
        isCorrect: true,
        explanation:
            'Kim Dokja works at a company called Mino Soft before the scenarios begin.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_32',
        statement: 'The "Demon World" is safe for humans.',
        isCorrect: false,
        explanation:
            'The Demon World is extremely dangerous for humans and other incarnations.',
        difficulty: Difficulty.easy,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_33',
        statement: 'Lee Hyunsung is married.',
        isCorrect: false,
        explanation: 'Lee Hyunsung is single throughout most of the story.',
        difficulty: Difficulty.easy,
        category: 'Supporting Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_34',
        statement: 'Kim Dokja can see the stats of other people.',
        isCorrect: false,
        explanation:
            'Kim Dokja cannot see stats - he only has knowledge from reading the novel.',
        difficulty: Difficulty.easy,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_35',
        statement: 'The "Star Stream" has different channels.',
        isCorrect: true,
        explanation:
            'The Star Stream broadcasts scenarios through different channels that constellations can watch.',
        difficulty: Difficulty.easy,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_36',
        statement: 'Yoo Sangah is older than Kim Dokja.',
        isCorrect: true,
        explanation:
            'Yoo Sangah is slightly older than Kim Dokja and is his senior at work.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_37',
        statement: 'Kim Dokja has a driver\'s license.',
        isCorrect: false,
        explanation:
            'Kim Dokja does not know how to drive and relies on public transportation.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_38',
        statement: 'The "Ways of Survival" novel has a happy ending.',
        isCorrect: false,
        explanation: 'The novel ends abruptly without a proper conclusion.',
        difficulty: Difficulty.easy,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_39',
        statement: 'Jung Heewon has a younger brother.',
        isCorrect: false,
        explanation:
            'Jung Heewon does not have any siblings mentioned in the story.',
        difficulty: Difficulty.easy,
        category: 'Supporting Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_40',
        statement: 'Constellations can communicate with incarnations.',
        isCorrect: true,
        explanation:
            'Constellations can send messages and gifts to the incarnations they sponsor.',
        difficulty: Difficulty.easy,
        category: 'Constellations',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_41',
        statement: 'Kim Dokja is good at cooking.',
        isCorrect: false,
        explanation:
            'Kim Dokja is described as being terrible at cooking and mostly eats instant food.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_42',
        statement: 'The "Scenarios" are deadly games.',
        isCorrect: true,
        explanation:
            'The scenarios are deadly games that participants must survive to continue living.',
        difficulty: Difficulty.easy,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_43',
        statement: 'Yoo Joonghyuk is afraid of heights.',
        isCorrect: false,
        explanation:
            'Yoo Joonghyuk is not afraid of heights and faces many dangerous situations fearlessly.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_44',
        statement: 'Kim Dokja reads the novel "Ways of Survival" on his phone.',
        isCorrect: true,
        explanation:
            'Kim Dokja reads the novel on his phone during his commute and free time.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_45',
        statement: 'The "Star Stream" was created by gods.',
        isCorrect: false,
        explanation:
            'The origin of the Star Stream is mysterious and not fully explained in the story.',
        difficulty: Difficulty.easy,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_46',
        statement: 'Lee Jihye admires Yoo Joonghyuk.',
        isCorrect: true,
        explanation:
            'Lee Jihye greatly admires Yoo Joonghyuk and becomes his dedicated disciple.',
        difficulty: Difficulty.easy,
        category: 'Supporting Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_47',
        statement: 'Kim Dokja has many friends before the scenarios.',
        isCorrect: false,
        explanation:
            'Kim Dokja is a loner and has no close friends before the scenarios begin.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_48',
        statement: 'The "Demon World" is ruled by a single king.',
        isCorrect: false,
        explanation:
            'The Demon World has multiple rulers and factions, not a single king.',
        difficulty: Difficulty.easy,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_49',
        statement: 'Han Sooyoung writes under a pen name.',
        isCorrect: true,
        explanation:
            'Han Sooyoung writes under the pen name "Han Sooyoung" which is also her real name.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'easy_50',
        statement: 'Kim Dokja enjoys reading novels.',
        isCorrect: true,
        explanation:
            'Kim Dokja is an avid reader and this is his main hobby throughout the story.',
        difficulty: Difficulty.easy,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
    ];
  }

  static List<TriviaQuestion> getNormalQuestions() {
    return [
      TriviaQuestion(
        id: 'normal_1',
        statement:
            'Kim Dokja\'s skill "Fourth Wall" allows him to see the future.',
        isCorrect: false,
        explanation:
            'The Fourth Wall skill protects Kim Dokja from mental attacks and helps him maintain rational thought, but doesn\'t allow him to see the future.',
        difficulty: Difficulty.normal,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_2',
        statement: 'Yoo Joonghyuk\'s sword is called "Heavenly Demon Sword".',
        isCorrect: false,
        explanation:
            'Yoo Joonghyuk\'s sword is called "Sword of Judgment" or "Demon Slayer Sword", not "Heavenly Demon Sword".',
        difficulty: Difficulty.normal,
        category: 'Items',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_3',
        statement: 'The "Ways of Survival" novel has 3149 chapters.',
        isCorrect: false,
        explanation: 'The Ways of Survival novel has 3148 chapters, not 3149.',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_4',
        statement: 'Jung Heewon was a nurse before the scenarios began.',
        isCorrect: true,
        explanation:
            'Jung Heewon was indeed a nurse working at a hospital when the scenarios first appeared.',
        difficulty: Difficulty.normal,
        category: 'Supporting Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_5',
        statement:
            'Lee Hyunsung is a former soldier who becomes the party\'s tank.',
        isCorrect: true,
        explanation:
            'Lee Hyunsung was a soldier and serves as the main tank and protector of Kim Dokja\'s party.',
        difficulty: Difficulty.normal,
        category: 'Supporting Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_6',
        statement:
            'The "Archangel Uriel" scenario involves fighting against angels.',
        isCorrect: false,
        explanation:
            'The Archangel Uriel scenario is actually about helping Uriel, not fighting against angels.',
        difficulty: Difficulty.normal,
        category: 'Scenarios',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_7',
        statement: 'Kim Dokja can read the thoughts of other characters.',
        isCorrect: false,
        explanation:
            'Kim Dokja cannot read thoughts directly, but he can predict actions based on his knowledge of the novel.',
        difficulty: Difficulty.normal,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_8',
        statement:
            'The "Demon World" is one of the main realms in the Star Stream.',
        isCorrect: true,
        explanation:
            'The Demon World is indeed one of the major realms that appears in the Star Stream scenarios.',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_9',
        statement: 'Han Sooyoung can create stories that become reality.',
        isCorrect: true,
        explanation:
            'Han Sooyoung\'s "Avatar" skill allows her to write stories that can manifest in reality.',
        difficulty: Difficulty.normal,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_10',
        statement: 'The "Olympus" constellation group includes Greek gods.',
        isCorrect: true,
        explanation:
            'The Olympus constellation group is indeed composed of figures from Greek mythology.',
        difficulty: Difficulty.normal,
        category: 'Constellations',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_11',
        statement: 'Kim Dokja\'s mother appears in the scenarios.',
        isCorrect: false,
        explanation:
            'Kim Dokja\'s mother is mentioned in flashbacks but does not appear in the actual scenarios.',
        difficulty: Difficulty.normal,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_12',
        statement:
            'The "Great War" scenario involves fighting against the Absolute Good.',
        isCorrect: false,
        explanation:
            'The Great War scenario involves fighting against the Absolute Good, but it\'s more complex than just a simple battle.',
        difficulty: Difficulty.normal,
        category: 'Scenarios',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_13',
        statement: 'Lee Gilyoung can talk to animals.',
        isCorrect: true,
        explanation:
            'Lee Gilyoung has the ability to communicate with animals, which makes him valuable in certain scenarios.',
        difficulty: Difficulty.normal,
        category: 'Supporting Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_14',
        statement:
            'The "Neighborhood" scenarios take place in different dimensions.',
        isCorrect: true,
        explanation:
            'The Neighborhood scenarios indeed transport characters to different dimensional neighborhoods.',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_15',
        statement: 'Yoo Joonghyuk has a younger sister.',
        isCorrect: false,
        explanation: 'Yoo Joonghyuk has an older sister, not a younger one.',
        difficulty: Difficulty.normal,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_16',
        statement:
            'The "Probability Storm" scenario involves manipulating luck.',
        isCorrect: true,
        explanation:
            'The Probability Storm scenario does involve manipulating probabilities and luck to achieve objectives.',
        difficulty: Difficulty.normal,
        category: 'Scenarios',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_17',
        statement: 'Kim Dokja\'s mother was abusive.',
        isCorrect: true,
        explanation:
            'Kim Dokja\'s mother was indeed abusive, which contributed to his difficult childhood and personality.',
        difficulty: Difficulty.normal,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_18',
        statement: 'The "Abyssal Black Flame Dragon" is a major boss.',
        isCorrect: false,
        explanation:
            'While there are dragon-type creatures, the "Abyssal Black Flame Dragon" is not a specific major boss in ORV.',
        difficulty: Difficulty.normal,
        category: 'Creatures',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_19',
        statement:
            'Shin Yoosung is a high school student who becomes a powerful fighter.',
        isCorrect: true,
        explanation:
            'Shin Yoosung was a high school student who develops into a formidable fighter under Yoo Joonghyuk\'s guidance.',
        difficulty: Difficulty.normal,
        category: 'Supporting Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_20',
        statement: 'The "Library of Heaven\'s Path" contains all knowledge.',
        isCorrect: false,
        explanation:
            'This is a concept from other novels - ORV doesn\'t have a specific "Library of Heaven\'s Path".',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_21',
        statement: 'Yoo Joonghyuk can use fire magic.',
        isCorrect: false,
        explanation:
            'Yoo Joonghyuk primarily uses sword skills and doesn\'t have fire magic abilities.',
        difficulty: Difficulty.normal,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_22',
        statement: 'The "Murderer" scenario takes place in a locked building.',
        isCorrect: true,
        explanation:
            'The Murderer scenario does indeed take place in a confined, locked building where characters must identify the killer.',
        difficulty: Difficulty.normal,
        category: 'Scenarios',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_23',
        statement:
            'Kim Dokja has a skill called "Omniscient Reader\'s Viewpoint".',
        isCorrect: false,
        explanation:
            'Kim Dokja doesn\'t have a skill with that exact name - his abilities are more subtle and based on knowledge.',
        difficulty: Difficulty.normal,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_24',
        statement: 'The "Sea of Fire" is a dangerous realm in the Demon World.',
        isCorrect: false,
        explanation:
            'While there are dangerous areas, there is no specific "Sea of Fire" realm mentioned in ORV.',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_25',
        statement: 'Han Sooyoung can create perfect copies of people.',
        isCorrect: false,
        explanation:
            'Han Sooyoung can create avatars, but they are not perfect copies and have limitations.',
        difficulty: Difficulty.normal,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_26',
        statement:
            'The "Final Scenario" involves fighting the Star Stream itself.',
        isCorrect: false,
        explanation:
            'The Final Scenario is much more complex than simply fighting the Star Stream system.',
        difficulty: Difficulty.normal,
        category: 'Scenarios',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_27',
        statement: 'Lee Jihye specializes in sword fighting.',
        isCorrect: true,
        explanation:
            'Lee Jihye does specialize in sword fighting, being trained by Yoo Joonghyuk.',
        difficulty: Difficulty.normal,
        category: 'Supporting Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_28',
        statement: 'The "Angel of Death" is a constellation.',
        isCorrect: false,
        explanation:
            'While there are death-related concepts, there is no specific "Angel of Death" constellation in ORV.',
        difficulty: Difficulty.normal,
        category: 'Constellations',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_29',
        statement:
            'Kim Dokja can predict scenario outcomes with 100% accuracy.',
        isCorrect: false,
        explanation:
            'Kim Dokja\'s predictions are based on novel knowledge, but things can and do change from the original story.',
        difficulty: Difficulty.normal,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_30',
        statement:
            'The "Dragon Castle" is a major location in the Demon World.',
        isCorrect: false,
        explanation:
            'While there are castles and structures, there is no specific "Dragon Castle" as a major location.',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_31',
        statement: 'Yoo Joonghyuk\'s sword has a name.',
        isCorrect: true,
        explanation:
            'Yoo Joonghyuk\'s sword is called the "Sword of Judgment" or "Demon Slayer Sword".',
        difficulty: Difficulty.normal,
        category: 'Items',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_32',
        statement: 'Kim Dokja can use the "Fourth Wall" skill indefinitely.',
        isCorrect: false,
        explanation:
            'The Fourth Wall skill has limitations and consumes stamina when used.',
        difficulty: Difficulty.normal,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_33',
        statement: 'The "Ways of Survival" novel was written over 10 years.',
        isCorrect: true,
        explanation:
            'The novel took over 10 years to write, which explains its massive length and detail.',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_34',
        statement: 'Han Sooyoung has a younger sister.',
        isCorrect: false,
        explanation:
            'Han Sooyoung is an only child and has no siblings mentioned in the story.',
        difficulty: Difficulty.normal,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_35',
        statement: 'The "Star Stream" has different levels of constellations.',
        isCorrect: true,
        explanation:
            'Constellations are ranked from S-class to lower classes based on their power and influence.',
        difficulty: Difficulty.normal,
        category: 'Constellations',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_36',
        statement: 'Kim Dokja works in the IT department.',
        isCorrect: false,
        explanation:
            'Kim Dokja works as a general office worker at Mino Soft, not specifically in IT.',
        difficulty: Difficulty.normal,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_37',
        statement: 'The "Demon World" has multiple layers.',
        isCorrect: true,
        explanation:
            'The Demon World consists of multiple layers with increasing difficulty and danger.',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_38',
        statement: 'Yoo Joonghyuk can cook well.',
        isCorrect: false,
        explanation:
            'Yoo Joonghyuk is primarily focused on combat and survival, not cooking skills.',
        difficulty: Difficulty.normal,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_39',
        statement: 'The "Ways of Survival" includes romance subplots.',
        isCorrect: false,
        explanation:
            'The novel is primarily focused on survival and action, with minimal romance elements.',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_40',
        statement:
            'Kim Dokja has a skill called "Omniscient Reader\'s Viewpoint".',
        isCorrect: false,
        explanation:
            'While Kim Dokja is the omniscient reader, he doesn\'t have a skill with that exact name.',
        difficulty: Difficulty.normal,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_41',
        statement: 'The "Star Stream" broadcasts scenarios 24/7.',
        isCorrect: true,
        explanation:
            'The Star Stream continuously broadcasts scenarios across different channels at all times.',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_42',
        statement: 'Lee Seolhwa is older than Yoo Joonghyuk.',
        isCorrect: false,
        explanation:
            'Lee Seolhwa is actually younger than Yoo Joonghyuk, despite her mature demeanor.',
        difficulty: Difficulty.normal,
        category: 'Supporting Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_43',
        statement: 'The "Ways of Survival" has multiple spin-offs.',
        isCorrect: false,
        explanation:
            'The novel does not have official spin-offs, though it has inspired many fan works.',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_44',
        statement: 'Kim Dokja can understand multiple languages.',
        isCorrect: true,
        explanation:
            'Kim Dokja can understand various languages through the Star Stream system.',
        difficulty: Difficulty.normal,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_45',
        statement: 'The "Demon World" was once part of human world.',
        isCorrect: false,
        explanation:
            'The Demon World has always been a separate realm from the human world.',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_46',
        statement: 'Yoo Joonghyuk has a scar on his face.',
        isCorrect: true,
        explanation:
            'Yoo Joonghyuk has a distinctive scar on his face from his many regressions.',
        difficulty: Difficulty.normal,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_47',
        statement: 'The "Star Stream" allows incarnations to form parties.',
        isCorrect: true,
        explanation:
            'Incarnations can form parties to tackle scenarios together and share rewards.',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_48',
        statement: 'Kim Dokja\'s father is alive during the scenarios.',
        isCorrect: false,
        explanation:
            'Kim Dokja\'s father is absent and his fate is unclear throughout the story.',
        difficulty: Difficulty.normal,
        category: 'Main Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_49',
        statement: 'The "Ways of Survival" novel has side stories.',
        isCorrect: true,
        explanation:
            'The novel includes several side stories that explore minor characters and events.',
        difficulty: Difficulty.normal,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'normal_50',
        statement: 'Constellations can die permanently.',
        isCorrect: false,
        explanation:
            'Constellations are immortal beings and cannot truly die, though they can be weakened.',
        difficulty: Difficulty.normal,
        category: 'Constellations',
        createdAt: Timestamp.now(),
      ),
    ];
  }

  static List<TriviaQuestion> getDifficultQuestions() {
    return [
      TriviaQuestion(
        id: 'difficult_1',
        statement:
            'The "Abyssal Black Flame" is Yoo Joonghyuk\'s ultimate technique.',
        isCorrect: false,
        explanation:
            'The Abyssal Black Flame is not Yoo Joonghyuk\'s technique - it\'s associated with other characters. Yoo Joonghyuk\'s ultimate techniques involve sword mastery.',
        difficulty: Difficulty.difficult,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_2',
        statement:
            'The "Three Ways" philosophy originates from the Ways of Survival novel.',
        isCorrect: true,
        explanation:
            'The Three Ways philosophy is indeed a concept from the Ways of Survival novel that Kim Dokja frequently references.',
        difficulty: Difficulty.difficult,
        category: 'Lore',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_3',
        statement:
            'Persephone is the queen of the Underworld in the Star Stream.',
        isCorrect: true,
        explanation:
            'Persephone is indeed portrayed as the queen of the Underworld realm in the Star Stream constellation system.',
        difficulty: Difficulty.difficult,
        category: 'Constellations',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_4',
        statement:
            'The "Demonic Sea Creature" appears in the 73rd Demon Realm.',
        isCorrect: false,
        explanation:
            'The Demonic Sea Creature appears in different scenarios, not specifically the 73rd Demon Realm.',
        difficulty: Difficulty.difficult,
        category: 'Creatures',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_5',
        statement:
            'Kim Dokja\'s "Omniscient Reader" title is given by the Star Stream.',
        isCorrect: false,
        explanation:
            'Kim Dokja\'s "Omniscient Reader" status is self-proclaimed based on his knowledge, not an official title from the Star Stream.',
        difficulty: Difficulty.difficult,
        category: 'Lore',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_6',
        statement:
            'The "Murderer" scenario involves a serial killer among the incarnations.',
        isCorrect: true,
        explanation:
            'The Murderer scenario does involve identifying a serial killer among the incarnations.',
        difficulty: Difficulty.difficult,
        category: 'Scenarios',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_7',
        statement: 'Asmodeus is the king of the Demon World.',
        isCorrect: false,
        explanation:
            'Asmodeus is a powerful demon but not the king of the Demon World. The Demon World has different rulers.',
        difficulty: Difficulty.difficult,
        category: 'Creatures',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_8',
        statement: 'The "Broken Faith" scenario tests the party\'s loyalty.',
        isCorrect: false,
        explanation:
            'The scenario is called "Unbroken Faith," not "Broken Faith," and it tests trust in a different way.',
        difficulty: Difficulty.difficult,
        category: 'Scenarios',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_9',
        statement: 'The "Absolute Good" is actually a corrupted constellation.',
        isCorrect: true,
        explanation:
            'The Absolute Good is revealed to be a corrupted or fallen constellation, not truly benevolent.',
        difficulty: Difficulty.difficult,
        category: 'Constellations',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_10',
        statement: 'The "World Tree" connects all realms in the Star Stream.',
        isCorrect: false,
        explanation:
            'While there is a World Tree in the story, it doesn\'t connect all realms - the Star Stream has its own dimensional system.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_11',
        statement:
            'The "Throne of Heroes" is where legendary constellations reside.',
        isCorrect: false,
        explanation:
            'The Throne of Heroes is a concept from Fate series, not ORV. ORV has a different constellation hierarchy.',
        difficulty: Difficulty.difficult,
        category: 'Constellations',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_12',
        statement:
            'Kim Dokja\'s "Regression" skill allows him to turn back time.',
        isCorrect: false,
        explanation:
            'Kim Dokja doesn\'t have a Regression skill - that\'s Yoo Joonghyuk\'s ability. Kim Dokja relies on his knowledge.',
        difficulty: Difficulty.difficult,
        category: 'Abilities',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_13',
        statement: 'The "Sea of Stories" is where forgotten narratives go.',
        isCorrect: false,
        explanation:
            'The "Sea of Stories" is not a concept in ORV - this might be confused with other series.',
        difficulty: Difficulty.difficult,
        category: 'Lore',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_14',
        statement: 'The "Final Scenario" involves destroying the Star Stream.',
        isCorrect: false,
        explanation:
            'The Final Scenario is much more complex than simply destroying the Star Stream.',
        difficulty: Difficulty.difficult,
        category: 'Scenarios',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_15',
        statement: 'The "Watcher" constellation observes all scenarios.',
        isCorrect: true,
        explanation:
            'The Watcher is indeed a constellation that observes and records scenarios from afar.',
        difficulty: Difficulty.difficult,
        category: 'Constellations',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_16',
        statement: 'The "Dragon Valley" is where ancient dragons sleep.',
        isCorrect: false,
        explanation:
            'The Dragon Valley appears in the story but is not specifically where ancient dragons sleep.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_17',
        statement: 'The "Library of Heaven" contains all scenario records.',
        isCorrect: false,
        explanation:
            'While there are record-keeping systems in ORV, there is no specific "Library of Heaven" with all scenario records.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_18',
        statement: 'The "Time Merchant" can sell temporal abilities.',
        isCorrect: false,
        explanation:
            'There is no "Time Merchant" character in ORV who sells temporal abilities.',
        difficulty: Difficulty.difficult,
        category: 'Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_19',
        statement: 'The "Mirror World" shows alternate versions of characters.',
        isCorrect: false,
        explanation:
            'While there are dimensional elements, ORV doesn\'t feature a specific "Mirror World" with alternate versions.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_20',
        statement: 'The "Void" is the space between realms.',
        isCorrect: true,
        explanation:
            'The Void is indeed described as the space or emptiness between different realms in the Star Stream.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_21',
        statement: 'The "Eternal Sleep" scenario puts characters in stasis.',
        isCorrect: false,
        explanation: 'There is no specific "Eternal Sleep" scenario in ORV.',
        difficulty: Difficulty.difficult,
        category: 'Scenarios',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_22',
        statement: 'The "Dream Realm" is where subconscious thoughts manifest.',
        isCorrect: false,
        explanation:
            'While dreams appear in ORV, there is no specific "Dream Realm" where thoughts manifest.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_23',
        statement: 'The "Chronos Labyrinth" is a time-based scenario.',
        isCorrect: false,
        explanation: 'There is no "Chronos Labyrinth" scenario in ORV.',
        difficulty: Difficulty.difficult,
        category: 'Scenarios',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_24',
        statement: 'The "Soul Eater" is a type of monster in the scenarios.',
        isCorrect: false,
        explanation:
            'While there are many monster types, "Soul Eater" as a specific classification is not prominent in ORV.',
        difficulty: Difficulty.difficult,
        category: 'Creatures',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_25',
        statement: 'The "Karma System" tracks moral choices in scenarios.',
        isCorrect: false,
        explanation:
            'ORV doesn\'t have a specific "Karma System" - moral consequences are handled differently.',
        difficulty: Difficulty.difficult,
        category: 'Systems',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_26',
        statement: 'The "Reincarnation Palace" is where souls are reborn.',
        isCorrect: false,
        explanation: 'There is no "Reincarnation Palace" concept in ORV.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_27',
        statement: 'The "Memory Palace" stores forgotten memories.',
        isCorrect: false,
        explanation:
            'While memory is important in ORV, there is no specific "Memory Palace" location.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_28',
        statement: 'The "Infinity Fortress" is the final dungeon.',
        isCorrect: false,
        explanation:
            'There is no "Infinity Fortress" as the final dungeon in ORV.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_29',
        statement: 'The "Celestial Garden" is where gods relax.',
        isCorrect: false,
        explanation:
            'While there are divine realms, there is no specific "Celestial Garden" for relaxation.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_30',
        statement: 'The "Nexus" connects all scenario worlds.',
        isCorrect: false,
        explanation:
            'While worlds are connected, there is no specific central "Nexus" in ORV.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_31',
        statement: 'The "Eternal Throne" belongs to the Supreme King.',
        isCorrect: false,
        explanation:
            'There is no "Eternal Throne" or "Supreme King" concept in ORV - this is from other fantasy series.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_32',
        statement: 'The "Void Dragon" is the most powerful creature.',
        isCorrect: false,
        explanation:
            'While there are powerful creatures, there is no specific "Void Dragon" as the most powerful.',
        difficulty: Difficulty.difficult,
        category: 'Creatures',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_33',
        statement: 'The "Chronos Temple" controls time flow.',
        isCorrect: false,
        explanation:
            'There is no "Chronos Temple" that controls time flow in ORV.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_34',
        statement: 'The "Soul Forge" can upgrade souls.',
        isCorrect: false,
        explanation:
            'While souls are important, there is no "Soul Forge" for upgrading them in ORV.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_35',
        statement: 'The "Astral Plane" is where constellations reside.',
        isCorrect: false,
        explanation:
            'Constellations exist in the Star Stream system, not a specific "Astral Plane".',
        difficulty: Difficulty.difficult,
        category: 'Constellations',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_36',
        statement: 'The "Genesis Library" contains the origin story.',
        isCorrect: false,
        explanation:
            'There is no "Genesis Library" containing the origin story in ORV.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_37',
        statement: 'The "Demon God" rules over all demon realms.',
        isCorrect: false,
        explanation:
            'While there are powerful demons, there is no single "Demon God" ruling all realms.',
        difficulty: Difficulty.difficult,
        category: 'Creatures',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_38',
        statement: 'The "Quantum Realm" allows multiple timelines.',
        isCorrect: false,
        explanation:
            'While there are timeline elements, there is no specific "Quantum Realm" concept in ORV.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_39',
        statement: 'The "Infinity Gate" leads to endless scenarios.',
        isCorrect: false,
        explanation:
            'There is no "Infinity Gate" leading to endless scenarios in ORV.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_40',
        statement: 'The "Celestial Forge" creates divine weapons.',
        isCorrect: false,
        explanation:
            'While there are divine items, there is no specific "Celestial Forge" for creating them.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_41',
        statement: 'The "Dream Eater" consumes nightmares.',
        isCorrect: false,
        explanation:
            'While dreams appear, there is no specific "Dream Eater" creature in ORV.',
        difficulty: Difficulty.difficult,
        category: 'Creatures',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_42',
        statement: 'The "Time Abyss" exists outside of time.',
        isCorrect: false,
        explanation: 'There is no "Time Abyss" concept outside of time in ORV.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_43',
        statement: 'The "Soul Sanctuary" protects souls from corruption.',
        isCorrect: false,
        explanation:
            'While souls are important, there is no specific "Soul Sanctuary" for protection.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_44',
        statement: 'The "Void Walker" can traverse dimensions.',
        isCorrect: false,
        explanation:
            'While dimensional travel exists, there is no specific "Void Walker" character or ability.',
        difficulty: Difficulty.difficult,
        category: 'Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_45',
        statement: 'The "Eternal Garden" is where perfect souls rest.',
        isCorrect: false,
        explanation:
            'There is no "Eternal Garden" concept for resting souls in ORV.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_46',
        statement: 'The "Cosmic Library" stores all scenario records.',
        isCorrect: false,
        explanation:
            'While records exist, there is no specific "Cosmic Library" storing all scenario records.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_47',
        statement: 'The "Void Emperor" rules the empty spaces.',
        isCorrect: false,
        explanation: 'There is no "Void Emperor" ruling empty spaces in ORV.',
        difficulty: Difficulty.difficult,
        category: 'Characters',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_48',
        statement: 'The "Dream Realm" connects all subconscious minds.',
        isCorrect: false,
        explanation:
            'While dreams are mentioned, there is no "Dream Realm" connecting subconscious minds.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_49',
        statement: 'The "Infinity Forge" creates legendary items.',
        isCorrect: false,
        explanation:
            'While there are legendary items, there is no specific "Infinity Forge" for creating them.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
      TriviaQuestion(
        id: 'difficult_50',
        statement: 'The "Void Sea" surrounds all realms.',
        isCorrect: false,
        explanation:
            'While there is the Void, there is no specific "Void Sea" surrounding all realms.',
        difficulty: Difficulty.difficult,
        category: 'World Building',
        createdAt: Timestamp.now(),
      ),
    ];
  }

  static List<TriviaQuestion> getAllQuestions() {
    return [
      ...getEasyQuestions(),
      ...getNormalQuestions(),
      ...getDifficultQuestions(),
    ];
  }
}
