// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Hulul Germany';

  @override
  String get navHome => 'Home';

  @override
  String get navSettings => 'My account';

  @override
  String get homeHello => 'Hello 👋';

  @override
  String get homeDirectorySection => 'Leipzig directory';

  @override
  String get serviceArrange => 'Book an appointment for me';

  @override
  String get privateOfficeNote =>
      'Hulul is a private office, not a public authority.';

  @override
  String get catDoctor => 'Doctors';

  @override
  String get catDentist => 'Dentists';

  @override
  String get catPsy => 'Psychotherapists';

  @override
  String get catLawyer => 'Law firms';

  @override
  String get catTax => 'Tax advisers';

  @override
  String get catAll => 'All';

  @override
  String get directorySearchHint => 'Search name, street or postcode';

  @override
  String directoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
      zero: 'No results',
    );
    return '$_temp0';
  }

  @override
  String get directoryEmpty => 'Nothing found. Try another word.';

  @override
  String get openInMaps => 'Open in maps';

  @override
  String get website => 'Website';

  @override
  String get osmAttribution =>
      'Directory data: © OpenStreetMap contributors (ODbL) · Overture Maps Foundation (CDLA-Permissive-2.0)';

  @override
  String get errorTitle => 'Something went wrong';

  @override
  String get retry => 'Try again';

  @override
  String get couldNotOpenLink => 'Could not open the link.';

  @override
  String version(String v) {
    return 'Version $v';
  }

  @override
  String get brandA => 'Hulul';

  @override
  String get brandB => 'Germany';

  @override
  String get consultSub => 'At the office or as an in-app call';

  @override
  String get socialNote =>
      'Hulul is a private office, not a public authority. We offer social, administrative and organisational help only.';

  @override
  String get navRequests => 'Requests';

  @override
  String get newRequest => 'New request';

  @override
  String get reqKind => 'What is it about?';

  @override
  String get kindLetter => 'I received a letter';

  @override
  String get kindApplication => 'Fill in an application or form';

  @override
  String get kindOther => 'Something else';

  @override
  String get reqTitle => 'Short title';

  @override
  String get reqTitleHint => 'e.g. Letter from the Jobcenter';

  @override
  String get reqDetails => 'Tell us what happened';

  @override
  String get reqDetailsHint => 'What did you receive and how can we help?';

  @override
  String get reqDeadline => 'Is there a deadline?';

  @override
  String get reqUrgent => 'Urgent';

  @override
  String get reqUrgentSub => 'Same-day answer if sent before 12:00';

  @override
  String get send => 'Send';

  @override
  String get required => 'Please fill in';

  @override
  String get reqSent => 'Request sent ✓';

  @override
  String get reqEmpty => 'You have not sent a request yet.';

  @override
  String get reqLocalNote =>
      'Test version: the request is stored on your device only and does not reach the office yet.';

  @override
  String get stepReceived => 'Received';

  @override
  String get stepReviewing => 'Reviewing';

  @override
  String get stepWorking => 'In progress';

  @override
  String get stepDone => 'Done';

  @override
  String replyBy(String date) {
    return 'Answer by $date';
  }

  @override
  String deadlineDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
      zero: 'Deadline today',
    );
    return '$_temp0';
  }

  @override
  String get deadlineOver => 'Deadline passed';

  @override
  String deadlineLabel(String date) {
    return 'Deadline: $date';
  }

  @override
  String sentOn(String date) {
    return 'Sent on $date';
  }

  @override
  String get pickDate => 'Pick a date';

  @override
  String get urgentTag => 'Urgent';

  @override
  String get freeHelp =>
      'Looking for free help? Public migration counselling (MBE) is free, e.g. online at mbeon.de';

  @override
  String get language => 'Language';

  @override
  String get consultTitle => 'Book a consultation';

  @override
  String get consultantRole => 'Social worker and legal guardian';

  @override
  String get consultantStudy => 'Graduate of HTWK Leipzig';

  @override
  String consultantYears(int years) {
    return '$years years of experience in Germany';
  }

  @override
  String get consultHow => 'How would you like to talk?';

  @override
  String get modeOffice => 'At the office';

  @override
  String get modeOfficeSub => 'Eisenbahnstr. 106, Leipzig';

  @override
  String get modeCall => 'In-app call';

  @override
  String get modeCallSub => 'From home, audio';

  @override
  String get consultLength => 'Duration';

  @override
  String minutes(int m) {
    return '$m min';
  }

  @override
  String get consultTopic => 'Topic';

  @override
  String get consultDay => 'Day';

  @override
  String get consultOtherDay => 'Other date';

  @override
  String get consultTime => 'Time';

  @override
  String get noSlots => 'Nothing free on this day. Please pick another day.';

  @override
  String get summary => 'Summary';

  @override
  String get total => 'Total';

  @override
  String get bookAndPay => 'Book';

  @override
  String get payNote =>
      'Online payment is not active in the test version yet; the booking is saved. If you cancel there is no refund; if the office cancels you get everything back.';

  @override
  String get bookingSaved => 'Appointment saved ✓';

  @override
  String get myBookings => 'My appointments';

  @override
  String get myRequests => 'My requests';

  @override
  String get statusAwaitingPayment => 'Awaiting payment';

  @override
  String get statusConfirmed => 'Confirmed';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get pickAll => 'Please choose duration, topic and time';

  @override
  String get topic_sozial => 'General social counselling';

  @override
  String get topic_jc => 'Jobcenter / citizen\'s benefit';

  @override
  String get topic_kg => 'Child, parental and housing benefit';

  @override
  String get topic_aufenthalt => 'Residence permit / renewal';

  @override
  String get topic_nieder => 'Permanent residence';

  @override
  String get topic_einb => 'German citizenship';

  @override
  String get topic_heirat => 'Getting married in Germany';

  @override
  String get topic_scheidung => 'Divorce';

  @override
  String get topic_unterhalt => 'Maintenance';

  @override
  String get topic_arbeit => 'Work / problems at work';

  @override
  String get topic_vertrag => 'Contracts (phone, internet, insurance)';

  @override
  String get topic_schule => 'Nursery / school';

  @override
  String get topic_miete => 'Housing / rent';

  @override
  String get topic_kk => 'Health insurance / pension';

  @override
  String get topic_pflege => 'Care / disability';

  @override
  String get topic_schulden => 'Debts / debt collection';

  @override
  String get topic_other => 'Other topic';

  @override
  String get deadlineYes => 'Yes, there is a deadline';

  @override
  String get deadlineNo => 'No / not sure';

  @override
  String get in1w => 'In 1 week';

  @override
  String get in2w => 'In 2 weeks';

  @override
  String get in1m => 'In 1 month';

  @override
  String get deadlineHint =>
      'Letters usually show it next to “Frist” or “bis zum”.';

  @override
  String get arrTitle => 'Book an appointment for me';

  @override
  String get arrIntro =>
      'You don\'t need to know a doctor or lawyer. Tell us what and where – we call, book the first suitable date in your times and let you know.';

  @override
  String get arrCat => 'With whom?';

  @override
  String get arrSpec => 'Specialty';

  @override
  String get arrSpecAny => 'Don\'t know / general';

  @override
  String get arrCity => 'City';

  @override
  String get arrPlz => 'Postcode';

  @override
  String get arrPlzHint => 'optional';

  @override
  String get arrPlzBad => 'Postcode has 5 digits';

  @override
  String get arrLang => 'Language';

  @override
  String get arrLangAr => 'Arabic if possible';

  @override
  String get arrLangAny => 'Doesn\'t matter';

  @override
  String get arrIns => 'Health insurance';

  @override
  String get insPublic => 'Public (gesetzlich)';

  @override
  String get insPrivate => 'Private (privat)';

  @override
  String get arrRef => 'Referral (Überweisung)';

  @override
  String get refHave => 'I have it';

  @override
  String get refLater => 'I\'ll send it later';

  @override
  String get refNo => 'Not needed';

  @override
  String get refNote =>
      'Most specialists want a referral from the family doctor, some don\'t. If you have one, take a photo or upload it. If you send it later, we start once it arrives.';

  @override
  String get arrWhy => 'What is it about, briefly?';

  @override
  String get arrWhyHint =>
      'e.g. knee pain for 2 months / lawyer for a traffic fine';

  @override
  String get arrUrg => 'How urgent?';

  @override
  String get urgNormal => 'Normal';

  @override
  String get urgUrgent => 'Urgent (within 7 days)';

  @override
  String get arrWin => 'Times that suit you';

  @override
  String get winMorning => 'Morning';

  @override
  String get winAfternoon => 'Afternoon';

  @override
  String get winAny => 'Any time';

  @override
  String get arrAvoid => 'When can you NOT? (optional)';

  @override
  String get arrAvoidHint => 'e.g. not Wednesdays, not after 3 pm';

  @override
  String get arrAlt => 'If there is no early date?';

  @override
  String get altOnlyThis => 'Only in my area';

  @override
  String get altSameNearby => 'Same specialty nearby';

  @override
  String get altEarliest => 'Earliest date anywhere suitable';

  @override
  String get arrFeeTitle => 'Arranging fee';

  @override
  String get arrFeeNote => 'You pay only if we find an appointment.';

  @override
  String get tip116117 =>
      'Tip: the official service 116117 gives a specialist date within 4 weeks if the referral has an urgency code. We can use it for you.';

  @override
  String get tipBeratungshilfe =>
      'Tip: on a low income you can get a Beratungshilfeschein from the local court; it covers most lawyer costs. We help with it.';

  @override
  String get arrConsentBook =>
      'I authorise Hulul to book an appointment in my name within my times and to share only my name, date of birth, insurance, phone number and the reason.';

  @override
  String get arrConsentFee =>
      'I pay the arranging fee only if an appointment was booked. If I cannot go, I cancel it myself at least 24 hours before (some practices charge no-show fees).';

  @override
  String get arrConsentsMissing => 'Please confirm both points';

  @override
  String get arrSent =>
      'Request received. We\'ll tell you as soon as the appointment is booked.';

  @override
  String get arrSentRef =>
      'Request received. Send us the referral and we start searching.';

  @override
  String get myArranged => 'Appointment requests';

  @override
  String get arrStSearching => 'Searching';

  @override
  String get arrStWaitingDocs => 'Waiting for referral';

  @override
  String get arrStBooked => 'Booked';

  @override
  String get arrStNotFound => 'Not found';

  @override
  String get arrStCancelled => 'Cancelled';

  @override
  String arrFeeOnSuccess(String fee) {
    return '$fee only if booked';
  }

  @override
  String get spec_general => 'General (Hausarzt)';

  @override
  String get spec_internal => 'Internal medicine';

  @override
  String get spec_ortho => 'Orthopaedics';

  @override
  String get spec_gyn => 'Gynaecology';

  @override
  String get spec_kids => 'Paediatrics';

  @override
  String get spec_psychiatry => 'Psychiatry/Neurology';

  @override
  String get spec_eye => 'Eyes';

  @override
  String get spec_ent => 'Ear, nose, throat';

  @override
  String get spec_skin => 'Skin';

  @override
  String get spec_uro => 'Urology';

  @override
  String get spec_surgery => 'Surgery';

  @override
  String get spec_radio => 'Radiology';

  @override
  String get spec_family => 'Family and divorce';

  @override
  String get spec_criminal => 'Criminal';

  @override
  String get spec_asylum => 'Asylum and residence';

  @override
  String get spec_labour => 'Employment';

  @override
  String get spec_rent => 'Rent and housing';

  @override
  String get spec_social => 'Jobcenter and social benefits';

  @override
  String get spec_traffic => 'Traffic';

  @override
  String get spec_inherit => 'Inheritance';

  @override
  String get spec_business => 'Companies and contracts';

  @override
  String get arrFillMissing =>
      'Something is missing – we took you to the first red field.';

  @override
  String get profileTitle => 'My details';

  @override
  String get profileSub => 'Name, date of birth, phone, insurance';

  @override
  String get profileIntro =>
      'We need these details to book appointments in your name. Fill them in once, change them any time.';

  @override
  String get profileName => 'Full name (as on your ID)';

  @override
  String get profileNameHint => 'e.g. Ahmad Al Ali';

  @override
  String get profileNameBad => 'Please first and last name';

  @override
  String get profileBirth => 'Date of birth';

  @override
  String get profilePhone => 'Phone number';

  @override
  String get profilePhoneBad => 'Phone number not valid';

  @override
  String get profilePrivacy =>
      'We share only these details and the reason with the practice or office, with nobody else.';

  @override
  String get profileSave => 'Save';

  @override
  String get profileSaved => 'Details saved';

  @override
  String get profileEdit => 'Edit';

  @override
  String get profileFill => 'Fill in my details';

  @override
  String get arrWho => 'We book for';

  @override
  String get arrNeedProfile =>
      'To book in your name we need your full name, date of birth and phone.';

  @override
  String get consultantName => 'Malek Alabdulah';

  @override
  String get attTitle => 'Attachments';

  @override
  String get attAdd => 'Add photo or PDF';

  @override
  String attHint(int n) {
    return 'Whole page, easy to read. Up to $n files, 3 MB each.';
  }

  @override
  String attTooMany(int n) {
    return 'At most $n files.';
  }

  @override
  String get attTooBig => 'The file is larger than 3 MB.';

  @override
  String get attWrongType => 'Only photos or PDF.';

  @override
  String get attStorageFull => 'No room on the device. Try a smaller file.';

  @override
  String get attRemove => 'Remove';

  @override
  String sizeKb(String n) {
    return '$n KB';
  }

  @override
  String sizeMb(String n) {
    return '$n MB';
  }

  @override
  String get refUpload => 'Photo or upload the referral';

  @override
  String get refFileMissing => 'Please photo or upload the referral.';

  @override
  String get refUploaded =>
      'Referral received. We are now looking for an appointment.';

  @override
  String get scanBtn => 'Scan';

  @override
  String get scanTitle => 'Scan document';

  @override
  String get scanTip =>
      'One page at a time, on a dark table, in good light. We crop, sharpen and make one PDF.';

  @override
  String get scanCamera => 'Take a page';

  @override
  String get scanGallery => 'From photos';

  @override
  String scanPage(int n) {
    return 'Page $n';
  }

  @override
  String get scanDone => 'Done, make PDF';

  @override
  String get scanWorking => 'One moment …';

  @override
  String get scanEmpty => 'No page yet.';

  @override
  String get scanFail => 'Could not open the photo.';

  @override
  String scanMax(int n) {
    return 'At most $n pages.';
  }

  @override
  String get navChat => 'Messages';

  @override
  String get chatTitle => 'Hulul office';

  @override
  String get chatSub => 'General questions · answers in office hours';

  @override
  String get chatLocalNote =>
      'Test version: messages stay on this device and do not reach the office yet.';

  @override
  String get chatEmpty =>
      'Write your question or scan your letter.\nWe reply in office hours.';

  @override
  String get chatHint => 'Write a message …';

  @override
  String get arabicSpeaks => 'Speaks Arabic';

  @override
  String get directoryArabicEmpty => 'No checked Arabic-speaking entries yet.';

  @override
  String get bookViaHulul => 'Book through Hulul';

  @override
  String get arrWishedPlace => 'Appointment wanted at:';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied ✓';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get save => 'Save';

  @override
  String get navWallet => 'Papers';

  @override
  String get walletTitle => 'My papers';

  @override
  String get walletNote =>
      'Keep your important papers here. They stay on your phone, locked with your PIN. The office sees only what you send with “Send to the office”, so it can fill in your forms.';

  @override
  String get walletOpenNote =>
      'Locks itself after 2 minutes idle or when you leave the app.';

  @override
  String get walletLock => 'Lock';

  @override
  String get walletOpen => 'Open';

  @override
  String get walletAdd => 'Add paper';

  @override
  String get walletEdit => 'Edit paper';

  @override
  String get walletMe => 'Me';

  @override
  String get walletSaved => 'Saved ✓';

  @override
  String get walletDeleteQ => 'Delete this paper?';

  @override
  String get walletDeleteNote =>
      'The paper and its photos are deleted from this device.';

  @override
  String get walletConsent =>
      'I agree that my papers (including sensitive data) are stored on this device.';

  @override
  String get walletConsentNeeded => 'Please agree first.';

  @override
  String get pinPick => 'Choose a 6-digit PIN:';

  @override
  String get pinNew => 'PIN';

  @override
  String get pinAgain => 'PIN again';

  @override
  String get pinSave => 'Save PIN and open';

  @override
  String get pinSixDigits => 'The PIN must have 6 digits.';

  @override
  String get pinNotSame => 'The PINs do not match.';

  @override
  String get pinForgetNote =>
      'Keep your PIN safe. Without it nobody can open the papers.';

  @override
  String get pinAsk => 'Enter PIN';

  @override
  String pinWrong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Wrong PIN. $n tries left.',
      one: 'Wrong PIN. 1 try left.',
    );
    return '$_temp0';
  }

  @override
  String pinWait(String time) {
    return '5 wrong tries. Try again after $time.';
  }

  @override
  String get wdType => 'Type of paper';

  @override
  String get wdResidence => 'Residence permit';

  @override
  String get wdPassport => 'Passport';

  @override
  String get wdIdCard => 'ID card';

  @override
  String get wdHealthCard => 'Health card';

  @override
  String get wdBirth => 'Birth certificate';

  @override
  String get wdMarriage => 'Marriage certificate';

  @override
  String get wdSchool => 'Certificates';

  @override
  String get wdOther => 'Other';

  @override
  String get wdPerson => 'Whose paper?';

  @override
  String get wdNumber => 'Number (if any)';

  @override
  String get wdNumberHint => 'e.g. passport number';

  @override
  String get wdExpiry => 'Valid until';

  @override
  String get wdExpiryPick => 'Pick a date';

  @override
  String get wdExpiryNote => 'We remind you 90 days before.';

  @override
  String get wdFiles => 'Photos of the paper';

  @override
  String get wdNote => 'Note';

  @override
  String expExpired(String date) {
    return 'Expired $date';
  }

  @override
  String expSoon(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ends in $n days',
      one: 'Ends tomorrow',
      zero: 'Ends today',
    );
    return '$_temp0';
  }

  @override
  String expUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get renewHelp => 'Help me renew';

  @override
  String renewTitle(String doc) {
    return 'Renewal: $doc';
  }

  @override
  String renewDetails(String date) {
    return 'Please help me renew this paper. Valid until $date. Which documents do I need?';
  }

  @override
  String get chatMicDenied =>
      'No microphone access. Please allow it in settings.';

  @override
  String get cardTitle => 'My details';

  @override
  String get cardNote =>
      'Every number sits next to its office, with the German name used in forms. Tap to copy.';

  @override
  String get cardFromProfile => 'Edit name, phone and insurer in my info';

  @override
  String get cardCopyAll => 'Copy all in German';

  @override
  String get cardPdf => 'PDF in German';

  @override
  String get cardBadFormat => 'The format is not right.';

  @override
  String get cardName => 'Full name';

  @override
  String get cardBirth => 'Date of birth';

  @override
  String get cardPhone => 'Phone';

  @override
  String get cardInsurer => 'Health insurer';

  @override
  String get cardKvnr => 'Health insurance number';

  @override
  String get cardAddress => 'Street and number';

  @override
  String get cardEmail => 'E-mail';

  @override
  String get cardFamily => 'Marital status';

  @override
  String get cardSteuer => 'Tax ID';

  @override
  String get cardRv => 'Pension insurance number';

  @override
  String get cardIban => 'IBAN';

  @override
  String get cardBg => 'Jobcenter number';

  @override
  String get cardKg => 'Child benefit number';

  @override
  String get cardWg => 'Housing benefit file number';

  @override
  String get cardAbh => 'Immigration office file number';

  @override
  String get planTitle => 'Subscription';

  @override
  String get planTile => 'Hulul subscription';

  @override
  String get planTileSub =>
      'All your letters included, with monthly consultations';

  @override
  String get planHero => 'Hulul subscription';

  @override
  String get planHeroSub => 'All official letters for you and your family.';

  @override
  String get planInc1 => 'All letters and official paperwork';

  @override
  String get planInc2 =>
      'Voice advice in the app: send a voice message, we answer';

  @override
  String get planInc4 => 'Appointment arranging without fee';

  @override
  String get planPeople => 'How many people?';

  @override
  String planPeopleCount(int n, int m) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'You + $m family members',
      one: 'Just you',
    );
    return '$_temp0';
  }

  @override
  String planPeopleSub(String base, String member) {
    return 'First person $base, each more $member';
  }

  @override
  String get planHowPay => 'How do you want to pay?';

  @override
  String get planMonthly => 'Monthly';

  @override
  String get planYearly => 'Yearly';

  @override
  String get planPerMonth => 'per month';

  @override
  String get planPerYear => 'per year, once';

  @override
  String planSave(String amount) {
    return 'Save $amount';
  }

  @override
  String planOfferSoon(String offer, String price) {
    return 'Launch offer: monthly sign-up 01/01/2027-31/01/2027, first month $offer instead of $price.';
  }

  @override
  String planOfferNow(String amount) {
    return 'Launch offer active: first month $amount off.';
  }

  @override
  String get planFirstPay => 'First payment';

  @override
  String planThenMonthly(String price) {
    return 'Then $price per month, at least 3 months, then cancel monthly.';
  }

  @override
  String planThenYearly(String price) {
    return 'After the year it turns monthly ($price) unless you cancel.';
  }

  @override
  String get planRuleMonthly =>
      'Monthly: at least 3 months, then cancel any time to the end of the month.';

  @override
  String get planRuleYearly =>
      'Yearly: paid once; no refund after the 14-day withdrawal period.';

  @override
  String get planRuleWiderruf =>
      'Withdrawal within 14 days: refund minus services used.';

  @override
  String get planRuleUnpaid => 'Unpaid: services pause, your papers stay open.';

  @override
  String get planSoon => 'Subscription opens at launch';

  @override
  String get planSoonNote =>
      'Payment is not active yet; it starts on 1 Jan 2027.';

  @override
  String get remTitle => 'Remind me before papers end';

  @override
  String get remSub =>
      '6 months, 3 months, 1 month, 1 week before and on the day. No paper names shown.';

  @override
  String get remWeb =>
      'Phone reminders work in the app. Here you see them in your papers and on the home page.';

  @override
  String get remDenied =>
      'Notifications are not allowed. Please allow them in settings.';

  @override
  String get notifTitle => 'Reminder from Hulul';

  @override
  String notifBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'A paper ends in $n days.',
      zero: 'A paper ends today.',
    );
    return '$_temp0';
  }

  @override
  String get homePapersWarn => 'A paper ends soon. Tap to see.';

  @override
  String get famAdd => 'Add family member';

  @override
  String get famEdit => 'Edit family member';

  @override
  String get famName => 'Name';

  @override
  String get famNameHint => 'Name as in the passport';

  @override
  String get famRelation => 'Relation';

  @override
  String get famBirth => 'Date of birth';

  @override
  String famDeleteQ(String name) {
    return 'Delete the file of $name?';
  }

  @override
  String get famDeleteNote => 'Details and all papers are deleted.';

  @override
  String famAge(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String get relSpouse => 'Spouse';

  @override
  String get relChild => 'Child';

  @override
  String get relParent => 'Parent';

  @override
  String get relSibling => 'Sibling';

  @override
  String get relOther => 'Other';

  @override
  String get legalSection => 'Legal';

  @override
  String get legalImpressum => 'Imprint';

  @override
  String get legalAgb => 'Terms';

  @override
  String get legalPrivacy => 'Privacy';

  @override
  String get legalWiderruf => 'Right of withdrawal';

  @override
  String get legalArabic => 'Arabic';

  @override
  String get legalGerman => 'German';

  @override
  String get legalNote =>
      'The German text is binding. Draft, still to be checked by a lawyer.';

  @override
  String legalVersion(String v) {
    return 'Version $v';
  }

  @override
  String get legalLoadError => 'Could not load the text.';

  @override
  String get consentTitle => 'My consents';

  @override
  String get consentSensitive => 'Sensitive data';

  @override
  String get consentSensitiveText =>
      'Photos of papers, residence and health data, voice messages (Art. 9 GDPR). Without it no papers and no files.';

  @override
  String get consentOn => 'Given';

  @override
  String get consentOff => 'Not given';

  @override
  String consentGivenAt(String date, String version) {
    return 'Given on $date, version $version';
  }

  @override
  String get consentAgree => 'I agree';

  @override
  String get consentWithdraw => 'Withdraw consent';

  @override
  String get consentWithdrawQ => 'Really withdraw?';

  @override
  String get consentWithdrawText =>
      'Deleted: papers, family files, my details, all photos, files and voice messages, referral photos. Text messages and requests stay.';

  @override
  String get consentWithdrawYes => 'Delete and withdraw';

  @override
  String get consentWithdrawn => 'Consent withdrawn, data deleted.';

  @override
  String get consentAskTitle => 'Before you send files';

  @override
  String get consentAskText =>
      'Photos and voice messages contain sensitive data. We need your consent. You can withdraw it any time.';

  @override
  String get consentReadPrivacy => 'Read privacy policy';

  @override
  String get exportTitle => 'Copy of my papers – Hulul';

  @override
  String exportMade(String date) {
    return 'Made on $date';
  }

  @override
  String get exportNotIncluded => 'Files not included';

  @override
  String get exportButton => 'Copy of my papers (PDF)';

  @override
  String get exportFirst => 'Download a copy first';

  @override
  String get exportWorking => 'One moment …';

  @override
  String get renewListTitle => 'Papers for the renewal';

  @override
  String get renewIntro =>
      'These papers are usually needed. Tick what you have.';

  @override
  String get renewPassport => 'Valid passport';

  @override
  String get renewPermit => 'Current residence permit';

  @override
  String get renewPhoto => 'Biometric photo';

  @override
  String get renewRegistration => 'Registration certificate';

  @override
  String get renewRent => 'Rental contract';

  @override
  String get renewIncome => 'Proof of income';

  @override
  String get renewInsurance => 'Health insurance proof';

  @override
  String get renewChildren => 'For children: school/nursery';

  @override
  String renewCount(String have, String all) {
    return '$have of $all ready';
  }

  @override
  String get renewNote =>
      'General list. The office may ask for more depending on your case.';

  @override
  String get renewSend => 'Send the list to Hulul';

  @override
  String get renewHaveTitle => 'I have:';

  @override
  String get renewMissingTitle => 'Still missing:';

  @override
  String get helpTitle => 'Help';

  @override
  String get helpTileSub => 'Emergency numbers and FAQ';

  @override
  String get helpNumbersTitle => 'Emergency and help in Germany';

  @override
  String get helpNumbersSub =>
      'Free calls. Tap to call. Hulul is not an emergency service.';

  @override
  String get helpEmergency => 'Ambulance and fire';

  @override
  String get helpEmergencySub => 'Danger to life, accident, fire';

  @override
  String get helpPolice => 'Police';

  @override
  String get helpPoliceSub => 'Crime, threat';

  @override
  String get helpDoctor => 'Doctor on call';

  @override
  String get helpDoctorSub => 'Not life-threatening, practices closed';

  @override
  String get helpPoison => 'Poison centre';

  @override
  String get helpPoisonSub => 'Poisoning';

  @override
  String get helpWomen => 'Violence against women helpline';

  @override
  String get helpWomenSub => '24 h, anonymous, with interpreters';

  @override
  String get helpCrisis => 'Crisis line';

  @override
  String get helpCrisisSub => 'Around the clock, anonymous';

  @override
  String get helpChildren => 'Children and youth line';

  @override
  String get helpChildrenSub => 'For children and teens';

  @override
  String helpCallFailed(String number) {
    return 'Could not start the call. Dial $number.';
  }

  @override
  String get faqTitle => 'FAQ';

  @override
  String get faqQ1 => 'Is Hulul an authority?';

  @override
  String get faqA1 => 'No, a private office in Leipzig.';

  @override
  String get faqQ2 => 'Legal advice?';

  @override
  String get faqA2 => 'No. For legal questions we help you find a lawyer.';

  @override
  String get faqQ3 => 'Where are my papers stored?';

  @override
  String get faqA3 =>
      'On your phone, locked with your PIN. The office sees only the papers and numbers you choose to send with “Send to the office”, so it can fill in your forms.';

  @override
  String get faqQ4 => 'What does a consultation cost?';

  @override
  String get faqA4 => '15 min 15 €, 30 min 25 €.';

  @override
  String get faqQ5 => 'Forgot the PIN?';

  @override
  String get faqA5 => 'The PIN cannot be recovered.';

  @override
  String get faqQ6 => 'Where is the office?';

  @override
  String get faqA6 => 'Eisenbahnstr. 106, 04315 Leipzig.';

  @override
  String get welcomeSkip => 'Skip';

  @override
  String get welcomeNext => 'Next';

  @override
  String get welcomeStart => 'Let’s start';

  @override
  String get welcome1Title => 'Welcome to Hulul';

  @override
  String get welcome1Text =>
      'An office in Leipzig helps you with papers and appointments, in Arabic.';

  @override
  String get welcome2Title => 'A letter you don’t understand?';

  @override
  String get welcome2Text =>
      'Scan it and send it; we explain and help with the reply.';

  @override
  String get welcome3Title => 'Need an appointment?';

  @override
  String get welcome3Text =>
      'We book appointments for you at the doctor, lawyer or office.';

  @override
  String get welcome4Title => 'Your papers, safe';

  @override
  String get welcome4Text =>
      'On your phone, locked with your PIN, with reminders before they end.';

  @override
  String get authTitle => 'My Hulul account';

  @override
  String authCodeSent(String email) {
    return 'Code sent to $email. Check spam too.';
  }

  @override
  String get authTerms =>
      'I accept the terms and have read the privacy policy.';

  @override
  String get authTermsNeeded => 'Please accept the terms first.';

  @override
  String get authBadEmail => 'E-mail is not valid.';

  @override
  String get authBadCode => 'The code has 6 digits.';

  @override
  String get authWrongCode => 'Wrong or expired code.';

  @override
  String get authTooMany => 'Too many tries, please wait.';

  @override
  String get authNetwork => 'No connection.';

  @override
  String get authSendFailed => 'Not sent. Check the internet and try again.';

  @override
  String get payNow => 'Pay now (secure)';

  @override
  String get payNotReady =>
      'Online payment is coming soon. Your booking is saved.';

  @override
  String get payFailed =>
      'Could not open the payment page. Try again later from \"My requests\".';

  @override
  String get accountDelete => 'Delete my account';

  @override
  String get accountDeleteTitle => 'Delete account for good';

  @override
  String get accountDeleteText =>
      'Your account and everything at Hulul is deleted: details, requests with files, messages, bookings, consents. This cannot be undone. \"My papers\" are only on this phone and go with the app. Invoices the law requires stay with the payment provider.';

  @override
  String get accountDeleteType => 'Type DELETE to confirm';

  @override
  String get accountDeleteWord => 'DELETE';

  @override
  String get accountDeleteYes => 'Delete for good';

  @override
  String get accountDeleted => 'Your account was deleted.';

  @override
  String get accountDeleteFailed =>
      'Could not delete right now. Check the internet or write to us.';

  @override
  String get chatInbox => 'Client messages';

  @override
  String get chatInboxEmpty => 'No messages from clients yet.';

  @override
  String get chatUnknownClient => 'Client without a name';

  @override
  String get chatMedia => 'Photo or voice';

  @override
  String get chatToAnswer => 'Needs a reply';

  @override
  String get payOnline => 'Online (card or PayPal)';

  @override
  String get payAtOffice => 'At the office on the day';

  @override
  String get payRemoteOnly =>
      'Remote consultations are paid online only: card or PayPal.';

  @override
  String get statusPayAtOffice => 'Pay at the office';

  @override
  String get authGateTitle => 'To go on, you need an account (free)';

  @override
  String get signupTitle => 'Tell us who you are';

  @override
  String get signupIntro =>
      'Your name and phone number, so we know who is writing and can reach you. The rest is optional and can be added later under “My account”.';

  @override
  String get signupSave => 'Done, go on';

  @override
  String get accountComplete => 'Complete your details';

  @override
  String get accountCompleteSub => 'Name and phone number';

  @override
  String get profileSaveFailed =>
      'Not saved. Check the internet and try again.';

  @override
  String get authSendCode => 'Send code';

  @override
  String get authCode => 'Code';

  @override
  String get authConfirm => 'Confirm';

  @override
  String get authDone => 'Signed in ✓';

  @override
  String get authSignIn => 'Sign in or create an account';

  @override
  String get authSignInSub => 'So your requests reach the office';

  @override
  String authSignedIn(String email) {
    return 'Signed in as $email';
  }

  @override
  String get authSignOut => 'Sign out';

  @override
  String get exportOpenWallet => 'Please open your papers with the PIN first.';

  @override
  String get exitTitle => 'Do you really want to leave the app?';

  @override
  String get exitYes => 'Leave';

  @override
  String get exitNo => 'No, stay';

  @override
  String get agency_jobcenter => 'Jobcenter';

  @override
  String get agency_familienkasse => 'Familienkasse (child benefit)';

  @override
  String get agency_kinderzuschlag => 'Kinderzuschlag';

  @override
  String get agency_auslaenderbehoerde => 'Immigration office';

  @override
  String get agency_krankenkasse => 'Health insurance';

  @override
  String get agency_finanzamt => 'Tax office';

  @override
  String get agency_wohngeld => 'Housing benefit';

  @override
  String get agency_rentenversicherung => 'Pension insurance';

  @override
  String get agency_schuleKita => 'School / daycare';

  @override
  String get agency_sozialamt => 'Social welfare office';

  @override
  String get agency_other => 'Other / not sure';

  @override
  String get reqAgency => 'From which office?';

  @override
  String get threadHint => 'Write to the office about this request…';

  @override
  String get threadTitle => 'Conversation on this request';

  @override
  String get threadEmpty =>
      'The office\'s answer appears here like a chat, with a notification.';

  @override
  String get officeName => 'Hulul office';

  @override
  String get officeMode => 'Switch between office and client';

  @override
  String get officeModeOn =>
      'You are in as the Hulul office. Clients never see internal notes.';

  @override
  String get asOffice => 'Office reply';

  @override
  String get asNote => 'Internal note';

  @override
  String get noteTag => 'Internal note – hidden from the client';

  @override
  String get newReply => 'New reply';

  @override
  String caseFile(String agency) {
    return '$agency file';
  }

  @override
  String get caseFileSub =>
      'All requests, answers and work done with this office, by date.';

  @override
  String caseRequests(int n) {
    return '$n requests';
  }

  @override
  String get caseNotes => 'Work notes';

  @override
  String get caseNoNotes => 'No notes yet.';

  @override
  String get chatReply => 'Reply';

  @override
  String get chatCopy => 'Copy';

  @override
  String get chatCopied => 'Text copied';

  @override
  String get chatDelete => 'Delete on my phone';

  @override
  String get chatDeleteAsk => 'Delete this message on your phone?';

  @override
  String get chatYou => 'You';

  @override
  String get chatPhoto => 'Photo';

  @override
  String get chatVoiceMsg => 'Voice message';

  @override
  String get chatFileMsg => 'File';

  @override
  String get chatSwipeTip =>
      'Swipe a message to reply, or press and hold to copy or delete it.';

  @override
  String get secIdentity => 'ID and residence';

  @override
  String get secHealth => 'Health';

  @override
  String get secFamily => 'Family';

  @override
  String get secSchool => 'School and certificates';

  @override
  String get secOther => 'Other papers';

  @override
  String get boardTitle => 'Status of your papers';

  @override
  String get stExpired => 'Expired';

  @override
  String get stSoon => 'Ending soon';

  @override
  String get stOk => 'Valid';

  @override
  String get stNone => 'No date';

  @override
  String get showAll => 'Show all';

  @override
  String get filterEmpty => 'No papers with this status.';

  @override
  String get missingTitle => 'Basic papers missing – tap to add:';

  @override
  String get inPlan => 'Included in your plan';

  @override
  String get subTest => 'Test: treat me as a subscriber';

  @override
  String get subTestOn =>
      'The app now treats you as a subscriber (voice messages, free arranging). Test only, no payment.';

  @override
  String get subTestOff => 'Off = how it looks without a plan.';

  @override
  String get voiceLockedTitle => 'Voice messages after your first request';

  @override
  String get voiceLockedText =>
      'Text, photos and files are always open. Voice messages are free too; they open after your first request: post, consultation, appointment or interpreter.';

  @override
  String get voiceLockedBtn => 'See the services';

  @override
  String get provTile => 'Register as translator or specialist';

  @override
  String get provTileSub =>
      'Translators, doctors, lawyers, tax, therapy… checked by the office';

  @override
  String get provTitle => 'Register as a provider';

  @override
  String get provIntro =>
      'Fill in your details and upload proof (certificate or licence). The office checks it; only then are you shown in the app. Free, no commission.';

  @override
  String get provKind => 'What do you do?';

  @override
  String get provTranslator => 'Translator';

  @override
  String get provDoctor => 'Doctor';

  @override
  String get provLawyer => 'Lawyer';

  @override
  String get provTax => 'Tax adviser';

  @override
  String get provTherapist => 'Therapist';

  @override
  String get provOther => 'Other specialist';

  @override
  String get provName => 'Full name';

  @override
  String get provNameErr => 'First and last name';

  @override
  String get provLangs => 'Your languages';

  @override
  String get provLangsErr =>
      'At least one language (translators: besides German)';

  @override
  String get provPlz => 'Postcode';

  @override
  String get provPlzErr => '5 digits';

  @override
  String get provPhone => 'Phone';

  @override
  String get provAbout => 'About you (optional)';

  @override
  String get provAboutHint => 'Experience, field, hours…';

  @override
  String get provProof => 'Proof';

  @override
  String get provProofHint =>
      'Translator certificate, licence or degree. Only the office sees it.';

  @override
  String get provConsent =>
      'I agree that the office checks my data and that name, languages and area are shown after approval.';

  @override
  String get provSend => 'Send registration';

  @override
  String get provPending => 'Being checked';

  @override
  String get provPendingText =>
      'We check your papers and answer within 2 working days.';

  @override
  String get provApproved => 'Approved';

  @override
  String get provApprovedText => 'You are now shown in the app.';

  @override
  String get provRejected => 'Not approved';

  @override
  String get provRejectedText =>
      'Message the office what is missing, or withdraw and send again.';

  @override
  String get provApprove => 'Approve';

  @override
  String get provReject => 'Reject';

  @override
  String get provWithdraw => 'Withdraw and delete my papers';

  @override
  String get langAr => 'Arabic';

  @override
  String get langDe => 'German';

  @override
  String get langEn => 'English';

  @override
  String get langKu => 'Kurdish';

  @override
  String get langFa => 'Persian';

  @override
  String get langTr => 'Turkish';

  @override
  String get langFr => 'French';

  @override
  String get langRu => 'Russian';

  @override
  String get langUk => 'Ukrainian';

  @override
  String get officeTitle => 'Admin board';

  @override
  String get officeTile => 'Admin board';

  @override
  String get officeTileSub => 'Requests and messages that need an answer now';

  @override
  String get kpiToAnswer => 'To answer';

  @override
  String get kpiLate => 'Late';

  @override
  String get kpiUrgent => 'Urgent';

  @override
  String get kpiOpen => 'Open';

  @override
  String get officeQueue => 'Needs an answer';

  @override
  String get officeQueueSub => 'Order: late, urgent, nearest deadline.';

  @override
  String get officeQueueEmpty => 'Nothing waiting.';

  @override
  String get lateTag => 'Reply overdue';

  @override
  String get officeArrange => 'Appointments to find';

  @override
  String get officeBookings => 'Upcoming consultations';

  @override
  String get officeProviders => 'Provider sign-ups';

  @override
  String get officeNothing => 'Nothing right now.';

  @override
  String get dirProviders => 'Translators & specialists';

  @override
  String get dirProvidersEmpty =>
      'No checked providers yet. The office adds them before launch.';

  @override
  String get dirProvidersNote =>
      'Checked by the office. Agreement and payment directly with them.';

  @override
  String get call => 'Call';

  @override
  String get bioTitle => 'Open with fingerprint';

  @override
  String get bioSub =>
      'Faster than the PIN. The PIN still works; switch on again after changing it.';

  @override
  String get bioOpen => 'Open with fingerprint';

  @override
  String get bioReason => 'Open your papers';

  @override
  String get inboxTitle => 'Notifications';

  @override
  String get inboxEmpty =>
      'No notifications yet.\nAnswers and status changes appear here.';

  @override
  String get inboxAnswer => 'New answer from the office';

  @override
  String get serviceInterpret => 'Request a translator';

  @override
  String get intTitle => 'Request a translator';

  @override
  String get intIntro =>
      'Tell us what you need. We find a checked translator and send you name and number. You agree the price directly.';

  @override
  String get intWhat => 'What do you need?';

  @override
  String get intAppointment => 'Someone to come to an appointment';

  @override
  String get intPhone => 'Phone interpreting';

  @override
  String get intDocument => 'Translate a document';

  @override
  String get intLang => 'Language (with German)';

  @override
  String get intWhen => 'When?';

  @override
  String get intWhenErr => 'Pick date and time';

  @override
  String get intPastErr => 'This time has passed';

  @override
  String get intUrgent => 'Urgent: under 48 hours';

  @override
  String get intDuration => 'About how long?';

  @override
  String get intMedical => 'Doctor or hospital';

  @override
  String get intMedicalSub =>
      'We tell the translator so they can prepare. Emergency: 112.';

  @override
  String get intMedicalTag => 'Medical';

  @override
  String get intPlace => 'Where?';

  @override
  String get intPlaceHint => 'Practice/office and street';

  @override
  String get intCertified => 'Certified translation';

  @override
  String get intCertifiedSub =>
      'For authorities and courts; the original is often needed.';

  @override
  String get intCertifiedTag => 'Certified';

  @override
  String get intPages => 'Photograph the document (all pages)';

  @override
  String get intNote => 'Anything else? (optional)';

  @override
  String get intNoteHint => 'Female translator, dialect, court…';

  @override
  String get intMoneyNote =>
      'Hulul only connects you, no commission. Price and payment directly with the translator.';

  @override
  String get intSend => 'Send request';

  @override
  String get intSent => 'Request received, we are searching.';

  @override
  String get intSearching => 'Searching';

  @override
  String get intOffered => 'Found';

  @override
  String get intConfirmed => 'Agreed';

  @override
  String get intNotFound => 'Not found';

  @override
  String get intYourTranslator => 'Your translator:';

  @override
  String get intConfirm => 'OK, agreed';

  @override
  String get intFound => 'Found one';

  @override
  String get intNotFoundBtn => 'Not found';

  @override
  String get intOfferTitle => 'Translator details';

  @override
  String get intOfferNote => 'Note for the client';

  @override
  String get intOfferNoteHint => 'e.g. 40 €/hour, will call today';

  @override
  String get intOfferSend => 'Send to client';

  @override
  String get myInterpret => 'Translator requests';

  @override
  String get lettersTitle => 'Ready German messages';

  @override
  String get lettersTile => 'Ready German messages';

  @override
  String get lettersIntro =>
      'Pick a message, fill in a few details, copy or send it.';

  @override
  String get lettersNote =>
      'Simple messages, no legal advice or objection. For deadlines or problems, send us the letter.';

  @override
  String get lettersPreview => 'Your message';

  @override
  String get lettersSubject => 'Betreff';

  @override
  String get lettersFillFirst => 'Fill in the required fields.';

  @override
  String get lettersEmail => 'E-mail';

  @override
  String get lgSchool => 'School and daycare';

  @override
  String get lgWork => 'Work';

  @override
  String get lgAppointments => 'Appointments';

  @override
  String get lgOffices => 'Offices';

  @override
  String get lgHome => 'Home';

  @override
  String get ltSchoolSick => 'Child sick today';

  @override
  String get ltSchoolExcuse => 'Excuse for missed days';

  @override
  String get ltWorkSick => 'Sick note to employer';

  @override
  String get ltCancel => 'Cancel an appointment';

  @override
  String get ltMove => 'Move an appointment';

  @override
  String get ltRequest => 'Ask for an appointment';

  @override
  String get ltDocs => 'Send requested papers';

  @override
  String get ltStatus => 'Ask about the state of my case';

  @override
  String get ltRepair => 'Report a repair to the landlord';

  @override
  String get lmSchoolSick => 'Says your child is sick and will not come.';

  @override
  String get lmSchoolExcuse => 'Asks to excuse missed days, with the reason.';

  @override
  String get lmWorkSick =>
      'Sick note. Tell your employer the same day before work starts.';

  @override
  String get lmCancel =>
      'Cancels the appointment, optionally asks for a new one.';

  @override
  String get lmMove =>
      'Asks to move the appointment, with times that suit you.';

  @override
  String get lmRequest => 'Asks for an appointment about your topic.';

  @override
  String get lmDocs => 'Sends the requested papers. Remember the attachments.';

  @override
  String get lmStatus =>
      'Polite question about the state of your case, not an objection.';

  @override
  String get lmRepair => 'Reports a problem and asks for a repair.';

  @override
  String get lfYourName => 'Your full name';

  @override
  String get lfPlace => 'Where?';

  @override
  String get lfAnrede => 'Salutation';

  @override
  String get lfAnredeHint => 'Without a name: Sehr geehrte Damen und Herren.';

  @override
  String get lfLastName => 'Last name';

  @override
  String get lfChild => 'Child name';

  @override
  String get lfClass => 'Class';

  @override
  String get lfFrom => 'From';

  @override
  String get lfTo => 'Until';

  @override
  String get lfReason => 'Reason';

  @override
  String get lfEau => 'Doctor sends the sick note electronically (eAU)';

  @override
  String get lfDate => 'Date';

  @override
  String get lfTime => 'Time';

  @override
  String get lfPickTime => 'Pick a time';

  @override
  String get lfNumber => 'File or customer number';

  @override
  String get lfNewOne => 'Ask for a new appointment';

  @override
  String get lfFree => 'Times that suit you';

  @override
  String get lfTopic => 'Topic';

  @override
  String get lfDocs => 'Papers (one per line)';

  @override
  String get lfDocsHint => 'Kontoauszüge\nMietvertrag';

  @override
  String get lfWhat => 'What did you submit?';

  @override
  String get lfAddress => 'Flat address';

  @override
  String get lfProblem => 'Problem';

  @override
  String get loSchool => 'School';

  @override
  String get loKita => 'Daycare';

  @override
  String get loNone => 'No name';

  @override
  String get loFrau => 'Ms (Frau)';

  @override
  String get loHerr => 'Mr (Herr)';

  @override
  String get loSick => 'Illness';

  @override
  String get loDoctor => 'Doctor appointment';

  @override
  String get loFamily => 'Family reason';

  @override
  String get optional => 'optional';

  @override
  String get intDelivered => 'Delivered';

  @override
  String intForTranslator(String name) {
    return 'Your request goes directly to $name. Price and payment directly.';
  }

  @override
  String get intPagesCount => 'How many pages? (optional)';

  @override
  String intShareConsent(int days) {
    return 'I agree that the checked translator who takes the request may see the papers to quote and translate. Deleted $days days after the end.';
  }

  @override
  String intShareConsentNamed(String name, int days) {
    return 'I agree that $name may see the papers to quote and translate. Deleted $days days after the end.';
  }

  @override
  String get intTakeTitle => 'Take the request and send your price';

  @override
  String get intPrice => 'Price';

  @override
  String get intPriceHint => 'e.g. 45 € for 2 pages incl. VAT';

  @override
  String get intDue => 'Delivery date';

  @override
  String intPagesShown(int n) {
    return '$n page(s)';
  }

  @override
  String intWanted(String name) {
    return 'Asked for: $name';
  }

  @override
  String get intClientPapers => 'Client papers';

  @override
  String get intFilesDeleted => 'Papers were deleted automatically.';

  @override
  String get intFilesPrivate =>
      'Only for the translator the client agreed to, not the office.';

  @override
  String get intPayDirect =>
      'Pay the translator directly; they invoice you. Hulul never takes or pays money between client and translator.';

  @override
  String get intTake => 'Take it and send a price';

  @override
  String get intDeliverHint =>
      'The client agreed. Upload the translation with the clip below.';

  @override
  String intDeliveredNote(int days) {
    return 'Save the translation: everything is deleted after $days days.';
  }

  @override
  String get intByClient => 'Client';

  @override
  String get intByTranslator => 'Translator';

  @override
  String partnerViewNote(String name) {
    return 'Viewing as translator: $name';
  }

  @override
  String get partnerInbox => 'My translator inbox';

  @override
  String get partnerInboxSub =>
      'Requests in your languages arrive here. Take one, send your price; agreement and payment directly with the client.';

  @override
  String get partnerNew => 'New requests';

  @override
  String get partnerMine => 'My jobs';

  @override
  String get partnerNotApproved => 'Opens after the office approves you.';

  @override
  String get partnerTile => 'My translator inbox';

  @override
  String get partnerTileSub => 'New and taken requests';

  @override
  String get dirAskTranslator => 'Ask them';

  @override
  String get provCity => 'City';

  @override
  String get provSworn => 'I am a sworn translator (certified translations)';

  @override
  String get provSwornSub => 'Upload proof; we check the official register.';

  @override
  String get provFreeOffer =>
      'Founding partner: the first month after approval is free. No automatic payment; afterwards only by agreement. No commission.';

  @override
  String get intCode => 'Translator code?';

  @override
  String get intCodeUse => 'OK';

  @override
  String get intCodeUnknown => 'No translator with this code';

  @override
  String get foundingPartner => 'Founding partner';

  @override
  String freeUntil(String date) {
    return 'Free until $date';
  }

  @override
  String get yourCode => 'Your code';

  @override
  String get inviteWhy =>
      'Send this to your clients. With your code their request comes straight to you.';

  @override
  String get inviteSend => 'Send via WhatsApp';

  @override
  String inviteText(String name, String code) {
    return 'Hi! You can now ask me for translations or appointments in the app “Hulul Deutschland”. Get it from Google Play or the App Store, open “Request a translator” and enter my code: $code\n$name';
  }

  @override
  String fromCodeCount(int n) {
    return 'Requests by your name/code: $n';
  }

  @override
  String get share => 'Share';

  @override
  String get profileNotFound =>
      'Not found. The link may be old or not approved yet.';

  @override
  String get profileChecked => 'Checked by Hulul';

  @override
  String get profileAsk => 'Ask for a translation or appointment';

  @override
  String get profileShare => 'Share with someone';

  @override
  String profileShareText(String name, String kind, String link) {
    return 'Looking for a $kind? $name on the “Hulul Deutschland” app, checked:\n$link';
  }

  @override
  String get inviteShare => 'Share your link';

  @override
  String get provLevel => 'Your German level';

  @override
  String get provLevelNote =>
      'Helps clients choose. You may upload a certificate.';

  @override
  String get levelNative => 'Native';

  @override
  String get levelDegree => 'Degree in German';

  @override
  String levelTag(String level) {
    return 'German $level';
  }

  @override
  String get levelSchool => 'School in Germany';

  @override
  String get intCertifiedHint =>
      'The client asked for a certified translation. If you are not sworn, say so in your offer.';

  @override
  String get setYou => 'You';

  @override
  String get setWork => 'Work with us';

  @override
  String get setHelp => 'Help and legal';

  @override
  String get reqWhere =>
      'Every request is here and its answer comes inside it. General questions: Messages.';

  @override
  String get partMorning => 'Morning';

  @override
  String get partMidday => 'Midday';

  @override
  String get partAfternoon => 'Afternoon';

  @override
  String get partEvening => 'Evening';

  @override
  String get authTabSignIn => 'I have an account';

  @override
  String get authTabSignUp => 'New account';

  @override
  String get authIntroSignIn => 'Sign in with your e-mail and password.';

  @override
  String get authIntroSignUp =>
      'Enter your e-mail and choose a password. We send a 6-digit code to confirm the e-mail.';

  @override
  String get authPassword => 'Password';

  @override
  String get authPasswordNew => 'New password (8+ characters)';

  @override
  String get authBadPassword => 'The password needs 8+ characters.';

  @override
  String get authWrongPassword => 'Wrong e-mail or password.';

  @override
  String get authNotConfirmed =>
      'Your account is not confirmed yet. We sent you a new code.';

  @override
  String get authWeakPassword =>
      'The password is too weak. Choose a longer one.';

  @override
  String get authSignInGo => 'Sign in';

  @override
  String get authSignUpGo => 'Create account';

  @override
  String get authForgot => 'Forgot password?';

  @override
  String get authForgotIntro =>
      'Enter your e-mail and we send you a code for a new password.';

  @override
  String get authResetGo => 'Save new password';

  @override
  String get authSignUpCodeHint =>
      'If you already have an account no code comes: use \"I have an account\".';

  @override
  String get authResend => 'Send the code again';

  @override
  String get authBack => 'Back';

  @override
  String get dialSearch => 'Search country or code (e.g. Germany or 49)';

  @override
  String get walletLockedSave =>
      'The wallet locked itself. Open it and try again.';

  @override
  String get wTabPapers => 'My papers';

  @override
  String get wTabNumbers => 'My numbers';

  @override
  String get wSettings => 'Settings';

  @override
  String get wdDriving => 'Driving licence';

  @override
  String get cardFill => 'Fill in or change my numbers';

  @override
  String get provAddress => 'Office address';

  @override
  String get provAddressHint => 'If you have one: street, no., city';

  @override
  String get mfaSetupTitle => 'Two-step sign-in for staff';

  @override
  String get mfaSetupIntro =>
      'To protect client data the office board needs a second code. Install a free authenticator app (Google or Microsoft Authenticator), then tap Activate.';

  @override
  String get mfaStart => 'Activate';

  @override
  String get mfaTitle => 'Code from the authenticator app';

  @override
  String get mfaIntro =>
      'Open the authenticator app and enter the code shown for Hulul.';

  @override
  String get mfaStep1 => '1. Add Hulul to the authenticator app:';

  @override
  String get mfaOpenApp => 'Open in the authenticator app (same phone)';

  @override
  String get mfaOrKey =>
      'Or scan the QR code with another phone, or type this key:';

  @override
  String get mfaStep2 => '2. Enter the code from the app:';

  @override
  String get mfaCode => 'Code (6 digits)';

  @override
  String get mfaWrong =>
      'Wrong or expired code. Wait for the next code and try again.';

  @override
  String get cardFinanzamt => 'Tax office (if known)';

  @override
  String get cardBankName => 'Bank name';

  @override
  String get cardBic => 'BIC (if any)';

  @override
  String get cardJobcenter => 'Which job centre';

  @override
  String get cardFamilienkasse => 'Which Familienkasse';

  @override
  String get cardWohngeldstelle => 'Housing benefit office (city)';

  @override
  String get cardAbhName => 'Which foreigners office (city)';

  @override
  String get cgPersonal => 'Personal details';

  @override
  String get cgHealth => 'Health insurance';

  @override
  String get cgBank => 'Bank';

  @override
  String get cgTax => 'Tax';

  @override
  String get cgPension => 'Pension insurance';

  @override
  String get cgJobcenter => 'Job centre';

  @override
  String get cgKindergeld => 'Child benefit';

  @override
  String get cgWohngeld => 'Housing benefit';

  @override
  String get cgResidence => 'Foreigners office';

  @override
  String get cardAddMore => 'You can still add:';

  @override
  String get cardCopyGroup => 'Copy this section';

  @override
  String cardNeedsName(String name) {
    return 'Please add $name too, otherwise nobody knows where the number belongs.';
  }

  @override
  String cardMissingName(String names) {
    return 'Missing: $names. Tap to complete.';
  }

  @override
  String get accountPassword => 'Change password';

  @override
  String get accountPasswordTitle => 'New password';

  @override
  String get accountPasswordAgain => 'Type it again';

  @override
  String get accountPasswordMismatch => 'The two passwords are not the same.';

  @override
  String get accountPasswordShort => 'At least 8 characters.';

  @override
  String get accountPasswordDone => 'Password changed ✓';

  @override
  String get accountPasswordFailed =>
      'That did not work. Try again or pick another password.';

  @override
  String get close => 'Close';

  @override
  String get wdAnmeldung => 'Registration certificate';

  @override
  String get wdSocial => 'Social insurance card';

  @override
  String get wdWork => 'Work contract';

  @override
  String get wdRent => 'Rental contract';

  @override
  String get wdLanguage => 'Language certificate';

  @override
  String get wdDegree => 'Degree / recognition';

  @override
  String get wdBescheid => 'Decision letter (Bescheid)';

  @override
  String get wdVaccination => 'Vaccination card';

  @override
  String get wdVollmacht => 'Power of attorney';

  @override
  String get secWork => 'Work and home';

  @override
  String get wdTitle => 'Name of the paper';

  @override
  String get wdTitleHint => 'e.g. electricity contract';

  @override
  String get wdTitleNeeded => 'Please type a name.';

  @override
  String get walletPick => 'What do you want to add?';

  @override
  String get walletPickSub =>
      'Pick a paper. Once filled in, it leaves the list.';

  @override
  String get walletPickOther => 'Another paper, your own name';

  @override
  String get walletFilled => 'Filled in';

  @override
  String get walletNoneYet => 'Nothing filled in for this person yet.';

  @override
  String get famAddShort => 'Add person';

  @override
  String get famEditShort => 'Edit';

  @override
  String get shareOffice => 'Send to the office';

  @override
  String get shareTitle => 'What should go to the Hulul office?';

  @override
  String get shareNote =>
      'Sent only to the Hulul office so we can fill in your forms faster. Nobody else sees it.';

  @override
  String get shareNumbers => 'Important numbers';

  @override
  String get sharePhotos => 'with photos';

  @override
  String get shareSend => 'Send';

  @override
  String get shareSent => 'Sent to the office ✓ You find it in your requests.';

  @override
  String get shareNothing => 'Pick at least one.';

  @override
  String get shareFailed => 'Not sent. Please try again.';

  @override
  String get shareNeedsAccount => 'Please sign in first.';

  @override
  String shareHead(Object name) {
    return 'Details of $name for the office';
  }

  @override
  String get reqOpen => 'With the office';

  @override
  String get reqDoneShort => 'Done ✓';

  @override
  String get reqMarkDone => 'Mark as done ✓';

  @override
  String get reqReopen => 'Open again';

  @override
  String get reqDoneLine => 'Request done ✓';

  @override
  String get reqReopenLine => 'Request open again';

  @override
  String get offerTitle => 'Price from the Hulul office';

  @override
  String get offerStartNote => 'We start after you agree and pay.';

  @override
  String get offerPayOnline => 'Pay and start now';

  @override
  String get offerPayOffice => 'Pay at the office';

  @override
  String get offerNo => 'No, thanks';

  @override
  String get answerOnline => 'Agreed – paying online';

  @override
  String get answerNo => 'Declined';

  @override
  String get offerPaid => 'Paid ✓ We start.';

  @override
  String get offerPayNow => 'Pay now';

  @override
  String get offerAtOffice => 'You pay at the office when you come.';

  @override
  String get offerWaiting => 'No answer yet.';

  @override
  String get offerSend => 'Send a price';

  @override
  String get offerAmount => 'Price in euro';

  @override
  String get offerWhat => 'What is included?';

  @override
  String get offerWhatHint => 'e.g. fill in and send the child benefit form';

  @override
  String get offerAmountBad => 'Please a valid price, e.g. 40';

  @override
  String get offerSent => 'Price sent ✓';

  @override
  String get vmTitle => 'Power of attorney for the office';

  @override
  String get vmIntro =>
      'One power for everything: the Hulul office may contact offices and bodies in all of Germany in your name to ask questions, obtain information and data about you (e.g. status of your case, file access), send and receive papers and make appointments. This is not legal representation: no objection, no lawsuit, no court. Decisions and money still go to you; cancel any time.';

  @override
  String get vmName => 'Full name';

  @override
  String get vmAddress => 'Full address';

  @override
  String get vmScope => 'What does it cover?';

  @override
  String get vmPlace => 'Place of signing';

  @override
  String get vmSign => 'Sign here with your finger';

  @override
  String get vmSignAgain => 'Sign again';

  @override
  String get vmNote =>
      'Sent as a PDF to the Hulul office inside your request. One power of attorney covers all services.';

  @override
  String get vmSend => 'Sign and send';

  @override
  String get vmPreview => 'Preview';

  @override
  String get vmFillFirst =>
      'Please fill in name, date of birth and full address first.';

  @override
  String get vmSignFirst => 'Please sign first.';

  @override
  String get vmSent => 'Sent to the office ✓';

  @override
  String get vmChatText => 'Here is my signed power of attorney.';

  @override
  String get vmTile => 'Power of attorney';

  @override
  String get soon => 'Soon';

  @override
  String get payAtOfficeOnly => 'You pay at the office on the day.';

  @override
  String get payNoteOffice =>
      'Your booking is saved, you pay at the office. If you cannot come, tell us early.';

  @override
  String get bookOnly => 'Book';

  @override
  String get offerAccept => 'OK, I will come to the office';

  @override
  String get answerYes => 'Agreed ✓ paying at the office';

  @override
  String get provTerms => 'I have read and accept the partner terms.';

  @override
  String get provTermsRead => 'Read the partner terms';

  @override
  String get provTermsTitle => 'Partner terms';

  @override
  String get provTermsShort =>
      'In short:\n• Hulul only connects you. Contract, price and invoice are between you and the client.\n• No client money goes through Hulul.\n• Certified translations only if you are sworn.\n• Client data only for the job, deleted after 30 days at the latest.\n• You are responsible for your work.\n• Changes are announced 15 days ahead.\nThe binding German text is below.';

  @override
  String get inboxClear => 'Clear all';

  @override
  String get inboxClearQ => 'Clear all notifications? The requests stay.';

  @override
  String get lgContracts => 'Contracts and subscriptions';

  @override
  String get ltKuendigung => 'Cancel a contract (Kündigung)';

  @override
  String get ltWiderruf => 'Withdraw from a contract (14 days)';

  @override
  String get ltAddress => 'Tell them my new address';

  @override
  String get ltDeadline => 'Ask for more time to send papers';

  @override
  String get ltCertificate => 'Ask for a certificate (Bescheinigung)';

  @override
  String get lmKuendigung =>
      'Meaning: \"I cancel my contract at the earliest possible date and ask for written confirmation.\" No reason needed. Companies must offer an online cancel button; e-mail or post also work. Keep proof that you sent it.';

  @override
  String get lmWiderruf =>
      'Meaning: \"I withdraw from the contract of …\" Usually 14 days for contracts made online, by phone or at the door, not in a shop. Check the period in the contract and send quickly.';

  @override
  String get lmAddress =>
      'Meaning: \"From … my new address is …, please update it.\" For Jobcenter, Familienkasse, insurance, bank, power … Registering at the Bürgeramt (within 2 weeks) is still needed.';

  @override
  String get lmDeadline =>
      'Meaning: \"You asked for papers by …; I cannot make it, please extend the deadline.\" Send before it ends. A request, not an objection. If the letter is a decision or refusal, send it to us.';

  @override
  String get lmCertificate =>
      'Meaning: \"Please issue me a …, I need it for …\" e.g. Mietbescheinigung (landlord), Arbeitsbescheinigung (employer), Schulbescheinigung (school).';

  @override
  String get lfContract => 'What do you cancel?';

  @override
  String get lfContractWhat => 'Which contract? (company or item)';

  @override
  String get lfMyAddress => 'Your address (street, postcode, city)';

  @override
  String get lfAddressHint => 'Musterstraße 1, 04109 Leipzig';

  @override
  String get lfWhen => 'When should it end?';

  @override
  String get lfEndDate => 'Wished end date';

  @override
  String get lfKeepNumber => 'Take my number to a new provider';

  @override
  String get lfMeter => 'Meter number / reading (when moving)';

  @override
  String get lfIban => 'IBAN of the new account (for the rest)';

  @override
  String get lfSepa => 'Stop direct debit when it ends';

  @override
  String get lfNewAddress => 'New address';

  @override
  String get lfOldAddress => 'Old address';

  @override
  String get lfDeadline => 'Deadline in the letter';

  @override
  String get lfUntil => 'Extend until';

  @override
  String get lfWhy => 'Reason in German (e.g. ich auf einen Termin warte)';

  @override
  String get lfCertWhat => 'Which certificate? (in German)';

  @override
  String get lfCertHint => 'Mietbescheinigung';

  @override
  String get lfPurpose => 'What for? (e.g. das Jobcenter)';

  @override
  String get loPhone => 'Mobile phone';

  @override
  String get loInternet => 'Internet / landline';

  @override
  String get loEnergy => 'Power or gas';

  @override
  String get loGym => 'Gym';

  @override
  String get loInsurance => 'Insurance';

  @override
  String get loSubscription => 'Subscription';

  @override
  String get loFlat => 'Flat (lease)';

  @override
  String get loJob => 'Job';

  @override
  String get loBank => 'Bank account';

  @override
  String get loClub => 'Club';

  @override
  String get loOtherContract => 'Other';

  @override
  String get loWhenNext => 'Earliest possible';

  @override
  String get loWhenDate => 'A set date';

  @override
  String get lwPaperFlat =>
      'Note: a lease notice must be on paper, signed by hand by every tenant. E-mail or WhatsApp is not enough. Print the PDF, sign, send by registered mail or hand it in against a receipt.';

  @override
  String get lwPaperJob =>
      'Note: quitting a job must be on paper, signed by hand. E-mail or WhatsApp is not enough. Also register quickly as job-seeking at the Agentur für Arbeit.';

  @override
  String get lettersPdf => 'PDF to print';

  @override
  String get rateAsk => 'How was our service?';

  @override
  String get rateThanks => 'Thanks for your rating 🙏';

  @override
  String get rateGotUp => 'Client happy 👍';

  @override
  String get rateGotDown => 'Client unhappy 👎 – please follow up';

  @override
  String get inboxAll => 'My messages';

  @override
  String get inboxOfficeSub => 'Ask us anything, we answer here';

  @override
  String get inboxRequests => 'Chats about your requests';

  @override
  String get inboxNewAnswer => 'New answer';

  @override
  String get vmScopeAll => 'All offices and admin matters, all over Germany';

  @override
  String get vmScopeAllText =>
      'e.g. Jobcenter, Familienkasse, foreigners office, Bürgeramt, social office, Wohngeld, health insurance, pension, tax office, school, landlord, power and phone – also in other cities.';

  @override
  String get bkTitle => 'Backup of your papers';

  @override
  String get bkNote =>
      'A new or lost phone means your papers are gone. Keep a password-locked copy yourself: in Google Drive or sent to yourself on WhatsApp. Hulul cannot see it.';

  @override
  String get bkSave => 'Save a copy';

  @override
  String get bkRestore => 'Restore a copy';

  @override
  String get bkPw => 'Backup password';

  @override
  String get bkPwWarn =>
      'Keep this password safe. Without it nobody can open the copy, not even Hulul.';

  @override
  String get bkWorking => 'One moment ...';

  @override
  String get bkFailed => 'That did not work. Please try again.';

  @override
  String get bkWrongPassword => 'Wrong password.';

  @override
  String get bkNotBackup => 'This file is not a Hulul backup.';

  @override
  String bkRestored(Object n) {
    return '$n papers restored ✓';
  }

  @override
  String get trTitle => 'Find an interpreter';

  @override
  String get trIntro =>
      'Pick a suitable interpreter and contact them directly. You agree on the time and price between you.';

  @override
  String get trSearch => 'Search by city or postcode';

  @override
  String get trSearchHint => 'e.g. Leipzig or 04315';

  @override
  String get trNone => 'No interpreters yet. Hulul office is adding them soon.';

  @override
  String get trNoMatch =>
      'No interpreter for this city or postcode. Try a nearby city or let the office search.';

  @override
  String get trAskOffice => 'Found nobody? Hulul office searches for you';

  @override
  String get winNoon => 'Midday';

  @override
  String get arrDoc =>
      'Is there a letter for it? (from police, court or an office)';

  @override
  String get docNote =>
      'If you have a letter, take a photo or upload it so the specialist knows the case from the start.';

  @override
  String get docUpload => 'Photo or upload the letter';

  @override
  String get docFileMissing =>
      'Please photo or upload the letter, or choose “I\'ll send it later”.';

  @override
  String get arrVollmachtHint =>
      'We book with your saved data. With a power of attorney for the office we don\'t need to ask for every number again.';

  @override
  String get arrVollmachtBtn => 'Power of attorney';

  @override
  String get trChecked => 'Checked by Hulul ✓';

  @override
  String get trUnchecked => 'Not checked';

  @override
  String get trOpenTitle => 'Other translation offices';

  @override
  String get trOpenSub =>
      'From open map data in Leipzig, not checked by Hulul. Google has more.';

  @override
  String get trGoogle => 'Search Google for Arabic translators';

  @override
  String get trOpenGoogle => 'Open in Google';

  @override
  String get trWebsite => 'Website';

  @override
  String get cardPlz => 'Postcode';

  @override
  String get cardCity => 'City';

  @override
  String get cardNationality => 'Nationality';

  @override
  String get cardBirthPlace => 'Place of birth';

  @override
  String get cardEmployer => 'Employer';

  @override
  String get cardNetIncome => 'Net income per month (€)';

  @override
  String get cardWorkSince => 'Employed since';

  @override
  String get cardLandlord => 'Landlord';

  @override
  String get cardRent => 'Rent incl. heating per month (€)';

  @override
  String get cardFlatSize => 'Living space (m²)';

  @override
  String get cgWork => 'Work';

  @override
  String get cgHousing => 'Housing';

  @override
  String get wnPassport => 'Passport number';

  @override
  String get wnResidence => 'Residence permit number';

  @override
  String get wnIdCard => 'ID card number';

  @override
  String get wnHealth => 'Health insurance number';

  @override
  String get wnDriving => 'Driving licence number';

  @override
  String get wnSocial => 'Pension insurance number';

  @override
  String get wnCertificate => 'Certificate number (if any)';

  @override
  String get wnLevel => 'Level';

  @override
  String get wnFile => 'File number';

  @override
  String get wnOther => 'Number (if any)';

  @override
  String get weValid => 'Valid until';

  @override
  String get weContractEnd => 'Ends on (if fixed-term)';

  @override
  String get weValidOptional => 'Valid until (if any)';

  @override
  String get trOfficeKind => 'Translation office';

  @override
  String get vmBirth => 'Date of birth';

  @override
  String get vmNameErr => 'Please first and last name';

  @override
  String planIncOffice(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n office consultations per person per month, by free slots',
      one: 'One office consultation per person per month, by free slots',
    );
    return '$_temp0';
  }

  @override
  String get planRuleNew =>
      'Post that arrives after you subscribe is included. Older post is at the normal price.';

  @override
  String planRuleFair(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Up to $n new matters per person per month. For more we agree a reduced price first.',
    );
    return '$_temp0';
  }

  @override
  String get planRuleConsult =>
      'Unused consultations do not carry over to the next month.';

  @override
  String get homeAdminBar => 'You are the office admin: open the admin board';

  @override
  String homeHelloName(String name) {
    return 'Hello $name 👋';
  }

  @override
  String get homeSearchHint => 'Search a doctor, lawyer or interpreter…';

  @override
  String get cardArrangeSub => 'Doctor, lawyer or others';

  @override
  String get cardInterpretSub => 'Interpreters in Leipzig';

  @override
  String get catDriving => 'Driving schools';

  @override
  String get catLanguage => 'German language schools';

  @override
  String get offerNoRefund =>
      'By paying you ask us to start at once. If you withdraw within 14 days you pay only for the services already provided. Your right of withdrawal ends once the service is fully provided.';

  @override
  String offerStarted(String when) {
    return '✓ We started working on your request: $when';
  }

  @override
  String get homeAsk => 'What do you need today?';

  @override
  String get homeHeroTitle => 'Got a letter you don\'t understand?';

  @override
  String get homeHeroSub =>
      'Photograph the letter or tell us the matter, we follow it up.';

  @override
  String get homeHeroScan => 'Snap the letter';

  @override
  String get homeHeroFile => 'Upload a file';

  @override
  String get homeConsultTitle => 'Consultation with the Hulul office';

  @override
  String get homeToday => 'today';

  @override
  String get homeTomorrow => 'tomorrow';

  @override
  String get homeBook => 'Book a consultation';

  @override
  String get homeMore => 'More services';

  @override
  String get homeLettersSub => 'Cancel, address, deadline';

  @override
  String get homeHelpShort => 'Emergency numbers';

  @override
  String get homeHelpShortSub => 'Ambulance, police, night doctor';

  @override
  String get homePlanPill => 'Subscribe';

  @override
  String get homePlanPillSub => 'All your letters covered';

  @override
  String get reqStartTitle => 'No requests yet';

  @override
  String get reqStartSub => 'Pick one and we start right away:';

  @override
  String get setGuest => 'Welcome';

  @override
  String get setGuestSub => 'Sign in to send and follow your requests';

  @override
  String get setSubActive => 'Subscribed ✓';

  @override
  String get setSubNone => 'No subscription';

  @override
  String get profileNumbersHint =>
      'Health and pension insurance, tax ID, IBAN and more: under “My papers” → “Important numbers”.';

  @override
  String get profileNumbersGo => 'Open important numbers';

  @override
  String get homeConsultLabel => 'Next free slot:';

  @override
  String get homeAtHour => 'at';

  @override
  String get vmAskTitle => 'Sign the power of attorney once';

  @override
  String get vmAskBody =>
      'Then we can talk to the offices and follow your request. Takes a minute, you can revoke it any time.';

  @override
  String get vmAskYes => 'Sign now';

  @override
  String get vmAskLater => 'Later';

  @override
  String get vmHomeSub => 'Sign once, we follow up for you';

  @override
  String get vmHomeSigned => 'Signed ✓';

  @override
  String get chatHoldHint => 'Hold to record, release to send';

  @override
  String get chatSlideCancel => 'Slide to cancel';

  @override
  String get chatSend => 'Send';

  @override
  String get chatTyping => 'typing…';

  @override
  String get chatTickSent => 'Sent';

  @override
  String get chatTickDelivered => 'Delivered';

  @override
  String get chatTickRead => 'Read';

  @override
  String get officeSeeAsClient => 'View as client';

  @override
  String get officeModeSwitchOn => 'Office view is on';

  @override
  String get officeModeSwitchOff => 'You now see the app like a client';

  @override
  String get officeModeSwitchOnSub =>
      'You see all clients and answer as the Hulul office. Turn it off to see the app like a client.';

  @override
  String get officeModeSwitchOffSub =>
      'Turn it on to answer clients as the office again.';

  @override
  String get notFoundText => 'This page does not exist, maybe the link is old.';

  @override
  String get notFoundHome => 'Back to home';

  @override
  String get offerStartNoteOffice =>
      'Once you agree, we start right away; you pay at the office.';

  @override
  String get callOffice => 'Hulul office';

  @override
  String get callClient => 'Client';

  @override
  String get callButton => 'Voice call';

  @override
  String get callPreparing => 'Preparing the call …';

  @override
  String get callRinging => 'Ringing …';

  @override
  String get callIncomingSub => 'Voice call in the app';

  @override
  String get callConnecting => 'Connecting …';

  @override
  String get callAccept => 'Answer';

  @override
  String get callDecline => 'Decline';

  @override
  String get callHangUp => 'Hang up';

  @override
  String get callMute => 'Mute';

  @override
  String get callSpeaker => 'Speaker';

  @override
  String get callBack => 'Back';

  @override
  String get callPrivate => 'Encrypted and direct, never recorded.';

  @override
  String get callEnded => 'Call ended';

  @override
  String get callDeclinedOffice => 'The client declined';

  @override
  String get callMissedOffice => 'No answer';

  @override
  String get callMissedClient =>
      'Missed call. We call back, or write to us in the appointment.';

  @override
  String get callFailed =>
      'Call failed. Try again or write in the appointment.';

  @override
  String get callBusy => 'The client is already in a call';

  @override
  String get callNotAllowed => 'This account cannot be called';

  @override
  String get callMicDenied =>
      'Please allow the microphone in your phone settings';

  @override
  String get callChat => 'Appointment messages';

  @override
  String get callDataSaver => 'Data saver';

  @override
  String get callDataSaverOn => 'Data saver on';

  @override
  String get callRateAsk => 'How was the call?';

  @override
  String get callRateGood => 'Good';

  @override
  String get callRateBad => 'Not good';

  @override
  String get callRateThanks => 'Thanks for your rating ✓';

  @override
  String get callDeclinedByOffice => 'The office is busy, try again shortly';

  @override
  String get callNotTime => 'You can call during your booked call consultation';

  @override
  String get callMissedYou => 'Missed call';

  @override
  String get callBarTalking => 'Call in progress · back';

  @override
  String get callBarRinging => 'Call · back';

  @override
  String get callOfficeNow => 'Call the office';

  @override
  String get callLogTalked => 'Voice call';

  @override
  String get callLogMissed => 'Missed call';

  @override
  String get callLogDeclined => 'Declined call';

  @override
  String get callLogFailed => 'Call failed';

  @override
  String get callBack2 => 'Call back';

  @override
  String get callTestButton => 'Test your sound';

  @override
  String get callTestTitle => 'Test microphone and internet before the call';

  @override
  String get callTestHint =>
      'Tap and say a short sentence, then you will hear yourself.';

  @override
  String get callTestStart => 'Start test';

  @override
  String get callTestAgain => 'Try again';

  @override
  String get callTestSpeak => 'Speak now …';

  @override
  String get callTestListen => 'Listen …';

  @override
  String get callTestDone => 'Did you hear yourself clearly?';

  @override
  String get callTestDoneSub =>
      'If yes, you are ready. If not, hold the phone closer or find a quieter place.';

  @override
  String get callTestNetChecking => 'Checking the internet …';

  @override
  String get callTestNetGood => 'Internet: very good for the call ✓';

  @override
  String get callTestNetOk => 'Internet: good for the call ✓';

  @override
  String get callTestNetWeak =>
      'Weak internet. Try Wi-Fi or turn on “Data saver” in the call.';

  @override
  String get callTestNetNone => 'No internet connection right now';

  @override
  String get callReminderTitle => 'Your call consultation starts in 10 minutes';

  @override
  String get callReminderBody =>
      'Find a quiet place. We will call you, or call us in the app.';

  @override
  String get callReminderOffice => 'Call consultation in 10 minutes';

  @override
  String get payCallLater =>
      'The appointment is confirmed at once if the time is free. At that time you call the office in the app. Online payment is coming soon; until then the office tells you how to pay.';

  @override
  String get adminAppName => 'Hulul – Admin';

  @override
  String get wrongAppOfficeTitle => 'This is an office account';

  @override
  String get wrongAppOfficeBody =>
      'Office accounts work only in the app “Hulul – Admin”. This app is for clients; office notifications and calls do not arrive here.';

  @override
  String get wrongAppClientTitle => 'This app is for the Hulul office only';

  @override
  String get wrongAppClientBody =>
      'If you are a client, please use the app “Hulul Deutschland” with the same account.';

  @override
  String get officeBookingConfirm => 'Confirm booking';

  @override
  String get officeBookingCancel => 'Cancel booking';

  @override
  String get officeBookingCancelAsk => 'Really cancel this booking?';

  @override
  String get officeOpenClientChat => 'Client chat';

  @override
  String get accountEmail => 'Change e-mail';

  @override
  String get accountEmailNew => 'New e-mail';

  @override
  String get accountEmailSave => 'Save';

  @override
  String get accountEmailSent =>
      'We sent a confirmation link to the new e-mail.';

  @override
  String get accountEmailFailed =>
      'Could not change the e-mail. Please try again.';

  @override
  String get officeDashTitle => 'Admin panel';

  @override
  String get officeDashWaiting => 'Waiting for reply';

  @override
  String get officeDashNewReq => 'New requests';

  @override
  String get officeDashToday => 'Today\'s bookings';

  @override
  String get officeDashUnpaid => 'Awaiting confirmation/payment';

  @override
  String get officeClients => 'Client files';

  @override
  String get officeClientsSub => 'Per client: chat, requests, bookings';

  @override
  String get officeBoard => 'Work and bookings';

  @override
  String get officeBoardSub => 'Bookings, interpreting, partners';

  @override
  String get officeClientsSearch => 'Search name or number';

  @override
  String get officeAllTypes => 'All';

  @override
  String get clientFileChat => 'Chat';

  @override
  String get clientFilePapers => 'Papers';

  @override
  String get clientFileRequests => 'Requests';

  @override
  String get clientFileBookings => 'Bookings';

  @override
  String get clientFileNone => 'Nothing yet';

  @override
  String get clientFiles => 'Files sent';

  @override
  String get clientPapersNote =>
      'Private papers stay on the client\'s phone; here are the files sent with requests.';

  @override
  String get caseNewRequest => 'New request';

  @override
  String get casePaid => 'Paid, we are working on it';

  @override
  String get caseOfferWaiting => 'Waiting for your OK';

  @override
  String get caseOfferAnswered => 'Answered';

  @override
  String get caseStatusChanged => 'Request updated';

  @override
  String get caseOfficeReply => 'Office reply';

  @override
  String get caseBooking => 'Consultation booked';

  @override
  String get caseArrange => 'Appointment request';

  @override
  String get chatNewMenu => 'New request or booking';

  @override
  String get reqAgencyNeeded => 'Please choose the office / type of request';

  @override
  String get specGp => 'GP';

  @override
  String get specKids => 'Children';

  @override
  String get specWomen => 'Gynaecology';

  @override
  String get specEyes => 'Eyes';

  @override
  String get specSkin => 'Skin';

  @override
  String get specOrtho => 'Orthopaedics';

  @override
  String get specEnt => 'ENT';

  @override
  String get specInternal => 'Internal';

  @override
  String get specNeuro => 'Neuro/Psychiatry';

  @override
  String get specUro => 'Urology';

  @override
  String get specHeart => 'Cardiology';

  @override
  String get specFamily => 'Family law';

  @override
  String get specMigration => 'Migration law';

  @override
  String get specCriminal => 'Criminal law';

  @override
  String get specWork => 'Labour law';

  @override
  String get specRent => 'Tenancy law';

  @override
  String get specTraffic => 'Traffic law';

  @override
  String get specSocial => 'Social law';

  @override
  String get planConsultPaid =>
      'Send questions as a request in the app, we answer inside it. Booked consultations (office or call) cost extra';

  @override
  String get kindLawyerCase => 'Case with a lawyer';

  @override
  String get lawStepSearching => 'Arranging with the lawyer';

  @override
  String get lawStepFollowing => 'Following up with the lawyer';

  @override
  String get lawNote =>
      'Hulul follows your case from the office: finds a lawyer, contacts and briefs them, translates and explains their letters, follows up. Legal advice only from the lawyer; you pay the lawyer directly.';

  @override
  String get lawSpecTitle => 'Area of law';

  @override
  String get lawBhsTitle => 'Do you have a Beratungshilfeschein?';

  @override
  String get lawBhsYes => 'Yes';

  @override
  String get lawBhsNo => 'No';

  @override
  String get lawBhsUnknown => 'Not sure';

  @override
  String get lawConsent =>
      'I agree that Hulul sends my papers and case details to the chosen lawyer';

  @override
  String get lawMissing =>
      'Choose the area of law, add your lawyer\'s name if you have one, and consent';

  @override
  String get lawFromChat => 'Case with a lawyer';

  @override
  String get lawHaveTitle => 'Do you already have a lawyer?';

  @override
  String get lawHaveSearch => 'No, please find one';

  @override
  String get lawHaveYes => 'Yes, I have a lawyer';

  @override
  String get lawLawyerName => 'Lawyer or firm name';

  @override
  String get lawLawyerContact => 'Law office address';

  @override
  String get lawCaseTitle => 'Is a case already open?';

  @override
  String get lawCaseNo => 'Not yet';

  @override
  String get lawCaseYes => 'Yes, a case is running';

  @override
  String get lawCaseRef => 'Case number (if any)';

  @override
  String get lawConvert => 'Make it a lawyer case';

  @override
  String get lawConvertAsk => 'Turn this request into a lawyer case?';

  @override
  String get lawConvertSub =>
      'The client is asked for consent first; no papers to the lawyer before that.';

  @override
  String get lawOpenCase => 'Open lawyer case';

  @override
  String get lawOpened => 'Case opened, waiting for the client\'s consent';

  @override
  String get lawNoConsent => 'No consent from the client yet';

  @override
  String get lawLogTitle => 'Papers sent to the lawyer';

  @override
  String get lawLogNoFiles => 'No files in this request';

  @override
  String get lawLogLine => 'Sent to the lawyer';

  @override
  String get lawLogSave => 'Save';

  @override
  String get lawConsentGive => 'I agree';

  @override
  String get navToday => 'Today';

  @override
  String get navRequestsOffice => 'Requests';

  @override
  String get navBookings => 'Appointments';

  @override
  String get navBookingsOffice => 'Appointments';

  @override
  String get navClients => 'Clients';

  @override
  String get bfToday => 'Today';

  @override
  String get bfUpcoming => 'Upcoming';

  @override
  String get bfUnpaid => 'Unpaid';

  @override
  String get bfAll => 'All';

  @override
  String get bookUpcoming => 'My next appointments';

  @override
  String get bookPast => 'Past or cancelled';

  @override
  String get bookNone => 'No appointments here.';

  @override
  String get bookNotFound => 'Appointment not found.';

  @override
  String get bookNewConsult => 'Book a consultation';

  @override
  String get bookNewArrange => 'Get me an appointment';

  @override
  String get bookingTitle => 'My appointment';

  @override
  String get bookCallOpen =>
      'Call time is now. The call ends by itself when the booked time is over.';

  @override
  String get bookCallWhen =>
      'The call button works 5 minutes before; the call ends when the booked time is over.';

  @override
  String get bookAskOffice => 'Ask the office';

  @override
  String get arrNextSteps =>
      'We find a slot and send the time in the messages.';

  @override
  String get officeClientFile => 'Client file';

  @override
  String get lawOpenCaseSub =>
      'A lawyer case opens; the client is asked for consent.';

  @override
  String get needsYouTag => 'Action needed';

  @override
  String get needsYouTitle => 'We need from you';

  @override
  String get offerWaitingYou => 'A price offer below waits for your answer';

  @override
  String get requestFile => 'Request';

  @override
  String get papersAsk => 'Ask for papers';

  @override
  String get papersAskHint => 'One paper per line';

  @override
  String get papersAskTitle => 'Papers needed:';

  @override
  String get papersSendBtn => 'Send the papers';

  @override
  String get papersSent => 'Papers sent';

  @override
  String get papersSentLine => 'Papers sent';

  @override
  String get paperPassport => 'Passport';

  @override
  String get paperResidence => 'Residence permit';

  @override
  String get paperLetter => 'The whole letter';

  @override
  String get paperBank => 'Bank statements';

  @override
  String get paperRent => 'Rental contract';

  @override
  String get paperPayslip => 'Payslip';

  @override
  String get reqStoryHow => 'Write it or record your voice.';

  @override
  String get reqStoryNeeded => 'Please write or record it';

  @override
  String get rfOpen => 'Open';

  @override
  String get rfNew => 'New';

  @override
  String get rfWaiting => 'Waiting for client';

  @override
  String get rfDone => 'Done';

  @override
  String get rfTopic => 'By topic';

  @override
  String get voiceTapToRecord => 'Tap to record';

  @override
  String get voiceTooShort => 'Recording too short';

  @override
  String voiceTapToStop(String time) {
    return 'Recording $time – tap to stop';
  }

  @override
  String voiceReady(String time) {
    return 'Voice note ready $time';
  }

  @override
  String callTimeLeft(String time) {
    return '$time left';
  }

  @override
  String get callTwoMinutes => 'Less than 2 minutes left';

  @override
  String get callTimeUp => 'The booked time is over';

  @override
  String get homeMainLetter => 'I have a letter or a matter';

  @override
  String get homeAllServices => 'All services';

  @override
  String get homeLessServices => 'Less';

  @override
  String get callPapers => 'Appointment papers';

  @override
  String get apptTitle => 'Papers and questions for this appointment';

  @override
  String get apptHint =>
      'Photograph the letter, or send a photo, file, voice or text. The office sees it before and during the appointment.';

  @override
  String get apptHintOffice =>
      'What the client sends for this appointment shows here. You can reply.';

  @override
  String get apptScan => 'Photograph the letter';

  @override
  String get apptWrite => 'Your question…';

  @override
  String apptTag(String date) {
    return 'For appointment $date';
  }

  @override
  String countDays(int days, int hours) {
    return 'In $days d $hours h';
  }

  @override
  String countIn(String clock) {
    return 'In $clock';
  }

  @override
  String countOpen(String clock) {
    return 'Appointment now · $clock left';
  }

  @override
  String get countOver => 'Appointment time is over';

  @override
  String get callOpensHint =>
      'The call button appears 1 minute before and stays until the end.';

  @override
  String get callWaitConfirm =>
      'The call button appears one minute before the appointment.';

  @override
  String get voiceOnCall => 'You are on a call, just speak.';

  @override
  String get voicePause => 'Pause';

  @override
  String get voiceResume => 'Resume';

  @override
  String get turnNewOffice => 'New';

  @override
  String get turnNewClient => 'Received';

  @override
  String get turnWorkOffice => 'In progress';

  @override
  String get turnWorkClient => 'In progress';

  @override
  String get turnClientOffice => 'Waiting for client';

  @override
  String get turnDoneOffice => 'Done';

  @override
  String get turnDoneClient => 'Done ✓';

  @override
  String get rfWorking => 'In progress';

  @override
  String get bfPast => 'Past';

  @override
  String unpaidBanner(int count) {
    return 'Unpaid appointments: $count';
  }

  @override
  String get vmAsk => 'Ask for power of attorney';

  @override
  String get vmAsked => 'Power of attorney requested';

  @override
  String get vmNeededText =>
      'The office needs your power of attorney to speak to the authority for you.';

  @override
  String get vmOpenBtn => 'Open and sign';

  @override
  String get vmSentBtn => 'I signed and sent it';

  @override
  String get vmDoneLine => '✓ Power of attorney signed and sent';

  @override
  String get newReqApptHint =>
      'Need an appointment at an office or doctor? Write it here.';

  @override
  String get todayNothing => 'Nothing needs you right now ✓';

  @override
  String get todayConfirm => 'Appointments not paid yet';

  @override
  String get todayCalls => 'Today\'s appointments';

  @override
  String get todayReply => 'Messages to answer';

  @override
  String get todayRequests => 'New requests';

  @override
  String get todayArrange => 'Appointment requests';

  @override
  String get todayInterpret => 'Interpreter requests';

  @override
  String get nextWaitReply => 'Message to answer';

  @override
  String nextAppt(String when) {
    return 'Appointment $when';
  }

  @override
  String get nextNewRequest => 'New request';

  @override
  String get nextWaitClient => 'Waiting for client';

  @override
  String get nextNothing => 'Nothing pending';

  @override
  String papersFromRequest(String title) {
    return 'From request: $title';
  }

  @override
  String papersFromAppt(String date) {
    return 'From appointment $date';
  }

  @override
  String get papersFromChat => 'From appointments';

  @override
  String get papersEmpty => 'No papers sent yet.';

  @override
  String get bookingMore => 'More';

  @override
  String get walletScan => 'Scan a paper';

  @override
  String get walletAddNew => 'Add a new file';

  @override
  String get walletScanSub => 'Take a photo, name it, saved as a PDF.';

  @override
  String get walletFromPhone => 'File or photo from the phone';

  @override
  String get paperName => 'What is this paper called?';

  @override
  String get paperNameHint => 'e.g. residence permit, rent contract';

  @override
  String get paperExpiry => 'Expiry date (if any)';

  @override
  String get paperSave => 'Save file';

  @override
  String get statusPaid => 'paid';

  @override
  String get officeMarkPaid => 'Paid (office or transfer)';

  @override
  String get apptClosed =>
      'The appointment is over and this conversation is closed. Please book a new consultation.';

  @override
  String get apptClosedOffice =>
      'Appointment over, conversation closed. Continue in the client file.';

  @override
  String get apptClosedCancelled =>
      'Appointment cancelled, conversation closed.';

  @override
  String get apptBookAgain => 'Book a new consultation';

  @override
  String planThenMonthly3(String price) {
    return 'The first payment covers the first 3 months. Then $price a month, cancel any time to the month\'s end.';
  }

  @override
  String planRuleCap(int n, int f) {
    return 'Up to $n new matters a month for one person, up to $f for a family. More: a reduced price agreed first.';
  }

  @override
  String planRuleEarlyCancel(String post) {
    return 'Cancel within the first 3 months: you get back what you paid minus the services used at their normal price (consultation at its price, each letter $post).';
  }

  @override
  String get planWant => 'I want to subscribe';

  @override
  String get planWantNote =>
      'Your request goes to the office. We arrange the payment (office or transfer) and switch the plan on after it.';

  @override
  String get planWantTitle => 'Subscription request';

  @override
  String planWantDetails(int n, String billing, String first) {
    return 'People: $n, billing: $billing, first payment: $first';
  }

  @override
  String get planWantSent =>
      'Your request reached the office. We will contact you about the payment.';

  @override
  String planUsed(int used, int cap) {
    return 'Used $used of $cap matters this month';
  }

  @override
  String get officeSubTitle => 'Client\'s subscription';

  @override
  String get officeSubNone => 'No subscription';

  @override
  String officeSubActive(String date) {
    return 'Subscribed until $date';
  }

  @override
  String get officeSubOn => 'Switch plan on (paid)';

  @override
  String get officeSubOff => 'End subscription';

  @override
  String get officeSubDone => 'Done.';

  @override
  String get chatLockedTitle => 'Chat now lives inside each request';

  @override
  String get chatLockedText =>
      'Each matter has its own request; write to us and send papers inside it. Open your request, start a new one or book a consultation.';

  @override
  String get fileIntoRequest => 'File into a request';

  @override
  String get fileNewTopic => 'Or a new request on:';

  @override
  String get fileIntoDone => 'Filed.';

  @override
  String get sendWhereTitle => 'Where should it go?';

  @override
  String get sendWhereNote =>
      'Without a plan, papers go into a request or a booking, so they are filed in the right place.';

  @override
  String get sendWhereNew => 'New request';

  @override
  String sendWhereBooking(String when) {
    return 'My appointment $when';
  }

  @override
  String get sendPapersTitle => 'Personal papers';

  @override
  String get homeHi => 'Hello,';

  @override
  String homeHiName(String name) {
    return 'Hello $name,';
  }

  @override
  String get homeLawyer => 'Case with a lawyer';

  @override
  String get homeLawyerSub =>
      'We follow your case with the lawyer and translate.';

  @override
  String get accountFold => 'Account: e-mail, password, sign out';

  @override
  String get callClientFile => 'Client file';

  @override
  String get clientAllPapers => 'All papers';

  @override
  String get clientSharedLines => 'Details shared from his papers';

  @override
  String get staffTitle => 'Assistants';

  @override
  String get staffSub =>
      'Add an assistant by e-mail. Full work rights, but no staff or money settings.';

  @override
  String get staffEmail => 'Assistant\'s e-mail';

  @override
  String get staffAdd => 'Add';

  @override
  String get staffRemove => 'Remove';

  @override
  String staffRemoveAsk(String name) {
    return 'Remove $name as assistant?';
  }

  @override
  String get staffNoAccount =>
      'No account for this e-mail yet. The assistant must sign up first.';

  @override
  String get staffIsAdmin =>
      'This is the admin account; it is not changed here.';

  @override
  String get staffSelf => 'You cannot change your own account.';

  @override
  String get staffDone => 'Done.';

  @override
  String get staffAdmin => 'Admin';

  @override
  String get staffNone => 'No assistants yet.';

  @override
  String get staffNeedsServer => 'Works after the server update (0033).';

  @override
  String get catCar => 'Car workshops';

  @override
  String get catMoving => 'Moving companies';

  @override
  String get catCleaning => 'Cleaning companies';

  @override
  String get catRealestate => 'Real estate offices';

  @override
  String get catHair => 'Hairdressers and barbers';

  @override
  String get reqSearchName => 'Search by name';

  @override
  String get chatToRequests => 'My requests';

  @override
  String get pshareTitle => 'Let the Hulul office see my file';

  @override
  String get pshareOffNote =>
      'Off: your papers and numbers are only on your phone.';

  @override
  String get pshareOnNote =>
      'On: the office sees a copy of your papers and numbers, updated by itself, so it can fill your forms. Turn off any time.';

  @override
  String get pshareOnTitle => 'Share your file?';

  @override
  String get pshareOnText =>
      'A copy of your papers and numbers and those of your children under 18 (with photos) is stored privately. Only the Hulul office sees it, to fill in your forms.\n\nAdult family members (18+) only when \"agrees\" is ticked for them.\n\nEvery time the office opens your file it is logged.\nSwitching off deletes the copy from the server.';

  @override
  String get pshareOnYes => 'I agree, share';

  @override
  String get pshareOffTitle => 'Stop sharing?';

  @override
  String get pshareOffText =>
      'The copy is deleted from the server; the office no longer sees it. Your papers on the phone stay. Papers sent inside requests stay there.';

  @override
  String get pshareOffYes => 'Stop and delete';

  @override
  String get pshareOnDone => 'Done: the office can see your file';

  @override
  String get pshareOffDone => 'Sharing stopped, copy deleted';

  @override
  String get pshareFailed => 'Did not work. Check the internet and try again';

  @override
  String get pshareLogTitle => 'Who opened my file';

  @override
  String get pshareLogEmpty => 'Nobody opened it yet';

  @override
  String get pshareOffice => 'Hulul office';

  @override
  String get pshareOfficeBtn => 'Shared personal file';

  @override
  String get pshareOfficeNone => 'The client has not shared the file';

  @override
  String pshareOfficeUpdated(String date) {
    return 'Last updated: $date';
  }

  @override
  String get pshareOfficeLogged =>
      'Opening this file is logged and visible to the client.';

  @override
  String get authTile => 'Prepare your application';

  @override
  String get authTileSub => 'Which papers do you need?';

  @override
  String get authIntro =>
      'Pick the matter, we compare it with the papers on your phone. Lists are guidance only, the office checks your case.';

  @override
  String get authSearch => 'Search: Jobcenter, Kindergeld, residence...';

  @override
  String get authGroupMoney => 'Financial support';

  @override
  String get authGroupFamily => 'Family';

  @override
  String get authGroupHousing => 'Housing';

  @override
  String get authGroupResidence => 'Residence';

  @override
  String get authNone =>
      'Nothing found. Try another word or send a normal request.';

  @override
  String authOffice(String office) {
    return 'Office: $office';
  }

  @override
  String get authPapers => 'Papers usually asked for (guidance)';

  @override
  String get authHave => 'have it';

  @override
  String get authMissing => 'missing';

  @override
  String get authExpired => 'expired, not valid';

  @override
  String get authCheck => 'not in My papers, check yourself';

  @override
  String get authAddMissing => 'Add the missing paper';

  @override
  String get authLocked =>
      'Your papers are locked. Open them to see what you have and what is missing.';

  @override
  String get authUnlock => 'Open my papers';

  @override
  String authCount(String have, String all) {
    return '$have of $all ready';
  }

  @override
  String get authSend => 'Send the request to the Hulul office';

  @override
  String get authConsentTitle => 'What goes with the request?';

  @override
  String get authConsentNote =>
      'Only what you pick here leaves your phone, and only to the Hulul office.';

  @override
  String get authConsentNone => 'No valid papers to send, only the list goes.';

  @override
  String get authConsentAgree =>
      'I agree to send my choice to the Hulul office';

  @override
  String get authSent => 'Your request reached the Hulul office';

  @override
  String get authOpenRequest => 'Open the request';

  @override
  String get authHead => 'I need help with';

  @override
  String get authHaveTitle => 'Sent along:';

  @override
  String get authMissingTitle => 'Missing:';

  @override
  String get authExpiredTitle => 'Have it, but expired:';

  @override
  String get authCheckTitle => 'Still to check:';

  @override
  String get authNote => '(Guidance list, the office checks the case.)';

  @override
  String get authNr => 'No.';

  @override
  String get authUntil => 'valid until';

  @override
  String get actMenu => 'Action';

  @override
  String get rejectAct => 'Decline request';

  @override
  String get rejectTitle => 'Why decline?';

  @override
  String get rejectR1 => 'This request is outside our services';

  @override
  String get rejectR2 => 'We cannot help with this right now';

  @override
  String get rejectR3 => 'Details are missing, please send it again';

  @override
  String get rejectNote => 'Reason in your own words (optional)';

  @override
  String get rejectSend => 'Decline and tell the client';

  @override
  String get rejectedLine => 'Sorry, we could not accept this request.';

  @override
  String get rejectedDone => 'Declined, client informed';

  @override
  String get chatPinTitle => 'Chat with Hulul';

  @override
  String get chatPinSub => 'Write or send the office a voice message any time';

  @override
  String get lawSpecOffice => 'Not sure, the office decides';

  @override
  String get profileCity => 'City (optional)';

  @override
  String get lawOffer1Label => 'Lawyer contact – 50 €';

  @override
  String get lawOffer1Text =>
      'We contact a suitable lawyer, explain your case and book an appointment.\nLawyer and court fees are not included; you pay them directly to the lawyer.';

  @override
  String get lawOffer2Label => 'Whole case support – 200 €';

  @override
  String get lawOffer2Text =>
      'We follow your case from start to end: contact with the lawyer, papers and translations, appointments and updates.\nWe are not a law firm. Lawyer and court fees are not included; you pay them directly to the lawyer.';

  @override
  String get offerVmNote =>
      'After paying you sign the power of attorney once (for all services), then we start.';

  @override
  String get officeMsgTitle => 'Message to the client';

  @override
  String get officeMsgNote =>
      'Opens a new request \"Message from Hulul\" for him; he gets a notification and answers there.';

  @override
  String get officeMsgSend => 'Send';

  @override
  String get officeMsgSent => 'Sent ✓';

  @override
  String get officeMsgFailed => 'Not sent. Please try again.';

  @override
  String dirSpecUnknown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lawyers, field not known',
      one: '1 lawyer, field not known',
    );
    return '$_temp0';
  }

  @override
  String get dirSpecUnknownHint =>
      'They may work in this field too – ask first.';

  @override
  String get dirOfficial => 'Official register';

  @override
  String get specBraces => 'Braces';

  @override
  String get specOralSurgery => 'Oral surgery';

  @override
  String get specImplant => 'Implants';

  @override
  String get specIntegration => 'Integration course';

  @override
  String get specAlpha => 'Literacy course';

  @override
  String get specDeaf => 'For deaf people';

  @override
  String get draftRestored => 'Your draft is back.';

  @override
  String get draftDiscard => 'Discard';

  @override
  String get reqDelete => 'Delete request';

  @override
  String get reqDeleteAsk => 'Delete this request?';

  @override
  String get reqDeleteSub =>
      'It disappears from your requests. The office sees that you deleted it.';

  @override
  String get reqDeleted => 'Request deleted';

  @override
  String get reqDeleteRefused =>
      'You cannot delete it now: the office started or you paid. Write to the office.';

  @override
  String get reqDeleteNotReady =>
      'Deleting is not ready on the server yet, try later.';

  @override
  String get reqDeletedByClient => 'Deleted by the client';

  @override
  String get reqClientName => 'Client';

  @override
  String get newMessage => 'New message';

  @override
  String get famOfficeOk => 'Agrees that the Hulul office sees the papers';

  @override
  String get famOfficeOkSub =>
      'Needed from 18: ask first. Without the tick the papers stay on your phone only.';

  @override
  String get reqJoinAsk => 'Add it to the open request?';

  @override
  String reqJoinSub(String topic) {
    return 'You have an open request about \"$topic\" without a price yet. Add this post to it, or open a separate request?';
  }

  @override
  String get reqJoinYes => 'Add to it';

  @override
  String get reqJoinNo => 'Separate request';

  @override
  String get reqJoined => 'Added to the open request';

  @override
  String get dirHululOk => 'Checked by Hulul';

  @override
  String get dirArabicYes => 'Speaks Arabic';

  @override
  String get dirArabicNo => 'No Arabic';

  @override
  String get dashTitle => 'Numbers';

  @override
  String get dashOpen => 'Open requests';

  @override
  String get dashNew => 'New requests';

  @override
  String get dashMessages => 'New messages';

  @override
  String get dashClients => 'Clients';

  @override
  String get dashPaid => 'Paid this month';

  @override
  String get dashWaitPay => 'Waiting for payment';

  @override
  String get dashRating => 'Satisfied';

  @override
  String get dashDirectory => 'Check the directory';

  @override
  String get dirReviewHint =>
      'Search a lawyer, doctor or place. Mark \"Checked by Hulul\" only if you know them well, \"Speaks Arabic\" only after a call. Clients see the mark.';

  @override
  String get dirReviewSearch => 'Name, street or postcode';

  @override
  String get dirReviewArabic => 'To check: websites with Arabic script';

  @override
  String get dirReviewArabicSub =>
      'Arabic letters on the website but no clear sentence. Call and mark.';

  @override
  String get dirReviewFailed => 'Not saved, check the internet';

  @override
  String dirReviewDone(String n) {
    return 'Checked ($n)';
  }

  @override
  String get catJobs => 'Work & companies';

  @override
  String get specTemp => 'Staffing agencies';

  @override
  String get specEmployer => 'Plants, logistics, warehouses';

  @override
  String get jobsNote =>
      'Companies in Leipzig that employ workers (checked that they exist). A staffing agency hires you and sends you to work at other companies. We do not know if they hire right now: call or check their website.';

  @override
  String get specSecurity => 'Security firms';

  @override
  String get specCare => 'Care homes and care services';

  @override
  String get specConstruction => 'Building firms';

  @override
  String get homePlanTitle => 'Subscribe: we handle your paperwork';

  @override
  String get homePlanBody =>
      'Every month we take care of your letters and applications, for you and your family.';

  @override
  String get homePlanChip1 => 'All letters';

  @override
  String get homePlanChip2 => 'Advice every month';

  @override
  String get homePlanChip3 => 'For your family';

  @override
  String get homePlanPerMonth => 'per month and person';

  @override
  String get homePlanGo => 'See the plan';

  @override
  String get nmTitleOne => 'New message';

  @override
  String nmTitleMany(int n) {
    return 'New messages in $n requests';
  }

  @override
  String nmMore(int n) {
    return 'and $n more below';
  }

  @override
  String get nmOffer => 'Price offer from the office';

  @override
  String get nmVollmacht => 'The office needs your power of attorney';

  @override
  String get nmPapers => 'The office needs papers from you';

  @override
  String get nmFile => 'Voice message or file';

  @override
  String get inboxRejected => 'The office cannot take this request';

  @override
  String waitHours(int n) {
    return '$n h';
  }

  @override
  String waitDays(int n) {
    return '$n days';
  }

  @override
  String get lateTitle => 'Late work';

  @override
  String get avgReply => 'Avg. first reply (30 days)';

  @override
  String get lateCount => 'Waiting over 1 day';

  @override
  String get lateListTitle => 'Clients waiting for the office';

  @override
  String get lateNone => 'Nobody waits longer than a day. Great!';

  @override
  String lateWaits(String wait) {
    return 'waiting for $wait';
  }

  @override
  String get staffWorkTitle => 'Team work this month';

  @override
  String get staffWorkNone => 'No replies this month yet';

  @override
  String get staffUnnamed => 'No name';

  @override
  String staffLines(int n) {
    return '$n replies';
  }

  @override
  String get moneyTitle => 'Money';

  @override
  String get moneyPrev => 'Previous month';

  @override
  String get moneyNext => 'Next month';

  @override
  String get moneyIncome => 'Income this month';

  @override
  String get moneyConsult => 'of which consultations';

  @override
  String get moneyServices => 'of which services';

  @override
  String get moneyCount => 'Number of payments';

  @override
  String get moneyCsv => 'File for the accountant (Excel)';

  @override
  String get moneyCsvNote =>
      'Every payment of the month (date, client, service, amount). Subscriptions run through Stripe: add Stripe\'s report.';

  @override
  String get subsTitle => 'Subscriptions';

  @override
  String get subsActive => 'Active subscriptions';

  @override
  String get subsSplit => 'monthly / yearly';

  @override
  String subsSplitValue(int m, int y) {
    return '$m / $y';
  }

  @override
  String get subsPeople => 'People covered';

  @override
  String get subsIncome => 'Subscription income per month (approx.)';

  @override
  String get subsEnding => 'Cancelled, running out';

  @override
  String get subsUnpaid => 'Not paid';

  @override
  String get moneyList => 'Payments';

  @override
  String get moneyNone => 'No payments this month.';

  @override
  String get moneyOnline => 'online';

  @override
  String get moneyAtOffice => 'at the office';

  @override
  String get annTitle => 'Message to all clients';

  @override
  String get annHint =>
      'Goes to all clients: phone notification and on top of the home screen. Office news only (holidays, hours, new service), never client data.';

  @override
  String get annTitleField => 'Title';

  @override
  String get annTitleEx => 'e.g. Office closed for the holidays';

  @override
  String get annBodyField => 'Text';

  @override
  String annUntilDefault(int n) {
    return 'Stays $n days on the home screen';
  }

  @override
  String annUntil(String date) {
    return 'Stays on the home screen until $date';
  }

  @override
  String get annUntilPick => 'Change';

  @override
  String get annSend => 'Send to all';

  @override
  String get annConfirmTitle => 'Send to all clients?';

  @override
  String get annConfirmBody =>
      'All clients get a phone notification. It cannot be recalled; you can still remove the message from the app.';

  @override
  String get annSent => 'Sent to all.';

  @override
  String get annPast => 'Sent messages';

  @override
  String get annNone => 'No messages yet.';

  @override
  String get annLive => 'showing';

  @override
  String get annOver => 'ended';

  @override
  String get annFromOffice => 'From the Hulul office';

  @override
  String get annClose => 'Close';

  @override
  String get earlyStartCheck =>
      'I ask you to start immediately and I know my right of withdrawal ends once the service is fully provided.';

  @override
  String get cancelEntry => 'Cancel contracts here';

  @override
  String get cancelEntrySub => 'Cancel your subscription, with receipt';

  @override
  String get cancelWho => 'Who is cancelling?';

  @override
  String get cancelName => 'Name';

  @override
  String get cancelWhich => 'Which contract?';

  @override
  String cancelContract(String billing, int n) {
    return 'Hulul subscription, $billing, $n person(s)';
  }

  @override
  String get cancelKindOrdinary => 'Ordinary cancellation at the earliest date';

  @override
  String get cancelKindExtra => 'Extraordinary cancellation for good cause';

  @override
  String get cancelReason => 'Reason';

  @override
  String get cancelReasonNeeded => 'Please give the reason.';

  @override
  String cancelEffectiveOn(String date) {
    return 'Cancellation takes effect on: $date';
  }

  @override
  String get cancelNow => 'Cancel now';

  @override
  String get cancelNoSub => 'You have no running subscription.';

  @override
  String get cancelFailed =>
      'The cancellation could not be saved. Try again later or write to info@hulul.de.';

  @override
  String get cancelDoneTitle => 'Cancellation received';

  @override
  String cancelDoneAt(String date, String time) {
    return 'Received on $date at $time';
  }

  @override
  String get cancelDoneNote =>
      'Take a screenshot or copy the receipt. A refund within the first 3 months is handled by the office.';

  @override
  String get cancelCopy => 'Copy receipt';

  @override
  String get cancelCopied => 'Copied.';

  @override
  String cancelledOn(String date) {
    return 'Cancelled as of $date';
  }

  @override
  String officeSubCancelled(String date) {
    return 'cancelled as of $date';
  }

  @override
  String get pushOk => 'Notifications: working ✓';

  @override
  String pushFailed(String err) {
    return 'Notifications: failed – $err';
  }

  @override
  String get pushStarting => 'Notifications: starting …';

  @override
  String get pushNotSet => 'Notifications: not set up in this build';

  @override
  String get pushRetry => 'Try again';

  @override
  String nmBannerFrom(String who) {
    return 'New message from $who';
  }

  @override
  String nmBannerMany(int n) {
    return '$n new messages in your requests';
  }

  @override
  String get nmBannerOffice => 'Hulul office';

  @override
  String get nmBannerClient => 'a client';

  @override
  String get nmBannerOpen => 'Open';

  @override
  String get pshareNoAccess =>
      'The server did not allow opening the file. The client may have stopped sharing, or the file was deleted.';
  @override
  String get categoryRequests => 'Applications and requests';

  @override
  String get categoryRequestsSub => 'Letters, requests and case follow-up in one place.';

  @override
  String get categoryAdvice => 'Consultations and help';

  @override
  String get categoryAdviceSub => 'Book a consultation or open the help section when needed.';

  @override
  String get categoryDirectory => 'Service and professional directory';

  @override
  String get categoryDirectorySub => 'Find doctors, lawyers and interpreters.';
}
