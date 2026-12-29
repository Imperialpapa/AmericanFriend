// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Korean Friend';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonBack => 'Back';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonSkip => 'Skip';

  @override
  String get commonCopy => 'Copy';

  @override
  String get commonCopied => 'Copied!';

  @override
  String get commonSettings => 'Settings';

  @override
  String get commonClose => 'Close';

  @override
  String get commonDone => 'Done';

  @override
  String get commonUndo => 'Undo';

  @override
  String chatWelcomeTitle(String name) {
    return 'Hey! I\'m $name';
  }

  @override
  String chatWelcomeSubtitle(String language) {
    return 'I\'m an AI tutor here to help you practice $language.\nLet\'s start a conversation!';
  }

  @override
  String get aiMayBeWrongNote => 'Replies are AI-generated and can be wrong.';

  @override
  String get chatAiBadge => 'AI';

  @override
  String chatAiBadgeSemantics(String name) {
    return '$name is an AI';
  }

  @override
  String get chatApiKeyRequiredTitle => 'API Key Required';

  @override
  String get chatApiKeyRequiredBody =>
      'To start chatting, you need an AI API key.\nSet one up in Settings.';

  @override
  String get chatApiKeyGoToSettings => 'Go to Settings';

  @override
  String get chatErrorGoToSettings => 'Settings';

  @override
  String chatHeaderContext(int day, int level, String name) {
    return 'Day $day · Lv.$level $name';
  }

  @override
  String chatInputHintTyping(String language) {
    return 'Type or tap mic in $language…';
  }

  @override
  String get chatInputHintListening => 'Listening…';

  @override
  String get chatSuggestionTitle => 'Try saying…';

  @override
  String get chatSuggestionShow => 'Show suggestions';

  @override
  String get chatMessageTapToReveal => 'Tap to reveal';

  @override
  String get chatDrawerHear => 'Hear it';

  @override
  String get chatDrawerTry => 'Try';

  @override
  String get chatDrawerSave => 'Save';

  @override
  String get chatCorrectionPrefix => 'You said ';

  @override
  String get chatCorrectionArrow => ' → try ';

  @override
  String get chatSaveToVocabTitle => 'Save to Vocabulary';

  @override
  String get chatSaveToVocabHint => 'Edit expression to save';

  @override
  String get chatSaveToVocabDone => 'Saved to vocabulary!';

  @override
  String get chatUserMenuPractice => 'Practice pronunciation';

  @override
  String get chatUserMenuSave => 'Save to vocabulary';

  @override
  String get chatReportAction => 'Report response';

  @override
  String get chatReportSheetTitle => 'Report this response?';

  @override
  String get chatReportSheetBody =>
      'This reply and your message right before it will be sent to the developer for review.';

  @override
  String get chatReportReasonHarmful => 'Harmful or inappropriate';

  @override
  String get chatReportReasonIncorrect => 'Incorrect or misleading';

  @override
  String get chatReportReasonOther => 'Something else';

  @override
  String get chatReportSent => 'Thanks — your report was sent.';

  @override
  String get chatReportQueued =>
      'Couldn\'t send it right now. We\'ll retry the next time you open the app.';

  @override
  String get chatReportFailed =>
      'Couldn\'t send the report. Please let us know via Send feedback in Settings.';

  @override
  String get chatReportedLabel => 'Reported';

  @override
  String chatStreakGoalReached(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Daily goal reached! Streak: $_temp0';
  }

  @override
  String chatMissionComplete(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars stars',
      one: '1 star',
    );
    return 'Mission Complete! +$_temp0';
  }

  @override
  String missionStripTodayGoal(int today, int goal) {
    return 'Today\'s goal · $today of $goal';
  }

  @override
  String missionStripGoalReached(int today, int goal) {
    return 'Goal reached · $today of $goal';
  }

  @override
  String missionStripActive(int turn, int total) {
    return 'Mission · $turn of $total';
  }

  @override
  String missionStripToGo(int n) {
    return '+$n to go';
  }

  @override
  String get missionStripDone => '✓ Done';

  @override
  String onboardStepOf(int step, int total) {
    return 'Step $step of $total · About 30 seconds';
  }

  @override
  String get onboardCtaLetsGo => 'Let\'s go';

  @override
  String get onboardCtaStartChatting => 'Start chatting';

  @override
  String get onboardWelcomeSubtitle =>
      'Your friendly AI language tutor.\nLet\'s practice through real chats.';

  @override
  String get onboardLanguageBubble => 'First — what\'s your language setup?';

  @override
  String get onboardLanguageHeadline1 => 'Set your\n';

  @override
  String get onboardLanguageHeadline2 => 'native & target';

  @override
  String get onboardLanguageHeadline3 => '.';

  @override
  String get onboardLanguageHelp =>
      'I\'ll detect your native from device, but you can change it.';

  @override
  String get onboardLanguageNativeLabel => 'Your native language';

  @override
  String get onboardLanguageTargetLabel => 'Language to learn';

  @override
  String get onboardLanguageMustDiffer =>
      'Native and target must be different.';

  @override
  String get onboardApiBubble =>
      'I need an API key to chat — both options are free.';

  @override
  String get onboardApiHeadline1 => 'Get your\n';

  @override
  String get onboardApiHeadline2 => 'free key';

  @override
  String get onboardApiHeadline3 => '.';

  @override
  String get onboardApiHelp => 'No credit card. Takes about a minute.';

  @override
  String get onboardApiGeminiDesc => 'Gemini · free key with a Google account';

  @override
  String get onboardApiGroqDesc => 'Groq · free key, ultra fast';

  @override
  String get onboardApiStep1Title => 'Open the key page';

  @override
  String get onboardApiStep1Action => 'Open in browser';

  @override
  String get onboardApiStep2Title => 'Create & copy the key';

  @override
  String get onboardApiStep2Sub => 'Sign in → create new key → copy';

  @override
  String get onboardApiStep3Title => 'Paste it here';

  @override
  String get onboardApiKeyHint => 'Your API key';

  @override
  String get onboardApiPaste => 'Paste';

  @override
  String get onboardApiFreeTierHint => 'Or skip — you get 20 free messages/day';

  @override
  String get onboardLevelBubble =>
      'How much can you say already? It auto-adjusts as we chat.';

  @override
  String get onboardLevelHeadline1 => 'Where do\n';

  @override
  String get onboardLevelHeadline2 => 'you start';

  @override
  String get onboardLevelHeadline3 => '?';

  @override
  String get onboardLevelBeginner => 'Beginner';

  @override
  String get onboardLevelNative => 'Native';

  @override
  String get settingsHeaderTitle => 'Profile';

  @override
  String get settingsSectionLearning => 'Learning';

  @override
  String get settingsSectionAi => 'AI Setup';

  @override
  String get settingsSectionConversation => 'Conversation';

  @override
  String get settingsSectionVoice => 'Voice';

  @override
  String get settingsSectionApp => 'App';

  @override
  String settingsHeroLevelLearner(int level) {
    return 'Level $level Learner';
  }

  @override
  String get settingsStatStreak => 'Streak';

  @override
  String get settingsStatStreakSub => 'days';

  @override
  String get settingsStatWords => 'Words';

  @override
  String get settingsStatWordsSub => 'saved';

  @override
  String get settingsStatToday => 'Today';

  @override
  String settingsStatTodaySub(int goal) {
    return '/ $goal';
  }

  @override
  String get settingsRowVocabulary => 'Vocabulary';

  @override
  String get settingsRowVocabularyDetail => 'Saved words';

  @override
  String get settingsRowWeeklyReport => 'Weekly report';

  @override
  String get settingsRowWeeklyReportDetail => 'Last 7 days';

  @override
  String get settingsRowLevel => 'Level';

  @override
  String get settingsRowNativeLanguage => 'Native language';

  @override
  String get settingsRowTargetLanguage => 'Target language';

  @override
  String get settingsRowProvider => 'Provider';

  @override
  String get settingsRowModel => 'Model';

  @override
  String get settingsRowApiKey => 'API key';

  @override
  String settingsGetFreeKey(String hint) {
    return 'Get free key at $hint';
  }

  @override
  String get settingsApiKeyHint => 'paste your key…';

  @override
  String get settingsPickerProvider => 'AI Provider';

  @override
  String get settingsPickerModel => 'Model';

  @override
  String get settingsProviderDescFree => 'No API key required · daily limit';

  @override
  String get settingsProviderDescGemini => 'Free tier available';

  @override
  String get settingsProviderDescGroq => 'Free tier · ultra fast';

  @override
  String get settingsProviderDescClaude => 'Paid · highest quality';

  @override
  String get settingsProviderDescOpenai => 'Paid · versatile';

  @override
  String settingsShowTargetText(String language) {
    return 'Show $language text';
  }

  @override
  String get settingsShowTargetTextSub => 'Display AI response on screen';

  @override
  String settingsShowNativeTranslation(String language) {
    return 'Show $language translation';
  }

  @override
  String get settingsShowNativeTranslationSub => 'Inline hints in parentheses';

  @override
  String get settingsSuggestionTiming => 'Time before hints';

  @override
  String get settingsSuggestionTimingSub =>
      'Wait before reply suggestions appear (0 = immediate)';

  @override
  String get settingsSuggestionTimingFreeSub =>
      'On the free tier, suggestions load only when you tap \'Show suggestions\' (saves your daily free uses)';

  @override
  String get settingsSuggestionImmediate => 'Immediate';

  @override
  String settingsReadTargetAloud(String language) {
    return 'Read $language aloud';
  }

  @override
  String get settingsReadTranslationAloud => 'Read translation aloud';

  @override
  String get settingsVoiceGender => 'Voice gender';

  @override
  String get settingsVoiceFemale => 'Female';

  @override
  String get settingsVoiceMale => 'Male';

  @override
  String get settingsSpeed => 'Speed';

  @override
  String get settingsSpeedSlow => 'Slow';

  @override
  String get settingsSpeedNormal => 'Normal';

  @override
  String get settingsSpeedFast => 'Fast';

  @override
  String get settingsMicPause => 'Time to respond';

  @override
  String get settingsMicPauseSub =>
      'How long the AI waits while you pause mid-sentence';

  @override
  String get settingsAutoSendVoice => 'Auto-send voice';

  @override
  String get settingsAutoSendVoiceSub =>
      'Off: tap send to confirm what you said';

  @override
  String get settingsDailyReminder => 'Daily reminder';

  @override
  String settingsDailyReminderOn(String time) {
    return 'At $time';
  }

  @override
  String get settingsDailyReminderOff => 'Get nudged to practice';

  @override
  String get settingsReminderTime => 'Reminder time';

  @override
  String get settingsReminderPermissionDenied =>
      'Notifications are blocked for this app. Allow them in Settings to get reminders.';

  @override
  String get settingsReminderFailed =>
      'Couldn\'t set the reminder. Please try again.';

  @override
  String get reminderNotificationTitle => 'Time to practice!';

  @override
  String reminderNotificationBody(String name) {
    return 'You haven\'t talked to $name today. Keep your streak going!';
  }

  @override
  String get reminderChannelName => 'Daily reminder';

  @override
  String get reminderChannelDescription =>
      'A daily nudge to practice your language';

  @override
  String get settingsSendFeedback => 'Send feedback';

  @override
  String get settingsSendFeedbackDetail => 'Email';

  @override
  String get settingsFeedbackEmailFailed => 'Could not open email app';

  @override
  String get settingsPrivacyPolicy => 'Privacy policy';

  @override
  String get settingsOpenSourceLicenses => 'Open-source licenses';

  @override
  String get privacyPolicyOpenInBrowser => 'Open in browser';

  @override
  String get privacyPolicyLoadFailed => 'Couldn\'t load the privacy policy.';

  @override
  String get onboardPrivacyNotice =>
      'Your messages are sent to an AI provider to generate replies.';

  @override
  String get levelDesc1 => '1 sentence, basic words';

  @override
  String get levelDesc2 => '1-2 sentences, everyday words';

  @override
  String get levelDesc3 => '2 sentences, simple phrases';

  @override
  String get levelDesc4 => '2-3 sentences, common idioms';

  @override
  String get levelDesc5 => '2-3 sentences, natural conversation';

  @override
  String get levelDesc6 => '3-4 sentences, idioms & phrasal verbs';

  @override
  String get levelDesc7 => '3-4 sentences, rich vocabulary';

  @override
  String get levelDesc8 => '4-5 sentences, advanced expressions';

  @override
  String get levelDesc9 => '4-5 sentences, near-native nuance';

  @override
  String get levelDesc10 => '5 sentences, full native level';

  @override
  String get startupError => 'Startup error';

  @override
  String get startupContinueAnyway => 'Continue anyway';

  @override
  String get vocabTitle => 'My Vocabulary';

  @override
  String vocabTabAll(int count) {
    return 'All ($count)';
  }

  @override
  String vocabTabReview(int count) {
    return 'Review ($count)';
  }

  @override
  String get vocabCaughtUp => 'All caught up!';

  @override
  String get vocabCaughtUpSub => 'No words to review right now.';

  @override
  String get vocabListEmpty =>
      'No words saved yet.\nLong-press text in chat or tap + to add.';

  @override
  String get vocabAddTitle => 'Add Word';

  @override
  String get vocabFieldExpression => 'Expression';

  @override
  String get vocabFieldExpressionHint => 'e.g. break the ice';

  @override
  String get vocabFieldMeaning => 'Meaning';

  @override
  String get vocabFieldMeaningHint => 'e.g. to start a conversation';

  @override
  String get vocabButtonAdd => 'Add';

  @override
  String get vocabReviewComplete => 'Review complete!';

  @override
  String get vocabReviewTapReveal => 'Tap to reveal';

  @override
  String get vocabReviewAgain => 'Again';

  @override
  String get vocabReviewGotIt => 'Got it';

  @override
  String vocabDeleted(String expression) {
    return 'Deleted \"$expression\"';
  }

  @override
  String get reportTitle => 'Weekly Report';

  @override
  String get reportSectionDaily => 'Daily Activity';

  @override
  String get reportSectionTopics => 'Topics Practiced';

  @override
  String get reportSectionLevels => 'Level Changes';

  @override
  String get reportNoTopics =>
      'No topic sessions this week.\nTry the Topic Focus mode!';

  @override
  String get reportNoLevels => 'No level changes this week.';

  @override
  String get reportStatMessages => 'Messages';

  @override
  String get reportStatActiveDays => 'Active Days';

  @override
  String get reportStatStreak => 'Streak';

  @override
  String reportTurns(int turns) {
    return '$turns turns';
  }

  @override
  String reportLevelLabel(int level) {
    return 'Level $level';
  }

  @override
  String get topicSheetTitle => 'Choose a Topic';

  @override
  String get topicTodayLabel => 'Today\'s Topic';

  @override
  String get topicActive => 'Active';

  @override
  String get topicCategoryDaily => 'Daily Life';

  @override
  String get topicCategoryTravel => 'Travel';

  @override
  String get topicCategoryFood => 'Food & Dining';

  @override
  String get topicCategoryWork => 'Work & Business';

  @override
  String get topicCategoryShopping => 'Shopping';

  @override
  String get topicCategoryHealth => 'Health';

  @override
  String get topicCategorySocial => 'Social';

  @override
  String get topicCategoryEntertainment => 'Entertainment';

  @override
  String get missionSheetTitle => 'Missions';

  @override
  String get missionDifficultyEasy => 'Easy';

  @override
  String get missionDifficultyMedium => 'Medium';

  @override
  String get missionDifficultyHard => 'Hard';

  @override
  String missionTurnsNeeded(int turns) {
    return '$turns turns needed';
  }

  @override
  String get pronSheetTitle => 'Repeat After Me';

  @override
  String get pronListenFirst => 'Listen first';

  @override
  String get pronReadyHint => 'Tap the mic and read the sentence aloud';

  @override
  String get pronListening => 'Listening...';

  @override
  String get pronEvaluating => 'Evaluating your pronunciation...';

  @override
  String get pronTryAgain => 'Try Again';

  @override
  String get pronDetails => 'Details';

  @override
  String get pronScoreExcellent => 'Excellent!';

  @override
  String get pronScoreGood => 'Good!';

  @override
  String get pronScoreKeepPracticing => 'Keep practicing';

  @override
  String get pronScoreNeedsWork => 'Needs work';

  @override
  String get pronEvalFailed =>
      'Couldn\'t check your pronunciation. Please try again.';

  @override
  String get pronRetryEvaluation => 'Retry';

  @override
  String get handsFreeLabel => 'Hands-free';

  @override
  String get handsFreeTurnOn =>
      'Turn on hands-free — talk without the mic button';

  @override
  String get handsFreeTurnOff => 'Turn off hands-free';

  @override
  String get handsFreeListening => 'Listening — just speak';

  @override
  String get handsFreeThinking => 'Thinking…';

  @override
  String get handsFreeSpeaking => 'Speaking…';

  @override
  String get handsFreePaused => 'Paused';

  @override
  String get handsFreeStop => 'Stop';

  @override
  String get handsFreeStoppedIdle =>
      'Hands-free turned off — no speech detected';

  @override
  String get handsFreeSttUnavailable =>
      'Speech recognition is unavailable. Check the microphone permission.';

  @override
  String get handsFreeOpenSettings => 'Open settings';

  @override
  String get handsFreeStoppedQuota =>
      'Daily free limit reached — hands-free turned off. Add your own API key in Settings to keep going.';

  @override
  String get settingsHandsFree => 'Hands-free conversation';

  @override
  String get settingsHandsFreeSub =>
      'The mic opens by itself and reopens after each reply — no mic button';

  @override
  String get noticeUpdateTitle => 'Update required';

  @override
  String get noticeUpdateBody =>
      'This version is out of date and some features may not work. Please update to continue.';

  @override
  String get noticeUpdateAction => 'Update now';

  @override
  String get noticeDetails => 'Learn more';

  @override
  String get chatErrorFreeTierDown =>
      'Free chat isn\'t available right now. Add your own API key in Settings to keep talking.';

  @override
  String get chatErrorQuota =>
      'You\'ve used up today\'s free messages. Add your own API key in Settings to keep going.';

  @override
  String get chatErrorNetwork =>
      'Can\'t reach the server. Please check your internet connection.';

  @override
  String get chatErrorNoKey =>
      'An API key is needed. Add one in Settings, or switch to the free tier.';

  @override
  String get chatErrorUnknown =>
      'Something went wrong. Please try again in a moment.';

  @override
  String get chatErrorEmptyResponse =>
      'The AI didn\'t send a reply. Try sending it again, or say it a different way.';

  @override
  String get handsFreeStoppedError =>
      'Hands-free turned off because the AI couldn\'t respond.';

  @override
  String get appUpdateReady =>
      'An update has been downloaded. Restart to apply it.';

  @override
  String get appUpdateRestart => 'Restart';
}
