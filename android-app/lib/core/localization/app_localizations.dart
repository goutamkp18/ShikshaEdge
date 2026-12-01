import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('en'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('kn'),
    Locale('hi'),
  ];

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'app_name': 'ShikshaEdge',
      'tagline': 'Internet may stop. Education shouldn\'t.',
      'onboarding_1_title': 'Learn Anywhere',
      'onboarding_1_desc': 'Study lessons and practice quizzes completely offline without an internet connection.',
      'onboarding_2_title': 'Learn at Your Own Speed',
      'onboarding_2_desc': 'Smart offline AI adapts question difficulty based on your understanding.',
      'onboarding_3_title': 'Learn in Your Language',
      'onboarding_3_desc': 'Understand concepts easily with explanations and voice in Kannada and English.',
      'skip': 'Skip',
      'next': 'Next',
      'get_started': 'Get Started',
      'select_language': 'Select Preferred Language',
      'language_en': 'English',
      'language_kn': 'ಕನ್ನಡ (Kannada)',
      'language_hi': 'हिन्दी (Hindi)',
      'create_profile': 'Create Student Profile',
      'student_name': 'Student Name',
      'enter_name': 'Enter your full name',
      'select_class': 'Select Class',
      'select_avatar': 'Choose an Avatar',
      'classroom_code': 'Classroom Code (Optional)',
      'save_profile': 'Start Learning',
      'nav_home': 'Home',
      'nav_learn': 'Learn',
      'nav_practice': 'Practice',
      'nav_progress': 'Progress',
      'nav_profile': 'Profile',
      'continue_learning': 'Continue Learning',
      'daily_goal': 'Daily Learning Goal',
      'streak': 'Day Streak',
      'mastery': 'Overall Mastery',
      'sync_status_offline': 'Offline Mode Active',
      'sync_status_pending': 'Pending Sync',
      'sync_status_synced': 'All Synced',
      'sync_status_syncing': 'Synchronizing...',
      'subjects': 'Subjects',
      'recommended_lessons': 'Recommended for You',
      'recent_topics': 'Recent Topics',
      'start_quiz': 'Start Adaptive Quiz',
      'read_lesson': 'Read Lesson',
      'quiz': 'Quiz',
      'submit_answer': 'Submit Answer',
      'next_question': 'Next Question',
      'hint': 'Need a Hint?',
      'explanation': 'Explanation',
      'quiz_complete': 'Quiz Completed!',
      'accuracy': 'Accuracy',
      'mastery_change': 'Mastery Updated',
      'retry': 'Retry Quiz',
      'back_to_home': 'Back to Home',
      'needs_practice': 'Needs Practice',
      'developing': 'Developing',
      'proficient': 'Proficient',
      'dev_demo': 'Adaptive AI Inspector',
      'settings': 'Settings',
      'dark_mode': 'Dark Theme',
      'switch_student': 'Switch Student',
      'manage_packs': 'Offline Learning Packs',
      'about': 'About ShikshaEdge',
      'privacy': 'Privacy Policy',
    },
    'kn': {
      'app_name': 'ಶಿಕ್ಷಾಎಡ್ಜ್ (ShikshaEdge)',
      'tagline': 'ಇಂಟರ್ನೆಟ್ ನಿಲ್ಲಬಹುದು, ಶಿಕ್ಷಣ ನಿಲ್ಲಬಾರದು.',
      'onboarding_1_title': 'ಎಲ್ಲಿ ಬೇಕಾದರೂ ಕಲಿಯಿರಿ',
      'onboarding_1_desc': 'ಇಂಟರ್ನೆಟ್ ಸಂಪರ್ಕವಿಲ್ಲದೆಯೂ ಸಂಪೂರ್ಣ ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿ ಪಾಠಗಳನ್ನು ಓದಿ ಮತ್ತು ರಸಪ್ರಶ್ನೆ ಅಭ್ಯಾಸ ಮಾಡಿ.',
      'onboarding_2_title': 'ನಿಮ್ಮ ವೇಗದಲ್ಲಿ ನೀವು ಕಲಿಯಿರಿ',
      'onboarding_2_desc': 'ನಿಮ್ಮ ಕಲಿಕೆಯ ಸಾಮರ್ಥ್ಯಕ್ಕೆ ತಕ್ಕಂತೆ ಪ್ರಶ್ನೆಗಳ ಕಠಿಣತೆಯನ್ನು ಬದಲಿಸುವ ಆಫ್‌ಲೈನ್ ಕೃತಕ ಬುದ್ಧಿಮತ್ತೆ.',
      'onboarding_3_title': 'ನಿಮ್ಮ ಮಾತೃಭಾಷೆಯಲ್ಲಿ ಕಲಿಯಿರಿ',
      'onboarding_3_desc': 'ಕನ್ನಡ ಮತ್ತು ಇಂಗ್ಲಿಷ್ ಧ್ವನಿಯೊಂದಿಗೆ ಸುಲಭವಾಗಿ ವಿಷಯಗಳನ್ನು ಅರ್ಥಮಾಡಿಕೊಳ್ಳಿ.',
      'skip': 'ದಾಟು (Skip)',
      'next': 'ಮುಂದೆ (Next)',
      'get_started': 'ಪ್ರಾರಂಭಿಸಿ (Get Started)',
      'select_language': 'ಕಲಿಕೆಯ ಭಾಷೆ ಆಯ್ಕೆಮಾಡಿ',
      'language_en': 'English',
      'language_kn': 'ಕನ್ನಡ',
      'language_hi': 'हिन्दी',
      'create_profile': 'ವಿದ್ಯಾರ್ಥಿ ವಿವರ ನಮೂದಿಸಿ',
      'student_name': 'ವಿದ್ಯಾರ್ಥಿಯ ಹೆಸರು',
      'enter_name': 'ನಿಮ್ಮ ಪೂರ್ಣ ಹೆಸರು ಬರೆಯಿರಿ',
      'select_class': 'ತರಗತಿ ಆಯ್ಕೆಮಾಡಿ',
      'select_avatar': 'ಚಿತ್ರ (ಅವತಾರ್) ಆಯ್ಕೆಮಾಡಿ',
      'classroom_code': 'ತರಗತಿ ಕೋಡ್ (ಐಚ್ಛಿಕ)',
      'save_profile': 'ಕಲಿಕೆ ಆರಂಭಿಸಿ',
      'nav_home': 'ಮುಖಪುಟ',
      'nav_learn': 'ಪಾಠಗಳು',
      'nav_practice': 'ಅಭ್ಯಾಸ',
      'nav_progress': 'ಪ್ರಗತಿ',
      'nav_profile': 'ಪ್ರೊಫೈಲ್',
      'continue_learning': 'ಕಲಿಕೆ ಮುಂದುವರಿಸಿ',
      'daily_goal': 'ದೈನಂದಿನ ಗುರಿ',
      'streak': 'ದಿನಗಳ ಕಲಿಕೆ',
      'mastery': 'ಒಟ್ಟು ಪ್ರಾವೀಣ್ಯತೆ',
      'sync_status_offline': 'ಆಫ್‌ಲೈನ್ ಮೋಡ್ ಸಕ್ರಿಯವಾಗಿದೆ',
      'sync_status_pending': 'ಬಾಕಿ ಉಳಿದ ಸಿಂಕ್',
      'sync_status_synced': 'ಎಲ್ಲವೂ ಸಿಂಕ್ ಆಗಿದೆ',
      'sync_status_syncing': 'ಸಿಂಕ್ ಆಗುತ್ತಿದೆ...',
      'subjects': 'ವಿಷಯಗಳು',
      'recommended_lessons': 'ನಿಮಗಾಗಿ ಶಿಫಾರಸು ಮಾಡಿದ ಪಾಠಗಳು',
      'recent_topics': 'ಇತ್ತೀಚಿನ ಅಧ್ಯಾಯಗಳು',
      'start_quiz': 'ಹೊಂದಾಣಿಕೆಯ ರಸಪ್ರಶ್ನೆ ಆರಂಭಿಸಿ',
      'read_lesson': 'ಪಾಠ ಓದಿ',
      'quiz': 'ರಸಪ್ರಶ್ನೆ',
      'submit_answer': 'ಉತ್ತರ ಸಲ್ಲಿಸಿ',
      'next_question': 'ಮುಂದಿನ ಪ್ರಶ್ನೆ',
      'hint': 'ಸುಳಿವು ಬೇಕೆ?',
      'explanation': 'ವಿವರಣೆ',
      'quiz_complete': 'ರಸಪ್ರಶ್ನೆ ಪೂರ್ಣಗೊಂಡಿದೆ!',
      'accuracy': 'ನಿಖರತೆ',
      'mastery_change': 'ಪ್ರಾವೀಣ್ಯತೆಯ ಬದಲಾವಣೆ',
      'retry': 'ಮತ್ತೊಮ್ಮೆ ಪ್ರಯತ್ನಿಸಿ',
      'back_to_home': 'ಮುಖಪುಟಕ್ಕೆ ಹಿಂತಿರುಗಿ',
      'needs_practice': 'ಹೆಚ್ಚು ಅಭ್ಯಾಸ ಬೇಕು',
      'developing': 'ಪ್ರಗತಿಯಲ್ಲಿದೆ',
      'proficient': 'ಪರಿಣಿತ',
      'dev_demo': 'ಎಐ ಎಂಜಿನ್ ಪರೀಕ್ಷಕ',
      'settings': 'ಸೆಟ್ಟಿಂಗ್‌ಗಳು',
      'dark_mode': 'ಡಾರ್ಕ್ ಮೋಡ್',
      'switch_student': 'ವಿದ್ಯಾರ್ಥಿ ಬದಲಿಸಿ',
      'manage_packs': 'ಆಫ್‌ಲೈನ್ ಕಲಿಕಾ ಪ್ಯಾಕ್‌ಗಳು',
      'about': 'ಶಿಕ್ಷಾಎಡ್ಜ್ ಬಗ್ಗೆ',
      'privacy': 'ಗೌಪ್ಯತಾ ನೀತಿ',
    },
    'hi': {
      'app_name': 'शिक्षाएज (ShikshaEdge)',
      'tagline': 'इंटरनेट रुक सकता है, शिक्षा नहीं।',
      'onboarding_1_title': 'कहीं भी सीखें',
      'onboarding_1_desc': 'बिना इंटरनेट के भी ऑफ़लाइन पाठ पढ़ें और क्विज़ का अभ्यास करें।',
      'onboarding_2_title': 'अपनी गति से सीखें',
      'onboarding_2_desc': 'स्मार्ट ऑफ़लाइन एआई आपकी समझ के अनुसार प्रश्नों की कठिनाई बदलता है।',
      'onboarding_3_title': 'अपनी भाषा में सीखें',
      'onboarding_3_desc': 'कन्नड़, हिंदी और अंग्रेजी में ऑडियो और व्याख्या के साथ आसानी से समझें।',
      'skip': 'छोड़ें',
      'next': 'आगे बढ़ें',
      'get_started': 'शुरू करें',
      'select_language': 'पसंदीदा भाषा चुनें',
      'language_en': 'English',
      'language_kn': 'ಕನ್ನಡ',
      'language_hi': 'हिन्दी',
      'create_profile': 'छात्र प्रोफ़ाइल बनाएं',
      'student_name': 'छात्र का नाम',
      'enter_name': 'अपना पूरा नाम दर्ज करें',
      'select_class': 'कक्षा चुनें',
      'select_avatar': 'अवतार चुनें',
      'classroom_code': 'कक्षा कोड (वैकल्पिक)',
      'save_profile': 'सीखना शुरू करें',
      'nav_home': 'होम',
      'nav_learn': 'पाठ',
      'nav_practice': 'अभ्यास',
      'nav_progress': 'प्रगति',
      'nav_profile': 'प्रोफ़ाइल',
      'continue_learning': 'सीखना जारी रखें',
      'daily_goal': 'दैनिक लक्ष्य',
      'streak': 'लगातार दिन',
      'mastery': 'कुल महारत',
      'sync_status_offline': 'ऑफ़लाइन मोड सक्रिय',
      'sync_status_pending': 'सिंक बाकी',
      'sync_status_synced': 'सब सिंक हो गया',
      'sync_status_syncing': 'सिंक हो रहा है...',
      'subjects': 'विषय',
      'recommended_lessons': 'आपके लिए अनुशंसित',
      'recent_topics': 'हाल के विषय',
      'start_quiz': 'क्विज़ शुरू करें',
      'read_lesson': 'पाठ पढ़ें',
      'quiz': 'क्विज़',
      'submit_answer': 'उत्तर दें',
      'next_question': 'अगला प्रश्न',
      'hint': 'संकेत चाहिए?',
      'explanation': 'स्पष्टीकरण',
      'quiz_complete': 'क्विज़ समाप्त!',
      'accuracy': 'सटीकता',
      'mastery_change': 'महारत अपडेट हुई',
      'retry': 'पुनः प्रयास करें',
      'back_to_home': 'होम पर जाएं',
      'needs_practice': 'अभ्यास की आवश्यकता है',
      'developing': 'सुधार जारी है',
      'proficient': 'कुशल',
      'dev_demo': 'एआई इंस्पेक्टर',
      'settings': 'सेटिंग्स',
      'dark_mode': 'डार्क थीम',
      'switch_student': 'छात्र बदलें',
      'manage_packs': 'ऑफ़लाइन पैकेज',
      'about': 'शिक्षाएज के बारे में',
      'privacy': 'गोपनीयता नीति',
    }
  };

  String translate(String key) {
    final lang = locale.languageCode;
    return translateFor(key, lang);
  }

  String translateFor(String key, String lang) {
    return _localizedValues[lang]?[key] ?? _localizedValues['en']?[key] ?? key;
  }
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'kn', 'hi'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
