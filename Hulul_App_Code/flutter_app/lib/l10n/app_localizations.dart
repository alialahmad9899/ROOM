import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In ar, this message translates to:
  /// **'حلول ألمانيا'**
  String get appName;

  /// No description provided for @navHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// No description provided for @navSettings.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get navSettings;

  /// No description provided for @homeHello.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً 👋'**
  String get homeHello;

  /// No description provided for @homeDirectorySection.
  ///
  /// In ar, this message translates to:
  /// **'دليل لايبزيغ'**
  String get homeDirectorySection;

  /// No description provided for @serviceArrange.
  ///
  /// In ar, this message translates to:
  /// **'احجزلي موعد'**
  String get serviceArrange;

  /// No description provided for @privateOfficeNote.
  ///
  /// In ar, this message translates to:
  /// **'حلول مكتب خاص، مو دائرة رسمية.'**
  String get privateOfficeNote;

  /// No description provided for @catDoctor.
  ///
  /// In ar, this message translates to:
  /// **'دكاترة'**
  String get catDoctor;

  /// No description provided for @catDentist.
  ///
  /// In ar, this message translates to:
  /// **'أطباء أسنان'**
  String get catDentist;

  /// No description provided for @catPsy.
  ///
  /// In ar, this message translates to:
  /// **'معالجين نفسيين'**
  String get catPsy;

  /// No description provided for @catLawyer.
  ///
  /// In ar, this message translates to:
  /// **'محامين'**
  String get catLawyer;

  /// No description provided for @catTax.
  ///
  /// In ar, this message translates to:
  /// **'مستشارين ضرايب'**
  String get catTax;

  /// No description provided for @catAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get catAll;

  /// No description provided for @directorySearchHint.
  ///
  /// In ar, this message translates to:
  /// **'دوّر بالاسم أو الشارع أو الرمز البريدي'**
  String get directorySearchHint;

  /// No description provided for @directoryCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{ما في نتائج} =1{نتيجة وحدة} =2{نتيجتين} few{{count} نتائج} many{{count} نتيجة} other{{count} نتيجة}}'**
  String directoryCount(int count);

  /// No description provided for @directoryEmpty.
  ///
  /// In ar, this message translates to:
  /// **'ما لقينا شي. جرّب كلمة تانية.'**
  String get directoryEmpty;

  /// No description provided for @openInMaps.
  ///
  /// In ar, this message translates to:
  /// **'افتح بالخريطة'**
  String get openInMaps;

  /// No description provided for @website.
  ///
  /// In ar, this message translates to:
  /// **'الموقع'**
  String get website;

  /// No description provided for @osmAttribution.
  ///
  /// In ar, this message translates to:
  /// **'بيانات الدليل: © OpenStreetMap contributors (ODbL) · Overture Maps Foundation (CDLA-Permissive-2.0)'**
  String get osmAttribution;

  /// No description provided for @errorTitle.
  ///
  /// In ar, this message translates to:
  /// **'صار خطأ'**
  String get errorTitle;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'جرّب مرة تانية'**
  String get retry;

  /// No description provided for @couldNotOpenLink.
  ///
  /// In ar, this message translates to:
  /// **'ما قدرنا نفتح الرابط.'**
  String get couldNotOpenLink;

  /// No description provided for @version.
  ///
  /// In ar, this message translates to:
  /// **'النسخة {v}'**
  String version(String v);

  /// No description provided for @brandA.
  ///
  /// In ar, this message translates to:
  /// **'حلول'**
  String get brandA;

  /// No description provided for @brandB.
  ///
  /// In ar, this message translates to:
  /// **'ألمانيا'**
  String get brandB;

  /// No description provided for @consultSub.
  ///
  /// In ar, this message translates to:
  /// **'بالمكتب أو مكالمة بالتطبيق'**
  String get consultSub;

  /// No description provided for @socialNote.
  ///
  /// In ar, this message translates to:
  /// **'حلول مكتب خاص وليس دائرة رسمية، ويقدّم خدمات اجتماعية وإدارية وتنظيمية فقط.'**
  String get socialNote;

  /// No description provided for @navRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلباتي'**
  String get navRequests;

  /// No description provided for @newRequest.
  ///
  /// In ar, this message translates to:
  /// **'طلب جديد'**
  String get newRequest;

  /// No description provided for @reqKind.
  ///
  /// In ar, this message translates to:
  /// **'شو نوع الطلب؟'**
  String get reqKind;

  /// No description provided for @kindLetter.
  ///
  /// In ar, this message translates to:
  /// **'وصلني بوست'**
  String get kindLetter;

  /// No description provided for @kindApplication.
  ///
  /// In ar, this message translates to:
  /// **'بدي عبّي طلب أو معاملة'**
  String get kindApplication;

  /// No description provided for @kindOther.
  ///
  /// In ar, this message translates to:
  /// **'شي تاني'**
  String get kindOther;

  /// No description provided for @reqTitle.
  ///
  /// In ar, this message translates to:
  /// **'عنوان قصير'**
  String get reqTitle;

  /// No description provided for @reqTitleHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: بوست من الجوب سنتر'**
  String get reqTitleHint;

  /// No description provided for @reqDetails.
  ///
  /// In ar, this message translates to:
  /// **'احكيلنا شو القصة'**
  String get reqDetails;

  /// No description provided for @reqDetailsHint.
  ///
  /// In ar, this message translates to:
  /// **'شو وصلك، وكيف بنقدر نساعدك؟'**
  String get reqDetailsHint;

  /// No description provided for @reqDeadline.
  ///
  /// In ar, this message translates to:
  /// **'في مهلة؟'**
  String get reqDeadline;

  /// No description provided for @reqUrgent.
  ///
  /// In ar, this message translates to:
  /// **'مستعجل'**
  String get reqUrgent;

  /// No description provided for @reqUrgentSub.
  ///
  /// In ar, this message translates to:
  /// **'منرد بنفس اليوم إذا بعتّ قبل الساعة 12'**
  String get reqUrgentSub;

  /// No description provided for @send.
  ///
  /// In ar, this message translates to:
  /// **'ابعت'**
  String get send;

  /// No description provided for @required.
  ///
  /// In ar, this message translates to:
  /// **'هالخانة لازمة'**
  String get required;

  /// No description provided for @reqSent.
  ///
  /// In ar, this message translates to:
  /// **'وصل طلبك ✓'**
  String get reqSent;

  /// No description provided for @reqEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لسّا ما بعتّ ولا طلب.'**
  String get reqEmpty;

  /// No description provided for @reqLocalNote.
  ///
  /// In ar, this message translates to:
  /// **'نسخة تجريبية: الطلب محفوظ على جهازك، ولسّا ما بيوصل للمكتب.'**
  String get reqLocalNote;

  /// No description provided for @stepReceived.
  ///
  /// In ar, this message translates to:
  /// **'وصل'**
  String get stepReceived;

  /// No description provided for @stepReviewing.
  ///
  /// In ar, this message translates to:
  /// **'عم نراجع'**
  String get stepReviewing;

  /// No description provided for @stepWorking.
  ///
  /// In ar, this message translates to:
  /// **'عم نشتغل'**
  String get stepWorking;

  /// No description provided for @stepDone.
  ///
  /// In ar, this message translates to:
  /// **'جاهز'**
  String get stepDone;

  /// No description provided for @replyBy.
  ///
  /// In ar, this message translates to:
  /// **'منرد عليك لحد {date}'**
  String replyBy(String date);

  /// No description provided for @deadlineDays.
  ///
  /// In ar, this message translates to:
  /// **'{days, plural, =0{المهلة اليوم} =1{باقي يوم واحد} =2{باقي يومين} few{باقي {days} أيام} many{باقي {days} يوم} other{باقي {days} يوم}}'**
  String deadlineDays(int days);

  /// No description provided for @deadlineOver.
  ///
  /// In ar, this message translates to:
  /// **'المهلة خلصت'**
  String get deadlineOver;

  /// No description provided for @deadlineLabel.
  ///
  /// In ar, this message translates to:
  /// **'المهلة: {date}'**
  String deadlineLabel(String date);

  /// No description provided for @sentOn.
  ///
  /// In ar, this message translates to:
  /// **'انبعت {date}'**
  String sentOn(String date);

  /// No description provided for @pickDate.
  ///
  /// In ar, this message translates to:
  /// **'اختار التاريخ'**
  String get pickDate;

  /// No description provided for @urgentTag.
  ///
  /// In ar, this message translates to:
  /// **'مستعجل'**
  String get urgentTag;

  /// No description provided for @freeHelp.
  ///
  /// In ar, this message translates to:
  /// **'بدك مساعدة ببلاش؟ في استشارة هجرة مجانية من جهات رسمية (MBE)، مثلاً أونلاين عن طريق mbeon.de'**
  String get freeHelp;

  /// No description provided for @language.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get language;

  /// No description provided for @consultTitle.
  ///
  /// In ar, this message translates to:
  /// **'احجز استشارة'**
  String get consultTitle;

  /// No description provided for @consultantRole.
  ///
  /// In ar, this message translates to:
  /// **'أخصائي تربوي واجتماعي ووصي قانوني'**
  String get consultantRole;

  /// No description provided for @consultantStudy.
  ///
  /// In ar, this message translates to:
  /// **'خريج جامعة HTWK لايبزيغ'**
  String get consultantStudy;

  /// No description provided for @consultantYears.
  ///
  /// In ar, this message translates to:
  /// **'خبرة {years} سنوات بألمانيا'**
  String consultantYears(int years);

  /// No description provided for @consultHow.
  ///
  /// In ar, this message translates to:
  /// **'كيف بدك الاستشارة؟'**
  String get consultHow;

  /// No description provided for @modeOffice.
  ///
  /// In ar, this message translates to:
  /// **'بالمكتب'**
  String get modeOffice;

  /// No description provided for @modeOfficeSub.
  ///
  /// In ar, this message translates to:
  /// **'Eisenbahnstr. 106، لايبزيغ'**
  String get modeOfficeSub;

  /// No description provided for @modeCall.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة بالتطبيق'**
  String get modeCall;

  /// No description provided for @modeCallSub.
  ///
  /// In ar, this message translates to:
  /// **'من البيت، صوت'**
  String get modeCallSub;

  /// No description provided for @consultLength.
  ///
  /// In ar, this message translates to:
  /// **'قديش المدة؟'**
  String get consultLength;

  /// No description provided for @minutes.
  ///
  /// In ar, this message translates to:
  /// **'{m} دقيقة'**
  String minutes(int m);

  /// No description provided for @consultTopic.
  ///
  /// In ar, this message translates to:
  /// **'شو الموضوع؟'**
  String get consultTopic;

  /// No description provided for @consultDay.
  ///
  /// In ar, this message translates to:
  /// **'أي يوم؟'**
  String get consultDay;

  /// No description provided for @consultOtherDay.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ تاني'**
  String get consultOtherDay;

  /// No description provided for @consultTime.
  ///
  /// In ar, this message translates to:
  /// **'أي ساعة؟'**
  String get consultTime;

  /// No description provided for @noSlots.
  ///
  /// In ar, this message translates to:
  /// **'ما في مواعيد فاضية بهاليوم. جرّب يوم تاني.'**
  String get noSlots;

  /// No description provided for @summary.
  ///
  /// In ar, this message translates to:
  /// **'الملخص'**
  String get summary;

  /// No description provided for @total.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get total;

  /// No description provided for @bookAndPay.
  ///
  /// In ar, this message translates to:
  /// **'احجز'**
  String get bookAndPay;

  /// No description provided for @payNote.
  ///
  /// In ar, this message translates to:
  /// **'الدفع الأونلاين لسّا مو شغّال بالنسخة التجريبية، والموعد بينحفظ. إذا ألغيت إنت ما في استرجاع، وإذا ألغى المكتب بيرجعلك المبلغ كامل.'**
  String get payNote;

  /// No description provided for @bookingSaved.
  ///
  /// In ar, this message translates to:
  /// **'انحفظ الموعد ✓'**
  String get bookingSaved;

  /// No description provided for @myBookings.
  ///
  /// In ar, this message translates to:
  /// **'مواعيدي'**
  String get myBookings;

  /// No description provided for @myRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلباتي'**
  String get myRequests;

  /// No description provided for @statusAwaitingPayment.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الدفع'**
  String get statusAwaitingPayment;

  /// No description provided for @statusConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'مؤكَّد'**
  String get statusConfirmed;

  /// No description provided for @statusCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغى'**
  String get statusCancelled;

  /// No description provided for @pickAll.
  ///
  /// In ar, this message translates to:
  /// **'اختار المدة والموضوع والساعة'**
  String get pickAll;

  /// No description provided for @topic_sozial.
  ///
  /// In ar, this message translates to:
  /// **'استشارة اجتماعية عامة'**
  String get topic_sozial;

  /// No description provided for @topic_jc.
  ///
  /// In ar, this message translates to:
  /// **'الجوب سنتر وبوست الجوب سنتر'**
  String get topic_jc;

  /// No description provided for @topic_kg.
  ///
  /// In ar, this message translates to:
  /// **'كيندرغيلد، إلترنغيلد، فونغيلد'**
  String get topic_kg;

  /// No description provided for @topic_aufenthalt.
  ///
  /// In ar, this message translates to:
  /// **'الإقامة وتجديدها'**
  String get topic_aufenthalt;

  /// No description provided for @topic_nieder.
  ///
  /// In ar, this message translates to:
  /// **'الإقامة الدائمة'**
  String get topic_nieder;

  /// No description provided for @topic_einb.
  ///
  /// In ar, this message translates to:
  /// **'الجنسية الألمانية'**
  String get topic_einb;

  /// No description provided for @topic_heirat.
  ///
  /// In ar, this message translates to:
  /// **'الزواج بألمانيا'**
  String get topic_heirat;

  /// No description provided for @topic_scheidung.
  ///
  /// In ar, this message translates to:
  /// **'الطلاق'**
  String get topic_scheidung;

  /// No description provided for @topic_unterhalt.
  ///
  /// In ar, this message translates to:
  /// **'النفقة'**
  String get topic_unterhalt;

  /// No description provided for @topic_arbeit.
  ///
  /// In ar, this message translates to:
  /// **'الشغل ومشاكل الشغل'**
  String get topic_arbeit;

  /// No description provided for @topic_vertrag.
  ///
  /// In ar, this message translates to:
  /// **'العقود (موبايل، نت، تأمين، نادي)'**
  String get topic_vertrag;

  /// No description provided for @topic_schule.
  ///
  /// In ar, this message translates to:
  /// **'الروضة والمدرسة'**
  String get topic_schule;

  /// No description provided for @topic_miete.
  ///
  /// In ar, this message translates to:
  /// **'البيت والإيجار'**
  String get topic_miete;

  /// No description provided for @topic_kk.
  ///
  /// In ar, this message translates to:
  /// **'التأمين الصحي والتقاعد'**
  String get topic_kk;

  /// No description provided for @topic_pflege.
  ///
  /// In ar, this message translates to:
  /// **'الرعاية والإعاقة'**
  String get topic_pflege;

  /// No description provided for @topic_schulden.
  ///
  /// In ar, this message translates to:
  /// **'ديون وإنكاسو'**
  String get topic_schulden;

  /// No description provided for @topic_other.
  ///
  /// In ar, this message translates to:
  /// **'موضوع تاني'**
  String get topic_other;

  /// No description provided for @deadlineYes.
  ///
  /// In ar, this message translates to:
  /// **'إيه، في مهلة'**
  String get deadlineYes;

  /// No description provided for @deadlineNo.
  ///
  /// In ar, this message translates to:
  /// **'لا، أو ما بعرف'**
  String get deadlineNo;

  /// No description provided for @in1w.
  ///
  /// In ar, this message translates to:
  /// **'بعد أسبوع'**
  String get in1w;

  /// No description provided for @in2w.
  ///
  /// In ar, this message translates to:
  /// **'بعد أسبوعين'**
  String get in2w;

  /// No description provided for @in1m.
  ///
  /// In ar, this message translates to:
  /// **'بعد شهر'**
  String get in1m;

  /// No description provided for @deadlineHint.
  ///
  /// In ar, this message translates to:
  /// **'المهلة مكتوبة عادةً بالبوست جنب «Frist» أو «bis zum».'**
  String get deadlineHint;

  /// No description provided for @arrTitle.
  ///
  /// In ar, this message translates to:
  /// **'احجزلي موعد'**
  String get arrTitle;

  /// No description provided for @arrIntro.
  ///
  /// In ar, this message translates to:
  /// **'ما لازم تعرف الدكتور أو المحامي. احكيلنا شو بدك ووين، ونحنا منتصل ومنحجزلك أول موعد مناسب ضمن الأوقات يلي بتختارها، وبنبلّغك.'**
  String get arrIntro;

  /// No description provided for @arrCat.
  ///
  /// In ar, this message translates to:
  /// **'عند مين؟'**
  String get arrCat;

  /// No description provided for @arrSpec.
  ///
  /// In ar, this message translates to:
  /// **'الاختصاص'**
  String get arrSpec;

  /// No description provided for @arrSpecAny.
  ///
  /// In ar, this message translates to:
  /// **'ما بعرف / عام'**
  String get arrSpecAny;

  /// No description provided for @arrCity.
  ///
  /// In ar, this message translates to:
  /// **'المدينة'**
  String get arrCity;

  /// No description provided for @arrPlz.
  ///
  /// In ar, this message translates to:
  /// **'الرمز البريدي'**
  String get arrPlz;

  /// No description provided for @arrPlzHint.
  ///
  /// In ar, this message translates to:
  /// **'اختياري'**
  String get arrPlzHint;

  /// No description provided for @arrPlzBad.
  ///
  /// In ar, this message translates to:
  /// **'الرمز البريدي 5 أرقام'**
  String get arrPlzBad;

  /// No description provided for @arrLang.
  ///
  /// In ar, this message translates to:
  /// **'لغة الدكتور أو المحامي'**
  String get arrLang;

  /// No description provided for @arrLangAr.
  ///
  /// In ar, this message translates to:
  /// **'يحكي عربي إذا ممكن'**
  String get arrLangAr;

  /// No description provided for @arrLangAny.
  ///
  /// In ar, this message translates to:
  /// **'ما بتفرق'**
  String get arrLangAny;

  /// No description provided for @arrIns.
  ///
  /// In ar, this message translates to:
  /// **'التأمين الصحي'**
  String get arrIns;

  /// No description provided for @insPublic.
  ///
  /// In ar, this message translates to:
  /// **'حكومي'**
  String get insPublic;

  /// No description provided for @insPrivate.
  ///
  /// In ar, this message translates to:
  /// **'خاص'**
  String get insPrivate;

  /// No description provided for @arrRef.
  ///
  /// In ar, this message translates to:
  /// **'تحويلة من الدكتور (Überweisung)'**
  String get arrRef;

  /// No description provided for @refHave.
  ///
  /// In ar, this message translates to:
  /// **'عندي'**
  String get refHave;

  /// No description provided for @refLater.
  ///
  /// In ar, this message translates to:
  /// **'رح ابعتها بعدين'**
  String get refLater;

  /// No description provided for @refNo.
  ///
  /// In ar, this message translates to:
  /// **'ما في داعي'**
  String get refNo;

  /// No description provided for @refNote.
  ///
  /// In ar, this message translates to:
  /// **'أغلب أطباء الاختصاص بيطلبوا تحويلة من طبيب العائلة، وبعضهن ما بيطلبوها. إذا عندك وحدة صوّرها أو ارفعها. وإذا رح تبعتها بعدين، منبلّش ندوّر لما توصلنا.'**
  String get refNote;

  /// No description provided for @arrWhy.
  ///
  /// In ar, this message translates to:
  /// **'شو المشكلة باختصار؟'**
  String get arrWhy;

  /// No description provided for @arrWhyHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: وجع بالركبة من شهرين / بدي محامي لمخالفة سير'**
  String get arrWhyHint;

  /// No description provided for @arrUrg.
  ///
  /// In ar, this message translates to:
  /// **'قديش مستعجل؟'**
  String get arrUrg;

  /// No description provided for @urgNormal.
  ///
  /// In ar, this message translates to:
  /// **'عادي'**
  String get urgNormal;

  /// No description provided for @urgUrgent.
  ///
  /// In ar, this message translates to:
  /// **'مستعجل (خلال 7 أيام)'**
  String get urgUrgent;

  /// No description provided for @arrWin.
  ///
  /// In ar, this message translates to:
  /// **'أوقات بتناسبك'**
  String get arrWin;

  /// No description provided for @winMorning.
  ///
  /// In ar, this message translates to:
  /// **'الصبح'**
  String get winMorning;

  /// No description provided for @winAfternoon.
  ///
  /// In ar, this message translates to:
  /// **'بعد الظهر'**
  String get winAfternoon;

  /// No description provided for @winAny.
  ///
  /// In ar, this message translates to:
  /// **'أي وقت'**
  String get winAny;

  /// No description provided for @arrAvoid.
  ///
  /// In ar, this message translates to:
  /// **'أيام أو أوقات ما بتقدر فيها (اختياري)'**
  String get arrAvoid;

  /// No description provided for @arrAvoidHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: يوم الأربعاء كلّو، أو بعد الساعة 3 لا'**
  String get arrAvoidHint;

  /// No description provided for @arrAlt.
  ///
  /// In ar, this message translates to:
  /// **'إذا ما في موعد قريب؟'**
  String get arrAlt;

  /// No description provided for @altOnlyThis.
  ///
  /// In ar, this message translates to:
  /// **'بس بمنطقتي'**
  String get altOnlyThis;

  /// No description provided for @altSameNearby.
  ///
  /// In ar, this message translates to:
  /// **'نفس الاختصاص بمكان قريب'**
  String get altSameNearby;

  /// No description provided for @altEarliest.
  ///
  /// In ar, this message translates to:
  /// **'أقرب موعد بأي مكان مناسب'**
  String get altEarliest;

  /// No description provided for @arrFeeTitle.
  ///
  /// In ar, this message translates to:
  /// **'رسوم ترتيب الموعد'**
  String get arrFeeTitle;

  /// No description provided for @arrFeeNote.
  ///
  /// In ar, this message translates to:
  /// **'بتدفع بس إذا لقينالك موعد. إذا ما لقينا، ما بتدفع شي.'**
  String get arrFeeNote;

  /// No description provided for @tip116117.
  ///
  /// In ar, this message translates to:
  /// **'نصيحة: للأطباء المختصين في خدمة المواعيد الرسمية 116117، بتعطي موعد خلال 4 أسابيع إذا التحويلة فيها رمز استعجال. منقدر نستعملها إلك.'**
  String get tip116117;

  /// No description provided for @tipBeratungshilfe.
  ///
  /// In ar, this message translates to:
  /// **'نصيحة: إذا دخلك قليل، فيك تطلب ورقة Beratungshilfeschein من المحكمة، وبتغطي أغلب تكلفة المحامي. منساعدك فيها.'**
  String get tipBeratungshilfe;

  /// No description provided for @arrConsentBook.
  ///
  /// In ar, this message translates to:
  /// **'بفوّض مكتب حلول يحجزلي موعد باسمي ضمن الأوقات يلي اخترتها، ويعطي العيادة أو المكتب بس: اسمي، تاريخ ميلادي، تأميني، رقم تلفوني وسبب الموعد.'**
  String get arrConsentBook;

  /// No description provided for @arrConsentFee.
  ///
  /// In ar, this message translates to:
  /// **'بعرف إنو بدفع رسوم الترتيب بس إذا انحجز الموعد. إذا ما قدرت روح، بلغي الموعد بنفسي قبل 24 ساعة على الأقل (بعض العيادات بتطلب رسوم غياب).'**
  String get arrConsentFee;

  /// No description provided for @arrConsentsMissing.
  ///
  /// In ar, this message translates to:
  /// **'لازم توافق على النقطتين تحت'**
  String get arrConsentsMissing;

  /// No description provided for @arrSent.
  ///
  /// In ar, this message translates to:
  /// **'وصلنا طلبك. رح نبلّغك أول ما ينحجز الموعد.'**
  String get arrSent;

  /// No description provided for @arrSentRef.
  ///
  /// In ar, this message translates to:
  /// **'وصلنا طلبك. ابعتلنا التحويلة لنبلش ندوّر.'**
  String get arrSentRef;

  /// No description provided for @myArranged.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد طلبت نحجزها'**
  String get myArranged;

  /// No description provided for @arrStSearching.
  ///
  /// In ar, this message translates to:
  /// **'عم ندوّر'**
  String get arrStSearching;

  /// No description provided for @arrStWaitingDocs.
  ///
  /// In ar, this message translates to:
  /// **'ناطرين التحويلة'**
  String get arrStWaitingDocs;

  /// No description provided for @arrStBooked.
  ///
  /// In ar, this message translates to:
  /// **'انحجز'**
  String get arrStBooked;

  /// No description provided for @arrStNotFound.
  ///
  /// In ar, this message translates to:
  /// **'ما لقينا'**
  String get arrStNotFound;

  /// No description provided for @arrStCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغى'**
  String get arrStCancelled;

  /// No description provided for @arrFeeOnSuccess.
  ///
  /// In ar, this message translates to:
  /// **'{fee} بس إذا انحجز'**
  String arrFeeOnSuccess(String fee);

  /// No description provided for @spec_general.
  ///
  /// In ar, this message translates to:
  /// **'دكتور عام'**
  String get spec_general;

  /// No description provided for @spec_internal.
  ///
  /// In ar, this message translates to:
  /// **'داخلية'**
  String get spec_internal;

  /// No description provided for @spec_ortho.
  ///
  /// In ar, this message translates to:
  /// **'عظمية'**
  String get spec_ortho;

  /// No description provided for @spec_gyn.
  ///
  /// In ar, this message translates to:
  /// **'نسائية'**
  String get spec_gyn;

  /// No description provided for @spec_kids.
  ///
  /// In ar, this message translates to:
  /// **'أطفال'**
  String get spec_kids;

  /// No description provided for @spec_psychiatry.
  ///
  /// In ar, this message translates to:
  /// **'نفسية وأعصاب'**
  String get spec_psychiatry;

  /// No description provided for @spec_eye.
  ///
  /// In ar, this message translates to:
  /// **'عيون'**
  String get spec_eye;

  /// No description provided for @spec_ent.
  ///
  /// In ar, this message translates to:
  /// **'أنف أذن حنجرة'**
  String get spec_ent;

  /// No description provided for @spec_skin.
  ///
  /// In ar, this message translates to:
  /// **'جلدية'**
  String get spec_skin;

  /// No description provided for @spec_uro.
  ///
  /// In ar, this message translates to:
  /// **'مسالك بولية'**
  String get spec_uro;

  /// No description provided for @spec_surgery.
  ///
  /// In ar, this message translates to:
  /// **'جراحة'**
  String get spec_surgery;

  /// No description provided for @spec_radio.
  ///
  /// In ar, this message translates to:
  /// **'أشعة'**
  String get spec_radio;

  /// No description provided for @spec_family.
  ///
  /// In ar, this message translates to:
  /// **'عائلي وطلاق'**
  String get spec_family;

  /// No description provided for @spec_criminal.
  ///
  /// In ar, this message translates to:
  /// **'جنائي'**
  String get spec_criminal;

  /// No description provided for @spec_asylum.
  ///
  /// In ar, this message translates to:
  /// **'لجوء وإقامة'**
  String get spec_asylum;

  /// No description provided for @spec_labour.
  ///
  /// In ar, this message translates to:
  /// **'عمل'**
  String get spec_labour;

  /// No description provided for @spec_rent.
  ///
  /// In ar, this message translates to:
  /// **'إيجار وسكن'**
  String get spec_rent;

  /// No description provided for @spec_social.
  ///
  /// In ar, this message translates to:
  /// **'جوب سنتر وسوسيال'**
  String get spec_social;

  /// No description provided for @spec_traffic.
  ///
  /// In ar, this message translates to:
  /// **'سير'**
  String get spec_traffic;

  /// No description provided for @spec_inherit.
  ///
  /// In ar, this message translates to:
  /// **'ورثة'**
  String get spec_inherit;

  /// No description provided for @spec_business.
  ///
  /// In ar, this message translates to:
  /// **'شركات وعقود'**
  String get spec_business;

  /// No description provided for @arrFillMissing.
  ///
  /// In ar, this message translates to:
  /// **'في خانات ناقصة، نقلناك لأول وحدة منهن (باللون الأحمر).'**
  String get arrFillMissing;

  /// No description provided for @profileTitle.
  ///
  /// In ar, this message translates to:
  /// **'معلوماتي'**
  String get profileTitle;

  /// No description provided for @profileSub.
  ///
  /// In ar, this message translates to:
  /// **'الاسم، تاريخ الميلاد، التلفون، التأمين'**
  String get profileSub;

  /// No description provided for @profileIntro.
  ///
  /// In ar, this message translates to:
  /// **'منحتاج هالمعلومات لنحجزلك مواعيد باسمك. بتعبّيها مرة وحدة، وفيك تعدّلها أي وقت.'**
  String get profileIntro;

  /// No description provided for @profileName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الكامل (متل الهوية)'**
  String get profileName;

  /// No description provided for @profileNameHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: Ahmad Al Ali'**
  String get profileNameHint;

  /// No description provided for @profileNameBad.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الاسم والكنية'**
  String get profileNameBad;

  /// No description provided for @profileBirth.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الميلاد'**
  String get profileBirth;

  /// No description provided for @profilePhone.
  ///
  /// In ar, this message translates to:
  /// **'رقم التلفون'**
  String get profilePhone;

  /// No description provided for @profilePhoneBad.
  ///
  /// In ar, this message translates to:
  /// **'رقم التلفون مو صحيح'**
  String get profilePhoneBad;

  /// No description provided for @profilePrivacy.
  ///
  /// In ar, this message translates to:
  /// **'منعطي العيادة أو المكتب بس هالمعلومات وسبب الموعد، وما منعطيها لحدا تاني.'**
  String get profilePrivacy;

  /// No description provided for @profileSave.
  ///
  /// In ar, this message translates to:
  /// **'احفظ'**
  String get profileSave;

  /// No description provided for @profileSaved.
  ///
  /// In ar, this message translates to:
  /// **'انحفظت معلوماتك'**
  String get profileSaved;

  /// No description provided for @profileEdit.
  ///
  /// In ar, this message translates to:
  /// **'عدّل'**
  String get profileEdit;

  /// No description provided for @profileFill.
  ///
  /// In ar, this message translates to:
  /// **'عبّي معلوماتي'**
  String get profileFill;

  /// No description provided for @arrWho.
  ///
  /// In ar, this message translates to:
  /// **'منحجز باسم'**
  String get arrWho;

  /// No description provided for @arrNeedProfile.
  ///
  /// In ar, this message translates to:
  /// **'لنحجزلك باسمك لازم نعرف اسمك الكامل وتاريخ ميلادك ورقم تلفونك.'**
  String get arrNeedProfile;

  /// No description provided for @consultantName.
  ///
  /// In ar, this message translates to:
  /// **'مالك العبدالله'**
  String get consultantName;

  /// No description provided for @attTitle.
  ///
  /// In ar, this message translates to:
  /// **'المرفقات'**
  String get attTitle;

  /// No description provided for @attAdd.
  ///
  /// In ar, this message translates to:
  /// **'ضيف صورة أو ملف'**
  String get attAdd;

  /// No description provided for @attHint.
  ///
  /// In ar, this message translates to:
  /// **'صوّر الورقة كاملة وواضحة. لحد {n} ملفات، كل ملف لحد 3 ميغا.'**
  String attHint(int n);

  /// No description provided for @attTooMany.
  ///
  /// In ar, this message translates to:
  /// **'بتقدر تبعت {n} ملفات بس.'**
  String attTooMany(int n);

  /// No description provided for @attTooBig.
  ///
  /// In ar, this message translates to:
  /// **'الملف أكبر من 3 ميغا. صوّرو أصغر أو ابعتو PDF أصغر.'**
  String get attTooBig;

  /// No description provided for @attWrongType.
  ///
  /// In ar, this message translates to:
  /// **'بس صور أو ملفات PDF.'**
  String get attWrongType;

  /// No description provided for @attStorageFull.
  ///
  /// In ar, this message translates to:
  /// **'ما في محل كافي على الجهاز. جرّب ملف أصغر.'**
  String get attStorageFull;

  /// No description provided for @attRemove.
  ///
  /// In ar, this message translates to:
  /// **'شيل'**
  String get attRemove;

  /// No description provided for @sizeKb.
  ///
  /// In ar, this message translates to:
  /// **'{n} كيلو'**
  String sizeKb(String n);

  /// No description provided for @sizeMb.
  ///
  /// In ar, this message translates to:
  /// **'{n} ميغا'**
  String sizeMb(String n);

  /// No description provided for @refUpload.
  ///
  /// In ar, this message translates to:
  /// **'صوّر التحويلة أو ارفعها'**
  String get refUpload;

  /// No description provided for @refFileMissing.
  ///
  /// In ar, this message translates to:
  /// **'صوّر التحويلة (Überweisung) أو ارفعها.'**
  String get refFileMissing;

  /// No description provided for @refUploaded.
  ///
  /// In ar, this message translates to:
  /// **'وصلت الإحالة. هلّق منبلّش ندوّر على موعد.'**
  String get refUploaded;

  /// No description provided for @scanBtn.
  ///
  /// In ar, this message translates to:
  /// **'صوّر بالسكانر'**
  String get scanBtn;

  /// No description provided for @scanTitle.
  ///
  /// In ar, this message translates to:
  /// **'سكانر الأوراق'**
  String get scanTitle;

  /// No description provided for @scanTip.
  ///
  /// In ar, this message translates to:
  /// **'صوّر كل صفحة لحال، على طاولة غامقة وبضو منيح. منقصّ الورقة ومنوضّحها ومنعملها ملف PDF واحد.'**
  String get scanTip;

  /// No description provided for @scanCamera.
  ///
  /// In ar, this message translates to:
  /// **'صوّر صفحة'**
  String get scanCamera;

  /// No description provided for @scanGallery.
  ///
  /// In ar, this message translates to:
  /// **'من الصور'**
  String get scanGallery;

  /// No description provided for @scanPage.
  ///
  /// In ar, this message translates to:
  /// **'صفحة {n}'**
  String scanPage(int n);

  /// No description provided for @scanDone.
  ///
  /// In ar, this message translates to:
  /// **'خلصت، اعمل PDF'**
  String get scanDone;

  /// No description provided for @scanWorking.
  ///
  /// In ar, this message translates to:
  /// **'لحظة، عم نجهّز الصفحات…'**
  String get scanWorking;

  /// No description provided for @scanEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لسّا ما صوّرت ولا صفحة.'**
  String get scanEmpty;

  /// No description provided for @scanFail.
  ///
  /// In ar, this message translates to:
  /// **'ما قدرنا نفتح الصورة. جرّب مرة تانية.'**
  String get scanFail;

  /// No description provided for @scanMax.
  ///
  /// In ar, this message translates to:
  /// **'لحد {n} صفحات بس.'**
  String scanMax(int n);

  /// No description provided for @navChat.
  ///
  /// In ar, this message translates to:
  /// **'الرسائل'**
  String get navChat;

  /// No description provided for @chatTitle.
  ///
  /// In ar, this message translates to:
  /// **'مكتب حلول'**
  String get chatTitle;

  /// No description provided for @chatSub.
  ///
  /// In ar, this message translates to:
  /// **'للأسئلة العامة · منرد بأوقات الدوام'**
  String get chatSub;

  /// No description provided for @chatLocalNote.
  ///
  /// In ar, this message translates to:
  /// **'نسخة تجريبية: الرسائل محفوظة على جهازك، ولسّا ما بتوصل للمكتب.'**
  String get chatLocalNote;

  /// No description provided for @chatEmpty.
  ///
  /// In ar, this message translates to:
  /// **'اكتبلنا سؤالك، أو صوّر البوست وابعتو.\nمنرد عليك بأوقات الدوام.'**
  String get chatEmpty;

  /// No description provided for @chatHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رسالتك…'**
  String get chatHint;

  /// No description provided for @arabicSpeaks.
  ///
  /// In ar, this message translates to:
  /// **'بيحكي عربي'**
  String get arabicSpeaks;

  /// No description provided for @directoryArabicEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لسّا ما سجّلنا مين بيحكي عربي. المكتب عم يتأكد ويضيفهم.'**
  String get directoryArabicEmpty;

  /// No description provided for @bookViaHulul.
  ///
  /// In ar, this message translates to:
  /// **'احجزلي عن طريق حلول'**
  String get bookViaHulul;

  /// No description provided for @arrWishedPlace.
  ///
  /// In ar, this message translates to:
  /// **'بدك موعد عند:'**
  String get arrWishedPlace;

  /// No description provided for @copy.
  ///
  /// In ar, this message translates to:
  /// **'انسخ'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In ar, this message translates to:
  /// **'انسخ ✓'**
  String get copied;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'احذف'**
  String get delete;

  /// No description provided for @save.
  ///
  /// In ar, this message translates to:
  /// **'احفظ'**
  String get save;

  /// No description provided for @navWallet.
  ///
  /// In ar, this message translates to:
  /// **'أوراقي'**
  String get navWallet;

  /// No description provided for @walletTitle.
  ///
  /// In ar, this message translates to:
  /// **'أوراقي المهمة'**
  String get walletTitle;

  /// No description provided for @walletNote.
  ///
  /// In ar, this message translates to:
  /// **'هون بتحفظ أوراقك المهمة: الإقامة، الجواز، كرت التأمين، وأوراق العيلة. محفوظة على جهازك ومقفولة برمز إلك إنت. المكتب بيشوف بس اللي إنت بتبعتلو ياه بزر «ابعت للمكتب»، مشان يقدر يعبّيلك طلباتك.'**
  String get walletNote;

  /// No description provided for @walletOpenNote.
  ///
  /// In ar, this message translates to:
  /// **'بتنقفل لحالها بعد دقيقتين بلا لمس، أو لما تطلع من التطبيق.'**
  String get walletOpenNote;

  /// No description provided for @walletLock.
  ///
  /// In ar, this message translates to:
  /// **'اقفل'**
  String get walletLock;

  /// No description provided for @walletOpen.
  ///
  /// In ar, this message translates to:
  /// **'افتح'**
  String get walletOpen;

  /// No description provided for @walletAdd.
  ///
  /// In ar, this message translates to:
  /// **'ضيف ورقة'**
  String get walletAdd;

  /// No description provided for @walletEdit.
  ///
  /// In ar, this message translates to:
  /// **'عدّل الورقة'**
  String get walletEdit;

  /// No description provided for @walletMe.
  ///
  /// In ar, this message translates to:
  /// **'أنا'**
  String get walletMe;

  /// No description provided for @walletSaved.
  ///
  /// In ar, this message translates to:
  /// **'انحفظت الورقة ✓'**
  String get walletSaved;

  /// No description provided for @walletDeleteQ.
  ///
  /// In ar, this message translates to:
  /// **'بدك تحذف هالورقة؟'**
  String get walletDeleteQ;

  /// No description provided for @walletDeleteNote.
  ///
  /// In ar, this message translates to:
  /// **'الورقة وصورها بتنحذف من الجهاز، وما بترجع.'**
  String get walletDeleteNote;

  /// No description provided for @walletConsent.
  ///
  /// In ar, this message translates to:
  /// **'بوافق إنو تنحفظ أوراقي (فيها معلومات حساسة متل الإقامة والصحة) على هالجهاز.'**
  String get walletConsent;

  /// No description provided for @walletConsentNeeded.
  ///
  /// In ar, this message translates to:
  /// **'لازم توافق أول.'**
  String get walletConsentNeeded;

  /// No description provided for @pinPick.
  ///
  /// In ar, this message translates to:
  /// **'اختار رمز من 6 أرقام لتقفل فيه أوراقك:'**
  String get pinPick;

  /// No description provided for @pinNew.
  ///
  /// In ar, this message translates to:
  /// **'الرمز'**
  String get pinNew;

  /// No description provided for @pinAgain.
  ///
  /// In ar, this message translates to:
  /// **'الرمز مرة تانية'**
  String get pinAgain;

  /// No description provided for @pinSave.
  ///
  /// In ar, this message translates to:
  /// **'احفظ الرمز وافتح'**
  String get pinSave;

  /// No description provided for @pinSixDigits.
  ///
  /// In ar, this message translates to:
  /// **'الرمز لازم يكون 6 أرقام.'**
  String get pinSixDigits;

  /// No description provided for @pinNotSame.
  ///
  /// In ar, this message translates to:
  /// **'المرتين مو متل بعض.'**
  String get pinNotSame;

  /// No description provided for @pinForgetNote.
  ///
  /// In ar, this message translates to:
  /// **'احفظ الرمز منيح. إذا نسيتو، ما حدا بيقدر يفتح الأوراق.'**
  String get pinForgetNote;

  /// No description provided for @pinAsk.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الرمز'**
  String get pinAsk;

  /// No description provided for @pinWrong.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =1{الرمز غلط. بقيلك محاولة وحدة.} other{الرمز غلط. بقيلك {n} محاولات.}}'**
  String pinWrong(int n);

  /// No description provided for @pinWait.
  ///
  /// In ar, this message translates to:
  /// **'غلطت 5 مرات. جرّب بعد الساعة {time}.'**
  String pinWait(String time);

  /// No description provided for @wdType.
  ///
  /// In ar, this message translates to:
  /// **'شو نوع الورقة؟'**
  String get wdType;

  /// No description provided for @wdResidence.
  ///
  /// In ar, this message translates to:
  /// **'الإقامة'**
  String get wdResidence;

  /// No description provided for @wdPassport.
  ///
  /// In ar, this message translates to:
  /// **'الجواز'**
  String get wdPassport;

  /// No description provided for @wdIdCard.
  ///
  /// In ar, this message translates to:
  /// **'الهوية'**
  String get wdIdCard;

  /// No description provided for @wdHealthCard.
  ///
  /// In ar, this message translates to:
  /// **'كرت التأمين'**
  String get wdHealthCard;

  /// No description provided for @wdBirth.
  ///
  /// In ar, this message translates to:
  /// **'شهادة ميلاد'**
  String get wdBirth;

  /// No description provided for @wdMarriage.
  ///
  /// In ar, this message translates to:
  /// **'عقد زواج'**
  String get wdMarriage;

  /// No description provided for @wdSchool.
  ///
  /// In ar, this message translates to:
  /// **'شهادة مدرسة'**
  String get wdSchool;

  /// No description provided for @wdOther.
  ///
  /// In ar, this message translates to:
  /// **'ورقة تانية'**
  String get wdOther;

  /// No description provided for @wdPerson.
  ///
  /// In ar, this message translates to:
  /// **'لمين الورقة؟'**
  String get wdPerson;

  /// No description provided for @wdNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم الورقة (إذا في)'**
  String get wdNumber;

  /// No description provided for @wdNumberHint.
  ///
  /// In ar, this message translates to:
  /// **'متلاً رقم الجواز'**
  String get wdNumberHint;

  /// No description provided for @wdExpiry.
  ///
  /// In ar, this message translates to:
  /// **'لإيمتى صالحة؟'**
  String get wdExpiry;

  /// No description provided for @wdExpiryPick.
  ///
  /// In ar, this message translates to:
  /// **'اختار التاريخ'**
  String get wdExpiryPick;

  /// No description provided for @wdExpiryNote.
  ///
  /// In ar, this message translates to:
  /// **'منبّهك قبل 90 يوم من انتهائها.'**
  String get wdExpiryNote;

  /// No description provided for @wdFiles.
  ///
  /// In ar, this message translates to:
  /// **'صور الورقة'**
  String get wdFiles;

  /// No description provided for @wdNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة'**
  String get wdNote;

  /// No description provided for @expExpired.
  ///
  /// In ar, this message translates to:
  /// **'خلصت {date}'**
  String expExpired(String date);

  /// No description provided for @expSoon.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =0{بتخلص اليوم} =1{بتخلص بكرا} other{بتخلص بعد {n} يوم}}'**
  String expSoon(int n);

  /// No description provided for @expUntil.
  ///
  /// In ar, this message translates to:
  /// **'صالحة لـ {date}'**
  String expUntil(String date);

  /// No description provided for @renewHelp.
  ///
  /// In ar, this message translates to:
  /// **'ساعدني بالتجديد'**
  String get renewHelp;

  /// No description provided for @renewTitle.
  ///
  /// In ar, this message translates to:
  /// **'تجديد {doc}'**
  String renewTitle(String doc);

  /// No description provided for @renewDetails.
  ///
  /// In ar, this message translates to:
  /// **'بدي ساعدوني بتجديد هالورقة. بتخلص بـ {date}. شو الأوراق اللي لازم جهّزها؟'**
  String renewDetails(String date);

  /// No description provided for @chatMicDenied.
  ///
  /// In ar, this message translates to:
  /// **'ما في إذن للمايك. اسمح للتطبيق يستعمل المايك من الإعدادات.'**
  String get chatMicDenied;

  /// No description provided for @cardTitle.
  ///
  /// In ar, this message translates to:
  /// **'بطاقتي'**
  String get cardTitle;

  /// No description provided for @cardNote.
  ///
  /// In ar, this message translates to:
  /// **'كل رقم جنبو اسم الجهة تبعو، بالعربي والألماني متل ما بيطلبوه بالأوراق. اكبس على أي رقم لتنسخو.'**
  String get cardNote;

  /// No description provided for @cardFromProfile.
  ///
  /// In ar, this message translates to:
  /// **'الاسم والتلفون والتأمين من «معلوماتي». اكبس لتعدّلن'**
  String get cardFromProfile;

  /// No description provided for @cardCopyAll.
  ///
  /// In ar, this message translates to:
  /// **'انسخ الكل بالألماني'**
  String get cardCopyAll;

  /// No description provided for @cardPdf.
  ///
  /// In ar, this message translates to:
  /// **'PDF بالألماني'**
  String get cardPdf;

  /// No description provided for @cardBadFormat.
  ///
  /// In ar, this message translates to:
  /// **'الصيغة مو مظبوطة. راجع الرقم.'**
  String get cardBadFormat;

  /// No description provided for @cardName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الكامل'**
  String get cardName;

  /// No description provided for @cardBirth.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الميلاد'**
  String get cardBirth;

  /// No description provided for @cardPhone.
  ///
  /// In ar, this message translates to:
  /// **'التلفون'**
  String get cardPhone;

  /// No description provided for @cardInsurer.
  ///
  /// In ar, this message translates to:
  /// **'شركة التأمين الصحي'**
  String get cardInsurer;

  /// No description provided for @cardKvnr.
  ///
  /// In ar, this message translates to:
  /// **'رقم التأمين الصحي'**
  String get cardKvnr;

  /// No description provided for @cardAddress.
  ///
  /// In ar, this message translates to:
  /// **'الشارع ورقم البيت'**
  String get cardAddress;

  /// No description provided for @cardEmail.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل'**
  String get cardEmail;

  /// No description provided for @cardFamily.
  ///
  /// In ar, this message translates to:
  /// **'الحالة الاجتماعية'**
  String get cardFamily;

  /// No description provided for @cardSteuer.
  ///
  /// In ar, this message translates to:
  /// **'الرقم الضريبي (11 رقم)'**
  String get cardSteuer;

  /// No description provided for @cardRv.
  ///
  /// In ar, this message translates to:
  /// **'رقم التقاعد'**
  String get cardRv;

  /// No description provided for @cardIban.
  ///
  /// In ar, this message translates to:
  /// **'رقم الحساب البنكي IBAN'**
  String get cardIban;

  /// No description provided for @cardBg.
  ///
  /// In ar, this message translates to:
  /// **'رقم الجوب سنتر'**
  String get cardBg;

  /// No description provided for @cardKg.
  ///
  /// In ar, this message translates to:
  /// **'رقم الكيندرغيلد'**
  String get cardKg;

  /// No description provided for @cardWg.
  ///
  /// In ar, this message translates to:
  /// **'رقم ملف الفونغيلد'**
  String get cardWg;

  /// No description provided for @cardAbh.
  ///
  /// In ar, this message translates to:
  /// **'رقم ملفك عند دائرة الأجانب'**
  String get cardAbh;

  /// No description provided for @planTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاشتراك'**
  String get planTitle;

  /// No description provided for @planTile.
  ///
  /// In ar, this message translates to:
  /// **'اشتراك حلول'**
  String get planTile;

  /// No description provided for @planTileSub.
  ///
  /// In ar, this message translates to:
  /// **'كل أوراقك علينا، مع استشارات كل شهر'**
  String get planTileSub;

  /// No description provided for @planHero.
  ///
  /// In ar, this message translates to:
  /// **'اشتراك حلول'**
  String get planHero;

  /// No description provided for @planHeroSub.
  ///
  /// In ar, this message translates to:
  /// **'كل أوراقك الرسمية علينا، إلك ولعيلتك.'**
  String get planHeroSub;

  /// No description provided for @planInc1.
  ///
  /// In ar, this message translates to:
  /// **'كل البوستات والمعاملات الإدارية الرسمية'**
  String get planInc1;

  /// No description provided for @planInc2.
  ///
  /// In ar, this message translates to:
  /// **'استشارات صوتية بالتطبيق: بتبعت رسالة صوتية ومنرد عليك'**
  String get planInc2;

  /// No description provided for @planInc4.
  ///
  /// In ar, this message translates to:
  /// **'ترتيب مواعيد الدكتور والمحامي بلا رسوم'**
  String get planInc4;

  /// No description provided for @planPeople.
  ///
  /// In ar, this message translates to:
  /// **'كم شخص بالاشتراك؟'**
  String get planPeople;

  /// No description provided for @planPeopleCount.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =1{إنت لحالك} =2{إنت + فرد من العيلة} other{إنت + {m} من العيلة}}'**
  String planPeopleCount(int n, int m);

  /// No description provided for @planPeopleSub.
  ///
  /// In ar, this message translates to:
  /// **'أول شخص {base}، وكل فرد زيادة {member}'**
  String planPeopleSub(String base, String member);

  /// No description provided for @planHowPay.
  ///
  /// In ar, this message translates to:
  /// **'كيف بدك تدفع؟'**
  String get planHowPay;

  /// No description provided for @planMonthly.
  ///
  /// In ar, this message translates to:
  /// **'شهري'**
  String get planMonthly;

  /// No description provided for @planYearly.
  ///
  /// In ar, this message translates to:
  /// **'سنوي'**
  String get planYearly;

  /// No description provided for @planPerMonth.
  ///
  /// In ar, this message translates to:
  /// **'بالشهر'**
  String get planPerMonth;

  /// No description provided for @planPerYear.
  ///
  /// In ar, this message translates to:
  /// **'بالسنة، دفعة وحدة'**
  String get planPerYear;

  /// No description provided for @planSave.
  ///
  /// In ar, this message translates to:
  /// **'وفّر {amount}'**
  String planSave(String amount);

  /// No description provided for @planOfferSoon.
  ///
  /// In ar, this message translates to:
  /// **'عرض الإطلاق: إذا اشتركت شهري بين 1/1/2027 و31/1/2027، أول شهر بـ {offer} بدل {price}.'**
  String planOfferSoon(String offer, String price);

  /// No description provided for @planOfferNow.
  ///
  /// In ar, this message translates to:
  /// **'عرض الإطلاق شغّال: أول شهر أرخص بـ {amount}.'**
  String planOfferNow(String amount);

  /// No description provided for @planFirstPay.
  ///
  /// In ar, this message translates to:
  /// **'أول دفعة'**
  String get planFirstPay;

  /// No description provided for @planThenMonthly.
  ///
  /// In ar, this message translates to:
  /// **'بعدين {price} كل شهر. أقل مدة 3 شهور، وبعدها بتوقفو بأي وقت لآخر الشهر.'**
  String planThenMonthly(String price);

  /// No description provided for @planThenYearly.
  ///
  /// In ar, this message translates to:
  /// **'بعد السنة بيصير شهري ({price} بالشهر)، إلا إذا وقفتو.'**
  String planThenYearly(String price);

  /// No description provided for @planRuleMonthly.
  ///
  /// In ar, this message translates to:
  /// **'الشهري: أقل مدة 3 شهور، وبعدها بتوقفو بأي وقت لآخر الشهر.'**
  String get planRuleMonthly;

  /// No description provided for @planRuleYearly.
  ///
  /// In ar, this message translates to:
  /// **'السنوي: بتدفعو مرة وحدة، وبعد مهلة التراجع (14 يوم) ما بيرجع المبلغ.'**
  String get planRuleYearly;

  /// No description provided for @planRuleWiderruf.
  ///
  /// In ar, this message translates to:
  /// **'خلال 14 يوم من الاشتراك فيك تتراجع، وبيرجعلك المبلغ ناقص الخدمات اللي استعملتها.'**
  String get planRuleWiderruf;

  /// No description provided for @planRuleUnpaid.
  ///
  /// In ar, this message translates to:
  /// **'إذا ما انْدفع الاشتراك، بتوقف الخدمات، بس «أوراقي» بتضل مفتوحة إلك.'**
  String get planRuleUnpaid;

  /// No description provided for @planSoon.
  ///
  /// In ar, this message translates to:
  /// **'الاشتراك بيفتح مع الإطلاق'**
  String get planSoon;

  /// No description provided for @planSoonNote.
  ///
  /// In ar, this message translates to:
  /// **'الدفع لسّا مو جاهز. بيشتغل مع إطلاق التطبيق بـ 1.1.2027.'**
  String get planSoonNote;

  /// No description provided for @remTitle.
  ///
  /// In ar, this message translates to:
  /// **'ذكّرني بانتهاء الأوراق'**
  String get remTitle;

  /// No description provided for @remSub.
  ///
  /// In ar, this message translates to:
  /// **'قبل 6 شهور، 3 شهور، شهر، أسبوع، وبيوم الانتهاء. التنبيه ما بيذكر اسم الورقة.'**
  String get remSub;

  /// No description provided for @remWeb.
  ///
  /// In ar, this message translates to:
  /// **'التنبيهات عالموبايل بتشتغل بنسخة التطبيق. هون بتشوف التنبيه جوّا «أوراقي» وبالرئيسية.'**
  String get remWeb;

  /// No description provided for @remDenied.
  ///
  /// In ar, this message translates to:
  /// **'ما في إذن للتنبيهات. اسمح فيها من إعدادات الموبايل.'**
  String get remDenied;

  /// No description provided for @notifTitle.
  ///
  /// In ar, this message translates to:
  /// **'تذكير من حلول'**
  String get notifTitle;

  /// No description provided for @notifBody.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =0{في ورقة من أوراقك بتخلص اليوم. افتح «أوراقي».} other{في ورقة من أوراقك بتخلص بعد {n} يوم. افتح «أوراقي» لتجددها بوقتها.}}'**
  String notifBody(int n);

  /// No description provided for @homePapersWarn.
  ///
  /// In ar, this message translates to:
  /// **'في ورقة من أوراقك قرّبت تخلص. اكبس لتشوف.'**
  String get homePapersWarn;

  /// No description provided for @famAdd.
  ///
  /// In ar, this message translates to:
  /// **'ضيف فرد من العيلة'**
  String get famAdd;

  /// No description provided for @famEdit.
  ///
  /// In ar, this message translates to:
  /// **'عدّل معلومات الفرد'**
  String get famEdit;

  /// No description provided for @famName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get famName;

  /// No description provided for @famNameHint.
  ///
  /// In ar, this message translates to:
  /// **'الاسم متل ما هو بالجواز'**
  String get famNameHint;

  /// No description provided for @famRelation.
  ///
  /// In ar, this message translates to:
  /// **'شو بيقربلك؟'**
  String get famRelation;

  /// No description provided for @famBirth.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الميلاد'**
  String get famBirth;

  /// No description provided for @famDeleteQ.
  ///
  /// In ar, this message translates to:
  /// **'بدك تحذف ملف {name}؟'**
  String famDeleteQ(String name);

  /// No description provided for @famDeleteNote.
  ///
  /// In ar, this message translates to:
  /// **'رح تنحذف معلوماتو وكل أوراقه من الجهاز، وما بترجع.'**
  String get famDeleteNote;

  /// No description provided for @famAge.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =0{أقل من سنة} =1{سنة} =2{سنتين} other{{n} سنة}}'**
  String famAge(int n);

  /// No description provided for @relSpouse.
  ///
  /// In ar, this message translates to:
  /// **'الزوج / الزوجة'**
  String get relSpouse;

  /// No description provided for @relChild.
  ///
  /// In ar, this message translates to:
  /// **'ابن / بنت'**
  String get relChild;

  /// No description provided for @relParent.
  ///
  /// In ar, this message translates to:
  /// **'أب / أم'**
  String get relParent;

  /// No description provided for @relSibling.
  ///
  /// In ar, this message translates to:
  /// **'أخ / أخت'**
  String get relSibling;

  /// No description provided for @relOther.
  ///
  /// In ar, this message translates to:
  /// **'غير قرابة'**
  String get relOther;

  /// No description provided for @legalSection.
  ///
  /// In ar, this message translates to:
  /// **'قانوني'**
  String get legalSection;

  /// No description provided for @legalImpressum.
  ///
  /// In ar, this message translates to:
  /// **'البيانات القانونية (Impressum)'**
  String get legalImpressum;

  /// No description provided for @legalAgb.
  ///
  /// In ar, this message translates to:
  /// **'شروط الاستخدام'**
  String get legalAgb;

  /// No description provided for @legalPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية'**
  String get legalPrivacy;

  /// No description provided for @legalWiderruf.
  ///
  /// In ar, this message translates to:
  /// **'حق التراجع (Widerruf)'**
  String get legalWiderruf;

  /// No description provided for @legalArabic.
  ///
  /// In ar, this message translates to:
  /// **'العربي'**
  String get legalArabic;

  /// No description provided for @legalGerman.
  ///
  /// In ar, this message translates to:
  /// **'الألماني'**
  String get legalGerman;

  /// No description provided for @legalNote.
  ///
  /// In ar, this message translates to:
  /// **'النسخة الألمانية هي الملزمة، والعربية ترجمة لتفهمها أسهل. هي مسودة لسّا لازم يراجعها محامي.'**
  String get legalNote;

  /// No description provided for @legalVersion.
  ///
  /// In ar, this message translates to:
  /// **'النسخة {v}'**
  String legalVersion(String v);

  /// No description provided for @legalLoadError.
  ///
  /// In ar, this message translates to:
  /// **'ما قدرنا نفتح النص. جرّب مرة تانية.'**
  String get legalLoadError;

  /// No description provided for @consentTitle.
  ///
  /// In ar, this message translates to:
  /// **'موافقاتي'**
  String get consentTitle;

  /// No description provided for @consentSensitive.
  ///
  /// In ar, this message translates to:
  /// **'حفظ المعلومات الحساسة'**
  String get consentSensitive;

  /// No description provided for @consentSensitiveText.
  ///
  /// In ar, this message translates to:
  /// **'يعني صور أوراقك، ومعلومات الإقامة والصحة، والرسائل الصوتية. بلاها ما منقدر نحفظ «أوراقي» ولا نستقبل صور وملفات.'**
  String get consentSensitiveText;

  /// No description provided for @consentOn.
  ///
  /// In ar, this message translates to:
  /// **'موافق'**
  String get consentOn;

  /// No description provided for @consentOff.
  ///
  /// In ar, this message translates to:
  /// **'مو موافق'**
  String get consentOff;

  /// No description provided for @consentGivenAt.
  ///
  /// In ar, this message translates to:
  /// **'وافقت بـ {date}، نسخة النص {version}'**
  String consentGivenAt(String date, String version);

  /// No description provided for @consentAgree.
  ///
  /// In ar, this message translates to:
  /// **'بوافق'**
  String get consentAgree;

  /// No description provided for @consentWithdraw.
  ///
  /// In ar, this message translates to:
  /// **'اسحب الموافقة'**
  String get consentWithdraw;

  /// No description provided for @consentWithdrawQ.
  ///
  /// In ar, this message translates to:
  /// **'متأكد بدك تسحب الموافقة؟'**
  String get consentWithdrawQ;

  /// No description provided for @consentWithdrawText.
  ///
  /// In ar, this message translates to:
  /// **'رح ينحذف من الجهاز:\n• كل «أوراقي» وملفات العيلة و«بطاقتي»\n• كل الصور والملفات والرسائل الصوتية\n• صور ورقة الإحالة (والموعد بيرجع ينتظر الورقة)\n\nالرسائل المكتوبة والطلبات بيضلّوا. إذا بدك نسخة من أوراقك، نزّلها قبل.'**
  String get consentWithdrawText;

  /// No description provided for @consentWithdrawYes.
  ///
  /// In ar, this message translates to:
  /// **'احذف واسحب الموافقة'**
  String get consentWithdrawYes;

  /// No description provided for @consentWithdrawn.
  ///
  /// In ar, this message translates to:
  /// **'انسحبت الموافقة وانحذفت المعلومات الحساسة.'**
  String get consentWithdrawn;

  /// No description provided for @consentAskTitle.
  ///
  /// In ar, this message translates to:
  /// **'قبل ما تبعت أول صورة أو ملف'**
  String get consentAskTitle;

  /// No description provided for @consentAskText.
  ///
  /// In ar, this message translates to:
  /// **'صور الأوراق والرسائل الصوتية فيها معلومات حساسة (إقامة، صحة). منحتاج موافقتك لنحفظها ونستعملها بس لمساعدتك. فيك تسحب الموافقة بأي وقت من «حسابي» ← «موافقاتي».'**
  String get consentAskText;

  /// No description provided for @consentReadPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'اقرا سياسة الخصوصية'**
  String get consentReadPrivacy;

  /// No description provided for @exportTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخة من أوراقي – حلول'**
  String get exportTitle;

  /// No description provided for @exportMade.
  ///
  /// In ar, this message translates to:
  /// **'انعملت بـ {date}'**
  String exportMade(String date);

  /// No description provided for @exportNotIncluded.
  ///
  /// In ar, this message translates to:
  /// **'ملفات ما انضافت لهون (نزّلها لحالها إذا بدك)'**
  String get exportNotIncluded;

  /// No description provided for @exportButton.
  ///
  /// In ar, this message translates to:
  /// **'نزّل نسخة من أوراقي (PDF)'**
  String get exportButton;

  /// No description provided for @exportFirst.
  ///
  /// In ar, this message translates to:
  /// **'نزّل نسخة أول'**
  String get exportFirst;

  /// No description provided for @exportWorking.
  ///
  /// In ar, this message translates to:
  /// **'لحظة، عم نجهّز الملف…'**
  String get exportWorking;

  /// No description provided for @renewListTitle.
  ///
  /// In ar, this message translates to:
  /// **'أوراق تجديد الإقامة'**
  String get renewListTitle;

  /// No description provided for @renewIntro.
  ///
  /// In ar, this message translates to:
  /// **'هي الأوراق اللي دائرة الأجانب بتطلبها عادةً لتجديد الإقامة. علّم على اللي عندك، ومنبعت القائمة للمكتب ليساعدك تجهّز الباقي.'**
  String get renewIntro;

  /// No description provided for @renewPassport.
  ///
  /// In ar, this message translates to:
  /// **'جواز سفر ساري (أو ورقة بديلة)'**
  String get renewPassport;

  /// No description provided for @renewPermit.
  ///
  /// In ar, this message translates to:
  /// **'كرت الإقامة الحالي'**
  String get renewPermit;

  /// No description provided for @renewPhoto.
  ///
  /// In ar, this message translates to:
  /// **'صورة بيومترية حديثة (أقل من 6 شهور)'**
  String get renewPhoto;

  /// No description provided for @renewRegistration.
  ///
  /// In ar, this message translates to:
  /// **'ورقة تسجيل السكن (الملدنة)'**
  String get renewRegistration;

  /// No description provided for @renewRent.
  ///
  /// In ar, this message translates to:
  /// **'عقد الإيجار'**
  String get renewRent;

  /// No description provided for @renewIncome.
  ///
  /// In ar, this message translates to:
  /// **'إثبات الدخل: آخر 3 رواتب أو قرار الجوب سنتر'**
  String get renewIncome;

  /// No description provided for @renewInsurance.
  ///
  /// In ar, this message translates to:
  /// **'إثبات التأمين الصحي'**
  String get renewInsurance;

  /// No description provided for @renewChildren.
  ///
  /// In ar, this message translates to:
  /// **'للأولاد: ورقة من المدرسة أو الروضة'**
  String get renewChildren;

  /// No description provided for @renewCount.
  ///
  /// In ar, this message translates to:
  /// **'عندك {have} من {all}'**
  String renewCount(String have, String all);

  /// No description provided for @renewNote.
  ///
  /// In ar, this message translates to:
  /// **'القائمة عامة لتتحضّر. دائرة الأجانب ممكن تطلب غير شي حسب وضعك، والمكتب بيتأكد معك.'**
  String get renewNote;

  /// No description provided for @renewSend.
  ///
  /// In ar, this message translates to:
  /// **'ابعت القائمة للمكتب'**
  String get renewSend;

  /// No description provided for @renewHaveTitle.
  ///
  /// In ar, this message translates to:
  /// **'عندي:'**
  String get renewHaveTitle;

  /// No description provided for @renewMissingTitle.
  ///
  /// In ar, this message translates to:
  /// **'ناقصني:'**
  String get renewMissingTitle;

  /// No description provided for @helpTitle.
  ///
  /// In ar, this message translates to:
  /// **'مساعدة'**
  String get helpTitle;

  /// No description provided for @helpTileSub.
  ///
  /// In ar, this message translates to:
  /// **'أرقام الطوارئ، وأسئلة متكررة'**
  String get helpTileSub;

  /// No description provided for @helpNumbersTitle.
  ///
  /// In ar, this message translates to:
  /// **'أرقام الطوارئ والمساعدة بألمانيا'**
  String get helpNumbersTitle;

  /// No description provided for @helpNumbersSub.
  ///
  /// In ar, this message translates to:
  /// **'الاتصال ببلاش. اكبس على الرقم لتتصل. حلول مو خدمة طوارئ.'**
  String get helpNumbersSub;

  /// No description provided for @helpEmergency.
  ///
  /// In ar, this message translates to:
  /// **'إسعاف وإطفاء'**
  String get helpEmergency;

  /// No description provided for @helpEmergencySub.
  ///
  /// In ar, this message translates to:
  /// **'خطر على الحياة، حادث، حريق'**
  String get helpEmergencySub;

  /// No description provided for @helpPolice.
  ///
  /// In ar, this message translates to:
  /// **'شرطة'**
  String get helpPolice;

  /// No description provided for @helpPoliceSub.
  ///
  /// In ar, this message translates to:
  /// **'جريمة، تهديد، خطر'**
  String get helpPoliceSub;

  /// No description provided for @helpDoctor.
  ///
  /// In ar, this message translates to:
  /// **'دكتور مناوب (بالليل والعطلة)'**
  String get helpDoctor;

  /// No description provided for @helpDoctorSub.
  ///
  /// In ar, this message translates to:
  /// **'مرض مو خطير على الحياة، والعيادات مسكّرة'**
  String get helpDoctorSub;

  /// No description provided for @helpPoison.
  ///
  /// In ar, this message translates to:
  /// **'طوارئ التسمم (ساكسونيا)'**
  String get helpPoison;

  /// No description provided for @helpPoisonSub.
  ///
  /// In ar, this message translates to:
  /// **'إذا حدا بلع دوا أو مادة تنظيف أو شي سام'**
  String get helpPoisonSub;

  /// No description provided for @helpWomen.
  ///
  /// In ar, this message translates to:
  /// **'خط مساعدة النساء من العنف'**
  String get helpWomen;

  /// No description provided for @helpWomenSub.
  ///
  /// In ar, this message translates to:
  /// **'24 ساعة، ببلاش، بدون اسم، في ترجمة للعربي'**
  String get helpWomenSub;

  /// No description provided for @helpCrisis.
  ///
  /// In ar, this message translates to:
  /// **'خط الدعم النفسي'**
  String get helpCrisis;

  /// No description provided for @helpCrisisSub.
  ///
  /// In ar, this message translates to:
  /// **'إذا حاسس حالك لحالك أو ضايق كتير، 24 ساعة'**
  String get helpCrisisSub;

  /// No description provided for @helpChildren.
  ///
  /// In ar, this message translates to:
  /// **'خط الأولاد والشباب'**
  String get helpChildren;

  /// No description provided for @helpChildrenSub.
  ///
  /// In ar, this message translates to:
  /// **'للأولاد اللي بدهن يحكوا مع حدا'**
  String get helpChildrenSub;

  /// No description provided for @helpCallFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما قدرنا نفتح الاتصال. اتصل بالرقم {number}.'**
  String helpCallFailed(String number);

  /// No description provided for @faqTitle.
  ///
  /// In ar, this message translates to:
  /// **'أسئلة متكررة'**
  String get faqTitle;

  /// No description provided for @faqQ1.
  ///
  /// In ar, this message translates to:
  /// **'حلول دائرة رسمية؟'**
  String get faqQ1;

  /// No description provided for @faqA1.
  ///
  /// In ar, this message translates to:
  /// **'لا. حلول مكتب خاص بلايبزيغ، بيقدّم مساعدة اجتماعية وإدارية وتنظيمية. ما إلو علاقة بأي دائرة حكومية.'**
  String get faqA1;

  /// No description provided for @faqQ2.
  ///
  /// In ar, this message translates to:
  /// **'بتعطوا استشارة قانونية؟'**
  String get faqQ2;

  /// No description provided for @faqA2.
  ///
  /// In ar, this message translates to:
  /// **'لا. منشرح الرسائل بشكل عام، ومنساعد بتعبئة الأوراق وترتيب المواعيد. للأمور القانونية منساعدك تلاقي محامي.'**
  String get faqA2;

  /// No description provided for @faqQ3.
  ///
  /// In ar, this message translates to:
  /// **'وين بتنحفظ «أوراقي»؟'**
  String get faqQ3;

  /// No description provided for @faqA3.
  ///
  /// In ar, this message translates to:
  /// **'على جهازك، ومقفولة برمزك. المكتب بيشوف بس الأوراق والأرقام اللي إنت بتختار تبعتها بزر «ابعت للمكتب»، مشان يعبّيلك الطلبات. فيك تنزّل نسخة PDF من «موافقاتي».'**
  String get faqA3;

  /// No description provided for @faqQ4.
  ///
  /// In ar, this message translates to:
  /// **'قديش بتكلف الاستشارة؟'**
  String get faqQ4;

  /// No description provided for @faqA4.
  ///
  /// In ar, this message translates to:
  /// **'15 دقيقة بـ 15 €، و30 دقيقة بـ 25 €، بالمكتب أو بمكالمة بالتطبيق. الاستشارة المحجوزة مسعّرة حتى للمشتركين. وكل شي غير هيك بتبعتلنا ياه كطلب، ومنرد عليك جوّا نفس الطلب.'**
  String get faqA4;

  /// No description provided for @faqQ5.
  ///
  /// In ar, this message translates to:
  /// **'نسيت رمز «أوراقي»، شو بعمل؟'**
  String get faqQ5;

  /// No description provided for @faqA5.
  ///
  /// In ar, this message translates to:
  /// **'الرمز ما بينحفظ عنا ولا بيرجع، لهيك ما حدا بيقدر يفتح الأوراق بلاه. احفظو بمحل أمين.'**
  String get faqA5;

  /// No description provided for @faqQ6.
  ///
  /// In ar, this message translates to:
  /// **'وين المكتب؟'**
  String get faqQ6;

  /// No description provided for @faqA6.
  ///
  /// In ar, this message translates to:
  /// **'Eisenbahnstr. 106، 04315 Leipzig. الاستشارة بالمكتب من الساعة 10 لـ 17، بموعد من التطبيق.'**
  String get faqA6;

  /// No description provided for @welcomeSkip.
  ///
  /// In ar, this message translates to:
  /// **'تخطّى'**
  String get welcomeSkip;

  /// No description provided for @welcomeNext.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get welcomeNext;

  /// No description provided for @welcomeStart.
  ///
  /// In ar, this message translates to:
  /// **'يلا نبلّش'**
  String get welcomeStart;

  /// No description provided for @welcome1Title.
  ///
  /// In ar, this message translates to:
  /// **'أهلا فيك بحلول'**
  String get welcome1Title;

  /// No description provided for @welcome1Text.
  ///
  /// In ar, this message translates to:
  /// **'مكتب بلايبزيغ بيساعدك بأوراق ألمانيا ومواعيدها، بالعربي.'**
  String get welcome1Text;

  /// No description provided for @welcome2Title.
  ///
  /// In ar, this message translates to:
  /// **'وصلتك ورقة ما فهمتها؟'**
  String get welcome2Title;

  /// No description provided for @welcome2Text.
  ///
  /// In ar, this message translates to:
  /// **'صوّرها بالسكانر وابعتها، ومنشرحلك شو بدها ومنساعدك بالرد.'**
  String get welcome2Text;

  /// No description provided for @welcome3Title.
  ///
  /// In ar, this message translates to:
  /// **'بدك موعد؟'**
  String get welcome3Title;

  /// No description provided for @welcome3Text.
  ///
  /// In ar, this message translates to:
  /// **'منحجزلك مواعيد عند الدكتور أو المحامي أو الدائرة.'**
  String get welcome3Text;

  /// No description provided for @welcome4Title.
  ///
  /// In ar, this message translates to:
  /// **'أوراقك بأمان'**
  String get welcome4Title;

  /// No description provided for @welcome4Text.
  ///
  /// In ar, this message translates to:
  /// **'أوراقك وأوراق عيلتك على موبايلك، مقفولة برمزك، ومنذكّرك قبل ما تخلص.'**
  String get welcome4Text;

  /// No description provided for @authTitle.
  ///
  /// In ar, this message translates to:
  /// **'حسابي بحلول'**
  String get authTitle;

  /// No description provided for @authCodeSent.
  ///
  /// In ar, this message translates to:
  /// **'بعتنا رمز على {email}. اكتبو هون. إذا ما وصل، شوف بالـ Spam.'**
  String authCodeSent(String email);

  /// No description provided for @authTerms.
  ///
  /// In ar, this message translates to:
  /// **'بوافق على شروط الاستخدام، وقريت سياسة الخصوصية.'**
  String get authTerms;

  /// No description provided for @authTermsNeeded.
  ///
  /// In ar, this message translates to:
  /// **'لازم توافق على الشروط أول.'**
  String get authTermsNeeded;

  /// No description provided for @authBadEmail.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل مو مظبوط.'**
  String get authBadEmail;

  /// No description provided for @authBadCode.
  ///
  /// In ar, this message translates to:
  /// **'الرمز لازم يكون 6 أرقام.'**
  String get authBadCode;

  /// No description provided for @authWrongCode.
  ///
  /// In ar, this message translates to:
  /// **'الرمز غلط أو خلص وقتو. اطلب رمز جديد.'**
  String get authWrongCode;

  /// No description provided for @authTooMany.
  ///
  /// In ar, this message translates to:
  /// **'طلبت رموز كتير. استنى شوي وجرّب.'**
  String get authTooMany;

  /// No description provided for @authNetwork.
  ///
  /// In ar, this message translates to:
  /// **'ما في اتصال بالإنترنت. جرّب مرة تانية.'**
  String get authNetwork;

  /// No description provided for @authSendFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما انبعت. شيك عالإنترنت وجرّب مرة تانية.'**
  String get authSendFailed;

  /// No description provided for @payNow.
  ///
  /// In ar, this message translates to:
  /// **'ادفع هلّق (آمن)'**
  String get payNow;

  /// No description provided for @payNotReady.
  ///
  /// In ar, this message translates to:
  /// **'الدفع الأونلاين بيشتغل قريباً. موعدك محفوظ.'**
  String get payNotReady;

  /// No description provided for @payFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما قدرنا نفتح صفحة الدفع. جرّب بعد شوي من «طلباتي».'**
  String get payFailed;

  /// No description provided for @accountDelete.
  ///
  /// In ar, this message translates to:
  /// **'احذف حسابي'**
  String get accountDelete;

  /// No description provided for @accountDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب نهائياً'**
  String get accountDeleteTitle;

  /// No description provided for @accountDeleteText.
  ///
  /// In ar, this message translates to:
  /// **'رح ينحذف حسابك وكل شي إلك عند حلول: معلوماتك، وطلباتك وملفاتها، والرسائل، والحجوزات، والموافقات. ما بيرجع. «أوراقي» محفوظة عالموبايل بس، وبتنحذف لما تحذف التطبيق. الفواتير يلي القانون بيطلب نحفظها بتضل عند مزوّد الدفع.'**
  String get accountDeleteText;

  /// No description provided for @accountDeleteType.
  ///
  /// In ar, this message translates to:
  /// **'اكتب «احذف» لتأكّد'**
  String get accountDeleteType;

  /// No description provided for @accountDeleteWord.
  ///
  /// In ar, this message translates to:
  /// **'احذف'**
  String get accountDeleteWord;

  /// No description provided for @accountDeleteYes.
  ///
  /// In ar, this message translates to:
  /// **'احذف نهائياً'**
  String get accountDeleteYes;

  /// No description provided for @accountDeleted.
  ///
  /// In ar, this message translates to:
  /// **'انحذف حسابك.'**
  String get accountDeleted;

  /// No description provided for @accountDeleteFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما قدرنا نحذف الحساب هلّق. تأكد من الإنترنت، أو احكينا.'**
  String get accountDeleteFailed;

  /// No description provided for @chatInbox.
  ///
  /// In ar, this message translates to:
  /// **'رسائل الزبائن'**
  String get chatInbox;

  /// No description provided for @chatInboxEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لسّا ما في رسائل من الزبائن.'**
  String get chatInboxEmpty;

  /// No description provided for @chatUnknownClient.
  ///
  /// In ar, this message translates to:
  /// **'زبون بلا اسم'**
  String get chatUnknownClient;

  /// No description provided for @chatMedia.
  ///
  /// In ar, this message translates to:
  /// **'صورة أو صوت'**
  String get chatMedia;

  /// No description provided for @chatToAnswer.
  ///
  /// In ar, this message translates to:
  /// **'بدها رد'**
  String get chatToAnswer;

  /// No description provided for @payOnline.
  ///
  /// In ar, this message translates to:
  /// **'أونلاين (بطاقة أو PayPal)'**
  String get payOnline;

  /// No description provided for @payAtOffice.
  ///
  /// In ar, this message translates to:
  /// **'بالمكتب يوم الموعد'**
  String get payAtOffice;

  /// No description provided for @payRemoteOnly.
  ///
  /// In ar, this message translates to:
  /// **'الاستشارة عن بعد بتندفع أونلاين بس: بطاقة أو PayPal.'**
  String get payRemoteOnly;

  /// No description provided for @statusPayAtOffice.
  ///
  /// In ar, this message translates to:
  /// **'الدفع بالمكتب'**
  String get statusPayAtOffice;

  /// No description provided for @authGateTitle.
  ///
  /// In ar, this message translates to:
  /// **'لتكمّل، بدك حساب (ببلاش)'**
  String get authGateTitle;

  /// No description provided for @signupTitle.
  ///
  /// In ar, this message translates to:
  /// **'عرّفنا عليك'**
  String get signupTitle;

  /// No description provided for @signupIntro.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسمك ورقم تلفونك، لحتى نعرف مين عم يحكينا ونقدر نرجعلك. الباقي اختياري، وفيك تكمّلو بعدين من «حسابي».'**
  String get signupIntro;

  /// No description provided for @signupSave.
  ///
  /// In ar, this message translates to:
  /// **'خلص، كمّل'**
  String get signupSave;

  /// No description provided for @accountComplete.
  ///
  /// In ar, this message translates to:
  /// **'كمّل معلوماتك'**
  String get accountComplete;

  /// No description provided for @accountCompleteSub.
  ///
  /// In ar, this message translates to:
  /// **'اسمك ورقم تلفونك'**
  String get accountCompleteSub;

  /// No description provided for @profileSaveFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما انحفظت المعلومات. تأكد من الإنترنت وجرّب مرة تانية.'**
  String get profileSaveFailed;

  /// No description provided for @authSendCode.
  ///
  /// In ar, this message translates to:
  /// **'ابعتلي الرمز'**
  String get authSendCode;

  /// No description provided for @authCode.
  ///
  /// In ar, this message translates to:
  /// **'الرمز'**
  String get authCode;

  /// No description provided for @authConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get authConfirm;

  /// No description provided for @authDone.
  ///
  /// In ar, this message translates to:
  /// **'سجّلت دخول ✓'**
  String get authDone;

  /// No description provided for @authSignIn.
  ///
  /// In ar, this message translates to:
  /// **'ادخل أو اعمل حساب'**
  String get authSignIn;

  /// No description provided for @authSignInSub.
  ///
  /// In ar, this message translates to:
  /// **'لتوصل طلباتك ورسائلك للمكتب'**
  String get authSignInSub;

  /// No description provided for @authSignedIn.
  ///
  /// In ar, this message translates to:
  /// **'مسجّل باسم {email}'**
  String authSignedIn(String email);

  /// No description provided for @authSignOut.
  ///
  /// In ar, this message translates to:
  /// **'اطلع من الحساب'**
  String get authSignOut;

  /// No description provided for @exportOpenWallet.
  ///
  /// In ar, this message translates to:
  /// **'افتح «أوراقي» بالرمز أول، لنقدر نقرا أوراقك المشفّرة.'**
  String get exportOpenWallet;

  /// No description provided for @exitTitle.
  ///
  /// In ar, this message translates to:
  /// **'متأكد بدك تطلع من التطبيق؟'**
  String get exitTitle;

  /// No description provided for @exitYes.
  ///
  /// In ar, this message translates to:
  /// **'اطلع'**
  String get exitYes;

  /// No description provided for @exitNo.
  ///
  /// In ar, this message translates to:
  /// **'لا، خليني'**
  String get exitNo;

  /// No description provided for @agency_jobcenter.
  ///
  /// In ar, this message translates to:
  /// **'الجوب سنتر'**
  String get agency_jobcenter;

  /// No description provided for @agency_familienkasse.
  ///
  /// In ar, this message translates to:
  /// **'الكيندرغلد'**
  String get agency_familienkasse;

  /// No description provided for @agency_kinderzuschlag.
  ///
  /// In ar, this message translates to:
  /// **'كيندر تسوشلاغ'**
  String get agency_kinderzuschlag;

  /// No description provided for @agency_auslaenderbehoerde.
  ///
  /// In ar, this message translates to:
  /// **'دائرة الأجانب والإقامة'**
  String get agency_auslaenderbehoerde;

  /// No description provided for @agency_krankenkasse.
  ///
  /// In ar, this message translates to:
  /// **'التأمين الصحي'**
  String get agency_krankenkasse;

  /// No description provided for @agency_finanzamt.
  ///
  /// In ar, this message translates to:
  /// **'الضرايب'**
  String get agency_finanzamt;

  /// No description provided for @agency_wohngeld.
  ///
  /// In ar, this message translates to:
  /// **'دعم الإيجار'**
  String get agency_wohngeld;

  /// No description provided for @agency_rentenversicherung.
  ///
  /// In ar, this message translates to:
  /// **'التقاعد'**
  String get agency_rentenversicherung;

  /// No description provided for @agency_schuleKita.
  ///
  /// In ar, this message translates to:
  /// **'المدرسة والروضة'**
  String get agency_schuleKita;

  /// No description provided for @agency_sozialamt.
  ///
  /// In ar, this message translates to:
  /// **'السوسيال'**
  String get agency_sozialamt;

  /// No description provided for @agency_other.
  ///
  /// In ar, this message translates to:
  /// **'غير هيك / ما بعرف'**
  String get agency_other;

  /// No description provided for @reqAgency.
  ///
  /// In ar, this message translates to:
  /// **'من أي دائرة؟'**
  String get reqAgency;

  /// No description provided for @threadHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب للمكتب عن هالطلب…'**
  String get threadHint;

  /// No description provided for @threadTitle.
  ///
  /// In ar, this message translates to:
  /// **'المحادثة عن هالطلب'**
  String get threadTitle;

  /// No description provided for @threadEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لما المكتب يرد، الرد بيطلع هون متل المحادثة، وبيوصلك إشعار.'**
  String get threadEmpty;

  /// No description provided for @officeName.
  ///
  /// In ar, this message translates to:
  /// **'مكتب حلول'**
  String get officeName;

  /// No description provided for @officeMode.
  ///
  /// In ar, this message translates to:
  /// **'بدّل بين المكتب والزبون'**
  String get officeMode;

  /// No description provided for @officeModeOn.
  ///
  /// In ar, this message translates to:
  /// **'إنت داخل كمكتب حلول. الملاحظة الداخلية ما بيشوفها الزبون.'**
  String get officeModeOn;

  /// No description provided for @asOffice.
  ///
  /// In ar, this message translates to:
  /// **'رد المكتب'**
  String get asOffice;

  /// No description provided for @asNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة داخلية'**
  String get asNote;

  /// No description provided for @noteTag.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة داخلية – الزبون ما بيشوفها'**
  String get noteTag;

  /// No description provided for @newReply.
  ///
  /// In ar, this message translates to:
  /// **'رد جديد'**
  String get newReply;

  /// No description provided for @caseFile.
  ///
  /// In ar, this message translates to:
  /// **'ملف {agency}'**
  String caseFile(String agency);

  /// No description provided for @caseFileSub.
  ///
  /// In ar, this message translates to:
  /// **'كل الطلبات والردود والشغل يلي انعمل عند هالدائرة، بالترتيب.'**
  String get caseFileSub;

  /// No description provided for @caseRequests.
  ///
  /// In ar, this message translates to:
  /// **'{n} طلب'**
  String caseRequests(int n);

  /// No description provided for @caseNotes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات الشغل'**
  String get caseNotes;

  /// No description provided for @caseNoNotes.
  ///
  /// In ar, this message translates to:
  /// **'لسّا ما في ملاحظات.'**
  String get caseNoNotes;

  /// No description provided for @chatReply.
  ///
  /// In ar, this message translates to:
  /// **'رد'**
  String get chatReply;

  /// No description provided for @chatCopy.
  ///
  /// In ar, this message translates to:
  /// **'انسخ'**
  String get chatCopy;

  /// No description provided for @chatCopied.
  ///
  /// In ar, this message translates to:
  /// **'انتسخ النص'**
  String get chatCopied;

  /// No description provided for @chatDelete.
  ///
  /// In ar, this message translates to:
  /// **'احذف من موبايلي'**
  String get chatDelete;

  /// No description provided for @chatDeleteAsk.
  ///
  /// In ar, this message translates to:
  /// **'تحذف هالرسالة من موبايلك؟'**
  String get chatDeleteAsk;

  /// No description provided for @chatYou.
  ///
  /// In ar, this message translates to:
  /// **'إنت'**
  String get chatYou;

  /// No description provided for @chatPhoto.
  ///
  /// In ar, this message translates to:
  /// **'صورة'**
  String get chatPhoto;

  /// No description provided for @chatVoiceMsg.
  ///
  /// In ar, this message translates to:
  /// **'رسالة صوتية'**
  String get chatVoiceMsg;

  /// No description provided for @chatFileMsg.
  ///
  /// In ar, this message translates to:
  /// **'ملف'**
  String get chatFileMsg;

  /// No description provided for @chatSwipeTip.
  ///
  /// In ar, this message translates to:
  /// **'اسحب الرسالة لجنب لترد عليها، أو اكبس عليها مطوّل لتنسخها أو تمسحها.'**
  String get chatSwipeTip;

  /// No description provided for @secIdentity.
  ///
  /// In ar, this message translates to:
  /// **'الهوية والإقامة'**
  String get secIdentity;

  /// No description provided for @secHealth.
  ///
  /// In ar, this message translates to:
  /// **'الصحة'**
  String get secHealth;

  /// No description provided for @secFamily.
  ///
  /// In ar, this message translates to:
  /// **'العيلة'**
  String get secFamily;

  /// No description provided for @secSchool.
  ///
  /// In ar, this message translates to:
  /// **'المدرسة والشهادات'**
  String get secSchool;

  /// No description provided for @secOther.
  ///
  /// In ar, this message translates to:
  /// **'أوراق تانية'**
  String get secOther;

  /// No description provided for @boardTitle.
  ///
  /// In ar, this message translates to:
  /// **'حالة أوراقك'**
  String get boardTitle;

  /// No description provided for @stExpired.
  ///
  /// In ar, this message translates to:
  /// **'خلصت'**
  String get stExpired;

  /// No description provided for @stSoon.
  ///
  /// In ar, this message translates to:
  /// **'قرّبت تخلص'**
  String get stSoon;

  /// No description provided for @stOk.
  ///
  /// In ar, this message translates to:
  /// **'سارية'**
  String get stOk;

  /// No description provided for @stNone.
  ///
  /// In ar, this message translates to:
  /// **'بلا تاريخ'**
  String get stNone;

  /// No description provided for @showAll.
  ///
  /// In ar, this message translates to:
  /// **'اعرض الكل'**
  String get showAll;

  /// No description provided for @filterEmpty.
  ///
  /// In ar, this message translates to:
  /// **'ما في أوراق بهالحالة.'**
  String get filterEmpty;

  /// No description provided for @missingTitle.
  ///
  /// In ar, this message translates to:
  /// **'ناقص من الأوراق الأساسية – اكبس لتضيفها:'**
  String get missingTitle;

  /// No description provided for @inPlan.
  ///
  /// In ar, this message translates to:
  /// **'مشمول باشتراكك'**
  String get inPlan;

  /// No description provided for @subTest.
  ///
  /// In ar, this message translates to:
  /// **'تجربة: اعتبرني مشترك'**
  String get subTest;

  /// No description provided for @subTestOn.
  ///
  /// In ar, this message translates to:
  /// **'هلّق التطبيق بيتعامل معك كمشترك (رسائل صوتية، ترتيب مواعيد ببلاش). بس للتجربة، ما في دفع.'**
  String get subTestOn;

  /// No description provided for @subTestOff.
  ///
  /// In ar, this message translates to:
  /// **'طفّيها لتشوف التطبيق متل حدا مو مشترك.'**
  String get subTestOff;

  /// No description provided for @voiceLockedTitle.
  ///
  /// In ar, this message translates to:
  /// **'الرسائل الصوتية بعد أول طلب'**
  String get voiceLockedTitle;

  /// No description provided for @voiceLockedText.
  ///
  /// In ar, this message translates to:
  /// **'الرسائل المكتوبة والصور والملفات مفتوحة للكل. الرسائل الصوتية ببلاش كمان، بس بتنفتح بعد أول طلب منك: بوست، استشارة، موعد أو مترجم.'**
  String get voiceLockedText;

  /// No description provided for @voiceLockedBtn.
  ///
  /// In ar, this message translates to:
  /// **'شوف الخدمات'**
  String get voiceLockedBtn;

  /// No description provided for @provTile.
  ///
  /// In ar, this message translates to:
  /// **'سجّل كمترجم أو مختص'**
  String get provTile;

  /// No description provided for @provTileSub.
  ///
  /// In ar, this message translates to:
  /// **'مترجم، دكتور، محامي، ضرايب، معالج… المكتب بيتأكد قبل ما تبيّن'**
  String get provTileSub;

  /// No description provided for @provTitle.
  ///
  /// In ar, this message translates to:
  /// **'التسجيل كمترجم أو مختص'**
  String get provTitle;

  /// No description provided for @provIntro.
  ///
  /// In ar, this message translates to:
  /// **'عبّي معلوماتك وارفع إثبات (شهادة أو ترخيص). المكتب بيتأكد منها، وبعد الموافقة بس بيبيّن اسمك بالتطبيق. التسجيل ببلاش، وما في عمولة.'**
  String get provIntro;

  /// No description provided for @provKind.
  ///
  /// In ar, this message translates to:
  /// **'شو شغلك؟'**
  String get provKind;

  /// No description provided for @provTranslator.
  ///
  /// In ar, this message translates to:
  /// **'مترجم'**
  String get provTranslator;

  /// No description provided for @provDoctor.
  ///
  /// In ar, this message translates to:
  /// **'دكتور'**
  String get provDoctor;

  /// No description provided for @provLawyer.
  ///
  /// In ar, this message translates to:
  /// **'محامي'**
  String get provLawyer;

  /// No description provided for @provTax.
  ///
  /// In ar, this message translates to:
  /// **'ضرايب ومحاسبة'**
  String get provTax;

  /// No description provided for @provTherapist.
  ///
  /// In ar, this message translates to:
  /// **'معالج نفسي'**
  String get provTherapist;

  /// No description provided for @provOther.
  ///
  /// In ar, this message translates to:
  /// **'مختص تاني'**
  String get provOther;

  /// No description provided for @provName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الكامل'**
  String get provName;

  /// No description provided for @provNameErr.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الاسم والكنية'**
  String get provNameErr;

  /// No description provided for @provLangs.
  ///
  /// In ar, this message translates to:
  /// **'اللغات اللي بتحكيها'**
  String get provLangs;

  /// No description provided for @provLangsErr.
  ///
  /// In ar, this message translates to:
  /// **'اختار لغة وحدة عالأقل (للمترجم: لغة غير الألماني)'**
  String get provLangsErr;

  /// No description provided for @provPlz.
  ///
  /// In ar, this message translates to:
  /// **'الرمز البريدي'**
  String get provPlz;

  /// No description provided for @provPlzErr.
  ///
  /// In ar, this message translates to:
  /// **'5 أرقام'**
  String get provPlzErr;

  /// No description provided for @provPhone.
  ///
  /// In ar, this message translates to:
  /// **'رقم التلفون'**
  String get provPhone;

  /// No description provided for @provAbout.
  ///
  /// In ar, this message translates to:
  /// **'عن حالك (اختياري)'**
  String get provAbout;

  /// No description provided for @provAboutHint.
  ///
  /// In ar, this message translates to:
  /// **'خبرتك، اختصاصك، أوقات شغلك…'**
  String get provAboutHint;

  /// No description provided for @provProof.
  ///
  /// In ar, this message translates to:
  /// **'الإثبات'**
  String get provProof;

  /// No description provided for @provProofHint.
  ///
  /// In ar, this message translates to:
  /// **'شهادة الترجمة، ترخيص المهنة، أو شهادة الجامعة. بس المكتب بيشوفها.'**
  String get provProofHint;

  /// No description provided for @provConsent.
  ///
  /// In ar, this message translates to:
  /// **'بوافق إنو المكتب يشوف معلوماتي وأوراقي ليتأكد منها، وإنو اسمي ولغاتي ومنطقتي يبيّنوا بالتطبيق بعد الموافقة.'**
  String get provConsent;

  /// No description provided for @provSend.
  ///
  /// In ar, this message translates to:
  /// **'ابعت طلب التسجيل'**
  String get provSend;

  /// No description provided for @provPending.
  ///
  /// In ar, this message translates to:
  /// **'طلبك عند المكتب'**
  String get provPending;

  /// No description provided for @provPendingText.
  ///
  /// In ar, this message translates to:
  /// **'منتأكد من أوراقك وبنرد عليك خلال يومين شغل.'**
  String get provPendingText;

  /// No description provided for @provApproved.
  ///
  /// In ar, this message translates to:
  /// **'انقبلت'**
  String get provApproved;

  /// No description provided for @provApprovedText.
  ///
  /// In ar, this message translates to:
  /// **'صار اسمك يبيّن بالتطبيق، والناس فيها تتواصل معك.'**
  String get provApprovedText;

  /// No description provided for @provRejected.
  ///
  /// In ar, this message translates to:
  /// **'ما انقبل الطلب'**
  String get provRejected;

  /// No description provided for @provRejectedText.
  ///
  /// In ar, this message translates to:
  /// **'فيك تحكي مع المكتب بالرسائل لتعرف شو ناقص، أو تسحب الطلب وتبعتو من جديد.'**
  String get provRejectedText;

  /// No description provided for @provApprove.
  ///
  /// In ar, this message translates to:
  /// **'وافق'**
  String get provApprove;

  /// No description provided for @provReject.
  ///
  /// In ar, this message translates to:
  /// **'ارفض'**
  String get provReject;

  /// No description provided for @provWithdraw.
  ///
  /// In ar, this message translates to:
  /// **'اسحب الطلب واحذف أوراقي'**
  String get provWithdraw;

  /// No description provided for @langAr.
  ///
  /// In ar, this message translates to:
  /// **'العربي'**
  String get langAr;

  /// No description provided for @langDe.
  ///
  /// In ar, this message translates to:
  /// **'الألماني'**
  String get langDe;

  /// No description provided for @langEn.
  ///
  /// In ar, this message translates to:
  /// **'الإنكليزي'**
  String get langEn;

  /// No description provided for @langKu.
  ///
  /// In ar, this message translates to:
  /// **'الكردي'**
  String get langKu;

  /// No description provided for @langFa.
  ///
  /// In ar, this message translates to:
  /// **'الفارسي'**
  String get langFa;

  /// No description provided for @langTr.
  ///
  /// In ar, this message translates to:
  /// **'التركي'**
  String get langTr;

  /// No description provided for @langFr.
  ///
  /// In ar, this message translates to:
  /// **'الفرنسي'**
  String get langFr;

  /// No description provided for @langRu.
  ///
  /// In ar, this message translates to:
  /// **'الروسي'**
  String get langRu;

  /// No description provided for @langUk.
  ///
  /// In ar, this message translates to:
  /// **'الأوكراني'**
  String get langUk;

  /// No description provided for @officeTitle.
  ///
  /// In ar, this message translates to:
  /// **'لوحة الإدارة'**
  String get officeTitle;

  /// No description provided for @officeTile.
  ///
  /// In ar, this message translates to:
  /// **'لوحة الإدارة'**
  String get officeTile;

  /// No description provided for @officeTileSub.
  ///
  /// In ar, this message translates to:
  /// **'الطلبات والرسائل يلي لازم ينرد عليها هلّق'**
  String get officeTileSub;

  /// No description provided for @kpiToAnswer.
  ///
  /// In ar, this message translates to:
  /// **'لازم نرد'**
  String get kpiToAnswer;

  /// No description provided for @kpiLate.
  ///
  /// In ar, this message translates to:
  /// **'متأخر'**
  String get kpiLate;

  /// No description provided for @kpiUrgent.
  ///
  /// In ar, this message translates to:
  /// **'مستعجل'**
  String get kpiUrgent;

  /// No description provided for @kpiOpen.
  ///
  /// In ar, this message translates to:
  /// **'مفتوح'**
  String get kpiOpen;

  /// No description provided for @officeQueue.
  ///
  /// In ar, this message translates to:
  /// **'لازم نرد عليهن'**
  String get officeQueue;

  /// No description provided for @officeQueueSub.
  ///
  /// In ar, this message translates to:
  /// **'بالترتيب: المتأخر أول، بعدين المستعجل، بعدين أقرب مهلة.'**
  String get officeQueueSub;

  /// No description provided for @officeQueueEmpty.
  ///
  /// In ar, this message translates to:
  /// **'ما في شي ناطر رد. برافو!'**
  String get officeQueueEmpty;

  /// No description provided for @lateTag.
  ///
  /// In ar, this message translates to:
  /// **'تأخّرنا عالرد'**
  String get lateTag;

  /// No description provided for @officeArrange.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد عم ندوّرلها'**
  String get officeArrange;

  /// No description provided for @officeBookings.
  ///
  /// In ar, this message translates to:
  /// **'استشارات جاية'**
  String get officeBookings;

  /// No description provided for @officeProviders.
  ///
  /// In ar, this message translates to:
  /// **'تسجيلات مترجمين ومختصين'**
  String get officeProviders;

  /// No description provided for @officeNothing.
  ///
  /// In ar, this message translates to:
  /// **'ما في شي هلّق.'**
  String get officeNothing;

  /// No description provided for @dirProviders.
  ///
  /// In ar, this message translates to:
  /// **'مترجمين ومختصين'**
  String get dirProviders;

  /// No description provided for @dirProvidersEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لسّا ما في مترجمين أو مختصين متأكَّد منهن. المكتب عم يضيفهن قبل الانطلاق.'**
  String get dirProvidersEmpty;

  /// No description provided for @dirProvidersNote.
  ///
  /// In ar, this message translates to:
  /// **'المكتب تأكد من أوراقه. الاتفاق والدفع بيكون مباشرة بينك وبينو.'**
  String get dirProvidersNote;

  /// No description provided for @call.
  ///
  /// In ar, this message translates to:
  /// **'اتصل'**
  String get call;

  /// No description provided for @bioTitle.
  ///
  /// In ar, this message translates to:
  /// **'افتح بالبصمة'**
  String get bioTitle;

  /// No description provided for @bioSub.
  ///
  /// In ar, this message translates to:
  /// **'أسرع من الرمز. الرمز بيضل شغّال، وإذا غيّرتو لازم تشغّل البصمة من جديد.'**
  String get bioSub;

  /// No description provided for @bioOpen.
  ///
  /// In ar, this message translates to:
  /// **'افتح بالبصمة'**
  String get bioOpen;

  /// No description provided for @bioReason.
  ///
  /// In ar, this message translates to:
  /// **'افتح أوراقك'**
  String get bioReason;

  /// No description provided for @inboxTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get inboxTitle;

  /// No description provided for @inboxEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لسّا ما في إشعارات.\nلما المكتب يرد على طلب أو تتغير مرحلتو، بيطلعلك هون.'**
  String get inboxEmpty;

  /// No description provided for @inboxAnswer.
  ///
  /// In ar, this message translates to:
  /// **'رد جديد من المكتب'**
  String get inboxAnswer;

  /// No description provided for @serviceInterpret.
  ///
  /// In ar, this message translates to:
  /// **'اطلب مترجم'**
  String get serviceInterpret;

  /// No description provided for @intTitle.
  ///
  /// In ar, this message translates to:
  /// **'اطلب مترجم'**
  String get intTitle;

  /// No description provided for @intIntro.
  ///
  /// In ar, this message translates to:
  /// **'قلّنا شو بدك، ونحنا مندوّرلك على مترجم المكتب متأكد من أوراقه، ومنبعتلك اسمو ورقمو. السعر بتتفق عليه معو مباشرة.'**
  String get intIntro;

  /// No description provided for @intWhat.
  ///
  /// In ar, this message translates to:
  /// **'شو بدك؟'**
  String get intWhat;

  /// No description provided for @intAppointment.
  ///
  /// In ar, this message translates to:
  /// **'مترجم يجي معي لموعد'**
  String get intAppointment;

  /// No description provided for @intPhone.
  ///
  /// In ar, this message translates to:
  /// **'ترجمة بالتلفون'**
  String get intPhone;

  /// No description provided for @intDocument.
  ///
  /// In ar, this message translates to:
  /// **'ترجمة ورقة أو شهادة'**
  String get intDocument;

  /// No description provided for @intLang.
  ///
  /// In ar, this message translates to:
  /// **'اللغة (مع الألماني)'**
  String get intLang;

  /// No description provided for @intWhen.
  ///
  /// In ar, this message translates to:
  /// **'إيمتى؟'**
  String get intWhen;

  /// No description provided for @intWhenErr.
  ///
  /// In ar, this message translates to:
  /// **'اختار اليوم والساعة'**
  String get intWhenErr;

  /// No description provided for @intPastErr.
  ///
  /// In ar, this message translates to:
  /// **'هالوقت راح، اختار وقت جاي'**
  String get intPastErr;

  /// No description provided for @intUrgent.
  ///
  /// In ar, this message translates to:
  /// **'مستعجل: أقل من يومين، منحاول بأسرع وقت'**
  String get intUrgent;

  /// No description provided for @intDuration.
  ///
  /// In ar, this message translates to:
  /// **'قديش تقريباً؟'**
  String get intDuration;

  /// No description provided for @intMedical.
  ///
  /// In ar, this message translates to:
  /// **'موعد دكتور أو مشفى'**
  String get intMedical;

  /// No description provided for @intMedicalSub.
  ///
  /// In ar, this message translates to:
  /// **'منقلّك للمترجم إنو موعد طبي ليحضّر حالو. بالطوارئ اتصل 112.'**
  String get intMedicalSub;

  /// No description provided for @intMedicalTag.
  ///
  /// In ar, this message translates to:
  /// **'طبي'**
  String get intMedicalTag;

  /// No description provided for @intPlace.
  ///
  /// In ar, this message translates to:
  /// **'وين؟'**
  String get intPlace;

  /// No description provided for @intPlaceHint.
  ///
  /// In ar, this message translates to:
  /// **'اسم العيادة أو الدائرة والشارع'**
  String get intPlaceHint;

  /// No description provided for @intCertified.
  ///
  /// In ar, this message translates to:
  /// **'ترجمة محلّفة (مصدّقة)'**
  String get intCertified;

  /// No description provided for @intCertifiedSub.
  ///
  /// In ar, this message translates to:
  /// **'للدوائر والمحاكم. غالباً المترجم بيحتاج يشوف الأصل.'**
  String get intCertifiedSub;

  /// No description provided for @intCertifiedTag.
  ///
  /// In ar, this message translates to:
  /// **'محلّفة'**
  String get intCertifiedTag;

  /// No description provided for @intPages.
  ///
  /// In ar, this message translates to:
  /// **'صوّر الورقة (كل الصفحات)'**
  String get intPages;

  /// No description provided for @intNote.
  ///
  /// In ar, this message translates to:
  /// **'شي لازم نعرفو؟ (اختياري)'**
  String get intNote;

  /// No description provided for @intNoteHint.
  ///
  /// In ar, this message translates to:
  /// **'مترجمة ست، لهجة معيّنة، موعد بالمحكمة…'**
  String get intNoteHint;

  /// No description provided for @intMoneyNote.
  ///
  /// In ar, this message translates to:
  /// **'حلول بس بيوصلك بالمترجم وما بياخد عمولة. السعر والدفع بينك وبين المترجم.'**
  String get intMoneyNote;

  /// No description provided for @intSend.
  ///
  /// In ar, this message translates to:
  /// **'ابعت الطلب'**
  String get intSend;

  /// No description provided for @intSent.
  ///
  /// In ar, this message translates to:
  /// **'وصل طلبك، منبلّش ندوّر هلّق.'**
  String get intSent;

  /// No description provided for @intSearching.
  ///
  /// In ar, this message translates to:
  /// **'عم ندوّر'**
  String get intSearching;

  /// No description provided for @intOffered.
  ///
  /// In ar, this message translates to:
  /// **'لقينالك مترجم'**
  String get intOffered;

  /// No description provided for @intConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'متفقين'**
  String get intConfirmed;

  /// No description provided for @intNotFound.
  ///
  /// In ar, this message translates to:
  /// **'ما لقينا'**
  String get intNotFound;

  /// No description provided for @intYourTranslator.
  ///
  /// In ar, this message translates to:
  /// **'المترجم:'**
  String get intYourTranslator;

  /// No description provided for @intConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تمام، اتفقت معو'**
  String get intConfirm;

  /// No description provided for @intFound.
  ///
  /// In ar, this message translates to:
  /// **'لقيت مترجم'**
  String get intFound;

  /// No description provided for @intNotFoundBtn.
  ///
  /// In ar, this message translates to:
  /// **'ما لقينا'**
  String get intNotFoundBtn;

  /// No description provided for @intOfferTitle.
  ///
  /// In ar, this message translates to:
  /// **'بيانات المترجم'**
  String get intOfferTitle;

  /// No description provided for @intOfferNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة للزبون'**
  String get intOfferNote;

  /// No description provided for @intOfferNoteHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: سعرو 40 يورو بالساعة، بيتصل فيك اليوم'**
  String get intOfferNoteHint;

  /// No description provided for @intOfferSend.
  ///
  /// In ar, this message translates to:
  /// **'ابعت للزبون'**
  String get intOfferSend;

  /// No description provided for @myInterpret.
  ///
  /// In ar, this message translates to:
  /// **'طلبات المترجم'**
  String get myInterpret;

  /// No description provided for @lettersTitle.
  ///
  /// In ar, this message translates to:
  /// **'رسائل جاهزة بالألماني'**
  String get lettersTitle;

  /// No description provided for @lettersTile.
  ///
  /// In ar, this message translates to:
  /// **'رسائل جاهزة بالألماني'**
  String get lettersTile;

  /// No description provided for @lettersIntro.
  ///
  /// In ar, this message translates to:
  /// **'اختار الرسالة، عبّي كم معلومة، وبتطلعلك رسالة ألمانية صحيحة. فيك تنسخها أو تبعتها إيميل أو واتساب.'**
  String get lettersIntro;

  /// No description provided for @lettersNote.
  ///
  /// In ar, this message translates to:
  /// **'هي رسائل عادية للتواصل، مو اعتراض ولا استشارة قانونية. إذا البوست فيه مهلة أو مشكلة، ابعتلنا ياه.'**
  String get lettersNote;

  /// No description provided for @lettersPreview.
  ///
  /// In ar, this message translates to:
  /// **'الرسالة بالألماني'**
  String get lettersPreview;

  /// No description provided for @lettersSubject.
  ///
  /// In ar, this message translates to:
  /// **'Betreff'**
  String get lettersSubject;

  /// No description provided for @lettersFillFirst.
  ///
  /// In ar, this message translates to:
  /// **'عبّي الخانات اللازمة لتصير الرسالة جاهزة.'**
  String get lettersFillFirst;

  /// No description provided for @lettersEmail.
  ///
  /// In ar, this message translates to:
  /// **'إيميل'**
  String get lettersEmail;

  /// No description provided for @lgSchool.
  ///
  /// In ar, this message translates to:
  /// **'المدرسة والروضة'**
  String get lgSchool;

  /// No description provided for @lgWork.
  ///
  /// In ar, this message translates to:
  /// **'الشغل'**
  String get lgWork;

  /// No description provided for @lgAppointments.
  ///
  /// In ar, this message translates to:
  /// **'المواعيد'**
  String get lgAppointments;

  /// No description provided for @lgOffices.
  ///
  /// In ar, this message translates to:
  /// **'الدوائر'**
  String get lgOffices;

  /// No description provided for @lgHome.
  ///
  /// In ar, this message translates to:
  /// **'البيت'**
  String get lgHome;

  /// No description provided for @ltSchoolSick.
  ///
  /// In ar, this message translates to:
  /// **'ابني/بنتي مريض وما رح يروح'**
  String get ltSchoolSick;

  /// No description provided for @ltSchoolExcuse.
  ///
  /// In ar, this message translates to:
  /// **'عذر غياب بعد ما رجع عالمدرسة'**
  String get ltSchoolExcuse;

  /// No description provided for @ltWorkSick.
  ///
  /// In ar, this message translates to:
  /// **'أنا مريض – إبلاغ الشغل'**
  String get ltWorkSick;

  /// No description provided for @ltCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء موعد'**
  String get ltCancel;

  /// No description provided for @ltMove.
  ///
  /// In ar, this message translates to:
  /// **'تأجيل موعد'**
  String get ltMove;

  /// No description provided for @ltRequest.
  ///
  /// In ar, this message translates to:
  /// **'طلب موعد'**
  String get ltRequest;

  /// No description provided for @ltDocs.
  ///
  /// In ar, this message translates to:
  /// **'إرسال أوراق طلبوها مني'**
  String get ltDocs;

  /// No description provided for @ltStatus.
  ///
  /// In ar, this message translates to:
  /// **'سؤال: وين صار طلبي؟'**
  String get ltStatus;

  /// No description provided for @ltRepair.
  ///
  /// In ar, this message translates to:
  /// **'في عطل بالبيت – للمؤجر'**
  String get ltRepair;

  /// No description provided for @lmSchoolSick.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «بخبركن إنو ابني/بنتي [الاسم] مريض اليوم (أو من لـ) وما بيقدر يجي عالمدرسة/الروضة. شكراً لتفهمكن.»'**
  String get lmSchoolSick;

  /// No description provided for @lmSchoolExcuse.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «برجو تعذروا غياب ابني/بنتي بهالأيام، والسبب كان مرض أو موعد دكتور أو مناسبة عائلية مهمة.»'**
  String get lmSchoolExcuse;

  /// No description provided for @lmWorkSick.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «أنا مريض من تاريخ كذا ومتوقع لحد كذا.» انتبه: لازم تخبر الشغل بنفس اليوم قبل بداية الدوام (الاتصال أحسن)، والدكتور بيبعت ورقة المرض إلكترونياً للتأمين.'**
  String get lmWorkSick;

  /// No description provided for @lmCancel.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «للأسف لازم ألغي موعدي يوم كذا الساعة كذا.» وإذا بدك: «وبطلب موعد جديد». ألغِ قبل 24 ساعة عالأقل لأنو بعض العيادات بتطلب رسوم.'**
  String get lmCancel;

  /// No description provided for @lmMove.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «ما بقدر إجي عالموعد يوم كذا، برجو تأجلوه، وبيناسبني…»'**
  String get lmMove;

  /// No description provided for @lmRequest.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «بدي موعد بخصوص كذا، وبيناسبني…»'**
  String get lmRequest;

  /// No description provided for @lmDocs.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «مرفق الأوراق اللي طلبتوها: …» لا تنسى ترفق الأوراق بالإيميل، واكتب رقم الملف إذا موجود بالبوست.'**
  String get lmDocs;

  /// No description provided for @lmStatus.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «قدّمت كذا بتاريخ كذا وما وصلني رد، برجو تخبروني وين صار الطلب.» رسالة مؤدبة، مو اعتراض.'**
  String get lmStatus;

  /// No description provided for @lmRepair.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «ببيتي في مشكلة كذا من تاريخ كذا، برجو تبعتوا حدا يصلّحها.» احتفظ بنسخة من الرسالة وصوّر العطل.'**
  String get lmRepair;

  /// No description provided for @lfYourName.
  ///
  /// In ar, this message translates to:
  /// **'اسمك الكامل (بالأحرف اللاتينية)'**
  String get lfYourName;

  /// No description provided for @lfPlace.
  ///
  /// In ar, this message translates to:
  /// **'وين؟'**
  String get lfPlace;

  /// No description provided for @lfAnrede.
  ///
  /// In ar, this message translates to:
  /// **'لمين الرسالة؟'**
  String get lfAnrede;

  /// No description provided for @lfAnredeHint.
  ///
  /// In ar, this message translates to:
  /// **'إذا ما بتعرف اسم الشخص اختار «ما بعرف الاسم»، وبتنكتب «Sehr geehrte Damen und Herren».'**
  String get lfAnredeHint;

  /// No description provided for @lfLastName.
  ///
  /// In ar, this message translates to:
  /// **'الكنية (Nachname)'**
  String get lfLastName;

  /// No description provided for @lfChild.
  ///
  /// In ar, this message translates to:
  /// **'اسم الولد'**
  String get lfChild;

  /// No description provided for @lfClass.
  ///
  /// In ar, this message translates to:
  /// **'الصف (مثلاً 3b)'**
  String get lfClass;

  /// No description provided for @lfFrom.
  ///
  /// In ar, this message translates to:
  /// **'من تاريخ'**
  String get lfFrom;

  /// No description provided for @lfTo.
  ///
  /// In ar, this message translates to:
  /// **'لتاريخ'**
  String get lfTo;

  /// No description provided for @lfReason.
  ///
  /// In ar, this message translates to:
  /// **'السبب'**
  String get lfReason;

  /// No description provided for @lfEau.
  ///
  /// In ar, this message translates to:
  /// **'الدكتور بيبعت ورقة المرض إلكترونياً (eAU)'**
  String get lfEau;

  /// No description provided for @lfDate.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get lfDate;

  /// No description provided for @lfTime.
  ///
  /// In ar, this message translates to:
  /// **'الساعة'**
  String get lfTime;

  /// No description provided for @lfPickTime.
  ///
  /// In ar, this message translates to:
  /// **'اختار الساعة'**
  String get lfPickTime;

  /// No description provided for @lfNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم الملف أو رقم الزبون (من البوست)'**
  String get lfNumber;

  /// No description provided for @lfNewOne.
  ///
  /// In ar, this message translates to:
  /// **'بدي موعد جديد'**
  String get lfNewOne;

  /// No description provided for @lfFree.
  ///
  /// In ar, this message translates to:
  /// **'أوقات بتناسبك (بالألماني إذا بتقدر، مثلاً vormittags)'**
  String get lfFree;

  /// No description provided for @lfTopic.
  ///
  /// In ar, this message translates to:
  /// **'الموضوع (بالألماني إذا بتقدر)'**
  String get lfTopic;

  /// No description provided for @lfDocs.
  ///
  /// In ar, this message translates to:
  /// **'الأوراق (كل ورقة بسطر)'**
  String get lfDocs;

  /// No description provided for @lfDocsHint.
  ///
  /// In ar, this message translates to:
  /// **'Kontoauszüge\nMietvertrag'**
  String get lfDocsHint;

  /// No description provided for @lfWhat.
  ///
  /// In ar, this message translates to:
  /// **'شو قدّمت؟ (مثلاً Antrag auf Wohngeld)'**
  String get lfWhat;

  /// No description provided for @lfAddress.
  ///
  /// In ar, this message translates to:
  /// **'عنوان البيت'**
  String get lfAddress;

  /// No description provided for @lfProblem.
  ///
  /// In ar, this message translates to:
  /// **'شو المشكلة؟ (بالألماني إذا بتقدر، مثلاً Heizung funktioniert nicht)'**
  String get lfProblem;

  /// No description provided for @loSchool.
  ///
  /// In ar, this message translates to:
  /// **'المدرسة'**
  String get loSchool;

  /// No description provided for @loKita.
  ///
  /// In ar, this message translates to:
  /// **'الروضة'**
  String get loKita;

  /// No description provided for @loNone.
  ///
  /// In ar, this message translates to:
  /// **'ما بعرف الاسم'**
  String get loNone;

  /// No description provided for @loFrau.
  ///
  /// In ar, this message translates to:
  /// **'لسيدة (Frau)'**
  String get loFrau;

  /// No description provided for @loHerr.
  ///
  /// In ar, this message translates to:
  /// **'لرجل (Herr)'**
  String get loHerr;

  /// No description provided for @loSick.
  ///
  /// In ar, this message translates to:
  /// **'مرض'**
  String get loSick;

  /// No description provided for @loDoctor.
  ///
  /// In ar, this message translates to:
  /// **'موعد دكتور'**
  String get loDoctor;

  /// No description provided for @loFamily.
  ///
  /// In ar, this message translates to:
  /// **'مناسبة عائلية مهمة'**
  String get loFamily;

  /// No description provided for @optional.
  ///
  /// In ar, this message translates to:
  /// **'اختياري'**
  String get optional;

  /// No description provided for @intDelivered.
  ///
  /// In ar, this message translates to:
  /// **'انسلّمت الترجمة'**
  String get intDelivered;

  /// No description provided for @intForTranslator.
  ///
  /// In ar, this message translates to:
  /// **'طلبك رح يروح للمترجم {name} مباشرة. السعر والدفع بينك وبينو.'**
  String intForTranslator(String name);

  /// No description provided for @intPagesCount.
  ///
  /// In ar, this message translates to:
  /// **'كم صفحة؟ (اختياري)'**
  String get intPagesCount;

  /// No description provided for @intShareConsent.
  ///
  /// In ar, this message translates to:
  /// **'بوافق إنو المترجم المؤكَّد من حلول اللي بياخد الطلب يشوف الأوراق ليعطيني سعر ويترجمها. الأوراق بتنحذف بعد {days} يوم من نهاية الطلب.'**
  String intShareConsent(int days);

  /// No description provided for @intShareConsentNamed.
  ///
  /// In ar, this message translates to:
  /// **'بوافق إنو المترجم {name} يشوف الأوراق ليعطيني سعر ويترجمها. الأوراق بتنحذف بعد {days} يوم من نهاية الطلب.'**
  String intShareConsentNamed(String name, int days);

  /// No description provided for @intTakeTitle.
  ///
  /// In ar, this message translates to:
  /// **'خود الطلب وابعت سعرك'**
  String get intTakeTitle;

  /// No description provided for @intPrice.
  ///
  /// In ar, this message translates to:
  /// **'السعر'**
  String get intPrice;

  /// No description provided for @intPriceHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: 45 يورو للصفحتين، شامل الضريبة'**
  String get intPriceHint;

  /// No description provided for @intDue.
  ///
  /// In ar, this message translates to:
  /// **'إيمتى بتسلّم'**
  String get intDue;

  /// No description provided for @intPagesShown.
  ///
  /// In ar, this message translates to:
  /// **'{n} صفحة'**
  String intPagesShown(int n);

  /// No description provided for @intWanted.
  ///
  /// In ar, this message translates to:
  /// **'الزبون طلب المترجم: {name}'**
  String intWanted(String name);

  /// No description provided for @intClientPapers.
  ///
  /// In ar, this message translates to:
  /// **'أوراق الزبون'**
  String get intClientPapers;

  /// No description provided for @intFilesDeleted.
  ///
  /// In ar, this message translates to:
  /// **'الأوراق انحذفت تلقائياً بعد نهاية الطلب.'**
  String get intFilesDeleted;

  /// No description provided for @intFilesPrivate.
  ///
  /// In ar, this message translates to:
  /// **'الأوراق بس للمترجم اللي وافق عليه الزبون. المكتب ما بيشوفها.'**
  String get intFilesPrivate;

  /// No description provided for @intPayDirect.
  ///
  /// In ar, this message translates to:
  /// **'الدفع مباشرة للمترجم وهو بيعطيك الفاتورة. حلول ما بيستلم ولا بيدفع أي مبلغ بين الزبون والمترجم.'**
  String get intPayDirect;

  /// No description provided for @intTake.
  ///
  /// In ar, this message translates to:
  /// **'خود الطلب وابعت سعر'**
  String get intTake;

  /// No description provided for @intDeliverHint.
  ///
  /// In ar, this message translates to:
  /// **'الزبون وافق. لما تخلص الترجمة ارفعها من المشبك تحت، وبيصير الطلب «انسلّمت».'**
  String get intDeliverHint;

  /// No description provided for @intDeliveredNote.
  ///
  /// In ar, this message translates to:
  /// **'نزّل الترجمة على موبايلك. كل الأوراق بتنحذف من هون بعد {days} يوم.'**
  String intDeliveredNote(int days);

  /// No description provided for @intByClient.
  ///
  /// In ar, this message translates to:
  /// **'الزبون'**
  String get intByClient;

  /// No description provided for @intByTranslator.
  ///
  /// In ar, this message translates to:
  /// **'المترجم'**
  String get intByTranslator;

  /// No description provided for @partnerViewNote.
  ///
  /// In ar, this message translates to:
  /// **'إنت شايف هالطلب كمترجم: {name}'**
  String partnerViewNote(String name);

  /// No description provided for @partnerInbox.
  ///
  /// In ar, this message translates to:
  /// **'صندوق طلباتي كمترجم'**
  String get partnerInbox;

  /// No description provided for @partnerInboxSub.
  ///
  /// In ar, this message translates to:
  /// **'هون بتوصلك طلبات الترجمة بلغاتك. بتاخد الطلب، بتبعت سعرك، والزبون بيوافق وبيتواصل معك. الاتفاق والدفع بينك وبين الزبون مباشرة.'**
  String get partnerInboxSub;

  /// No description provided for @partnerNew.
  ///
  /// In ar, this message translates to:
  /// **'طلبات جديدة'**
  String get partnerNew;

  /// No description provided for @partnerMine.
  ///
  /// In ar, this message translates to:
  /// **'طلباتي'**
  String get partnerMine;

  /// No description provided for @partnerNotApproved.
  ///
  /// In ar, this message translates to:
  /// **'الصندوق بيفتح بعد ما المكتب يوافق على تسجيلك كمترجم.'**
  String get partnerNotApproved;

  /// No description provided for @partnerTile.
  ///
  /// In ar, this message translates to:
  /// **'صندوق طلباتي كمترجم'**
  String get partnerTile;

  /// No description provided for @partnerTileSub.
  ///
  /// In ar, this message translates to:
  /// **'طلبات الترجمة الجديدة والطلبات اللي أخدتها'**
  String get partnerTileSub;

  /// No description provided for @dirAskTranslator.
  ///
  /// In ar, this message translates to:
  /// **'اطلب منو'**
  String get dirAskTranslator;

  /// No description provided for @provCity.
  ///
  /// In ar, this message translates to:
  /// **'المدينة'**
  String get provCity;

  /// No description provided for @provSworn.
  ///
  /// In ar, this message translates to:
  /// **'أنا مترجم محلَّف (بقدر صدّق الترجمة)'**
  String get provSworn;

  /// No description provided for @provSwornSub.
  ///
  /// In ar, this message translates to:
  /// **'ارفع إثبات المحلّف مع الأوراق. منتأكد من اسمك بالسجل الرسمي.'**
  String get provSwornSub;

  /// No description provided for @provFreeOffer.
  ///
  /// In ar, this message translates to:
  /// **'شريك مؤسس: التطبيق ببلاش إلك أول شهر بعد الموافقة. ما في أي دفع تلقائي، وبعدها بس إذا اتفقنا سوا. وما في أي عمولة على شغلك.'**
  String get provFreeOffer;

  /// No description provided for @intCode.
  ///
  /// In ar, this message translates to:
  /// **'عندك رمز مترجم؟'**
  String get intCode;

  /// No description provided for @intCodeUse.
  ///
  /// In ar, this message translates to:
  /// **'تمام'**
  String get intCodeUse;

  /// No description provided for @intCodeUnknown.
  ///
  /// In ar, this message translates to:
  /// **'ما لقينا مترجم بهالرمز'**
  String get intCodeUnknown;

  /// No description provided for @foundingPartner.
  ///
  /// In ar, this message translates to:
  /// **'شريك مؤسس'**
  String get foundingPartner;

  /// No description provided for @freeUntil.
  ///
  /// In ar, this message translates to:
  /// **'ببلاش لحد {date}'**
  String freeUntil(String date);

  /// No description provided for @yourCode.
  ///
  /// In ar, this message translates to:
  /// **'رمزك الخاص'**
  String get yourCode;

  /// No description provided for @inviteWhy.
  ///
  /// In ar, this message translates to:
  /// **'ابعت هالرسالة لزباينك. لما بينزّلوا التطبيق وبيكتبوا رمزك، طلبهم بيوصلك إنت مباشرة.'**
  String get inviteWhy;

  /// No description provided for @inviteSend.
  ///
  /// In ar, this message translates to:
  /// **'ابعتها واتساب'**
  String get inviteSend;

  /// No description provided for @inviteText.
  ///
  /// In ar, this message translates to:
  /// **'مرحبا 👋 صار فيك تطلب مني ترجمة أو مرافقة لموعد من تطبيق «حلول ألمانيا». نزّل التطبيق من Google Play أو App Store، افتح «اطلب مترجم» واكتب رمزي: {code}\nوبيوصلني طلبك مباشرة.\n{name}'**
  String inviteText(String name, String code);

  /// No description provided for @fromCodeCount.
  ///
  /// In ar, this message translates to:
  /// **'طلبات وصلتك باسمك أو برمزك: {n}'**
  String fromCodeCount(int n);

  /// No description provided for @share.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة'**
  String get share;

  /// No description provided for @profileNotFound.
  ///
  /// In ar, this message translates to:
  /// **'ما لقينا هالمترجم. يمكن الرابط قديم، أو لسّا ما انوافق عليه.'**
  String get profileNotFound;

  /// No description provided for @profileChecked.
  ///
  /// In ar, this message translates to:
  /// **'أوراقه مؤكَّدة من حلول'**
  String get profileChecked;

  /// No description provided for @profileAsk.
  ///
  /// In ar, this message translates to:
  /// **'اطلب منو ترجمة أو موعد'**
  String get profileAsk;

  /// No description provided for @profileShare.
  ///
  /// In ar, this message translates to:
  /// **'شارك هالمترجم مع حدا'**
  String get profileShare;

  /// No description provided for @profileShareText.
  ///
  /// In ar, this message translates to:
  /// **'بتدوّر على {kind}؟ هاد {name} على تطبيق «حلول ألمانيا»، أوراقه مؤكَّدة:\n{link}'**
  String profileShareText(String name, String kind, String link);

  /// No description provided for @inviteShare.
  ///
  /// In ar, this message translates to:
  /// **'شارك رابطك'**
  String get inviteShare;

  /// No description provided for @provLevel.
  ///
  /// In ar, this message translates to:
  /// **'مستوى الألماني عندك'**
  String get provLevel;

  /// No description provided for @provLevelNote.
  ///
  /// In ar, this message translates to:
  /// **'بيساعد الزبون يختار. إذا عندك شهادة (لغة، مدرسة هون، جامعة) فيك ترفعها مع الأوراق.'**
  String get provLevelNote;

  /// No description provided for @levelNative.
  ///
  /// In ar, this message translates to:
  /// **'لغة أم'**
  String get levelNative;

  /// No description provided for @levelDegree.
  ///
  /// In ar, this message translates to:
  /// **'دراسة جامعية بالألماني'**
  String get levelDegree;

  /// No description provided for @levelTag.
  ///
  /// In ar, this message translates to:
  /// **'ألماني {level}'**
  String levelTag(String level);

  /// No description provided for @levelSchool.
  ///
  /// In ar, this message translates to:
  /// **'خلّصت مدرسة بألمانيا'**
  String get levelSchool;

  /// No description provided for @intCertifiedHint.
  ///
  /// In ar, this message translates to:
  /// **'الزبون طالب ترجمة مصدّقة (محلّفة). إذا إنت مو محلّف، وضّحلو هالشي بالسعر قبل ما ياخدك.'**
  String get intCertifiedHint;

  /// No description provided for @setYou.
  ///
  /// In ar, this message translates to:
  /// **'إنت'**
  String get setYou;

  /// No description provided for @setWork.
  ///
  /// In ar, this message translates to:
  /// **'شغلك معنا'**
  String get setWork;

  /// No description provided for @setHelp.
  ///
  /// In ar, this message translates to:
  /// **'مساعدة وقانوني'**
  String get setHelp;

  /// No description provided for @reqWhere.
  ///
  /// In ar, this message translates to:
  /// **'كل طلب بعتّو بيطلع هون، والرد عليه بيكون جوّاه. للأسئلة العامة في «الرسائل».'**
  String get reqWhere;

  /// No description provided for @partMorning.
  ///
  /// In ar, this message translates to:
  /// **'الصبح'**
  String get partMorning;

  /// No description provided for @partMidday.
  ///
  /// In ar, this message translates to:
  /// **'الظهر'**
  String get partMidday;

  /// No description provided for @partAfternoon.
  ///
  /// In ar, this message translates to:
  /// **'بعد الظهر'**
  String get partAfternoon;

  /// No description provided for @partEvening.
  ///
  /// In ar, this message translates to:
  /// **'المسا'**
  String get partEvening;

  /// No description provided for @authTabSignIn.
  ///
  /// In ar, this message translates to:
  /// **'عندي حساب'**
  String get authTabSignIn;

  /// No description provided for @authTabSignUp.
  ///
  /// In ar, this message translates to:
  /// **'حساب جديد'**
  String get authTabSignUp;

  /// No description provided for @authIntroSignIn.
  ///
  /// In ar, this message translates to:
  /// **'ادخل بإيميلك وكلمة السر تبعك.'**
  String get authIntroSignIn;

  /// No description provided for @authIntroSignUp.
  ///
  /// In ar, this message translates to:
  /// **'اكتب إيميلك واختار كلمة سر. منبعتلك رمز من 6 أرقام على الإيميل لنتأكد إنو إلك.'**
  String get authIntroSignUp;

  /// No description provided for @authPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر'**
  String get authPassword;

  /// No description provided for @authPasswordNew.
  ///
  /// In ar, this message translates to:
  /// **'كلمة سر جديدة (8 حروف أو أكتر)'**
  String get authPasswordNew;

  /// No description provided for @authBadPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر لازم تكون 8 حروف أو أكتر.'**
  String get authBadPassword;

  /// No description provided for @authWrongPassword.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل أو كلمة السر غلط.'**
  String get authWrongPassword;

  /// No description provided for @authNotConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'حسابك لسّا ما تأكّد. بعتنالك رمز جديد على الإيميل.'**
  String get authNotConfirmed;

  /// No description provided for @authWeakPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر ضعيفة. اختار وحدة أطول.'**
  String get authWeakPassword;

  /// No description provided for @authSignInGo.
  ///
  /// In ar, this message translates to:
  /// **'ادخل'**
  String get authSignInGo;

  /// No description provided for @authSignUpGo.
  ///
  /// In ar, this message translates to:
  /// **'اعمل حساب'**
  String get authSignUpGo;

  /// No description provided for @authForgot.
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة السر؟'**
  String get authForgot;

  /// No description provided for @authForgotIntro.
  ///
  /// In ar, this message translates to:
  /// **'اكتب إيميلك، ومنبعتلك رمز لتختار كلمة سر جديدة.'**
  String get authForgotIntro;

  /// No description provided for @authResetGo.
  ///
  /// In ar, this message translates to:
  /// **'احفظ كلمة السر الجديدة'**
  String get authResetGo;

  /// No description provided for @authSignUpCodeHint.
  ///
  /// In ar, this message translates to:
  /// **'إذا كان عندك حساب من قبل، ما رح يوصلك رمز: ارجع لـ «عندي حساب».'**
  String get authSignUpCodeHint;

  /// No description provided for @authResend.
  ///
  /// In ar, this message translates to:
  /// **'ابعتلي الرمز مرة تانية'**
  String get authResend;

  /// No description provided for @authBack.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get authBack;

  /// No description provided for @dialSearch.
  ///
  /// In ar, this message translates to:
  /// **'دوّر على البلد أو الرقم (مثلاً ألمانيا أو 49)'**
  String get dialSearch;

  /// No description provided for @walletLockedSave.
  ///
  /// In ar, this message translates to:
  /// **'أوراقي انقفلت لحالها. افتحها وجرّب مرة تانية.'**
  String get walletLockedSave;

  /// No description provided for @wTabPapers.
  ///
  /// In ar, this message translates to:
  /// **'قائمة أوراقي'**
  String get wTabPapers;

  /// No description provided for @wTabNumbers.
  ///
  /// In ar, this message translates to:
  /// **'أرقامي المهمة'**
  String get wTabNumbers;

  /// No description provided for @wSettings.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات أوراقي'**
  String get wSettings;

  /// No description provided for @wdDriving.
  ///
  /// In ar, this message translates to:
  /// **'شهادة السواقة'**
  String get wdDriving;

  /// No description provided for @cardFill.
  ///
  /// In ar, this message translates to:
  /// **'عبّي أو عدّل أرقامي'**
  String get cardFill;

  /// No description provided for @provAddress.
  ///
  /// In ar, this message translates to:
  /// **'عنوان المكتب'**
  String get provAddress;

  /// No description provided for @provAddressHint.
  ///
  /// In ar, this message translates to:
  /// **'إذا عندك مكتب: الشارع والرقم والمدينة'**
  String get provAddressHint;

  /// No description provided for @mfaSetupTitle.
  ///
  /// In ar, this message translates to:
  /// **'دخول الموظفين بخطوتين'**
  String get mfaSetupTitle;

  /// No description provided for @mfaSetupIntro.
  ///
  /// In ar, this message translates to:
  /// **'لتحمي أوراق الزبائن، لوحة المكتب بدها رمز تاني فوق كلمة السر. نزّل تطبيق رموز ببلاش (Google Authenticator أو Microsoft Authenticator)، وبعدين اكبس «فعّل».'**
  String get mfaSetupIntro;

  /// No description provided for @mfaStart.
  ///
  /// In ar, this message translates to:
  /// **'فعّل'**
  String get mfaStart;

  /// No description provided for @mfaTitle.
  ///
  /// In ar, this message translates to:
  /// **'الرمز من تطبيق الرموز'**
  String get mfaTitle;

  /// No description provided for @mfaIntro.
  ///
  /// In ar, this message translates to:
  /// **'افتح تطبيق الرموز، واكتب الرمز يلي بيبيّن جنب «Hulul».'**
  String get mfaIntro;

  /// No description provided for @mfaStep1.
  ///
  /// In ar, this message translates to:
  /// **'1. ضيف حلول لتطبيق الرموز:'**
  String get mfaStep1;

  /// No description provided for @mfaOpenApp.
  ///
  /// In ar, this message translates to:
  /// **'افتح بتطبيق الرموز (على نفس الموبايل)'**
  String get mfaOpenApp;

  /// No description provided for @mfaOrKey.
  ///
  /// In ar, this message translates to:
  /// **'أو امسح الكود من موبايل تاني، أو اكتب هالمفتاح بتطبيق الرموز:'**
  String get mfaOrKey;

  /// No description provided for @mfaStep2.
  ///
  /// In ar, this message translates to:
  /// **'2. اكتب الرمز يلي طلع بتطبيق الرموز:'**
  String get mfaStep2;

  /// No description provided for @mfaCode.
  ///
  /// In ar, this message translates to:
  /// **'الرمز (6 أرقام)'**
  String get mfaCode;

  /// No description provided for @mfaWrong.
  ///
  /// In ar, this message translates to:
  /// **'الرمز غلط أو خلص وقتو. استنى رمز جديد بالتطبيق وجرّب.'**
  String get mfaWrong;

  /// No description provided for @cardFinanzamt.
  ///
  /// In ar, this message translates to:
  /// **'اسم الفينانز أمت (إذا بتعرفو)'**
  String get cardFinanzamt;

  /// No description provided for @cardBankName.
  ///
  /// In ar, this message translates to:
  /// **'اسم البنك'**
  String get cardBankName;

  /// No description provided for @cardBic.
  ///
  /// In ar, this message translates to:
  /// **'رمز البنك BIC (إذا موجود)'**
  String get cardBic;

  /// No description provided for @cardJobcenter.
  ///
  /// In ar, this message translates to:
  /// **'أي جوب سنتر'**
  String get cardJobcenter;

  /// No description provided for @cardFamilienkasse.
  ///
  /// In ar, this message translates to:
  /// **'أي فاميلين كاسه'**
  String get cardFamilienkasse;

  /// No description provided for @cardWohngeldstelle.
  ///
  /// In ar, this message translates to:
  /// **'مكتب الفونغيلد (المدينة)'**
  String get cardWohngeldstelle;

  /// No description provided for @cardAbhName.
  ///
  /// In ar, this message translates to:
  /// **'أي دائرة أجانب (المدينة)'**
  String get cardAbhName;

  /// No description provided for @cgPersonal.
  ///
  /// In ar, this message translates to:
  /// **'معلوماتي الشخصية'**
  String get cgPersonal;

  /// No description provided for @cgHealth.
  ///
  /// In ar, this message translates to:
  /// **'التأمين الصحي'**
  String get cgHealth;

  /// No description provided for @cgBank.
  ///
  /// In ar, this message translates to:
  /// **'البنك'**
  String get cgBank;

  /// No description provided for @cgTax.
  ///
  /// In ar, this message translates to:
  /// **'الضريبة'**
  String get cgTax;

  /// No description provided for @cgPension.
  ///
  /// In ar, this message translates to:
  /// **'التقاعد'**
  String get cgPension;

  /// No description provided for @cgJobcenter.
  ///
  /// In ar, this message translates to:
  /// **'الجوب سنتر'**
  String get cgJobcenter;

  /// No description provided for @cgKindergeld.
  ///
  /// In ar, this message translates to:
  /// **'الكيندرغيلد'**
  String get cgKindergeld;

  /// No description provided for @cgWohngeld.
  ///
  /// In ar, this message translates to:
  /// **'الفونغيلد'**
  String get cgWohngeld;

  /// No description provided for @cgResidence.
  ///
  /// In ar, this message translates to:
  /// **'دائرة الأجانب'**
  String get cgResidence;

  /// No description provided for @cardAddMore.
  ///
  /// In ar, this message translates to:
  /// **'لسّا فيك تضيف:'**
  String get cardAddMore;

  /// No description provided for @cardCopyGroup.
  ///
  /// In ar, this message translates to:
  /// **'انسخ هالقسم بالألماني'**
  String get cardCopyGroup;

  /// No description provided for @cardNeedsName.
  ///
  /// In ar, this message translates to:
  /// **'اكتب {name} كمان، بلاه ما حدا بيعرف لوين بيخص الرقم.'**
  String cardNeedsName(String name);

  /// No description provided for @cardMissingName.
  ///
  /// In ar, this message translates to:
  /// **'ناقص: {names}. اكبس لتكمّل.'**
  String cardMissingName(String names);

  /// No description provided for @accountPassword.
  ///
  /// In ar, this message translates to:
  /// **'غيّر كلمة السر'**
  String get accountPassword;

  /// No description provided for @accountPasswordTitle.
  ///
  /// In ar, this message translates to:
  /// **'كلمة سر جديدة'**
  String get accountPasswordTitle;

  /// No description provided for @accountPasswordAgain.
  ///
  /// In ar, this message translates to:
  /// **'اكتبها مرة تانية'**
  String get accountPasswordAgain;

  /// No description provided for @accountPasswordMismatch.
  ///
  /// In ar, this message translates to:
  /// **'الكلمتين مو متل بعض.'**
  String get accountPasswordMismatch;

  /// No description provided for @accountPasswordShort.
  ///
  /// In ar, this message translates to:
  /// **'لازم 8 حروف أو أكتر.'**
  String get accountPasswordShort;

  /// No description provided for @accountPasswordDone.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت كلمة السر ✓'**
  String get accountPasswordDone;

  /// No description provided for @accountPasswordFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما زبط. جرّب كمان مرة أو اختار كلمة سر تانية.'**
  String get accountPasswordFailed;

  /// No description provided for @close.
  ///
  /// In ar, this message translates to:
  /// **'سكّر'**
  String get close;

  /// No description provided for @wdAnmeldung.
  ///
  /// In ar, this message translates to:
  /// **'ورقة تسجيل السكن (الملدنة)'**
  String get wdAnmeldung;

  /// No description provided for @wdSocial.
  ///
  /// In ar, this message translates to:
  /// **'رقم الضمان الاجتماعي'**
  String get wdSocial;

  /// No description provided for @wdWork.
  ///
  /// In ar, this message translates to:
  /// **'عقد الشغل'**
  String get wdWork;

  /// No description provided for @wdRent.
  ///
  /// In ar, this message translates to:
  /// **'عقد البيت'**
  String get wdRent;

  /// No description provided for @wdLanguage.
  ///
  /// In ar, this message translates to:
  /// **'شهادة اللغة'**
  String get wdLanguage;

  /// No description provided for @wdDegree.
  ///
  /// In ar, this message translates to:
  /// **'شهادة جامعة أو معادلة'**
  String get wdDegree;

  /// No description provided for @wdBescheid.
  ///
  /// In ar, this message translates to:
  /// **'قرار من دائرة'**
  String get wdBescheid;

  /// No description provided for @wdVaccination.
  ///
  /// In ar, this message translates to:
  /// **'دفتر التطعيم'**
  String get wdVaccination;

  /// No description provided for @wdVollmacht.
  ///
  /// In ar, this message translates to:
  /// **'وكالة'**
  String get wdVollmacht;

  /// No description provided for @secWork.
  ///
  /// In ar, this message translates to:
  /// **'الشغل والبيت'**
  String get secWork;

  /// No description provided for @wdTitle.
  ///
  /// In ar, this message translates to:
  /// **'اسم الورقة'**
  String get wdTitle;

  /// No description provided for @wdTitleHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: عقد الكهربا'**
  String get wdTitleHint;

  /// No description provided for @wdTitleNeeded.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم الورقة.'**
  String get wdTitleNeeded;

  /// No description provided for @walletPick.
  ///
  /// In ar, this message translates to:
  /// **'شو بدك تعبّي؟'**
  String get walletPick;

  /// No description provided for @walletPickSub.
  ///
  /// In ar, this message translates to:
  /// **'اختار ورقة. كل ما تعبّي وحدة، بتطلع من القائمة.'**
  String get walletPickSub;

  /// No description provided for @walletPickOther.
  ///
  /// In ar, this message translates to:
  /// **'ورقة تانية، سمّيها إنت'**
  String get walletPickOther;

  /// No description provided for @walletFilled.
  ///
  /// In ar, this message translates to:
  /// **'الأوراق اللي عبّيتها'**
  String get walletFilled;

  /// No description provided for @walletNoneYet.
  ///
  /// In ar, this message translates to:
  /// **'لسّا ما عبّيت ولا ورقة لهالشخص.'**
  String get walletNoneYet;

  /// No description provided for @famAddShort.
  ///
  /// In ar, this message translates to:
  /// **'ضيف شخص'**
  String get famAddShort;

  /// No description provided for @famEditShort.
  ///
  /// In ar, this message translates to:
  /// **'عدّل'**
  String get famEditShort;

  /// No description provided for @shareOffice.
  ///
  /// In ar, this message translates to:
  /// **'ابعت للمكتب'**
  String get shareOffice;

  /// No description provided for @shareTitle.
  ///
  /// In ar, this message translates to:
  /// **'شو بدك تبعت لمكتب حلول؟'**
  String get shareTitle;

  /// No description provided for @shareNote.
  ///
  /// In ar, this message translates to:
  /// **'بتنبعت لمكتب حلول بس، مشان يتواصلوا معك أسرع ويعبّولك الطلبات. ما حدا غيرهم بيشوفها.'**
  String get shareNote;

  /// No description provided for @shareNumbers.
  ///
  /// In ar, this message translates to:
  /// **'الأرقام المهمة'**
  String get shareNumbers;

  /// No description provided for @sharePhotos.
  ///
  /// In ar, this message translates to:
  /// **'مع الصور'**
  String get sharePhotos;

  /// No description provided for @shareSend.
  ///
  /// In ar, this message translates to:
  /// **'ابعت'**
  String get shareSend;

  /// No description provided for @shareSent.
  ///
  /// In ar, this message translates to:
  /// **'انبعتت للمكتب ✓ بتلاقيها بطلباتك.'**
  String get shareSent;

  /// No description provided for @shareNothing.
  ///
  /// In ar, this message translates to:
  /// **'اختار شي واحد عالأقل.'**
  String get shareNothing;

  /// No description provided for @shareFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما انبعتت. جرّب كمان مرة.'**
  String get shareFailed;

  /// No description provided for @shareNeedsAccount.
  ///
  /// In ar, this message translates to:
  /// **'لازم تفوت عحسابك أول.'**
  String get shareNeedsAccount;

  /// No description provided for @shareHead.
  ///
  /// In ar, this message translates to:
  /// **'معلومات {name} للمكتب'**
  String shareHead(Object name);

  /// No description provided for @reqOpen.
  ///
  /// In ar, this message translates to:
  /// **'وصل للمكتب'**
  String get reqOpen;

  /// No description provided for @reqDoneShort.
  ///
  /// In ar, this message translates to:
  /// **'خلص ✓'**
  String get reqDoneShort;

  /// No description provided for @reqMarkDone.
  ///
  /// In ar, this message translates to:
  /// **'خلّص الطلب ✓'**
  String get reqMarkDone;

  /// No description provided for @reqReopen.
  ///
  /// In ar, this message translates to:
  /// **'رجّعو مفتوح'**
  String get reqReopen;

  /// No description provided for @reqDoneLine.
  ///
  /// In ar, this message translates to:
  /// **'خلص الطلب ✓'**
  String get reqDoneLine;

  /// No description provided for @reqReopenLine.
  ///
  /// In ar, this message translates to:
  /// **'رجع الطلب مفتوح'**
  String get reqReopenLine;

  /// No description provided for @offerTitle.
  ///
  /// In ar, this message translates to:
  /// **'سعر من مكتب حلول'**
  String get offerTitle;

  /// No description provided for @offerStartNote.
  ///
  /// In ar, this message translates to:
  /// **'بعد الموافقة والدفع منبلّش الشغل.'**
  String get offerStartNote;

  /// No description provided for @offerPayOnline.
  ///
  /// In ar, this message translates to:
  /// **'ادفع وبلّشوا فوراً'**
  String get offerPayOnline;

  /// No description provided for @offerPayOffice.
  ///
  /// In ar, this message translates to:
  /// **'بدفع بالمكتب'**
  String get offerPayOffice;

  /// No description provided for @offerNo.
  ///
  /// In ar, this message translates to:
  /// **'لا، شكراً'**
  String get offerNo;

  /// No description provided for @answerOnline.
  ///
  /// In ar, this message translates to:
  /// **'موافقة – الدفع أونلاين'**
  String get answerOnline;

  /// No description provided for @answerNo.
  ///
  /// In ar, this message translates to:
  /// **'ما في موافقة هالمرة'**
  String get answerNo;

  /// No description provided for @offerPaid.
  ///
  /// In ar, this message translates to:
  /// **'انبعت الدفع ✓ منبلّش الشغل.'**
  String get offerPaid;

  /// No description provided for @offerPayNow.
  ///
  /// In ar, this message translates to:
  /// **'ادفع هلّق'**
  String get offerPayNow;

  /// No description provided for @offerAtOffice.
  ///
  /// In ar, this message translates to:
  /// **'بتدفع بالمكتب وقت ما تجي.'**
  String get offerAtOffice;

  /// No description provided for @offerWaiting.
  ///
  /// In ar, this message translates to:
  /// **'لسّا الزبون ما رد.'**
  String get offerWaiting;

  /// No description provided for @offerSend.
  ///
  /// In ar, this message translates to:
  /// **'ابعت سعر'**
  String get offerSend;

  /// No description provided for @offerAmount.
  ///
  /// In ar, this message translates to:
  /// **'السعر باليورو'**
  String get offerAmount;

  /// No description provided for @offerWhat.
  ///
  /// In ar, this message translates to:
  /// **'شو بيشمل السعر؟'**
  String get offerWhat;

  /// No description provided for @offerWhatHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: تعبئة طلب الكيندرغلد وإرسالو'**
  String get offerWhatHint;

  /// No description provided for @offerAmountBad.
  ///
  /// In ar, this message translates to:
  /// **'اكتب سعر صحيح، مثلاً 40'**
  String get offerAmountBad;

  /// No description provided for @offerSent.
  ///
  /// In ar, this message translates to:
  /// **'انبعت السعر ✓'**
  String get offerSent;

  /// No description provided for @vmTitle.
  ///
  /// In ar, this message translates to:
  /// **'وكالة للمكتب'**
  String get vmTitle;

  /// No description provided for @vmIntro.
  ///
  /// In ar, this message translates to:
  /// **'وكالة وحدة شاملة: مكتب حلول بيقدر يتواصل باسمك مع الدوائر والمكاتب بكل ألمانيا ليسأل وياخد معلومات وبيانات عنك (متل وين وصل ملفك وكشف الملف)، ويبعت أوراق ويستلم ردود ويحجز مواعيد. هاد مو تمثيل قانوني: ما منقدّم اعتراض ولا دعوى ولا منروح محكمة. القرارات والمبالغ بتضل إلك إنت، وبتقدر تلغي الوكالة بأي وقت.'**
  String get vmIntro;

  /// No description provided for @vmName.
  ///
  /// In ar, this message translates to:
  /// **'اسمك الكامل (متل الإقامة)'**
  String get vmName;

  /// No description provided for @vmAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان الكامل'**
  String get vmAddress;

  /// No description provided for @vmScope.
  ///
  /// In ar, this message translates to:
  /// **'شو بتشمل؟'**
  String get vmScope;

  /// No description provided for @vmPlace.
  ///
  /// In ar, this message translates to:
  /// **'مكان التوقيع (المدينة)'**
  String get vmPlace;

  /// No description provided for @vmSign.
  ///
  /// In ar, this message translates to:
  /// **'وقّع هون بإصبعك'**
  String get vmSign;

  /// No description provided for @vmSignAgain.
  ///
  /// In ar, this message translates to:
  /// **'امسح ووقّع من جديد'**
  String get vmSignAgain;

  /// No description provided for @vmNote.
  ///
  /// In ar, this message translates to:
  /// **'بتنبعت كـ PDF لمكتب حلول جوّا طلبك، وبتنحفظ نسخة بأوراقك إذا كانت مفتوحة. وكالة وحدة بتكفي لكل الخدمات.'**
  String get vmNote;

  /// No description provided for @vmSend.
  ///
  /// In ar, this message translates to:
  /// **'وقّع وابعت للمكتب'**
  String get vmSend;

  /// No description provided for @vmPreview.
  ///
  /// In ar, this message translates to:
  /// **'شوف الورقة قبل'**
  String get vmPreview;

  /// No description provided for @vmFillFirst.
  ///
  /// In ar, this message translates to:
  /// **'عبّي الاسم وتاريخ الميلاد والعنوان الكامل أول شي.'**
  String get vmFillFirst;

  /// No description provided for @vmSignFirst.
  ///
  /// In ar, this message translates to:
  /// **'وقّع بالمربع أول.'**
  String get vmSignFirst;

  /// No description provided for @vmSent.
  ///
  /// In ar, this message translates to:
  /// **'انبعتت الوكالة للمكتب ✓'**
  String get vmSent;

  /// No description provided for @vmChatText.
  ///
  /// In ar, this message translates to:
  /// **'هي الوكالة موقّعة.'**
  String get vmChatText;

  /// No description provided for @vmTile.
  ///
  /// In ar, this message translates to:
  /// **'وكالة للمكتب'**
  String get vmTile;

  /// No description provided for @soon.
  ///
  /// In ar, this message translates to:
  /// **'قريباً'**
  String get soon;

  /// No description provided for @payAtOfficeOnly.
  ///
  /// In ar, this message translates to:
  /// **'بتدفع بالمكتب يوم الموعد.'**
  String get payAtOfficeOnly;

  /// No description provided for @payNoteOffice.
  ///
  /// In ar, this message translates to:
  /// **'الموعد بينحفظ هلّق، والدفع بالمكتب. إذا ما فيك تجي، خبّرنا بأقرب وقت.'**
  String get payNoteOffice;

  /// No description provided for @bookOnly.
  ///
  /// In ar, this message translates to:
  /// **'احجز'**
  String get bookOnly;

  /// No description provided for @offerAccept.
  ///
  /// In ar, this message translates to:
  /// **'موافق، بجي عالمكتب'**
  String get offerAccept;

  /// No description provided for @answerYes.
  ///
  /// In ar, this message translates to:
  /// **'موافقة ✓ الدفع بالمكتب'**
  String get answerYes;

  /// No description provided for @provTerms.
  ///
  /// In ar, this message translates to:
  /// **'قريت شروط الشراكة وبوافق عليها.'**
  String get provTerms;

  /// No description provided for @provTermsRead.
  ///
  /// In ar, this message translates to:
  /// **'اقرأ شروط الشراكة'**
  String get provTermsRead;

  /// No description provided for @provTermsTitle.
  ///
  /// In ar, this message translates to:
  /// **'شروط الشراكة'**
  String get provTermsTitle;

  /// No description provided for @provTermsShort.
  ///
  /// In ar, this message translates to:
  /// **'بالمختصر:\n• حلول بس بيوصلك بالزبون. الاتفاق والسعر والفاتورة بينك وبين الزبون مباشرة.\n• ولا يورو من الزبون بيمر بحلول.\n• الترجمة المحلّفة بس إذا إنت محلّف رسمياً.\n• أوراق الزبون بتستعملها بس للطلب، وبتحذفها بعد 30 يوم عالأكتر.\n• إنت مسؤول عن جودة شغلك.\n• أي تغيير بالشروط منخبّرك فيه قبل 15 يوم.\nالنص الكامل الملزم بالألماني تحت.'**
  String get provTermsShort;

  /// No description provided for @inboxClear.
  ///
  /// In ar, this message translates to:
  /// **'امسح الكل'**
  String get inboxClear;

  /// No description provided for @inboxClearQ.
  ///
  /// In ar, this message translates to:
  /// **'بدك تمسح كل الإشعارات؟ الطلبات نفسها ما بتنحذف.'**
  String get inboxClearQ;

  /// No description provided for @lgContracts.
  ///
  /// In ar, this message translates to:
  /// **'العقود والاشتراكات'**
  String get lgContracts;

  /// No description provided for @ltKuendigung.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء عقد'**
  String get ltKuendigung;

  /// No description provided for @ltWiderruf.
  ///
  /// In ar, this message translates to:
  /// **'تراجع عن عقد خلال 14 يوم'**
  String get ltWiderruf;

  /// No description provided for @ltAddress.
  ///
  /// In ar, this message translates to:
  /// **'غيّرت عنواني – خبّر الدوائر والشركات'**
  String get ltAddress;

  /// No description provided for @ltDeadline.
  ///
  /// In ar, this message translates to:
  /// **'بدي مهلة أطول لأبعت الأوراق'**
  String get ltDeadline;

  /// No description provided for @ltCertificate.
  ///
  /// In ar, this message translates to:
  /// **'بدي ورقة رسمية'**
  String get ltCertificate;

  /// No description provided for @lmKuendigung.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «بلغي عقدي بأقرب موعد مسموح، وبرجو تأكدولي الإلغاء كتابياً.» ما في داعي تكتب سبب، وإذا ما بتعرف مدة الإلغاء، الرسالة بتقول «بأقرب موعد مسموح». الشركات لازم يكون عندها زر إلغاء بموقعها (Kündigungsbutton)، وكمان فيك تبعتها إيميل أو بالبريد. احتفظ بإثبات إنك بعتها.'**
  String get lmKuendigung;

  /// No description provided for @lmWiderruf.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «بتراجع عن العقد يلي عملتو بتاريخ كذا.» بيمشي عادةً خلال 14 يوم إذا العقد انعمل أونلاين أو بالتلفون أو عالباب، مو بالمحل. شوف بالعقد قديش مدة التراجع وابعت بسرعة.'**
  String get lmWiderruf;

  /// No description provided for @lmAddress.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «من تاريخ كذا صار عنواني الجديد كذا، برجو تغيّروه عندكن.» ابعتها للجوب سنتر، صندوق العائلة، التأمين، البنك، الكهربا… وما تنسى تسجّل عنوانك الجديد بالبلدية (Anmeldung) خلال أسبوعين.'**
  String get lmAddress;

  /// No description provided for @lmDeadline.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «طلبتو مني أوراق لحد تاريخ كذا، وما بقدر جيبها بالوقت، برجو تعطوني مهلة أطول.» ابعتها قبل ما تخلص المهلة. هي رسالة طلب، مو اعتراض. إذا البوست فيه قرار أو رفض، ابعتلنا ياه.'**
  String get lmDeadline;

  /// No description provided for @lmCertificate.
  ///
  /// In ar, this message translates to:
  /// **'معناها: «برجو تعطوني ورقة كذا، لأني محتاجها لـ…» مثلاً من المؤجر (Mietbescheinigung)، من الشغل (Arbeitsbescheinigung)، أو من المدرسة (Schulbescheinigung).'**
  String get lmCertificate;

  /// No description provided for @lfContract.
  ///
  /// In ar, this message translates to:
  /// **'شو بدك تلغي؟'**
  String get lfContract;

  /// No description provided for @lfContractWhat.
  ///
  /// In ar, this message translates to:
  /// **'شو العقد؟ (اسم الشركة أو الشي، مثلاً Vodafone)'**
  String get lfContractWhat;

  /// No description provided for @lfMyAddress.
  ///
  /// In ar, this message translates to:
  /// **'عنوانك (الشارع ورقم البيت، الرمز البريدي والمدينة)'**
  String get lfMyAddress;

  /// No description provided for @lfAddressHint.
  ///
  /// In ar, this message translates to:
  /// **'Musterstraße 1, 04109 Leipzig'**
  String get lfAddressHint;

  /// No description provided for @lfWhen.
  ///
  /// In ar, this message translates to:
  /// **'إيمتى ينتهي؟'**
  String get lfWhen;

  /// No description provided for @lfEndDate.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ يلي بدك ينتهي فيه'**
  String get lfEndDate;

  /// No description provided for @lfKeepNumber.
  ///
  /// In ar, this message translates to:
  /// **'بدي آخد رقمي لشركة جديدة'**
  String get lfKeepNumber;

  /// No description provided for @lfMeter.
  ///
  /// In ar, this message translates to:
  /// **'رقم العداد وقراءته (إذا عم تنقل)'**
  String get lfMeter;

  /// No description provided for @lfIban.
  ///
  /// In ar, this message translates to:
  /// **'الآيبان تبع حسابك الجديد (ليرجعولك الباقي)'**
  String get lfIban;

  /// No description provided for @lfSepa.
  ///
  /// In ar, this message translates to:
  /// **'وقّفوا سحب المبالغ من حسابي بعد ما ينتهي العقد'**
  String get lfSepa;

  /// No description provided for @lfNewAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان الجديد'**
  String get lfNewAddress;

  /// No description provided for @lfOldAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان القديم'**
  String get lfOldAddress;

  /// No description provided for @lfDeadline.
  ///
  /// In ar, this message translates to:
  /// **'المهلة يلي بالبوست (لحد إيمتى)'**
  String get lfDeadline;

  /// No description provided for @lfUntil.
  ///
  /// In ar, this message translates to:
  /// **'لحد إيمتى بدك المهلة؟'**
  String get lfUntil;

  /// No description provided for @lfWhy.
  ///
  /// In ar, this message translates to:
  /// **'السبب (بالألماني إذا بتقدر، مثلاً ich auf einen Termin warte)'**
  String get lfWhy;

  /// No description provided for @lfCertWhat.
  ///
  /// In ar, this message translates to:
  /// **'شو الورقة؟ (بالألماني)'**
  String get lfCertWhat;

  /// No description provided for @lfCertHint.
  ///
  /// In ar, this message translates to:
  /// **'Mietbescheinigung'**
  String get lfCertHint;

  /// No description provided for @lfPurpose.
  ///
  /// In ar, this message translates to:
  /// **'لشو بدك ياها؟ (مثلاً das Jobcenter)'**
  String get lfPurpose;

  /// No description provided for @loPhone.
  ///
  /// In ar, this message translates to:
  /// **'موبايل'**
  String get loPhone;

  /// No description provided for @loInternet.
  ///
  /// In ar, this message translates to:
  /// **'إنترنت وتلفون البيت'**
  String get loInternet;

  /// No description provided for @loEnergy.
  ///
  /// In ar, this message translates to:
  /// **'كهربا أو غاز'**
  String get loEnergy;

  /// No description provided for @loGym.
  ///
  /// In ar, this message translates to:
  /// **'نادي رياضي'**
  String get loGym;

  /// No description provided for @loInsurance.
  ///
  /// In ar, this message translates to:
  /// **'تأمين'**
  String get loInsurance;

  /// No description provided for @loSubscription.
  ///
  /// In ar, this message translates to:
  /// **'اشتراك (جريدة، ستريمنغ…)'**
  String get loSubscription;

  /// No description provided for @loFlat.
  ///
  /// In ar, this message translates to:
  /// **'البيت (عقد الإيجار)'**
  String get loFlat;

  /// No description provided for @loJob.
  ///
  /// In ar, this message translates to:
  /// **'الشغل'**
  String get loJob;

  /// No description provided for @loBank.
  ///
  /// In ar, this message translates to:
  /// **'حساب بنك'**
  String get loBank;

  /// No description provided for @loClub.
  ///
  /// In ar, this message translates to:
  /// **'جمعية أو نادي'**
  String get loClub;

  /// No description provided for @loOtherContract.
  ///
  /// In ar, this message translates to:
  /// **'شي تاني'**
  String get loOtherContract;

  /// No description provided for @loWhenNext.
  ///
  /// In ar, this message translates to:
  /// **'بأقرب وقت مسموح'**
  String get loWhenNext;

  /// No description provided for @loWhenDate.
  ///
  /// In ar, this message translates to:
  /// **'بتاريخ معيّن'**
  String get loWhenDate;

  /// No description provided for @lwPaperFlat.
  ///
  /// In ar, this message translates to:
  /// **'انتبه: إلغاء عقد البيت لازم يكون عالورق وموقّع بإيدك (وبإيد كل يلي موقّعين عالعقد). إيميل أو واتساب ما بيمشي. اطبع الـPDF ووقّع، وابعتها بالبريد المسجّل (Einschreiben) أو سلّمها بإيدك وخود توقيع إنها وصلت.'**
  String get lwPaperFlat;

  /// No description provided for @lwPaperJob.
  ///
  /// In ar, this message translates to:
  /// **'انتبه: الاستقالة من الشغل لازم تكون عالورق وموقّعة بإيدك. إيميل أو واتساب ما بيمشي. اطبع الـPDF ووقّع وسلّمها. وسجّل بسرعة بمكتب العمل (Agentur für Arbeit) إنك عم تدوّر شغل.'**
  String get lwPaperJob;

  /// No description provided for @lettersPdf.
  ///
  /// In ar, this message translates to:
  /// **'PDF للطباعة'**
  String get lettersPdf;

  /// No description provided for @rateAsk.
  ///
  /// In ar, this message translates to:
  /// **'كيف كانت خدمتنا؟'**
  String get rateAsk;

  /// No description provided for @rateThanks.
  ///
  /// In ar, this message translates to:
  /// **'شكراً لرأيك 🙏'**
  String get rateThanks;

  /// No description provided for @rateGotUp.
  ///
  /// In ar, this message translates to:
  /// **'الزبون كان مبسوط 👍'**
  String get rateGotUp;

  /// No description provided for @rateGotDown.
  ///
  /// In ar, this message translates to:
  /// **'الزبون مو مبسوط 👎 – تواصل معو'**
  String get rateGotDown;

  /// No description provided for @inboxAll.
  ///
  /// In ar, this message translates to:
  /// **'رسائلي'**
  String get inboxAll;

  /// No description provided for @inboxOfficeSub.
  ///
  /// In ar, this message translates to:
  /// **'اسألنا أي شي، منرد عليك هون'**
  String get inboxOfficeSub;

  /// No description provided for @inboxRequests.
  ///
  /// In ar, this message translates to:
  /// **'محادثات طلباتك'**
  String get inboxRequests;

  /// No description provided for @inboxNewAnswer.
  ///
  /// In ar, this message translates to:
  /// **'رد جديد'**
  String get inboxNewAnswer;

  /// No description provided for @vmScopeAll.
  ///
  /// In ar, this message translates to:
  /// **'كل الدوائر والأمور الإدارية، بكل ألمانيا'**
  String get vmScopeAll;

  /// No description provided for @vmScopeAllText.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: الجوب سنتر ومكتب العمل، صندوق العائلة (الكندر جيلد)، دائرة الأجانب والتجنيس، البلدية، السوسيال ودعم الإيجار، التأمين الصحي والتقاعد، المالية، المدارس والروضات، والمؤجر وشركات الكهربا والتلفون. بتمشي كمان إذا كانت الدائرة بمدينة تانية متل برلين أو إيرفورت.'**
  String get vmScopeAllText;

  /// No description provided for @bkTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخة احتياطية لأوراقك'**
  String get bkTitle;

  /// No description provided for @bkNote.
  ///
  /// In ar, this message translates to:
  /// **'إذا غيّرت موبايلك أو ضاع، أوراقك بتروح. احفظ نسخة مقفولة بكلمة سر عندك إنت: بالدرايف، أو ابعتها لحالك عالواتساب. حلول ما بيشوفها.'**
  String get bkNote;

  /// No description provided for @bkSave.
  ///
  /// In ar, this message translates to:
  /// **'احفظ نسخة'**
  String get bkSave;

  /// No description provided for @bkRestore.
  ///
  /// In ar, this message translates to:
  /// **'رجّع نسخة'**
  String get bkRestore;

  /// No description provided for @bkPw.
  ///
  /// In ar, this message translates to:
  /// **'كلمة سر النسخة'**
  String get bkPw;

  /// No description provided for @bkPwWarn.
  ///
  /// In ar, this message translates to:
  /// **'احفظ كلمة السر منيح. إذا نسيتها، ما حدا بيقدر يفتح النسخة، ولا حتى حلول.'**
  String get bkPwWarn;

  /// No description provided for @bkWorking.
  ///
  /// In ar, this message translates to:
  /// **'لحظة، عم نجهّز...'**
  String get bkWorking;

  /// No description provided for @bkFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما زبطت. جرّب كمان مرة.'**
  String get bkFailed;

  /// No description provided for @bkWrongPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر غلط.'**
  String get bkWrongPassword;

  /// No description provided for @bkNotBackup.
  ///
  /// In ar, this message translates to:
  /// **'هالملف مو نسخة من حلول.'**
  String get bkNotBackup;

  /// No description provided for @bkRestored.
  ///
  /// In ar, this message translates to:
  /// **'رجعت {n} ورقة ✓'**
  String bkRestored(Object n);

  /// No description provided for @trTitle.
  ///
  /// In ar, this message translates to:
  /// **'اطلب مترجم'**
  String get trTitle;

  /// No description provided for @trIntro.
  ///
  /// In ar, this message translates to:
  /// **'اختار المترجم المناسب إلك وتواصل معو مباشرة. الاتفاق على الموعد والسعر بيكون بينك وبينو.'**
  String get trIntro;

  /// No description provided for @trSearch.
  ///
  /// In ar, this message translates to:
  /// **'دوّر بالمدينة أو الرمز البريدي'**
  String get trSearch;

  /// No description provided for @trSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: Leipzig أو 04315'**
  String get trSearchHint;

  /// No description provided for @trNone.
  ///
  /// In ar, this message translates to:
  /// **'لسّا ما في مترجمين مسجّلين. مكتب حلول عم يضيفهن قريباً.'**
  String get trNone;

  /// No description provided for @trNoMatch.
  ///
  /// In ar, this message translates to:
  /// **'ما لقينا مترجم بهالمدينة أو هالرقم. جرّب مدينة قريبة، أو خلّي المكتب يدوّرلك.'**
  String get trNoMatch;

  /// No description provided for @trAskOffice.
  ///
  /// In ar, this message translates to:
  /// **'ما لقيت مترجم؟ خلّي مكتب حلول يدوّرلك'**
  String get trAskOffice;

  /// No description provided for @winNoon.
  ///
  /// In ar, this message translates to:
  /// **'الظهر'**
  String get winNoon;

  /// No description provided for @arrDoc.
  ///
  /// In ar, this message translates to:
  /// **'في ورقة بتخص الموعد؟ (بوست من الشرطة أو المحكمة أو من جهة رسمية)'**
  String get arrDoc;

  /// No description provided for @docNote.
  ///
  /// In ar, this message translates to:
  /// **'إذا عندك ورقة، صوّرها أو ارفعها حتى يعرف المختص شو القصة من أول موعد.'**
  String get docNote;

  /// No description provided for @docUpload.
  ///
  /// In ar, this message translates to:
  /// **'صوّر الورقة أو ارفعها'**
  String get docUpload;

  /// No description provided for @docFileMissing.
  ///
  /// In ar, this message translates to:
  /// **'صوّر الورقة أو ارفعها، أو اختار «رح ابعتها بعدين».'**
  String get docFileMissing;

  /// No description provided for @arrVollmachtHint.
  ///
  /// In ar, this message translates to:
  /// **'منحجزلك بمعلوماتك المحفوظة. إذا عملت وكالة للمكتب مرّة وحدة، ما منرجع نسألك عن كل رقم.'**
  String get arrVollmachtHint;

  /// No description provided for @arrVollmachtBtn.
  ///
  /// In ar, this message translates to:
  /// **'الوكالة'**
  String get arrVollmachtBtn;

  /// No description provided for @trChecked.
  ///
  /// In ar, this message translates to:
  /// **'مسجّل لدى حلول ✓'**
  String get trChecked;

  /// No description provided for @trUnchecked.
  ///
  /// In ar, this message translates to:
  /// **'غير متحقَّق منه'**
  String get trUnchecked;

  /// No description provided for @trOpenTitle.
  ///
  /// In ar, this message translates to:
  /// **'مكاتب ترجمة تانية'**
  String get trOpenTitle;

  /// No description provided for @trOpenSub.
  ///
  /// In ar, this message translates to:
  /// **'من الخرائط المفتوحة بلايبزيغ، ومكتب حلول ما تحقّق منهن. بجوجل في أكتر.'**
  String get trOpenSub;

  /// No description provided for @trGoogle.
  ///
  /// In ar, this message translates to:
  /// **'دوّر بجوجل على مكاتب ترجمة عربية'**
  String get trGoogle;

  /// No description provided for @trOpenGoogle.
  ///
  /// In ar, this message translates to:
  /// **'افتح بجوجل'**
  String get trOpenGoogle;

  /// No description provided for @trWebsite.
  ///
  /// In ar, this message translates to:
  /// **'الموقع'**
  String get trWebsite;

  /// No description provided for @cardPlz.
  ///
  /// In ar, this message translates to:
  /// **'الرمز البريدي (PLZ)'**
  String get cardPlz;

  /// No description provided for @cardCity.
  ///
  /// In ar, this message translates to:
  /// **'المدينة'**
  String get cardCity;

  /// No description provided for @cardNationality.
  ///
  /// In ar, this message translates to:
  /// **'الجنسية'**
  String get cardNationality;

  /// No description provided for @cardBirthPlace.
  ///
  /// In ar, this message translates to:
  /// **'مكان الولادة'**
  String get cardBirthPlace;

  /// No description provided for @cardEmployer.
  ///
  /// In ar, this message translates to:
  /// **'اسم الشركة يلي بتشتغل فيها'**
  String get cardEmployer;

  /// No description provided for @cardNetIncome.
  ///
  /// In ar, this message translates to:
  /// **'الراتب الصافي بالشهر (€)'**
  String get cardNetIncome;

  /// No description provided for @cardWorkSince.
  ///
  /// In ar, this message translates to:
  /// **'من إيمتى بتشتغل عندهن'**
  String get cardWorkSince;

  /// No description provided for @cardLandlord.
  ///
  /// In ar, this message translates to:
  /// **'صاحب البيت أو شركة الإيجار'**
  String get cardLandlord;

  /// No description provided for @cardRent.
  ///
  /// In ar, this message translates to:
  /// **'الإيجار الكامل بالشهر (Warmmiete، €)'**
  String get cardRent;

  /// No description provided for @cardFlatSize.
  ///
  /// In ar, this message translates to:
  /// **'مساحة البيت (م²)'**
  String get cardFlatSize;

  /// No description provided for @cgWork.
  ///
  /// In ar, this message translates to:
  /// **'الشغل'**
  String get cgWork;

  /// No description provided for @cgHousing.
  ///
  /// In ar, this message translates to:
  /// **'السكن'**
  String get cgHousing;

  /// No description provided for @wnPassport.
  ///
  /// In ar, this message translates to:
  /// **'رقم جواز السفر'**
  String get wnPassport;

  /// No description provided for @wnResidence.
  ///
  /// In ar, this message translates to:
  /// **'رقم بطاقة الإقامة'**
  String get wnResidence;

  /// No description provided for @wnIdCard.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهوية'**
  String get wnIdCard;

  /// No description provided for @wnHealth.
  ///
  /// In ar, this message translates to:
  /// **'رقم التأمين الصحي'**
  String get wnHealth;

  /// No description provided for @wnDriving.
  ///
  /// In ar, this message translates to:
  /// **'رقم شهادة السواقة'**
  String get wnDriving;

  /// No description provided for @wnSocial.
  ///
  /// In ar, this message translates to:
  /// **'رقم التأمين التقاعدي (Rentenversicherungsnummer)'**
  String get wnSocial;

  /// No description provided for @wnCertificate.
  ///
  /// In ar, this message translates to:
  /// **'رقم الوثيقة (إذا في)'**
  String get wnCertificate;

  /// No description provided for @wnLevel.
  ///
  /// In ar, this message translates to:
  /// **'المستوى'**
  String get wnLevel;

  /// No description provided for @wnFile.
  ///
  /// In ar, this message translates to:
  /// **'رقم الملف (Aktenzeichen)'**
  String get wnFile;

  /// No description provided for @wnOther.
  ///
  /// In ar, this message translates to:
  /// **'الرقم (إذا في)'**
  String get wnOther;

  /// No description provided for @weValid.
  ///
  /// In ar, this message translates to:
  /// **'صالح لتاريخ'**
  String get weValid;

  /// No description provided for @weContractEnd.
  ///
  /// In ar, this message translates to:
  /// **'العقد بيخلص بتاريخ (إذا محدّد)'**
  String get weContractEnd;

  /// No description provided for @weValidOptional.
  ///
  /// In ar, this message translates to:
  /// **'صالح لتاريخ (إذا في)'**
  String get weValidOptional;

  /// No description provided for @trOfficeKind.
  ///
  /// In ar, this message translates to:
  /// **'مكتب ترجمة'**
  String get trOfficeKind;

  /// No description provided for @vmBirth.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الميلاد'**
  String get vmBirth;

  /// No description provided for @vmNameErr.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الاسم الكامل (الاسم والكنية)'**
  String get vmNameErr;

  /// No description provided for @planIncOffice.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, =1{استشارة وحدة بالمكتب لكل شخص بالشهر، حسب المواعيد الفاضية} other{{n} استشارات بالمكتب لكل شخص بالشهر، حسب المواعيد الفاضية}}'**
  String planIncOffice(int n);

  /// No description provided for @planRuleNew.
  ///
  /// In ar, this message translates to:
  /// **'الاشتراك بيشمل البوست يلي بيوصلك بعد ما تشترك. البوست الأقدم منشتغل عليه بالسعر العادي.'**
  String get planRuleNew;

  /// No description provided for @planRuleFair.
  ///
  /// In ar, this message translates to:
  /// **'{n, plural, other{لحد {n} معاملات جديدة لكل شخص بالشهر. إذا في أكتر، منتفق معك على سعر مخفّض قبل ما نبلّش.}}'**
  String planRuleFair(int n);

  /// No description provided for @planRuleConsult.
  ///
  /// In ar, this message translates to:
  /// **'الاستشارة يلي ما استعملتها بالشهر ما بتنتقل للشهر يلي بعدو.'**
  String get planRuleConsult;

  /// No description provided for @homeAdminBar.
  ///
  /// In ar, this message translates to:
  /// **'إنت مدير المكتب: افتح لوحة الإدارة'**
  String get homeAdminBar;

  /// No description provided for @homeHelloName.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً {name} 👋'**
  String homeHelloName(String name);

  /// No description provided for @homeSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'دوّر على دكتور، محامي أو مترجم…'**
  String get homeSearchHint;

  /// No description provided for @cardArrangeSub.
  ///
  /// In ar, this message translates to:
  /// **'دكتور، محامي أو غيرو'**
  String get cardArrangeSub;

  /// No description provided for @cardInterpretSub.
  ///
  /// In ar, this message translates to:
  /// **'مترجمين بلايبزيغ'**
  String get cardInterpretSub;

  /// No description provided for @catDriving.
  ///
  /// In ar, this message translates to:
  /// **'مدارس سواقة'**
  String get catDriving;

  /// No description provided for @catLanguage.
  ///
  /// In ar, this message translates to:
  /// **'مدارس لغة ألمانية'**
  String get catLanguage;

  /// No description provided for @offerNoRefund.
  ///
  /// In ar, this message translates to:
  /// **'بالدفع بتطلب منّا نبلّش فوراً. إذا تراجعت خلال 14 يوم، بتدفع بس قيمة الخدمات اللي انعملت. وحق التراجع بيخلص لما الخدمة تنعمل كاملة.'**
  String get offerNoRefund;

  /// No description provided for @offerStarted.
  ///
  /// In ar, this message translates to:
  /// **'✓ بلّشنا الشغل على طلبك: {when}'**
  String offerStarted(String when);

  /// No description provided for @homeAsk.
  ///
  /// In ar, this message translates to:
  /// **'شو بتحتاج اليوم؟'**
  String get homeAsk;

  /// No description provided for @homeHeroTitle.
  ///
  /// In ar, this message translates to:
  /// **'وصلك بوست وما فهمته؟'**
  String get homeHeroTitle;

  /// No description provided for @homeHeroSub.
  ///
  /// In ar, this message translates to:
  /// **'صوّر البوست أو احكيلنا شو المعاملة، ومنتابعها عنك.'**
  String get homeHeroSub;

  /// No description provided for @homeHeroScan.
  ///
  /// In ar, this message translates to:
  /// **'صوّر البوست'**
  String get homeHeroScan;

  /// No description provided for @homeHeroFile.
  ///
  /// In ar, this message translates to:
  /// **'ارفع ملف'**
  String get homeHeroFile;

  /// No description provided for @homeConsultTitle.
  ///
  /// In ar, this message translates to:
  /// **'استشارة مع مكتب حلول'**
  String get homeConsultTitle;

  /// No description provided for @homeToday.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get homeToday;

  /// No description provided for @homeTomorrow.
  ///
  /// In ar, this message translates to:
  /// **'بكرة'**
  String get homeTomorrow;

  /// No description provided for @homeBook.
  ///
  /// In ar, this message translates to:
  /// **'احجز استشارة'**
  String get homeBook;

  /// No description provided for @homeMore.
  ///
  /// In ar, this message translates to:
  /// **'خدمات تانية'**
  String get homeMore;

  /// No description provided for @homeLettersSub.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء عقد، تغيير عنوان، مهلة'**
  String get homeLettersSub;

  /// No description provided for @homeHelpShort.
  ///
  /// In ar, this message translates to:
  /// **'أرقام الطوارئ'**
  String get homeHelpShort;

  /// No description provided for @homeHelpShortSub.
  ///
  /// In ar, this message translates to:
  /// **'إسعاف، شرطة، دكتور بالليل'**
  String get homeHelpShortSub;

  /// No description provided for @homePlanPill.
  ///
  /// In ar, this message translates to:
  /// **'اشترك'**
  String get homePlanPill;

  /// No description provided for @homePlanPillSub.
  ///
  /// In ar, this message translates to:
  /// **'كل أوراقك علينا'**
  String get homePlanPillSub;

  /// No description provided for @reqStartTitle.
  ///
  /// In ar, this message translates to:
  /// **'لسّا ما بعتّ ولا طلب'**
  String get reqStartTitle;

  /// No description provided for @reqStartSub.
  ///
  /// In ar, this message translates to:
  /// **'اختار من هون ومنبلّش معك فوراً:'**
  String get reqStartSub;

  /// No description provided for @setGuest.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً فيك'**
  String get setGuest;

  /// No description provided for @setGuestSub.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دخول لتبعت طلباتك وتتابعها'**
  String get setGuestSub;

  /// No description provided for @setSubActive.
  ///
  /// In ar, this message translates to:
  /// **'مشترك ✓'**
  String get setSubActive;

  /// No description provided for @setSubNone.
  ///
  /// In ar, this message translates to:
  /// **'بدون اشتراك'**
  String get setSubNone;

  /// No description provided for @profileNumbersHint.
  ///
  /// In ar, this message translates to:
  /// **'رقم التأمين الصحي والتقاعدي، الرقم الضريبي، الآيبان وغيرهن: بتحطهن بـ«أوراقي» ← «أرقامي المهمة».'**
  String get profileNumbersHint;

  /// No description provided for @profileNumbersGo.
  ///
  /// In ar, this message translates to:
  /// **'افتح أرقامي المهمة'**
  String get profileNumbersGo;

  /// No description provided for @homeConsultLabel.
  ///
  /// In ar, this message translates to:
  /// **'أقرب موعد فاضي:'**
  String get homeConsultLabel;

  /// No description provided for @homeAtHour.
  ///
  /// In ar, this message translates to:
  /// **'الساعة'**
  String get homeAtHour;

  /// No description provided for @vmAskTitle.
  ///
  /// In ar, this message translates to:
  /// **'وقّع الوكالة مرة وحدة'**
  String get vmAskTitle;

  /// No description provided for @vmAskBody.
  ///
  /// In ar, this message translates to:
  /// **'هيك منقدر نحكي مع الدوائر ونتابع طلبك عنك. بتاخد دقيقة، وبتقدر تلغيها بأي وقت.'**
  String get vmAskBody;

  /// No description provided for @vmAskYes.
  ///
  /// In ar, this message translates to:
  /// **'وقّع هلق'**
  String get vmAskYes;

  /// No description provided for @vmAskLater.
  ///
  /// In ar, this message translates to:
  /// **'بعدين'**
  String get vmAskLater;

  /// No description provided for @vmHomeSub.
  ///
  /// In ar, this message translates to:
  /// **'وقّعها مرة وحدة لنتابع عنك'**
  String get vmHomeSub;

  /// No description provided for @vmHomeSigned.
  ///
  /// In ar, this message translates to:
  /// **'موقّعة ✓'**
  String get vmHomeSigned;

  /// No description provided for @chatHoldHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط مطوّل لتسجّل، وشيل إصبعك لتبعت'**
  String get chatHoldHint;

  /// No description provided for @chatSlideCancel.
  ///
  /// In ar, this message translates to:
  /// **'اسحب للإلغاء'**
  String get chatSlideCancel;

  /// No description provided for @chatSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get chatSend;

  /// No description provided for @chatTyping.
  ///
  /// In ar, this message translates to:
  /// **'عم يكتب…'**
  String get chatTyping;

  /// No description provided for @chatTickSent.
  ///
  /// In ar, this message translates to:
  /// **'انبعتت'**
  String get chatTickSent;

  /// No description provided for @chatTickDelivered.
  ///
  /// In ar, this message translates to:
  /// **'وصلت'**
  String get chatTickDelivered;

  /// No description provided for @chatTickRead.
  ///
  /// In ar, this message translates to:
  /// **'انقرأت'**
  String get chatTickRead;

  /// No description provided for @officeSeeAsClient.
  ///
  /// In ar, this message translates to:
  /// **'شوف كزبون'**
  String get officeSeeAsClient;

  /// No description provided for @officeModeSwitchOn.
  ///
  /// In ar, this message translates to:
  /// **'وضع المكتب شغّال'**
  String get officeModeSwitchOn;

  /// No description provided for @officeModeSwitchOff.
  ///
  /// In ar, this message translates to:
  /// **'إنت هلّق متل الزبون'**
  String get officeModeSwitchOff;

  /// No description provided for @officeModeSwitchOnSub.
  ///
  /// In ar, this message translates to:
  /// **'بتشوف كل الزبائن وبترد عليهن باسم مكتب حلول. طفيه لتشوف التطبيق متل الزبون.'**
  String get officeModeSwitchOnSub;

  /// No description provided for @officeModeSwitchOffSub.
  ///
  /// In ar, this message translates to:
  /// **'شغّله لترجع للمكتب وترد عالزبائن.'**
  String get officeModeSwitchOffSub;

  /// No description provided for @notFoundText.
  ///
  /// In ar, this message translates to:
  /// **'هالصفحة مو موجودة، يمكن الرابط قديم.'**
  String get notFoundText;

  /// No description provided for @notFoundHome.
  ///
  /// In ar, this message translates to:
  /// **'ارجع للرئيسية'**
  String get notFoundHome;

  /// No description provided for @offerStartNoteOffice.
  ///
  /// In ar, this message translates to:
  /// **'بس توافق، منبلّش الشغل فوراً، وبتدفع بالمكتب.'**
  String get offerStartNoteOffice;

  /// No description provided for @callOffice.
  ///
  /// In ar, this message translates to:
  /// **'مكتب حلول'**
  String get callOffice;

  /// No description provided for @callClient.
  ///
  /// In ar, this message translates to:
  /// **'الزبون'**
  String get callClient;

  /// No description provided for @callButton.
  ///
  /// In ar, this message translates to:
  /// **'اتصال صوتي'**
  String get callButton;

  /// No description provided for @callPreparing.
  ///
  /// In ar, this message translates to:
  /// **'عم نجهّز المكالمة…'**
  String get callPreparing;

  /// No description provided for @callRinging.
  ///
  /// In ar, this message translates to:
  /// **'عم يرن…'**
  String get callRinging;

  /// No description provided for @callIncomingSub.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة صوتية بالتطبيق'**
  String get callIncomingSub;

  /// No description provided for @callConnecting.
  ///
  /// In ar, this message translates to:
  /// **'عم نوصل…'**
  String get callConnecting;

  /// No description provided for @callAccept.
  ///
  /// In ar, this message translates to:
  /// **'ردّ'**
  String get callAccept;

  /// No description provided for @callDecline.
  ///
  /// In ar, this message translates to:
  /// **'رفض'**
  String get callDecline;

  /// No description provided for @callHangUp.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء'**
  String get callHangUp;

  /// No description provided for @callMute.
  ///
  /// In ar, this message translates to:
  /// **'كتم'**
  String get callMute;

  /// No description provided for @callSpeaker.
  ///
  /// In ar, this message translates to:
  /// **'سمّاعة'**
  String get callSpeaker;

  /// No description provided for @callBack.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get callBack;

  /// No description provided for @callPrivate.
  ///
  /// In ar, this message translates to:
  /// **'المكالمة مشفّرة ومباشرة، وما بتتسجّل.'**
  String get callPrivate;

  /// No description provided for @callEnded.
  ///
  /// In ar, this message translates to:
  /// **'انتهت المكالمة'**
  String get callEnded;

  /// No description provided for @callDeclinedOffice.
  ///
  /// In ar, this message translates to:
  /// **'الزبون رفض المكالمة'**
  String get callDeclinedOffice;

  /// No description provided for @callMissedOffice.
  ///
  /// In ar, this message translates to:
  /// **'ما في رد'**
  String get callMissedOffice;

  /// No description provided for @callMissedClient.
  ///
  /// In ar, this message translates to:
  /// **'فاتتك المكالمة. منرجع منتصل، أو اكتبلنا جوّا الموعد.'**
  String get callMissedClient;

  /// No description provided for @callFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما زبط الاتصال. جرّب مرة تانية أو اكتبلنا جوّا الموعد.'**
  String get callFailed;

  /// No description provided for @callBusy.
  ///
  /// In ar, this message translates to:
  /// **'الزبون عم يحكي بمكالمة تانية'**
  String get callBusy;

  /// No description provided for @callNotAllowed.
  ///
  /// In ar, this message translates to:
  /// **'ما فيك تتصل بهالحساب'**
  String get callNotAllowed;

  /// No description provided for @callMicDenied.
  ///
  /// In ar, this message translates to:
  /// **'لازم تسمح للتطبيق يستعمل المايك من إعدادات الموبايل'**
  String get callMicDenied;

  /// No description provided for @callChat.
  ///
  /// In ar, this message translates to:
  /// **'رسائل الموعد'**
  String get callChat;

  /// No description provided for @callDataSaver.
  ///
  /// In ar, this message translates to:
  /// **'توفير النت'**
  String get callDataSaver;

  /// No description provided for @callDataSaverOn.
  ///
  /// In ar, this message translates to:
  /// **'توفير النت شغّال'**
  String get callDataSaverOn;

  /// No description provided for @callRateAsk.
  ///
  /// In ar, this message translates to:
  /// **'كيف كانت المكالمة؟'**
  String get callRateAsk;

  /// No description provided for @callRateGood.
  ///
  /// In ar, this message translates to:
  /// **'منيحة'**
  String get callRateGood;

  /// No description provided for @callRateBad.
  ///
  /// In ar, this message translates to:
  /// **'مو منيحة'**
  String get callRateBad;

  /// No description provided for @callRateThanks.
  ///
  /// In ar, this message translates to:
  /// **'شكراً، وصلنا رأيك ✓'**
  String get callRateThanks;

  /// No description provided for @callDeclinedByOffice.
  ///
  /// In ar, this message translates to:
  /// **'المكتب مشغول هلّق، جرّب بعد شوي'**
  String get callDeclinedByOffice;

  /// No description provided for @callNotTime.
  ///
  /// In ar, this message translates to:
  /// **'الاتصال بالمكتب بيكون بوقت استشارتك المحجوزة بالمكالمة'**
  String get callNotTime;

  /// No description provided for @callMissedYou.
  ///
  /// In ar, this message translates to:
  /// **'فاتتك المكالمة'**
  String get callMissedYou;

  /// No description provided for @callBarTalking.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة شغّالة · اضغط لترجع'**
  String get callBarTalking;

  /// No description provided for @callBarRinging.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة · اضغط لترجع'**
  String get callBarRinging;

  /// No description provided for @callOfficeNow.
  ///
  /// In ar, this message translates to:
  /// **'اتصل بالمكتب'**
  String get callOfficeNow;

  /// No description provided for @callLogTalked.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة صوتية'**
  String get callLogTalked;

  /// No description provided for @callLogMissed.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة فائتة'**
  String get callLogMissed;

  /// No description provided for @callLogDeclined.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة مرفوضة'**
  String get callLogDeclined;

  /// No description provided for @callLogFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما زبط الاتصال'**
  String get callLogFailed;

  /// No description provided for @callBack2.
  ///
  /// In ar, this message translates to:
  /// **'رد الاتصال'**
  String get callBack2;

  /// No description provided for @callTestButton.
  ///
  /// In ar, this message translates to:
  /// **'جرّب صوتك'**
  String get callTestButton;

  /// No description provided for @callTestTitle.
  ///
  /// In ar, this message translates to:
  /// **'جرّب المايك والنت قبل المكالمة'**
  String get callTestTitle;

  /// No description provided for @callTestHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط وقول جملة قصيرة، وبعدها رح تسمع صوتك.'**
  String get callTestHint;

  /// No description provided for @callTestStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ التجربة'**
  String get callTestStart;

  /// No description provided for @callTestAgain.
  ///
  /// In ar, this message translates to:
  /// **'جرّب كمان مرة'**
  String get callTestAgain;

  /// No description provided for @callTestSpeak.
  ///
  /// In ar, this message translates to:
  /// **'احكي هلّق…'**
  String get callTestSpeak;

  /// No description provided for @callTestListen.
  ///
  /// In ar, this message translates to:
  /// **'هلّق اسمع صوتك…'**
  String get callTestListen;

  /// No description provided for @callTestDone.
  ///
  /// In ar, this message translates to:
  /// **'سمعت صوتك واضح؟'**
  String get callTestDone;

  /// No description provided for @callTestDoneSub.
  ///
  /// In ar, this message translates to:
  /// **'إذا إيه، كلشي جاهز للمكالمة. إذا لأ، قرّب الموبايل أو جرّب مكان أهدى.'**
  String get callTestDoneSub;

  /// No description provided for @callTestNetChecking.
  ///
  /// In ar, this message translates to:
  /// **'عم نفحص النت…'**
  String get callTestNetChecking;

  /// No description provided for @callTestNetGood.
  ///
  /// In ar, this message translates to:
  /// **'النت ممتاز للمكالمة ✓'**
  String get callTestNetGood;

  /// No description provided for @callTestNetOk.
  ///
  /// In ar, this message translates to:
  /// **'النت منيح للمكالمة ✓'**
  String get callTestNetOk;

  /// No description provided for @callTestNetWeak.
  ///
  /// In ar, this message translates to:
  /// **'النت ضعيف. جرّب الواي فاي، أو شغّل «توفير النت» بالمكالمة.'**
  String get callTestNetWeak;

  /// No description provided for @callTestNetNone.
  ///
  /// In ar, this message translates to:
  /// **'ما في اتصال بالنت هلّق'**
  String get callTestNetNone;

  /// No description provided for @callReminderTitle.
  ///
  /// In ar, this message translates to:
  /// **'استشارتك بالمكالمة بعد 10 دقايق'**
  String get callReminderTitle;

  /// No description provided for @callReminderBody.
  ///
  /// In ar, this message translates to:
  /// **'خليك بمكان هادي. منتصل فيك، أو اتصل إنت من التطبيق.'**
  String get callReminderBody;

  /// No description provided for @callReminderOffice.
  ///
  /// In ar, this message translates to:
  /// **'استشارة بالمكالمة بعد 10 دقايق'**
  String get callReminderOffice;

  /// No description provided for @payCallLater.
  ///
  /// In ar, this message translates to:
  /// **'الموعد بيتأكّد فوراً إذا الوقت فاضي، وبوقته فيك تتصل بالمكتب من التطبيق. الدفع أونلاين رح يشتغل قريباً، ولهلّق المكتب بيخبّرك كيف تدفع.'**
  String get payCallLater;

  /// No description provided for @adminAppName.
  ///
  /// In ar, this message translates to:
  /// **'حلول – الإدارة'**
  String get adminAppName;

  /// No description provided for @wrongAppOfficeTitle.
  ///
  /// In ar, this message translates to:
  /// **'هاد حساب مكتب حلول'**
  String get wrongAppOfficeTitle;

  /// No description provided for @wrongAppOfficeBody.
  ///
  /// In ar, this message translates to:
  /// **'حسابات المكتب بتشتغل بتطبيق «حلول – الإدارة» بس. هالتطبيق للزبائن، فما رح توصلك عليه إشعارات ولا مكالمات المكتب.'**
  String get wrongAppOfficeBody;

  /// No description provided for @wrongAppClientTitle.
  ///
  /// In ar, this message translates to:
  /// **'هالتطبيق لمكتب حلول بس'**
  String get wrongAppClientTitle;

  /// No description provided for @wrongAppClientBody.
  ///
  /// In ar, this message translates to:
  /// **'إذا إنت زبون، نزّل تطبيق «حلول ألمانيا» وادخل منه بنفس الحساب.'**
  String get wrongAppClientBody;

  /// No description provided for @officeBookingConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الحجز'**
  String get officeBookingConfirm;

  /// No description provided for @officeBookingCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الحجز'**
  String get officeBookingCancel;

  /// No description provided for @officeBookingCancelAsk.
  ///
  /// In ar, this message translates to:
  /// **'أكيد بدك تلغي هالحجز؟'**
  String get officeBookingCancelAsk;

  /// No description provided for @officeOpenClientChat.
  ///
  /// In ar, this message translates to:
  /// **'محادثة الزبون'**
  String get officeOpenClientChat;

  /// No description provided for @accountEmail.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الإيميل'**
  String get accountEmail;

  /// No description provided for @accountEmailNew.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل الجديد'**
  String get accountEmailNew;

  /// No description provided for @accountEmailSave.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get accountEmailSave;

  /// No description provided for @accountEmailSent.
  ///
  /// In ar, this message translates to:
  /// **'بعتنالك رابط تأكيد عالإيميل الجديد. افتحو ليتغيّر الإيميل.'**
  String get accountEmailSent;

  /// No description provided for @accountEmailFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما زبط تغيير الإيميل. جرّب كمان مرة.'**
  String get accountEmailFailed;

  /// No description provided for @officeDashTitle.
  ///
  /// In ar, this message translates to:
  /// **'لوحة الإدارة'**
  String get officeDashTitle;

  /// No description provided for @officeDashWaiting.
  ///
  /// In ar, this message translates to:
  /// **'ناطرين رد'**
  String get officeDashWaiting;

  /// No description provided for @officeDashNewReq.
  ///
  /// In ar, this message translates to:
  /// **'طلبات جديدة'**
  String get officeDashNewReq;

  /// No description provided for @officeDashToday.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد اليوم'**
  String get officeDashToday;

  /// No description provided for @officeDashUnpaid.
  ///
  /// In ar, this message translates to:
  /// **'ناطرين تأكيد أو دفع'**
  String get officeDashUnpaid;

  /// No description provided for @officeClients.
  ///
  /// In ar, this message translates to:
  /// **'ملفات الزبائن'**
  String get officeClients;

  /// No description provided for @officeClientsSub.
  ///
  /// In ar, this message translates to:
  /// **'كل زبون بملف: محادثة وطلبات ومواعيد'**
  String get officeClientsSub;

  /// No description provided for @officeBoard.
  ///
  /// In ar, this message translates to:
  /// **'الشغل والمواعيد'**
  String get officeBoard;

  /// No description provided for @officeBoardSub.
  ///
  /// In ar, this message translates to:
  /// **'المواعيد، الترجمة، الشركاء'**
  String get officeBoardSub;

  /// No description provided for @officeClientsSearch.
  ///
  /// In ar, this message translates to:
  /// **'دوّر بالاسم أو الرقم'**
  String get officeClientsSearch;

  /// No description provided for @officeAllTypes.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get officeAllTypes;

  /// No description provided for @clientFileChat.
  ///
  /// In ar, this message translates to:
  /// **'المحادثة'**
  String get clientFileChat;

  /// No description provided for @clientFilePapers.
  ///
  /// In ar, this message translates to:
  /// **'أوراقه ومعلوماته'**
  String get clientFilePapers;

  /// No description provided for @clientFileRequests.
  ///
  /// In ar, this message translates to:
  /// **'الطلبات'**
  String get clientFileRequests;

  /// No description provided for @clientFileBookings.
  ///
  /// In ar, this message translates to:
  /// **'المواعيد'**
  String get clientFileBookings;

  /// No description provided for @clientFileNone.
  ///
  /// In ar, this message translates to:
  /// **'ما في شي لهلأ'**
  String get clientFileNone;

  /// No description provided for @clientFiles.
  ///
  /// In ar, this message translates to:
  /// **'الملفات اللي بعتها'**
  String get clientFiles;

  /// No description provided for @clientPapersNote.
  ///
  /// In ar, this message translates to:
  /// **'أوراقه الخاصة محفوظة بتلفونه وبيشاركها هو من «أوراقي». هون بتطلع الملفات اللي بعتها مع طلباته.'**
  String get clientPapersNote;

  /// No description provided for @caseNewRequest.
  ///
  /// In ar, this message translates to:
  /// **'طلب جديد'**
  String get caseNewRequest;

  /// No description provided for @casePaid.
  ///
  /// In ar, this message translates to:
  /// **'مدفوع، عم نشتغل عليه'**
  String get casePaid;

  /// No description provided for @caseOfferWaiting.
  ///
  /// In ar, this message translates to:
  /// **'ناطر موافقتك، اضغط لتشوف'**
  String get caseOfferWaiting;

  /// No description provided for @caseOfferAnswered.
  ///
  /// In ar, this message translates to:
  /// **'انبعت الرد'**
  String get caseOfferAnswered;

  /// No description provided for @caseStatusChanged.
  ///
  /// In ar, this message translates to:
  /// **'تحديث على الطلب'**
  String get caseStatusChanged;

  /// No description provided for @caseOfficeReply.
  ///
  /// In ar, this message translates to:
  /// **'رد مكتب حلول على الطلب'**
  String get caseOfficeReply;

  /// No description provided for @caseBooking.
  ///
  /// In ar, this message translates to:
  /// **'حجز استشارة'**
  String get caseBooking;

  /// No description provided for @caseArrange.
  ///
  /// In ar, this message translates to:
  /// **'طلب موعد'**
  String get caseArrange;

  /// No description provided for @chatNewMenu.
  ///
  /// In ar, this message translates to:
  /// **'طلب أو حجز جديد'**
  String get chatNewMenu;

  /// No description provided for @reqAgencyNeeded.
  ///
  /// In ar, this message translates to:
  /// **'اختار من وين البوست أو نوع الطلب'**
  String get reqAgencyNeeded;

  /// No description provided for @specGp.
  ///
  /// In ar, this message translates to:
  /// **'طبيب عام'**
  String get specGp;

  /// No description provided for @specKids.
  ///
  /// In ar, this message translates to:
  /// **'أطفال'**
  String get specKids;

  /// No description provided for @specWomen.
  ///
  /// In ar, this message translates to:
  /// **'نسائية'**
  String get specWomen;

  /// No description provided for @specEyes.
  ///
  /// In ar, this message translates to:
  /// **'عيون'**
  String get specEyes;

  /// No description provided for @specSkin.
  ///
  /// In ar, this message translates to:
  /// **'جلدية'**
  String get specSkin;

  /// No description provided for @specOrtho.
  ///
  /// In ar, this message translates to:
  /// **'عظام'**
  String get specOrtho;

  /// No description provided for @specEnt.
  ///
  /// In ar, this message translates to:
  /// **'أنف وأذن وحنجرة'**
  String get specEnt;

  /// No description provided for @specInternal.
  ///
  /// In ar, this message translates to:
  /// **'باطنية'**
  String get specInternal;

  /// No description provided for @specNeuro.
  ///
  /// In ar, this message translates to:
  /// **'أعصاب ونفسية'**
  String get specNeuro;

  /// No description provided for @specUro.
  ///
  /// In ar, this message translates to:
  /// **'مسالك بولية'**
  String get specUro;

  /// No description provided for @specHeart.
  ///
  /// In ar, this message translates to:
  /// **'قلب'**
  String get specHeart;

  /// No description provided for @specFamily.
  ///
  /// In ar, this message translates to:
  /// **'أسرة وطلاق'**
  String get specFamily;

  /// No description provided for @specMigration.
  ///
  /// In ar, this message translates to:
  /// **'إقامة ولجوء'**
  String get specMigration;

  /// No description provided for @specCriminal.
  ///
  /// In ar, this message translates to:
  /// **'جنائي'**
  String get specCriminal;

  /// No description provided for @specWork.
  ///
  /// In ar, this message translates to:
  /// **'عمل'**
  String get specWork;

  /// No description provided for @specRent.
  ///
  /// In ar, this message translates to:
  /// **'إيجار وسكن'**
  String get specRent;

  /// No description provided for @specTraffic.
  ///
  /// In ar, this message translates to:
  /// **'سير'**
  String get specTraffic;

  /// No description provided for @specSocial.
  ///
  /// In ar, this message translates to:
  /// **'شؤون اجتماعية'**
  String get specSocial;

  /// No description provided for @planConsultPaid.
  ///
  /// In ar, this message translates to:
  /// **'طلباتك وأسئلتك بتبعتها جوّا التطبيق كطلب، ومنرد عليك بنفس الطلب. الاستشارة المحجوزة (بالمكتب أو باتصال) مسعّرة لحالها'**
  String get planConsultPaid;

  /// No description provided for @kindLawyerCase.
  ///
  /// In ar, this message translates to:
  /// **'قضية مع محامي'**
  String get kindLawyerCase;

  /// No description provided for @lawStepSearching.
  ///
  /// In ar, this message translates to:
  /// **'عم نرتّب مع المحامي'**
  String get lawStepSearching;

  /// No description provided for @lawStepFollowing.
  ///
  /// In ar, this message translates to:
  /// **'عم نتابع مع المحامي'**
  String get lawStepFollowing;

  /// No description provided for @lawNote.
  ///
  /// In ar, this message translates to:
  /// **'مكتب حلول بيتابع قضيتك من المكتب: بندوّرلك محامي حسب الاختصاص، بنتصل فيه وبنشرحله وضعك، وبنترجملك وبنشرحلك أي بوست بيجيك منه، وبنتابع الملف للآخر. الرأي القانوني بيعطيه المحامي بس، وأتعاب المحامي بتدفعها إلو مباشرة.'**
  String get lawNote;

  /// No description provided for @lawSpecTitle.
  ///
  /// In ar, this message translates to:
  /// **'نوع القضية'**
  String get lawSpecTitle;

  /// No description provided for @lawBhsTitle.
  ///
  /// In ar, this message translates to:
  /// **'معك ورقة مساعدة قانونية (Beratungshilfeschein)؟'**
  String get lawBhsTitle;

  /// No description provided for @lawBhsYes.
  ///
  /// In ar, this message translates to:
  /// **'إيه'**
  String get lawBhsYes;

  /// No description provided for @lawBhsNo.
  ///
  /// In ar, this message translates to:
  /// **'لا'**
  String get lawBhsNo;

  /// No description provided for @lawBhsUnknown.
  ///
  /// In ar, this message translates to:
  /// **'ما بعرف'**
  String get lawBhsUnknown;

  /// No description provided for @lawConsent.
  ///
  /// In ar, this message translates to:
  /// **'بوافق إنو مكتب حلول يبعت أوراقي ومعلومات قضيتي للمحامي اللي بيختاره لقضيتي'**
  String get lawConsent;

  /// No description provided for @lawMissing.
  ///
  /// In ar, this message translates to:
  /// **'اختار نوع القضية، واكتب اسم المحامي إذا عندك، ووافق على مشاركة الأوراق'**
  String get lawMissing;

  /// No description provided for @lawFromChat.
  ///
  /// In ar, this message translates to:
  /// **'قضية مع محامي'**
  String get lawFromChat;

  /// No description provided for @lawHaveTitle.
  ///
  /// In ar, this message translates to:
  /// **'عندك محامي؟'**
  String get lawHaveTitle;

  /// No description provided for @lawHaveSearch.
  ///
  /// In ar, this message translates to:
  /// **'لا، دوّرولي على محامي'**
  String get lawHaveSearch;

  /// No description provided for @lawHaveYes.
  ///
  /// In ar, this message translates to:
  /// **'إيه، عندي محامي'**
  String get lawHaveYes;

  /// No description provided for @lawLawyerName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المحامي أو المكتب'**
  String get lawLawyerName;

  /// No description provided for @lawLawyerContact.
  ///
  /// In ar, this message translates to:
  /// **'عنوان مكتب المحامي'**
  String get lawLawyerContact;

  /// No description provided for @lawCaseTitle.
  ///
  /// In ar, this message translates to:
  /// **'في قضية مفتوحة هلأ؟'**
  String get lawCaseTitle;

  /// No description provided for @lawCaseNo.
  ///
  /// In ar, this message translates to:
  /// **'لا، لسا ما بلّشت'**
  String get lawCaseNo;

  /// No description provided for @lawCaseYes.
  ///
  /// In ar, this message translates to:
  /// **'إيه، في قضية شغالة'**
  String get lawCaseYes;

  /// No description provided for @lawCaseRef.
  ///
  /// In ar, this message translates to:
  /// **'رقم القضية (Aktenzeichen) إذا موجود'**
  String get lawCaseRef;

  /// No description provided for @lawConvert.
  ///
  /// In ar, this message translates to:
  /// **'حوّلها لقضية مع محامي'**
  String get lawConvert;

  /// No description provided for @lawConvertAsk.
  ///
  /// In ar, this message translates to:
  /// **'نحوّل هالطلب لقضية مع محامي؟'**
  String get lawConvertAsk;

  /// No description provided for @lawConvertSub.
  ///
  /// In ar, this message translates to:
  /// **'الزبون رح يوصله طلب موافقة على مشاركة أوراقه مع المحامي. ما فيك تبعت أوراق قبل ما يوافق.'**
  String get lawConvertSub;

  /// No description provided for @lawOpenCase.
  ///
  /// In ar, this message translates to:
  /// **'افتح قضية مع محامي'**
  String get lawOpenCase;

  /// No description provided for @lawOpened.
  ///
  /// In ar, this message translates to:
  /// **'انفتحت القضية بملف الزبون، وناطرين موافقته'**
  String get lawOpened;

  /// No description provided for @lawNoConsent.
  ///
  /// In ar, this message translates to:
  /// **'الزبون لسا ما وافق على مشاركة أوراقه مع المحامي'**
  String get lawNoConsent;

  /// No description provided for @lawLogTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل أوراق انبعتت للمحامي'**
  String get lawLogTitle;

  /// No description provided for @lawLogNoFiles.
  ///
  /// In ar, this message translates to:
  /// **'ما في ملفات بهالطلب'**
  String get lawLogNoFiles;

  /// No description provided for @lawLogLine.
  ///
  /// In ar, this message translates to:
  /// **'انبعت للمحامي'**
  String get lawLogLine;

  /// No description provided for @lawLogSave.
  ///
  /// In ar, this message translates to:
  /// **'سجّل'**
  String get lawLogSave;

  /// No description provided for @lawConsentGive.
  ///
  /// In ar, this message translates to:
  /// **'بوافق'**
  String get lawConsentGive;

  /// No description provided for @navToday.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get navToday;

  /// No description provided for @navRequestsOffice.
  ///
  /// In ar, this message translates to:
  /// **'الطلبات'**
  String get navRequestsOffice;

  /// No description provided for @navBookings.
  ///
  /// In ar, this message translates to:
  /// **'مواعيدي'**
  String get navBookings;

  /// No description provided for @navBookingsOffice.
  ///
  /// In ar, this message translates to:
  /// **'المواعيد'**
  String get navBookingsOffice;

  /// No description provided for @navClients.
  ///
  /// In ar, this message translates to:
  /// **'الزبائن'**
  String get navClients;

  /// No description provided for @bfToday.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get bfToday;

  /// No description provided for @bfUpcoming.
  ///
  /// In ar, this message translates to:
  /// **'الجاية'**
  String get bfUpcoming;

  /// No description provided for @bfUnpaid.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الدفع'**
  String get bfUnpaid;

  /// No description provided for @bfAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get bfAll;

  /// No description provided for @bookUpcoming.
  ///
  /// In ar, this message translates to:
  /// **'مواعيدي الجاية'**
  String get bookUpcoming;

  /// No description provided for @bookPast.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد راحت أو انلغت'**
  String get bookPast;

  /// No description provided for @bookNone.
  ///
  /// In ar, this message translates to:
  /// **'ما في مواعيد هون.'**
  String get bookNone;

  /// No description provided for @bookNotFound.
  ///
  /// In ar, this message translates to:
  /// **'ما لقينا هالموعد. يمكن انلغى أو انحذف.'**
  String get bookNotFound;

  /// No description provided for @bookNewConsult.
  ///
  /// In ar, this message translates to:
  /// **'احجز استشارة'**
  String get bookNewConsult;

  /// No description provided for @bookNewArrange.
  ///
  /// In ar, this message translates to:
  /// **'احجزلي موعد'**
  String get bookNewArrange;

  /// No description provided for @bookingTitle.
  ///
  /// In ar, this message translates to:
  /// **'موعدي'**
  String get bookingTitle;

  /// No description provided for @bookCallOpen.
  ///
  /// In ar, this message translates to:
  /// **'وقت المكالمة إجا. اضغط اتصل، والمكالمة بتسكّر لحالها لما يخلص الوقت المحجوز.'**
  String get bookCallOpen;

  /// No description provided for @bookCallWhen.
  ///
  /// In ar, this message translates to:
  /// **'زر الاتصال بيشتغل قبل الموعد بـ5 دقايق، والمكالمة بتسكّر لحالها لما يخلص الوقت المحجوز.'**
  String get bookCallWhen;

  /// No description provided for @bookAskOffice.
  ///
  /// In ar, this message translates to:
  /// **'اسأل المكتب عن هالموعد'**
  String get bookAskOffice;

  /// No description provided for @arrNextSteps.
  ///
  /// In ar, this message translates to:
  /// **'منلاقيلك موعد ومنبعتلك الوقت بالرسائل. إذا لزم ورقة، بتطلع عندك هون.'**
  String get arrNextSteps;

  /// No description provided for @officeClientFile.
  ///
  /// In ar, this message translates to:
  /// **'ملف الزبون'**
  String get officeClientFile;

  /// No description provided for @lawOpenCaseSub.
  ///
  /// In ar, this message translates to:
  /// **'بينفتح ملف قضية مع محامي لهالزبون، وبينطلب منه يوافق على إرسال أوراقه للمحامي.'**
  String get lawOpenCaseSub;

  /// No description provided for @needsYouTag.
  ///
  /// In ar, this message translates to:
  /// **'مطلوب منك'**
  String get needsYouTag;

  /// No description provided for @needsYouTitle.
  ///
  /// In ar, this message translates to:
  /// **'مطلوب منك'**
  String get needsYouTitle;

  /// No description provided for @offerWaitingYou.
  ///
  /// In ar, this message translates to:
  /// **'في عرض سعر بانتظار ردّك تحت'**
  String get offerWaitingYou;

  /// No description provided for @requestFile.
  ///
  /// In ar, this message translates to:
  /// **'ملف الطلب'**
  String get requestFile;

  /// No description provided for @papersAsk.
  ///
  /// In ar, this message translates to:
  /// **'اطلب أوراق'**
  String get papersAsk;

  /// No description provided for @papersAskHint.
  ///
  /// In ar, this message translates to:
  /// **'كل ورقة بسطر'**
  String get papersAskHint;

  /// No description provided for @papersAskTitle.
  ///
  /// In ar, this message translates to:
  /// **'الأوراق المطلوبة:'**
  String get papersAskTitle;

  /// No description provided for @papersSendBtn.
  ///
  /// In ar, this message translates to:
  /// **'ابعت الأوراق'**
  String get papersSendBtn;

  /// No description provided for @papersSent.
  ///
  /// In ar, this message translates to:
  /// **'وصلت الأوراق للمكتب'**
  String get papersSent;

  /// No description provided for @papersSentLine.
  ///
  /// In ar, this message translates to:
  /// **'بعتت الأوراق المطلوبة'**
  String get papersSentLine;

  /// No description provided for @paperPassport.
  ///
  /// In ar, this message translates to:
  /// **'جواز السفر'**
  String get paperPassport;

  /// No description provided for @paperResidence.
  ///
  /// In ar, this message translates to:
  /// **'الإقامة'**
  String get paperResidence;

  /// No description provided for @paperLetter.
  ///
  /// In ar, this message translates to:
  /// **'البوست كامل (كل الصفحات)'**
  String get paperLetter;

  /// No description provided for @paperBank.
  ///
  /// In ar, this message translates to:
  /// **'كشف حساب البنك'**
  String get paperBank;

  /// No description provided for @paperRent.
  ///
  /// In ar, this message translates to:
  /// **'عقد الإيجار'**
  String get paperRent;

  /// No description provided for @paperPayslip.
  ///
  /// In ar, this message translates to:
  /// **'إثبات الدخل'**
  String get paperPayslip;

  /// No description provided for @reqStoryHow.
  ///
  /// In ar, this message translates to:
  /// **'اكتب أو سجّل بصوتك، متل ما بتريح.'**
  String get reqStoryHow;

  /// No description provided for @reqStoryNeeded.
  ///
  /// In ar, this message translates to:
  /// **'اكتبلنا القصة أو سجّلها بصوتك'**
  String get reqStoryNeeded;

  /// No description provided for @rfOpen.
  ///
  /// In ar, this message translates to:
  /// **'مفتوحة'**
  String get rfOpen;

  /// No description provided for @rfNew.
  ///
  /// In ar, this message translates to:
  /// **'جديدة'**
  String get rfNew;

  /// No description provided for @rfWaiting.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الزبون'**
  String get rfWaiting;

  /// No description provided for @rfDone.
  ///
  /// In ar, this message translates to:
  /// **'خلصت'**
  String get rfDone;

  /// No description provided for @rfTopic.
  ///
  /// In ar, this message translates to:
  /// **'حسب الموضوع'**
  String get rfTopic;

  /// No description provided for @voiceTapToRecord.
  ///
  /// In ar, this message translates to:
  /// **'اضغط وسجّل بصوتك'**
  String get voiceTapToRecord;

  /// No description provided for @voiceTooShort.
  ///
  /// In ar, this message translates to:
  /// **'التسجيل قصير كتير'**
  String get voiceTooShort;

  /// No description provided for @voiceTapToStop.
  ///
  /// In ar, this message translates to:
  /// **'عم نسجّل {time} – اضغط لتوقف'**
  String voiceTapToStop(String time);

  /// No description provided for @voiceReady.
  ///
  /// In ar, this message translates to:
  /// **'رسالة صوتية جاهزة {time}'**
  String voiceReady(String time);

  /// No description provided for @callTimeLeft.
  ///
  /// In ar, this message translates to:
  /// **'باقي {time}'**
  String callTimeLeft(String time);

  /// No description provided for @callTwoMinutes.
  ///
  /// In ar, this message translates to:
  /// **'باقي أقل من دقيقتين، المكالمة بتسكّر لحالها بآخر الوقت'**
  String get callTwoMinutes;

  /// No description provided for @callTimeUp.
  ///
  /// In ar, this message translates to:
  /// **'خلص وقت الاستشارة المحجوز'**
  String get callTimeUp;

  /// No description provided for @homeMainLetter.
  ///
  /// In ar, this message translates to:
  /// **'عندي بوست أو معاملة'**
  String get homeMainLetter;

  /// No description provided for @homeAllServices.
  ///
  /// In ar, this message translates to:
  /// **'كل الخدمات'**
  String get homeAllServices;

  /// No description provided for @homeLessServices.
  ///
  /// In ar, this message translates to:
  /// **'أقل'**
  String get homeLessServices;

  /// No description provided for @callPapers.
  ///
  /// In ar, this message translates to:
  /// **'أوراق الموعد'**
  String get callPapers;

  /// No description provided for @apptTitle.
  ///
  /// In ar, this message translates to:
  /// **'أوراق وأسئلة هالموعد'**
  String get apptTitle;

  /// No description provided for @apptHint.
  ///
  /// In ar, this message translates to:
  /// **'صوّر البوست، أو ابعت صورة أو ملف أو صوت أو رسالة. المكتب بيشوفها قبل الموعد وبوقته.'**
  String get apptHint;

  /// No description provided for @apptHintOffice.
  ///
  /// In ar, this message translates to:
  /// **'اللي بيبعته الزبون لهالموعد بيطلع هون، وفيك ترد.'**
  String get apptHintOffice;

  /// No description provided for @apptScan.
  ///
  /// In ar, this message translates to:
  /// **'صوّر البوست'**
  String get apptScan;

  /// No description provided for @apptWrite.
  ///
  /// In ar, this message translates to:
  /// **'اكتب سؤالك…'**
  String get apptWrite;

  /// No description provided for @apptTag.
  ///
  /// In ar, this message translates to:
  /// **'لموعد {date}'**
  String apptTag(String date);

  /// No description provided for @countDays.
  ///
  /// In ar, this message translates to:
  /// **'بعد {days} يوم و{hours} ساعة'**
  String countDays(int days, int hours);

  /// No description provided for @countIn.
  ///
  /// In ar, this message translates to:
  /// **'بعد {clock}'**
  String countIn(String clock);

  /// No description provided for @countOpen.
  ///
  /// In ar, this message translates to:
  /// **'هلأ وقت الموعد · باقي {clock}'**
  String countOpen(String clock);

  /// No description provided for @countOver.
  ///
  /// In ar, this message translates to:
  /// **'خلص وقت الموعد'**
  String get countOver;

  /// No description provided for @callOpensHint.
  ///
  /// In ar, this message translates to:
  /// **'زر الاتصال بيظهر قبل الموعد بدقيقة وبيضل لآخره.'**
  String get callOpensHint;

  /// No description provided for @callWaitConfirm.
  ///
  /// In ar, this message translates to:
  /// **'زر الاتصال بيظهر قبل الموعد بدقيقة.'**
  String get callWaitConfirm;

  /// No description provided for @voiceOnCall.
  ///
  /// In ar, this message translates to:
  /// **'أنت عالخط، احكي مباشرة.'**
  String get voiceOnCall;

  /// No description provided for @voicePause.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف مؤقت'**
  String get voicePause;

  /// No description provided for @voiceResume.
  ///
  /// In ar, this message translates to:
  /// **'كمّل التسجيل'**
  String get voiceResume;

  /// No description provided for @turnNewOffice.
  ///
  /// In ar, this message translates to:
  /// **'جديد'**
  String get turnNewOffice;

  /// No description provided for @turnNewClient.
  ///
  /// In ar, this message translates to:
  /// **'وصل للمكتب'**
  String get turnNewClient;

  /// No description provided for @turnWorkOffice.
  ///
  /// In ar, this message translates to:
  /// **'عم نشتغل'**
  String get turnWorkOffice;

  /// No description provided for @turnWorkClient.
  ///
  /// In ar, this message translates to:
  /// **'عم نشتغل عليه'**
  String get turnWorkClient;

  /// No description provided for @turnClientOffice.
  ///
  /// In ar, this message translates to:
  /// **'ناطرين الزبون'**
  String get turnClientOffice;

  /// No description provided for @turnDoneOffice.
  ///
  /// In ar, this message translates to:
  /// **'خلص'**
  String get turnDoneOffice;

  /// No description provided for @turnDoneClient.
  ///
  /// In ar, this message translates to:
  /// **'خلص ✓'**
  String get turnDoneClient;

  /// No description provided for @rfWorking.
  ///
  /// In ar, this message translates to:
  /// **'شغالين'**
  String get rfWorking;

  /// No description provided for @bfPast.
  ///
  /// In ar, this message translates to:
  /// **'القديمة'**
  String get bfPast;

  /// No description provided for @unpaidBanner.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد لسا ما اندفعت: {count}'**
  String unpaidBanner(int count);

  /// No description provided for @vmAsk.
  ///
  /// In ar, this message translates to:
  /// **'اطلب الوكالة'**
  String get vmAsk;

  /// No description provided for @vmAsked.
  ///
  /// In ar, this message translates to:
  /// **'وصل طلب الوكالة للزبون'**
  String get vmAsked;

  /// No description provided for @vmNeededText.
  ///
  /// In ar, this message translates to:
  /// **'المكتب بدو منك وكالة حتى يحكي باسمك مع الدائرة.'**
  String get vmNeededText;

  /// No description provided for @vmOpenBtn.
  ///
  /// In ar, this message translates to:
  /// **'افتح الوكالة ووقّع'**
  String get vmOpenBtn;

  /// No description provided for @vmSentBtn.
  ///
  /// In ar, this message translates to:
  /// **'وقّعتها وبعتّها'**
  String get vmSentBtn;

  /// No description provided for @vmDoneLine.
  ///
  /// In ar, this message translates to:
  /// **'✓ وقّعت الوكالة وبعتّها'**
  String get vmDoneLine;

  /// No description provided for @newReqApptHint.
  ///
  /// In ar, this message translates to:
  /// **'بدك موعد عند دائرة أو طبيب؟ اكتبه هون.'**
  String get newReqApptHint;

  /// No description provided for @todayNothing.
  ///
  /// In ar, this message translates to:
  /// **'ما في شي بدو تصرّف هلأ ✓'**
  String get todayNothing;

  /// No description provided for @todayConfirm.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد لسّا ما اندفعت'**
  String get todayConfirm;

  /// No description provided for @todayCalls.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد اليوم'**
  String get todayCalls;

  /// No description provided for @todayReply.
  ///
  /// In ar, this message translates to:
  /// **'رسائل بدها رد'**
  String get todayReply;

  /// No description provided for @todayRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلبات جديدة'**
  String get todayRequests;

  /// No description provided for @todayArrange.
  ///
  /// In ar, this message translates to:
  /// **'طلبات موعد'**
  String get todayArrange;

  /// No description provided for @todayInterpret.
  ///
  /// In ar, this message translates to:
  /// **'طلبات ترجمة'**
  String get todayInterpret;

  /// No description provided for @nextWaitReply.
  ///
  /// In ar, this message translates to:
  /// **'رسالة بدها رد'**
  String get nextWaitReply;

  /// No description provided for @nextAppt.
  ///
  /// In ar, this message translates to:
  /// **'موعد {when}'**
  String nextAppt(String when);

  /// No description provided for @nextNewRequest.
  ///
  /// In ar, this message translates to:
  /// **'طلب جديد'**
  String get nextNewRequest;

  /// No description provided for @nextWaitClient.
  ///
  /// In ar, this message translates to:
  /// **'ناطرين الزبون'**
  String get nextWaitClient;

  /// No description provided for @nextNothing.
  ///
  /// In ar, this message translates to:
  /// **'ما في شي مستني'**
  String get nextNothing;

  /// No description provided for @papersFromRequest.
  ///
  /// In ar, this message translates to:
  /// **'من طلب: {title}'**
  String papersFromRequest(String title);

  /// No description provided for @papersFromAppt.
  ///
  /// In ar, this message translates to:
  /// **'من موعد {date}'**
  String papersFromAppt(String date);

  /// No description provided for @papersFromChat.
  ///
  /// In ar, this message translates to:
  /// **'من المواعيد'**
  String get papersFromChat;

  /// No description provided for @papersEmpty.
  ///
  /// In ar, this message translates to:
  /// **'ما بعت أوراق بعد.'**
  String get papersEmpty;

  /// No description provided for @bookingMore.
  ///
  /// In ar, this message translates to:
  /// **'المزيد'**
  String get bookingMore;

  /// No description provided for @walletScan.
  ///
  /// In ar, this message translates to:
  /// **'صوّر ورقة'**
  String get walletScan;

  /// No description provided for @walletAddNew.
  ///
  /// In ar, this message translates to:
  /// **'ضيف ملف جديد'**
  String get walletAddNew;

  /// No description provided for @walletScanSub.
  ///
  /// In ar, this message translates to:
  /// **'صوّرها وسمّيها، وبتنحفظ ملف PDF.'**
  String get walletScanSub;

  /// No description provided for @walletFromPhone.
  ///
  /// In ar, this message translates to:
  /// **'ملف أو صورة من الموبايل'**
  String get walletFromPhone;

  /// No description provided for @paperName.
  ///
  /// In ar, this message translates to:
  /// **'شو اسم هالورقة؟'**
  String get paperName;

  /// No description provided for @paperNameHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: الإقامة، عقد البيت'**
  String get paperNameHint;

  /// No description provided for @paperExpiry.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الانتهاء (إذا إلها)'**
  String get paperExpiry;

  /// No description provided for @paperSave.
  ///
  /// In ar, this message translates to:
  /// **'احفظ الملف'**
  String get paperSave;

  /// No description provided for @statusPaid.
  ///
  /// In ar, this message translates to:
  /// **'مدفوع'**
  String get statusPaid;

  /// No description provided for @officeMarkPaid.
  ///
  /// In ar, this message translates to:
  /// **'تم الدفع (بالمكتب أو تحويل)'**
  String get officeMarkPaid;

  /// No description provided for @apptClosed.
  ///
  /// In ar, this message translates to:
  /// **'انتهى الموعد وانسكّرت المحادثة. إذا بدك تكمّل، احجز استشارة جديدة.'**
  String get apptClosed;

  /// No description provided for @apptClosedOffice.
  ///
  /// In ar, this message translates to:
  /// **'انتهى الموعد وانسكّرت محادثته. كمّل مع الزبون من ملفه.'**
  String get apptClosedOffice;

  /// No description provided for @apptClosedCancelled.
  ///
  /// In ar, this message translates to:
  /// **'الموعد ملغي، المحادثة مسكّرة.'**
  String get apptClosedCancelled;

  /// No description provided for @apptBookAgain.
  ///
  /// In ar, this message translates to:
  /// **'احجز استشارة جديدة'**
  String get apptBookAgain;

  /// No description provided for @planThenMonthly3.
  ///
  /// In ar, this message translates to:
  /// **'أول دفعة بتغطي أول 3 شهور. بعدين {price} كل شهر، وبتوقفو بأي وقت لآخر الشهر.'**
  String planThenMonthly3(String price);

  /// No description provided for @planRuleCap.
  ///
  /// In ar, this message translates to:
  /// **'لحد {n} معاملات جديدة بالشهر للشخص، ولحد {f} للعيلة. إذا في أكتر، منتفق معك على سعر مخفّض قبل ما نبلّش.'**
  String planRuleCap(int n, int f);

  /// No description provided for @planRuleEarlyCancel.
  ///
  /// In ar, this message translates to:
  /// **'إذا وقّفت الاشتراك بأول 3 شهور، بيرجعلك يلي دفعتو ناقص الخدمات يلي استعملتها بسعرها العادي (الاستشارة بسعرها، وكل بوست {post}).'**
  String planRuleEarlyCancel(String post);

  /// No description provided for @planWant.
  ///
  /// In ar, this message translates to:
  /// **'بدي اشترك'**
  String get planWant;

  /// No description provided for @planWantNote.
  ///
  /// In ar, this message translates to:
  /// **'بيوصل طلبك للمكتب، ومنحكي معك عالدفع (بالمكتب أو تحويل). بعد الدفع منفعّلك الاشتراك.'**
  String get planWantNote;

  /// No description provided for @planWantTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلب اشتراك'**
  String get planWantTitle;

  /// No description provided for @planWantDetails.
  ///
  /// In ar, this message translates to:
  /// **'عدد الأشخاص: {n}، الدفع: {billing}، أول دفعة: {first}'**
  String planWantDetails(int n, String billing, String first);

  /// No description provided for @planWantSent.
  ///
  /// In ar, this message translates to:
  /// **'وصل طلبك للمكتب. رح نحكي معك عالدفع قريباً.'**
  String get planWantSent;

  /// No description provided for @planUsed.
  ///
  /// In ar, this message translates to:
  /// **'استعملت {used} من {cap} معاملات هالشهر'**
  String planUsed(int used, int cap);

  /// No description provided for @officeSubTitle.
  ///
  /// In ar, this message translates to:
  /// **'اشتراك الزبون'**
  String get officeSubTitle;

  /// No description provided for @officeSubNone.
  ///
  /// In ar, this message translates to:
  /// **'مو مشترك'**
  String get officeSubNone;

  /// No description provided for @officeSubActive.
  ///
  /// In ar, this message translates to:
  /// **'مشترك لحد {date}'**
  String officeSubActive(String date);

  /// No description provided for @officeSubOn.
  ///
  /// In ar, this message translates to:
  /// **'فعّل الاشتراك (دفع)'**
  String get officeSubOn;

  /// No description provided for @officeSubOff.
  ///
  /// In ar, this message translates to:
  /// **'وقّف الاشتراك'**
  String get officeSubOff;

  /// No description provided for @officeSubDone.
  ///
  /// In ar, this message translates to:
  /// **'تم.'**
  String get officeSubDone;

  /// No description provided for @chatLockedTitle.
  ///
  /// In ar, this message translates to:
  /// **'المحادثة صارت جوّا كل طلب'**
  String get chatLockedTitle;

  /// No description provided for @chatLockedText.
  ///
  /// In ar, this message translates to:
  /// **'كل موضوع إلو طلب، وجوّا الطلب بتحكي معنا وبتبعت أوراقك. افتح طلبك أو اعمل طلب جديد أو احجز استشارة.'**
  String get chatLockedText;

  /// No description provided for @fileIntoRequest.
  ///
  /// In ar, this message translates to:
  /// **'حطها بملف'**
  String get fileIntoRequest;

  /// No description provided for @fileNewTopic.
  ///
  /// In ar, this message translates to:
  /// **'أو طلب جديد بموضوع:'**
  String get fileNewTopic;

  /// No description provided for @fileIntoDone.
  ///
  /// In ar, this message translates to:
  /// **'انحطّت بالملف.'**
  String get fileIntoDone;

  /// No description provided for @sendWhereTitle.
  ///
  /// In ar, this message translates to:
  /// **'لوين نبعتها؟'**
  String get sendWhereTitle;

  /// No description provided for @sendWhereNote.
  ///
  /// In ar, this message translates to:
  /// **'بدون اشتراك، الأوراق بتروح جوّا طلب أو موعد، مشان تنحفظ بمكانها.'**
  String get sendWhereNote;

  /// No description provided for @sendWhereNew.
  ///
  /// In ar, this message translates to:
  /// **'طلب جديد'**
  String get sendWhereNew;

  /// No description provided for @sendWhereBooking.
  ///
  /// In ar, this message translates to:
  /// **'موعدي {when}'**
  String sendWhereBooking(String when);

  /// No description provided for @sendPapersTitle.
  ///
  /// In ar, this message translates to:
  /// **'أوراق شخصية'**
  String get sendPapersTitle;

  /// No description provided for @homeHi.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً،'**
  String get homeHi;

  /// No description provided for @homeHiName.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً {name}،'**
  String homeHiName(String name);

  /// No description provided for @homeLawyer.
  ///
  /// In ar, this message translates to:
  /// **'قضية مع محامي'**
  String get homeLawyer;

  /// No description provided for @homeLawyerSub.
  ///
  /// In ar, this message translates to:
  /// **'منتابع قضيتك مع المحامي ومنترجملك.'**
  String get homeLawyerSub;

  /// No description provided for @accountFold.
  ///
  /// In ar, this message translates to:
  /// **'حسابي: الإيميل وكلمة السر والخروج'**
  String get accountFold;

  /// No description provided for @callClientFile.
  ///
  /// In ar, this message translates to:
  /// **'ملف الزبون'**
  String get callClientFile;

  /// No description provided for @clientAllPapers.
  ///
  /// In ar, this message translates to:
  /// **'كل أوراقه'**
  String get clientAllPapers;

  /// No description provided for @clientSharedLines.
  ///
  /// In ar, this message translates to:
  /// **'معلومات بعتها من أوراقه'**
  String get clientSharedLines;

  /// No description provided for @staffTitle.
  ///
  /// In ar, this message translates to:
  /// **'المساعدين'**
  String get staffTitle;

  /// No description provided for @staffSub.
  ///
  /// In ar, this message translates to:
  /// **'ضيف مساعد بإيميله. بيقدر يشتغل بكل شي، بس ما بيضيف موظفين وما بيغيّر إعدادات المصاري.'**
  String get staffSub;

  /// No description provided for @staffEmail.
  ///
  /// In ar, this message translates to:
  /// **'إيميل المساعد'**
  String get staffEmail;

  /// No description provided for @staffAdd.
  ///
  /// In ar, this message translates to:
  /// **'ضيف'**
  String get staffAdd;

  /// No description provided for @staffRemove.
  ///
  /// In ar, this message translates to:
  /// **'شيل'**
  String get staffRemove;

  /// No description provided for @staffRemoveAsk.
  ///
  /// In ar, this message translates to:
  /// **'نشيل {name} من المساعدين؟'**
  String staffRemoveAsk(String name);

  /// No description provided for @staffNoAccount.
  ///
  /// In ar, this message translates to:
  /// **'هالإيميل ما إلو حساب لسّا. خلّي المساعد ينزّل التطبيق ويعمل حساب أول.'**
  String get staffNoAccount;

  /// No description provided for @staffIsAdmin.
  ///
  /// In ar, this message translates to:
  /// **'هاد حساب المدير، ما بيتغيّر من هون.'**
  String get staffIsAdmin;

  /// No description provided for @staffSelf.
  ///
  /// In ar, this message translates to:
  /// **'ما فيك تغيّر حسابك إنت.'**
  String get staffSelf;

  /// No description provided for @staffDone.
  ///
  /// In ar, this message translates to:
  /// **'تم.'**
  String get staffDone;

  /// No description provided for @staffAdmin.
  ///
  /// In ar, this message translates to:
  /// **'مدير'**
  String get staffAdmin;

  /// No description provided for @staffNone.
  ///
  /// In ar, this message translates to:
  /// **'ما في مساعدين لسّا.'**
  String get staffNone;

  /// No description provided for @staffNeedsServer.
  ///
  /// In ar, this message translates to:
  /// **'بيشتغل بعد تحديث السيرفر (0033).'**
  String get staffNeedsServer;

  /// No description provided for @catCar.
  ///
  /// In ar, this message translates to:
  /// **'ورشات سيارات'**
  String get catCar;

  /// No description provided for @catMoving.
  ///
  /// In ar, this message translates to:
  /// **'شركات نقل'**
  String get catMoving;

  /// No description provided for @catCleaning.
  ///
  /// In ar, this message translates to:
  /// **'شركات تنظيف'**
  String get catCleaning;

  /// No description provided for @catRealestate.
  ///
  /// In ar, this message translates to:
  /// **'مكاتب عقارات'**
  String get catRealestate;

  /// No description provided for @catHair.
  ///
  /// In ar, this message translates to:
  /// **'كوافيرات وحلاقين'**
  String get catHair;

  /// No description provided for @reqSearchName.
  ///
  /// In ar, this message translates to:
  /// **'دوّر باسم الزبون'**
  String get reqSearchName;

  /// No description provided for @chatToRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلباتي'**
  String get chatToRequests;

  /// No description provided for @pshareTitle.
  ///
  /// In ar, this message translates to:
  /// **'خلّي مكتب حلول يشوف ملفي'**
  String get pshareTitle;

  /// No description provided for @pshareOffNote.
  ///
  /// In ar, this message translates to:
  /// **'مطفى: أوراقك وأرقامك على موبايلك بس.'**
  String get pshareOffNote;

  /// No description provided for @pshareOnNote.
  ///
  /// In ar, this message translates to:
  /// **'مشغّل: المكتب بيشوف نسخة من أوراقك وأرقامك وبتتحدث لحالها، مشان يعبّيلك طلباتك. بتقدر تطفيه بأي وقت.'**
  String get pshareOnNote;

  /// No description provided for @pshareOnTitle.
  ///
  /// In ar, this message translates to:
  /// **'تشغيل مشاركة ملفك؟'**
  String get pshareOnTitle;

  /// No description provided for @pshareOnText.
  ///
  /// In ar, this message translates to:
  /// **'رح تنحفظ نسخة من أوراقك وأرقامك، وأوراق ولادك تحت 18 سنة (مع الصور)، بمكان خاص ما بيشوفه غير موظفين مكتب حلول، مشان يعبّولك طلباتك وأوراقك.\n\nأفراد العيلة الكبار (18 وفوق) بيدخلوا بس إذا علّمت عندهن «هو موافق».\n\nكل مرة بيفتح حدا من المكتب ملفك بتنسجل.\nإذا طفيته، بتنمسح النسخة من السيرفر.'**
  String get pshareOnText;

  /// No description provided for @pshareOnYes.
  ///
  /// In ar, this message translates to:
  /// **'موافق، شغّل'**
  String get pshareOnYes;

  /// No description provided for @pshareOffTitle.
  ///
  /// In ar, this message translates to:
  /// **'وقف المشاركة؟'**
  String get pshareOffTitle;

  /// No description provided for @pshareOffText.
  ///
  /// In ar, this message translates to:
  /// **'رح تنمسح نسخة ملفك من السيرفر، والمكتب ما عاد يشوفها. أوراقك على موبايلك بتضل متل ما هي. الأوراق اللي بعتها جوّا طلباتك بتضل بالطلب.'**
  String get pshareOffText;

  /// No description provided for @pshareOffYes.
  ///
  /// In ar, this message translates to:
  /// **'وقّف وامسح النسخة'**
  String get pshareOffYes;

  /// No description provided for @pshareOnDone.
  ///
  /// In ar, this message translates to:
  /// **'تمام، المكتب صار يشوف ملفك'**
  String get pshareOnDone;

  /// No description provided for @pshareOffDone.
  ///
  /// In ar, this message translates to:
  /// **'وقفت المشاركة وانمسحت النسخة'**
  String get pshareOffDone;

  /// No description provided for @pshareFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما زبط، تأكد من الإنترنت وجرب مرة تانية'**
  String get pshareFailed;

  /// No description provided for @pshareLogTitle.
  ///
  /// In ar, this message translates to:
  /// **'مين فتح ملفي'**
  String get pshareLogTitle;

  /// No description provided for @pshareLogEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لسا ما حدا فتحه'**
  String get pshareLogEmpty;

  /// No description provided for @pshareOffice.
  ///
  /// In ar, this message translates to:
  /// **'مكتب حلول'**
  String get pshareOffice;

  /// No description provided for @pshareOfficeBtn.
  ///
  /// In ar, this message translates to:
  /// **'ملفه الشخصي (شاركه معنا)'**
  String get pshareOfficeBtn;

  /// No description provided for @pshareOfficeNone.
  ///
  /// In ar, this message translates to:
  /// **'الزبون ما شارك ملفه الشخصي'**
  String get pshareOfficeNone;

  /// No description provided for @pshareOfficeUpdated.
  ///
  /// In ar, this message translates to:
  /// **'آخر تحديث: {date}'**
  String pshareOfficeUpdated(String date);

  /// No description provided for @pshareOfficeLogged.
  ///
  /// In ar, this message translates to:
  /// **'فتح هالملف بينسجل، والزبون بيشوفه.'**
  String get pshareOfficeLogged;

  /// No description provided for @authTile.
  ///
  /// In ar, this message translates to:
  /// **'جهّز معاملتك'**
  String get authTile;

  /// No description provided for @authTileSub.
  ///
  /// In ar, this message translates to:
  /// **'شو بيلزمك من أوراق؟'**
  String get authTileSub;

  /// No description provided for @authIntro.
  ///
  /// In ar, this message translates to:
  /// **'اختار المعاملة، ومنقارن مع أوراقك اللي عالموبايل. القوائم إرشادية، والمكتب بيشيك حالتك.'**
  String get authIntro;

  /// No description provided for @authSearch.
  ///
  /// In ar, this message translates to:
  /// **'دوّر: جوب سنتر، كيندرغلد، إقامة...'**
  String get authSearch;

  /// No description provided for @authGroupMoney.
  ///
  /// In ar, this message translates to:
  /// **'مساعدات مالية'**
  String get authGroupMoney;

  /// No description provided for @authGroupFamily.
  ///
  /// In ar, this message translates to:
  /// **'العيلة'**
  String get authGroupFamily;

  /// No description provided for @authGroupHousing.
  ///
  /// In ar, this message translates to:
  /// **'السكن'**
  String get authGroupHousing;

  /// No description provided for @authGroupResidence.
  ///
  /// In ar, this message translates to:
  /// **'الإقامة'**
  String get authGroupResidence;

  /// No description provided for @authNone.
  ///
  /// In ar, this message translates to:
  /// **'ما لقينا شي. جرّب كلمة تانية، أو ابعت طلب عادي.'**
  String get authNone;

  /// No description provided for @authOffice.
  ///
  /// In ar, this message translates to:
  /// **'الدائرة: {office}'**
  String authOffice(String office);

  /// No description provided for @authPapers.
  ///
  /// In ar, this message translates to:
  /// **'الأوراق اللي بتنطلب عادةً (إرشادية)'**
  String get authPapers;

  /// No description provided for @authHave.
  ///
  /// In ar, this message translates to:
  /// **'موجودة'**
  String get authHave;

  /// No description provided for @authMissing.
  ///
  /// In ar, this message translates to:
  /// **'ناقصة'**
  String get authMissing;

  /// No description provided for @authExpired.
  ///
  /// In ar, this message translates to:
  /// **'منتهية، مو صالحة'**
  String get authExpired;

  /// No description provided for @authCheck.
  ///
  /// In ar, this message translates to:
  /// **'مو محفوظة بأوراقي، شيك إذا معك'**
  String get authCheck;

  /// No description provided for @authAddMissing.
  ///
  /// In ar, this message translates to:
  /// **'إضافة المستند الناقص'**
  String get authAddMissing;

  /// No description provided for @authLocked.
  ///
  /// In ar, this message translates to:
  /// **'أوراقك مقفولة. افتحها لنشوف شو معك وشو ناقصك.'**
  String get authLocked;

  /// No description provided for @authUnlock.
  ///
  /// In ar, this message translates to:
  /// **'افتح أوراقي'**
  String get authUnlock;

  /// No description provided for @authCount.
  ///
  /// In ar, this message translates to:
  /// **'معك {have} من {all}'**
  String authCount(String have, String all);

  /// No description provided for @authSend.
  ///
  /// In ar, this message translates to:
  /// **'ابعت الطلب لمكتب حلول'**
  String get authSend;

  /// No description provided for @authConsentTitle.
  ///
  /// In ar, this message translates to:
  /// **'شو بدك تبعت مع الطلب؟'**
  String get authConsentTitle;

  /// No description provided for @authConsentNote.
  ///
  /// In ar, this message translates to:
  /// **'ما بيطلع شي من موبايلك إلا اللي بتختارو هون، وبيروح لمكتب حلول بس.'**
  String get authConsentNote;

  /// No description provided for @authConsentNone.
  ///
  /// In ar, this message translates to:
  /// **'ما في أوراق صالحة لتنبعت، رح تنبعت القائمة بس.'**
  String get authConsentNone;

  /// No description provided for @authConsentAgree.
  ///
  /// In ar, this message translates to:
  /// **'موافق إبعت اللي اخترتو لمكتب حلول'**
  String get authConsentAgree;

  /// No description provided for @authSent.
  ///
  /// In ar, this message translates to:
  /// **'وصل طلبك لمكتب حلول'**
  String get authSent;

  /// No description provided for @authOpenRequest.
  ///
  /// In ar, this message translates to:
  /// **'افتح الطلب'**
  String get authOpenRequest;

  /// No description provided for @authHead.
  ///
  /// In ar, this message translates to:
  /// **'بدي مساعدة بمعاملة'**
  String get authHead;

  /// No description provided for @authHaveTitle.
  ///
  /// In ar, this message translates to:
  /// **'بعتلكن هالأوراق:'**
  String get authHaveTitle;

  /// No description provided for @authMissingTitle.
  ///
  /// In ar, this message translates to:
  /// **'ناقصتني:'**
  String get authMissingTitle;

  /// No description provided for @authExpiredTitle.
  ///
  /// In ar, this message translates to:
  /// **'عندي بس منتهية:'**
  String get authExpiredTitle;

  /// No description provided for @authCheckTitle.
  ///
  /// In ar, this message translates to:
  /// **'لازم أتأكد منها:'**
  String get authCheckTitle;

  /// No description provided for @authNote.
  ///
  /// In ar, this message translates to:
  /// **'(القائمة إرشادية، المكتب بيشيك الحالة.)'**
  String get authNote;

  /// No description provided for @authNr.
  ///
  /// In ar, this message translates to:
  /// **'رقم:'**
  String get authNr;

  /// No description provided for @authUntil.
  ///
  /// In ar, this message translates to:
  /// **'صالح لـ'**
  String get authUntil;

  /// No description provided for @actMenu.
  ///
  /// In ar, this message translates to:
  /// **'إجراء'**
  String get actMenu;

  /// No description provided for @rejectAct.
  ///
  /// In ar, this message translates to:
  /// **'رفض الطلب'**
  String get rejectAct;

  /// No description provided for @rejectTitle.
  ///
  /// In ar, this message translates to:
  /// **'ليش منرفض الطلب؟'**
  String get rejectTitle;

  /// No description provided for @rejectR1.
  ///
  /// In ar, this message translates to:
  /// **'هاد الطلب برّا خدماتنا'**
  String get rejectR1;

  /// No description provided for @rejectR2.
  ///
  /// In ar, this message translates to:
  /// **'ما منقدر نساعدك فيه هلق'**
  String get rejectR2;

  /// No description provided for @rejectR3.
  ///
  /// In ar, this message translates to:
  /// **'ناقصنا معلومات، ابعته من جديد'**
  String get rejectR3;

  /// No description provided for @rejectNote.
  ///
  /// In ar, this message translates to:
  /// **'سبب بكلامك (اختياري)'**
  String get rejectNote;

  /// No description provided for @rejectSend.
  ///
  /// In ar, this message translates to:
  /// **'ارفض وابلّغ الزبون'**
  String get rejectSend;

  /// No description provided for @rejectedLine.
  ///
  /// In ar, this message translates to:
  /// **'للأسف ما قدرنا نقبل هالطلب.'**
  String get rejectedLine;

  /// No description provided for @rejectedDone.
  ///
  /// In ar, this message translates to:
  /// **'انرفض الطلب وانبلّغ الزبون'**
  String get rejectedDone;

  /// No description provided for @chatPinTitle.
  ///
  /// In ar, this message translates to:
  /// **'محادثة حلول'**
  String get chatPinTitle;

  /// No description provided for @chatPinSub.
  ///
  /// In ar, this message translates to:
  /// **'اكتب أو ابعت رسالة صوتية للمكتب بأي وقت'**
  String get chatPinSub;

  /// No description provided for @lawSpecOffice.
  ///
  /// In ar, this message translates to:
  /// **'ما بعرف، المكتب بيحدد'**
  String get lawSpecOffice;

  /// No description provided for @profileCity.
  ///
  /// In ar, this message translates to:
  /// **'المدينة (اختياري)'**
  String get profileCity;

  /// No description provided for @lawOffer1Label.
  ///
  /// In ar, this message translates to:
  /// **'تواصل مع محامي – 50 €'**
  String get lawOffer1Label;

  /// No description provided for @lawOffer1Text.
  ///
  /// In ar, this message translates to:
  /// **'منتواصل مع محامي مناسب، منشرحلو قضيتك، ومنحجزلك موعد عندو.\nأتعاب المحامي ورسوم المحكمة مو داخلة بالسعر، بتدفعها للمحامي مباشرة.'**
  String get lawOffer1Text;

  /// No description provided for @lawOffer2Label.
  ///
  /// In ar, this message translates to:
  /// **'متابعة القضية للآخر – 200 €'**
  String get lawOffer2Label;

  /// No description provided for @lawOffer2Text.
  ///
  /// In ar, this message translates to:
  /// **'منتابع قضيتك من البداية للنهاية: التواصل مع المحامي، الأوراق والترجمة، المواعيد، ومنخبّرك بكل جديد.\nنحن مو مكتب محاماة. أتعاب المحامي ورسوم المحكمة مو داخلة بالسعر، بتدفعها للمحامي مباشرة.'**
  String get lawOffer2Text;

  /// No description provided for @offerVmNote.
  ///
  /// In ar, this message translates to:
  /// **'بعد ما تدفع، بيطلعلك طلب توقيع الوكالة (مرة وحدة لكل الخدمات)، وبعدها منبلش.'**
  String get offerVmNote;

  /// No description provided for @officeMsgTitle.
  ///
  /// In ar, this message translates to:
  /// **'رسالة للزبون'**
  String get officeMsgTitle;

  /// No description provided for @officeMsgNote.
  ///
  /// In ar, this message translates to:
  /// **'بتنفتحلو طلب جديد اسمو «رسالة من حلول»، وبيوصلو إشعار، وبيرد جوّاه.'**
  String get officeMsgNote;

  /// No description provided for @officeMsgSend.
  ///
  /// In ar, this message translates to:
  /// **'ابعت'**
  String get officeMsgSend;

  /// No description provided for @officeMsgSent.
  ///
  /// In ar, this message translates to:
  /// **'انبعتت ✓'**
  String get officeMsgSent;

  /// No description provided for @officeMsgFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما انبعتت. جرّب كمان مرة.'**
  String get officeMsgFailed;

  /// No description provided for @dirSpecUnknown.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{محامي واحد اختصاصو مو معروف} other{{count} محامي اختصاصهن مو معروف}}'**
  String dirSpecUnknown(int count);

  /// No description provided for @dirSpecUnknownHint.
  ///
  /// In ar, this message translates to:
  /// **'ممكن يشتغلو بهالمجال، اتصل واسأل قبل.'**
  String get dirSpecUnknownHint;

  /// No description provided for @dirOfficial.
  ///
  /// In ar, this message translates to:
  /// **'من السجل الرسمي'**
  String get dirOfficial;

  /// No description provided for @specBraces.
  ///
  /// In ar, this message translates to:
  /// **'تقويم أسنان'**
  String get specBraces;

  /// No description provided for @specOralSurgery.
  ///
  /// In ar, this message translates to:
  /// **'جراحة فم وفك'**
  String get specOralSurgery;

  /// No description provided for @specImplant.
  ///
  /// In ar, this message translates to:
  /// **'زراعة أسنان'**
  String get specImplant;

  /// No description provided for @specIntegration.
  ///
  /// In ar, this message translates to:
  /// **'دورة اندماج'**
  String get specIntegration;

  /// No description provided for @specAlpha.
  ///
  /// In ar, this message translates to:
  /// **'تعليم قراءة وكتابة'**
  String get specAlpha;

  /// No description provided for @specDeaf.
  ///
  /// In ar, this message translates to:
  /// **'للصم'**
  String get specDeaf;

  /// No description provided for @draftRestored.
  ///
  /// In ar, this message translates to:
  /// **'رجّعنالك اللي كنت كاتبو قبل.'**
  String get draftRestored;

  /// No description provided for @draftDiscard.
  ///
  /// In ar, this message translates to:
  /// **'امسحو'**
  String get draftDiscard;

  /// No description provided for @reqDelete.
  ///
  /// In ar, this message translates to:
  /// **'احذف الطلب'**
  String get reqDelete;

  /// No description provided for @reqDeleteAsk.
  ///
  /// In ar, this message translates to:
  /// **'بدك تحذف هالطلب؟'**
  String get reqDeleteAsk;

  /// No description provided for @reqDeleteSub.
  ///
  /// In ar, this message translates to:
  /// **'بيختفي من طلباتك. المكتب بيشوف إنك حذفتو.'**
  String get reqDeleteSub;

  /// No description provided for @reqDeleted.
  ///
  /// In ar, this message translates to:
  /// **'انحذف الطلب'**
  String get reqDeleted;

  /// No description provided for @reqDeleteRefused.
  ///
  /// In ar, this message translates to:
  /// **'ما بتقدر تحذفو هلق: المكتب بلّش فيه أو دفعت. احكي مع المكتب.'**
  String get reqDeleteRefused;

  /// No description provided for @reqDeleteNotReady.
  ///
  /// In ar, this message translates to:
  /// **'الحذف لسا مو جاهز عالسيرفر، جرّب بعدين.'**
  String get reqDeleteNotReady;

  /// No description provided for @reqDeletedByClient.
  ///
  /// In ar, this message translates to:
  /// **'الزبون حذفه'**
  String get reqDeletedByClient;

  /// No description provided for @reqClientName.
  ///
  /// In ar, this message translates to:
  /// **'الزبون'**
  String get reqClientName;

  /// No description provided for @newMessage.
  ///
  /// In ar, this message translates to:
  /// **'رسالة جديدة'**
  String get newMessage;

  /// No description provided for @famOfficeOk.
  ///
  /// In ar, this message translates to:
  /// **'هو موافق يشوف مكتب حلول أوراقو'**
  String get famOfficeOk;

  /// No description provided for @famOfficeOkSub.
  ///
  /// In ar, this message translates to:
  /// **'لازم للكبار (18 وفوق): اسألو قبل. بدون هالعلامة أوراقو بتضل عموبايلك بس.'**
  String get famOfficeOkSub;

  /// No description provided for @reqJoinAsk.
  ///
  /// In ar, this message translates to:
  /// **'زيدها عالطلب المفتوح؟'**
  String get reqJoinAsk;

  /// No description provided for @reqJoinSub.
  ///
  /// In ar, this message translates to:
  /// **'عندك طلب مفتوح عن «{topic}» ولسا ما إجاك سعر. منزيد هالبوست عليه، أو منفتح طلب لحالو؟'**
  String reqJoinSub(String topic);

  /// No description provided for @reqJoinYes.
  ///
  /// In ar, this message translates to:
  /// **'زيدها عالمفتوح'**
  String get reqJoinYes;

  /// No description provided for @reqJoinNo.
  ///
  /// In ar, this message translates to:
  /// **'طلب لحالو'**
  String get reqJoinNo;

  /// No description provided for @reqJoined.
  ///
  /// In ar, this message translates to:
  /// **'انزادت عالطلب المفتوح'**
  String get reqJoined;

  /// No description provided for @dirHululOk.
  ///
  /// In ar, this message translates to:
  /// **'مؤكد من حلول'**
  String get dirHululOk;

  /// No description provided for @dirArabicYes.
  ///
  /// In ar, this message translates to:
  /// **'بيحكوا عربي'**
  String get dirArabicYes;

  /// No description provided for @dirArabicNo.
  ///
  /// In ar, this message translates to:
  /// **'ما بيحكوا عربي'**
  String get dirArabicNo;

  /// No description provided for @dashTitle.
  ///
  /// In ar, this message translates to:
  /// **'الأرقام'**
  String get dashTitle;

  /// No description provided for @dashOpen.
  ///
  /// In ar, this message translates to:
  /// **'طلبات مفتوحة'**
  String get dashOpen;

  /// No description provided for @dashNew.
  ///
  /// In ar, this message translates to:
  /// **'طلبات جديدة'**
  String get dashNew;

  /// No description provided for @dashMessages.
  ///
  /// In ar, this message translates to:
  /// **'رسائل جديدة'**
  String get dashMessages;

  /// No description provided for @dashClients.
  ///
  /// In ar, this message translates to:
  /// **'زبائن'**
  String get dashClients;

  /// No description provided for @dashPaid.
  ///
  /// In ar, this message translates to:
  /// **'انْدفع هالشهر'**
  String get dashPaid;

  /// No description provided for @dashWaitPay.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الدفع'**
  String get dashWaitPay;

  /// No description provided for @dashRating.
  ///
  /// In ar, this message translates to:
  /// **'راضيين'**
  String get dashRating;

  /// No description provided for @dashDirectory.
  ///
  /// In ar, this message translates to:
  /// **'تعديلات الدليل'**
  String get dashDirectory;

  /// No description provided for @dirReviewHint.
  ///
  /// In ar, this message translates to:
  /// **'دوّر على محامي أو دكتور أو أي محل، وعلّم «مؤكد من حلول» إذا بتعرفو منيح، و«بيحكوا عربي» بس بعد ما تتأكد بالتلفون. الزبائن بيشوفوا العلامة.'**
  String get dirReviewHint;

  /// No description provided for @dirReviewSearch.
  ///
  /// In ar, this message translates to:
  /// **'الاسم أو الشارع أو الرقم البريدي'**
  String get dirReviewSearch;

  /// No description provided for @dirReviewArabic.
  ///
  /// In ar, this message translates to:
  /// **'لازم تنراجع: مواقع فيها عربي'**
  String get dirReviewArabic;

  /// No description provided for @dirReviewArabicSub.
  ///
  /// In ar, this message translates to:
  /// **'موقعهن فيه حروف عربية بس ما في جملة واضحة إنهن بيحكوا عربي. اتصل وعلّم.'**
  String get dirReviewArabicSub;

  /// No description provided for @dirReviewFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما انحفظ، تأكد من الإنترنت'**
  String get dirReviewFailed;

  /// No description provided for @dirReviewDone.
  ///
  /// In ar, this message translates to:
  /// **'اللي تأكدنا منهن ({n})'**
  String dirReviewDone(String n);

  /// No description provided for @catJobs.
  ///
  /// In ar, this message translates to:
  /// **'شغل وشركات'**
  String get catJobs;

  /// No description provided for @specTemp.
  ///
  /// In ar, this message translates to:
  /// **'شركات وسيطة (Zeitarbeit)'**
  String get specTemp;

  /// No description provided for @specEmployer.
  ///
  /// In ar, this message translates to:
  /// **'معامل ومستودعات بتشغّل'**
  String get specEmployer;

  /// No description provided for @jobsNote.
  ///
  /// In ar, this message translates to:
  /// **'شركات موجودة بلايبزيغ وبتشغّل عمال (فحصنا إنو موجودة). الشركة الوسيطة بتوظّفك هي وبتبعتك تشتغل عند شركات تانية. ما منعرف إذا في شغل هلق: اتصل فيهن أو شوف موقعهن.'**
  String get jobsNote;

  /// No description provided for @specSecurity.
  ///
  /// In ar, this message translates to:
  /// **'أمن وحراسة'**
  String get specSecurity;

  /// No description provided for @specCare.
  ///
  /// In ar, this message translates to:
  /// **'رعاية وتمريض (Pflege)'**
  String get specCare;

  /// No description provided for @specConstruction.
  ///
  /// In ar, this message translates to:
  /// **'بناء وورشات'**
  String get specConstruction;

  /// No description provided for @homePlanTitle.
  ///
  /// In ar, this message translates to:
  /// **'اشترك، وكل أوراقك علينا'**
  String get homePlanTitle;

  /// No description provided for @homePlanBody.
  ///
  /// In ar, this message translates to:
  /// **'منتابعلك كل بوستاتك ومعاملاتك كل شهر، إلك ولعيلتك.'**
  String get homePlanBody;

  /// No description provided for @homePlanChip1.
  ///
  /// In ar, this message translates to:
  /// **'كل البوستات'**
  String get homePlanChip1;

  /// No description provided for @homePlanChip2.
  ///
  /// In ar, this message translates to:
  /// **'استشارات كل شهر'**
  String get homePlanChip2;

  /// No description provided for @homePlanChip3.
  ///
  /// In ar, this message translates to:
  /// **'إلك ولعيلتك'**
  String get homePlanChip3;

  /// No description provided for @homePlanPerMonth.
  ///
  /// In ar, this message translates to:
  /// **'بالشهر للشخص'**
  String get homePlanPerMonth;

  /// No description provided for @homePlanGo.
  ///
  /// In ar, this message translates to:
  /// **'شوف الاشتراك'**
  String get homePlanGo;

  /// No description provided for @nmTitleOne.
  ///
  /// In ar, this message translates to:
  /// **'وصلتك رسالة جديدة'**
  String get nmTitleOne;

  /// No description provided for @nmTitleMany.
  ///
  /// In ar, this message translates to:
  /// **'وصلك رسايل جديدة بـ {n} طلبات'**
  String nmTitleMany(int n);

  /// No description provided for @nmMore.
  ///
  /// In ar, this message translates to:
  /// **'و{n} كمان تحت'**
  String nmMore(int n);

  /// No description provided for @nmOffer.
  ///
  /// In ar, this message translates to:
  /// **'وصلك سعر من المكتب'**
  String get nmOffer;

  /// No description provided for @nmVollmacht.
  ///
  /// In ar, this message translates to:
  /// **'المكتب بدو منك توقيع وكالة'**
  String get nmVollmacht;

  /// No description provided for @nmPapers.
  ///
  /// In ar, this message translates to:
  /// **'المكتب بدو منك أوراق'**
  String get nmPapers;

  /// No description provided for @nmFile.
  ///
  /// In ar, this message translates to:
  /// **'رسالة صوتية أو ملف'**
  String get nmFile;

  /// No description provided for @inboxRejected.
  ///
  /// In ar, this message translates to:
  /// **'المكتب ما قدر ياخد طلبك'**
  String get inboxRejected;

  /// No description provided for @waitHours.
  ///
  /// In ar, this message translates to:
  /// **'{n} ساعة'**
  String waitHours(int n);

  /// No description provided for @waitDays.
  ///
  /// In ar, this message translates to:
  /// **'{n} يوم'**
  String waitDays(int n);

  /// No description provided for @lateTitle.
  ///
  /// In ar, this message translates to:
  /// **'الشغل المتأخر'**
  String get lateTitle;

  /// No description provided for @avgReply.
  ///
  /// In ar, this message translates to:
  /// **'متوسط أول رد (30 يوم)'**
  String get avgReply;

  /// No description provided for @lateCount.
  ///
  /// In ar, this message translates to:
  /// **'ناطرين رد أكتر من يوم'**
  String get lateCount;

  /// No description provided for @lateListTitle.
  ///
  /// In ar, this message translates to:
  /// **'عملاء ناطرين رد من المكتب'**
  String get lateListTitle;

  /// No description provided for @lateNone.
  ///
  /// In ar, this message translates to:
  /// **'ما في حدا ناطر أكتر من يوم. ممتاز!'**
  String get lateNone;

  /// No description provided for @lateWaits.
  ///
  /// In ar, this message translates to:
  /// **'ناطر من {wait}'**
  String lateWaits(String wait);

  /// No description provided for @staffWorkTitle.
  ///
  /// In ar, this message translates to:
  /// **'شغل الموظفين هالشهر'**
  String get staffWorkTitle;

  /// No description provided for @staffWorkNone.
  ///
  /// In ar, this message translates to:
  /// **'ما في ردود هالشهر لسا'**
  String get staffWorkNone;

  /// No description provided for @staffUnnamed.
  ///
  /// In ar, this message translates to:
  /// **'بلا اسم'**
  String get staffUnnamed;

  /// No description provided for @staffLines.
  ///
  /// In ar, this message translates to:
  /// **'{n} رد'**
  String staffLines(int n);

  /// No description provided for @moneyTitle.
  ///
  /// In ar, this message translates to:
  /// **'المصاري'**
  String get moneyTitle;

  /// No description provided for @moneyPrev.
  ///
  /// In ar, this message translates to:
  /// **'الشهر اللي قبل'**
  String get moneyPrev;

  /// No description provided for @moneyNext.
  ///
  /// In ar, this message translates to:
  /// **'الشهر اللي بعد'**
  String get moneyNext;

  /// No description provided for @moneyIncome.
  ///
  /// In ar, this message translates to:
  /// **'الدخل هالشهر'**
  String get moneyIncome;

  /// No description provided for @moneyConsult.
  ///
  /// In ar, this message translates to:
  /// **'منها استشارات'**
  String get moneyConsult;

  /// No description provided for @moneyServices.
  ///
  /// In ar, this message translates to:
  /// **'منها خدمات (أوراق ومعاملات)'**
  String get moneyServices;

  /// No description provided for @moneyCount.
  ///
  /// In ar, this message translates to:
  /// **'عدد الدفعات'**
  String get moneyCount;

  /// No description provided for @moneyCsv.
  ///
  /// In ar, this message translates to:
  /// **'ملف للمحاسب (Excel)'**
  String get moneyCsv;

  /// No description provided for @moneyCsvNote.
  ///
  /// In ar, this message translates to:
  /// **'فيه كل دفعة بهالشهر (التاريخ، العميل، الخدمة، المبلغ). الاشتراكات بتنحسب عن طريق Stripe، فخود تقرير Stripe معو.'**
  String get moneyCsvNote;

  /// No description provided for @subsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاشتراكات'**
  String get subsTitle;

  /// No description provided for @subsActive.
  ///
  /// In ar, this message translates to:
  /// **'مشتركين هلق'**
  String get subsActive;

  /// No description provided for @subsSplit.
  ///
  /// In ar, this message translates to:
  /// **'شهري / سنوي'**
  String get subsSplit;

  /// No description provided for @subsSplitValue.
  ///
  /// In ar, this message translates to:
  /// **'{m} / {y}'**
  String subsSplitValue(int m, int y);

  /// No description provided for @subsPeople.
  ///
  /// In ar, this message translates to:
  /// **'أشخاص داخلين بالاشتراكات'**
  String get subsPeople;

  /// No description provided for @subsIncome.
  ///
  /// In ar, this message translates to:
  /// **'دخل الاشتراكات بالشهر (تقريباً)'**
  String get subsIncome;

  /// No description provided for @subsEnding.
  ///
  /// In ar, this message translates to:
  /// **'لغوا وبيخلصوا بآخر المدة'**
  String get subsEnding;

  /// No description provided for @subsUnpaid.
  ///
  /// In ar, this message translates to:
  /// **'ما دفعوا'**
  String get subsUnpaid;

  /// No description provided for @moneyList.
  ///
  /// In ar, this message translates to:
  /// **'الدفعات'**
  String get moneyList;

  /// No description provided for @moneyNone.
  ///
  /// In ar, this message translates to:
  /// **'ما في دفعات بهالشهر.'**
  String get moneyNone;

  /// No description provided for @moneyOnline.
  ///
  /// In ar, this message translates to:
  /// **'أونلاين'**
  String get moneyOnline;

  /// No description provided for @moneyAtOffice.
  ///
  /// In ar, this message translates to:
  /// **'بالمكتب'**
  String get moneyAtOffice;

  /// No description provided for @annTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعلان لكل العملاء'**
  String get annTitle;

  /// No description provided for @annHint.
  ///
  /// In ar, this message translates to:
  /// **'بيوصل لكل العملاء: إشعار عالموبايل، وبيطلع فوق بالرئيسية. اكتب بس أخبار المكتب (عطلة، دوام، خدمة جديدة)، ولا مرة بيانات عميل.'**
  String get annHint;

  /// No description provided for @annTitleField.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get annTitleField;

  /// No description provided for @annTitleEx.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: المكتب مسكّر بالعطلة'**
  String get annTitleEx;

  /// No description provided for @annBodyField.
  ///
  /// In ar, this message translates to:
  /// **'النص'**
  String get annBodyField;

  /// No description provided for @annUntilDefault.
  ///
  /// In ar, this message translates to:
  /// **'بيضل بالرئيسية {n} يوم'**
  String annUntilDefault(int n);

  /// No description provided for @annUntil.
  ///
  /// In ar, this message translates to:
  /// **'بيضل بالرئيسية لحد {date}'**
  String annUntil(String date);

  /// No description provided for @annUntilPick.
  ///
  /// In ar, this message translates to:
  /// **'غيّر'**
  String get annUntilPick;

  /// No description provided for @annSend.
  ///
  /// In ar, this message translates to:
  /// **'ابعت لكل العملاء'**
  String get annSend;

  /// No description provided for @annConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'نبعتو لكل العملاء؟'**
  String get annConfirmTitle;

  /// No description provided for @annConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'كل العملاء رح يوصلهن إشعار عالموبايل. ما فيك ترجّع الإشعار، بس فيك تشيل الإعلان من التطبيق.'**
  String get annConfirmBody;

  /// No description provided for @annSent.
  ///
  /// In ar, this message translates to:
  /// **'انبعت لكل العملاء.'**
  String get annSent;

  /// No description provided for @annPast.
  ///
  /// In ar, this message translates to:
  /// **'الإعلانات اللي انبعتت'**
  String get annPast;

  /// No description provided for @annNone.
  ///
  /// In ar, this message translates to:
  /// **'ما في إعلانات لسا.'**
  String get annNone;

  /// No description provided for @annLive.
  ///
  /// In ar, this message translates to:
  /// **'ظاهر هلق'**
  String get annLive;

  /// No description provided for @annOver.
  ///
  /// In ar, this message translates to:
  /// **'خلص وقتو'**
  String get annOver;

  /// No description provided for @annFromOffice.
  ///
  /// In ar, this message translates to:
  /// **'من مكتب حلول'**
  String get annFromOffice;

  /// No description provided for @annClose.
  ///
  /// In ar, this message translates to:
  /// **'سكّر'**
  String get annClose;

  /// No description provided for @earlyStartCheck.
  ///
  /// In ar, this message translates to:
  /// **'بطلب منكم تبلّشوا فوراً، وعارف إنو حق التراجع بيخلص لما الخدمة تنعمل كاملة.'**
  String get earlyStartCheck;

  /// No description provided for @cancelEntry.
  ///
  /// In ar, this message translates to:
  /// **'ألغي اشتراكك هون'**
  String get cancelEntry;

  /// No description provided for @cancelEntrySub.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الاشتراك مع تأكيد'**
  String get cancelEntrySub;

  /// No description provided for @cancelWho.
  ///
  /// In ar, this message translates to:
  /// **'مين عم يلغي؟'**
  String get cancelWho;

  /// No description provided for @cancelName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get cancelName;

  /// No description provided for @cancelWhich.
  ///
  /// In ar, this message translates to:
  /// **'أي عقد؟'**
  String get cancelWhich;

  /// No description provided for @cancelContract.
  ///
  /// In ar, this message translates to:
  /// **'اشتراك حلول، {billing}، {n} شخص'**
  String cancelContract(String billing, int n);

  /// No description provided for @cancelKindOrdinary.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء عادي بأقرب موعد ممكن'**
  String get cancelKindOrdinary;

  /// No description provided for @cancelKindExtra.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء استثنائي لسبب مهم'**
  String get cancelKindExtra;

  /// No description provided for @cancelReason.
  ///
  /// In ar, this message translates to:
  /// **'سبب الإلغاء'**
  String get cancelReason;

  /// No description provided for @cancelReasonNeeded.
  ///
  /// In ar, this message translates to:
  /// **'اكتب السبب.'**
  String get cancelReasonNeeded;

  /// No description provided for @cancelEffectiveOn.
  ///
  /// In ar, this message translates to:
  /// **'الإلغاء بيصير ساري بتاريخ: {date}'**
  String cancelEffectiveOn(String date);

  /// No description provided for @cancelNow.
  ///
  /// In ar, this message translates to:
  /// **'ألغي الاشتراك هلق'**
  String get cancelNow;

  /// No description provided for @cancelNoSub.
  ///
  /// In ar, this message translates to:
  /// **'ما عندك اشتراك شغّال.'**
  String get cancelNoSub;

  /// No description provided for @cancelFailed.
  ///
  /// In ar, this message translates to:
  /// **'ما انحفظ الإلغاء. جرّب بعد شوي أو ابعت إيميل لـ info@hulul.de.'**
  String get cancelFailed;

  /// No description provided for @cancelDoneTitle.
  ///
  /// In ar, this message translates to:
  /// **'وصلنا إلغاء الاشتراك'**
  String get cancelDoneTitle;

  /// No description provided for @cancelDoneAt.
  ///
  /// In ar, this message translates to:
  /// **'وصل بتاريخ {date} الساعة {time}'**
  String cancelDoneAt(String date, String time);

  /// No description provided for @cancelDoneNote.
  ///
  /// In ar, this message translates to:
  /// **'صوّر الشاشة أو انسخ التأكيد. إذا كنت بأول 3 شهور، المكتب بيحكي معك عن رجعة المصاري.'**
  String get cancelDoneNote;

  /// No description provided for @cancelCopy.
  ///
  /// In ar, this message translates to:
  /// **'انسخ التأكيد'**
  String get cancelCopy;

  /// No description provided for @cancelCopied.
  ///
  /// In ar, this message translates to:
  /// **'اننسخ.'**
  String get cancelCopied;

  /// No description provided for @cancelledOn.
  ///
  /// In ar, this message translates to:
  /// **'ملغى بتاريخ {date}'**
  String cancelledOn(String date);

  /// No description provided for @officeSubCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغى بتاريخ {date}'**
  String officeSubCancelled(String date);

  /// No description provided for @pushOk.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات: شغّالة ✓'**
  String get pushOk;

  /// No description provided for @pushFailed.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات: ما اشتغلت – {err}'**
  String pushFailed(String err);

  /// No description provided for @pushStarting.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات: عم تتجهّز…'**
  String get pushStarting;

  /// No description provided for @pushNotSet.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات: مو مفعّلة بهالنسخة'**
  String get pushNotSet;

  /// No description provided for @pushRetry.
  ///
  /// In ar, this message translates to:
  /// **'جرّب مرة تانية'**
  String get pushRetry;

  /// No description provided for @nmBannerFrom.
  ///
  /// In ar, this message translates to:
  /// **'رسالة جديدة من {who}'**
  String nmBannerFrom(String who);

  /// No description provided for @nmBannerMany.
  ///
  /// In ar, this message translates to:
  /// **'عندك {n} رسائل جديدة بالطلبات'**
  String nmBannerMany(int n);

  /// No description provided for @nmBannerOffice.
  ///
  /// In ar, this message translates to:
  /// **'مكتب حلول'**
  String get nmBannerOffice;

  /// No description provided for @nmBannerClient.
  ///
  /// In ar, this message translates to:
  /// **'عميل'**
  String get nmBannerClient;

  /// No description provided for @nmBannerOpen.
  ///
  /// In ar, this message translates to:
  /// **'افتح'**
  String get nmBannerOpen;

  /// No description provided for @pshareNoAccess.
  ///
  /// In ar, this message translates to:
  /// **'السيرفر ما سمح بفتح الملف. ممكن العميل سكّر المشاركة أو الملف انحذف. جرّب تحدّث الصفحة.'**
  String get pshareNoAccess;
  String get categoryRequests;
  String get categoryRequestsSub;
  String get categoryAdvice;
  String get categoryAdviceSub;
  String get categoryDirectory;
  String get categoryDirectorySub;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
