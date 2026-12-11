// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'حلول ألمانيا';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navSettings => 'حسابي';

  @override
  String get homeHello => 'أهلاً 👋';

  @override
  String get homeDirectorySection => 'دليل لايبزيغ';

  @override
  String get serviceArrange => 'احجزلي موعد';

  @override
  String get privateOfficeNote => 'حلول مكتب خاص، مو دائرة رسمية.';

  @override
  String get catDoctor => 'دكاترة';

  @override
  String get catDentist => 'أطباء أسنان';

  @override
  String get catPsy => 'معالجين نفسيين';

  @override
  String get catLawyer => 'محامين';

  @override
  String get catTax => 'مستشارين ضرايب';

  @override
  String get catAll => 'الكل';

  @override
  String get directorySearchHint => 'دوّر بالاسم أو الشارع أو الرمز البريدي';

  @override
  String directoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نتيجة',
      many: '$count نتيجة',
      few: '$count نتائج',
      two: 'نتيجتين',
      one: 'نتيجة وحدة',
      zero: 'ما في نتائج',
    );
    return '$_temp0';
  }

  @override
  String get directoryEmpty => 'ما لقينا شي. جرّب كلمة تانية.';

  @override
  String get openInMaps => 'افتح بالخريطة';

  @override
  String get website => 'الموقع';

  @override
  String get osmAttribution =>
      'بيانات الدليل: © OpenStreetMap contributors (ODbL) · Overture Maps Foundation (CDLA-Permissive-2.0)';

  @override
  String get errorTitle => 'صار خطأ';

  @override
  String get retry => 'جرّب مرة تانية';

  @override
  String get couldNotOpenLink => 'ما قدرنا نفتح الرابط.';

  @override
  String version(String v) {
    return 'النسخة $v';
  }

  @override
  String get brandA => 'حلول';

  @override
  String get brandB => 'ألمانيا';

  @override
  String get consultSub => 'بالمكتب أو مكالمة بالتطبيق';

  @override
  String get socialNote =>
      'حلول مكتب خاص وليس دائرة رسمية، ويقدّم خدمات اجتماعية وإدارية وتنظيمية فقط.';

  @override
  String get navRequests => 'طلباتي';

  @override
  String get newRequest => 'طلب جديد';

  @override
  String get reqKind => 'شو نوع الطلب؟';

  @override
  String get kindLetter => 'وصلني بوست';

  @override
  String get kindApplication => 'بدي عبّي طلب أو معاملة';

  @override
  String get kindOther => 'شي تاني';

  @override
  String get reqTitle => 'عنوان قصير';

  @override
  String get reqTitleHint => 'مثلاً: بوست من الجوب سنتر';

  @override
  String get reqDetails => 'احكيلنا شو القصة';

  @override
  String get reqDetailsHint => 'شو وصلك، وكيف بنقدر نساعدك؟';

  @override
  String get reqDeadline => 'في مهلة؟';

  @override
  String get reqUrgent => 'مستعجل';

  @override
  String get reqUrgentSub => 'منرد بنفس اليوم إذا بعتّ قبل الساعة 12';

  @override
  String get send => 'ابعت';

  @override
  String get required => 'هالخانة لازمة';

  @override
  String get reqSent => 'وصل طلبك ✓';

  @override
  String get reqEmpty => 'لسّا ما بعتّ ولا طلب.';

  @override
  String get reqLocalNote =>
      'نسخة تجريبية: الطلب محفوظ على جهازك، ولسّا ما بيوصل للمكتب.';

  @override
  String get stepReceived => 'وصل';

  @override
  String get stepReviewing => 'عم نراجع';

  @override
  String get stepWorking => 'عم نشتغل';

  @override
  String get stepDone => 'جاهز';

  @override
  String replyBy(String date) {
    return 'منرد عليك لحد $date';
  }

  @override
  String deadlineDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'باقي $days يوم',
      many: 'باقي $days يوم',
      few: 'باقي $days أيام',
      two: 'باقي يومين',
      one: 'باقي يوم واحد',
      zero: 'المهلة اليوم',
    );
    return '$_temp0';
  }

  @override
  String get deadlineOver => 'المهلة خلصت';

  @override
  String deadlineLabel(String date) {
    return 'المهلة: $date';
  }

  @override
  String sentOn(String date) {
    return 'انبعت $date';
  }

  @override
  String get pickDate => 'اختار التاريخ';

  @override
  String get urgentTag => 'مستعجل';

  @override
  String get freeHelp =>
      'بدك مساعدة ببلاش؟ في استشارة هجرة مجانية من جهات رسمية (MBE)، مثلاً أونلاين عن طريق mbeon.de';

  @override
  String get language => 'اللغة';

  @override
  String get consultTitle => 'احجز استشارة';

  @override
  String get consultantRole => 'أخصائي تربوي واجتماعي ووصي قانوني';

  @override
  String get consultantStudy => 'خريج جامعة HTWK لايبزيغ';

  @override
  String consultantYears(int years) {
    return 'خبرة $years سنوات بألمانيا';
  }

  @override
  String get consultHow => 'كيف بدك الاستشارة؟';

  @override
  String get modeOffice => 'بالمكتب';

  @override
  String get modeOfficeSub => 'Eisenbahnstr. 106، لايبزيغ';

  @override
  String get modeCall => 'مكالمة بالتطبيق';

  @override
  String get modeCallSub => 'من البيت، صوت';

  @override
  String get consultLength => 'قديش المدة؟';

  @override
  String minutes(int m) {
    return '$m دقيقة';
  }

  @override
  String get consultTopic => 'شو الموضوع؟';

  @override
  String get consultDay => 'أي يوم؟';

  @override
  String get consultOtherDay => 'تاريخ تاني';

  @override
  String get consultTime => 'أي ساعة؟';

  @override
  String get noSlots => 'ما في مواعيد فاضية بهاليوم. جرّب يوم تاني.';

  @override
  String get summary => 'الملخص';

  @override
  String get total => 'المبلغ';

  @override
  String get bookAndPay => 'احجز';

  @override
  String get payNote =>
      'الدفع الأونلاين لسّا مو شغّال بالنسخة التجريبية، والموعد بينحفظ. إذا ألغيت إنت ما في استرجاع، وإذا ألغى المكتب بيرجعلك المبلغ كامل.';

  @override
  String get bookingSaved => 'انحفظ الموعد ✓';

  @override
  String get myBookings => 'مواعيدي';

  @override
  String get myRequests => 'طلباتي';

  @override
  String get statusAwaitingPayment => 'بانتظار الدفع';

  @override
  String get statusConfirmed => 'مؤكَّد';

  @override
  String get statusCancelled => 'ملغى';

  @override
  String get pickAll => 'اختار المدة والموضوع والساعة';

  @override
  String get topic_sozial => 'استشارة اجتماعية عامة';

  @override
  String get topic_jc => 'الجوب سنتر وبوست الجوب سنتر';

  @override
  String get topic_kg => 'كيندرغيلد، إلترنغيلد، فونغيلد';

  @override
  String get topic_aufenthalt => 'الإقامة وتجديدها';

  @override
  String get topic_nieder => 'الإقامة الدائمة';

  @override
  String get topic_einb => 'الجنسية الألمانية';

  @override
  String get topic_heirat => 'الزواج بألمانيا';

  @override
  String get topic_scheidung => 'الطلاق';

  @override
  String get topic_unterhalt => 'النفقة';

  @override
  String get topic_arbeit => 'الشغل ومشاكل الشغل';

  @override
  String get topic_vertrag => 'العقود (موبايل، نت، تأمين، نادي)';

  @override
  String get topic_schule => 'الروضة والمدرسة';

  @override
  String get topic_miete => 'البيت والإيجار';

  @override
  String get topic_kk => 'التأمين الصحي والتقاعد';

  @override
  String get topic_pflege => 'الرعاية والإعاقة';

  @override
  String get topic_schulden => 'ديون وإنكاسو';

  @override
  String get topic_other => 'موضوع تاني';

  @override
  String get deadlineYes => 'إيه، في مهلة';

  @override
  String get deadlineNo => 'لا، أو ما بعرف';

  @override
  String get in1w => 'بعد أسبوع';

  @override
  String get in2w => 'بعد أسبوعين';

  @override
  String get in1m => 'بعد شهر';

  @override
  String get deadlineHint =>
      'المهلة مكتوبة عادةً بالبوست جنب «Frist» أو «bis zum».';

  @override
  String get arrTitle => 'احجزلي موعد';

  @override
  String get arrIntro =>
      'ما لازم تعرف الدكتور أو المحامي. احكيلنا شو بدك ووين، ونحنا منتصل ومنحجزلك أول موعد مناسب ضمن الأوقات يلي بتختارها، وبنبلّغك.';

  @override
  String get arrCat => 'عند مين؟';

  @override
  String get arrSpec => 'الاختصاص';

  @override
  String get arrSpecAny => 'ما بعرف / عام';

  @override
  String get arrCity => 'المدينة';

  @override
  String get arrPlz => 'الرمز البريدي';

  @override
  String get arrPlzHint => 'اختياري';

  @override
  String get arrPlzBad => 'الرمز البريدي 5 أرقام';

  @override
  String get arrLang => 'لغة الدكتور أو المحامي';

  @override
  String get arrLangAr => 'يحكي عربي إذا ممكن';

  @override
  String get arrLangAny => 'ما بتفرق';

  @override
  String get arrIns => 'التأمين الصحي';

  @override
  String get insPublic => 'حكومي';

  @override
  String get insPrivate => 'خاص';

  @override
  String get arrRef => 'تحويلة من الدكتور (Überweisung)';

  @override
  String get refHave => 'عندي';

  @override
  String get refLater => 'رح ابعتها بعدين';

  @override
  String get refNo => 'ما في داعي';

  @override
  String get refNote =>
      'أغلب أطباء الاختصاص بيطلبوا تحويلة من طبيب العائلة، وبعضهن ما بيطلبوها. إذا عندك وحدة صوّرها أو ارفعها. وإذا رح تبعتها بعدين، منبلّش ندوّر لما توصلنا.';

  @override
  String get arrWhy => 'شو المشكلة باختصار؟';

  @override
  String get arrWhyHint =>
      'مثلاً: وجع بالركبة من شهرين / بدي محامي لمخالفة سير';

  @override
  String get arrUrg => 'قديش مستعجل؟';

  @override
  String get urgNormal => 'عادي';

  @override
  String get urgUrgent => 'مستعجل (خلال 7 أيام)';

  @override
  String get arrWin => 'أوقات بتناسبك';

  @override
  String get winMorning => 'الصبح';

  @override
  String get winAfternoon => 'بعد الظهر';

  @override
  String get winAny => 'أي وقت';

  @override
  String get arrAvoid => 'أيام أو أوقات ما بتقدر فيها (اختياري)';

  @override
  String get arrAvoidHint => 'مثلاً: يوم الأربعاء كلّو، أو بعد الساعة 3 لا';

  @override
  String get arrAlt => 'إذا ما في موعد قريب؟';

  @override
  String get altOnlyThis => 'بس بمنطقتي';

  @override
  String get altSameNearby => 'نفس الاختصاص بمكان قريب';

  @override
  String get altEarliest => 'أقرب موعد بأي مكان مناسب';

  @override
  String get arrFeeTitle => 'رسوم ترتيب الموعد';

  @override
  String get arrFeeNote =>
      'بتدفع بس إذا لقينالك موعد. إذا ما لقينا، ما بتدفع شي.';

  @override
  String get tip116117 =>
      'نصيحة: للأطباء المختصين في خدمة المواعيد الرسمية 116117، بتعطي موعد خلال 4 أسابيع إذا التحويلة فيها رمز استعجال. منقدر نستعملها إلك.';

  @override
  String get tipBeratungshilfe =>
      'نصيحة: إذا دخلك قليل، فيك تطلب ورقة Beratungshilfeschein من المحكمة، وبتغطي أغلب تكلفة المحامي. منساعدك فيها.';

  @override
  String get arrConsentBook =>
      'بفوّض مكتب حلول يحجزلي موعد باسمي ضمن الأوقات يلي اخترتها، ويعطي العيادة أو المكتب بس: اسمي، تاريخ ميلادي، تأميني، رقم تلفوني وسبب الموعد.';

  @override
  String get arrConsentFee =>
      'بعرف إنو بدفع رسوم الترتيب بس إذا انحجز الموعد. إذا ما قدرت روح، بلغي الموعد بنفسي قبل 24 ساعة على الأقل (بعض العيادات بتطلب رسوم غياب).';

  @override
  String get arrConsentsMissing => 'لازم توافق على النقطتين تحت';

  @override
  String get arrSent => 'وصلنا طلبك. رح نبلّغك أول ما ينحجز الموعد.';

  @override
  String get arrSentRef => 'وصلنا طلبك. ابعتلنا التحويلة لنبلش ندوّر.';

  @override
  String get myArranged => 'مواعيد طلبت نحجزها';

  @override
  String get arrStSearching => 'عم ندوّر';

  @override
  String get arrStWaitingDocs => 'ناطرين التحويلة';

  @override
  String get arrStBooked => 'انحجز';

  @override
  String get arrStNotFound => 'ما لقينا';

  @override
  String get arrStCancelled => 'ملغى';

  @override
  String arrFeeOnSuccess(String fee) {
    return '$fee بس إذا انحجز';
  }

  @override
  String get spec_general => 'دكتور عام';

  @override
  String get spec_internal => 'داخلية';

  @override
  String get spec_ortho => 'عظمية';

  @override
  String get spec_gyn => 'نسائية';

  @override
  String get spec_kids => 'أطفال';

  @override
  String get spec_psychiatry => 'نفسية وأعصاب';

  @override
  String get spec_eye => 'عيون';

  @override
  String get spec_ent => 'أنف أذن حنجرة';

  @override
  String get spec_skin => 'جلدية';

  @override
  String get spec_uro => 'مسالك بولية';

  @override
  String get spec_surgery => 'جراحة';

  @override
  String get spec_radio => 'أشعة';

  @override
  String get spec_family => 'عائلي وطلاق';

  @override
  String get spec_criminal => 'جنائي';

  @override
  String get spec_asylum => 'لجوء وإقامة';

  @override
  String get spec_labour => 'عمل';

  @override
  String get spec_rent => 'إيجار وسكن';

  @override
  String get spec_social => 'جوب سنتر وسوسيال';

  @override
  String get spec_traffic => 'سير';

  @override
  String get spec_inherit => 'ورثة';

  @override
  String get spec_business => 'شركات وعقود';

  @override
  String get arrFillMissing =>
      'في خانات ناقصة، نقلناك لأول وحدة منهن (باللون الأحمر).';

  @override
  String get profileTitle => 'معلوماتي';

  @override
  String get profileSub => 'الاسم، تاريخ الميلاد، التلفون، التأمين';

  @override
  String get profileIntro =>
      'منحتاج هالمعلومات لنحجزلك مواعيد باسمك. بتعبّيها مرة وحدة، وفيك تعدّلها أي وقت.';

  @override
  String get profileName => 'الاسم الكامل (متل الهوية)';

  @override
  String get profileNameHint => 'مثلاً: Ahmad Al Ali';

  @override
  String get profileNameBad => 'اكتب الاسم والكنية';

  @override
  String get profileBirth => 'تاريخ الميلاد';

  @override
  String get profilePhone => 'رقم التلفون';

  @override
  String get profilePhoneBad => 'رقم التلفون مو صحيح';

  @override
  String get profilePrivacy =>
      'منعطي العيادة أو المكتب بس هالمعلومات وسبب الموعد، وما منعطيها لحدا تاني.';

  @override
  String get profileSave => 'احفظ';

  @override
  String get profileSaved => 'انحفظت معلوماتك';

  @override
  String get profileEdit => 'عدّل';

  @override
  String get profileFill => 'عبّي معلوماتي';

  @override
  String get arrWho => 'منحجز باسم';

  @override
  String get arrNeedProfile =>
      'لنحجزلك باسمك لازم نعرف اسمك الكامل وتاريخ ميلادك ورقم تلفونك.';

  @override
  String get consultantName => 'مالك العبدالله';

  @override
  String get attTitle => 'المرفقات';

  @override
  String get attAdd => 'ضيف صورة أو ملف';

  @override
  String attHint(int n) {
    return 'صوّر الورقة كاملة وواضحة. لحد $n ملفات، كل ملف لحد 3 ميغا.';
  }

  @override
  String attTooMany(int n) {
    return 'بتقدر تبعت $n ملفات بس.';
  }

  @override
  String get attTooBig => 'الملف أكبر من 3 ميغا. صوّرو أصغر أو ابعتو PDF أصغر.';

  @override
  String get attWrongType => 'بس صور أو ملفات PDF.';

  @override
  String get attStorageFull => 'ما في محل كافي على الجهاز. جرّب ملف أصغر.';

  @override
  String get attRemove => 'شيل';

  @override
  String sizeKb(String n) {
    return '$n كيلو';
  }

  @override
  String sizeMb(String n) {
    return '$n ميغا';
  }

  @override
  String get refUpload => 'صوّر التحويلة أو ارفعها';

  @override
  String get refFileMissing => 'صوّر التحويلة (Überweisung) أو ارفعها.';

  @override
  String get refUploaded => 'وصلت الإحالة. هلّق منبلّش ندوّر على موعد.';

  @override
  String get scanBtn => 'صوّر بالسكانر';

  @override
  String get scanTitle => 'سكانر الأوراق';

  @override
  String get scanTip =>
      'صوّر كل صفحة لحال، على طاولة غامقة وبضو منيح. منقصّ الورقة ومنوضّحها ومنعملها ملف PDF واحد.';

  @override
  String get scanCamera => 'صوّر صفحة';

  @override
  String get scanGallery => 'من الصور';

  @override
  String scanPage(int n) {
    return 'صفحة $n';
  }

  @override
  String get scanDone => 'خلصت، اعمل PDF';

  @override
  String get scanWorking => 'لحظة، عم نجهّز الصفحات…';

  @override
  String get scanEmpty => 'لسّا ما صوّرت ولا صفحة.';

  @override
  String get scanFail => 'ما قدرنا نفتح الصورة. جرّب مرة تانية.';

  @override
  String scanMax(int n) {
    return 'لحد $n صفحات بس.';
  }

  @override
  String get navChat => 'الرسائل';

  @override
  String get chatTitle => 'مكتب حلول';

  @override
  String get chatSub => 'للأسئلة العامة · منرد بأوقات الدوام';

  @override
  String get chatLocalNote =>
      'نسخة تجريبية: الرسائل محفوظة على جهازك، ولسّا ما بتوصل للمكتب.';

  @override
  String get chatEmpty =>
      'اكتبلنا سؤالك، أو صوّر البوست وابعتو.\nمنرد عليك بأوقات الدوام.';

  @override
  String get chatHint => 'اكتب رسالتك…';

  @override
  String get arabicSpeaks => 'بيحكي عربي';

  @override
  String get directoryArabicEmpty =>
      'لسّا ما سجّلنا مين بيحكي عربي. المكتب عم يتأكد ويضيفهم.';

  @override
  String get bookViaHulul => 'احجزلي عن طريق حلول';

  @override
  String get arrWishedPlace => 'بدك موعد عند:';

  @override
  String get copy => 'انسخ';

  @override
  String get copied => 'انسخ ✓';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'احذف';

  @override
  String get save => 'احفظ';

  @override
  String get navWallet => 'أوراقي';

  @override
  String get walletTitle => 'أوراقي المهمة';

  @override
  String get walletNote =>
      'هون بتحفظ أوراقك المهمة: الإقامة، الجواز، كرت التأمين، وأوراق العيلة. محفوظة على جهازك ومقفولة برمز إلك إنت. المكتب بيشوف بس اللي إنت بتبعتلو ياه بزر «ابعت للمكتب»، مشان يقدر يعبّيلك طلباتك.';

  @override
  String get walletOpenNote =>
      'بتنقفل لحالها بعد دقيقتين بلا لمس، أو لما تطلع من التطبيق.';

  @override
  String get walletLock => 'اقفل';

  @override
  String get walletOpen => 'افتح';

  @override
  String get walletAdd => 'ضيف ورقة';

  @override
  String get walletEdit => 'عدّل الورقة';

  @override
  String get walletMe => 'أنا';

  @override
  String get walletSaved => 'انحفظت الورقة ✓';

  @override
  String get walletDeleteQ => 'بدك تحذف هالورقة؟';

  @override
  String get walletDeleteNote => 'الورقة وصورها بتنحذف من الجهاز، وما بترجع.';

  @override
  String get walletConsent =>
      'بوافق إنو تنحفظ أوراقي (فيها معلومات حساسة متل الإقامة والصحة) على هالجهاز.';

  @override
  String get walletConsentNeeded => 'لازم توافق أول.';

  @override
  String get pinPick => 'اختار رمز من 6 أرقام لتقفل فيه أوراقك:';

  @override
  String get pinNew => 'الرمز';

  @override
  String get pinAgain => 'الرمز مرة تانية';

  @override
  String get pinSave => 'احفظ الرمز وافتح';

  @override
  String get pinSixDigits => 'الرمز لازم يكون 6 أرقام.';

  @override
  String get pinNotSame => 'المرتين مو متل بعض.';

  @override
  String get pinForgetNote =>
      'احفظ الرمز منيح. إذا نسيتو، ما حدا بيقدر يفتح الأوراق.';

  @override
  String get pinAsk => 'اكتب الرمز';

  @override
  String pinWrong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'الرمز غلط. بقيلك $n محاولات.',
      one: 'الرمز غلط. بقيلك محاولة وحدة.',
    );
    return '$_temp0';
  }

  @override
  String pinWait(String time) {
    return 'غلطت 5 مرات. جرّب بعد الساعة $time.';
  }

  @override
  String get wdType => 'شو نوع الورقة؟';

  @override
  String get wdResidence => 'الإقامة';

  @override
  String get wdPassport => 'الجواز';

  @override
  String get wdIdCard => 'الهوية';

  @override
  String get wdHealthCard => 'كرت التأمين';

  @override
  String get wdBirth => 'شهادة ميلاد';

  @override
  String get wdMarriage => 'عقد زواج';

  @override
  String get wdSchool => 'شهادة مدرسة';

  @override
  String get wdOther => 'ورقة تانية';

  @override
  String get wdPerson => 'لمين الورقة؟';

  @override
  String get wdNumber => 'رقم الورقة (إذا في)';

  @override
  String get wdNumberHint => 'متلاً رقم الجواز';

  @override
  String get wdExpiry => 'لإيمتى صالحة؟';

  @override
  String get wdExpiryPick => 'اختار التاريخ';

  @override
  String get wdExpiryNote => 'منبّهك قبل 90 يوم من انتهائها.';

  @override
  String get wdFiles => 'صور الورقة';

  @override
  String get wdNote => 'ملاحظة';

  @override
  String expExpired(String date) {
    return 'خلصت $date';
  }

  @override
  String expSoon(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'بتخلص بعد $n يوم',
      one: 'بتخلص بكرا',
      zero: 'بتخلص اليوم',
    );
    return '$_temp0';
  }

  @override
  String expUntil(String date) {
    return 'صالحة لـ $date';
  }

  @override
  String get renewHelp => 'ساعدني بالتجديد';

  @override
  String renewTitle(String doc) {
    return 'تجديد $doc';
  }

  @override
  String renewDetails(String date) {
    return 'بدي ساعدوني بتجديد هالورقة. بتخلص بـ $date. شو الأوراق اللي لازم جهّزها؟';
  }

  @override
  String get chatMicDenied =>
      'ما في إذن للمايك. اسمح للتطبيق يستعمل المايك من الإعدادات.';

  @override
  String get cardTitle => 'بطاقتي';

  @override
  String get cardNote =>
      'كل رقم جنبو اسم الجهة تبعو، بالعربي والألماني متل ما بيطلبوه بالأوراق. اكبس على أي رقم لتنسخو.';

  @override
  String get cardFromProfile =>
      'الاسم والتلفون والتأمين من «معلوماتي». اكبس لتعدّلن';

  @override
  String get cardCopyAll => 'انسخ الكل بالألماني';

  @override
  String get cardPdf => 'PDF بالألماني';

  @override
  String get cardBadFormat => 'الصيغة مو مظبوطة. راجع الرقم.';

  @override
  String get cardName => 'الاسم الكامل';

  @override
  String get cardBirth => 'تاريخ الميلاد';

  @override
  String get cardPhone => 'التلفون';

  @override
  String get cardInsurer => 'شركة التأمين الصحي';

  @override
  String get cardKvnr => 'رقم التأمين الصحي';

  @override
  String get cardAddress => 'الشارع ورقم البيت';

  @override
  String get cardEmail => 'الإيميل';

  @override
  String get cardFamily => 'الحالة الاجتماعية';

  @override
  String get cardSteuer => 'الرقم الضريبي (11 رقم)';

  @override
  String get cardRv => 'رقم التقاعد';

  @override
  String get cardIban => 'رقم الحساب البنكي IBAN';

  @override
  String get cardBg => 'رقم الجوب سنتر';

  @override
  String get cardKg => 'رقم الكيندرغيلد';

  @override
  String get cardWg => 'رقم ملف الفونغيلد';

  @override
  String get cardAbh => 'رقم ملفك عند دائرة الأجانب';

  @override
  String get planTitle => 'الاشتراك';

  @override
  String get planTile => 'اشتراك حلول';

  @override
  String get planTileSub => 'كل أوراقك علينا، مع استشارات كل شهر';

  @override
  String get planHero => 'اشتراك حلول';

  @override
  String get planHeroSub => 'كل أوراقك الرسمية علينا، إلك ولعيلتك.';

  @override
  String get planInc1 => 'كل البوستات والمعاملات الإدارية الرسمية';

  @override
  String get planInc2 =>
      'استشارات صوتية بالتطبيق: بتبعت رسالة صوتية ومنرد عليك';

  @override
  String get planInc4 => 'ترتيب مواعيد الدكتور والمحامي بلا رسوم';

  @override
  String get planPeople => 'كم شخص بالاشتراك؟';

  @override
  String planPeopleCount(int n, int m) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'إنت + $m من العيلة',
      two: 'إنت + فرد من العيلة',
      one: 'إنت لحالك',
    );
    return '$_temp0';
  }

  @override
  String planPeopleSub(String base, String member) {
    return 'أول شخص $base، وكل فرد زيادة $member';
  }

  @override
  String get planHowPay => 'كيف بدك تدفع؟';

  @override
  String get planMonthly => 'شهري';

  @override
  String get planYearly => 'سنوي';

  @override
  String get planPerMonth => 'بالشهر';

  @override
  String get planPerYear => 'بالسنة، دفعة وحدة';

  @override
  String planSave(String amount) {
    return 'وفّر $amount';
  }

  @override
  String planOfferSoon(String offer, String price) {
    return 'عرض الإطلاق: إذا اشتركت شهري بين 1/1/2027 و31/1/2027، أول شهر بـ $offer بدل $price.';
  }

  @override
  String planOfferNow(String amount) {
    return 'عرض الإطلاق شغّال: أول شهر أرخص بـ $amount.';
  }

  @override
  String get planFirstPay => 'أول دفعة';

  @override
  String planThenMonthly(String price) {
    return 'بعدين $price كل شهر. أقل مدة 3 شهور، وبعدها بتوقفو بأي وقت لآخر الشهر.';
  }

  @override
  String planThenYearly(String price) {
    return 'بعد السنة بيصير شهري ($price بالشهر)، إلا إذا وقفتو.';
  }

  @override
  String get planRuleMonthly =>
      'الشهري: أقل مدة 3 شهور، وبعدها بتوقفو بأي وقت لآخر الشهر.';

  @override
  String get planRuleYearly =>
      'السنوي: بتدفعو مرة وحدة، وبعد مهلة التراجع (14 يوم) ما بيرجع المبلغ.';

  @override
  String get planRuleWiderruf =>
      'خلال 14 يوم من الاشتراك فيك تتراجع، وبيرجعلك المبلغ ناقص الخدمات اللي استعملتها.';

  @override
  String get planRuleUnpaid =>
      'إذا ما انْدفع الاشتراك، بتوقف الخدمات، بس «أوراقي» بتضل مفتوحة إلك.';

  @override
  String get planSoon => 'الاشتراك بيفتح مع الإطلاق';

  @override
  String get planSoonNote =>
      'الدفع لسّا مو جاهز. بيشتغل مع إطلاق التطبيق بـ 1.1.2027.';

  @override
  String get remTitle => 'ذكّرني بانتهاء الأوراق';

  @override
  String get remSub =>
      'قبل 6 شهور، 3 شهور، شهر، أسبوع، وبيوم الانتهاء. التنبيه ما بيذكر اسم الورقة.';

  @override
  String get remWeb =>
      'التنبيهات عالموبايل بتشتغل بنسخة التطبيق. هون بتشوف التنبيه جوّا «أوراقي» وبالرئيسية.';

  @override
  String get remDenied => 'ما في إذن للتنبيهات. اسمح فيها من إعدادات الموبايل.';

  @override
  String get notifTitle => 'تذكير من حلول';

  @override
  String notifBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'في ورقة من أوراقك بتخلص بعد $n يوم. افتح «أوراقي» لتجددها بوقتها.',
      zero: 'في ورقة من أوراقك بتخلص اليوم. افتح «أوراقي».',
    );
    return '$_temp0';
  }

  @override
  String get homePapersWarn => 'في ورقة من أوراقك قرّبت تخلص. اكبس لتشوف.';

  @override
  String get famAdd => 'ضيف فرد من العيلة';

  @override
  String get famEdit => 'عدّل معلومات الفرد';

  @override
  String get famName => 'الاسم';

  @override
  String get famNameHint => 'الاسم متل ما هو بالجواز';

  @override
  String get famRelation => 'شو بيقربلك؟';

  @override
  String get famBirth => 'تاريخ الميلاد';

  @override
  String famDeleteQ(String name) {
    return 'بدك تحذف ملف $name؟';
  }

  @override
  String get famDeleteNote =>
      'رح تنحذف معلوماتو وكل أوراقه من الجهاز، وما بترجع.';

  @override
  String famAge(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n سنة',
      two: 'سنتين',
      one: 'سنة',
      zero: 'أقل من سنة',
    );
    return '$_temp0';
  }

  @override
  String get relSpouse => 'الزوج / الزوجة';

  @override
  String get relChild => 'ابن / بنت';

  @override
  String get relParent => 'أب / أم';

  @override
  String get relSibling => 'أخ / أخت';

  @override
  String get relOther => 'غير قرابة';

  @override
  String get legalSection => 'قانوني';

  @override
  String get legalImpressum => 'البيانات القانونية (Impressum)';

  @override
  String get legalAgb => 'شروط الاستخدام';

  @override
  String get legalPrivacy => 'سياسة الخصوصية';

  @override
  String get legalWiderruf => 'حق التراجع (Widerruf)';

  @override
  String get legalArabic => 'العربي';

  @override
  String get legalGerman => 'الألماني';

  @override
  String get legalNote =>
      'النسخة الألمانية هي الملزمة، والعربية ترجمة لتفهمها أسهل. هي مسودة لسّا لازم يراجعها محامي.';

  @override
  String legalVersion(String v) {
    return 'النسخة $v';
  }

  @override
  String get legalLoadError => 'ما قدرنا نفتح النص. جرّب مرة تانية.';

  @override
  String get consentTitle => 'موافقاتي';

  @override
  String get consentSensitive => 'حفظ المعلومات الحساسة';

  @override
  String get consentSensitiveText =>
      'يعني صور أوراقك، ومعلومات الإقامة والصحة، والرسائل الصوتية. بلاها ما منقدر نحفظ «أوراقي» ولا نستقبل صور وملفات.';

  @override
  String get consentOn => 'موافق';

  @override
  String get consentOff => 'مو موافق';

  @override
  String consentGivenAt(String date, String version) {
    return 'وافقت بـ $date، نسخة النص $version';
  }

  @override
  String get consentAgree => 'بوافق';

  @override
  String get consentWithdraw => 'اسحب الموافقة';

  @override
  String get consentWithdrawQ => 'متأكد بدك تسحب الموافقة؟';

  @override
  String get consentWithdrawText =>
      'رح ينحذف من الجهاز:\n• كل «أوراقي» وملفات العيلة و«بطاقتي»\n• كل الصور والملفات والرسائل الصوتية\n• صور ورقة الإحالة (والموعد بيرجع ينتظر الورقة)\n\nالرسائل المكتوبة والطلبات بيضلّوا. إذا بدك نسخة من أوراقك، نزّلها قبل.';

  @override
  String get consentWithdrawYes => 'احذف واسحب الموافقة';

  @override
  String get consentWithdrawn => 'انسحبت الموافقة وانحذفت المعلومات الحساسة.';

  @override
  String get consentAskTitle => 'قبل ما تبعت أول صورة أو ملف';

  @override
  String get consentAskText =>
      'صور الأوراق والرسائل الصوتية فيها معلومات حساسة (إقامة، صحة). منحتاج موافقتك لنحفظها ونستعملها بس لمساعدتك. فيك تسحب الموافقة بأي وقت من «حسابي» ← «موافقاتي».';

  @override
  String get consentReadPrivacy => 'اقرا سياسة الخصوصية';

  @override
  String get exportTitle => 'نسخة من أوراقي – حلول';

  @override
  String exportMade(String date) {
    return 'انعملت بـ $date';
  }

  @override
  String get exportNotIncluded =>
      'ملفات ما انضافت لهون (نزّلها لحالها إذا بدك)';

  @override
  String get exportButton => 'نزّل نسخة من أوراقي (PDF)';

  @override
  String get exportFirst => 'نزّل نسخة أول';

  @override
  String get exportWorking => 'لحظة، عم نجهّز الملف…';

  @override
  String get renewListTitle => 'أوراق تجديد الإقامة';

  @override
  String get renewIntro =>
      'هي الأوراق اللي دائرة الأجانب بتطلبها عادةً لتجديد الإقامة. علّم على اللي عندك، ومنبعت القائمة للمكتب ليساعدك تجهّز الباقي.';

  @override
  String get renewPassport => 'جواز سفر ساري (أو ورقة بديلة)';

  @override
  String get renewPermit => 'كرت الإقامة الحالي';

  @override
  String get renewPhoto => 'صورة بيومترية حديثة (أقل من 6 شهور)';

  @override
  String get renewRegistration => 'ورقة تسجيل السكن (الملدنة)';

  @override
  String get renewRent => 'عقد الإيجار';

  @override
  String get renewIncome => 'إثبات الدخل: آخر 3 رواتب أو قرار الجوب سنتر';

  @override
  String get renewInsurance => 'إثبات التأمين الصحي';

  @override
  String get renewChildren => 'للأولاد: ورقة من المدرسة أو الروضة';

  @override
  String renewCount(String have, String all) {
    return 'عندك $have من $all';
  }

  @override
  String get renewNote =>
      'القائمة عامة لتتحضّر. دائرة الأجانب ممكن تطلب غير شي حسب وضعك، والمكتب بيتأكد معك.';

  @override
  String get renewSend => 'ابعت القائمة للمكتب';

  @override
  String get renewHaveTitle => 'عندي:';

  @override
  String get renewMissingTitle => 'ناقصني:';

  @override
  String get helpTitle => 'مساعدة';

  @override
  String get helpTileSub => 'أرقام الطوارئ، وأسئلة متكررة';

  @override
  String get helpNumbersTitle => 'أرقام الطوارئ والمساعدة بألمانيا';

  @override
  String get helpNumbersSub =>
      'الاتصال ببلاش. اكبس على الرقم لتتصل. حلول مو خدمة طوارئ.';

  @override
  String get helpEmergency => 'إسعاف وإطفاء';

  @override
  String get helpEmergencySub => 'خطر على الحياة، حادث، حريق';

  @override
  String get helpPolice => 'شرطة';

  @override
  String get helpPoliceSub => 'جريمة، تهديد، خطر';

  @override
  String get helpDoctor => 'دكتور مناوب (بالليل والعطلة)';

  @override
  String get helpDoctorSub => 'مرض مو خطير على الحياة، والعيادات مسكّرة';

  @override
  String get helpPoison => 'طوارئ التسمم (ساكسونيا)';

  @override
  String get helpPoisonSub => 'إذا حدا بلع دوا أو مادة تنظيف أو شي سام';

  @override
  String get helpWomen => 'خط مساعدة النساء من العنف';

  @override
  String get helpWomenSub => '24 ساعة، ببلاش، بدون اسم، في ترجمة للعربي';

  @override
  String get helpCrisis => 'خط الدعم النفسي';

  @override
  String get helpCrisisSub => 'إذا حاسس حالك لحالك أو ضايق كتير، 24 ساعة';

  @override
  String get helpChildren => 'خط الأولاد والشباب';

  @override
  String get helpChildrenSub => 'للأولاد اللي بدهن يحكوا مع حدا';

  @override
  String helpCallFailed(String number) {
    return 'ما قدرنا نفتح الاتصال. اتصل بالرقم $number.';
  }

  @override
  String get faqTitle => 'أسئلة متكررة';

  @override
  String get faqQ1 => 'حلول دائرة رسمية؟';

  @override
  String get faqA1 =>
      'لا. حلول مكتب خاص بلايبزيغ، بيقدّم مساعدة اجتماعية وإدارية وتنظيمية. ما إلو علاقة بأي دائرة حكومية.';

  @override
  String get faqQ2 => 'بتعطوا استشارة قانونية؟';

  @override
  String get faqA2 =>
      'لا. منشرح الرسائل بشكل عام، ومنساعد بتعبئة الأوراق وترتيب المواعيد. للأمور القانونية منساعدك تلاقي محامي.';

  @override
  String get faqQ3 => 'وين بتنحفظ «أوراقي»؟';

  @override
  String get faqA3 =>
      'على جهازك، ومقفولة برمزك. المكتب بيشوف بس الأوراق والأرقام اللي إنت بتختار تبعتها بزر «ابعت للمكتب»، مشان يعبّيلك الطلبات. فيك تنزّل نسخة PDF من «موافقاتي».';

  @override
  String get faqQ4 => 'قديش بتكلف الاستشارة؟';

  @override
  String get faqA4 =>
      '15 دقيقة بـ 15 €، و30 دقيقة بـ 25 €، بالمكتب أو بمكالمة بالتطبيق. الاستشارة المحجوزة مسعّرة حتى للمشتركين. وكل شي غير هيك بتبعتلنا ياه كطلب، ومنرد عليك جوّا نفس الطلب.';

  @override
  String get faqQ5 => 'نسيت رمز «أوراقي»، شو بعمل؟';

  @override
  String get faqA5 =>
      'الرمز ما بينحفظ عنا ولا بيرجع، لهيك ما حدا بيقدر يفتح الأوراق بلاه. احفظو بمحل أمين.';

  @override
  String get faqQ6 => 'وين المكتب؟';

  @override
  String get faqA6 =>
      'Eisenbahnstr. 106، 04315 Leipzig. الاستشارة بالمكتب من الساعة 10 لـ 17، بموعد من التطبيق.';

  @override
  String get welcomeSkip => 'تخطّى';

  @override
  String get welcomeNext => 'التالي';

  @override
  String get welcomeStart => 'يلا نبلّش';

  @override
  String get welcome1Title => 'أهلا فيك بحلول';

  @override
  String get welcome1Text =>
      'مكتب بلايبزيغ بيساعدك بأوراق ألمانيا ومواعيدها، بالعربي.';

  @override
  String get welcome2Title => 'وصلتك ورقة ما فهمتها؟';

  @override
  String get welcome2Text =>
      'صوّرها بالسكانر وابعتها، ومنشرحلك شو بدها ومنساعدك بالرد.';

  @override
  String get welcome3Title => 'بدك موعد؟';

  @override
  String get welcome3Text =>
      'منحجزلك مواعيد عند الدكتور أو المحامي أو الدائرة.';

  @override
  String get welcome4Title => 'أوراقك بأمان';

  @override
  String get welcome4Text =>
      'أوراقك وأوراق عيلتك على موبايلك، مقفولة برمزك، ومنذكّرك قبل ما تخلص.';

  @override
  String get authTitle => 'حسابي بحلول';

  @override
  String authCodeSent(String email) {
    return 'بعتنا رمز على $email. اكتبو هون. إذا ما وصل، شوف بالـ Spam.';
  }

  @override
  String get authTerms => 'بوافق على شروط الاستخدام، وقريت سياسة الخصوصية.';

  @override
  String get authTermsNeeded => 'لازم توافق على الشروط أول.';

  @override
  String get authBadEmail => 'الإيميل مو مظبوط.';

  @override
  String get authBadCode => 'الرمز لازم يكون 6 أرقام.';

  @override
  String get authWrongCode => 'الرمز غلط أو خلص وقتو. اطلب رمز جديد.';

  @override
  String get authTooMany => 'طلبت رموز كتير. استنى شوي وجرّب.';

  @override
  String get authNetwork => 'ما في اتصال بالإنترنت. جرّب مرة تانية.';

  @override
  String get authSendFailed => 'ما انبعت. شيك عالإنترنت وجرّب مرة تانية.';

  @override
  String get payNow => 'ادفع هلّق (آمن)';

  @override
  String get payNotReady => 'الدفع الأونلاين بيشتغل قريباً. موعدك محفوظ.';

  @override
  String get payFailed => 'ما قدرنا نفتح صفحة الدفع. جرّب بعد شوي من «طلباتي».';

  @override
  String get accountDelete => 'احذف حسابي';

  @override
  String get accountDeleteTitle => 'حذف الحساب نهائياً';

  @override
  String get accountDeleteText =>
      'رح ينحذف حسابك وكل شي إلك عند حلول: معلوماتك، وطلباتك وملفاتها، والرسائل، والحجوزات، والموافقات. ما بيرجع. «أوراقي» محفوظة عالموبايل بس، وبتنحذف لما تحذف التطبيق. الفواتير يلي القانون بيطلب نحفظها بتضل عند مزوّد الدفع.';

  @override
  String get accountDeleteType => 'اكتب «احذف» لتأكّد';

  @override
  String get accountDeleteWord => 'احذف';

  @override
  String get accountDeleteYes => 'احذف نهائياً';

  @override
  String get accountDeleted => 'انحذف حسابك.';

  @override
  String get accountDeleteFailed =>
      'ما قدرنا نحذف الحساب هلّق. تأكد من الإنترنت، أو احكينا.';

  @override
  String get chatInbox => 'رسائل الزبائن';

  @override
  String get chatInboxEmpty => 'لسّا ما في رسائل من الزبائن.';

  @override
  String get chatUnknownClient => 'زبون بلا اسم';

  @override
  String get chatMedia => 'صورة أو صوت';

  @override
  String get chatToAnswer => 'بدها رد';

  @override
  String get payOnline => 'أونلاين (بطاقة أو PayPal)';

  @override
  String get payAtOffice => 'بالمكتب يوم الموعد';

  @override
  String get payRemoteOnly =>
      'الاستشارة عن بعد بتندفع أونلاين بس: بطاقة أو PayPal.';

  @override
  String get statusPayAtOffice => 'الدفع بالمكتب';

  @override
  String get authGateTitle => 'لتكمّل، بدك حساب (ببلاش)';

  @override
  String get signupTitle => 'عرّفنا عليك';

  @override
  String get signupIntro =>
      'اكتب اسمك ورقم تلفونك، لحتى نعرف مين عم يحكينا ونقدر نرجعلك. الباقي اختياري، وفيك تكمّلو بعدين من «حسابي».';

  @override
  String get signupSave => 'خلص، كمّل';

  @override
  String get accountComplete => 'كمّل معلوماتك';

  @override
  String get accountCompleteSub => 'اسمك ورقم تلفونك';

  @override
  String get profileSaveFailed =>
      'ما انحفظت المعلومات. تأكد من الإنترنت وجرّب مرة تانية.';

  @override
  String get authSendCode => 'ابعتلي الرمز';

  @override
  String get authCode => 'الرمز';

  @override
  String get authConfirm => 'تأكيد';

  @override
  String get authDone => 'سجّلت دخول ✓';

  @override
  String get authSignIn => 'ادخل أو اعمل حساب';

  @override
  String get authSignInSub => 'لتوصل طلباتك ورسائلك للمكتب';

  @override
  String authSignedIn(String email) {
    return 'مسجّل باسم $email';
  }

  @override
  String get authSignOut => 'اطلع من الحساب';

  @override
  String get exportOpenWallet =>
      'افتح «أوراقي» بالرمز أول، لنقدر نقرا أوراقك المشفّرة.';

  @override
  String get exitTitle => 'متأكد بدك تطلع من التطبيق؟';

  @override
  String get exitYes => 'اطلع';

  @override
  String get exitNo => 'لا، خليني';

  @override
  String get agency_jobcenter => 'الجوب سنتر';

  @override
  String get agency_familienkasse => 'الكيندرغلد';

  @override
  String get agency_kinderzuschlag => 'كيندر تسوشلاغ';

  @override
  String get agency_auslaenderbehoerde => 'دائرة الأجانب والإقامة';

  @override
  String get agency_krankenkasse => 'التأمين الصحي';

  @override
  String get agency_finanzamt => 'الضرايب';

  @override
  String get agency_wohngeld => 'دعم الإيجار';

  @override
  String get agency_rentenversicherung => 'التقاعد';

  @override
  String get agency_schuleKita => 'المدرسة والروضة';

  @override
  String get agency_sozialamt => 'السوسيال';

  @override
  String get agency_other => 'غير هيك / ما بعرف';

  @override
  String get reqAgency => 'من أي دائرة؟';

  @override
  String get threadHint => 'اكتب للمكتب عن هالطلب…';

  @override
  String get threadTitle => 'المحادثة عن هالطلب';

  @override
  String get threadEmpty =>
      'لما المكتب يرد، الرد بيطلع هون متل المحادثة، وبيوصلك إشعار.';

  @override
  String get officeName => 'مكتب حلول';

  @override
  String get officeMode => 'بدّل بين المكتب والزبون';

  @override
  String get officeModeOn =>
      'إنت داخل كمكتب حلول. الملاحظة الداخلية ما بيشوفها الزبون.';

  @override
  String get asOffice => 'رد المكتب';

  @override
  String get asNote => 'ملاحظة داخلية';

  @override
  String get noteTag => 'ملاحظة داخلية – الزبون ما بيشوفها';

  @override
  String get newReply => 'رد جديد';

  @override
  String caseFile(String agency) {
    return 'ملف $agency';
  }

  @override
  String get caseFileSub =>
      'كل الطلبات والردود والشغل يلي انعمل عند هالدائرة، بالترتيب.';

  @override
  String caseRequests(int n) {
    return '$n طلب';
  }

  @override
  String get caseNotes => 'ملاحظات الشغل';

  @override
  String get caseNoNotes => 'لسّا ما في ملاحظات.';

  @override
  String get chatReply => 'رد';

  @override
  String get chatCopy => 'انسخ';

  @override
  String get chatCopied => 'انتسخ النص';

  @override
  String get chatDelete => 'احذف من موبايلي';

  @override
  String get chatDeleteAsk => 'تحذف هالرسالة من موبايلك؟';

  @override
  String get chatYou => 'إنت';

  @override
  String get chatPhoto => 'صورة';

  @override
  String get chatVoiceMsg => 'رسالة صوتية';

  @override
  String get chatFileMsg => 'ملف';

  @override
  String get chatSwipeTip =>
      'اسحب الرسالة لجنب لترد عليها، أو اكبس عليها مطوّل لتنسخها أو تمسحها.';

  @override
  String get secIdentity => 'الهوية والإقامة';

  @override
  String get secHealth => 'الصحة';

  @override
  String get secFamily => 'العيلة';

  @override
  String get secSchool => 'المدرسة والشهادات';

  @override
  String get secOther => 'أوراق تانية';

  @override
  String get boardTitle => 'حالة أوراقك';

  @override
  String get stExpired => 'خلصت';

  @override
  String get stSoon => 'قرّبت تخلص';

  @override
  String get stOk => 'سارية';

  @override
  String get stNone => 'بلا تاريخ';

  @override
  String get showAll => 'اعرض الكل';

  @override
  String get filterEmpty => 'ما في أوراق بهالحالة.';

  @override
  String get missingTitle => 'ناقص من الأوراق الأساسية – اكبس لتضيفها:';

  @override
  String get inPlan => 'مشمول باشتراكك';

  @override
  String get subTest => 'تجربة: اعتبرني مشترك';

  @override
  String get subTestOn =>
      'هلّق التطبيق بيتعامل معك كمشترك (رسائل صوتية، ترتيب مواعيد ببلاش). بس للتجربة، ما في دفع.';

  @override
  String get subTestOff => 'طفّيها لتشوف التطبيق متل حدا مو مشترك.';

  @override
  String get voiceLockedTitle => 'الرسائل الصوتية بعد أول طلب';

  @override
  String get voiceLockedText =>
      'الرسائل المكتوبة والصور والملفات مفتوحة للكل. الرسائل الصوتية ببلاش كمان، بس بتنفتح بعد أول طلب منك: بوست، استشارة، موعد أو مترجم.';

  @override
  String get voiceLockedBtn => 'شوف الخدمات';

  @override
  String get provTile => 'سجّل كمترجم أو مختص';

  @override
  String get provTileSub =>
      'مترجم، دكتور، محامي، ضرايب، معالج… المكتب بيتأكد قبل ما تبيّن';

  @override
  String get provTitle => 'التسجيل كمترجم أو مختص';

  @override
  String get provIntro =>
      'عبّي معلوماتك وارفع إثبات (شهادة أو ترخيص). المكتب بيتأكد منها، وبعد الموافقة بس بيبيّن اسمك بالتطبيق. التسجيل ببلاش، وما في عمولة.';

  @override
  String get provKind => 'شو شغلك؟';

  @override
  String get provTranslator => 'مترجم';

  @override
  String get provDoctor => 'دكتور';

  @override
  String get provLawyer => 'محامي';

  @override
  String get provTax => 'ضرايب ومحاسبة';

  @override
  String get provTherapist => 'معالج نفسي';

  @override
  String get provOther => 'مختص تاني';

  @override
  String get provName => 'الاسم الكامل';

  @override
  String get provNameErr => 'اكتب الاسم والكنية';

  @override
  String get provLangs => 'اللغات اللي بتحكيها';

  @override
  String get provLangsErr =>
      'اختار لغة وحدة عالأقل (للمترجم: لغة غير الألماني)';

  @override
  String get provPlz => 'الرمز البريدي';

  @override
  String get provPlzErr => '5 أرقام';

  @override
  String get provPhone => 'رقم التلفون';

  @override
  String get provAbout => 'عن حالك (اختياري)';

  @override
  String get provAboutHint => 'خبرتك، اختصاصك، أوقات شغلك…';

  @override
  String get provProof => 'الإثبات';

  @override
  String get provProofHint =>
      'شهادة الترجمة، ترخيص المهنة، أو شهادة الجامعة. بس المكتب بيشوفها.';

  @override
  String get provConsent =>
      'بوافق إنو المكتب يشوف معلوماتي وأوراقي ليتأكد منها، وإنو اسمي ولغاتي ومنطقتي يبيّنوا بالتطبيق بعد الموافقة.';

  @override
  String get provSend => 'ابعت طلب التسجيل';

  @override
  String get provPending => 'طلبك عند المكتب';

  @override
  String get provPendingText => 'منتأكد من أوراقك وبنرد عليك خلال يومين شغل.';

  @override
  String get provApproved => 'انقبلت';

  @override
  String get provApprovedText =>
      'صار اسمك يبيّن بالتطبيق، والناس فيها تتواصل معك.';

  @override
  String get provRejected => 'ما انقبل الطلب';

  @override
  String get provRejectedText =>
      'فيك تحكي مع المكتب بالرسائل لتعرف شو ناقص، أو تسحب الطلب وتبعتو من جديد.';

  @override
  String get provApprove => 'وافق';

  @override
  String get provReject => 'ارفض';

  @override
  String get provWithdraw => 'اسحب الطلب واحذف أوراقي';

  @override
  String get langAr => 'العربي';

  @override
  String get langDe => 'الألماني';

  @override
  String get langEn => 'الإنكليزي';

  @override
  String get langKu => 'الكردي';

  @override
  String get langFa => 'الفارسي';

  @override
  String get langTr => 'التركي';

  @override
  String get langFr => 'الفرنسي';

  @override
  String get langRu => 'الروسي';

  @override
  String get langUk => 'الأوكراني';

  @override
  String get officeTitle => 'لوحة الإدارة';

  @override
  String get officeTile => 'لوحة الإدارة';

  @override
  String get officeTileSub => 'الطلبات والرسائل يلي لازم ينرد عليها هلّق';

  @override
  String get kpiToAnswer => 'لازم نرد';

  @override
  String get kpiLate => 'متأخر';

  @override
  String get kpiUrgent => 'مستعجل';

  @override
  String get kpiOpen => 'مفتوح';

  @override
  String get officeQueue => 'لازم نرد عليهن';

  @override
  String get officeQueueSub =>
      'بالترتيب: المتأخر أول، بعدين المستعجل، بعدين أقرب مهلة.';

  @override
  String get officeQueueEmpty => 'ما في شي ناطر رد. برافو!';

  @override
  String get lateTag => 'تأخّرنا عالرد';

  @override
  String get officeArrange => 'مواعيد عم ندوّرلها';

  @override
  String get officeBookings => 'استشارات جاية';

  @override
  String get officeProviders => 'تسجيلات مترجمين ومختصين';

  @override
  String get officeNothing => 'ما في شي هلّق.';

  @override
  String get dirProviders => 'مترجمين ومختصين';

  @override
  String get dirProvidersEmpty =>
      'لسّا ما في مترجمين أو مختصين متأكَّد منهن. المكتب عم يضيفهن قبل الانطلاق.';

  @override
  String get dirProvidersNote =>
      'المكتب تأكد من أوراقه. الاتفاق والدفع بيكون مباشرة بينك وبينو.';

  @override
  String get call => 'اتصل';

  @override
  String get bioTitle => 'افتح بالبصمة';

  @override
  String get bioSub =>
      'أسرع من الرمز. الرمز بيضل شغّال، وإذا غيّرتو لازم تشغّل البصمة من جديد.';

  @override
  String get bioOpen => 'افتح بالبصمة';

  @override
  String get bioReason => 'افتح أوراقك';

  @override
  String get inboxTitle => 'الإشعارات';

  @override
  String get inboxEmpty =>
      'لسّا ما في إشعارات.\nلما المكتب يرد على طلب أو تتغير مرحلتو، بيطلعلك هون.';

  @override
  String get inboxAnswer => 'رد جديد من المكتب';

  @override
  String get serviceInterpret => 'اطلب مترجم';

  @override
  String get intTitle => 'اطلب مترجم';

  @override
  String get intIntro =>
      'قلّنا شو بدك، ونحنا مندوّرلك على مترجم المكتب متأكد من أوراقه، ومنبعتلك اسمو ورقمو. السعر بتتفق عليه معو مباشرة.';

  @override
  String get intWhat => 'شو بدك؟';

  @override
  String get intAppointment => 'مترجم يجي معي لموعد';

  @override
  String get intPhone => 'ترجمة بالتلفون';

  @override
  String get intDocument => 'ترجمة ورقة أو شهادة';

  @override
  String get intLang => 'اللغة (مع الألماني)';

  @override
  String get intWhen => 'إيمتى؟';

  @override
  String get intWhenErr => 'اختار اليوم والساعة';

  @override
  String get intPastErr => 'هالوقت راح، اختار وقت جاي';

  @override
  String get intUrgent => 'مستعجل: أقل من يومين، منحاول بأسرع وقت';

  @override
  String get intDuration => 'قديش تقريباً؟';

  @override
  String get intMedical => 'موعد دكتور أو مشفى';

  @override
  String get intMedicalSub =>
      'منقلّك للمترجم إنو موعد طبي ليحضّر حالو. بالطوارئ اتصل 112.';

  @override
  String get intMedicalTag => 'طبي';

  @override
  String get intPlace => 'وين؟';

  @override
  String get intPlaceHint => 'اسم العيادة أو الدائرة والشارع';

  @override
  String get intCertified => 'ترجمة محلّفة (مصدّقة)';

  @override
  String get intCertifiedSub =>
      'للدوائر والمحاكم. غالباً المترجم بيحتاج يشوف الأصل.';

  @override
  String get intCertifiedTag => 'محلّفة';

  @override
  String get intPages => 'صوّر الورقة (كل الصفحات)';

  @override
  String get intNote => 'شي لازم نعرفو؟ (اختياري)';

  @override
  String get intNoteHint => 'مترجمة ست، لهجة معيّنة، موعد بالمحكمة…';

  @override
  String get intMoneyNote =>
      'حلول بس بيوصلك بالمترجم وما بياخد عمولة. السعر والدفع بينك وبين المترجم.';

  @override
  String get intSend => 'ابعت الطلب';

  @override
  String get intSent => 'وصل طلبك، منبلّش ندوّر هلّق.';

  @override
  String get intSearching => 'عم ندوّر';

  @override
  String get intOffered => 'لقينالك مترجم';

  @override
  String get intConfirmed => 'متفقين';

  @override
  String get intNotFound => 'ما لقينا';

  @override
  String get intYourTranslator => 'المترجم:';

  @override
  String get intConfirm => 'تمام، اتفقت معو';

  @override
  String get intFound => 'لقيت مترجم';

  @override
  String get intNotFoundBtn => 'ما لقينا';

  @override
  String get intOfferTitle => 'بيانات المترجم';

  @override
  String get intOfferNote => 'ملاحظة للزبون';

  @override
  String get intOfferNoteHint => 'مثلاً: سعرو 40 يورو بالساعة، بيتصل فيك اليوم';

  @override
  String get intOfferSend => 'ابعت للزبون';

  @override
  String get myInterpret => 'طلبات المترجم';

  @override
  String get lettersTitle => 'رسائل جاهزة بالألماني';

  @override
  String get lettersTile => 'رسائل جاهزة بالألماني';

  @override
  String get lettersIntro =>
      'اختار الرسالة، عبّي كم معلومة، وبتطلعلك رسالة ألمانية صحيحة. فيك تنسخها أو تبعتها إيميل أو واتساب.';

  @override
  String get lettersNote =>
      'هي رسائل عادية للتواصل، مو اعتراض ولا استشارة قانونية. إذا البوست فيه مهلة أو مشكلة، ابعتلنا ياه.';

  @override
  String get lettersPreview => 'الرسالة بالألماني';

  @override
  String get lettersSubject => 'Betreff';

  @override
  String get lettersFillFirst => 'عبّي الخانات اللازمة لتصير الرسالة جاهزة.';

  @override
  String get lettersEmail => 'إيميل';

  @override
  String get lgSchool => 'المدرسة والروضة';

  @override
  String get lgWork => 'الشغل';

  @override
  String get lgAppointments => 'المواعيد';

  @override
  String get lgOffices => 'الدوائر';

  @override
  String get lgHome => 'البيت';

  @override
  String get ltSchoolSick => 'ابني/بنتي مريض وما رح يروح';

  @override
  String get ltSchoolExcuse => 'عذر غياب بعد ما رجع عالمدرسة';

  @override
  String get ltWorkSick => 'أنا مريض – إبلاغ الشغل';

  @override
  String get ltCancel => 'إلغاء موعد';

  @override
  String get ltMove => 'تأجيل موعد';

  @override
  String get ltRequest => 'طلب موعد';

  @override
  String get ltDocs => 'إرسال أوراق طلبوها مني';

  @override
  String get ltStatus => 'سؤال: وين صار طلبي؟';

  @override
  String get ltRepair => 'في عطل بالبيت – للمؤجر';

  @override
  String get lmSchoolSick =>
      'معناها: «بخبركن إنو ابني/بنتي [الاسم] مريض اليوم (أو من لـ) وما بيقدر يجي عالمدرسة/الروضة. شكراً لتفهمكن.»';

  @override
  String get lmSchoolExcuse =>
      'معناها: «برجو تعذروا غياب ابني/بنتي بهالأيام، والسبب كان مرض أو موعد دكتور أو مناسبة عائلية مهمة.»';

  @override
  String get lmWorkSick =>
      'معناها: «أنا مريض من تاريخ كذا ومتوقع لحد كذا.» انتبه: لازم تخبر الشغل بنفس اليوم قبل بداية الدوام (الاتصال أحسن)، والدكتور بيبعت ورقة المرض إلكترونياً للتأمين.';

  @override
  String get lmCancel =>
      'معناها: «للأسف لازم ألغي موعدي يوم كذا الساعة كذا.» وإذا بدك: «وبطلب موعد جديد». ألغِ قبل 24 ساعة عالأقل لأنو بعض العيادات بتطلب رسوم.';

  @override
  String get lmMove =>
      'معناها: «ما بقدر إجي عالموعد يوم كذا، برجو تأجلوه، وبيناسبني…»';

  @override
  String get lmRequest => 'معناها: «بدي موعد بخصوص كذا، وبيناسبني…»';

  @override
  String get lmDocs =>
      'معناها: «مرفق الأوراق اللي طلبتوها: …» لا تنسى ترفق الأوراق بالإيميل، واكتب رقم الملف إذا موجود بالبوست.';

  @override
  String get lmStatus =>
      'معناها: «قدّمت كذا بتاريخ كذا وما وصلني رد، برجو تخبروني وين صار الطلب.» رسالة مؤدبة، مو اعتراض.';

  @override
  String get lmRepair =>
      'معناها: «ببيتي في مشكلة كذا من تاريخ كذا، برجو تبعتوا حدا يصلّحها.» احتفظ بنسخة من الرسالة وصوّر العطل.';

  @override
  String get lfYourName => 'اسمك الكامل (بالأحرف اللاتينية)';

  @override
  String get lfPlace => 'وين؟';

  @override
  String get lfAnrede => 'لمين الرسالة؟';

  @override
  String get lfAnredeHint =>
      'إذا ما بتعرف اسم الشخص اختار «ما بعرف الاسم»، وبتنكتب «Sehr geehrte Damen und Herren».';

  @override
  String get lfLastName => 'الكنية (Nachname)';

  @override
  String get lfChild => 'اسم الولد';

  @override
  String get lfClass => 'الصف (مثلاً 3b)';

  @override
  String get lfFrom => 'من تاريخ';

  @override
  String get lfTo => 'لتاريخ';

  @override
  String get lfReason => 'السبب';

  @override
  String get lfEau => 'الدكتور بيبعت ورقة المرض إلكترونياً (eAU)';

  @override
  String get lfDate => 'التاريخ';

  @override
  String get lfTime => 'الساعة';

  @override
  String get lfPickTime => 'اختار الساعة';

  @override
  String get lfNumber => 'رقم الملف أو رقم الزبون (من البوست)';

  @override
  String get lfNewOne => 'بدي موعد جديد';

  @override
  String get lfFree => 'أوقات بتناسبك (بالألماني إذا بتقدر، مثلاً vormittags)';

  @override
  String get lfTopic => 'الموضوع (بالألماني إذا بتقدر)';

  @override
  String get lfDocs => 'الأوراق (كل ورقة بسطر)';

  @override
  String get lfDocsHint => 'Kontoauszüge\nMietvertrag';

  @override
  String get lfWhat => 'شو قدّمت؟ (مثلاً Antrag auf Wohngeld)';

  @override
  String get lfAddress => 'عنوان البيت';

  @override
  String get lfProblem =>
      'شو المشكلة؟ (بالألماني إذا بتقدر، مثلاً Heizung funktioniert nicht)';

  @override
  String get loSchool => 'المدرسة';

  @override
  String get loKita => 'الروضة';

  @override
  String get loNone => 'ما بعرف الاسم';

  @override
  String get loFrau => 'لسيدة (Frau)';

  @override
  String get loHerr => 'لرجل (Herr)';

  @override
  String get loSick => 'مرض';

  @override
  String get loDoctor => 'موعد دكتور';

  @override
  String get loFamily => 'مناسبة عائلية مهمة';

  @override
  String get optional => 'اختياري';

  @override
  String get intDelivered => 'انسلّمت الترجمة';

  @override
  String intForTranslator(String name) {
    return 'طلبك رح يروح للمترجم $name مباشرة. السعر والدفع بينك وبينو.';
  }

  @override
  String get intPagesCount => 'كم صفحة؟ (اختياري)';

  @override
  String intShareConsent(int days) {
    return 'بوافق إنو المترجم المؤكَّد من حلول اللي بياخد الطلب يشوف الأوراق ليعطيني سعر ويترجمها. الأوراق بتنحذف بعد $days يوم من نهاية الطلب.';
  }

  @override
  String intShareConsentNamed(String name, int days) {
    return 'بوافق إنو المترجم $name يشوف الأوراق ليعطيني سعر ويترجمها. الأوراق بتنحذف بعد $days يوم من نهاية الطلب.';
  }

  @override
  String get intTakeTitle => 'خود الطلب وابعت سعرك';

  @override
  String get intPrice => 'السعر';

  @override
  String get intPriceHint => 'مثلاً: 45 يورو للصفحتين، شامل الضريبة';

  @override
  String get intDue => 'إيمتى بتسلّم';

  @override
  String intPagesShown(int n) {
    return '$n صفحة';
  }

  @override
  String intWanted(String name) {
    return 'الزبون طلب المترجم: $name';
  }

  @override
  String get intClientPapers => 'أوراق الزبون';

  @override
  String get intFilesDeleted => 'الأوراق انحذفت تلقائياً بعد نهاية الطلب.';

  @override
  String get intFilesPrivate =>
      'الأوراق بس للمترجم اللي وافق عليه الزبون. المكتب ما بيشوفها.';

  @override
  String get intPayDirect =>
      'الدفع مباشرة للمترجم وهو بيعطيك الفاتورة. حلول ما بيستلم ولا بيدفع أي مبلغ بين الزبون والمترجم.';

  @override
  String get intTake => 'خود الطلب وابعت سعر';

  @override
  String get intDeliverHint =>
      'الزبون وافق. لما تخلص الترجمة ارفعها من المشبك تحت، وبيصير الطلب «انسلّمت».';

  @override
  String intDeliveredNote(int days) {
    return 'نزّل الترجمة على موبايلك. كل الأوراق بتنحذف من هون بعد $days يوم.';
  }

  @override
  String get intByClient => 'الزبون';

  @override
  String get intByTranslator => 'المترجم';

  @override
  String partnerViewNote(String name) {
    return 'إنت شايف هالطلب كمترجم: $name';
  }

  @override
  String get partnerInbox => 'صندوق طلباتي كمترجم';

  @override
  String get partnerInboxSub =>
      'هون بتوصلك طلبات الترجمة بلغاتك. بتاخد الطلب، بتبعت سعرك، والزبون بيوافق وبيتواصل معك. الاتفاق والدفع بينك وبين الزبون مباشرة.';

  @override
  String get partnerNew => 'طلبات جديدة';

  @override
  String get partnerMine => 'طلباتي';

  @override
  String get partnerNotApproved =>
      'الصندوق بيفتح بعد ما المكتب يوافق على تسجيلك كمترجم.';

  @override
  String get partnerTile => 'صندوق طلباتي كمترجم';

  @override
  String get partnerTileSub => 'طلبات الترجمة الجديدة والطلبات اللي أخدتها';

  @override
  String get dirAskTranslator => 'اطلب منو';

  @override
  String get provCity => 'المدينة';

  @override
  String get provSworn => 'أنا مترجم محلَّف (بقدر صدّق الترجمة)';

  @override
  String get provSwornSub =>
      'ارفع إثبات المحلّف مع الأوراق. منتأكد من اسمك بالسجل الرسمي.';

  @override
  String get provFreeOffer =>
      'شريك مؤسس: التطبيق ببلاش إلك أول شهر بعد الموافقة. ما في أي دفع تلقائي، وبعدها بس إذا اتفقنا سوا. وما في أي عمولة على شغلك.';

  @override
  String get intCode => 'عندك رمز مترجم؟';

  @override
  String get intCodeUse => 'تمام';

  @override
  String get intCodeUnknown => 'ما لقينا مترجم بهالرمز';

  @override
  String get foundingPartner => 'شريك مؤسس';

  @override
  String freeUntil(String date) {
    return 'ببلاش لحد $date';
  }

  @override
  String get yourCode => 'رمزك الخاص';

  @override
  String get inviteWhy =>
      'ابعت هالرسالة لزباينك. لما بينزّلوا التطبيق وبيكتبوا رمزك، طلبهم بيوصلك إنت مباشرة.';

  @override
  String get inviteSend => 'ابعتها واتساب';

  @override
  String inviteText(String name, String code) {
    return 'مرحبا 👋 صار فيك تطلب مني ترجمة أو مرافقة لموعد من تطبيق «حلول ألمانيا». نزّل التطبيق من Google Play أو App Store، افتح «اطلب مترجم» واكتب رمزي: $code\nوبيوصلني طلبك مباشرة.\n$name';
  }

  @override
  String fromCodeCount(int n) {
    return 'طلبات وصلتك باسمك أو برمزك: $n';
  }

  @override
  String get share => 'مشاركة';

  @override
  String get profileNotFound =>
      'ما لقينا هالمترجم. يمكن الرابط قديم، أو لسّا ما انوافق عليه.';

  @override
  String get profileChecked => 'أوراقه مؤكَّدة من حلول';

  @override
  String get profileAsk => 'اطلب منو ترجمة أو موعد';

  @override
  String get profileShare => 'شارك هالمترجم مع حدا';

  @override
  String profileShareText(String name, String kind, String link) {
    return 'بتدوّر على $kind؟ هاد $name على تطبيق «حلول ألمانيا»، أوراقه مؤكَّدة:\n$link';
  }

  @override
  String get inviteShare => 'شارك رابطك';

  @override
  String get provLevel => 'مستوى الألماني عندك';

  @override
  String get provLevelNote =>
      'بيساعد الزبون يختار. إذا عندك شهادة (لغة، مدرسة هون، جامعة) فيك ترفعها مع الأوراق.';

  @override
  String get levelNative => 'لغة أم';

  @override
  String get levelDegree => 'دراسة جامعية بالألماني';

  @override
  String levelTag(String level) {
    return 'ألماني $level';
  }

  @override
  String get levelSchool => 'خلّصت مدرسة بألمانيا';

  @override
  String get intCertifiedHint =>
      'الزبون طالب ترجمة مصدّقة (محلّفة). إذا إنت مو محلّف، وضّحلو هالشي بالسعر قبل ما ياخدك.';

  @override
  String get setYou => 'إنت';

  @override
  String get setWork => 'شغلك معنا';

  @override
  String get setHelp => 'مساعدة وقانوني';

  @override
  String get reqWhere =>
      'كل طلب بعتّو بيطلع هون، والرد عليه بيكون جوّاه. للأسئلة العامة في «الرسائل».';

  @override
  String get partMorning => 'الصبح';

  @override
  String get partMidday => 'الظهر';

  @override
  String get partAfternoon => 'بعد الظهر';

  @override
  String get partEvening => 'المسا';

  @override
  String get authTabSignIn => 'عندي حساب';

  @override
  String get authTabSignUp => 'حساب جديد';

  @override
  String get authIntroSignIn => 'ادخل بإيميلك وكلمة السر تبعك.';

  @override
  String get authIntroSignUp =>
      'اكتب إيميلك واختار كلمة سر. منبعتلك رمز من 6 أرقام على الإيميل لنتأكد إنو إلك.';

  @override
  String get authPassword => 'كلمة السر';

  @override
  String get authPasswordNew => 'كلمة سر جديدة (8 حروف أو أكتر)';

  @override
  String get authBadPassword => 'كلمة السر لازم تكون 8 حروف أو أكتر.';

  @override
  String get authWrongPassword => 'الإيميل أو كلمة السر غلط.';

  @override
  String get authNotConfirmed =>
      'حسابك لسّا ما تأكّد. بعتنالك رمز جديد على الإيميل.';

  @override
  String get authWeakPassword => 'كلمة السر ضعيفة. اختار وحدة أطول.';

  @override
  String get authSignInGo => 'ادخل';

  @override
  String get authSignUpGo => 'اعمل حساب';

  @override
  String get authForgot => 'نسيت كلمة السر؟';

  @override
  String get authForgotIntro =>
      'اكتب إيميلك، ومنبعتلك رمز لتختار كلمة سر جديدة.';

  @override
  String get authResetGo => 'احفظ كلمة السر الجديدة';

  @override
  String get authSignUpCodeHint =>
      'إذا كان عندك حساب من قبل، ما رح يوصلك رمز: ارجع لـ «عندي حساب».';

  @override
  String get authResend => 'ابعتلي الرمز مرة تانية';

  @override
  String get authBack => 'رجوع';

  @override
  String get dialSearch => 'دوّر على البلد أو الرقم (مثلاً ألمانيا أو 49)';

  @override
  String get walletLockedSave =>
      'أوراقي انقفلت لحالها. افتحها وجرّب مرة تانية.';

  @override
  String get wTabPapers => 'قائمة أوراقي';

  @override
  String get wTabNumbers => 'أرقامي المهمة';

  @override
  String get wSettings => 'إعدادات أوراقي';

  @override
  String get wdDriving => 'شهادة السواقة';

  @override
  String get cardFill => 'عبّي أو عدّل أرقامي';

  @override
  String get provAddress => 'عنوان المكتب';

  @override
  String get provAddressHint => 'إذا عندك مكتب: الشارع والرقم والمدينة';

  @override
  String get mfaSetupTitle => 'دخول الموظفين بخطوتين';

  @override
  String get mfaSetupIntro =>
      'لتحمي أوراق الزبائن، لوحة المكتب بدها رمز تاني فوق كلمة السر. نزّل تطبيق رموز ببلاش (Google Authenticator أو Microsoft Authenticator)، وبعدين اكبس «فعّل».';

  @override
  String get mfaStart => 'فعّل';

  @override
  String get mfaTitle => 'الرمز من تطبيق الرموز';

  @override
  String get mfaIntro =>
      'افتح تطبيق الرموز، واكتب الرمز يلي بيبيّن جنب «Hulul».';

  @override
  String get mfaStep1 => '1. ضيف حلول لتطبيق الرموز:';

  @override
  String get mfaOpenApp => 'افتح بتطبيق الرموز (على نفس الموبايل)';

  @override
  String get mfaOrKey =>
      'أو امسح الكود من موبايل تاني، أو اكتب هالمفتاح بتطبيق الرموز:';

  @override
  String get mfaStep2 => '2. اكتب الرمز يلي طلع بتطبيق الرموز:';

  @override
  String get mfaCode => 'الرمز (6 أرقام)';

  @override
  String get mfaWrong =>
      'الرمز غلط أو خلص وقتو. استنى رمز جديد بالتطبيق وجرّب.';

  @override
  String get cardFinanzamt => 'اسم الفينانز أمت (إذا بتعرفو)';

  @override
  String get cardBankName => 'اسم البنك';

  @override
  String get cardBic => 'رمز البنك BIC (إذا موجود)';

  @override
  String get cardJobcenter => 'أي جوب سنتر';

  @override
  String get cardFamilienkasse => 'أي فاميلين كاسه';

  @override
  String get cardWohngeldstelle => 'مكتب الفونغيلد (المدينة)';

  @override
  String get cardAbhName => 'أي دائرة أجانب (المدينة)';

  @override
  String get cgPersonal => 'معلوماتي الشخصية';

  @override
  String get cgHealth => 'التأمين الصحي';

  @override
  String get cgBank => 'البنك';

  @override
  String get cgTax => 'الضريبة';

  @override
  String get cgPension => 'التقاعد';

  @override
  String get cgJobcenter => 'الجوب سنتر';

  @override
  String get cgKindergeld => 'الكيندرغيلد';

  @override
  String get cgWohngeld => 'الفونغيلد';

  @override
  String get cgResidence => 'دائرة الأجانب';

  @override
  String get cardAddMore => 'لسّا فيك تضيف:';

  @override
  String get cardCopyGroup => 'انسخ هالقسم بالألماني';

  @override
  String cardNeedsName(String name) {
    return 'اكتب $name كمان، بلاه ما حدا بيعرف لوين بيخص الرقم.';
  }

  @override
  String cardMissingName(String names) {
    return 'ناقص: $names. اكبس لتكمّل.';
  }

  @override
  String get accountPassword => 'غيّر كلمة السر';

  @override
  String get accountPasswordTitle => 'كلمة سر جديدة';

  @override
  String get accountPasswordAgain => 'اكتبها مرة تانية';

  @override
  String get accountPasswordMismatch => 'الكلمتين مو متل بعض.';

  @override
  String get accountPasswordShort => 'لازم 8 حروف أو أكتر.';

  @override
  String get accountPasswordDone => 'تغيّرت كلمة السر ✓';

  @override
  String get accountPasswordFailed =>
      'ما زبط. جرّب كمان مرة أو اختار كلمة سر تانية.';

  @override
  String get close => 'سكّر';

  @override
  String get wdAnmeldung => 'ورقة تسجيل السكن (الملدنة)';

  @override
  String get wdSocial => 'رقم الضمان الاجتماعي';

  @override
  String get wdWork => 'عقد الشغل';

  @override
  String get wdRent => 'عقد البيت';

  @override
  String get wdLanguage => 'شهادة اللغة';

  @override
  String get wdDegree => 'شهادة جامعة أو معادلة';

  @override
  String get wdBescheid => 'قرار من دائرة';

  @override
  String get wdVaccination => 'دفتر التطعيم';

  @override
  String get wdVollmacht => 'وكالة';

  @override
  String get secWork => 'الشغل والبيت';

  @override
  String get wdTitle => 'اسم الورقة';

  @override
  String get wdTitleHint => 'مثلاً: عقد الكهربا';

  @override
  String get wdTitleNeeded => 'اكتب اسم الورقة.';

  @override
  String get walletPick => 'شو بدك تعبّي؟';

  @override
  String get walletPickSub => 'اختار ورقة. كل ما تعبّي وحدة، بتطلع من القائمة.';

  @override
  String get walletPickOther => 'ورقة تانية، سمّيها إنت';

  @override
  String get walletFilled => 'الأوراق اللي عبّيتها';

  @override
  String get walletNoneYet => 'لسّا ما عبّيت ولا ورقة لهالشخص.';

  @override
  String get famAddShort => 'ضيف شخص';

  @override
  String get famEditShort => 'عدّل';

  @override
  String get shareOffice => 'ابعت للمكتب';

  @override
  String get shareTitle => 'شو بدك تبعت لمكتب حلول؟';

  @override
  String get shareNote =>
      'بتنبعت لمكتب حلول بس، مشان يتواصلوا معك أسرع ويعبّولك الطلبات. ما حدا غيرهم بيشوفها.';

  @override
  String get shareNumbers => 'الأرقام المهمة';

  @override
  String get sharePhotos => 'مع الصور';

  @override
  String get shareSend => 'ابعت';

  @override
  String get shareSent => 'انبعتت للمكتب ✓ بتلاقيها بطلباتك.';

  @override
  String get shareNothing => 'اختار شي واحد عالأقل.';

  @override
  String get shareFailed => 'ما انبعتت. جرّب كمان مرة.';

  @override
  String get shareNeedsAccount => 'لازم تفوت عحسابك أول.';

  @override
  String shareHead(Object name) {
    return 'معلومات $name للمكتب';
  }

  @override
  String get reqOpen => 'وصل للمكتب';

  @override
  String get reqDoneShort => 'خلص ✓';

  @override
  String get reqMarkDone => 'خلّص الطلب ✓';

  @override
  String get reqReopen => 'رجّعو مفتوح';

  @override
  String get reqDoneLine => 'خلص الطلب ✓';

  @override
  String get reqReopenLine => 'رجع الطلب مفتوح';

  @override
  String get offerTitle => 'سعر من مكتب حلول';

  @override
  String get offerStartNote => 'بعد الموافقة والدفع منبلّش الشغل.';

  @override
  String get offerPayOnline => 'ادفع وبلّشوا فوراً';

  @override
  String get offerPayOffice => 'بدفع بالمكتب';

  @override
  String get offerNo => 'لا، شكراً';

  @override
  String get answerOnline => 'موافقة – الدفع أونلاين';

  @override
  String get answerNo => 'ما في موافقة هالمرة';

  @override
  String get offerPaid => 'انبعت الدفع ✓ منبلّش الشغل.';

  @override
  String get offerPayNow => 'ادفع هلّق';

  @override
  String get offerAtOffice => 'بتدفع بالمكتب وقت ما تجي.';

  @override
  String get offerWaiting => 'لسّا الزبون ما رد.';

  @override
  String get offerSend => 'ابعت سعر';

  @override
  String get offerAmount => 'السعر باليورو';

  @override
  String get offerWhat => 'شو بيشمل السعر؟';

  @override
  String get offerWhatHint => 'مثلاً: تعبئة طلب الكيندرغلد وإرسالو';

  @override
  String get offerAmountBad => 'اكتب سعر صحيح، مثلاً 40';

  @override
  String get offerSent => 'انبعت السعر ✓';

  @override
  String get vmTitle => 'وكالة للمكتب';

  @override
  String get vmIntro =>
      'وكالة وحدة شاملة: مكتب حلول بيقدر يتواصل باسمك مع الدوائر والمكاتب بكل ألمانيا ليسأل وياخد معلومات وبيانات عنك (متل وين وصل ملفك وكشف الملف)، ويبعت أوراق ويستلم ردود ويحجز مواعيد. هاد مو تمثيل قانوني: ما منقدّم اعتراض ولا دعوى ولا منروح محكمة. القرارات والمبالغ بتضل إلك إنت، وبتقدر تلغي الوكالة بأي وقت.';

  @override
  String get vmName => 'اسمك الكامل (متل الإقامة)';

  @override
  String get vmAddress => 'العنوان الكامل';

  @override
  String get vmScope => 'شو بتشمل؟';

  @override
  String get vmPlace => 'مكان التوقيع (المدينة)';

  @override
  String get vmSign => 'وقّع هون بإصبعك';

  @override
  String get vmSignAgain => 'امسح ووقّع من جديد';

  @override
  String get vmNote =>
      'بتنبعت كـ PDF لمكتب حلول جوّا طلبك، وبتنحفظ نسخة بأوراقك إذا كانت مفتوحة. وكالة وحدة بتكفي لكل الخدمات.';

  @override
  String get vmSend => 'وقّع وابعت للمكتب';

  @override
  String get vmPreview => 'شوف الورقة قبل';

  @override
  String get vmFillFirst => 'عبّي الاسم وتاريخ الميلاد والعنوان الكامل أول شي.';

  @override
  String get vmSignFirst => 'وقّع بالمربع أول.';

  @override
  String get vmSent => 'انبعتت الوكالة للمكتب ✓';

  @override
  String get vmChatText => 'هي الوكالة موقّعة.';

  @override
  String get vmTile => 'وكالة للمكتب';

  @override
  String get soon => 'قريباً';

  @override
  String get payAtOfficeOnly => 'بتدفع بالمكتب يوم الموعد.';

  @override
  String get payNoteOffice =>
      'الموعد بينحفظ هلّق، والدفع بالمكتب. إذا ما فيك تجي، خبّرنا بأقرب وقت.';

  @override
  String get bookOnly => 'احجز';

  @override
  String get offerAccept => 'موافق، بجي عالمكتب';

  @override
  String get answerYes => 'موافقة ✓ الدفع بالمكتب';

  @override
  String get provTerms => 'قريت شروط الشراكة وبوافق عليها.';

  @override
  String get provTermsRead => 'اقرأ شروط الشراكة';

  @override
  String get provTermsTitle => 'شروط الشراكة';

  @override
  String get provTermsShort =>
      'بالمختصر:\n• حلول بس بيوصلك بالزبون. الاتفاق والسعر والفاتورة بينك وبين الزبون مباشرة.\n• ولا يورو من الزبون بيمر بحلول.\n• الترجمة المحلّفة بس إذا إنت محلّف رسمياً.\n• أوراق الزبون بتستعملها بس للطلب، وبتحذفها بعد 30 يوم عالأكتر.\n• إنت مسؤول عن جودة شغلك.\n• أي تغيير بالشروط منخبّرك فيه قبل 15 يوم.\nالنص الكامل الملزم بالألماني تحت.';

  @override
  String get inboxClear => 'امسح الكل';

  @override
  String get inboxClearQ => 'بدك تمسح كل الإشعارات؟ الطلبات نفسها ما بتنحذف.';

  @override
  String get lgContracts => 'العقود والاشتراكات';

  @override
  String get ltKuendigung => 'إلغاء عقد';

  @override
  String get ltWiderruf => 'تراجع عن عقد خلال 14 يوم';

  @override
  String get ltAddress => 'غيّرت عنواني – خبّر الدوائر والشركات';

  @override
  String get ltDeadline => 'بدي مهلة أطول لأبعت الأوراق';

  @override
  String get ltCertificate => 'بدي ورقة رسمية';

  @override
  String get lmKuendigung =>
      'معناها: «بلغي عقدي بأقرب موعد مسموح، وبرجو تأكدولي الإلغاء كتابياً.» ما في داعي تكتب سبب، وإذا ما بتعرف مدة الإلغاء، الرسالة بتقول «بأقرب موعد مسموح». الشركات لازم يكون عندها زر إلغاء بموقعها (Kündigungsbutton)، وكمان فيك تبعتها إيميل أو بالبريد. احتفظ بإثبات إنك بعتها.';

  @override
  String get lmWiderruf =>
      'معناها: «بتراجع عن العقد يلي عملتو بتاريخ كذا.» بيمشي عادةً خلال 14 يوم إذا العقد انعمل أونلاين أو بالتلفون أو عالباب، مو بالمحل. شوف بالعقد قديش مدة التراجع وابعت بسرعة.';

  @override
  String get lmAddress =>
      'معناها: «من تاريخ كذا صار عنواني الجديد كذا، برجو تغيّروه عندكن.» ابعتها للجوب سنتر، صندوق العائلة، التأمين، البنك، الكهربا… وما تنسى تسجّل عنوانك الجديد بالبلدية (Anmeldung) خلال أسبوعين.';

  @override
  String get lmDeadline =>
      'معناها: «طلبتو مني أوراق لحد تاريخ كذا، وما بقدر جيبها بالوقت، برجو تعطوني مهلة أطول.» ابعتها قبل ما تخلص المهلة. هي رسالة طلب، مو اعتراض. إذا البوست فيه قرار أو رفض، ابعتلنا ياه.';

  @override
  String get lmCertificate =>
      'معناها: «برجو تعطوني ورقة كذا، لأني محتاجها لـ…» مثلاً من المؤجر (Mietbescheinigung)، من الشغل (Arbeitsbescheinigung)، أو من المدرسة (Schulbescheinigung).';

  @override
  String get lfContract => 'شو بدك تلغي؟';

  @override
  String get lfContractWhat => 'شو العقد؟ (اسم الشركة أو الشي، مثلاً Vodafone)';

  @override
  String get lfMyAddress =>
      'عنوانك (الشارع ورقم البيت، الرمز البريدي والمدينة)';

  @override
  String get lfAddressHint => 'Musterstraße 1, 04109 Leipzig';

  @override
  String get lfWhen => 'إيمتى ينتهي؟';

  @override
  String get lfEndDate => 'التاريخ يلي بدك ينتهي فيه';

  @override
  String get lfKeepNumber => 'بدي آخد رقمي لشركة جديدة';

  @override
  String get lfMeter => 'رقم العداد وقراءته (إذا عم تنقل)';

  @override
  String get lfIban => 'الآيبان تبع حسابك الجديد (ليرجعولك الباقي)';

  @override
  String get lfSepa => 'وقّفوا سحب المبالغ من حسابي بعد ما ينتهي العقد';

  @override
  String get lfNewAddress => 'العنوان الجديد';

  @override
  String get lfOldAddress => 'العنوان القديم';

  @override
  String get lfDeadline => 'المهلة يلي بالبوست (لحد إيمتى)';

  @override
  String get lfUntil => 'لحد إيمتى بدك المهلة؟';

  @override
  String get lfWhy =>
      'السبب (بالألماني إذا بتقدر، مثلاً ich auf einen Termin warte)';

  @override
  String get lfCertWhat => 'شو الورقة؟ (بالألماني)';

  @override
  String get lfCertHint => 'Mietbescheinigung';

  @override
  String get lfPurpose => 'لشو بدك ياها؟ (مثلاً das Jobcenter)';

  @override
  String get loPhone => 'موبايل';

  @override
  String get loInternet => 'إنترنت وتلفون البيت';

  @override
  String get loEnergy => 'كهربا أو غاز';

  @override
  String get loGym => 'نادي رياضي';

  @override
  String get loInsurance => 'تأمين';

  @override
  String get loSubscription => 'اشتراك (جريدة، ستريمنغ…)';

  @override
  String get loFlat => 'البيت (عقد الإيجار)';

  @override
  String get loJob => 'الشغل';

  @override
  String get loBank => 'حساب بنك';

  @override
  String get loClub => 'جمعية أو نادي';

  @override
  String get loOtherContract => 'شي تاني';

  @override
  String get loWhenNext => 'بأقرب وقت مسموح';

  @override
  String get loWhenDate => 'بتاريخ معيّن';

  @override
  String get lwPaperFlat =>
      'انتبه: إلغاء عقد البيت لازم يكون عالورق وموقّع بإيدك (وبإيد كل يلي موقّعين عالعقد). إيميل أو واتساب ما بيمشي. اطبع الـPDF ووقّع، وابعتها بالبريد المسجّل (Einschreiben) أو سلّمها بإيدك وخود توقيع إنها وصلت.';

  @override
  String get lwPaperJob =>
      'انتبه: الاستقالة من الشغل لازم تكون عالورق وموقّعة بإيدك. إيميل أو واتساب ما بيمشي. اطبع الـPDF ووقّع وسلّمها. وسجّل بسرعة بمكتب العمل (Agentur für Arbeit) إنك عم تدوّر شغل.';

  @override
  String get lettersPdf => 'PDF للطباعة';

  @override
  String get rateAsk => 'كيف كانت خدمتنا؟';

  @override
  String get rateThanks => 'شكراً لرأيك 🙏';

  @override
  String get rateGotUp => 'الزبون كان مبسوط 👍';

  @override
  String get rateGotDown => 'الزبون مو مبسوط 👎 – تواصل معو';

  @override
  String get inboxAll => 'رسائلي';

  @override
  String get inboxOfficeSub => 'اسألنا أي شي، منرد عليك هون';

  @override
  String get inboxRequests => 'محادثات طلباتك';

  @override
  String get inboxNewAnswer => 'رد جديد';

  @override
  String get vmScopeAll => 'كل الدوائر والأمور الإدارية، بكل ألمانيا';

  @override
  String get vmScopeAllText =>
      'مثلاً: الجوب سنتر ومكتب العمل، صندوق العائلة (الكندر جيلد)، دائرة الأجانب والتجنيس، البلدية، السوسيال ودعم الإيجار، التأمين الصحي والتقاعد، المالية، المدارس والروضات، والمؤجر وشركات الكهربا والتلفون. بتمشي كمان إذا كانت الدائرة بمدينة تانية متل برلين أو إيرفورت.';

  @override
  String get bkTitle => 'نسخة احتياطية لأوراقك';

  @override
  String get bkNote =>
      'إذا غيّرت موبايلك أو ضاع، أوراقك بتروح. احفظ نسخة مقفولة بكلمة سر عندك إنت: بالدرايف، أو ابعتها لحالك عالواتساب. حلول ما بيشوفها.';

  @override
  String get bkSave => 'احفظ نسخة';

  @override
  String get bkRestore => 'رجّع نسخة';

  @override
  String get bkPw => 'كلمة سر النسخة';

  @override
  String get bkPwWarn =>
      'احفظ كلمة السر منيح. إذا نسيتها، ما حدا بيقدر يفتح النسخة، ولا حتى حلول.';

  @override
  String get bkWorking => 'لحظة، عم نجهّز...';

  @override
  String get bkFailed => 'ما زبطت. جرّب كمان مرة.';

  @override
  String get bkWrongPassword => 'كلمة السر غلط.';

  @override
  String get bkNotBackup => 'هالملف مو نسخة من حلول.';

  @override
  String bkRestored(Object n) {
    return 'رجعت $n ورقة ✓';
  }

  @override
  String get trTitle => 'اطلب مترجم';

  @override
  String get trIntro =>
      'اختار المترجم المناسب إلك وتواصل معو مباشرة. الاتفاق على الموعد والسعر بيكون بينك وبينو.';

  @override
  String get trSearch => 'دوّر بالمدينة أو الرمز البريدي';

  @override
  String get trSearchHint => 'مثلاً: Leipzig أو 04315';

  @override
  String get trNone =>
      'لسّا ما في مترجمين مسجّلين. مكتب حلول عم يضيفهن قريباً.';

  @override
  String get trNoMatch =>
      'ما لقينا مترجم بهالمدينة أو هالرقم. جرّب مدينة قريبة، أو خلّي المكتب يدوّرلك.';

  @override
  String get trAskOffice => 'ما لقيت مترجم؟ خلّي مكتب حلول يدوّرلك';

  @override
  String get winNoon => 'الظهر';

  @override
  String get arrDoc =>
      'في ورقة بتخص الموعد؟ (بوست من الشرطة أو المحكمة أو من جهة رسمية)';

  @override
  String get docNote =>
      'إذا عندك ورقة، صوّرها أو ارفعها حتى يعرف المختص شو القصة من أول موعد.';

  @override
  String get docUpload => 'صوّر الورقة أو ارفعها';

  @override
  String get docFileMissing =>
      'صوّر الورقة أو ارفعها، أو اختار «رح ابعتها بعدين».';

  @override
  String get arrVollmachtHint =>
      'منحجزلك بمعلوماتك المحفوظة. إذا عملت وكالة للمكتب مرّة وحدة، ما منرجع نسألك عن كل رقم.';

  @override
  String get arrVollmachtBtn => 'الوكالة';

  @override
  String get trChecked => 'مسجّل لدى حلول ✓';

  @override
  String get trUnchecked => 'غير متحقَّق منه';

  @override
  String get trOpenTitle => 'مكاتب ترجمة تانية';

  @override
  String get trOpenSub =>
      'من الخرائط المفتوحة بلايبزيغ، ومكتب حلول ما تحقّق منهن. بجوجل في أكتر.';

  @override
  String get trGoogle => 'دوّر بجوجل على مكاتب ترجمة عربية';

  @override
  String get trOpenGoogle => 'افتح بجوجل';

  @override
  String get trWebsite => 'الموقع';

  @override
  String get cardPlz => 'الرمز البريدي (PLZ)';

  @override
  String get cardCity => 'المدينة';

  @override
  String get cardNationality => 'الجنسية';

  @override
  String get cardBirthPlace => 'مكان الولادة';

  @override
  String get cardEmployer => 'اسم الشركة يلي بتشتغل فيها';

  @override
  String get cardNetIncome => 'الراتب الصافي بالشهر (€)';

  @override
  String get cardWorkSince => 'من إيمتى بتشتغل عندهن';

  @override
  String get cardLandlord => 'صاحب البيت أو شركة الإيجار';

  @override
  String get cardRent => 'الإيجار الكامل بالشهر (Warmmiete، €)';

  @override
  String get cardFlatSize => 'مساحة البيت (م²)';

  @override
  String get cgWork => 'الشغل';

  @override
  String get cgHousing => 'السكن';

  @override
  String get wnPassport => 'رقم جواز السفر';

  @override
  String get wnResidence => 'رقم بطاقة الإقامة';

  @override
  String get wnIdCard => 'رقم الهوية';

  @override
  String get wnHealth => 'رقم التأمين الصحي';

  @override
  String get wnDriving => 'رقم شهادة السواقة';

  @override
  String get wnSocial => 'رقم التأمين التقاعدي (Rentenversicherungsnummer)';

  @override
  String get wnCertificate => 'رقم الوثيقة (إذا في)';

  @override
  String get wnLevel => 'المستوى';

  @override
  String get wnFile => 'رقم الملف (Aktenzeichen)';

  @override
  String get wnOther => 'الرقم (إذا في)';

  @override
  String get weValid => 'صالح لتاريخ';

  @override
  String get weContractEnd => 'العقد بيخلص بتاريخ (إذا محدّد)';

  @override
  String get weValidOptional => 'صالح لتاريخ (إذا في)';

  @override
  String get trOfficeKind => 'مكتب ترجمة';

  @override
  String get vmBirth => 'تاريخ الميلاد';

  @override
  String get vmNameErr => 'اكتب الاسم الكامل (الاسم والكنية)';

  @override
  String planIncOffice(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n استشارات بالمكتب لكل شخص بالشهر، حسب المواعيد الفاضية',
      one: 'استشارة وحدة بالمكتب لكل شخص بالشهر، حسب المواعيد الفاضية',
    );
    return '$_temp0';
  }

  @override
  String get planRuleNew =>
      'الاشتراك بيشمل البوست يلي بيوصلك بعد ما تشترك. البوست الأقدم منشتغل عليه بالسعر العادي.';

  @override
  String planRuleFair(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'لحد $n معاملات جديدة لكل شخص بالشهر. إذا في أكتر، منتفق معك على سعر مخفّض قبل ما نبلّش.',
    );
    return '$_temp0';
  }

  @override
  String get planRuleConsult =>
      'الاستشارة يلي ما استعملتها بالشهر ما بتنتقل للشهر يلي بعدو.';

  @override
  String get homeAdminBar => 'إنت مدير المكتب: افتح لوحة الإدارة';

  @override
  String homeHelloName(String name) {
    return 'أهلاً $name 👋';
  }

  @override
  String get homeSearchHint => 'دوّر على دكتور، محامي أو مترجم…';

  @override
  String get cardArrangeSub => 'دكتور، محامي أو غيرو';

  @override
  String get cardInterpretSub => 'مترجمين بلايبزيغ';

  @override
  String get catDriving => 'مدارس سواقة';

  @override
  String get catLanguage => 'مدارس لغة ألمانية';

  @override
  String get offerNoRefund =>
      'بالدفع بتطلب منّا نبلّش فوراً. إذا تراجعت خلال 14 يوم، بتدفع بس قيمة الخدمات اللي انعملت. وحق التراجع بيخلص لما الخدمة تنعمل كاملة.';

  @override
  String offerStarted(String when) {
    return '✓ بلّشنا الشغل على طلبك: $when';
  }

  @override
  String get homeAsk => 'شو بتحتاج اليوم؟';

  @override
  String get homeHeroTitle => 'وصلك بوست وما فهمته؟';

  @override
  String get homeHeroSub =>
      'صوّر البوست أو احكيلنا شو المعاملة، ومنتابعها عنك.';

  @override
  String get homeHeroScan => 'صوّر البوست';

  @override
  String get homeHeroFile => 'ارفع ملف';

  @override
  String get homeConsultTitle => 'استشارة مع مكتب حلول';

  @override
  String get homeToday => 'اليوم';

  @override
  String get homeTomorrow => 'بكرة';

  @override
  String get homeBook => 'احجز استشارة';

  @override
  String get homeMore => 'خدمات تانية';

  @override
  String get homeLettersSub => 'إلغاء عقد، تغيير عنوان، مهلة';

  @override
  String get homeHelpShort => 'أرقام الطوارئ';

  @override
  String get homeHelpShortSub => 'إسعاف، شرطة، دكتور بالليل';

  @override
  String get homePlanPill => 'اشترك';

  @override
  String get homePlanPillSub => 'كل أوراقك علينا';

  @override
  String get reqStartTitle => 'لسّا ما بعتّ ولا طلب';

  @override
  String get reqStartSub => 'اختار من هون ومنبلّش معك فوراً:';

  @override
  String get setGuest => 'أهلاً فيك';

  @override
  String get setGuestSub => 'سجّل دخول لتبعت طلباتك وتتابعها';

  @override
  String get setSubActive => 'مشترك ✓';

  @override
  String get setSubNone => 'بدون اشتراك';

  @override
  String get profileNumbersHint =>
      'رقم التأمين الصحي والتقاعدي، الرقم الضريبي، الآيبان وغيرهن: بتحطهن بـ«أوراقي» ← «أرقامي المهمة».';

  @override
  String get profileNumbersGo => 'افتح أرقامي المهمة';

  @override
  String get homeConsultLabel => 'أقرب موعد فاضي:';

  @override
  String get homeAtHour => 'الساعة';

  @override
  String get vmAskTitle => 'وقّع الوكالة مرة وحدة';

  @override
  String get vmAskBody =>
      'هيك منقدر نحكي مع الدوائر ونتابع طلبك عنك. بتاخد دقيقة، وبتقدر تلغيها بأي وقت.';

  @override
  String get vmAskYes => 'وقّع هلق';

  @override
  String get vmAskLater => 'بعدين';

  @override
  String get vmHomeSub => 'وقّعها مرة وحدة لنتابع عنك';

  @override
  String get vmHomeSigned => 'موقّعة ✓';

  @override
  String get chatHoldHint => 'اضغط مطوّل لتسجّل، وشيل إصبعك لتبعت';

  @override
  String get chatSlideCancel => 'اسحب للإلغاء';

  @override
  String get chatSend => 'إرسال';

  @override
  String get chatTyping => 'عم يكتب…';

  @override
  String get chatTickSent => 'انبعتت';

  @override
  String get chatTickDelivered => 'وصلت';

  @override
  String get chatTickRead => 'انقرأت';

  @override
  String get officeSeeAsClient => 'شوف كزبون';

  @override
  String get officeModeSwitchOn => 'وضع المكتب شغّال';

  @override
  String get officeModeSwitchOff => 'إنت هلّق متل الزبون';

  @override
  String get officeModeSwitchOnSub =>
      'بتشوف كل الزبائن وبترد عليهن باسم مكتب حلول. طفيه لتشوف التطبيق متل الزبون.';

  @override
  String get officeModeSwitchOffSub => 'شغّله لترجع للمكتب وترد عالزبائن.';

  @override
  String get notFoundText => 'هالصفحة مو موجودة، يمكن الرابط قديم.';

  @override
  String get notFoundHome => 'ارجع للرئيسية';

  @override
  String get offerStartNoteOffice =>
      'بس توافق، منبلّش الشغل فوراً، وبتدفع بالمكتب.';

  @override
  String get callOffice => 'مكتب حلول';

  @override
  String get callClient => 'الزبون';

  @override
  String get callButton => 'اتصال صوتي';

  @override
  String get callPreparing => 'عم نجهّز المكالمة…';

  @override
  String get callRinging => 'عم يرن…';

  @override
  String get callIncomingSub => 'مكالمة صوتية بالتطبيق';

  @override
  String get callConnecting => 'عم نوصل…';

  @override
  String get callAccept => 'ردّ';

  @override
  String get callDecline => 'رفض';

  @override
  String get callHangUp => 'إنهاء';

  @override
  String get callMute => 'كتم';

  @override
  String get callSpeaker => 'سمّاعة';

  @override
  String get callBack => 'رجوع';

  @override
  String get callPrivate => 'المكالمة مشفّرة ومباشرة، وما بتتسجّل.';

  @override
  String get callEnded => 'انتهت المكالمة';

  @override
  String get callDeclinedOffice => 'الزبون رفض المكالمة';

  @override
  String get callMissedOffice => 'ما في رد';

  @override
  String get callMissedClient =>
      'فاتتك المكالمة. منرجع منتصل، أو اكتبلنا جوّا الموعد.';

  @override
  String get callFailed =>
      'ما زبط الاتصال. جرّب مرة تانية أو اكتبلنا جوّا الموعد.';

  @override
  String get callBusy => 'الزبون عم يحكي بمكالمة تانية';

  @override
  String get callNotAllowed => 'ما فيك تتصل بهالحساب';

  @override
  String get callMicDenied =>
      'لازم تسمح للتطبيق يستعمل المايك من إعدادات الموبايل';

  @override
  String get callChat => 'رسائل الموعد';

  @override
  String get callDataSaver => 'توفير النت';

  @override
  String get callDataSaverOn => 'توفير النت شغّال';

  @override
  String get callRateAsk => 'كيف كانت المكالمة؟';

  @override
  String get callRateGood => 'منيحة';

  @override
  String get callRateBad => 'مو منيحة';

  @override
  String get callRateThanks => 'شكراً، وصلنا رأيك ✓';

  @override
  String get callDeclinedByOffice => 'المكتب مشغول هلّق، جرّب بعد شوي';

  @override
  String get callNotTime =>
      'الاتصال بالمكتب بيكون بوقت استشارتك المحجوزة بالمكالمة';

  @override
  String get callMissedYou => 'فاتتك المكالمة';

  @override
  String get callBarTalking => 'مكالمة شغّالة · اضغط لترجع';

  @override
  String get callBarRinging => 'مكالمة · اضغط لترجع';

  @override
  String get callOfficeNow => 'اتصل بالمكتب';

  @override
  String get callLogTalked => 'مكالمة صوتية';

  @override
  String get callLogMissed => 'مكالمة فائتة';

  @override
  String get callLogDeclined => 'مكالمة مرفوضة';

  @override
  String get callLogFailed => 'ما زبط الاتصال';

  @override
  String get callBack2 => 'رد الاتصال';

  @override
  String get callTestButton => 'جرّب صوتك';

  @override
  String get callTestTitle => 'جرّب المايك والنت قبل المكالمة';

  @override
  String get callTestHint => 'اضغط وقول جملة قصيرة، وبعدها رح تسمع صوتك.';

  @override
  String get callTestStart => 'ابدأ التجربة';

  @override
  String get callTestAgain => 'جرّب كمان مرة';

  @override
  String get callTestSpeak => 'احكي هلّق…';

  @override
  String get callTestListen => 'هلّق اسمع صوتك…';

  @override
  String get callTestDone => 'سمعت صوتك واضح؟';

  @override
  String get callTestDoneSub =>
      'إذا إيه، كلشي جاهز للمكالمة. إذا لأ، قرّب الموبايل أو جرّب مكان أهدى.';

  @override
  String get callTestNetChecking => 'عم نفحص النت…';

  @override
  String get callTestNetGood => 'النت ممتاز للمكالمة ✓';

  @override
  String get callTestNetOk => 'النت منيح للمكالمة ✓';

  @override
  String get callTestNetWeak =>
      'النت ضعيف. جرّب الواي فاي، أو شغّل «توفير النت» بالمكالمة.';

  @override
  String get callTestNetNone => 'ما في اتصال بالنت هلّق';

  @override
  String get callReminderTitle => 'استشارتك بالمكالمة بعد 10 دقايق';

  @override
  String get callReminderBody =>
      'خليك بمكان هادي. منتصل فيك، أو اتصل إنت من التطبيق.';

  @override
  String get callReminderOffice => 'استشارة بالمكالمة بعد 10 دقايق';

  @override
  String get payCallLater =>
      'الموعد بيتأكّد فوراً إذا الوقت فاضي، وبوقته فيك تتصل بالمكتب من التطبيق. الدفع أونلاين رح يشتغل قريباً، ولهلّق المكتب بيخبّرك كيف تدفع.';

  @override
  String get adminAppName => 'حلول – الإدارة';

  @override
  String get wrongAppOfficeTitle => 'هاد حساب مكتب حلول';

  @override
  String get wrongAppOfficeBody =>
      'حسابات المكتب بتشتغل بتطبيق «حلول – الإدارة» بس. هالتطبيق للزبائن، فما رح توصلك عليه إشعارات ولا مكالمات المكتب.';

  @override
  String get wrongAppClientTitle => 'هالتطبيق لمكتب حلول بس';

  @override
  String get wrongAppClientBody =>
      'إذا إنت زبون، نزّل تطبيق «حلول ألمانيا» وادخل منه بنفس الحساب.';

  @override
  String get officeBookingConfirm => 'تأكيد الحجز';

  @override
  String get officeBookingCancel => 'إلغاء الحجز';

  @override
  String get officeBookingCancelAsk => 'أكيد بدك تلغي هالحجز؟';

  @override
  String get officeOpenClientChat => 'محادثة الزبون';

  @override
  String get accountEmail => 'تغيير الإيميل';

  @override
  String get accountEmailNew => 'الإيميل الجديد';

  @override
  String get accountEmailSave => 'حفظ';

  @override
  String get accountEmailSent =>
      'بعتنالك رابط تأكيد عالإيميل الجديد. افتحو ليتغيّر الإيميل.';

  @override
  String get accountEmailFailed => 'ما زبط تغيير الإيميل. جرّب كمان مرة.';

  @override
  String get officeDashTitle => 'لوحة الإدارة';

  @override
  String get officeDashWaiting => 'ناطرين رد';

  @override
  String get officeDashNewReq => 'طلبات جديدة';

  @override
  String get officeDashToday => 'مواعيد اليوم';

  @override
  String get officeDashUnpaid => 'ناطرين تأكيد أو دفع';

  @override
  String get officeClients => 'ملفات الزبائن';

  @override
  String get officeClientsSub => 'كل زبون بملف: محادثة وطلبات ومواعيد';

  @override
  String get officeBoard => 'الشغل والمواعيد';

  @override
  String get officeBoardSub => 'المواعيد، الترجمة، الشركاء';

  @override
  String get officeClientsSearch => 'دوّر بالاسم أو الرقم';

  @override
  String get officeAllTypes => 'الكل';

  @override
  String get clientFileChat => 'المحادثة';

  @override
  String get clientFilePapers => 'أوراقه ومعلوماته';

  @override
  String get clientFileRequests => 'الطلبات';

  @override
  String get clientFileBookings => 'المواعيد';

  @override
  String get clientFileNone => 'ما في شي لهلأ';

  @override
  String get clientFiles => 'الملفات اللي بعتها';

  @override
  String get clientPapersNote =>
      'أوراقه الخاصة محفوظة بتلفونه وبيشاركها هو من «أوراقي». هون بتطلع الملفات اللي بعتها مع طلباته.';

  @override
  String get caseNewRequest => 'طلب جديد';

  @override
  String get casePaid => 'مدفوع، عم نشتغل عليه';

  @override
  String get caseOfferWaiting => 'ناطر موافقتك، اضغط لتشوف';

  @override
  String get caseOfferAnswered => 'انبعت الرد';

  @override
  String get caseStatusChanged => 'تحديث على الطلب';

  @override
  String get caseOfficeReply => 'رد مكتب حلول على الطلب';

  @override
  String get caseBooking => 'حجز استشارة';

  @override
  String get caseArrange => 'طلب موعد';

  @override
  String get chatNewMenu => 'طلب أو حجز جديد';

  @override
  String get reqAgencyNeeded => 'اختار من وين البوست أو نوع الطلب';

  @override
  String get specGp => 'طبيب عام';

  @override
  String get specKids => 'أطفال';

  @override
  String get specWomen => 'نسائية';

  @override
  String get specEyes => 'عيون';

  @override
  String get specSkin => 'جلدية';

  @override
  String get specOrtho => 'عظام';

  @override
  String get specEnt => 'أنف وأذن وحنجرة';

  @override
  String get specInternal => 'باطنية';

  @override
  String get specNeuro => 'أعصاب ونفسية';

  @override
  String get specUro => 'مسالك بولية';

  @override
  String get specHeart => 'قلب';

  @override
  String get specFamily => 'أسرة وطلاق';

  @override
  String get specMigration => 'إقامة ولجوء';

  @override
  String get specCriminal => 'جنائي';

  @override
  String get specWork => 'عمل';

  @override
  String get specRent => 'إيجار وسكن';

  @override
  String get specTraffic => 'سير';

  @override
  String get specSocial => 'شؤون اجتماعية';

  @override
  String get planConsultPaid =>
      'طلباتك وأسئلتك بتبعتها جوّا التطبيق كطلب، ومنرد عليك بنفس الطلب. الاستشارة المحجوزة (بالمكتب أو باتصال) مسعّرة لحالها';

  @override
  String get kindLawyerCase => 'قضية مع محامي';

  @override
  String get lawStepSearching => 'عم نرتّب مع المحامي';

  @override
  String get lawStepFollowing => 'عم نتابع مع المحامي';

  @override
  String get lawNote =>
      'مكتب حلول بيتابع قضيتك من المكتب: بندوّرلك محامي حسب الاختصاص، بنتصل فيه وبنشرحله وضعك، وبنترجملك وبنشرحلك أي بوست بيجيك منه، وبنتابع الملف للآخر. الرأي القانوني بيعطيه المحامي بس، وأتعاب المحامي بتدفعها إلو مباشرة.';

  @override
  String get lawSpecTitle => 'نوع القضية';

  @override
  String get lawBhsTitle => 'معك ورقة مساعدة قانونية (Beratungshilfeschein)؟';

  @override
  String get lawBhsYes => 'إيه';

  @override
  String get lawBhsNo => 'لا';

  @override
  String get lawBhsUnknown => 'ما بعرف';

  @override
  String get lawConsent =>
      'بوافق إنو مكتب حلول يبعت أوراقي ومعلومات قضيتي للمحامي اللي بيختاره لقضيتي';

  @override
  String get lawMissing =>
      'اختار نوع القضية، واكتب اسم المحامي إذا عندك، ووافق على مشاركة الأوراق';

  @override
  String get lawFromChat => 'قضية مع محامي';

  @override
  String get lawHaveTitle => 'عندك محامي؟';

  @override
  String get lawHaveSearch => 'لا، دوّرولي على محامي';

  @override
  String get lawHaveYes => 'إيه، عندي محامي';

  @override
  String get lawLawyerName => 'اسم المحامي أو المكتب';

  @override
  String get lawLawyerContact => 'عنوان مكتب المحامي';

  @override
  String get lawCaseTitle => 'في قضية مفتوحة هلأ؟';

  @override
  String get lawCaseNo => 'لا، لسا ما بلّشت';

  @override
  String get lawCaseYes => 'إيه، في قضية شغالة';

  @override
  String get lawCaseRef => 'رقم القضية (Aktenzeichen) إذا موجود';

  @override
  String get lawConvert => 'حوّلها لقضية مع محامي';

  @override
  String get lawConvertAsk => 'نحوّل هالطلب لقضية مع محامي؟';

  @override
  String get lawConvertSub =>
      'الزبون رح يوصله طلب موافقة على مشاركة أوراقه مع المحامي. ما فيك تبعت أوراق قبل ما يوافق.';

  @override
  String get lawOpenCase => 'افتح قضية مع محامي';

  @override
  String get lawOpened => 'انفتحت القضية بملف الزبون، وناطرين موافقته';

  @override
  String get lawNoConsent => 'الزبون لسا ما وافق على مشاركة أوراقه مع المحامي';

  @override
  String get lawLogTitle => 'سجّل أوراق انبعتت للمحامي';

  @override
  String get lawLogNoFiles => 'ما في ملفات بهالطلب';

  @override
  String get lawLogLine => 'انبعت للمحامي';

  @override
  String get lawLogSave => 'سجّل';

  @override
  String get lawConsentGive => 'بوافق';

  @override
  String get navToday => 'اليوم';

  @override
  String get navRequestsOffice => 'الطلبات';

  @override
  String get navBookings => 'مواعيدي';

  @override
  String get navBookingsOffice => 'المواعيد';

  @override
  String get navClients => 'الزبائن';

  @override
  String get bfToday => 'اليوم';

  @override
  String get bfUpcoming => 'الجاية';

  @override
  String get bfUnpaid => 'بانتظار الدفع';

  @override
  String get bfAll => 'الكل';

  @override
  String get bookUpcoming => 'مواعيدي الجاية';

  @override
  String get bookPast => 'مواعيد راحت أو انلغت';

  @override
  String get bookNone => 'ما في مواعيد هون.';

  @override
  String get bookNotFound => 'ما لقينا هالموعد. يمكن انلغى أو انحذف.';

  @override
  String get bookNewConsult => 'احجز استشارة';

  @override
  String get bookNewArrange => 'احجزلي موعد';

  @override
  String get bookingTitle => 'موعدي';

  @override
  String get bookCallOpen =>
      'وقت المكالمة إجا. اضغط اتصل، والمكالمة بتسكّر لحالها لما يخلص الوقت المحجوز.';

  @override
  String get bookCallWhen =>
      'زر الاتصال بيشتغل قبل الموعد بـ5 دقايق، والمكالمة بتسكّر لحالها لما يخلص الوقت المحجوز.';

  @override
  String get bookAskOffice => 'اسأل المكتب عن هالموعد';

  @override
  String get arrNextSteps =>
      'منلاقيلك موعد ومنبعتلك الوقت بالرسائل. إذا لزم ورقة، بتطلع عندك هون.';

  @override
  String get officeClientFile => 'ملف الزبون';

  @override
  String get lawOpenCaseSub =>
      'بينفتح ملف قضية مع محامي لهالزبون، وبينطلب منه يوافق على إرسال أوراقه للمحامي.';

  @override
  String get needsYouTag => 'مطلوب منك';

  @override
  String get needsYouTitle => 'مطلوب منك';

  @override
  String get offerWaitingYou => 'في عرض سعر بانتظار ردّك تحت';

  @override
  String get requestFile => 'ملف الطلب';

  @override
  String get papersAsk => 'اطلب أوراق';

  @override
  String get papersAskHint => 'كل ورقة بسطر';

  @override
  String get papersAskTitle => 'الأوراق المطلوبة:';

  @override
  String get papersSendBtn => 'ابعت الأوراق';

  @override
  String get papersSent => 'وصلت الأوراق للمكتب';

  @override
  String get papersSentLine => 'بعتت الأوراق المطلوبة';

  @override
  String get paperPassport => 'جواز السفر';

  @override
  String get paperResidence => 'الإقامة';

  @override
  String get paperLetter => 'البوست كامل (كل الصفحات)';

  @override
  String get paperBank => 'كشف حساب البنك';

  @override
  String get paperRent => 'عقد الإيجار';

  @override
  String get paperPayslip => 'إثبات الدخل';

  @override
  String get reqStoryHow => 'اكتب أو سجّل بصوتك، متل ما بتريح.';

  @override
  String get reqStoryNeeded => 'اكتبلنا القصة أو سجّلها بصوتك';

  @override
  String get rfOpen => 'مفتوحة';

  @override
  String get rfNew => 'جديدة';

  @override
  String get rfWaiting => 'بانتظار الزبون';

  @override
  String get rfDone => 'خلصت';

  @override
  String get rfTopic => 'حسب الموضوع';

  @override
  String get voiceTapToRecord => 'اضغط وسجّل بصوتك';

  @override
  String get voiceTooShort => 'التسجيل قصير كتير';

  @override
  String voiceTapToStop(String time) {
    return 'عم نسجّل $time – اضغط لتوقف';
  }

  @override
  String voiceReady(String time) {
    return 'رسالة صوتية جاهزة $time';
  }

  @override
  String callTimeLeft(String time) {
    return 'باقي $time';
  }

  @override
  String get callTwoMinutes =>
      'باقي أقل من دقيقتين، المكالمة بتسكّر لحالها بآخر الوقت';

  @override
  String get callTimeUp => 'خلص وقت الاستشارة المحجوز';

  @override
  String get homeMainLetter => 'عندي بوست أو معاملة';

  @override
  String get homeAllServices => 'كل الخدمات';

  @override
  String get homeLessServices => 'أقل';

  @override
  String get callPapers => 'أوراق الموعد';

  @override
  String get apptTitle => 'أوراق وأسئلة هالموعد';

  @override
  String get apptHint =>
      'صوّر البوست، أو ابعت صورة أو ملف أو صوت أو رسالة. المكتب بيشوفها قبل الموعد وبوقته.';

  @override
  String get apptHintOffice =>
      'اللي بيبعته الزبون لهالموعد بيطلع هون، وفيك ترد.';

  @override
  String get apptScan => 'صوّر البوست';

  @override
  String get apptWrite => 'اكتب سؤالك…';

  @override
  String apptTag(String date) {
    return 'لموعد $date';
  }

  @override
  String countDays(int days, int hours) {
    return 'بعد $days يوم و$hours ساعة';
  }

  @override
  String countIn(String clock) {
    return 'بعد $clock';
  }

  @override
  String countOpen(String clock) {
    return 'هلأ وقت الموعد · باقي $clock';
  }

  @override
  String get countOver => 'خلص وقت الموعد';

  @override
  String get callOpensHint => 'زر الاتصال بيظهر قبل الموعد بدقيقة وبيضل لآخره.';

  @override
  String get callWaitConfirm => 'زر الاتصال بيظهر قبل الموعد بدقيقة.';

  @override
  String get voiceOnCall => 'أنت عالخط، احكي مباشرة.';

  @override
  String get voicePause => 'إيقاف مؤقت';

  @override
  String get voiceResume => 'كمّل التسجيل';

  @override
  String get turnNewOffice => 'جديد';

  @override
  String get turnNewClient => 'وصل للمكتب';

  @override
  String get turnWorkOffice => 'عم نشتغل';

  @override
  String get turnWorkClient => 'عم نشتغل عليه';

  @override
  String get turnClientOffice => 'ناطرين الزبون';

  @override
  String get turnDoneOffice => 'خلص';

  @override
  String get turnDoneClient => 'خلص ✓';

  @override
  String get rfWorking => 'شغالين';

  @override
  String get bfPast => 'القديمة';

  @override
  String unpaidBanner(int count) {
    return 'مواعيد لسا ما اندفعت: $count';
  }

  @override
  String get vmAsk => 'اطلب الوكالة';

  @override
  String get vmAsked => 'وصل طلب الوكالة للزبون';

  @override
  String get vmNeededText => 'المكتب بدو منك وكالة حتى يحكي باسمك مع الدائرة.';

  @override
  String get vmOpenBtn => 'افتح الوكالة ووقّع';

  @override
  String get vmSentBtn => 'وقّعتها وبعتّها';

  @override
  String get vmDoneLine => '✓ وقّعت الوكالة وبعتّها';

  @override
  String get newReqApptHint => 'بدك موعد عند دائرة أو طبيب؟ اكتبه هون.';

  @override
  String get todayNothing => 'ما في شي بدو تصرّف هلأ ✓';

  @override
  String get todayConfirm => 'مواعيد لسّا ما اندفعت';

  @override
  String get todayCalls => 'مواعيد اليوم';

  @override
  String get todayReply => 'رسائل بدها رد';

  @override
  String get todayRequests => 'طلبات جديدة';

  @override
  String get todayArrange => 'طلبات موعد';

  @override
  String get todayInterpret => 'طلبات ترجمة';

  @override
  String get nextWaitReply => 'رسالة بدها رد';

  @override
  String nextAppt(String when) {
    return 'موعد $when';
  }

  @override
  String get nextNewRequest => 'طلب جديد';

  @override
  String get nextWaitClient => 'ناطرين الزبون';

  @override
  String get nextNothing => 'ما في شي مستني';

  @override
  String papersFromRequest(String title) {
    return 'من طلب: $title';
  }

  @override
  String papersFromAppt(String date) {
    return 'من موعد $date';
  }

  @override
  String get papersFromChat => 'من المواعيد';

  @override
  String get papersEmpty => 'ما بعت أوراق بعد.';

  @override
  String get bookingMore => 'المزيد';

  @override
  String get walletScan => 'صوّر ورقة';

  @override
  String get walletAddNew => 'ضيف ملف جديد';

  @override
  String get walletScanSub => 'صوّرها وسمّيها، وبتنحفظ ملف PDF.';

  @override
  String get walletFromPhone => 'ملف أو صورة من الموبايل';

  @override
  String get paperName => 'شو اسم هالورقة؟';

  @override
  String get paperNameHint => 'مثلاً: الإقامة، عقد البيت';

  @override
  String get paperExpiry => 'تاريخ الانتهاء (إذا إلها)';

  @override
  String get paperSave => 'احفظ الملف';

  @override
  String get statusPaid => 'مدفوع';

  @override
  String get officeMarkPaid => 'تم الدفع (بالمكتب أو تحويل)';

  @override
  String get apptClosed =>
      'انتهى الموعد وانسكّرت المحادثة. إذا بدك تكمّل، احجز استشارة جديدة.';

  @override
  String get apptClosedOffice =>
      'انتهى الموعد وانسكّرت محادثته. كمّل مع الزبون من ملفه.';

  @override
  String get apptClosedCancelled => 'الموعد ملغي، المحادثة مسكّرة.';

  @override
  String get apptBookAgain => 'احجز استشارة جديدة';

  @override
  String planThenMonthly3(String price) {
    return 'أول دفعة بتغطي أول 3 شهور. بعدين $price كل شهر، وبتوقفو بأي وقت لآخر الشهر.';
  }

  @override
  String planRuleCap(int n, int f) {
    return 'لحد $n معاملات جديدة بالشهر للشخص، ولحد $f للعيلة. إذا في أكتر، منتفق معك على سعر مخفّض قبل ما نبلّش.';
  }

  @override
  String planRuleEarlyCancel(String post) {
    return 'إذا وقّفت الاشتراك بأول 3 شهور، بيرجعلك يلي دفعتو ناقص الخدمات يلي استعملتها بسعرها العادي (الاستشارة بسعرها، وكل بوست $post).';
  }

  @override
  String get planWant => 'بدي اشترك';

  @override
  String get planWantNote =>
      'بيوصل طلبك للمكتب، ومنحكي معك عالدفع (بالمكتب أو تحويل). بعد الدفع منفعّلك الاشتراك.';

  @override
  String get planWantTitle => 'طلب اشتراك';

  @override
  String planWantDetails(int n, String billing, String first) {
    return 'عدد الأشخاص: $n، الدفع: $billing، أول دفعة: $first';
  }

  @override
  String get planWantSent => 'وصل طلبك للمكتب. رح نحكي معك عالدفع قريباً.';

  @override
  String planUsed(int used, int cap) {
    return 'استعملت $used من $cap معاملات هالشهر';
  }

  @override
  String get officeSubTitle => 'اشتراك الزبون';

  @override
  String get officeSubNone => 'مو مشترك';

  @override
  String officeSubActive(String date) {
    return 'مشترك لحد $date';
  }

  @override
  String get officeSubOn => 'فعّل الاشتراك (دفع)';

  @override
  String get officeSubOff => 'وقّف الاشتراك';

  @override
  String get officeSubDone => 'تم.';

  @override
  String get chatLockedTitle => 'المحادثة صارت جوّا كل طلب';

  @override
  String get chatLockedText =>
      'كل موضوع إلو طلب، وجوّا الطلب بتحكي معنا وبتبعت أوراقك. افتح طلبك أو اعمل طلب جديد أو احجز استشارة.';

  @override
  String get fileIntoRequest => 'حطها بملف';

  @override
  String get fileNewTopic => 'أو طلب جديد بموضوع:';

  @override
  String get fileIntoDone => 'انحطّت بالملف.';

  @override
  String get sendWhereTitle => 'لوين نبعتها؟';

  @override
  String get sendWhereNote =>
      'بدون اشتراك، الأوراق بتروح جوّا طلب أو موعد، مشان تنحفظ بمكانها.';

  @override
  String get sendWhereNew => 'طلب جديد';

  @override
  String sendWhereBooking(String when) {
    return 'موعدي $when';
  }

  @override
  String get sendPapersTitle => 'أوراق شخصية';

  @override
  String get homeHi => 'أهلاً،';

  @override
  String homeHiName(String name) {
    return 'أهلاً $name،';
  }

  @override
  String get homeLawyer => 'قضية مع محامي';

  @override
  String get homeLawyerSub => 'منتابع قضيتك مع المحامي ومنترجملك.';

  @override
  String get accountFold => 'حسابي: الإيميل وكلمة السر والخروج';

  @override
  String get callClientFile => 'ملف الزبون';

  @override
  String get clientAllPapers => 'كل أوراقه';

  @override
  String get clientSharedLines => 'معلومات بعتها من أوراقه';

  @override
  String get staffTitle => 'المساعدين';

  @override
  String get staffSub =>
      'ضيف مساعد بإيميله. بيقدر يشتغل بكل شي، بس ما بيضيف موظفين وما بيغيّر إعدادات المصاري.';

  @override
  String get staffEmail => 'إيميل المساعد';

  @override
  String get staffAdd => 'ضيف';

  @override
  String get staffRemove => 'شيل';

  @override
  String staffRemoveAsk(String name) {
    return 'نشيل $name من المساعدين؟';
  }

  @override
  String get staffNoAccount =>
      'هالإيميل ما إلو حساب لسّا. خلّي المساعد ينزّل التطبيق ويعمل حساب أول.';

  @override
  String get staffIsAdmin => 'هاد حساب المدير، ما بيتغيّر من هون.';

  @override
  String get staffSelf => 'ما فيك تغيّر حسابك إنت.';

  @override
  String get staffDone => 'تم.';

  @override
  String get staffAdmin => 'مدير';

  @override
  String get staffNone => 'ما في مساعدين لسّا.';

  @override
  String get staffNeedsServer => 'بيشتغل بعد تحديث السيرفر (0033).';

  @override
  String get catCar => 'ورشات سيارات';

  @override
  String get catMoving => 'شركات نقل';

  @override
  String get catCleaning => 'شركات تنظيف';

  @override
  String get catRealestate => 'مكاتب عقارات';

  @override
  String get catHair => 'كوافيرات وحلاقين';

  @override
  String get reqSearchName => 'دوّر باسم الزبون';

  @override
  String get chatToRequests => 'طلباتي';

  @override
  String get pshareTitle => 'خلّي مكتب حلول يشوف ملفي';

  @override
  String get pshareOffNote => 'مطفى: أوراقك وأرقامك على موبايلك بس.';

  @override
  String get pshareOnNote =>
      'مشغّل: المكتب بيشوف نسخة من أوراقك وأرقامك وبتتحدث لحالها، مشان يعبّيلك طلباتك. بتقدر تطفيه بأي وقت.';

  @override
  String get pshareOnTitle => 'تشغيل مشاركة ملفك؟';

  @override
  String get pshareOnText =>
      'رح تنحفظ نسخة من أوراقك وأرقامك، وأوراق ولادك تحت 18 سنة (مع الصور)، بمكان خاص ما بيشوفه غير موظفين مكتب حلول، مشان يعبّولك طلباتك وأوراقك.\n\nأفراد العيلة الكبار (18 وفوق) بيدخلوا بس إذا علّمت عندهن «هو موافق».\n\nكل مرة بيفتح حدا من المكتب ملفك بتنسجل.\nإذا طفيته، بتنمسح النسخة من السيرفر.';

  @override
  String get pshareOnYes => 'موافق، شغّل';

  @override
  String get pshareOffTitle => 'وقف المشاركة؟';

  @override
  String get pshareOffText =>
      'رح تنمسح نسخة ملفك من السيرفر، والمكتب ما عاد يشوفها. أوراقك على موبايلك بتضل متل ما هي. الأوراق اللي بعتها جوّا طلباتك بتضل بالطلب.';

  @override
  String get pshareOffYes => 'وقّف وامسح النسخة';

  @override
  String get pshareOnDone => 'تمام، المكتب صار يشوف ملفك';

  @override
  String get pshareOffDone => 'وقفت المشاركة وانمسحت النسخة';

  @override
  String get pshareFailed => 'ما زبط، تأكد من الإنترنت وجرب مرة تانية';

  @override
  String get pshareLogTitle => 'مين فتح ملفي';

  @override
  String get pshareLogEmpty => 'لسا ما حدا فتحه';

  @override
  String get pshareOffice => 'مكتب حلول';

  @override
  String get pshareOfficeBtn => 'ملفه الشخصي (شاركه معنا)';

  @override
  String get pshareOfficeNone => 'الزبون ما شارك ملفه الشخصي';

  @override
  String pshareOfficeUpdated(String date) {
    return 'آخر تحديث: $date';
  }

  @override
  String get pshareOfficeLogged => 'فتح هالملف بينسجل، والزبون بيشوفه.';

  @override
  String get authTile => 'جهّز معاملتك';

  @override
  String get authTileSub => 'شو بيلزمك من أوراق؟';

  @override
  String get authIntro =>
      'اختار المعاملة، ومنقارن مع أوراقك اللي عالموبايل. القوائم إرشادية، والمكتب بيشيك حالتك.';

  @override
  String get authSearch => 'دوّر: جوب سنتر، كيندرغلد، إقامة...';

  @override
  String get authGroupMoney => 'مساعدات مالية';

  @override
  String get authGroupFamily => 'العيلة';

  @override
  String get authGroupHousing => 'السكن';

  @override
  String get authGroupResidence => 'الإقامة';

  @override
  String get authNone => 'ما لقينا شي. جرّب كلمة تانية، أو ابعت طلب عادي.';

  @override
  String authOffice(String office) {
    return 'الدائرة: $office';
  }

  @override
  String get authPapers => 'الأوراق اللي بتنطلب عادةً (إرشادية)';

  @override
  String get authHave => 'موجودة';

  @override
  String get authMissing => 'ناقصة';

  @override
  String get authExpired => 'منتهية، مو صالحة';

  @override
  String get authCheck => 'مو محفوظة بأوراقي، شيك إذا معك';

  @override
  String get authAddMissing => 'إضافة المستند الناقص';

  @override
  String get authLocked => 'أوراقك مقفولة. افتحها لنشوف شو معك وشو ناقصك.';

  @override
  String get authUnlock => 'افتح أوراقي';

  @override
  String authCount(String have, String all) {
    return 'معك $have من $all';
  }

  @override
  String get authSend => 'ابعت الطلب لمكتب حلول';

  @override
  String get authConsentTitle => 'شو بدك تبعت مع الطلب؟';

  @override
  String get authConsentNote =>
      'ما بيطلع شي من موبايلك إلا اللي بتختارو هون، وبيروح لمكتب حلول بس.';

  @override
  String get authConsentNone =>
      'ما في أوراق صالحة لتنبعت، رح تنبعت القائمة بس.';

  @override
  String get authConsentAgree => 'موافق إبعت اللي اخترتو لمكتب حلول';

  @override
  String get authSent => 'وصل طلبك لمكتب حلول';

  @override
  String get authOpenRequest => 'افتح الطلب';

  @override
  String get authHead => 'بدي مساعدة بمعاملة';

  @override
  String get authHaveTitle => 'بعتلكن هالأوراق:';

  @override
  String get authMissingTitle => 'ناقصتني:';

  @override
  String get authExpiredTitle => 'عندي بس منتهية:';

  @override
  String get authCheckTitle => 'لازم أتأكد منها:';

  @override
  String get authNote => '(القائمة إرشادية، المكتب بيشيك الحالة.)';

  @override
  String get authNr => 'رقم:';

  @override
  String get authUntil => 'صالح لـ';

  @override
  String get actMenu => 'إجراء';

  @override
  String get rejectAct => 'رفض الطلب';

  @override
  String get rejectTitle => 'ليش منرفض الطلب؟';

  @override
  String get rejectR1 => 'هاد الطلب برّا خدماتنا';

  @override
  String get rejectR2 => 'ما منقدر نساعدك فيه هلق';

  @override
  String get rejectR3 => 'ناقصنا معلومات، ابعته من جديد';

  @override
  String get rejectNote => 'سبب بكلامك (اختياري)';

  @override
  String get rejectSend => 'ارفض وابلّغ الزبون';

  @override
  String get rejectedLine => 'للأسف ما قدرنا نقبل هالطلب.';

  @override
  String get rejectedDone => 'انرفض الطلب وانبلّغ الزبون';

  @override
  String get chatPinTitle => 'محادثة حلول';

  @override
  String get chatPinSub => 'اكتب أو ابعت رسالة صوتية للمكتب بأي وقت';

  @override
  String get lawSpecOffice => 'ما بعرف، المكتب بيحدد';

  @override
  String get profileCity => 'المدينة (اختياري)';

  @override
  String get lawOffer1Label => 'تواصل مع محامي – 50 €';

  @override
  String get lawOffer1Text =>
      'منتواصل مع محامي مناسب، منشرحلو قضيتك، ومنحجزلك موعد عندو.\nأتعاب المحامي ورسوم المحكمة مو داخلة بالسعر، بتدفعها للمحامي مباشرة.';

  @override
  String get lawOffer2Label => 'متابعة القضية للآخر – 200 €';

  @override
  String get lawOffer2Text =>
      'منتابع قضيتك من البداية للنهاية: التواصل مع المحامي، الأوراق والترجمة، المواعيد، ومنخبّرك بكل جديد.\nنحن مو مكتب محاماة. أتعاب المحامي ورسوم المحكمة مو داخلة بالسعر، بتدفعها للمحامي مباشرة.';

  @override
  String get offerVmNote =>
      'بعد ما تدفع، بيطلعلك طلب توقيع الوكالة (مرة وحدة لكل الخدمات)، وبعدها منبلش.';

  @override
  String get officeMsgTitle => 'رسالة للزبون';

  @override
  String get officeMsgNote =>
      'بتنفتحلو طلب جديد اسمو «رسالة من حلول»، وبيوصلو إشعار، وبيرد جوّاه.';

  @override
  String get officeMsgSend => 'ابعت';

  @override
  String get officeMsgSent => 'انبعتت ✓';

  @override
  String get officeMsgFailed => 'ما انبعتت. جرّب كمان مرة.';

  @override
  String dirSpecUnknown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count محامي اختصاصهن مو معروف',
      one: 'محامي واحد اختصاصو مو معروف',
    );
    return '$_temp0';
  }

  @override
  String get dirSpecUnknownHint => 'ممكن يشتغلو بهالمجال، اتصل واسأل قبل.';

  @override
  String get dirOfficial => 'من السجل الرسمي';

  @override
  String get specBraces => 'تقويم أسنان';

  @override
  String get specOralSurgery => 'جراحة فم وفك';

  @override
  String get specImplant => 'زراعة أسنان';

  @override
  String get specIntegration => 'دورة اندماج';

  @override
  String get specAlpha => 'تعليم قراءة وكتابة';

  @override
  String get specDeaf => 'للصم';

  @override
  String get draftRestored => 'رجّعنالك اللي كنت كاتبو قبل.';

  @override
  String get draftDiscard => 'امسحو';

  @override
  String get reqDelete => 'احذف الطلب';

  @override
  String get reqDeleteAsk => 'بدك تحذف هالطلب؟';

  @override
  String get reqDeleteSub => 'بيختفي من طلباتك. المكتب بيشوف إنك حذفتو.';

  @override
  String get reqDeleted => 'انحذف الطلب';

  @override
  String get reqDeleteRefused =>
      'ما بتقدر تحذفو هلق: المكتب بلّش فيه أو دفعت. احكي مع المكتب.';

  @override
  String get reqDeleteNotReady => 'الحذف لسا مو جاهز عالسيرفر، جرّب بعدين.';

  @override
  String get reqDeletedByClient => 'الزبون حذفه';

  @override
  String get reqClientName => 'الزبون';

  @override
  String get newMessage => 'رسالة جديدة';

  @override
  String get famOfficeOk => 'هو موافق يشوف مكتب حلول أوراقو';

  @override
  String get famOfficeOkSub =>
      'لازم للكبار (18 وفوق): اسألو قبل. بدون هالعلامة أوراقو بتضل عموبايلك بس.';

  @override
  String get reqJoinAsk => 'زيدها عالطلب المفتوح؟';

  @override
  String reqJoinSub(String topic) {
    return 'عندك طلب مفتوح عن «$topic» ولسا ما إجاك سعر. منزيد هالبوست عليه، أو منفتح طلب لحالو؟';
  }

  @override
  String get reqJoinYes => 'زيدها عالمفتوح';

  @override
  String get reqJoinNo => 'طلب لحالو';

  @override
  String get reqJoined => 'انزادت عالطلب المفتوح';

  @override
  String get dirHululOk => 'مؤكد من حلول';

  @override
  String get dirArabicYes => 'بيحكوا عربي';

  @override
  String get dirArabicNo => 'ما بيحكوا عربي';

  @override
  String get dashTitle => 'الأرقام';

  @override
  String get dashOpen => 'طلبات مفتوحة';

  @override
  String get dashNew => 'طلبات جديدة';

  @override
  String get dashMessages => 'رسائل جديدة';

  @override
  String get dashClients => 'زبائن';

  @override
  String get dashPaid => 'انْدفع هالشهر';

  @override
  String get dashWaitPay => 'بانتظار الدفع';

  @override
  String get dashRating => 'راضيين';

  @override
  String get dashDirectory => 'تعديلات الدليل';

  @override
  String get dirReviewHint =>
      'دوّر على محامي أو دكتور أو أي محل، وعلّم «مؤكد من حلول» إذا بتعرفو منيح، و«بيحكوا عربي» بس بعد ما تتأكد بالتلفون. الزبائن بيشوفوا العلامة.';

  @override
  String get dirReviewSearch => 'الاسم أو الشارع أو الرقم البريدي';

  @override
  String get dirReviewArabic => 'لازم تنراجع: مواقع فيها عربي';

  @override
  String get dirReviewArabicSub =>
      'موقعهن فيه حروف عربية بس ما في جملة واضحة إنهن بيحكوا عربي. اتصل وعلّم.';

  @override
  String get dirReviewFailed => 'ما انحفظ، تأكد من الإنترنت';

  @override
  String dirReviewDone(String n) {
    return 'اللي تأكدنا منهن ($n)';
  }

  @override
  String get catJobs => 'شغل وشركات';

  @override
  String get specTemp => 'شركات وسيطة (Zeitarbeit)';

  @override
  String get specEmployer => 'معامل ومستودعات بتشغّل';

  @override
  String get jobsNote =>
      'شركات موجودة بلايبزيغ وبتشغّل عمال (فحصنا إنو موجودة). الشركة الوسيطة بتوظّفك هي وبتبعتك تشتغل عند شركات تانية. ما منعرف إذا في شغل هلق: اتصل فيهن أو شوف موقعهن.';

  @override
  String get specSecurity => 'أمن وحراسة';

  @override
  String get specCare => 'رعاية وتمريض (Pflege)';

  @override
  String get specConstruction => 'بناء وورشات';

  @override
  String get homePlanTitle => 'اشترك، وكل أوراقك علينا';

  @override
  String get homePlanBody =>
      'منتابعلك كل بوستاتك ومعاملاتك كل شهر، إلك ولعيلتك.';

  @override
  String get homePlanChip1 => 'كل البوستات';

  @override
  String get homePlanChip2 => 'استشارات كل شهر';

  @override
  String get homePlanChip3 => 'إلك ولعيلتك';

  @override
  String get homePlanPerMonth => 'بالشهر للشخص';

  @override
  String get homePlanGo => 'شوف الاشتراك';

  @override
  String get nmTitleOne => 'وصلتك رسالة جديدة';

  @override
  String nmTitleMany(int n) {
    return 'وصلك رسايل جديدة بـ $n طلبات';
  }

  @override
  String nmMore(int n) {
    return 'و$n كمان تحت';
  }

  @override
  String get nmOffer => 'وصلك سعر من المكتب';

  @override
  String get nmVollmacht => 'المكتب بدو منك توقيع وكالة';

  @override
  String get nmPapers => 'المكتب بدو منك أوراق';

  @override
  String get nmFile => 'رسالة صوتية أو ملف';

  @override
  String get inboxRejected => 'المكتب ما قدر ياخد طلبك';

  @override
  String waitHours(int n) {
    return '$n ساعة';
  }

  @override
  String waitDays(int n) {
    return '$n يوم';
  }

  @override
  String get lateTitle => 'الشغل المتأخر';

  @override
  String get avgReply => 'متوسط أول رد (30 يوم)';

  @override
  String get lateCount => 'ناطرين رد أكتر من يوم';

  @override
  String get lateListTitle => 'عملاء ناطرين رد من المكتب';

  @override
  String get lateNone => 'ما في حدا ناطر أكتر من يوم. ممتاز!';

  @override
  String lateWaits(String wait) {
    return 'ناطر من $wait';
  }

  @override
  String get staffWorkTitle => 'شغل الموظفين هالشهر';

  @override
  String get staffWorkNone => 'ما في ردود هالشهر لسا';

  @override
  String get staffUnnamed => 'بلا اسم';

  @override
  String staffLines(int n) {
    return '$n رد';
  }

  @override
  String get moneyTitle => 'المصاري';

  @override
  String get moneyPrev => 'الشهر اللي قبل';

  @override
  String get moneyNext => 'الشهر اللي بعد';

  @override
  String get moneyIncome => 'الدخل هالشهر';

  @override
  String get moneyConsult => 'منها استشارات';

  @override
  String get moneyServices => 'منها خدمات (أوراق ومعاملات)';

  @override
  String get moneyCount => 'عدد الدفعات';

  @override
  String get moneyCsv => 'ملف للمحاسب (Excel)';

  @override
  String get moneyCsvNote =>
      'فيه كل دفعة بهالشهر (التاريخ، العميل، الخدمة، المبلغ). الاشتراكات بتنحسب عن طريق Stripe، فخود تقرير Stripe معو.';

  @override
  String get subsTitle => 'الاشتراكات';

  @override
  String get subsActive => 'مشتركين هلق';

  @override
  String get subsSplit => 'شهري / سنوي';

  @override
  String subsSplitValue(int m, int y) {
    return '$m / $y';
  }

  @override
  String get subsPeople => 'أشخاص داخلين بالاشتراكات';

  @override
  String get subsIncome => 'دخل الاشتراكات بالشهر (تقريباً)';

  @override
  String get subsEnding => 'لغوا وبيخلصوا بآخر المدة';

  @override
  String get subsUnpaid => 'ما دفعوا';

  @override
  String get moneyList => 'الدفعات';

  @override
  String get moneyNone => 'ما في دفعات بهالشهر.';

  @override
  String get moneyOnline => 'أونلاين';

  @override
  String get moneyAtOffice => 'بالمكتب';

  @override
  String get annTitle => 'إعلان لكل العملاء';

  @override
  String get annHint =>
      'بيوصل لكل العملاء: إشعار عالموبايل، وبيطلع فوق بالرئيسية. اكتب بس أخبار المكتب (عطلة، دوام، خدمة جديدة)، ولا مرة بيانات عميل.';

  @override
  String get annTitleField => 'العنوان';

  @override
  String get annTitleEx => 'مثلاً: المكتب مسكّر بالعطلة';

  @override
  String get annBodyField => 'النص';

  @override
  String annUntilDefault(int n) {
    return 'بيضل بالرئيسية $n يوم';
  }

  @override
  String annUntil(String date) {
    return 'بيضل بالرئيسية لحد $date';
  }

  @override
  String get annUntilPick => 'غيّر';

  @override
  String get annSend => 'ابعت لكل العملاء';

  @override
  String get annConfirmTitle => 'نبعتو لكل العملاء؟';

  @override
  String get annConfirmBody =>
      'كل العملاء رح يوصلهن إشعار عالموبايل. ما فيك ترجّع الإشعار، بس فيك تشيل الإعلان من التطبيق.';

  @override
  String get annSent => 'انبعت لكل العملاء.';

  @override
  String get annPast => 'الإعلانات اللي انبعتت';

  @override
  String get annNone => 'ما في إعلانات لسا.';

  @override
  String get annLive => 'ظاهر هلق';

  @override
  String get annOver => 'خلص وقتو';

  @override
  String get annFromOffice => 'من مكتب حلول';

  @override
  String get annClose => 'سكّر';

  @override
  String get earlyStartCheck =>
      'بطلب منكم تبلّشوا فوراً، وعارف إنو حق التراجع بيخلص لما الخدمة تنعمل كاملة.';

  @override
  String get cancelEntry => 'ألغي اشتراكك هون';

  @override
  String get cancelEntrySub => 'إلغاء الاشتراك مع تأكيد';

  @override
  String get cancelWho => 'مين عم يلغي؟';

  @override
  String get cancelName => 'الاسم';

  @override
  String get cancelWhich => 'أي عقد؟';

  @override
  String cancelContract(String billing, int n) {
    return 'اشتراك حلول، $billing، $n شخص';
  }

  @override
  String get cancelKindOrdinary => 'إلغاء عادي بأقرب موعد ممكن';

  @override
  String get cancelKindExtra => 'إلغاء استثنائي لسبب مهم';

  @override
  String get cancelReason => 'سبب الإلغاء';

  @override
  String get cancelReasonNeeded => 'اكتب السبب.';

  @override
  String cancelEffectiveOn(String date) {
    return 'الإلغاء بيصير ساري بتاريخ: $date';
  }

  @override
  String get cancelNow => 'ألغي الاشتراك هلق';

  @override
  String get cancelNoSub => 'ما عندك اشتراك شغّال.';

  @override
  String get cancelFailed =>
      'ما انحفظ الإلغاء. جرّب بعد شوي أو ابعت إيميل لـ info@hulul.de.';

  @override
  String get cancelDoneTitle => 'وصلنا إلغاء الاشتراك';

  @override
  String cancelDoneAt(String date, String time) {
    return 'وصل بتاريخ $date الساعة $time';
  }

  @override
  String get cancelDoneNote =>
      'صوّر الشاشة أو انسخ التأكيد. إذا كنت بأول 3 شهور، المكتب بيحكي معك عن رجعة المصاري.';

  @override
  String get cancelCopy => 'انسخ التأكيد';

  @override
  String get cancelCopied => 'اننسخ.';

  @override
  String cancelledOn(String date) {
    return 'ملغى بتاريخ $date';
  }

  @override
  String officeSubCancelled(String date) {
    return 'ملغى بتاريخ $date';
  }

  @override
  String get pushOk => 'الإشعارات: شغّالة ✓';

  @override
  String pushFailed(String err) {
    return 'الإشعارات: ما اشتغلت – $err';
  }

  @override
  String get pushStarting => 'الإشعارات: عم تتجهّز…';

  @override
  String get pushNotSet => 'الإشعارات: مو مفعّلة بهالنسخة';

  @override
  String get pushRetry => 'جرّب مرة تانية';

  @override
  String nmBannerFrom(String who) {
    return 'رسالة جديدة من $who';
  }

  @override
  String nmBannerMany(int n) {
    return 'عندك $n رسائل جديدة بالطلبات';
  }

  @override
  String get nmBannerOffice => 'مكتب حلول';

  @override
  String get nmBannerClient => 'عميل';

  @override
  String get nmBannerOpen => 'افتح';

  @override
  String get pshareNoAccess =>
      'السيرفر ما سمح بفتح الملف. ممكن العميل سكّر المشاركة أو الملف انحذف. جرّب تحدّث الصفحة.';
  @override
  String get categoryRequests => 'المعاملات والطلبات';

  @override
  String get categoryRequestsSub => 'كل معاملاتك ورسائلك ومتابعة القضايا بمكان واحد.';

  @override
  String get categoryAdvice => 'الاستشارات والمساعدة';

  @override
  String get categoryAdviceSub => 'احجز استشارة أو افتح قسم المساعدة عند الحاجة.';

  @override
  String get categoryDirectory => 'دليل الخدمات والمختصين';

  @override
  String get categoryDirectorySub => 'دوّر على دكتور أو محامي أو مترجم.';
}
