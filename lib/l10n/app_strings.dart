import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Every word in the game, in English and Arabic.
///
/// The game needs no reading: these are the parents' screens, the spoken
/// labels of the buttons (for screen readers) and the short words under the
/// dress design buttons. The game's name,
/// "Twinkle Doll Dress Up", stays the same in every language.
class AppStrings {
  const AppStrings._(this.languageCode, this._words);

  final String languageCode;
  final Map<String, String> _words;

  static const supportedLocales = [Locale('en'), Locale('ar')];

  static const english = AppStrings._('en', _en);
  static const arabic = AppStrings._('ar', _ar);

  static AppStrings forLocale(Locale locale) =>
      locale.languageCode == 'ar' ? arabic : english;

  /// The strings for the language on screen (English outside the app).
  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings) ?? english;

  static const LocalizationsDelegate<AppStrings> delegate = _Delegate();

  bool get isArabic => languageCode == 'ar';

  String _get(String key) => _words[key] ?? _en[key]!;

  // Game buttons (spoken by screen readers).
  String get appName => 'Twinkle Doll Dress Up';
  String get play => _get('play');
  // The words under the buttons of the dress design screen.
  String get designShape => _get('designShape');
  String get designClose => _get('designClose');
  String get designUndo => _get('designUndo');
  String get designDone => _get('designDone');
  String get brushSmall => _get('brushSmall');
  String get brushMiddle => _get('brushMiddle');
  String get brushBig => _get('brushBig');
  String get toolFill => _get('toolFill');
  String get toolEraser => _get('toolEraser');
  String get decoPattern => _get('decoPattern');
  String get decoSticker => _get('decoSticker');
  String get areaBodice => _get('areaBodice');
  String get areaSkirt => _get('areaSkirt');
  String get areaSleeves => _get('areaSleeves');
  String get areaTrim => _get('areaTrim');
  String get patternDots => _get('patternDots');
  String get patternStars => _get('patternStars');
  String get patternHearts => _get('patternHearts');
  String get patternStripes => _get('patternStripes');
  String get stickerBow => _get('stickerBow');
  String get stickerFlower => _get('stickerFlower');
  String get stickerGem => _get('stickerGem');
  String get stickerLace => _get('stickerLace');
  String get stickerHeart => _get('stickerHeart');
  String get stickerSmaller => _get('stickerSmaller');
  String get stickerBigger => _get('stickerBigger');
  String get stickerRemove => _get('stickerRemove');

  String get close => _get('close');
  String get done => _get('done');
  String get room => _get('room');
  String get dayNight => _get('dayNight');
  String get changeSize => _get('changeSize');
  String get flip => _get('flip');
  String get back => _get('back');
  String get keep => _get('keep');
  String get delete => _get('delete');
  String get myLooks => _get('myLooks');
  String get surpriseMe => _get('surpriseMe');
  String get saveLook => _get('saveLook');
  String get soundOn => _get('soundOn');
  String get soundOff => _get('soundOff');
  String get dance => _get('dance');
  String get pose => _get('pose');
  String get editDoll => _get('editDoll');
  String get newDoll => _get('newDoll');
  String get design => _get('design');
  String get myDesigns => _get('myDesigns');
  String get edit => _get('edit');
  String get paint => _get('paint');
  String get decorate => _get('decorate');
  String get doll => _get('doll');
  String get randomDoll => _get('randomDoll');
  String get activities => _get('activities');
  String get challenge => _get('challenge');
  String get fashionShow => _get('fashionShow');
  String get starShop => _get('starShop');
  String get anotherCard => _get('anotherCard');
  String get start => _get('start');
  String get undoAll => _get('undoAll');
  String get bringItBack => _get('bringItBack');
  String get growBack => _get('growBack');
  String get skip => _get('skip');

  // Parent gate.
  String get parents => _get('parents');
  String get holdForParents => _get('holdForParents');
  String get grownUpsOnly => _get('grownUpsOnly');
  String mathQuestion(int a, int b) =>
      _get('mathQuestion').replaceAll('{a}', '$a').replaceAll('{b}', '$b');
  String get tryAgain => _get('tryAgain');
  String get cancel => _get('cancel');
  String get ok => _get('ok');
  String get clear => _get('clear');

  // Parents' screen.
  String get parentsTitle => _get('parentsTitle');
  String get music => _get('music');
  String get sounds => _get('sounds');
  String get language => _get('language');
  String get phoneLanguage => _get('phoneLanguage');
  String get fewerEffects => _get('fewerEffects');
  String get fewerEffectsHint => _get('fewerEffectsHint');
  String get replayTutorial => _get('replayTutorial');
  String get replayTutorialHint => _get('replayTutorialHint');
  String get resetProgress => _get('resetProgress');
  String get resetProgressHint => _get('resetProgressHint');
  String get resetQuestion => _get('resetQuestion');
  String get resetWarning => _get('resetWarning');
  String get reset => _get('reset');
  String get progressReset => _get('progressReset');
  String get privacyPolicy => _get('privacyPolicy');
  String get privacyPolicyHint => _get('privacyPolicyHint');
  String get noDataPromise => _get('noDataPromise');

  /// The privacy policy, as (heading, text) pairs.
  List<(String, String)> get privacyPolicyText =>
      isArabic ? _privacyAr : _privacyEn;

  /// The only contact address shown in the app.
  static const supportEmail = 'support@dhsinteractive.com';

  static const _en = {
    'designShape': 'Shape',
    'designClose': 'Close',
    'designUndo': 'Undo',
    'designDone': 'Done',
    'brushSmall': 'Small',
    'brushMiddle': 'Middle',
    'brushBig': 'Big',
    'toolFill': 'Fill',
    'toolEraser': 'Eraser',
    'decoPattern': 'Pattern',
    'decoSticker': 'Sticker',
    'areaBodice': 'Top',
    'areaSkirt': 'Skirt',
    'areaSleeves': 'Arms',
    'areaTrim': 'Edge',
    'patternDots': 'Dots',
    'patternStars': 'Stars',
    'patternHearts': 'Hearts',
    'patternStripes': 'Lines',
    'stickerBow': 'Bow',
    'stickerFlower': 'Flower',
    'stickerGem': 'Gem',
    'stickerLace': 'Lace',
    'stickerHeart': 'Heart',
    'stickerSmaller': 'Smaller',
    'stickerBigger': 'Bigger',
    'stickerRemove': 'Remove',
    'play': 'Play',
    'close': 'Close',
    'done': 'Done',
    'room': 'Room',
    'dayNight': 'Day or night',
    'changeSize': 'Bigger or smaller',
    'flip': 'Flip',
    'back': 'Back',
    'keep': 'Keep',
    'delete': 'Delete',
    'myLooks': 'My looks',
    'surpriseMe': 'Surprise me',
    'saveLook': 'Save look',
    'editDoll': 'Change my doll',
    'newDoll': 'New doll',
    'design': 'Design a dress',
    'myDesigns': 'My designs',
    'edit': 'Edit',
    'paint': 'Paint',
    'decorate': 'Decorate',
    'doll': 'Doll',
    'randomDoll': 'Random',
    'soundOn': 'Sound on',
    'soundOff': 'Sound off',
    'dance': 'Dance',
    'pose': 'Pose',
    'activities': 'Activities',
    'challenge': 'Challenge',
    'fashionShow': 'Fashion show',
    'starShop': 'Star Shop',
    'anotherCard': 'Another card',
    'start': 'Start',
    'undoAll': 'Undo all',
    'bringItBack': 'Bring it back',
    'growBack': 'Grow back',
    'skip': 'Skip',
    'parents': 'Parents',
    'holdForParents': 'Parents: hold for 3 seconds',
    'grownUpsOnly': 'For grown-ups',
    'mathQuestion': 'What is {a} × {b}?',
    'tryAgain': 'Not quite. Try this one.',
    'cancel': 'Cancel',
    'ok': 'OK',
    'clear': 'Clear',
    'parentsTitle': 'Parents',
    'music': 'Music',
    'sounds': 'Sound effects',
    'language': 'Language',
    'phoneLanguage': 'Phone language',
    'fewerEffects': 'Fewer effects',
    'fewerEffectsHint':
        'Turns off moving clouds, sparkles and other heavy effects so the '
        'game stays smooth on older phones. Turns on by itself when needed.',
    'replayTutorial': 'Show the how-to-play again',
    'replayTutorialHint': 'The pointing finger shows how to play.',
    'resetProgress': 'Reset progress',
    'resetProgressHint': 'Stars, unlocked items, saved looks, dolls and rooms.',
    'resetQuestion': 'Reset all progress?',
    'resetWarning':
        'This removes all stars, Star Shop items and saved looks on this '
        'device. It cannot be undone.',
    'reset': 'Reset',
    'progressReset': 'Progress was reset.',
    'privacyPolicy': 'Privacy policy',
    'privacyPolicyHint': 'This game collects no data.',
    'noDataPromise':
        'No ads. No in-app purchases. No data collected. No internet needed.',
  };

  static const _ar = {
    'designShape': 'شكل',
    'designClose': 'خروج',
    'designUndo': 'تراجع',
    'designDone': 'تم',
    'brushSmall': 'صغير',
    'brushMiddle': 'وسط',
    'brushBig': 'كبير',
    'toolFill': 'املئي',
    'toolEraser': 'ممحاة',
    'decoPattern': 'نقشة',
    'decoSticker': 'ملصق',
    'areaBodice': 'فوق',
    'areaSkirt': 'تنورة',
    'areaSleeves': 'أكمام',
    'areaTrim': 'طرف',
    'patternDots': 'نقط',
    'patternStars': 'نجوم',
    'patternHearts': 'قلوب',
    'patternStripes': 'خطوط',
    'stickerBow': 'فيونكة',
    'stickerFlower': 'وردة',
    'stickerGem': 'جوهرة',
    'stickerLace': 'دانتيل',
    'stickerHeart': 'قلب',
    'stickerSmaller': 'أصغر',
    'stickerBigger': 'أكبر',
    'stickerRemove': 'حذف',
    'play': 'العب',
    'close': 'إغلاق',
    'done': 'تم',
    'room': 'الغرفة',
    'dayNight': 'نهار أو ليل',
    'changeSize': 'أكبر أو أصغر',
    'flip': 'اقلب',
    'back': 'رجوع',
    'keep': 'احتفظ',
    'delete': 'حذف',
    'myLooks': 'إطلالاتي',
    'surpriseMe': 'فاجئني',
    'saveLook': 'احفظ الإطلالة',
    'editDoll': 'غيّري دميتي',
    'newDoll': 'دمية جديدة',
    'design': 'صمّمي فستاناً',
    'myDesigns': 'تصاميمي',
    'edit': 'تعديل',
    'paint': 'تلوين',
    'decorate': 'تزيين',
    'doll': 'دمية',
    'randomDoll': 'عشوائي',
    'soundOn': 'الصوت يعمل',
    'soundOff': 'الصوت مغلق',
    'dance': 'رقص',
    'pose': 'وضعية',
    'activities': 'أنشطة',
    'challenge': 'تحدٍّ',
    'fashionShow': 'عرض الأزياء',
    'starShop': 'متجر النجوم',
    'anotherCard': 'بطاقة أخرى',
    'start': 'ابدأ',
    'undoAll': 'امسح الكل',
    'bringItBack': 'أرجعه',
    'growBack': 'طوّل الشعر',
    'skip': 'تخطَّ',
    'parents': 'الوالدان',
    'holdForParents': 'للوالدين: اضغط مطولًا 3 ثوانٍ',
    'grownUpsOnly': 'للكبار فقط',
    'mathQuestion': 'كم يساوي {a} × {b}؟',
    'tryAgain': 'ليست صحيحة. جرّب هذه.',
    'cancel': 'إلغاء',
    'ok': 'موافق',
    'clear': 'مسح',
    'parentsTitle': 'إعدادات الوالدين',
    'music': 'الموسيقى',
    'sounds': 'المؤثرات الصوتية',
    'language': 'اللغة',
    'phoneLanguage': 'لغة الهاتف',
    'fewerEffects': 'مؤثرات أقل',
    'fewerEffectsHint':
        'يوقف حركة السحب واللمعان والمؤثرات الثقيلة الأخرى لتبقى اللعبة '
        'سلسة على الهواتف القديمة. يعمل تلقائيًا عند الحاجة.',
    'replayTutorial': 'اعرض طريقة اللعب مرة أخرى',
    'replayTutorialHint': 'إصبع يشير ويوضح طريقة اللعب.',
    'resetProgress': 'إعادة ضبط التقدم',
    'resetProgressHint':
        'النجوم والعناصر المفتوحة والإطلالات المحفوظة والدمى والغرف.',
    'resetQuestion': 'إعادة ضبط كل التقدم؟',
    'resetWarning':
        'سيؤدي هذا إلى حذف كل النجوم وعناصر متجر النجوم والإطلالات المحفوظة '
        'على هذا الجهاز. لا يمكن التراجع عن ذلك.',
    'reset': 'إعادة ضبط',
    'progressReset': 'تمت إعادة ضبط التقدم.',
    'privacyPolicy': 'سياسة الخصوصية',
    'privacyPolicyHint': 'هذه اللعبة لا تجمع أي بيانات.',
    'noDataPromise':
        'بلا إعلانات. بلا مشتريات داخل التطبيق. لا نجمع أي بيانات. لا تحتاج إلى إنترنت.',
  };

  static const _privacyEn = [
    (
      'Summary',
      'Twinkle Doll Dress Up does not collect, store on a server, or share any '
          'personal information or any other data. It has no ads, no '
          'analytics, no in-app purchases, no accounts and no links to '
          'websites or other apps.',
    ),
    (
      'What stays on the device',
      'The game remembers its own progress on the phone or tablet only: '
          'stars, unlocked Star Shop items, saved looks and settings such as '
          'music, sounds and language. We never receive it. Note: Android '
          'backup may copy this saved game to your Google account or to a '
          'new phone. Deleting the app, or "Reset progress" in the '
          'parents\' screen, removes it from the device.',
    ),
    (
      'Permissions',
      'The Android app asks for no permissions. It does not use the '
          'internet, camera, microphone, location, contacts or photos.',
    ),
    (
      'Children',
      'The game is made for young children and follows the Google Play '
          'Families policy. Because no data is collected, no data from '
          'children is collected.',
    ),
    (
      'Changes and contact',
      'If this policy ever changes, the new version will be published at '
          'the same web address. Questions: please write to '
          'support@dhsinteractive.com.',
    ),
  ];

  static const _privacyAr = [
    (
      'ملخص',
      'لعبة Twinkle Doll Dress Up لا تجمع أي معلومات شخصية أو أي بيانات أخرى، ولا '
          'تحفظها على أي خادم، ولا تشاركها مع أحد. لا توجد فيها إعلانات ولا '
          'أدوات تحليل ولا مشتريات داخل التطبيق ولا حسابات ولا روابط لمواقع '
          'أو تطبيقات أخرى.',
    ),
    (
      'ما يبقى على الجهاز',
      'تحفظ اللعبة تقدمها على الهاتف أو الجهاز اللوحي فقط: النجوم، وعناصر '
          'متجر النجوم المفتوحة، والإطلالات المحفوظة، والإعدادات مثل '
          'الموسيقى والأصوات واللغة. لا نستلم أي شيء من ذلك. تنبيه: قد ينسخ '
          'النسخ الاحتياطي في أندرويد هذه اللعبة المحفوظة إلى حسابك في '
          'Google أو إلى هاتف جديد. حذف اللعبة، أو "إعادة ضبط التقدم" في '
          'إعدادات الوالدين، يزيلها من الجهاز.',
    ),
    (
      'الأذونات',
      'تطبيق أندرويد لا يطلب أي أذونات. لا يستخدم الإنترنت ولا الكاميرا ولا '
          'الميكروفون ولا الموقع ولا جهات الاتصال ولا الصور.',
    ),
    (
      'الأطفال',
      'اللعبة مصممة للأطفال الصغار وتتبع سياسة العائلات في \u2066Google Play\u2069. '
          'وبما أنه لا يتم جمع أي بيانات، فلا يتم جمع أي بيانات من الأطفال.',
    ),
    (
      'التغييرات والتواصل',
      'إذا تغيرت هذه السياسة، فسيُنشر الإصدار الجديد على العنوان نفسه. '
          'للأسئلة: يرجى مراسلتنا على '
          // Kept in one left-to-right piece inside the Arabic sentence.
          '\u2066support@dhsinteractive.com\u2069.',
    ),
  ];

  /// Every key, so tests can check both languages are complete.
  @visibleForTesting
  static Map<String, String> wordsOf(String languageCode) =>
      languageCode == 'ar' ? _ar : _en;
}

class _Delegate extends LocalizationsDelegate<AppStrings> {
  const _Delegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture(AppStrings.forLocale(locale));

  @override
  bool shouldReload(_Delegate old) => false;
}
