// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appName => 'Hulul Deutschland';

  @override
  String get navHome => 'Start';

  @override
  String get navSettings => 'Mein Konto';

  @override
  String get homeHello => 'Hallo 👋';

  @override
  String get homeDirectorySection => 'Verzeichnis Leipzig';

  @override
  String get serviceArrange => 'Termin für mich buchen';

  @override
  String get privateOfficeNote => 'Hulul ist ein privates Büro, keine Behörde.';

  @override
  String get catDoctor => 'Ärztinnen und Ärzte';

  @override
  String get catDentist => 'Zahnärzte';

  @override
  String get catPsy => 'Psychotherapie';

  @override
  String get catLawyer => 'Anwaltskanzleien';

  @override
  String get catTax => 'Steuerberatung';

  @override
  String get catAll => 'Alle';

  @override
  String get directorySearchHint => 'Name, Straße oder PLZ suchen';

  @override
  String directoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Treffer',
      one: '1 Treffer',
      zero: 'Keine Treffer',
    );
    return '$_temp0';
  }

  @override
  String get directoryEmpty =>
      'Nichts gefunden. Versuch einen anderen Begriff.';

  @override
  String get openInMaps => 'In Karte öffnen';

  @override
  String get website => 'Website';

  @override
  String get osmAttribution =>
      'Verzeichnisdaten: © OpenStreetMap contributors (ODbL) · Overture Maps Foundation (CDLA-Permissive-2.0)';

  @override
  String get errorTitle => 'Etwas ist schiefgelaufen';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get couldNotOpenLink => 'Der Link konnte nicht geöffnet werden.';

  @override
  String version(String v) {
    return 'Version $v';
  }

  @override
  String get brandA => 'Hulul';

  @override
  String get brandB => 'Deutschland';

  @override
  String get consultSub => 'Im Büro oder Anruf in der App';

  @override
  String get socialNote =>
      'Hulul ist ein privates Büro und keine Behörde. Wir bieten ausschließlich soziale, administrative und organisatorische Unterstützung.';

  @override
  String get navRequests => 'Anliegen';

  @override
  String get newRequest => 'Neues Anliegen';

  @override
  String get reqKind => 'Worum geht es?';

  @override
  String get kindLetter => 'Ich habe Post bekommen';

  @override
  String get kindApplication => 'Antrag oder Formular ausfüllen';

  @override
  String get kindOther => 'Etwas anderes';

  @override
  String get reqTitle => 'Kurzer Titel';

  @override
  String get reqTitleHint => 'z. B. Brief vom Jobcenter';

  @override
  String get reqDetails => 'Beschreib dein Anliegen';

  @override
  String get reqDetailsHint =>
      'Was hast du bekommen und wobei sollen wir helfen?';

  @override
  String get reqDeadline => 'Gibt es eine Frist?';

  @override
  String get reqUrgent => 'Dringend';

  @override
  String get reqUrgentSub => 'Antwort am selben Tag, wenn vor 12 Uhr gesendet';

  @override
  String get send => 'Senden';

  @override
  String get required => 'Bitte ausfüllen';

  @override
  String get reqSent => 'Anliegen gesendet ✓';

  @override
  String get reqEmpty => 'Du hast noch kein Anliegen gesendet.';

  @override
  String get reqLocalNote =>
      'Testversion: Das Anliegen wird nur auf deinem Gerät gespeichert und erreicht das Büro noch nicht.';

  @override
  String get stepReceived => 'Eingegangen';

  @override
  String get stepReviewing => 'In Prüfung';

  @override
  String get stepWorking => 'In Bearbeitung';

  @override
  String get stepDone => 'Erledigt';

  @override
  String replyBy(String date) {
    return 'Antwort bis $date';
  }

  @override
  String deadlineDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Noch $days Tage',
      one: 'Noch 1 Tag',
      zero: 'Frist endet heute',
    );
    return '$_temp0';
  }

  @override
  String get deadlineOver => 'Frist abgelaufen';

  @override
  String deadlineLabel(String date) {
    return 'Frist: $date';
  }

  @override
  String sentOn(String date) {
    return 'Gesendet am $date';
  }

  @override
  String get pickDate => 'Datum wählen';

  @override
  String get urgentTag => 'Dringend';

  @override
  String get freeHelp =>
      'Kostenlose Hilfe gesucht? Die Migrationsberatung (MBE) berät kostenlos, z. B. online über mbeon.de';

  @override
  String get language => 'Sprache';

  @override
  String get consultTitle => 'Beratung buchen';

  @override
  String get consultantRole => 'Sozialarbeiter und rechtlicher Betreuer';

  @override
  String get consultantStudy => 'Absolvent der HTWK Leipzig';

  @override
  String consultantYears(int years) {
    return '$years Jahre Erfahrung in Deutschland';
  }

  @override
  String get consultHow => 'Wie möchtest du beraten werden?';

  @override
  String get modeOffice => 'Im Büro';

  @override
  String get modeOfficeSub => 'Eisenbahnstr. 106, Leipzig';

  @override
  String get modeCall => 'Anruf in der App';

  @override
  String get modeCallSub => 'Von zu Hause, per Audio';

  @override
  String get consultLength => 'Dauer';

  @override
  String minutes(int m) {
    return '$m Min.';
  }

  @override
  String get consultTopic => 'Thema';

  @override
  String get consultDay => 'Tag';

  @override
  String get consultOtherDay => 'Anderes Datum';

  @override
  String get consultTime => 'Uhrzeit';

  @override
  String get noSlots =>
      'An diesem Tag ist nichts frei. Bitte anderen Tag wählen.';

  @override
  String get summary => 'Zusammenfassung';

  @override
  String get total => 'Betrag';

  @override
  String get bookAndPay => 'Buchen';

  @override
  String get payNote =>
      'Online-Zahlung ist in der Testversion noch nicht aktiv; der Termin wird gespeichert. Sagst du ab, gibt es keine Erstattung; sagt das Büro ab, bekommst du alles zurück.';

  @override
  String get bookingSaved => 'Termin gespeichert ✓';

  @override
  String get myBookings => 'Meine Termine';

  @override
  String get myRequests => 'Meine Anliegen';

  @override
  String get statusAwaitingPayment => 'Zahlung ausstehend';

  @override
  String get statusConfirmed => 'Bestätigt';

  @override
  String get statusCancelled => 'Abgesagt';

  @override
  String get pickAll => 'Bitte Dauer, Thema und Uhrzeit wählen';

  @override
  String get topic_sozial => 'Allgemeine Sozialberatung';

  @override
  String get topic_jc => 'Jobcenter / Bürgergeld';

  @override
  String get topic_kg => 'Kindergeld, Elterngeld, Wohngeld';

  @override
  String get topic_aufenthalt => 'Aufenthaltstitel / Verlängerung';

  @override
  String get topic_nieder => 'Niederlassungserlaubnis';

  @override
  String get topic_einb => 'Einbürgerung';

  @override
  String get topic_heirat => 'Eheschließung';

  @override
  String get topic_scheidung => 'Scheidung';

  @override
  String get topic_unterhalt => 'Unterhalt';

  @override
  String get topic_arbeit => 'Arbeit / Probleme im Job';

  @override
  String get topic_vertrag => 'Verträge (Handy, Internet, Versicherung)';

  @override
  String get topic_schule => 'Kita / Schule';

  @override
  String get topic_miete => 'Wohnung / Miete';

  @override
  String get topic_kk => 'Krankenkasse / Rente';

  @override
  String get topic_pflege => 'Pflege / Behinderung';

  @override
  String get topic_schulden => 'Schulden / Inkasso';

  @override
  String get topic_other => 'Anderes Thema';

  @override
  String get deadlineYes => 'Ja, es gibt eine Frist';

  @override
  String get deadlineNo => 'Nein / weiß nicht';

  @override
  String get in1w => 'In 1 Woche';

  @override
  String get in2w => 'In 2 Wochen';

  @override
  String get in1m => 'In 1 Monat';

  @override
  String get deadlineHint =>
      'Die Frist steht meist im Brief bei „Frist“ oder „bis zum“.';

  @override
  String get arrTitle => 'Termin für mich buchen';

  @override
  String get arrIntro =>
      'Du musst keinen Arzt oder Anwalt kennen. Sag uns was und wo – wir rufen an, buchen den ersten passenden Termin in deinen Zeiten und sagen dir Bescheid.';

  @override
  String get arrCat => 'Bei wem?';

  @override
  String get arrSpec => 'Fachrichtung';

  @override
  String get arrSpecAny => 'Weiß nicht / allgemein';

  @override
  String get arrCity => 'Stadt';

  @override
  String get arrPlz => 'PLZ';

  @override
  String get arrPlzHint => 'optional';

  @override
  String get arrPlzBad => 'PLZ hat 5 Ziffern';

  @override
  String get arrLang => 'Sprache';

  @override
  String get arrLangAr => 'Möglichst Arabisch';

  @override
  String get arrLangAny => 'Egal';

  @override
  String get arrIns => 'Krankenversicherung';

  @override
  String get insPublic => 'gesetzlich';

  @override
  String get insPrivate => 'privat';

  @override
  String get arrRef => 'Überweisung';

  @override
  String get refHave => 'Habe ich';

  @override
  String get refLater => 'Schicke ich später';

  @override
  String get refNo => 'Nicht nötig';

  @override
  String get refNote =>
      'Die meisten Fachärzte wollen eine Überweisung vom Hausarzt, manche nicht. Hast du eine, fotografiere oder lade sie hoch. Schickst du sie später, suchen wir, sobald sie da ist.';

  @override
  String get arrWhy => 'Worum geht es kurz?';

  @override
  String get arrWhyHint =>
      'z. B. Knieschmerzen seit 2 Monaten / Anwalt für Bußgeld';

  @override
  String get arrUrg => 'Wie dringend?';

  @override
  String get urgNormal => 'Normal';

  @override
  String get urgUrgent => 'Dringend (innerhalb 7 Tagen)';

  @override
  String get arrWin => 'Passende Zeiten';

  @override
  String get winMorning => 'Vormittags';

  @override
  String get winAfternoon => 'Nachmittags';

  @override
  String get winAny => 'Jederzeit';

  @override
  String get arrAvoid => 'Wann kannst du NICHT? (optional)';

  @override
  String get arrAvoidHint => 'z. B. mittwochs nicht, nicht nach 15 Uhr';

  @override
  String get arrAlt => 'Wenn kein Termin bald frei ist?';

  @override
  String get altOnlyThis => 'Nur in meiner Gegend';

  @override
  String get altSameNearby => 'Gleiches Fach in der Nähe';

  @override
  String get altEarliest => 'Frühester Termin, egal wo';

  @override
  String get arrFeeTitle => 'Vermittlungsgebühr';

  @override
  String get arrFeeNote => 'Zahlung nur, wenn wir einen Termin finden.';

  @override
  String get tip116117 =>
      'Tipp: Die Terminservicestelle 116117 vermittelt Facharzttermine innerhalb von 4 Wochen, wenn die Überweisung einen Dringlichkeitscode hat. Wir nutzen sie für dich.';

  @override
  String get tipBeratungshilfe =>
      'Tipp: Bei geringem Einkommen gibt es beim Amtsgericht einen Beratungshilfeschein, der die meisten Anwaltskosten deckt. Wir helfen dabei.';

  @override
  String get arrConsentBook =>
      'Ich beauftrage Hulul, in meinem Namen einen Termin in meinen Zeiten zu buchen, und dafür nur Name, Geburtsdatum, Versicherung, Telefon und Anlass weiterzugeben.';

  @override
  String get arrConsentFee =>
      'Die Vermittlungsgebühr zahle ich nur, wenn ein Termin gebucht wurde. Kann ich nicht kommen, sage ich mindestens 24 Std. vorher selbst ab (manche Praxen berechnen Ausfallgebühren).';

  @override
  String get arrConsentsMissing => 'Bitte beide Punkte bestätigen';

  @override
  String get arrSent =>
      'Anfrage erhalten. Wir melden uns, sobald der Termin steht.';

  @override
  String get arrSentRef =>
      'Anfrage erhalten. Schick uns die Überweisung, dann suchen wir.';

  @override
  String get myArranged => 'Terminanfragen';

  @override
  String get arrStSearching => 'Wir suchen';

  @override
  String get arrStWaitingDocs => 'Warten auf Überweisung';

  @override
  String get arrStBooked => 'Gebucht';

  @override
  String get arrStNotFound => 'Nichts gefunden';

  @override
  String get arrStCancelled => 'Storniert';

  @override
  String arrFeeOnSuccess(String fee) {
    return '$fee nur bei Erfolg';
  }

  @override
  String get spec_general => 'Allgemeinmedizin';

  @override
  String get spec_internal => 'Innere Medizin';

  @override
  String get spec_ortho => 'Orthopädie';

  @override
  String get spec_gyn => 'Gynäkologie';

  @override
  String get spec_kids => 'Kinderheilkunde';

  @override
  String get spec_psychiatry => 'Psychiatrie/Neurologie';

  @override
  String get spec_eye => 'Augenheilkunde';

  @override
  String get spec_ent => 'HNO';

  @override
  String get spec_skin => 'Dermatologie';

  @override
  String get spec_uro => 'Urologie';

  @override
  String get spec_surgery => 'Chirurgie';

  @override
  String get spec_radio => 'Radiologie';

  @override
  String get spec_family => 'Familienrecht';

  @override
  String get spec_criminal => 'Strafrecht';

  @override
  String get spec_asylum => 'Asyl- & Ausländerrecht';

  @override
  String get spec_labour => 'Arbeitsrecht';

  @override
  String get spec_rent => 'Mietrecht';

  @override
  String get spec_social => 'Sozialrecht';

  @override
  String get spec_traffic => 'Verkehrsrecht';

  @override
  String get spec_inherit => 'Erbrecht';

  @override
  String get spec_business => 'Gesellschafts-/Vertragsrecht';

  @override
  String get arrFillMissing =>
      'Es fehlt noch etwas – wir haben dich zum ersten roten Feld gebracht.';

  @override
  String get profileTitle => 'Meine Daten';

  @override
  String get profileSub => 'Name, Geburtsdatum, Telefon, Versicherung';

  @override
  String get profileIntro =>
      'Wir brauchen diese Angaben, um Termine in deinem Namen zu buchen. Einmal ausfüllen, jederzeit änderbar.';

  @override
  String get profileName => 'Vollständiger Name (wie im Ausweis)';

  @override
  String get profileNameHint => 'z. B. Ahmad Al Ali';

  @override
  String get profileNameBad => 'Bitte Vor- und Nachname';

  @override
  String get profileBirth => 'Geburtsdatum';

  @override
  String get profilePhone => 'Telefonnummer';

  @override
  String get profilePhoneBad => 'Telefonnummer ungültig';

  @override
  String get profilePrivacy =>
      'Wir geben nur diese Angaben und den Anlass an die Praxis oder Kanzlei weiter, sonst an niemanden.';

  @override
  String get profileSave => 'Speichern';

  @override
  String get profileSaved => 'Daten gespeichert';

  @override
  String get profileEdit => 'Ändern';

  @override
  String get profileFill => 'Meine Daten ausfüllen';

  @override
  String get arrWho => 'Wir buchen auf';

  @override
  String get arrNeedProfile =>
      'Um in deinem Namen zu buchen, brauchen wir Name, Geburtsdatum und Telefon.';

  @override
  String get consultantName => 'Malek Alabdulah';

  @override
  String get attTitle => 'Anhänge';

  @override
  String get attAdd => 'Foto oder PDF hinzufügen';

  @override
  String attHint(int n) {
    return 'Ganzes Blatt, gut lesbar. Bis zu $n Dateien, je bis 3 MB.';
  }

  @override
  String attTooMany(int n) {
    return 'Höchstens $n Dateien.';
  }

  @override
  String get attTooBig => 'Die Datei ist größer als 3 MB.';

  @override
  String get attWrongType => 'Nur Fotos oder PDF.';

  @override
  String get attStorageFull =>
      'Kein Platz auf dem Gerät. Bitte kleinere Datei.';

  @override
  String get attRemove => 'Entfernen';

  @override
  String sizeKb(String n) {
    return '$n KB';
  }

  @override
  String sizeMb(String n) {
    return '$n MB';
  }

  @override
  String get refUpload => 'Überweisung fotografieren oder hochladen';

  @override
  String get refFileMissing =>
      'Bitte die Überweisung fotografieren oder hochladen.';

  @override
  String get refUploaded =>
      'Überweisung erhalten. Wir suchen jetzt einen Termin.';

  @override
  String get scanBtn => 'Scannen';

  @override
  String get scanTitle => 'Dokument scannen';

  @override
  String get scanTip =>
      'Jede Seite einzeln, auf dunklem Tisch, mit gutem Licht. Wir schneiden zu, machen es lesbar und erstellen ein PDF.';

  @override
  String get scanCamera => 'Seite fotografieren';

  @override
  String get scanGallery => 'Aus der Galerie';

  @override
  String scanPage(int n) {
    return 'Seite $n';
  }

  @override
  String get scanDone => 'Fertig, PDF erstellen';

  @override
  String get scanWorking => 'Einen Moment …';

  @override
  String get scanEmpty => 'Noch keine Seite.';

  @override
  String get scanFail => 'Bild konnte nicht geöffnet werden.';

  @override
  String scanMax(int n) {
    return 'Höchstens $n Seiten.';
  }

  @override
  String get navChat => 'Nachrichten';

  @override
  String get chatTitle => 'Hulul Büro';

  @override
  String get chatSub => 'Allgemeine Fragen · Antwort zu Bürozeiten';

  @override
  String get chatLocalNote =>
      'Testversion: Nachrichten bleiben auf dem Gerät und erreichen das Büro noch nicht.';

  @override
  String get chatEmpty =>
      'Schreib uns deine Frage oder scanne deinen Brief.\nWir antworten zu Bürozeiten.';

  @override
  String get chatHint => 'Nachricht schreiben …';

  @override
  String get arabicSpeaks => 'Spricht Arabisch';

  @override
  String get directoryArabicEmpty =>
      'Noch keine geprüften arabischsprachigen Einträge.';

  @override
  String get bookViaHulul => 'Termin über Hulul';

  @override
  String get arrWishedPlace => 'Termin gewünscht bei:';

  @override
  String get copy => 'Kopieren';

  @override
  String get copied => 'Kopiert ✓';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get delete => 'Löschen';

  @override
  String get save => 'Speichern';

  @override
  String get navWallet => 'Dokumente';

  @override
  String get walletTitle => 'Meine Dokumente';

  @override
  String get walletNote =>
      'Hier speicherst du deine wichtigen Dokumente. Sie bleiben auf deinem Gerät, mit deiner PIN gesperrt. Das Büro sieht nur, was du selbst mit „An das Büro senden“ schickst, damit es deine Anträge ausfüllen kann.';

  @override
  String get walletOpenNote =>
      'Sperrt sich nach 2 Minuten ohne Nutzung oder beim Verlassen der App.';

  @override
  String get walletLock => 'Sperren';

  @override
  String get walletOpen => 'Öffnen';

  @override
  String get walletAdd => 'Dokument hinzufügen';

  @override
  String get walletEdit => 'Dokument ändern';

  @override
  String get walletMe => 'Ich';

  @override
  String get walletSaved => 'Gespeichert ✓';

  @override
  String get walletDeleteQ => 'Dokument löschen?';

  @override
  String get walletDeleteNote =>
      'Dokument und Fotos werden vom Gerät gelöscht.';

  @override
  String get walletConsent =>
      'Ich bin einverstanden, dass meine Dokumente (auch sensible Daten) auf diesem Gerät gespeichert werden.';

  @override
  String get walletConsentNeeded => 'Bitte zuerst zustimmen.';

  @override
  String get pinPick => 'Wähle eine 6-stellige PIN:';

  @override
  String get pinNew => 'PIN';

  @override
  String get pinAgain => 'PIN wiederholen';

  @override
  String get pinSave => 'PIN speichern und öffnen';

  @override
  String get pinSixDigits => 'Die PIN muss 6 Ziffern haben.';

  @override
  String get pinNotSame => 'Die PINs stimmen nicht überein.';

  @override
  String get pinForgetNote =>
      'Merke dir die PIN gut. Ohne sie kann niemand die Dokumente öffnen.';

  @override
  String get pinAsk => 'PIN eingeben';

  @override
  String pinWrong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'PIN falsch. Noch $n Versuche.',
      one: 'PIN falsch. Noch 1 Versuch.',
    );
    return '$_temp0';
  }

  @override
  String pinWait(String time) {
    return '5-mal falsch. Erneut ab $time Uhr.';
  }

  @override
  String get wdType => 'Art des Dokuments';

  @override
  String get wdResidence => 'Aufenthaltstitel';

  @override
  String get wdPassport => 'Reisepass';

  @override
  String get wdIdCard => 'Ausweis';

  @override
  String get wdHealthCard => 'Gesundheitskarte';

  @override
  String get wdBirth => 'Geburtsurkunde';

  @override
  String get wdMarriage => 'Heiratsurkunde';

  @override
  String get wdSchool => 'Zeugnisse';

  @override
  String get wdOther => 'Sonstiges';

  @override
  String get wdPerson => 'Für wen?';

  @override
  String get wdNumber => 'Nummer (falls vorhanden)';

  @override
  String get wdNumberHint => 'z. B. Passnummer';

  @override
  String get wdExpiry => 'Gültig bis';

  @override
  String get wdExpiryPick => 'Datum wählen';

  @override
  String get wdExpiryNote => 'Wir erinnern dich 90 Tage vorher.';

  @override
  String get wdFiles => 'Fotos des Dokuments';

  @override
  String get wdNote => 'Notiz';

  @override
  String expExpired(String date) {
    return 'Abgelaufen $date';
  }

  @override
  String expSoon(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Läuft in $n Tagen ab',
      one: 'Läuft morgen ab',
      zero: 'Läuft heute ab',
    );
    return '$_temp0';
  }

  @override
  String expUntil(String date) {
    return 'Gültig bis $date';
  }

  @override
  String get renewHelp => 'Hilfe bei der Verlängerung';

  @override
  String renewTitle(String doc) {
    return 'Verlängerung: $doc';
  }

  @override
  String renewDetails(String date) {
    return 'Bitte helft mir bei der Verlängerung. Gültig bis $date. Welche Unterlagen brauche ich?';
  }

  @override
  String get chatMicDenied =>
      'Kein Zugriff aufs Mikrofon. Bitte in den Einstellungen erlauben.';

  @override
  String get cardTitle => 'Meine Angaben';

  @override
  String get cardNote =>
      'Jede Nummer steht neben ihrer Stelle, mit dem deutschen Namen wie in den Formularen. Tippen = kopieren.';

  @override
  String get cardFromProfile =>
      'Name, Telefon und Kasse aus «Meine Daten» ändern';

  @override
  String get cardCopyAll => 'Alles auf Deutsch kopieren';

  @override
  String get cardPdf => 'PDF auf Deutsch';

  @override
  String get cardBadFormat => 'Format stimmt nicht.';

  @override
  String get cardName => 'Vollständiger Name';

  @override
  String get cardBirth => 'Geburtsdatum';

  @override
  String get cardPhone => 'Telefon';

  @override
  String get cardInsurer => 'Krankenkasse';

  @override
  String get cardKvnr => 'Krankenversichertennummer';

  @override
  String get cardAddress => 'Straße und Hausnummer';

  @override
  String get cardEmail => 'E-Mail';

  @override
  String get cardFamily => 'Familienstand';

  @override
  String get cardSteuer => 'Steuer-ID';

  @override
  String get cardRv => 'Rentenversicherungsnummer';

  @override
  String get cardIban => 'IBAN';

  @override
  String get cardBg => 'BG-Nummer';

  @override
  String get cardKg => 'Kindergeldnummer';

  @override
  String get cardWg => 'Wohngeld-Aktenzeichen';

  @override
  String get cardAbh => 'Aktenzeichen Ausländerbehörde';

  @override
  String get planTitle => 'Abo';

  @override
  String get planTile => 'Hulul-Abo';

  @override
  String get planTileSub => 'Alle Briefe inklusive, mit Beratungen jeden Monat';

  @override
  String get planHero => 'Hulul-Abo';

  @override
  String get planHeroSub =>
      'Alle offiziellen Briefe für dich und deine Familie.';

  @override
  String get planInc1 =>
      'Alle Briefe und offiziellen Verwaltungsangelegenheiten';

  @override
  String get planInc2 =>
      'Sprachberatung in der App: Sprachnachricht schicken, wir antworten';

  @override
  String get planInc4 => 'Terminvermittlung ohne Gebühr';

  @override
  String get planPeople => 'Wie viele Personen?';

  @override
  String planPeopleCount(int n, int m) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Du + $m Familienmitglieder',
      one: 'Nur du',
    );
    return '$_temp0';
  }

  @override
  String planPeopleSub(String base, String member) {
    return 'Erste Person $base, jede weitere $member';
  }

  @override
  String get planHowPay => 'Wie möchtest du zahlen?';

  @override
  String get planMonthly => 'Monatlich';

  @override
  String get planYearly => 'Jährlich';

  @override
  String get planPerMonth => 'pro Monat';

  @override
  String get planPerYear => 'pro Jahr, einmalig';

  @override
  String planSave(String amount) {
    return 'Spare $amount';
  }

  @override
  String planOfferSoon(String offer, String price) {
    return 'Startangebot: Monatsabo vom 1. bis 31.1.2027, erster Monat $offer statt $price.';
  }

  @override
  String planOfferNow(String amount) {
    return 'Startangebot aktiv: erster Monat $amount günstiger.';
  }

  @override
  String get planFirstPay => 'Erste Zahlung';

  @override
  String planThenMonthly(String price) {
    return 'Danach $price pro Monat, mindestens 3 Monate, danach monatlich kündbar.';
  }

  @override
  String planThenYearly(String price) {
    return 'Nach dem Jahr monatlich ($price), außer du kündigst.';
  }

  @override
  String get planRuleMonthly =>
      'Monatlich: mindestens 3 Monate, danach jederzeit zum Monatsende kündbar.';

  @override
  String get planRuleYearly =>
      'Jährlich: einmal bezahlt; nach der 14-tägigen Widerrufsfrist keine Rückerstattung.';

  @override
  String get planRuleWiderruf =>
      'Widerruf innerhalb von 14 Tagen: Rückzahlung abzüglich genutzter Leistungen.';

  @override
  String get planRuleUnpaid =>
      'Unbezahlt: Leistungen pausieren, «Dokumente» bleibt offen.';

  @override
  String get planSoon => 'Abo startet zum Launch';

  @override
  String get planSoonNote => 'Zahlung noch nicht aktiv, startet am 1.1.2027.';

  @override
  String get remTitle => 'Erinnerungen an Ablaufdaten';

  @override
  String get remSub =>
      '6 Monate, 3 Monate, 1 Monat, 1 Woche vorher und am Tag. Ohne Dokumentnamen.';

  @override
  String get remWeb =>
      'Handy-Erinnerungen gibt es in der App. Hier siehst du sie in «Dokumente» und auf der Startseite.';

  @override
  String get remDenied =>
      'Keine Erlaubnis für Benachrichtigungen. Bitte in den Einstellungen erlauben.';

  @override
  String get notifTitle => 'Erinnerung von Hulul';

  @override
  String notifBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ein Dokument läuft in $n Tagen ab.',
      zero: 'Ein Dokument läuft heute ab.',
    );
    return '$_temp0';
  }

  @override
  String get homePapersWarn => 'Ein Dokument läuft bald ab. Antippen.';

  @override
  String get famAdd => 'Familienmitglied hinzufügen';

  @override
  String get famEdit => 'Familienmitglied ändern';

  @override
  String get famName => 'Name';

  @override
  String get famNameHint => 'Name wie im Pass';

  @override
  String get famRelation => 'Verwandtschaft';

  @override
  String get famBirth => 'Geburtsdatum';

  @override
  String famDeleteQ(String name) {
    return 'Akte von $name löschen?';
  }

  @override
  String get famDeleteNote => 'Angaben und alle Dokumente werden gelöscht.';

  @override
  String famAge(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Jahre',
      one: '1 Jahr',
    );
    return '$_temp0';
  }

  @override
  String get relSpouse => 'Ehepartner';

  @override
  String get relChild => 'Kind';

  @override
  String get relParent => 'Elternteil';

  @override
  String get relSibling => 'Geschwister';

  @override
  String get relOther => 'Sonstige';

  @override
  String get legalSection => 'Rechtliches';

  @override
  String get legalImpressum => 'Impressum';

  @override
  String get legalAgb => 'AGB';

  @override
  String get legalPrivacy => 'Datenschutz';

  @override
  String get legalWiderruf => 'Widerrufsrecht';

  @override
  String get legalArabic => 'Arabisch';

  @override
  String get legalGerman => 'Deutsch';

  @override
  String get legalNote =>
      'Die deutsche Fassung ist maßgeblich. Entwurf, anwaltliche Prüfung steht aus.';

  @override
  String legalVersion(String v) {
    return 'Fassung $v';
  }

  @override
  String get legalLoadError => 'Text konnte nicht geladen werden.';

  @override
  String get consentTitle => 'Meine Einwilligungen';

  @override
  String get consentSensitive => 'Sensible Daten';

  @override
  String get consentSensitiveText =>
      'Fotos von Dokumenten, Aufenthalts- und Gesundheitsdaten, Sprachnachrichten (Art. 9 DSGVO). Ohne Einwilligung keine Dokumentenmappe und keine Dateien.';

  @override
  String get consentOn => 'Erteilt';

  @override
  String get consentOff => 'Nicht erteilt';

  @override
  String consentGivenAt(String date, String version) {
    return 'Erteilt am $date, Fassung $version';
  }

  @override
  String get consentAgree => 'Ich stimme zu';

  @override
  String get consentWithdraw => 'Einwilligung widerrufen';

  @override
  String get consentWithdrawQ => 'Einwilligung wirklich widerrufen?';

  @override
  String get consentWithdrawText =>
      'Gelöscht werden: Dokumentenmappe, Familienakten, Meine Angaben, alle Fotos, Dateien und Sprachnachrichten, Überweisungsfotos. Textnachrichten und Anfragen bleiben.';

  @override
  String get consentWithdrawYes => 'Löschen und widerrufen';

  @override
  String get consentWithdrawn => 'Einwilligung widerrufen, Daten gelöscht.';

  @override
  String get consentAskTitle => 'Bevor du Dateien sendest';

  @override
  String get consentAskText =>
      'Fotos und Sprachnachrichten enthalten sensible Daten. Wir brauchen deine Einwilligung (Art. 9 DSGVO). Widerruf jederzeit unter Konto → Meine Einwilligungen.';

  @override
  String get consentReadPrivacy => 'Datenschutz lesen';

  @override
  String get exportTitle => 'Kopie meiner Dokumente – Hulul';

  @override
  String exportMade(String date) {
    return 'Erstellt am $date';
  }

  @override
  String get exportNotIncluded => 'Nicht enthaltene Dateien';

  @override
  String get exportButton => 'Kopie meiner Dokumente (PDF)';

  @override
  String get exportFirst => 'Erst Kopie laden';

  @override
  String get exportWorking => 'Einen Moment …';

  @override
  String get renewListTitle => 'Unterlagen für die Verlängerung';

  @override
  String get renewIntro =>
      'Diese Unterlagen verlangt die Ausländerbehörde meist. Hake ab, was du hast.';

  @override
  String get renewPassport => 'Gültiger Reisepass';

  @override
  String get renewPermit => 'Aktueller Aufenthaltstitel';

  @override
  String get renewPhoto => 'Biometrisches Passfoto';

  @override
  String get renewRegistration => 'Meldebescheinigung';

  @override
  String get renewRent => 'Mietvertrag';

  @override
  String get renewIncome => 'Einkommensnachweis';

  @override
  String get renewInsurance => 'Krankenversicherung';

  @override
  String get renewChildren => 'Für Kinder: Schule/Kita';

  @override
  String renewCount(String have, String all) {
    return '$have von $all vorhanden';
  }

  @override
  String get renewNote =>
      'Allgemeine Liste. Die Behörde kann je nach Fall mehr verlangen.';

  @override
  String get renewSend => 'Liste an Hulul senden';

  @override
  String get renewHaveTitle => 'Vorhanden:';

  @override
  String get renewMissingTitle => 'Fehlt noch:';

  @override
  String get helpTitle => 'Hilfe';

  @override
  String get helpTileSub => 'Notrufnummern und häufige Fragen';

  @override
  String get helpNumbersTitle => 'Notruf und Hilfe in Deutschland';

  @override
  String get helpNumbersSub =>
      'Kostenlos. Antippen zum Anrufen. Hulul ist kein Notdienst.';

  @override
  String get helpEmergency => 'Rettungsdienst und Feuerwehr';

  @override
  String get helpEmergencySub => 'Lebensgefahr, Unfall, Feuer';

  @override
  String get helpPolice => 'Polizei';

  @override
  String get helpPoliceSub => 'Straftat, Bedrohung';

  @override
  String get helpDoctor => 'Ärztlicher Bereitschaftsdienst';

  @override
  String get helpDoctorSub => 'Nicht lebensbedrohlich, Praxen geschlossen';

  @override
  String get helpPoison => 'Giftnotruf (GIZ Erfurt)';

  @override
  String get helpPoisonSub => 'Vergiftung bei Kindern und Erwachsenen';

  @override
  String get helpWomen => 'Hilfetelefon Gewalt gegen Frauen';

  @override
  String get helpWomenSub => '24 Stunden, anonym, mit Dolmetschern';

  @override
  String get helpCrisis => 'Telefonseelsorge';

  @override
  String get helpCrisisSub => 'Rund um die Uhr, anonym';

  @override
  String get helpChildren => 'Nummer gegen Kummer';

  @override
  String get helpChildrenSub => 'Für Kinder und Jugendliche';

  @override
  String helpCallFailed(String number) {
    return 'Anruf nicht möglich. Bitte $number wählen.';
  }

  @override
  String get faqTitle => 'Häufige Fragen';

  @override
  String get faqQ1 => 'Ist Hulul eine Behörde?';

  @override
  String get faqA1 => 'Nein, ein privates Büro in Leipzig.';

  @override
  String get faqQ2 => 'Rechtsberatung?';

  @override
  String get faqA2 =>
      'Nein. Bei Rechtsfragen helfen wir, einen Anwalt zu finden.';

  @override
  String get faqQ3 => 'Wo liegen meine Dokumente?';

  @override
  String get faqA3 =>
      'Auf deinem Gerät, mit deiner PIN gesperrt. Das Büro sieht nur die Dokumente und Nummern, die du selbst mit „An das Büro senden“ schickst, damit es Anträge für dich ausfüllen kann.';

  @override
  String get faqQ4 => 'Was kostet eine Beratung?';

  @override
  String get faqA4 => '15 Min. 15 €, 30 Min. 25 €.';

  @override
  String get faqQ5 => 'PIN vergessen?';

  @override
  String get faqA5 =>
      'Die PIN wird nicht gespeichert und kann nicht wiederhergestellt werden.';

  @override
  String get faqQ6 => 'Wo ist das Büro?';

  @override
  String get faqA6 => 'Eisenbahnstr. 106, 04315 Leipzig.';

  @override
  String get welcomeSkip => 'Überspringen';

  @override
  String get welcomeNext => 'Weiter';

  @override
  String get welcomeStart => 'Los geht’s';

  @override
  String get welcome1Title => 'Willkommen bei Hulul';

  @override
  String get welcome1Text =>
      'Ein Büro in Leipzig hilft dir bei Papieren und Terminen, auf Arabisch.';

  @override
  String get welcome2Title => 'Brief nicht verstanden?';

  @override
  String get welcome2Text =>
      'Scanne ihn und schick ihn uns, wir erklären und helfen bei der Antwort.';

  @override
  String get welcome3Title => 'Du brauchst einen Termin?';

  @override
  String get welcome3Text =>
      'Wir vereinbaren für dich Termine beim Arzt, Anwalt oder Amt.';

  @override
  String get welcome4Title => 'Deine Dokumente sicher';

  @override
  String get welcome4Text =>
      'Auf deinem Handy, mit PIN gesperrt, mit Erinnerung vor dem Ablauf.';

  @override
  String get authTitle => 'Mein Hulul-Konto';

  @override
  String authCodeSent(String email) {
    return 'Code an $email gesendet. Auch im Spam-Ordner nachsehen.';
  }

  @override
  String get authTerms =>
      'Ich stimme den AGB zu und habe den Datenschutz gelesen.';

  @override
  String get authTermsNeeded => 'Bitte zuerst den AGB zustimmen.';

  @override
  String get authBadEmail => 'E-Mail ungültig.';

  @override
  String get authBadCode => 'Der Code hat 6 Ziffern.';

  @override
  String get authWrongCode => 'Code falsch oder abgelaufen.';

  @override
  String get authTooMany => 'Zu viele Versuche, bitte warten.';

  @override
  String get authNetwork => 'Keine Verbindung.';

  @override
  String get authSendFailed =>
      'Nicht gesendet. Internet prüfen und nochmal versuchen.';

  @override
  String get payNow => 'Jetzt sicher bezahlen';

  @override
  String get payNotReady =>
      'Online-Zahlung kommt bald. Dein Termin ist gespeichert.';

  @override
  String get payFailed =>
      'Zahlungsseite gerade nicht erreichbar. Später unter „Meine Anfragen“ erneut versuchen.';

  @override
  String get accountDelete => 'Konto löschen';

  @override
  String get accountDeleteTitle => 'Konto endgültig löschen';

  @override
  String get accountDeleteText =>
      'Dein Konto und alles bei Hulul wird gelöscht: Daten, Anfragen mit Dateien, Nachrichten, Buchungen, Einwilligungen. Das geht nicht rückgängig. „Meine Papiere“ liegen nur auf dem Handy und gehen mit der App. Rechnungen, die das Gesetz verlangt, bleiben beim Zahlungsanbieter.';

  @override
  String get accountDeleteType => '„LÖSCHEN“ eingeben zum Bestätigen';

  @override
  String get accountDeleteWord => 'LÖSCHEN';

  @override
  String get accountDeleteYes => 'Endgültig löschen';

  @override
  String get accountDeleted => 'Dein Konto wurde gelöscht.';

  @override
  String get accountDeleteFailed =>
      'Löschen gerade nicht möglich. Internet prüfen oder uns schreiben.';

  @override
  String get chatInbox => 'Nachrichten der Kunden';

  @override
  String get chatInboxEmpty => 'Noch keine Nachrichten von Kunden.';

  @override
  String get chatUnknownClient => 'Kunde ohne Namen';

  @override
  String get chatMedia => 'Foto oder Sprache';

  @override
  String get chatToAnswer => 'Antwort fehlt';

  @override
  String get payOnline => 'Online (Karte oder PayPal)';

  @override
  String get payAtOffice => 'Im Büro am Termin';

  @override
  String get payRemoteOnly => 'Fernberatung nur online: Karte oder PayPal.';

  @override
  String get statusPayAtOffice => 'Zahlung im Büro';

  @override
  String get authGateTitle =>
      'Zum Weitermachen brauchst du ein Konto (kostenlos)';

  @override
  String get signupTitle => 'Wer bist du?';

  @override
  String get signupIntro =>
      'Name und Telefonnummer, damit wir wissen, wer schreibt, und dich erreichen. Der Rest ist freiwillig und geht später unter „Mein Konto“.';

  @override
  String get signupSave => 'Fertig, weiter';

  @override
  String get accountComplete => 'Daten ergänzen';

  @override
  String get accountCompleteSub => 'Name und Telefonnummer';

  @override
  String get profileSaveFailed =>
      'Nicht gespeichert. Prüfe das Internet und versuch es noch einmal.';

  @override
  String get authSendCode => 'Code senden';

  @override
  String get authCode => 'Code';

  @override
  String get authConfirm => 'Bestätigen';

  @override
  String get authDone => 'Angemeldet ✓';

  @override
  String get authSignIn => 'Anmelden oder Konto erstellen';

  @override
  String get authSignInSub => 'Damit deine Anfragen das Büro erreichen';

  @override
  String authSignedIn(String email) {
    return 'Angemeldet als $email';
  }

  @override
  String get authSignOut => 'Abmelden';

  @override
  String get exportOpenWallet =>
      'Bitte zuerst die Dokumente mit der PIN öffnen.';

  @override
  String get exitTitle => 'Möchtest du die App wirklich verlassen?';

  @override
  String get exitYes => 'Verlassen';

  @override
  String get exitNo => 'Nein, bleiben';

  @override
  String get agency_jobcenter => 'Jobcenter';

  @override
  String get agency_familienkasse => 'Familienkasse (Kindergeld)';

  @override
  String get agency_kinderzuschlag => 'Kinderzuschlag';

  @override
  String get agency_auslaenderbehoerde => 'Ausländerbehörde';

  @override
  String get agency_krankenkasse => 'Krankenkasse';

  @override
  String get agency_finanzamt => 'Finanzamt';

  @override
  String get agency_wohngeld => 'Wohngeld';

  @override
  String get agency_rentenversicherung => 'Rentenversicherung';

  @override
  String get agency_schuleKita => 'Schule / Kita';

  @override
  String get agency_sozialamt => 'Sozialamt';

  @override
  String get agency_other => 'Andere / weiß nicht';

  @override
  String get reqAgency => 'Von welcher Stelle?';

  @override
  String get threadHint => 'Schreib dem Büro zu diesem Anliegen…';

  @override
  String get threadTitle => 'Verlauf zu diesem Anliegen';

  @override
  String get threadEmpty =>
      'Die Antwort des Büros erscheint hier wie im Chat, mit Benachrichtigung.';

  @override
  String get officeName => 'Büro Hulul';

  @override
  String get officeMode => 'Zwischen Büro und Kunde wechseln';

  @override
  String get officeModeOn =>
      'Du bist als Büro Hulul angemeldet. Interne Notizen sieht der Kunde nicht.';

  @override
  String get asOffice => 'Antwort Büro';

  @override
  String get asNote => 'Interne Notiz';

  @override
  String get noteTag => 'Interne Notiz – für den Kunden unsichtbar';

  @override
  String get newReply => 'Neue Antwort';

  @override
  String caseFile(String agency) {
    return 'Akte $agency';
  }

  @override
  String get caseFileSub =>
      'Alle Anliegen, Antworten und erledigten Schritte bei dieser Stelle, nach Datum.';

  @override
  String caseRequests(int n) {
    return '$n Anliegen';
  }

  @override
  String get caseNotes => 'Arbeitsnotizen';

  @override
  String get caseNoNotes => 'Noch keine Notizen.';

  @override
  String get chatReply => 'Antworten';

  @override
  String get chatCopy => 'Kopieren';

  @override
  String get chatCopied => 'Text kopiert';

  @override
  String get chatDelete => 'Auf meinem Handy löschen';

  @override
  String get chatDeleteAsk => 'Diese Nachricht auf deinem Handy löschen?';

  @override
  String get chatYou => 'Du';

  @override
  String get chatPhoto => 'Foto';

  @override
  String get chatVoiceMsg => 'Sprachnachricht';

  @override
  String get chatFileMsg => 'Datei';

  @override
  String get chatSwipeTip =>
      'Wische eine Nachricht zur Seite zum Antworten, oder halte sie gedrückt zum Kopieren oder Löschen.';

  @override
  String get secIdentity => 'Ausweis und Aufenthalt';

  @override
  String get secHealth => 'Gesundheit';

  @override
  String get secFamily => 'Familie';

  @override
  String get secSchool => 'Schule und Zeugnisse';

  @override
  String get secOther => 'Weitere Unterlagen';

  @override
  String get boardTitle => 'Status deiner Unterlagen';

  @override
  String get stExpired => 'Abgelaufen';

  @override
  String get stSoon => 'Läuft bald ab';

  @override
  String get stOk => 'Gültig';

  @override
  String get stNone => 'Ohne Datum';

  @override
  String get showAll => 'Alle zeigen';

  @override
  String get filterEmpty => 'Keine Unterlagen in diesem Status.';

  @override
  String get missingTitle =>
      'Wichtige Unterlagen fehlen – zum Hinzufügen tippen:';

  @override
  String get inPlan => 'In deinem Abo enthalten';

  @override
  String get subTest => 'Test: Ich bin Abonnent';

  @override
  String get subTestOn =>
      'Die App behandelt dich jetzt als Abonnent (Sprachnachrichten, kostenlose Terminvermittlung). Nur Test, keine Zahlung.';

  @override
  String get subTestOff => 'Aus = so sieht es ohne Abo aus.';

  @override
  String get voiceLockedTitle => 'Sprachnachrichten nach der ersten Anfrage';

  @override
  String get voiceLockedText =>
      'Text, Fotos und Dateien gehen immer. Sprachnachrichten sind auch kostenlos, sie gehen nach deiner ersten Anfrage: Post, Beratung, Termin oder Dolmetscher.';

  @override
  String get voiceLockedBtn => 'Zu den Diensten';

  @override
  String get provTile => 'Als Dolmetscher oder Fachkraft registrieren';

  @override
  String get provTileSub =>
      'Dolmetscher, Ärzte, Anwälte, Steuer, Therapie… Prüfung durch das Büro';

  @override
  String get provTitle => 'Registrierung als Fachkraft';

  @override
  String get provIntro =>
      'Fülle deine Angaben aus und lade einen Nachweis hoch (Zeugnis oder Zulassung). Das Büro prüft ihn; erst danach wirst du in der App gezeigt. Kostenlos, keine Provision.';

  @override
  String get provKind => 'Was machst du?';

  @override
  String get provTranslator => 'Dolmetscher/Übersetzer';

  @override
  String get provDoctor => 'Arzt/Ärztin';

  @override
  String get provLawyer => 'Anwalt/Anwältin';

  @override
  String get provTax => 'Steuerberatung';

  @override
  String get provTherapist => 'Therapeut/in';

  @override
  String get provOther => 'Andere Fachkraft';

  @override
  String get provName => 'Vollständiger Name';

  @override
  String get provNameErr => 'Vor- und Nachname';

  @override
  String get provLangs => 'Deine Sprachen';

  @override
  String get provLangsErr =>
      'Mindestens eine Sprache (Dolmetscher: außer Deutsch)';

  @override
  String get provPlz => 'PLZ';

  @override
  String get provPlzErr => '5 Ziffern';

  @override
  String get provPhone => 'Telefon';

  @override
  String get provAbout => 'Über dich (optional)';

  @override
  String get provAboutHint => 'Erfahrung, Fachgebiet, Zeiten…';

  @override
  String get provProof => 'Nachweis';

  @override
  String get provProofHint =>
      'Übersetzer-Zeugnis, Approbation/Zulassung oder Abschluss. Nur das Büro sieht ihn.';

  @override
  String get provConsent =>
      'Ich bin einverstanden, dass das Büro meine Angaben prüft und Name, Sprachen und Gebiet nach Freigabe in der App gezeigt werden.';

  @override
  String get provSend => 'Registrierung senden';

  @override
  String get provPending => 'Wird geprüft';

  @override
  String get provPendingText =>
      'Wir prüfen deine Unterlagen und melden uns innerhalb von 2 Werktagen.';

  @override
  String get provApproved => 'Freigegeben';

  @override
  String get provApprovedText => 'Du wirst jetzt in der App gezeigt.';

  @override
  String get provRejected => 'Nicht freigegeben';

  @override
  String get provRejectedText =>
      'Schreib dem Büro, was fehlt, oder ziehe zurück und sende neu.';

  @override
  String get provApprove => 'Freigeben';

  @override
  String get provReject => 'Ablehnen';

  @override
  String get provWithdraw => 'Zurückziehen und Unterlagen löschen';

  @override
  String get langAr => 'Arabisch';

  @override
  String get langDe => 'Deutsch';

  @override
  String get langEn => 'Englisch';

  @override
  String get langKu => 'Kurdisch';

  @override
  String get langFa => 'Persisch';

  @override
  String get langTr => 'Türkisch';

  @override
  String get langFr => 'Französisch';

  @override
  String get langRu => 'Russisch';

  @override
  String get langUk => 'Ukrainisch';

  @override
  String get officeTitle => 'Verwaltung';

  @override
  String get officeTile => 'Verwaltung';

  @override
  String get officeTileSub =>
      'Anfragen und Nachrichten, die jetzt eine Antwort brauchen';

  @override
  String get kpiToAnswer => 'Zu beantworten';

  @override
  String get kpiLate => 'Verspätet';

  @override
  String get kpiUrgent => 'Dringend';

  @override
  String get kpiOpen => 'Offen';

  @override
  String get officeQueue => 'Zu beantworten';

  @override
  String get officeQueueSub =>
      'Reihenfolge: verspätet, dringend, nächste Frist.';

  @override
  String get officeQueueEmpty => 'Nichts offen.';

  @override
  String get lateTag => 'Antwortfrist überschritten';

  @override
  String get officeArrange => 'Terminsuche';

  @override
  String get officeBookings => 'Kommende Beratungen';

  @override
  String get officeProviders => 'Neue Fachkräfte';

  @override
  String get officeNothing => 'Nichts im Moment.';

  @override
  String get dirProviders => 'Dolmetscher & Fachkräfte';

  @override
  String get dirProvidersEmpty =>
      'Noch keine geprüften Fachkräfte. Das Büro fügt sie vor dem Start hinzu.';

  @override
  String get dirProvidersNote =>
      'Vom Büro geprüft. Absprache und Bezahlung direkt mit der Fachkraft.';

  @override
  String get call => 'Anrufen';

  @override
  String get bioTitle => 'Mit Fingerabdruck öffnen';

  @override
  String get bioSub =>
      'Schneller als die PIN. Die PIN bleibt gültig; nach PIN-Änderung neu einschalten.';

  @override
  String get bioOpen => 'Mit Fingerabdruck öffnen';

  @override
  String get bioReason => 'Deine Unterlagen öffnen';

  @override
  String get inboxTitle => 'Benachrichtigungen';

  @override
  String get inboxEmpty =>
      'Noch keine Benachrichtigungen.\nAntworten und Statusänderungen erscheinen hier.';

  @override
  String get inboxAnswer => 'Neue Antwort vom Büro';

  @override
  String get serviceInterpret => 'Dolmetscher anfragen';

  @override
  String get intTitle => 'Dolmetscher anfragen';

  @override
  String get intIntro =>
      'Sag uns, was du brauchst. Wir suchen eine geprüfte Fachkraft und schicken dir Name und Nummer. Den Preis vereinbarst du direkt.';

  @override
  String get intWhat => 'Was brauchst du?';

  @override
  String get intAppointment => 'Begleitung zu einem Termin';

  @override
  String get intPhone => 'Telefon-Dolmetschen';

  @override
  String get intDocument => 'Dokument übersetzen';

  @override
  String get intLang => 'Sprache (mit Deutsch)';

  @override
  String get intWhen => 'Wann?';

  @override
  String get intWhenErr => 'Datum und Uhrzeit wählen';

  @override
  String get intPastErr => 'Zeit liegt in der Vergangenheit';

  @override
  String get intUrgent => 'Dringend: unter 48 Stunden';

  @override
  String get intDuration => 'Wie lange etwa?';

  @override
  String get intMedical => 'Arzt- oder Kliniktermin';

  @override
  String get intMedicalSub =>
      'Wir sagen es dem Übersetzer, damit er sich vorbereitet. Notfall: 112.';

  @override
  String get intMedicalTag => 'Medizinisch';

  @override
  String get intPlace => 'Wo?';

  @override
  String get intPlaceHint => 'Praxis/Amt und Straße';

  @override
  String get intCertified => 'Beglaubigte Übersetzung';

  @override
  String get intCertifiedSub =>
      'Für Ämter und Gerichte; oft wird das Original benötigt.';

  @override
  String get intCertifiedTag => 'Beglaubigt';

  @override
  String get intPages => 'Dokument fotografieren (alle Seiten)';

  @override
  String get intNote => 'Noch etwas? (optional)';

  @override
  String get intNoteHint => 'Dolmetscherin, Dialekt, Gerichtstermin…';

  @override
  String get intMoneyNote =>
      'Hulul vermittelt nur, ohne Provision. Preis und Zahlung direkt mit der Fachkraft.';

  @override
  String get intSend => 'Anfrage senden';

  @override
  String get intSent => 'Anfrage erhalten, wir suchen jetzt.';

  @override
  String get intSearching => 'Wir suchen';

  @override
  String get intOffered => 'Gefunden';

  @override
  String get intConfirmed => 'Vereinbart';

  @override
  String get intNotFound => 'Nicht gefunden';

  @override
  String get intYourTranslator => 'Deine Fachkraft:';

  @override
  String get intConfirm => 'Passt, vereinbart';

  @override
  String get intFound => 'Gefunden';

  @override
  String get intNotFoundBtn => 'Nicht gefunden';

  @override
  String get intOfferTitle => 'Angaben der Fachkraft';

  @override
  String get intOfferNote => 'Hinweis für den Kunden';

  @override
  String get intOfferNoteHint => 'z. B. 40 €/Std., ruft heute an';

  @override
  String get intOfferSend => 'An Kunden senden';

  @override
  String get myInterpret => 'Dolmetscher-Anfragen';

  @override
  String get lettersTitle => 'Fertige Nachrichten auf Deutsch';

  @override
  String get lettersTile => 'Fertige Nachrichten auf Deutsch';

  @override
  String get lettersIntro =>
      'Vorlage wählen, ausfüllen, kopieren oder per E-Mail/WhatsApp senden.';

  @override
  String get lettersNote =>
      'Einfache Nachrichten, keine Rechtsberatung und kein Widerspruch. Bei Fristen oder Problemen: schick uns das Schreiben.';

  @override
  String get lettersPreview => 'Deine Nachricht';

  @override
  String get lettersSubject => 'Betreff';

  @override
  String get lettersFillFirst => 'Bitte Pflichtfelder ausfüllen.';

  @override
  String get lettersEmail => 'E-Mail';

  @override
  String get lgSchool => 'Schule und Kita';

  @override
  String get lgWork => 'Arbeit';

  @override
  String get lgAppointments => 'Termine';

  @override
  String get lgOffices => 'Ämter';

  @override
  String get lgHome => 'Wohnung';

  @override
  String get ltSchoolSick => 'Krankmeldung Schule/Kita';

  @override
  String get ltSchoolExcuse => 'Entschuldigung für Fehltage';

  @override
  String get ltWorkSick => 'Krankmeldung beim Arbeitgeber';

  @override
  String get ltCancel => 'Termin absagen';

  @override
  String get ltMove => 'Termin verschieben';

  @override
  String get ltRequest => 'Termin anfragen';

  @override
  String get ltDocs => 'Unterlagen nachreichen';

  @override
  String get ltStatus => 'Anfrage zum Bearbeitungsstand';

  @override
  String get ltRepair => 'Reparatur beim Vermieter melden';

  @override
  String get lmSchoolSick =>
      'Mitteilung, dass das Kind krank ist und nicht kommt.';

  @override
  String get lmSchoolExcuse =>
      'Bitte, die Fehltage zu entschuldigen, mit Grund.';

  @override
  String get lmWorkSick =>
      'Krankmeldung. Arbeitgeber am selben Tag vor Arbeitsbeginn informieren.';

  @override
  String get lmCancel =>
      'Absage des Termins, optional mit Bitte um neuen Termin.';

  @override
  String get lmMove => 'Bitte um Verschiebung mit Wunschzeiten.';

  @override
  String get lmRequest => 'Terminanfrage mit Anliegen.';

  @override
  String get lmDocs =>
      'Nachreichung der angeforderten Unterlagen. Anhänge nicht vergessen.';

  @override
  String get lmStatus => 'Höfliche Nachfrage zum Stand, kein Widerspruch.';

  @override
  String get lmRepair => 'Meldung eines Mangels mit Bitte um Reparatur.';

  @override
  String get lfYourName => 'Dein vollständiger Name';

  @override
  String get lfPlace => 'Wo?';

  @override
  String get lfAnrede => 'Anrede';

  @override
  String get lfAnredeHint => 'Ohne Namen: Sehr geehrte Damen und Herren.';

  @override
  String get lfLastName => 'Nachname';

  @override
  String get lfChild => 'Name des Kindes';

  @override
  String get lfClass => 'Klasse';

  @override
  String get lfFrom => 'Ab';

  @override
  String get lfTo => 'Bis';

  @override
  String get lfReason => 'Grund';

  @override
  String get lfEau => 'eAU durch die Arztpraxis';

  @override
  String get lfDate => 'Datum';

  @override
  String get lfTime => 'Uhrzeit';

  @override
  String get lfPickTime => 'Uhrzeit wählen';

  @override
  String get lfNumber => 'Aktenzeichen / Kundennummer';

  @override
  String get lfNewOne => 'Um neuen Termin bitten';

  @override
  String get lfFree => 'Passende Zeiten';

  @override
  String get lfTopic => 'Anliegen';

  @override
  String get lfDocs => 'Unterlagen (eine pro Zeile)';

  @override
  String get lfDocsHint => 'Kontoauszüge\nMietvertrag';

  @override
  String get lfWhat => 'Was wurde eingereicht?';

  @override
  String get lfAddress => 'Adresse der Wohnung';

  @override
  String get lfProblem => 'Problem';

  @override
  String get loSchool => 'Schule';

  @override
  String get loKita => 'Kita';

  @override
  String get loNone => 'Ohne Namen';

  @override
  String get loFrau => 'Frau';

  @override
  String get loHerr => 'Herr';

  @override
  String get loSick => 'Krankheit';

  @override
  String get loDoctor => 'Arzttermin';

  @override
  String get loFamily => 'Familiärer Anlass';

  @override
  String get optional => 'optional';

  @override
  String get intDelivered => 'Geliefert';

  @override
  String intForTranslator(String name) {
    return 'Deine Anfrage geht direkt an $name. Preis und Zahlung direkt.';
  }

  @override
  String get intPagesCount => 'Wie viele Seiten? (optional)';

  @override
  String intShareConsent(int days) {
    return 'Ich bin einverstanden, dass die geprüfte Fachkraft, die die Anfrage annimmt, die Unterlagen für Angebot und Übersetzung sieht. Löschung $days Tage nach Abschluss.';
  }

  @override
  String intShareConsentNamed(String name, int days) {
    return 'Ich bin einverstanden, dass $name die Unterlagen für Angebot und Übersetzung sieht. Löschung $days Tage nach Abschluss.';
  }

  @override
  String get intTakeTitle => 'Anfrage annehmen und Preis senden';

  @override
  String get intPrice => 'Preis';

  @override
  String get intPriceHint => 'z. B. 45 € für 2 Seiten inkl. MwSt.';

  @override
  String get intDue => 'Lieferdatum';

  @override
  String intPagesShown(int n) {
    return '$n Seite(n)';
  }

  @override
  String intWanted(String name) {
    return 'Gewünscht: $name';
  }

  @override
  String get intClientPapers => 'Unterlagen des Kunden';

  @override
  String get intFilesDeleted => 'Unterlagen wurden automatisch gelöscht.';

  @override
  String get intFilesPrivate =>
      'Nur für die vom Kunden freigegebene Fachkraft sichtbar, nicht für das Büro.';

  @override
  String get intPayDirect =>
      'Zahlung direkt an die Fachkraft, sie stellt die Rechnung. Hulul nimmt und zahlt kein Geld zwischen Kunde und Fachkraft.';

  @override
  String get intTake => 'Annehmen und Preis senden';

  @override
  String get intDeliverHint =>
      'Der Kunde hat zugestimmt. Übersetzung unten über die Büroklammer hochladen.';

  @override
  String intDeliveredNote(int days) {
    return 'Übersetzung speichern: alles wird nach $days Tagen gelöscht.';
  }

  @override
  String get intByClient => 'Kunde';

  @override
  String get intByTranslator => 'Fachkraft';

  @override
  String partnerViewNote(String name) {
    return 'Ansicht als Fachkraft: $name';
  }

  @override
  String get partnerInbox => 'Meine Anfragen als Fachkraft';

  @override
  String get partnerInboxSub =>
      'Hier kommen Anfragen in deinen Sprachen. Annehmen, Preis senden; Vereinbarung und Zahlung direkt mit dem Kunden.';

  @override
  String get partnerNew => 'Neue Anfragen';

  @override
  String get partnerMine => 'Meine Aufträge';

  @override
  String get partnerNotApproved => 'Erst nach Freigabe durch das Büro.';

  @override
  String get partnerTile => 'Meine Anfragen als Fachkraft';

  @override
  String get partnerTileSub => 'Neue und angenommene Anfragen';

  @override
  String get dirAskTranslator => 'Anfragen';

  @override
  String get provCity => 'Stadt';

  @override
  String get provSworn =>
      'Ich bin ermächtigt/beeidigt (beglaubigte Übersetzungen)';

  @override
  String get provSwornSub =>
      'Nachweis hochladen; wir prüfen den Eintrag im offiziellen Verzeichnis.';

  @override
  String get provFreeOffer =>
      'Gründungspartner: der erste Monat nach Freigabe ist kostenlos. Keine automatische Zahlung, danach nur nach Vereinbarung. Keine Provision.';

  @override
  String get intCode => 'Code eines Übersetzers?';

  @override
  String get intCodeUse => 'OK';

  @override
  String get intCodeUnknown => 'Kein Übersetzer mit diesem Code';

  @override
  String get foundingPartner => 'Gründungspartner';

  @override
  String freeUntil(String date) {
    return 'Kostenlos bis $date';
  }

  @override
  String get yourCode => 'Dein Code';

  @override
  String get inviteWhy =>
      'Schick die Nachricht deinen Kunden. Mit deinem Code kommt ihre Anfrage direkt zu dir.';

  @override
  String get inviteSend => 'Per WhatsApp senden';

  @override
  String inviteText(String name, String code) {
    return 'Hallo! Du kannst mich jetzt über die App „Hulul Deutschland“ für Übersetzungen und Termine anfragen. App aus Google Play oder App Store laden, „Dolmetscher anfragen“ öffnen und meinen Code eingeben: $code\n$name';
  }

  @override
  String fromCodeCount(int n) {
    return 'Anfragen mit deinem Namen/Code: $n';
  }

  @override
  String get share => 'Teilen';

  @override
  String get profileNotFound =>
      'Nicht gefunden. Vielleicht ist der Link alt oder noch nicht freigegeben.';

  @override
  String get profileChecked => 'Von Hulul geprüft';

  @override
  String get profileAsk => 'Übersetzung oder Termin anfragen';

  @override
  String get profileShare => 'Mit jemandem teilen';

  @override
  String profileShareText(String name, String kind, String link) {
    return 'Suchst du eine/n $kind? $name in der App „Hulul Deutschland“, geprüft:\n$link';
  }

  @override
  String get inviteShare => 'Link teilen';

  @override
  String get provLevel => 'Dein Deutschniveau';

  @override
  String get provLevelNote =>
      'Hilft Kunden bei der Wahl. Ein Nachweis kann mit hochgeladen werden.';

  @override
  String get levelNative => 'Muttersprache';

  @override
  String get levelDegree => 'Studium auf Deutsch';

  @override
  String levelTag(String level) {
    return 'Deutsch $level';
  }

  @override
  String get levelSchool => 'Schulabschluss in Deutschland';

  @override
  String get intCertifiedHint =>
      'Der Kunde wünscht eine beglaubigte Übersetzung. Falls du nicht beeidigt bist, sag es ihm im Angebot.';

  @override
  String get setYou => 'Du';

  @override
  String get setWork => 'Mit uns arbeiten';

  @override
  String get setHelp => 'Hilfe und Rechtliches';

  @override
  String get reqWhere =>
      'Jedes Anliegen steht hier, die Antwort kommt darin. Allgemeine Fragen: „Nachrichten“.';

  @override
  String get partMorning => 'Vormittag';

  @override
  String get partMidday => 'Mittag';

  @override
  String get partAfternoon => 'Nachmittag';

  @override
  String get partEvening => 'Abend';

  @override
  String get authTabSignIn => 'Ich habe ein Konto';

  @override
  String get authTabSignUp => 'Neues Konto';

  @override
  String get authIntroSignIn => 'Melde dich mit E-Mail und Passwort an.';

  @override
  String get authIntroSignUp =>
      'E-Mail eingeben und Passwort wählen. Wir schicken dir einen 6-stelligen Code, um die E-Mail zu bestätigen.';

  @override
  String get authPassword => 'Passwort';

  @override
  String get authPasswordNew => 'Neues Passwort (mind. 8 Zeichen)';

  @override
  String get authBadPassword => 'Das Passwort braucht mind. 8 Zeichen.';

  @override
  String get authWrongPassword => 'E-Mail oder Passwort falsch.';

  @override
  String get authNotConfirmed =>
      'Dein Konto ist noch nicht bestätigt. Wir haben dir einen neuen Code geschickt.';

  @override
  String get authWeakPassword =>
      'Das Passwort ist zu schwach. Bitte ein längeres wählen.';

  @override
  String get authSignInGo => 'Anmelden';

  @override
  String get authSignUpGo => 'Konto erstellen';

  @override
  String get authForgot => 'Passwort vergessen?';

  @override
  String get authForgotIntro =>
      'E-Mail eingeben, wir schicken dir einen Code für ein neues Passwort.';

  @override
  String get authResetGo => 'Neues Passwort speichern';

  @override
  String get authSignUpCodeHint =>
      'Hast du schon ein Konto, kommt kein Code: dann \"Ich habe ein Konto\".';

  @override
  String get authResend => 'Code erneut senden';

  @override
  String get authBack => 'Zurück';

  @override
  String get dialSearch =>
      'Land oder Vorwahl suchen (z. B. Deutschland oder 49)';

  @override
  String get walletLockedSave =>
      'Meine Papiere wurden gesperrt. Bitte öffnen und erneut versuchen.';

  @override
  String get wTabPapers => 'Meine Papiere';

  @override
  String get wTabNumbers => 'Meine Nummern';

  @override
  String get wSettings => 'Einstellungen';

  @override
  String get wdDriving => 'Führerschein';

  @override
  String get cardFill => 'Nummern eintragen oder ändern';

  @override
  String get provAddress => 'Büroadresse';

  @override
  String get provAddressHint => 'Falls vorhanden: Straße, Nr., Ort';

  @override
  String get mfaSetupTitle => 'Zwei-Schritt-Anmeldung für Mitarbeitende';

  @override
  String get mfaSetupIntro =>
      'Zum Schutz der Kundendaten braucht das Büro-Board einen zweiten Code. Lade eine kostenlose Authenticator-App (Google oder Microsoft Authenticator) und tippe auf „Aktivieren“.';

  @override
  String get mfaStart => 'Aktivieren';

  @override
  String get mfaTitle => 'Code aus der Authenticator-App';

  @override
  String get mfaIntro =>
      'Öffne die Authenticator-App und gib den Code bei „Hulul“ ein.';

  @override
  String get mfaStep1 => '1. Hulul zur Authenticator-App hinzufügen:';

  @override
  String get mfaOpenApp => 'In der Authenticator-App öffnen (gleiches Handy)';

  @override
  String get mfaOrKey =>
      'Oder QR-Code mit einem anderen Handy scannen bzw. diesen Schlüssel eingeben:';

  @override
  String get mfaStep2 => '2. Code aus der App eingeben:';

  @override
  String get mfaCode => 'Code (6 Ziffern)';

  @override
  String get mfaWrong =>
      'Code falsch oder abgelaufen. Warte auf den neuen Code und versuche es erneut.';

  @override
  String get cardFinanzamt => 'Finanzamt (falls bekannt)';

  @override
  String get cardBankName => 'Bank';

  @override
  String get cardBic => 'BIC (falls vorhanden)';

  @override
  String get cardJobcenter => 'Welches Jobcenter';

  @override
  String get cardFamilienkasse => 'Welche Familienkasse';

  @override
  String get cardWohngeldstelle => 'Wohngeldstelle (Stadt)';

  @override
  String get cardAbhName => 'Welche Ausländerbehörde (Stadt)';

  @override
  String get cgPersonal => 'Persönliche Angaben';

  @override
  String get cgHealth => 'Krankenversicherung';

  @override
  String get cgBank => 'Bankverbindung';

  @override
  String get cgTax => 'Steuer';

  @override
  String get cgPension => 'Rentenversicherung';

  @override
  String get cgJobcenter => 'Jobcenter';

  @override
  String get cgKindergeld => 'Kindergeld';

  @override
  String get cgWohngeld => 'Wohngeld';

  @override
  String get cgResidence => 'Ausländerbehörde';

  @override
  String get cardAddMore => 'Noch hinzufügen:';

  @override
  String get cardCopyGroup => 'Abschnitt kopieren';

  @override
  String cardNeedsName(String name) {
    return 'Bitte auch $name angeben, sonst weiß niemand, wohin die Nummer gehört.';
  }

  @override
  String cardMissingName(String names) {
    return 'Fehlt: $names. Tippen zum Ergänzen.';
  }

  @override
  String get accountPassword => 'Passwort ändern';

  @override
  String get accountPasswordTitle => 'Neues Passwort';

  @override
  String get accountPasswordAgain => 'Noch einmal eingeben';

  @override
  String get accountPasswordMismatch =>
      'Die beiden Passwörter sind nicht gleich.';

  @override
  String get accountPasswordShort => 'Mindestens 8 Zeichen.';

  @override
  String get accountPasswordDone => 'Passwort geändert ✓';

  @override
  String get accountPasswordFailed =>
      'Hat nicht geklappt. Bitte noch einmal oder ein anderes Passwort.';

  @override
  String get close => 'Schließen';

  @override
  String get wdAnmeldung => 'Meldebescheinigung';

  @override
  String get wdSocial => 'Sozialversicherungsausweis';

  @override
  String get wdWork => 'Arbeitsvertrag';

  @override
  String get wdRent => 'Mietvertrag';

  @override
  String get wdLanguage => 'Sprachzertifikat';

  @override
  String get wdDegree => 'Abschluss / Anerkennung';

  @override
  String get wdBescheid => 'Bescheid';

  @override
  String get wdVaccination => 'Impfpass';

  @override
  String get wdVollmacht => 'Vollmacht';

  @override
  String get secWork => 'Arbeit und Wohnen';

  @override
  String get wdTitle => 'Name des Dokuments';

  @override
  String get wdTitleHint => 'z. B. Stromvertrag';

  @override
  String get wdTitleNeeded => 'Bitte einen Namen eingeben.';

  @override
  String get walletPick => 'Was möchtest du eintragen?';

  @override
  String get walletPickSub =>
      'Wähle ein Dokument. Was eingetragen ist, verschwindet aus der Liste.';

  @override
  String get walletPickOther => 'Anderes Dokument, eigener Name';

  @override
  String get walletFilled => 'Eingetragen';

  @override
  String get walletNoneYet => 'Für diese Person ist noch nichts eingetragen.';

  @override
  String get famAddShort => 'Person hinzufügen';

  @override
  String get famEditShort => 'Bearbeiten';

  @override
  String get shareOffice => 'An das Büro senden';

  @override
  String get shareTitle => 'Was soll an das Hulul-Büro gehen?';

  @override
  String get shareNote =>
      'Wird nur an das Büro Hulul gesendet, damit wir Anträge schneller ausfüllen können. Niemand sonst sieht sie.';

  @override
  String get shareNumbers => 'Wichtige Nummern';

  @override
  String get sharePhotos => 'mit Fotos';

  @override
  String get shareSend => 'Senden';

  @override
  String get shareSent =>
      'An das Büro gesendet ✓ Sie finden sie bei Ihren Anfragen.';

  @override
  String get shareNothing => 'Bitte mindestens eins wählen.';

  @override
  String get shareFailed => 'Nicht gesendet. Bitte noch einmal.';

  @override
  String get shareNeedsAccount => 'Bitte zuerst anmelden.';

  @override
  String shareHead(Object name) {
    return 'Angaben von $name für das Büro';
  }

  @override
  String get reqOpen => 'Beim Büro eingegangen';

  @override
  String get reqDoneShort => 'Erledigt ✓';

  @override
  String get reqMarkDone => 'Als erledigt markieren ✓';

  @override
  String get reqReopen => 'Wieder öffnen';

  @override
  String get reqDoneLine => 'Anfrage erledigt ✓';

  @override
  String get reqReopenLine => 'Anfrage wieder offen';

  @override
  String get offerTitle => 'Preisangebot vom Büro Hulul';

  @override
  String get offerStartNote => 'Nach Zusage und Zahlung beginnen wir.';

  @override
  String get offerPayOnline => 'Bezahlen und sofort beginnen';

  @override
  String get offerPayOffice => 'Im Büro bezahlen';

  @override
  String get offerNo => 'Nein, danke';

  @override
  String get answerOnline => 'Zugesagt – Zahlung online';

  @override
  String get answerNo => 'Abgelehnt';

  @override
  String get offerPaid => 'Bezahlt ✓ Wir beginnen.';

  @override
  String get offerPayNow => 'Jetzt bezahlen';

  @override
  String get offerAtOffice => 'Du zahlst im Büro, wenn du kommst.';

  @override
  String get offerWaiting => 'Noch keine Antwort.';

  @override
  String get offerSend => 'Preis senden';

  @override
  String get offerAmount => 'Preis in Euro';

  @override
  String get offerWhat => 'Was ist enthalten?';

  @override
  String get offerWhatHint => 'z. B. Kindergeldantrag ausfüllen und senden';

  @override
  String get offerAmountBad => 'Bitte einen gültigen Preis, z. B. 40';

  @override
  String get offerSent => 'Preis gesendet ✓';

  @override
  String get vmTitle => 'Vollmacht für das Büro';

  @override
  String get vmIntro =>
      'Eine Vollmacht für alles: Das Büro Hulul darf in deinem Namen mit Behörden und Stellen in ganz Deutschland Kontakt aufnehmen, um Fragen zu stellen, Auskünfte und Daten über dich einzuholen (z. B. Verfahrensstand, Akteneinsicht), Unterlagen zu senden und zu empfangen und Termine zu vereinbaren. Das ist keine rechtliche Vertretung: kein Widerspruch, keine Klage, kein Gericht. Bescheide und Geld gehen weiter an dich; jederzeit widerrufbar.';

  @override
  String get vmName => 'Vollständiger Name';

  @override
  String get vmAddress => 'Vollständige Adresse';

  @override
  String get vmScope => 'Wofür gilt sie?';

  @override
  String get vmPlace => 'Ort der Unterschrift';

  @override
  String get vmSign => 'Hier mit dem Finger unterschreiben';

  @override
  String get vmSignAgain => 'Neu unterschreiben';

  @override
  String get vmNote =>
      'Wird als PDF in Ihrer Anfrage an das Büro Hulul gesendet. Eine Vollmacht gilt für alle Leistungen.';

  @override
  String get vmSend => 'Unterschreiben und senden';

  @override
  String get vmPreview => 'Vorschau';

  @override
  String get vmFillFirst =>
      'Bitte zuerst Name, Geburtsdatum und vollständige Adresse ausfüllen.';

  @override
  String get vmSignFirst => 'Bitte zuerst unterschreiben.';

  @override
  String get vmSent => 'Vollmacht an das Büro gesendet ✓';

  @override
  String get vmChatText => 'Hier ist meine unterschriebene Vollmacht.';

  @override
  String get vmTile => 'Vollmacht';

  @override
  String get soon => 'Bald';

  @override
  String get payAtOfficeOnly => 'Du zahlst am Termin im Büro.';

  @override
  String get payNoteOffice =>
      'Der Termin ist gespeichert, bezahlt wird im Büro. Wenn du nicht kommen kannst, sag uns bitte früh Bescheid.';

  @override
  String get bookOnly => 'Buchen';

  @override
  String get offerAccept => 'Einverstanden, ich komme ins Büro';

  @override
  String get answerYes => 'Zugesagt ✓ Zahlung im Büro';

  @override
  String get provTerms =>
      'Ich habe die Partnerbedingungen gelesen und stimme ihnen zu.';

  @override
  String get provTermsRead => 'Partnerbedingungen lesen';

  @override
  String get provTermsTitle => 'Partnerbedingungen';

  @override
  String get provTermsShort =>
      'In Kürze:\n• Hulul vermittelt nur. Vertrag, Preis und Rechnung zwischen dir und dem Kunden.\n• Kein Geld des Kunden läuft über Hulul.\n• Beglaubigte Übersetzungen nur als ermächtigte Übersetzer.\n• Kundendaten nur für den Auftrag, spätestens nach 30 Tagen löschen.\n• Du haftest für deine Arbeit.\n• Änderungen kündigen wir 15 Tage vorher an.\nDer verbindliche Text steht unten.';

  @override
  String get inboxClear => 'Alle löschen';

  @override
  String get inboxClearQ =>
      'Alle Benachrichtigungen löschen? Die Anfragen bleiben.';

  @override
  String get lgContracts => 'Verträge und Abos';

  @override
  String get ltKuendigung => 'Vertrag kündigen';

  @override
  String get ltWiderruf => 'Vertrag widerrufen (14 Tage)';

  @override
  String get ltAddress => 'Neue Adresse mitteilen';

  @override
  String get ltDeadline => 'Fristverlängerung erbitten';

  @override
  String get ltCertificate => 'Bescheinigung anfordern';

  @override
  String get lmKuendigung =>
      'Bedeutung: „Ich kündige meinen Vertrag zum nächstmöglichen Zeitpunkt und bitte um schriftliche Bestätigung.“ Ein Grund ist nicht nötig. Firmen müssen online einen Kündigungsbutton haben; per E-Mail oder Post geht es auch. Heben Sie einen Nachweis auf.';

  @override
  String get lmWiderruf =>
      'Bedeutung: „Ich widerrufe den Vertrag vom …“ Gilt meist 14 Tage bei Verträgen online, am Telefon oder an der Haustür, nicht im Laden. Prüfen Sie die Frist im Vertrag und senden Sie schnell.';

  @override
  String get lmAddress =>
      'Bedeutung: „Ab … wohne ich unter der neuen Anschrift …, bitte ändern Sie sie.“ Für Jobcenter, Familienkasse, Versicherung, Bank, Strom … Die Anmeldung beim Bürgeramt (2 Wochen) ersetzt sie nicht.';

  @override
  String get lmDeadline =>
      'Bedeutung: „Sie haben Unterlagen bis … angefordert; das schaffe ich nicht, bitte verlängern Sie die Frist.“ Vor Fristende senden. Das ist eine Bitte, kein Widerspruch. Bei einem Bescheid oder einer Ablehnung schicken Sie ihn uns.';

  @override
  String get lmCertificate =>
      'Bedeutung: „Bitte stellen Sie mir eine … aus, ich brauche sie für …“ z. B. Mietbescheinigung (Vermieter), Arbeitsbescheinigung (Arbeitgeber), Schulbescheinigung (Schule).';

  @override
  String get lfContract => 'Was kündigst du?';

  @override
  String get lfContractWhat => 'Welcher Vertrag? (Firma oder Sache)';

  @override
  String get lfMyAddress => 'Deine Anschrift (Straße, PLZ, Ort)';

  @override
  String get lfAddressHint => 'Musterstraße 1, 04109 Leipzig';

  @override
  String get lfWhen => 'Wann soll er enden?';

  @override
  String get lfEndDate => 'Gewünschtes Enddatum';

  @override
  String get lfKeepNumber => 'Rufnummer zum neuen Anbieter mitnehmen';

  @override
  String get lfMeter => 'Zählernummer / Zählerstand (bei Umzug)';

  @override
  String get lfIban => 'IBAN des neuen Kontos (für das Restguthaben)';

  @override
  String get lfSepa => 'Lastschrift zum Vertragsende widerrufen';

  @override
  String get lfNewAddress => 'Neue Anschrift';

  @override
  String get lfOldAddress => 'Bisherige Anschrift';

  @override
  String get lfDeadline => 'Frist im Schreiben (bis wann)';

  @override
  String get lfUntil => 'Verlängerung bis';

  @override
  String get lfWhy => 'Grund (z. B. ich auf einen Termin warte)';

  @override
  String get lfCertWhat => 'Welche Bescheinigung?';

  @override
  String get lfCertHint => 'Mietbescheinigung';

  @override
  String get lfPurpose => 'Wofür? (z. B. das Jobcenter)';

  @override
  String get loPhone => 'Handy';

  @override
  String get loInternet => 'Internet / Festnetz';

  @override
  String get loEnergy => 'Strom oder Gas';

  @override
  String get loGym => 'Fitnessstudio';

  @override
  String get loInsurance => 'Versicherung';

  @override
  String get loSubscription => 'Abo (Zeitung, Streaming …)';

  @override
  String get loFlat => 'Wohnung (Mietvertrag)';

  @override
  String get loJob => 'Arbeitsstelle';

  @override
  String get loBank => 'Bankkonto';

  @override
  String get loClub => 'Verein';

  @override
  String get loOtherContract => 'Anderes';

  @override
  String get loWhenNext => 'Nächstmöglicher Zeitpunkt';

  @override
  String get loWhenDate => 'Bestimmtes Datum';

  @override
  String get lwPaperFlat =>
      'Achtung: Die Kündigung der Wohnung braucht Papier und die eigenhändige Unterschrift aller Mieter. E-Mail oder WhatsApp reichen nicht. PDF drucken, unterschreiben, per Einschreiben senden oder gegen Empfangsbestätigung abgeben.';

  @override
  String get lwPaperJob =>
      'Achtung: Die Kündigung der Arbeitsstelle braucht Papier und deine eigenhändige Unterschrift. E-Mail oder WhatsApp reichen nicht. Und melde dich schnell bei der Agentur für Arbeit arbeitsuchend.';

  @override
  String get lettersPdf => 'PDF zum Drucken';

  @override
  String get rateAsk => 'Wie war unser Service?';

  @override
  String get rateThanks => 'Danke für deine Bewertung 🙏';

  @override
  String get rateGotUp => 'Kunde zufrieden 👍';

  @override
  String get rateGotDown => 'Kunde unzufrieden 👎 – bitte melden';

  @override
  String get inboxAll => 'Meine Nachrichten';

  @override
  String get inboxOfficeSub => 'Frag uns alles, wir antworten hier';

  @override
  String get inboxRequests => 'Chats zu deinen Anfragen';

  @override
  String get inboxNewAnswer => 'Neue Antwort';

  @override
  String get vmScopeAll =>
      'Alle Behörden und Verwaltungsangelegenheiten, in ganz Deutschland';

  @override
  String get vmScopeAllText =>
      'z. B. Jobcenter, Familienkasse, Ausländerbehörde, Bürgeramt, Sozialamt, Wohngeld, Krankenkasse, Rentenversicherung, Finanzamt, Schule, Vermieter, Strom- und Telefonanbieter – auch in anderen Städten.';

  @override
  String get bkTitle => 'Sicherungskopie deiner Dokumente';

  @override
  String get bkNote =>
      'Neues oder verlorenes Handy = Dokumente weg. Speichere eine mit Passwort gesperrte Kopie bei dir: in Google Drive oder per WhatsApp an dich selbst. Hulul sieht sie nicht.';

  @override
  String get bkSave => 'Kopie speichern';

  @override
  String get bkRestore => 'Kopie zurückholen';

  @override
  String get bkPw => 'Passwort der Kopie';

  @override
  String get bkPwWarn =>
      'Merke dir das Passwort gut. Ohne es kann niemand die Kopie öffnen, auch Hulul nicht.';

  @override
  String get bkWorking => 'Einen Moment ...';

  @override
  String get bkFailed => 'Hat nicht geklappt. Bitte noch einmal.';

  @override
  String get bkWrongPassword => 'Falsches Passwort.';

  @override
  String get bkNotBackup => 'Diese Datei ist keine Hulul-Kopie.';

  @override
  String bkRestored(Object n) {
    return '$n Dokumente zurückgeholt ✓';
  }

  @override
  String get trTitle => 'Dolmetscher finden';

  @override
  String get trIntro =>
      'Wähle einen passenden Dolmetscher und melde dich direkt bei ihm. Termin und Preis vereinbart ihr direkt miteinander.';

  @override
  String get trSearch => 'Suche nach Stadt oder Postleitzahl';

  @override
  String get trSearchHint => 'z. B. Leipzig oder 04315';

  @override
  String get trNone =>
      'Noch keine Dolmetscher eingetragen. Das Büro Hulul fügt bald welche hinzu.';

  @override
  String get trNoMatch =>
      'Kein Dolmetscher für diese Stadt oder PLZ. Versuch eine Stadt in der Nähe oder lass das Büro suchen.';

  @override
  String get trAskOffice => 'Keinen gefunden? Das Büro Hulul sucht für dich';

  @override
  String get winNoon => 'Mittags';

  @override
  String get arrDoc =>
      'Gibt es ein Schreiben dazu? (Post von Polizei, Gericht oder Behörde)';

  @override
  String get docNote =>
      'Wenn du ein Schreiben hast, fotografiere oder lade es hoch, damit die Fachperson gleich Bescheid weiß.';

  @override
  String get docUpload => 'Schreiben fotografieren oder hochladen';

  @override
  String get docFileMissing =>
      'Bitte das Schreiben fotografieren oder hochladen oder „Schicke ich später“ wählen.';

  @override
  String get arrVollmachtHint =>
      'Wir buchen mit deinen gespeicherten Daten. Mit einer Vollmacht für das Büro müssen wir nicht jede Nummer neu erfragen.';

  @override
  String get arrVollmachtBtn => 'Vollmacht';

  @override
  String get trChecked => 'Bei Hulul geprüft ✓';

  @override
  String get trUnchecked => 'Nicht geprüft';

  @override
  String get trOpenTitle => 'Weitere Übersetzungsbüros';

  @override
  String get trOpenSub =>
      'Aus offenen Kartendaten in Leipzig, vom Büro Hulul nicht geprüft. Bei Google gibt es mehr.';

  @override
  String get trGoogle => 'Bei Google nach Arabisch-Übersetzern suchen';

  @override
  String get trOpenGoogle => 'In Google öffnen';

  @override
  String get trWebsite => 'Website';

  @override
  String get cardPlz => 'Postleitzahl';

  @override
  String get cardCity => 'Ort';

  @override
  String get cardNationality => 'Staatsangehörigkeit';

  @override
  String get cardBirthPlace => 'Geburtsort';

  @override
  String get cardEmployer => 'Arbeitgeber';

  @override
  String get cardNetIncome => 'Nettoeinkommen monatlich (€)';

  @override
  String get cardWorkSince => 'Beschäftigt seit';

  @override
  String get cardLandlord => 'Vermieter';

  @override
  String get cardRent => 'Warmmiete monatlich (€)';

  @override
  String get cardFlatSize => 'Wohnfläche (m²)';

  @override
  String get cgWork => 'Arbeit';

  @override
  String get cgHousing => 'Wohnung';

  @override
  String get wnPassport => 'Reisepassnummer';

  @override
  String get wnResidence => 'Nummer des Aufenthaltstitels';

  @override
  String get wnIdCard => 'Ausweisnummer';

  @override
  String get wnHealth => 'Krankenversichertennummer';

  @override
  String get wnDriving => 'Führerscheinnummer';

  @override
  String get wnSocial => 'Rentenversicherungsnummer';

  @override
  String get wnCertificate => 'Urkundennummer (falls vorhanden)';

  @override
  String get wnLevel => 'Niveau';

  @override
  String get wnFile => 'Aktenzeichen';

  @override
  String get wnOther => 'Nummer (falls vorhanden)';

  @override
  String get weValid => 'Gültig bis';

  @override
  String get weContractEnd => 'Befristet bis (falls befristet)';

  @override
  String get weValidOptional => 'Gültig bis (falls angegeben)';

  @override
  String get trOfficeKind => 'Übersetzungsbüro';

  @override
  String get vmBirth => 'Geburtsdatum';

  @override
  String get vmNameErr => 'Bitte Vor- und Nachname';

  @override
  String planIncOffice(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Beratungen im Büro pro Person und Monat, nach freien Terminen',
      one: 'Eine Beratung im Büro pro Person und Monat, nach freien Terminen',
    );
    return '$_temp0';
  }

  @override
  String get planRuleNew =>
      'Enthalten ist Post, die nach dem Start ankommt. Ältere Post bearbeiten wir zum normalen Preis.';

  @override
  String planRuleFair(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Bis zu $n neue Angelegenheiten pro Person und Monat. Bei mehr vereinbaren wir vorher einen reduzierten Preis.',
    );
    return '$_temp0';
  }

  @override
  String get planRuleConsult =>
      'Nicht genutzte Beratungen verfallen am Monatsende.';

  @override
  String get homeAdminBar => 'Du bist Büro-Admin: Verwaltung öffnen';

  @override
  String homeHelloName(String name) {
    return 'Hallo $name 👋';
  }

  @override
  String get homeSearchHint => 'Arzt, Anwalt oder Dolmetscher suchen…';

  @override
  String get cardArrangeSub => 'Arzt, Anwalt oder andere';

  @override
  String get cardInterpretSub => 'Dolmetscher in Leipzig';

  @override
  String get catDriving => 'Fahrschulen';

  @override
  String get catLanguage => 'Deutsch-Sprachschulen';

  @override
  String get offerNoRefund =>
      'Mit der Zahlung verlangst du, dass wir sofort beginnen. Widerrufst du innerhalb von 14 Tagen, zahlst du nur den Wert der schon erbrachten Leistungen. Dein Widerrufsrecht endet, sobald die Leistung vollständig erbracht ist.';

  @override
  String offerStarted(String when) {
    return '✓ Wir haben mit deinem Auftrag begonnen: $when';
  }

  @override
  String get homeAsk => 'Was brauchst du heute?';

  @override
  String get homeHeroTitle => 'Post bekommen und nicht verstanden?';

  @override
  String get homeHeroSub =>
      'Brief fotografieren oder Anliegen erzählen, wir kümmern uns.';

  @override
  String get homeHeroScan => 'Brief fotografieren';

  @override
  String get homeHeroFile => 'Datei hochladen';

  @override
  String get homeConsultTitle => 'Beratung mit dem Büro Hulul';

  @override
  String get homeToday => 'heute';

  @override
  String get homeTomorrow => 'morgen';

  @override
  String get homeBook => 'Beratung buchen';

  @override
  String get homeMore => 'Weitere Services';

  @override
  String get homeLettersSub => 'Kündigung, Adresse, Frist';

  @override
  String get homeHelpShort => 'Notrufnummern';

  @override
  String get homeHelpShortSub => 'Notarzt, Polizei, Nachtarzt';

  @override
  String get homePlanPill => 'Abo';

  @override
  String get homePlanPillSub => 'Alle Briefe inklusive';

  @override
  String get reqStartTitle => 'Noch keine Anfrage';

  @override
  String get reqStartSub => 'Wähl hier aus, wir legen sofort los:';

  @override
  String get setGuest => 'Willkommen';

  @override
  String get setGuestSub => 'Melde dich an, um Anfragen zu senden';

  @override
  String get setSubActive => 'Abo aktiv ✓';

  @override
  String get setSubNone => 'Kein Abo';

  @override
  String get profileNumbersHint =>
      'Krankenversicherung, Rentenversicherung, Steuer-ID, IBAN usw.: unter „Meine Papiere“ → „Wichtige Nummern“.';

  @override
  String get profileNumbersGo => 'Wichtige Nummern öffnen';

  @override
  String get homeConsultLabel => 'Nächster freier Termin:';

  @override
  String get homeAtHour => 'um';

  @override
  String get vmAskTitle => 'Einmal die Vollmacht unterschreiben';

  @override
  String get vmAskBody =>
      'Dann können wir mit den Ämtern sprechen und deine Anfrage verfolgen. Dauert eine Minute, jederzeit widerrufbar.';

  @override
  String get vmAskYes => 'Jetzt unterschreiben';

  @override
  String get vmAskLater => 'Später';

  @override
  String get vmHomeSub => 'Einmal unterschreiben, wir kümmern uns';

  @override
  String get vmHomeSigned => 'Unterschrieben ✓';

  @override
  String get chatHoldHint =>
      'Halte gedrückt zum Aufnehmen, lass los zum Senden';

  @override
  String get chatSlideCancel => 'Zum Abbrechen wischen';

  @override
  String get chatSend => 'Senden';

  @override
  String get chatTyping => 'schreibt …';

  @override
  String get chatTickSent => 'Gesendet';

  @override
  String get chatTickDelivered => 'Zugestellt';

  @override
  String get chatTickRead => 'Gelesen';

  @override
  String get officeSeeAsClient => 'Als Kunde ansehen';

  @override
  String get officeModeSwitchOn => 'Büro-Ansicht ist an';

  @override
  String get officeModeSwitchOff => 'Du siehst die App jetzt wie ein Kunde';

  @override
  String get officeModeSwitchOnSub =>
      'Du siehst alle Kunden und antwortest als Büro Hulul. Schalte es aus, um die App wie ein Kunde zu sehen.';

  @override
  String get officeModeSwitchOffSub =>
      'Schalte es ein, um wieder als Büro zu antworten.';

  @override
  String get notFoundText =>
      'Diese Seite gibt es nicht, vielleicht ist der Link alt.';

  @override
  String get notFoundHome => 'Zur Startseite';

  @override
  String get offerStartNoteOffice =>
      'Sobald du zusagst, beginnen wir sofort; du zahlst im Büro.';

  @override
  String get callOffice => 'Büro Hulul';

  @override
  String get callClient => 'Kunde';

  @override
  String get callButton => 'Sprachanruf';

  @override
  String get callPreparing => 'Anruf wird vorbereitet …';

  @override
  String get callRinging => 'Klingelt …';

  @override
  String get callIncomingSub => 'Sprachanruf in der App';

  @override
  String get callConnecting => 'Verbinde …';

  @override
  String get callAccept => 'Annehmen';

  @override
  String get callDecline => 'Ablehnen';

  @override
  String get callHangUp => 'Auflegen';

  @override
  String get callMute => 'Stumm';

  @override
  String get callSpeaker => 'Lautsprecher';

  @override
  String get callBack => 'Zurück';

  @override
  String get callPrivate => 'Verschlüsselt und direkt, ohne Aufnahme.';

  @override
  String get callEnded => 'Anruf beendet';

  @override
  String get callDeclinedOffice => 'Der Kunde hat abgelehnt';

  @override
  String get callMissedOffice => 'Keine Antwort';

  @override
  String get callMissedClient =>
      'Anruf verpasst. Wir rufen zurück, oder schreiben Sie uns im Termin.';

  @override
  String get callFailed =>
      'Verbindung fehlgeschlagen. Bitte erneut versuchen oder im Termin schreiben.';

  @override
  String get callBusy => 'Der Kunde ist gerade in einem Anruf';

  @override
  String get callNotAllowed => 'Dieses Konto kann nicht angerufen werden';

  @override
  String get callMicDenied =>
      'Bitte erlaube der App das Mikrofon in den Einstellungen';

  @override
  String get callChat => 'Termin-Nachrichten';

  @override
  String get callDataSaver => 'Daten sparen';

  @override
  String get callDataSaverOn => 'Datensparmodus an';

  @override
  String get callRateAsk => 'Wie war der Anruf?';

  @override
  String get callRateGood => 'Gut';

  @override
  String get callRateBad => 'Nicht gut';

  @override
  String get callRateThanks => 'Danke für deine Bewertung ✓';

  @override
  String get callDeclinedByOffice =>
      'Das Büro ist gerade beschäftigt, versuch es gleich noch einmal';

  @override
  String get callNotTime =>
      'Anrufen kannst du zur Zeit deiner gebuchten Telefonberatung';

  @override
  String get callMissedYou => 'Anruf verpasst';

  @override
  String get callBarTalking => 'Anruf läuft · zurück';

  @override
  String get callBarRinging => 'Anruf · zurück';

  @override
  String get callOfficeNow => 'Büro anrufen';

  @override
  String get callLogTalked => 'Sprachanruf';

  @override
  String get callLogMissed => 'Verpasster Anruf';

  @override
  String get callLogDeclined => 'Abgelehnter Anruf';

  @override
  String get callLogFailed => 'Verbindung fehlgeschlagen';

  @override
  String get callBack2 => 'Zurückrufen';

  @override
  String get callTestButton => 'Ton testen';

  @override
  String get callTestTitle => 'Mikrofon und Internet vor dem Anruf testen';

  @override
  String get callTestHint =>
      'Tippe und sag einen kurzen Satz, danach hörst du dich selbst.';

  @override
  String get callTestStart => 'Test starten';

  @override
  String get callTestAgain => 'Noch einmal';

  @override
  String get callTestSpeak => 'Sprich jetzt …';

  @override
  String get callTestListen => 'Hör dir zu …';

  @override
  String get callTestDone => 'Hast du dich klar gehört?';

  @override
  String get callTestDoneSub =>
      'Wenn ja, ist alles bereit. Wenn nicht, halte das Handy näher oder geh an einen ruhigeren Ort.';

  @override
  String get callTestNetChecking => 'Internet wird geprüft …';

  @override
  String get callTestNetGood => 'Internet: sehr gut für den Anruf ✓';

  @override
  String get callTestNetOk => 'Internet: gut für den Anruf ✓';

  @override
  String get callTestNetWeak =>
      'Internet schwach. Versuch WLAN oder schalte im Anruf «Daten sparen» ein.';

  @override
  String get callTestNetNone => 'Gerade keine Internetverbindung';

  @override
  String get callReminderTitle => 'Deine Telefonberatung beginnt in 10 Minuten';

  @override
  String get callReminderBody =>
      'Such dir einen ruhigen Ort. Wir rufen dich an, oder du rufst über die App an.';

  @override
  String get callReminderOffice => 'Telefonberatung in 10 Minuten';

  @override
  String get payCallLater =>
      'Der Termin ist sofort bestätigt, wenn die Zeit frei ist. Zur Zeit rufst du das Büro in der App an. Online-Zahlung kommt bald; bis dahin sagt dir das Büro, wie du zahlst.';

  @override
  String get adminAppName => 'Hulul – Verwaltung';

  @override
  String get wrongAppOfficeTitle => 'Das ist ein Büro-Konto';

  @override
  String get wrongAppOfficeBody =>
      'Büro-Konten arbeiten nur in der App „Hulul – Verwaltung“. Diese App ist für Kundinnen und Kunden, hier kommen keine Büro-Benachrichtigungen oder Anrufe an.';

  @override
  String get wrongAppClientTitle => 'Diese App ist nur für das Büro Hulul';

  @override
  String get wrongAppClientBody =>
      'Als Kundin oder Kunde nutze bitte die App „Hulul Deutschland“ mit demselben Konto.';

  @override
  String get officeBookingConfirm => 'Termin bestätigen';

  @override
  String get officeBookingCancel => 'Termin absagen';

  @override
  String get officeBookingCancelAsk => 'Diesen Termin wirklich absagen?';

  @override
  String get officeOpenClientChat => 'Chat mit Kunde';

  @override
  String get accountEmail => 'E-Mail ändern';

  @override
  String get accountEmailNew => 'Neue E-Mail';

  @override
  String get accountEmailSave => 'Speichern';

  @override
  String get accountEmailSent =>
      'Wir haben dir einen Bestätigungslink an die neue E-Mail geschickt.';

  @override
  String get accountEmailFailed =>
      'E-Mail konnte nicht geändert werden. Bitte erneut versuchen.';

  @override
  String get officeDashTitle => 'Verwaltung';

  @override
  String get officeDashWaiting => 'Warten auf Antwort';

  @override
  String get officeDashNewReq => 'Neue Anfragen';

  @override
  String get officeDashToday => 'Termine heute';

  @override
  String get officeDashUnpaid => 'Offen: Bestätigung/Zahlung';

  @override
  String get officeClients => 'Kundenakten';

  @override
  String get officeClientsSub => 'Pro Kunde: Chat, Anfragen, Termine';

  @override
  String get officeBoard => 'Arbeit und Termine';

  @override
  String get officeBoardSub => 'Termine, Dolmetschen, Partner';

  @override
  String get officeClientsSearch => 'Name oder Nummer suchen';

  @override
  String get officeAllTypes => 'Alle';

  @override
  String get clientFileChat => 'Chat';

  @override
  String get clientFilePapers => 'Unterlagen';

  @override
  String get clientFileRequests => 'Anfragen';

  @override
  String get clientFileBookings => 'Termine';

  @override
  String get clientFileNone => 'Noch nichts';

  @override
  String get clientFiles => 'Gesendete Dateien';

  @override
  String get clientPapersNote =>
      'Private Unterlagen bleiben auf seinem Handy; hier stehen die Dateien seiner Anfragen.';

  @override
  String get caseNewRequest => 'Neue Anfrage';

  @override
  String get casePaid => 'Bezahlt, wir arbeiten daran';

  @override
  String get caseOfferWaiting => 'Wartet auf deine Zustimmung';

  @override
  String get caseOfferAnswered => 'Beantwortet';

  @override
  String get caseStatusChanged => 'Anfrage aktualisiert';

  @override
  String get caseOfficeReply => 'Antwort vom Büro';

  @override
  String get caseBooking => 'Beratung gebucht';

  @override
  String get caseArrange => 'Terminanfrage';

  @override
  String get chatNewMenu => 'Neue Anfrage oder Buchung';

  @override
  String get reqAgencyNeeded => 'Bitte wähle die Behörde bzw. Art der Anfrage';

  @override
  String get specGp => 'Hausarzt';

  @override
  String get specKids => 'Kinder';

  @override
  String get specWomen => 'Frauen';

  @override
  String get specEyes => 'Augen';

  @override
  String get specSkin => 'Haut';

  @override
  String get specOrtho => 'Orthopädie';

  @override
  String get specEnt => 'HNO';

  @override
  String get specInternal => 'Innere';

  @override
  String get specNeuro => 'Neuro/Psychiatrie';

  @override
  String get specUro => 'Urologie';

  @override
  String get specHeart => 'Kardiologie';

  @override
  String get specFamily => 'Familienrecht';

  @override
  String get specMigration => 'Ausländer-/Asylrecht';

  @override
  String get specCriminal => 'Strafrecht';

  @override
  String get specWork => 'Arbeitsrecht';

  @override
  String get specRent => 'Mietrecht';

  @override
  String get specTraffic => 'Verkehrsrecht';

  @override
  String get specSocial => 'Sozialrecht';

  @override
  String get planConsultPaid =>
      'Anfragen und Fragen schicken Sie in der App als Anfrage, wir antworten darin. Gebuchte Beratungen (Büro oder Anruf) kosten extra';

  @override
  String get kindLawyerCase => 'Fall mit Anwalt';

  @override
  String get lawStepSearching => 'Wir klären es mit dem Anwalt';

  @override
  String get lawStepFollowing => 'In Begleitung mit dem Anwalt';

  @override
  String get lawNote =>
      'Hulul begleitet deinen Fall vom Büro aus: Anwaltssuche nach Fachgebiet, Kontakt mit dem Anwalt, Übersetzen und Erklären seiner Schreiben, Nachverfolgung. Rechtliche Beratung gibt nur der Anwalt; sein Honorar zahlst du direkt an ihn.';

  @override
  String get lawSpecTitle => 'Rechtsgebiet';

  @override
  String get lawBhsTitle => 'Hast du einen Beratungshilfeschein?';

  @override
  String get lawBhsYes => 'Ja';

  @override
  String get lawBhsNo => 'Nein';

  @override
  String get lawBhsUnknown => 'Weiß nicht';

  @override
  String get lawConsent =>
      'Ich willige ein, dass Hulul meine Unterlagen und Falldaten an den gewählten Anwalt sendet';

  @override
  String get lawMissing =>
      'Bitte Rechtsgebiet wählen, ggf. Anwaltsnamen angeben und einwilligen';

  @override
  String get lawFromChat => 'Fall mit Anwalt';

  @override
  String get lawHaveTitle => 'Hast du schon einen Anwalt?';

  @override
  String get lawHaveSearch => 'Nein, bitte Anwalt suchen';

  @override
  String get lawHaveYes => 'Ja, ich habe einen Anwalt';

  @override
  String get lawLawyerName => 'Name des Anwalts / der Kanzlei';

  @override
  String get lawLawyerContact => 'Adresse der Kanzlei';

  @override
  String get lawCaseTitle => 'Läuft schon ein Verfahren?';

  @override
  String get lawCaseNo => 'Nein, noch nicht';

  @override
  String get lawCaseYes => 'Ja, ein Verfahren läuft';

  @override
  String get lawCaseRef => 'Aktenzeichen (falls vorhanden)';

  @override
  String get lawConvert => 'Zu Anwaltsfall machen';

  @override
  String get lawConvertAsk => 'Diese Anfrage zu einem Anwaltsfall machen?';

  @override
  String get lawConvertSub =>
      'Der Kunde wird um Einwilligung gebeten. Vorher keine Unterlagen an den Anwalt.';

  @override
  String get lawOpenCase => 'Anwaltsfall öffnen';

  @override
  String get lawOpened => 'Fall geöffnet, Einwilligung des Kunden ausstehend';

  @override
  String get lawNoConsent => 'Keine Einwilligung des Kunden';

  @override
  String get lawLogTitle => 'An Anwalt gesendete Unterlagen';

  @override
  String get lawLogNoFiles => 'Keine Dateien in dieser Anfrage';

  @override
  String get lawLogLine => 'An Anwalt gesendet';

  @override
  String get lawLogSave => 'Speichern';

  @override
  String get lawConsentGive => 'Ich willige ein';

  @override
  String get navToday => 'Heute';

  @override
  String get navRequestsOffice => 'Anliegen';

  @override
  String get navBookings => 'Termine';

  @override
  String get navBookingsOffice => 'Termine';

  @override
  String get navClients => 'Kunden';

  @override
  String get bfToday => 'Heute';

  @override
  String get bfUpcoming => 'Kommende';

  @override
  String get bfUnpaid => 'Nicht bezahlt';

  @override
  String get bfAll => 'Alle';

  @override
  String get bookUpcoming => 'Meine nächsten Termine';

  @override
  String get bookPast => 'Vergangene oder abgesagte Termine';

  @override
  String get bookNone => 'Hier gibt es keine Termine.';

  @override
  String get bookNotFound =>
      'Termin nicht gefunden. Vielleicht wurde er abgesagt.';

  @override
  String get bookNewConsult => 'Beratung buchen';

  @override
  String get bookNewArrange => 'Termin für mich';

  @override
  String get bookingTitle => 'Mein Termin';

  @override
  String get bookCallOpen =>
      'Die Zeit für den Anruf ist da. Der Anruf endet automatisch am Ende der gebuchten Zeit.';

  @override
  String get bookCallWhen =>
      'Der Anruf-Knopf ist 5 Minuten vor dem Termin aktiv; der Anruf endet automatisch am Ende der gebuchten Zeit.';

  @override
  String get bookAskOffice => 'Das Büro dazu fragen';

  @override
  String get arrNextSteps =>
      'Wir suchen einen Termin und schicken die Zeit als Nachricht. Fehlt ein Papier, steht es hier.';

  @override
  String get officeClientFile => 'Kundenakte';

  @override
  String get lawOpenCaseSub =>
      'Es wird ein Fall mit Anwalt eröffnet; der Kunde wird um Zustimmung gebeten.';

  @override
  String get needsYouTag => 'Bitte handeln';

  @override
  String get needsYouTitle => 'Das brauchen wir von Ihnen';

  @override
  String get offerWaitingYou =>
      'Ein Preisangebot wartet unten auf Ihre Antwort';

  @override
  String get requestFile => 'Anliegen';

  @override
  String get papersAsk => 'Unterlagen anfordern';

  @override
  String get papersAskHint => 'Ein Papier pro Zeile';

  @override
  String get papersAskTitle => 'Benötigte Unterlagen:';

  @override
  String get papersSendBtn => 'Unterlagen senden';

  @override
  String get papersSent => 'Unterlagen gesendet';

  @override
  String get papersSentLine => 'Unterlagen gesendet';

  @override
  String get paperPassport => 'Reisepass';

  @override
  String get paperResidence => 'Aufenthaltstitel';

  @override
  String get paperLetter => 'Der ganze Brief (alle Seiten)';

  @override
  String get paperBank => 'Kontoauszüge';

  @override
  String get paperRent => 'Mietvertrag';

  @override
  String get paperPayslip => 'Gehaltsnachweis';

  @override
  String get reqStoryHow =>
      'Schreiben oder per Sprachnachricht, wie Sie möchten.';

  @override
  String get reqStoryNeeded => 'Bitte schreiben oder per Sprache aufnehmen';

  @override
  String get rfOpen => 'Offen';

  @override
  String get rfNew => 'Neu';

  @override
  String get rfWaiting => 'Wartet auf Kunden';

  @override
  String get rfDone => 'Erledigt';

  @override
  String get rfTopic => 'Nach Thema';

  @override
  String get voiceTapToRecord => 'Tippen und sprechen';

  @override
  String get voiceTooShort => 'Aufnahme zu kurz';

  @override
  String voiceTapToStop(String time) {
    return 'Aufnahme $time – tippen zum Stoppen';
  }

  @override
  String voiceReady(String time) {
    return 'Sprachnachricht bereit $time';
  }

  @override
  String callTimeLeft(String time) {
    return 'noch $time';
  }

  @override
  String get callTwoMinutes =>
      'Weniger als 2 Minuten; der Anruf endet automatisch';

  @override
  String get callTimeUp => 'Die gebuchte Zeit ist vorbei';

  @override
  String get homeMainLetter => 'Ich habe Post oder ein Anliegen';

  @override
  String get homeAllServices => 'Alle Dienste';

  @override
  String get homeLessServices => 'Weniger';

  @override
  String get callPapers => 'Unterlagen zum Termin';

  @override
  String get apptTitle => 'Unterlagen und Fragen zum Termin';

  @override
  String get apptHint =>
      'Brief fotografieren oder Bild, Datei, Sprachnachricht oder Text senden. Das Büro sieht alles vor und während des Termins.';

  @override
  String get apptHintOffice =>
      'Hier erscheint, was der Kunde zu diesem Termin sendet. Sie können antworten.';

  @override
  String get apptScan => 'Brief fotografieren';

  @override
  String get apptWrite => 'Ihre Frage…';

  @override
  String apptTag(String date) {
    return 'Zum Termin $date';
  }

  @override
  String countDays(int days, int hours) {
    return 'In $days T. $hours Std.';
  }

  @override
  String countIn(String clock) {
    return 'In $clock';
  }

  @override
  String countOpen(String clock) {
    return 'Termin läuft · noch $clock';
  }

  @override
  String get countOver => 'Termin ist vorbei';

  @override
  String get callOpensHint =>
      'Die Anruftaste erscheint 1 Minute vor Beginn und bleibt bis zum Ende.';

  @override
  String get callWaitConfirm =>
      'Die Anruftaste erscheint eine Minute vor dem Termin.';

  @override
  String get voiceOnCall => 'Sie telefonieren gerade, sprechen Sie direkt.';

  @override
  String get voicePause => 'Pause';

  @override
  String get voiceResume => 'Weiter aufnehmen';

  @override
  String get turnNewOffice => 'Neu';

  @override
  String get turnNewClient => 'Beim Büro angekommen';

  @override
  String get turnWorkOffice => 'In Arbeit';

  @override
  String get turnWorkClient => 'Wird bearbeitet';

  @override
  String get turnClientOffice => 'Wartet auf Kunden';

  @override
  String get turnDoneOffice => 'Erledigt';

  @override
  String get turnDoneClient => 'Erledigt ✓';

  @override
  String get rfWorking => 'In Arbeit';

  @override
  String get bfPast => 'Frühere';

  @override
  String unpaidBanner(int count) {
    return 'Noch unbezahlte Termine: $count';
  }

  @override
  String get vmAsk => 'Vollmacht anfordern';

  @override
  String get vmAsked => 'Vollmacht wurde angefordert';

  @override
  String get vmNeededText =>
      'Das Büro braucht eine Vollmacht, um für Sie mit der Behörde zu sprechen.';

  @override
  String get vmOpenBtn => 'Vollmacht öffnen und unterschreiben';

  @override
  String get vmSentBtn => 'Unterschrieben und gesendet';

  @override
  String get vmDoneLine => '✓ Vollmacht unterschrieben und gesendet';

  @override
  String get newReqApptHint =>
      'Termin bei Amt oder Arzt gewünscht? Schreiben Sie es hier.';

  @override
  String get todayNothing => 'Gerade nichts zu tun ✓';

  @override
  String get todayConfirm => 'Termine noch nicht bezahlt';

  @override
  String get todayCalls => 'Heutige Termine';

  @override
  String get todayReply => 'Nachrichten zu beantworten';

  @override
  String get todayRequests => 'Neue Anfragen';

  @override
  String get todayArrange => 'Terminwünsche';

  @override
  String get todayInterpret => 'Dolmetsch-Anfragen';

  @override
  String get nextWaitReply => 'Nachricht wartet auf Antwort';

  @override
  String nextAppt(String when) {
    return 'Termin $when';
  }

  @override
  String get nextNewRequest => 'Neue Anfrage';

  @override
  String get nextWaitClient => 'Wartet auf Kunden';

  @override
  String get nextNothing => 'Nichts offen';

  @override
  String papersFromRequest(String title) {
    return 'Aus Anfrage: $title';
  }

  @override
  String papersFromAppt(String date) {
    return 'Aus Termin $date';
  }

  @override
  String get papersFromChat => 'Aus Terminen';

  @override
  String get papersEmpty => 'Noch keine Unterlagen gesendet.';

  @override
  String get bookingMore => 'Mehr';

  @override
  String get walletScan => 'Dokument scannen';

  @override
  String get walletAddNew => 'Neue Datei hinzufügen';

  @override
  String get walletScanSub => 'Fotografieren, benennen, als PDF gespeichert.';

  @override
  String get walletFromPhone => 'Datei oder Foto vom Handy';

  @override
  String get paperName => 'Wie heißt das Dokument?';

  @override
  String get paperNameHint => 'z. B. Aufenthaltstitel, Mietvertrag';

  @override
  String get paperExpiry => 'Ablaufdatum (falls vorhanden)';

  @override
  String get paperSave => 'Datei speichern';

  @override
  String get statusPaid => 'bezahlt';

  @override
  String get officeMarkPaid => 'Bezahlt (Büro oder Überweisung)';

  @override
  String get apptClosed =>
      'Der Termin ist vorbei, dieses Gespräch ist geschlossen. Für mehr bitte eine neue Beratung buchen.';

  @override
  String get apptClosedOffice =>
      'Termin vorbei, Gespräch geschlossen. Weiter in der Kundenakte.';

  @override
  String get apptClosedCancelled => 'Termin abgesagt, Gespräch geschlossen.';

  @override
  String get apptBookAgain => 'Neue Beratung buchen';

  @override
  String planThenMonthly3(String price) {
    return 'Die erste Zahlung deckt die ersten 3 Monate. Danach $price pro Monat, jederzeit zum Monatsende kündbar.';
  }

  @override
  String planRuleCap(int n, int f) {
    return 'Bis $n neue Anliegen pro Monat für eine Person, bis $f für eine Familie. Mehr: vorher vereinbarter, reduzierter Preis.';
  }

  @override
  String planRuleEarlyCancel(String post) {
    return 'Kündigung in den ersten 3 Monaten: Sie bekommen das Bezahlte zurück, abzüglich genutzter Leistungen zum Normalpreis (Beratung zu ihrem Preis, jeder Brief $post).';
  }

  @override
  String get planWant => 'Ich möchte abonnieren';

  @override
  String get planWantNote =>
      'Ihre Anfrage geht ans Büro. Wir klären die Zahlung (im Büro oder per Überweisung) und schalten das Abo danach frei.';

  @override
  String get planWantTitle => 'Abo-Anfrage';

  @override
  String planWantDetails(int n, String billing, String first) {
    return 'Personen: $n, Zahlung: $billing, erste Zahlung: $first';
  }

  @override
  String get planWantSent =>
      'Ihre Anfrage ist im Büro. Wir melden uns wegen der Zahlung.';

  @override
  String planUsed(int used, int cap) {
    return '$used von $cap Anliegen diesen Monat genutzt';
  }

  @override
  String get officeSubTitle => 'Abo des Kunden';

  @override
  String get officeSubNone => 'Kein Abo';

  @override
  String officeSubActive(String date) {
    return 'Abo bis $date';
  }

  @override
  String get officeSubOn => 'Abo freischalten (bezahlt)';

  @override
  String get officeSubOff => 'Abo beenden';

  @override
  String get officeSubDone => 'Erledigt.';

  @override
  String get chatLockedTitle => 'Der Chat ist jetzt in jedem Antrag';

  @override
  String get chatLockedText =>
      'Jedes Anliegen hat einen Antrag; darin schreiben Sie uns und schicken Unterlagen. Öffnen Sie Ihren Antrag, stellen Sie einen neuen oder buchen Sie eine Beratung.';

  @override
  String get fileIntoRequest => 'In eine Akte legen';

  @override
  String get fileNewTopic => 'Oder neue Anfrage zum Thema:';

  @override
  String get fileIntoDone => 'In die Akte gelegt.';

  @override
  String get sendWhereTitle => 'Wohin senden?';

  @override
  String get sendWhereNote =>
      'Ohne Abo gehen Unterlagen in eine Anfrage oder einen Termin, damit sie richtig abgelegt sind.';

  @override
  String get sendWhereNew => 'Neue Anfrage';

  @override
  String sendWhereBooking(String when) {
    return 'Mein Termin $when';
  }

  @override
  String get sendPapersTitle => 'Persönliche Unterlagen';

  @override
  String get homeHi => 'Hallo,';

  @override
  String homeHiName(String name) {
    return 'Hallo $name,';
  }

  @override
  String get homeLawyer => 'Fall mit Anwalt';

  @override
  String get homeLawyerSub =>
      'Wir begleiten Ihren Fall mit dem Anwalt und übersetzen.';

  @override
  String get accountFold => 'Konto: E-Mail, Passwort, Abmelden';

  @override
  String get callClientFile => 'Kundenakte';

  @override
  String get clientAllPapers => 'Alle Unterlagen';

  @override
  String get clientSharedLines => 'Geteilte Angaben aus seinen Unterlagen';

  @override
  String get staffTitle => 'Mitarbeiter';

  @override
  String get staffSub =>
      'Mitarbeiter per E-Mail hinzufügen. Volle Arbeitsrechte, aber keine Mitarbeiter- oder Geldeinstellungen.';

  @override
  String get staffEmail => 'E-Mail des Mitarbeiters';

  @override
  String get staffAdd => 'Hinzufügen';

  @override
  String get staffRemove => 'Entfernen';

  @override
  String staffRemoveAsk(String name) {
    return '$name als Mitarbeiter entfernen?';
  }

  @override
  String get staffNoAccount =>
      'Für diese E-Mail gibt es noch kein Konto. Der Mitarbeiter muss sich zuerst registrieren.';

  @override
  String get staffIsAdmin =>
      'Das ist das Admin-Konto, es wird hier nicht geändert.';

  @override
  String get staffSelf => 'Das eigene Konto kann hier nicht geändert werden.';

  @override
  String get staffDone => 'Erledigt.';

  @override
  String get staffAdmin => 'Admin';

  @override
  String get staffNone => 'Noch keine Mitarbeiter.';

  @override
  String get staffNeedsServer => 'Funktioniert nach dem Server-Update (0033).';

  @override
  String get catCar => 'Autowerkstätten';

  @override
  String get catMoving => 'Umzugsfirmen';

  @override
  String get catCleaning => 'Reinigungsfirmen';

  @override
  String get catRealestate => 'Immobilienbüros';

  @override
  String get catHair => 'Friseure und Barber';

  @override
  String get reqSearchName => 'Nach Name suchen';

  @override
  String get chatToRequests => 'Meine Anträge';

  @override
  String get pshareTitle => 'Mein Hulul-Büro darf meine Akte sehen';

  @override
  String get pshareOffNote =>
      'Aus: Ihre Unterlagen und Nummern sind nur auf Ihrem Handy.';

  @override
  String get pshareOnNote =>
      'An: Das Büro sieht eine Kopie Ihrer Unterlagen und Nummern, sie aktualisiert sich selbst, damit es Ihre Anträge ausfüllen kann. Jederzeit abschaltbar.';

  @override
  String get pshareOnTitle => 'Akte freigeben?';

  @override
  String get pshareOnText =>
      'Eine Kopie deiner Unterlagen und Nummern und der deiner Kinder unter 18 (mit Fotos) wird geschützt gespeichert. Nur das Hulul-Büro sieht sie, um deine Anträge auszufüllen.\n\nErwachsene Familienmitglieder (ab 18) nur, wenn bei ihnen „ist einverstanden“ angehakt ist.\n\nJedes Öffnen durch das Büro wird protokolliert.\nBeim Abschalten wird die Kopie vom Server gelöscht.';

  @override
  String get pshareOnYes => 'Einverstanden, freigeben';

  @override
  String get pshareOffTitle => 'Freigabe beenden?';

  @override
  String get pshareOffText =>
      'Die Kopie wird vom Server gelöscht, das Büro sieht sie nicht mehr. Ihre Unterlagen auf dem Handy bleiben. Was Sie in Anträgen geschickt haben, bleibt im Antrag.';

  @override
  String get pshareOffYes => 'Beenden und löschen';

  @override
  String get pshareOnDone => 'Erledigt: das Büro sieht Ihre Akte';

  @override
  String get pshareOffDone => 'Freigabe beendet, Kopie gelöscht';

  @override
  String get pshareFailed =>
      'Hat nicht geklappt. Internet prüfen und erneut versuchen';

  @override
  String get pshareLogTitle => 'Wer hat meine Akte geöffnet';

  @override
  String get pshareLogEmpty => 'Noch von niemandem geöffnet';

  @override
  String get pshareOffice => 'Hulul-Büro';

  @override
  String get pshareOfficeBtn => 'Seine Akte (freigegeben)';

  @override
  String get pshareOfficeNone => 'Kunde hat seine Akte nicht freigegeben';

  @override
  String pshareOfficeUpdated(String date) {
    return 'Zuletzt aktualisiert: $date';
  }

  @override
  String get pshareOfficeLogged =>
      'Das Öffnen wird protokolliert und ist für den Kunden sichtbar.';

  @override
  String get authTile => 'Antrag vorbereiten';

  @override
  String get authTileSub => 'Welche Papiere brauchen Sie?';

  @override
  String get authIntro =>
      'Wählen Sie den Antrag, wir vergleichen mit Ihren Papieren auf dem Handy. Die Listen sind nur eine Orientierung, das Büro prüft Ihren Fall.';

  @override
  String get authSearch => 'Suchen: Jobcenter, Kindergeld, Aufenthalt...';

  @override
  String get authGroupMoney => 'Finanzielle Leistungen';

  @override
  String get authGroupFamily => 'Familie';

  @override
  String get authGroupHousing => 'Wohnen';

  @override
  String get authGroupResidence => 'Aufenthalt';

  @override
  String get authNone =>
      'Nichts gefunden. Anderes Wort versuchen oder eine normale Anfrage senden.';

  @override
  String authOffice(String office) {
    return 'Stelle: $office';
  }

  @override
  String get authPapers => 'Meist verlangte Unterlagen (Orientierung)';

  @override
  String get authHave => 'vorhanden';

  @override
  String get authMissing => 'fehlt';

  @override
  String get authExpired => 'abgelaufen, nicht gültig';

  @override
  String get authCheck => 'nicht in „Meine Papiere“, bitte selbst prüfen';

  @override
  String get authAddMissing => 'Fehlendes Dokument hinzufügen';

  @override
  String get authLocked =>
      'Ihre Papiere sind gesperrt. Öffnen, um zu sehen, was da ist und was fehlt.';

  @override
  String get authUnlock => 'Meine Papiere öffnen';

  @override
  String authCount(String have, String all) {
    return '$have von $all vorhanden';
  }

  @override
  String get authSend => 'Anfrage an das Hulul-Büro senden';

  @override
  String get authConsentTitle => 'Was soll mit der Anfrage mit?';

  @override
  String get authConsentNote =>
      'Nur was Sie hier auswählen, verlässt Ihr Handy, und nur an das Hulul-Büro.';

  @override
  String get authConsentNone =>
      'Keine gültigen Papiere zum Mitsenden, nur die Liste geht mit.';

  @override
  String get authConsentAgree =>
      'Ich bin einverstanden, die Auswahl an das Hulul-Büro zu senden';

  @override
  String get authSent => 'Ihre Anfrage ist im Hulul-Büro angekommen';

  @override
  String get authOpenRequest => 'Anfrage öffnen';

  @override
  String get authHead => 'Ich brauche Hilfe beim Antrag';

  @override
  String get authHaveTitle => 'Mitgeschickt:';

  @override
  String get authMissingTitle => 'Fehlt mir:';

  @override
  String get authExpiredTitle => 'Vorhanden, aber abgelaufen:';

  @override
  String get authCheckTitle => 'Muss ich noch prüfen:';

  @override
  String get authNote =>
      '(Liste nur zur Orientierung, das Büro prüft den Fall.)';

  @override
  String get authNr => 'Nr.';

  @override
  String get authUntil => 'gültig bis';

  @override
  String get actMenu => 'Aktion';

  @override
  String get rejectAct => 'Anfrage ablehnen';

  @override
  String get rejectTitle => 'Warum lehnen wir ab?';

  @override
  String get rejectR1 => 'Diese Anfrage gehört nicht zu unseren Leistungen';

  @override
  String get rejectR2 => 'Wir können dabei im Moment nicht helfen';

  @override
  String get rejectR3 => 'Es fehlen Angaben, bitte neu senden';

  @override
  String get rejectNote => 'Grund in eigenen Worten (optional)';

  @override
  String get rejectSend => 'Ablehnen und Kunden informieren';

  @override
  String get rejectedLine => 'Leider konnten wir diese Anfrage nicht annehmen.';

  @override
  String get rejectedDone => 'Abgelehnt, Kunde informiert';

  @override
  String get chatPinTitle => 'Chat mit Hulul';

  @override
  String get chatPinSub =>
      'Schreibe oder sende dem Büro jederzeit eine Sprachnachricht';

  @override
  String get lawSpecOffice => 'Weiß ich nicht, das Büro entscheidet';

  @override
  String get profileCity => 'Stadt (optional)';

  @override
  String get lawOffer1Label => 'Kontakt zu einem Anwalt – 50 €';

  @override
  String get lawOffer1Text =>
      'Wir kontaktieren einen passenden Anwalt, schildern ihm Ihren Fall und vereinbaren einen Termin.\nAnwalts- und Gerichtskosten sind nicht enthalten und werden direkt an den Anwalt gezahlt.';

  @override
  String get lawOffer2Label => 'Begleitung des ganzen Falls – 200 €';

  @override
  String get lawOffer2Text =>
      'Wir begleiten Ihren Fall von Anfang bis Ende: Kontakt mit dem Anwalt, Unterlagen und Übersetzungen, Termine, und wir halten Sie auf dem Laufenden.\nWir sind keine Kanzlei. Anwalts- und Gerichtskosten sind nicht enthalten und werden direkt an den Anwalt gezahlt.';

  @override
  String get offerVmNote =>
      'Nach der Zahlung unterschreiben Sie einmalig die Vollmacht (für alle Leistungen), dann beginnen wir.';

  @override
  String get officeMsgTitle => 'Nachricht an den Kunden';

  @override
  String get officeMsgNote =>
      'Es wird eine neue Anfrage „Nachricht von Hulul“ für ihn geöffnet; er wird benachrichtigt und antwortet dort.';

  @override
  String get officeMsgSend => 'Senden';

  @override
  String get officeMsgSent => 'Gesendet ✓';

  @override
  String get officeMsgFailed => 'Nicht gesendet. Bitte erneut versuchen.';

  @override
  String dirSpecUnknown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kanzleien, Fachgebiet unbekannt',
      one: '1 Kanzlei, Fachgebiet unbekannt',
    );
    return '$_temp0';
  }

  @override
  String get dirSpecUnknownHint =>
      'Vielleicht auch in diesem Bereich tätig – bitte vorher nachfragen.';

  @override
  String get dirOfficial => 'Amtliches Register';

  @override
  String get specBraces => 'Kieferorthopädie';

  @override
  String get specOralSurgery => 'Oralchirurgie';

  @override
  String get specImplant => 'Implantate';

  @override
  String get specIntegration => 'Integrationskurs';

  @override
  String get specAlpha => 'Alphabetisierung';

  @override
  String get specDeaf => 'Gehörlosenkurs';

  @override
  String get draftRestored => 'Dein Entwurf ist wieder da.';

  @override
  String get draftDiscard => 'Verwerfen';

  @override
  String get reqDelete => 'Anfrage löschen';

  @override
  String get reqDeleteAsk => 'Diese Anfrage löschen?';

  @override
  String get reqDeleteSub =>
      'Sie verschwindet aus deinen Anfragen. Das Büro sieht, dass du sie gelöscht hast.';

  @override
  String get reqDeleted => 'Anfrage gelöscht';

  @override
  String get reqDeleteRefused =>
      'Löschen nicht mehr möglich: das Büro hat begonnen oder du hast bezahlt. Schreib dem Büro.';

  @override
  String get reqDeleteNotReady =>
      'Löschen ist auf dem Server noch nicht bereit, bitte später.';

  @override
  String get reqDeletedByClient => 'Vom Kunden gelöscht';

  @override
  String get reqClientName => 'Kunde';

  @override
  String get newMessage => 'Neue Nachricht';

  @override
  String get famOfficeOk =>
      'Ist einverstanden, dass das Hulul-Büro die Unterlagen sieht';

  @override
  String get famOfficeOkSub =>
      'Pflicht ab 18: vorher fragen. Ohne Haken bleiben die Unterlagen nur auf deinem Handy.';

  @override
  String get reqJoinAsk => 'Zur offenen Anfrage hinzufügen?';

  @override
  String reqJoinSub(String topic) {
    return 'Du hast eine offene Anfrage zu „$topic“ ohne Preis. Diesen Brief dort hinzufügen oder eine eigene Anfrage?';
  }

  @override
  String get reqJoinYes => 'Hinzufügen';

  @override
  String get reqJoinNo => 'Eigene Anfrage';

  @override
  String get reqJoined => 'Zur offenen Anfrage hinzugefügt';

  @override
  String get dirHululOk => 'Von Hulul geprüft';

  @override
  String get dirArabicYes => 'Spricht Arabisch';

  @override
  String get dirArabicNo => 'Kein Arabisch';

  @override
  String get dashTitle => 'Zahlen';

  @override
  String get dashOpen => 'Offene Anfragen';

  @override
  String get dashNew => 'Neue Anfragen';

  @override
  String get dashMessages => 'Neue Nachrichten';

  @override
  String get dashClients => 'Kunden';

  @override
  String get dashPaid => 'Bezahlt diesen Monat';

  @override
  String get dashWaitPay => 'Warten auf Zahlung';

  @override
  String get dashRating => 'Zufrieden';

  @override
  String get dashDirectory => 'Verzeichnis prüfen';

  @override
  String get dirReviewHint =>
      'Suche einen Anwalt, Arzt oder Ort. „Von Hulul geprüft“ nur wenn ihr ihn gut kennt, „Spricht Arabisch“ erst nach einem Anruf. Kunden sehen die Markierung.';

  @override
  String get dirReviewSearch => 'Name, Straße oder PLZ';

  @override
  String get dirReviewArabic => 'Zu prüfen: Websites mit arabischer Schrift';

  @override
  String get dirReviewArabicSub =>
      'Arabische Schrift auf der Website, aber kein klarer Satz. Anrufen und markieren.';

  @override
  String get dirReviewFailed => 'Nicht gespeichert, Internet prüfen';

  @override
  String dirReviewDone(String n) {
    return 'Geprüft ($n)';
  }

  @override
  String get catJobs => 'Arbeit & Firmen';

  @override
  String get specTemp => 'Zeitarbeitsfirmen';

  @override
  String get specEmployer => 'Werke, Logistik, Lager';

  @override
  String get jobsNote =>
      'Firmen in Leipzig, die Arbeitskräfte beschäftigen (von uns auf Existenz geprüft). Eine Zeitarbeitsfirma stellt dich ein und schickt dich zu anderen Firmen. Ob gerade Stellen frei sind, wissen wir nicht: anrufen oder Website ansehen.';

  @override
  String get specSecurity => 'Sicherheitsdienste';

  @override
  String get specCare => 'Pflegeheime und Pflegedienste';

  @override
  String get specConstruction => 'Bau und Handwerk';

  @override
  String get homePlanTitle => 'Abo: Wir kümmern uns um deine Post';

  @override
  String get homePlanBody =>
      'Wir kümmern uns jeden Monat um deine Briefe und Anträge, für dich und deine Familie.';

  @override
  String get homePlanChip1 => 'Alle Briefe';

  @override
  String get homePlanChip2 => 'Beratung jeden Monat';

  @override
  String get homePlanChip3 => 'Für die ganze Familie';

  @override
  String get homePlanPerMonth => 'pro Monat und Person';

  @override
  String get homePlanGo => 'Abo ansehen';

  @override
  String get nmTitleOne => 'Neue Nachricht';

  @override
  String nmTitleMany(int n) {
    return 'Neue Nachrichten in $n Anfragen';
  }

  @override
  String nmMore(int n) {
    return 'und $n weitere unten';
  }

  @override
  String get nmOffer => 'Preisangebot vom Büro';

  @override
  String get nmVollmacht => 'Das Büro braucht deine Vollmacht';

  @override
  String get nmPapers => 'Das Büro braucht Unterlagen von dir';

  @override
  String get nmFile => 'Sprachnachricht oder Datei';

  @override
  String get inboxRejected => 'Das Büro kann die Anfrage nicht übernehmen';

  @override
  String waitHours(int n) {
    return '$n Std.';
  }

  @override
  String waitDays(int n) {
    return '$n Tage';
  }

  @override
  String get lateTitle => 'Verspätete Arbeit';

  @override
  String get avgReply => 'Ø erste Antwort (30 Tage)';

  @override
  String get lateCount => 'Warten länger als 1 Tag';

  @override
  String get lateListTitle => 'Kunden warten auf das Büro';

  @override
  String get lateNone => 'Niemand wartet länger als einen Tag. Sehr gut!';

  @override
  String lateWaits(String wait) {
    return 'wartet seit $wait';
  }

  @override
  String get staffWorkTitle => 'Arbeit des Teams diesen Monat';

  @override
  String get staffWorkNone => 'Noch keine Antworten diesen Monat';

  @override
  String get staffUnnamed => 'Ohne Namen';

  @override
  String staffLines(int n) {
    return '$n Antworten';
  }

  @override
  String get moneyTitle => 'Finanzen';

  @override
  String get moneyPrev => 'Vormonat';

  @override
  String get moneyNext => 'Nächster Monat';

  @override
  String get moneyIncome => 'Einnahmen im Monat';

  @override
  String get moneyConsult => 'davon Beratungen';

  @override
  String get moneyServices => 'davon Dienstleistungen';

  @override
  String get moneyCount => 'Anzahl Zahlungen';

  @override
  String get moneyCsv => 'Datei für den Steuerberater (Excel)';

  @override
  String get moneyCsvNote =>
      'Jede Zahlung des Monats (Datum, Kunde, Leistung, Betrag). Abos laufen über Stripe: den Stripe-Bericht dazu nehmen.';

  @override
  String get subsTitle => 'Abos';

  @override
  String get subsActive => 'Aktive Abos';

  @override
  String get subsSplit => 'monatlich / jährlich';

  @override
  String subsSplitValue(int m, int y) {
    return '$m / $y';
  }

  @override
  String get subsPeople => 'Personen in den Abos';

  @override
  String get subsIncome => 'Abo-Einnahmen pro Monat (ca.)';

  @override
  String get subsEnding => 'Gekündigt, laufen aus';

  @override
  String get subsUnpaid => 'Nicht bezahlt';

  @override
  String get moneyList => 'Zahlungen';

  @override
  String get moneyNone => 'Keine Zahlungen in diesem Monat.';

  @override
  String get moneyOnline => 'online';

  @override
  String get moneyAtOffice => 'im Büro';

  @override
  String get annTitle => 'Mitteilung an alle Kunden';

  @override
  String get annHint =>
      'Geht an alle Kunden: Push aufs Handy und oben auf der Startseite. Nur Büro-Neuigkeiten (Urlaub, Zeiten, neuer Dienst), nie Kundendaten.';

  @override
  String get annTitleField => 'Titel';

  @override
  String get annTitleEx => 'z. B. Büro im Urlaub geschlossen';

  @override
  String get annBodyField => 'Text';

  @override
  String annUntilDefault(int n) {
    return 'Bleibt $n Tage auf der Startseite';
  }

  @override
  String annUntil(String date) {
    return 'Bleibt bis $date auf der Startseite';
  }

  @override
  String get annUntilPick => 'Ändern';

  @override
  String get annSend => 'An alle senden';

  @override
  String get annConfirmTitle => 'An alle Kunden senden?';

  @override
  String get annConfirmBody =>
      'Alle Kunden bekommen eine Push-Nachricht. Die lässt sich nicht zurückholen; die Mitteilung kann aber aus der App entfernt werden.';

  @override
  String get annSent => 'An alle gesendet.';

  @override
  String get annPast => 'Gesendete Mitteilungen';

  @override
  String get annNone => 'Noch keine Mitteilungen.';

  @override
  String get annLive => 'sichtbar';

  @override
  String get annOver => 'abgelaufen';

  @override
  String get annFromOffice => 'Vom Büro Hulul';

  @override
  String get annClose => 'Schließen';

  @override
  String get earlyStartCheck =>
      'Ich verlange den sofortigen Beginn und weiß, dass mein Widerrufsrecht bei vollständiger Erfüllung erlischt.';

  @override
  String get cancelEntry => 'Verträge hier kündigen';

  @override
  String get cancelEntrySub => 'Abo kündigen, mit Bestätigung';

  @override
  String get cancelWho => 'Wer kündigt?';

  @override
  String get cancelName => 'Name';

  @override
  String get cancelWhich => 'Welcher Vertrag?';

  @override
  String cancelContract(String billing, int n) {
    return 'Hulul-Abo, $billing, $n Person(en)';
  }

  @override
  String get cancelKindOrdinary =>
      'Ordentliche Kündigung zum frühestmöglichen Termin';

  @override
  String get cancelKindExtra =>
      'Außerordentliche Kündigung aus wichtigem Grund';

  @override
  String get cancelReason => 'Grund der Kündigung';

  @override
  String get cancelReasonNeeded => 'Bitte den Grund angeben.';

  @override
  String cancelEffectiveOn(String date) {
    return 'Die Kündigung gilt zum: $date';
  }

  @override
  String get cancelNow => 'Jetzt kündigen';

  @override
  String get cancelNoSub => 'Du hast kein laufendes Abo.';

  @override
  String get cancelFailed =>
      'Die Kündigung konnte nicht gespeichert werden. Bitte später nochmal versuchen oder an info@hulul.de schreiben.';

  @override
  String get cancelDoneTitle => 'Kündigung eingegangen';

  @override
  String cancelDoneAt(String date, String time) {
    return 'Eingegangen am $date um $time Uhr';
  }

  @override
  String get cancelDoneNote =>
      'Mach einen Screenshot oder kopiere die Bestätigung. Eine Erstattung in den ersten 3 Monaten klärt das Büro mit dir.';

  @override
  String get cancelCopy => 'Bestätigung kopieren';

  @override
  String get cancelCopied => 'Kopiert.';

  @override
  String cancelledOn(String date) {
    return 'Gekündigt zum $date';
  }

  @override
  String officeSubCancelled(String date) {
    return 'gekündigt zum $date';
  }

  @override
  String get pushOk => 'Benachrichtigungen: aktiv ✓';

  @override
  String pushFailed(String err) {
    return 'Benachrichtigungen: fehlgeschlagen – $err';
  }

  @override
  String get pushStarting => 'Benachrichtigungen: wird eingerichtet …';

  @override
  String get pushNotSet =>
      'Benachrichtigungen: in dieser Version nicht eingerichtet';

  @override
  String get pushRetry => 'Nochmal versuchen';

  @override
  String nmBannerFrom(String who) {
    return 'Neue Nachricht von $who';
  }

  @override
  String nmBannerMany(int n) {
    return '$n neue Nachrichten in den Anfragen';
  }

  @override
  String get nmBannerOffice => 'Büro Hulul';

  @override
  String get nmBannerClient => 'Kunde';

  @override
  String get nmBannerOpen => 'Öffnen';

  @override
  String get pshareNoAccess =>
      'Der Server hat das Öffnen der Datei nicht erlaubt. Vielleicht hat der Kunde die Freigabe beendet oder die Datei ist gelöscht.';
  @override
  String get categoryRequests => 'Anträge und Anliegen';

  @override
  String get categoryRequestsSub => 'Behördenpost, Anliegen und die Begleitung von Fällen an einem Ort.';

  @override
  String get categoryAdvice => 'Beratung und Hilfe';

  @override
  String get categoryAdviceSub => 'Buche eine Beratung oder öffne bei Bedarf den Hilfebereich.';

  @override
  String get categoryDirectory => 'Verzeichnis von Diensten und Fachleuten';

  @override
  String get categoryDirectorySub => 'Finde Ärzte, Anwälte und Dolmetscher.';
}
