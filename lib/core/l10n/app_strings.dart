/// Hand-kept EN/TA strings. Kept in one place so nothing is hardcoded
/// in widgets. Tamil uses Noto Sans Tamil (falls back gracefully).
class AppStrings {
  const AppStrings(this.tamil);
  final bool tamil;
  const AppStrings.en() : tamil = false;
  const AppStrings.ta() : tamil = true;

  String _t(String en, String ta) => tamil ? ta : en;

  // Nav / spaces
  String get home => _t('Home', 'முகப்பு');
  String get prayer => _t('Prayer', 'தொழுகை');
  String get planner => _t('Planner', 'திட்டம்');
  String get notes => _t('Notes', 'குறிப்புகள்');
  String get settings => _t('Settings', 'அமைப்புகள்');

  // Home
  String get greetingMorning => _t('Good morning', 'காலை வணக்கம்');
  String get greetingAfternoon => _t('Good afternoon', 'மதிய வணக்கம்');
  String get greetingEvening => _t('Good evening', 'மாலை வணக்கம்');
  String get todaysTasks => _t("Today's tasks", 'இன்றைய பணிகள்');
  String get noTasksToday => _t('No tasks today. Enjoy the calm.', 'இன்று பணிகள் இல்லை. அமைதியை அனுபவிக்கவும்.');
  String get quickNote => _t('Quick note', 'விரைவுக் குறிப்பு');
  String get nextPrayer => _t('Next prayer', 'அடுத்த தொழுகை');
  String get dailyQuote => _t('Reflection', 'சிந்தனை');

  // Prayer names
  String prayerName(String key) => switch (key) {
        'fajr' => _t('Fajr', 'ஃபஜ்ர்'),
        'dhuhr' => _t('Dhuhr', 'லுஹர்'),
        'asr' => _t('Asr', 'அஸர்'),
        'maghrib' => _t('Maghrib', 'மஃரிப்'),
        'isha' => _t('Isha', 'இஷா'),
        'sunrise' => _t('Sunrise', 'சூரிய உதயம்'),
        _ => key,
      };

  String get prayerTimesDisclaimer => _t(
        'Prayer times are calculated estimates and may differ from your local mosque.',
        'தொழுகை நேரங்கள் கணக்கீட்டு மதிப்பீடுகள்; உங்கள் உள்ளூர் பள்ளிவாசல் நேரத்திலிருந்து வேறுபடலாம்.',
      );
  String get completed => _t('Completed', 'முடிந்தது');
  String get thisWeek => _t('This week', 'இந்த வாரம்');
  String get noCompletionsYet => _t('No completions recorded yet.', 'இன்னும் பதிவுகள் இல்லை.');
  String get permissionNeededTitle => _t('Alarm permission needed', 'அலாரம் அனுமதி தேவை');
  String get permissionNeededBody => _t(
        'Notifications or exact alarms are off, so prayer alarms may not ring on time.',
        'அறிவிப்புகள் அல்லது துல்லிய அலாரம் அணைக்கப்பட்டுள்ளது; தொழுகை அலாரம் சரியான நேரத்தில் ஒலிக்காமல் போகலாம்.',
      );
  String get openSettings => _t('Open settings', 'அமைப்புகளைத் திற');
  String get batteryNote => _t(
        'Battery saving on some phones (Xiaomi, Oppo, Vivo, Samsung) can delay alarms. See the battery guide in Settings.',
        'சில போன்களின் பேட்டரி சேமிப்பு (Xiaomi, Oppo, Vivo, Samsung) அலாரங்களைத் தாமதப்படுத்தலாம். அமைப்புகளில் பேட்டரி வழிகாட்டியைப் பார்க்கவும்.',
      );

  // Prayer settings
  String get calculationMethod => _t('Calculation method', 'கணக்கீட்டு முறை');
  String get asrMethod => _t('Asr method', 'அஸர் முறை');
  String get standard => _t('Standard', 'சாதாரணம்');
  String get hanafi => _t('Hanafi', 'ஹனஃபி');
  String get location => _t('Location', 'இருப்பிடம்');
  String get useGps => _t('Use GPS', 'GPS பயன்படுத்து');
  String get city => _t('City', 'நகரம்');
  String get adjustments => _t('Time adjustments (minutes)', 'நேர சரிசெய்தல் (நிமிடங்கள்)');
  String get alarmSettings => _t('Alarm settings', 'அலாரம் அமைப்புகள்');
  String get tone => _t('Tone', 'ஒலி');
  String get vibrate => _t('Vibrate', 'அதிர்வு');
  String get snooze => _t('Snooze', 'உறக்கம் தள்ளு');
  String get reminderBefore => _t('Reminder', 'நினைவூட்டல்');
  String get onTime => _t('On time', 'சரியான நேரத்தில்');
  String get test => _t('Test', 'சோதி');
  String get minutesBefore => _t('min before', 'நிமிடம் முன்பு');
  String get systemTone => _t('System alarm tone', 'கணினி அலாரம் ஒலி');
  String get customFileTone => _t('Custom audio file', 'தனிப்பட்ட ஒலிக்கோப்பு');
  String get bundledTone => _t('Bundled tone', 'உள்ளமைந்த ஒலி');
  String get batteryGuide => _t('Battery optimisation guide', 'பேட்டரி வழிகாட்டி');

  // Planner
  String get today => _t('Today', 'இன்று');
  String get upcoming => _t('Upcoming', 'வரவிருப்பது');
  String get addTask => _t('Add task', 'பணி சேர்');
  String get taskTitle => _t('Task title', 'பணித் தலைப்பு');
  String get priority => _t('Priority', 'முன்னுரிமை');
  String get low => _t('Low', 'குறைவு');
  String get medium => _t('Medium', 'நடுத்தரம்');
  String get high => _t('High', 'உயர்வு');
  String get dueDate => _t('Due date', 'கடைசி தேதி');
  String get dueTime => _t('Due time', 'நேரம்');
  String get notesField => _t('Notes', 'குறிப்புகள்');
  String get duration => _t('Duration', 'கால அளவு');
  String get minutes => _t('minutes', 'நிமிடங்கள்');
  String get recurrence => _t('Repeat', 'மீண்டும்');
  String get never => _t('Never', 'ஒருபோதும் இல்லை');
  String get daily => _t('Daily', 'தினசரி');
  String get weekly => _t('Weekly', 'வாராந்திரம்');
  String get save => _t('Save', 'சேமி');
  String get cancel => _t('Cancel', 'ரத்து செய்');
  String get delete => _t('Delete', 'நீக்கு');
  String get noTasks => _t('Nothing here yet.', 'இங்கு இதுவரை எதுவும் இல்லை.');

  // Notes
  String get newNote => _t('New note', 'புதிய குறிப்பு');
  String get searchNotes => _t('Search notes', 'குறிப்புகளில் தேடு');
  String get titleHint => _t('Title', 'தலைப்பு');
  String get bodyHint => _t('Write here…', 'இங்கே எழுதுங்கள்…');
  String get tagsHint => _t('Tags, comma separated', 'குறிச்சொற்கள், கமாவால் பிரிக்கவும்');
  String get pin => _t('Pin', 'பின் செய்');
  String get favourite => _t('Favourite', 'பிடித்தது');
  String get trash => _t('Trash', 'குப்பை');
  String get noteDeleted => _t('Note moved to trash', 'குறிப்பு குப்பைக்கு நகர்த்தப்பட்டது');
  String get undo => _t('Undo', 'செயலை மீட்');
  String get deleteNoteConfirm => _t('Delete this note? It stays in trash for 30 days.', 'இந்தக் குறிப்பை நீக்கவா? அது 30 நாட்கள் குப்பையில் இருக்கும்.');
  String get restore => _t('Restore', 'மீட்டமை');
  String get deleteForever => _t('Delete forever', 'நிரந்தரமாக நீக்கு');
  String get noNotes => _t('No notes yet. Tap + to write one.', 'குறிப்புகள் இல்லை. + தட்டி ஒன்றை எழுதுங்கள்.');
  String get saved => _t('Saved', 'சேமிக்கப்பட்டது');

  // Settings
  String get appearance => _t('Appearance', 'தோற்றம்');
  String get theme => _t('Theme', 'கருப்பொருள்');
  String get light => _t('Light', 'வெளிச்சம்');
  String get dark => _t('Dark', 'இருள்');
  String get system => _t('System', 'கணினி');
  String get language => _t('Language', 'மொழி');
  String get englishLabel => 'English';
  String get tamilLabel => 'தமிழ்';
  String get notificationsGroup => _t('Notifications', 'அறிவிப்புகள்');
  String get taskReminders => _t('Task reminders', 'பணி நினைவூட்டல்கள்');
  String get prayerNotifications => _t('Prayer notifications', 'தொழுகை அறிவிப்புகள்');
  String get dataGroup => _t('Data', 'தரவு');
  String get exportData => _t('Export data (JSON)', 'தரவை ஏற்றுமதி செய் (JSON)');
  String get importData => _t('Import data (JSON)', 'தரவை இறக்குமதி செய் (JSON)');
  String get deleteAllData => _t('Delete all data', 'அனைத்துத் தரவையும் நீக்கு');
  String get deleteAllConfirm => _t(
        'This deletes every task, note and setting on this device. This cannot be undone.',
        'இது இந்தச் சாதனத்தில் உள்ள அனைத்துப் பணிகள், குறிப்புகள் மற்றும் அமைப்புகளை நீக்கும். இதை மீட்க முடியாது.',
      );
  String get aboutGroup => _t('About', 'பற்றி');
  String get madeBy => _t('Made by Sayyaf', 'Sayyaf உருவாக்கியது');
  String get privacyText => _t(
        'Mosaic works fully offline. No accounts, no analytics, no network calls. Your data stays on this device.',
        'Mosaic முழுமையாக ஆஃப்லைனில் இயங்கும். கணக்குகள், பகுப்பாய்வு, நெட்வொர்க் அழைப்புகள் எதுவும் இல்லை. உங்கள் தரவு இந்தச் சாதனத்திலேயே இருக்கும்.',
      );
  String get showHijri => _t('Show Hijri date', 'ஹிஜ்ரி தேதியைக் காட்டு');
  String get exportDone => _t('Exported to', 'ஏற்றுமதி செய்யப்பட்டது');
  String get importDone => _t('Import complete', 'இறக்குமதி முடிந்தது');

  // Onboarding
  String get welcome => _t('Welcome to Mosaic', 'Mosaic-க்கு வரவேற்கிறோம்');
  String get chooseLanguage => _t('Choose your language', 'உங்கள் மொழியைத் தேர்ந்தெடுக்கவும்');
  String get chooseLocation => _t('Where are you?', 'நீங்கள் எங்கே இருக்கிறீர்கள்?');
  String get locationExplain => _t(
        'Your location is used only on this device to calculate prayer times. It never leaves your phone.',
        'உங்கள் இருப்பிடம் தொழுகை நேரங்களைக் கணக்கிட இந்தச் சாதனத்திலேயே மட்டும் பயன்படும். அது உங்கள் போனை விட்டு வெளியேறாது.',
      );
  String get manualCity => _t('Or pick a city', 'அல்லது நகரத்தைத் தேர்ந்தெடுக்கவும்');
  String get permissionsTitle => _t('Alarms & notifications', 'அலாரங்கள் & அறிவிப்புகள்');
  String get notifExplain => _t(
        'Notifications show prayer and task reminders. Nothing else is sent.',
        'அறிவிப்புகள் தொழுகை மற்றும் பணி நினைவூட்டல்களைக் காட்டும். வேறு எதுவும் அனுப்பப்படாது.',
      );
  String get exactExplain => _t(
        'Exact alarms let prayer alarms ring at the right time even if the phone is asleep.',
        'துல்லிய அலாரங்கள் போன் உறங்கினாலும் தொழுகை அலாரம் சரியான நேரத்தில் ஒலிக்க உதவும்.',
      );
  String get requestNotifications => _t('Allow notifications', 'அறிவிப்புகளை அனுமதி');
  String get requestExact => _t('Allow exact alarms', 'துல்லிய அலாரங்களை அனுமதி');
  String get skip => _t('Skip', 'தவிர்');
  String get next => _t('Next', 'அடுத்து');
  String get getStarted => _t('Get started', 'தொடங்குங்கள்');
  String get back => _t('Back', 'பின்செல்');

  String get version => _t('Version', 'பதிப்பு');
  String get close => _t('Close', 'மூடு');
  String get done => _t('Done', 'முடிந்தது');
  String get search => _t('Search', 'தேடு');

  // Battery guide
  String get batteryGuideTitle => _t('Battery optimisation guide', 'பேட்டரி வழிகாட்டி');
  String get batteryGuideIntro => _t(
        'Some manufacturers stop apps in the background, which can delay alarms. Follow your brand steps once.',
        'சில நிறுவனங்கள் பின்னணி செயலிகளை நிறுத்தும்; அது அலாரங்களைத் தாமதப்படுத்தும். உங்கள் பிராண்டின் படிகளை ஒருமுறை பின்பற்றவும்.',
      );
}
