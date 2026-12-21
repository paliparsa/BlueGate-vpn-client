// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hungarian (`hu`).
class AppLocalizationsHu extends AppLocalizations {
  AppLocalizationsHu([String locale = 'hu']) : super(locale);

  @override
  String get appTitle => 'BlueGate VPN';

  @override
  String get navOverview => 'Áttekintés';

  @override
  String get navAccounts => 'Fiókok';

  @override
  String get navSettings => 'Beállítások';

  @override
  String get stateConnected => 'Csatlakozva';

  @override
  String get stateConnecting => 'Csatlakozás…';

  @override
  String get stateDisconnecting => 'Leválasztás…';

  @override
  String get stateWaiting => 'Várakozás';

  @override
  String get waitingForAccount =>
      'A csatlakozáshoz adjon hozzá egy Firefox Accountot a Fiókok oldalon.';

  @override
  String get waitingForEnabledAccount =>
      'Minden fiók ki van kapcsolva. Kapcsoljon be egyet a Fiókok oldalon.';

  @override
  String get stateError => 'Hiba';

  @override
  String get stateUnknown => 'Ismeretlen';

  @override
  String get restartProxy => 'Proxy újraindítása';

  @override
  String copied(String value) {
    return 'Másolva: $value';
  }

  @override
  String get activeAccount => 'Aktív fiók';

  @override
  String get noActiveAccount => 'Nincs aktív fiók';

  @override
  String get quotaNotRead => 'Az adatkeret még nincs lekérdezve';

  @override
  String get unlimited => 'Korlátlan';

  @override
  String usedOf(String used, String limit) {
    return '$used / $limit felhasználva';
  }

  @override
  String resets(String date) {
    return 'nullázódik: $date';
  }

  @override
  String switchAt(int percent) {
    return 'Fiókváltás $percent%-nál';
  }

  @override
  String get publicIp => 'Nyilvános IP';

  @override
  String get testConnection => 'Kapcsolat tesztelése';

  @override
  String get testing => 'Tesztelés…';

  @override
  String get testFailed => 'Sikertelen';

  @override
  String milliseconds(int value) {
    return '$value ms';
  }

  @override
  String get justNow => 'épp most';

  @override
  String minutesAgo(int n) {
    return '$n perce';
  }

  @override
  String hoursAgo(int n) {
    return '$n órája';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count napja',
    );
    return '$_temp0';
  }

  @override
  String atTime(String time) {
    return '$time-kor';
  }

  @override
  String durationDays(int d, int h) {
    return '$d nap $h ó';
  }

  @override
  String durationHours(int h, int m) {
    return '$h ó $m p';
  }

  @override
  String durationMinutes(int m, int s) {
    return '$m p $s mp';
  }

  @override
  String durationSeconds(int s) {
    return '$s mp';
  }

  @override
  String accountsGuide(String size) {
    return 'Minden Firefox Account havi $size adatkerettel rendelkezik. Több fiókot is hozzáadhat: ha az egyik elfogy, az alkalmazás magától a következőre vált.';
  }

  @override
  String get accountsGuideUnlimited =>
      'A Firefox-fiókok jelenleg korlátlan adatmennyiséget kapnak.';

  @override
  String accountsOrderNote(int percent) {
    return 'A lista sorrendjében: mindegyik $percent%-ig, az utolsó az adatkerete elfogyásáig.';
  }

  @override
  String get addAccount => 'Fiók hozzáadása';

  @override
  String lowQuotaNotice(String size) {
    return 'Ennek a fióknak az adatkerete hamarosan elfogy. Adjon hozzá egy másik fiókot, és $size adatkerettel több lesz.';
  }

  @override
  String get noAccounts => 'Még nincs fiók';

  @override
  String get noAccountsHint =>
      'A csatlakozáshoz adjon hozzá egy Firefox Accountot.';

  @override
  String get delayTestFailed =>
      'Nem sikerült megmérni a szerverek késleltetését. Ellenőrizze az internetet.';

  @override
  String get delayFromLastTest => 'Az előző mérésből';

  @override
  String get createAccountTitle => 'Nincs Firefox Accountja?';

  @override
  String get createAccountHint =>
      'Hozzon létre egyet ingyen az accounts.firefox.com oldalon, majd térjen vissza, és nyomja meg a Fiók hozzáadása gombot.';

  @override
  String get moveUp => 'Feljebb';

  @override
  String get moveDown => 'Lejjebb';

  @override
  String get statusActive => 'Aktív';

  @override
  String get statusReady => 'Használható';

  @override
  String get statusNeedsSignIn => 'Bejelentkezés szükséges';

  @override
  String get statusReserved => 'Tartalék';

  @override
  String get statusUnavailable => 'Nem elérhető';

  @override
  String statusUnavailableUntil(String date) {
    return 'Nem elérhető eddig: $date';
  }

  @override
  String get statusDisabled => 'Letiltva';

  @override
  String get statusEnabled => 'Engedélyezve';

  @override
  String get useNow => 'Váltás erre';

  @override
  String get signInAgain => 'Újbóli bejelentkezés';

  @override
  String reasonQuotaThreshold(int percent) {
    return 'Ez a fiók elérte adatkerete $percent%-át, ezért a következő fiók vette át.';
  }

  @override
  String get reasonQuotaExhausted =>
      'Elfogyott a havi adatkeret; a havi nullázás után újra használatba kerül.';

  @override
  String get reasonSignInRequired =>
      'Jelentkezzen be újra a fiók használatához.';

  @override
  String get reasonSignInConfirm =>
      'A Mozilla a bejelentkezés megerősítését kéri: nyomja meg az „Újbóli bejelentkezés” gombot (csak a kód kell).';

  @override
  String reasonSignInFailed(String detail) {
    return 'Az automatikus bejelentkezés nem sikerült ($detail). Jelentkezzen be újra.';
  }

  @override
  String reasonSignInWait(String time) {
    return 'A legutóbbi automatikus bejelentkezés hamar leállt; a következő próbálkozás $time-kor.';
  }

  @override
  String reasonSignInRetry(String detail, String time) {
    return 'Az automatikus bejelentkezés nem fejeződött be ($detail); újrapróbálkozás $time-kor.';
  }

  @override
  String get reasonNotEntitled =>
      'A Mozilla elutasította ezt a fiókot; később újrapróbálkozunk.';

  @override
  String get more => 'Továbbiak';

  @override
  String get refreshQuota => 'Adatkeret frissítése';

  @override
  String get remove => 'Eltávolítás';

  @override
  String get removeTitle => 'Eltávolítja a fiókot?';

  @override
  String removeBody(String name) {
    return '$name és a mentett bejelentkezési adatai törlődnek erről a számítógépről. Később újra hozzáadhatja.';
  }

  @override
  String get unlimitedQuota => 'Korlátlan adatkeret';

  @override
  String get signInTitle => 'Bejelentkezés';

  @override
  String get signInIntro => 'Jelentkezzen be egy Firefox Accounttal.';

  @override
  String get email => 'E-mail';

  @override
  String get emailInvalid => 'Adja meg a fiók e-mail-címét';

  @override
  String get password => 'Jelszó';

  @override
  String get passwordEmpty => 'Adja meg a jelszót';

  @override
  String get show => 'Megjelenítés';

  @override
  String get hide => 'Elrejtés';

  @override
  String get signIn => 'Bejelentkezés';

  @override
  String get continueLabel => 'Tovább';

  @override
  String get done => 'Kész';

  @override
  String get close => 'Bezárás';

  @override
  String get noBrowserTitle => 'Ezen az eszközön nincs böngésző';

  @override
  String get noBrowserText =>
      'Nyissa meg ezt a címet a telefonján vagy a számítógépén:';

  @override
  String get cancel => 'Mégse';

  @override
  String get back => 'Back';

  @override
  String get tryAgain => 'Újra';

  @override
  String get signingIn => 'Bejelentkezés…';

  @override
  String get accountReady => 'A fiók használatra kész';

  @override
  String get accountReadyHint => 'A fióklista végére került.';

  @override
  String get captchaLabel => 'A képen látható karakterek';

  @override
  String get codeLabel => 'Kód';

  @override
  String get captchaBroken => 'A CAPTCHA-kép nem jeleníthető meg.';

  @override
  String stepEmailCode(String email) {
    return 'A Mozilla kódot küldött a(z) $email címre. Írja be ide.';
  }

  @override
  String get stepTotp => 'Írja be a hitelesítő alkalmazásban látható kódot.';

  @override
  String stepUnblockCode(String email) {
    return 'A Mozilla szokatlannak találta ezt a bejelentkezést, és feloldókódot küldött a(z) $email címre. Írja be ide.';
  }

  @override
  String get stepCaptcha => 'Írja be a képen látható karaktereket.';

  @override
  String stepEmailLink(String email) {
    return 'Nyissa meg a megerősítő linket, amelyet a Mozilla a(z) $email címre küldött. Utána minden magától folytatódik.';
  }

  @override
  String get signInFailed => 'A fiók nem lett hozzáadva.';

  @override
  String get signInCancelled => 'A bejelentkezés megszakítva.';

  @override
  String get signInNoAccount =>
      'Ehhez az e-mail-címhez nem tartozik Firefox Account.';

  @override
  String get signInNoAccountHint =>
      'Ellenőrizze a címet, vagy hozzon létre vele ingyenes Firefox Accountot a Mozilla oldalán, erősítse meg a postafiókjából, majd adja hozzá itt.';

  @override
  String get createAccountButton => 'Firefox Account létrehozása';

  @override
  String get signInWrongPassword => 'Hibás jelszó.';

  @override
  String get signInNoPassword =>
      'Ennek a fióknak nincs jelszava: Google- vagy Apple-bejelentkezéssel jött létre. Állítson be jelszót, majd jelentkezzen be vele itt.';

  @override
  String get setPasswordButton => 'Jelszó beállítása';

  @override
  String get signInTooManyAttempts =>
      'Túl sok próbálkozás. Várjon egy kicsit, majd próbálja újra.';

  @override
  String get signInUnblockRejected =>
      'A feloldókódot nem fogadta el. Használja a Mozilla legutóbbi e-mailjében lévő kódot.';

  @override
  String get signInWrongCode =>
      'Hibás vagy lejárt kód. Használja a Mozilla legutóbbi e-mailjében lévő kódot; egy új kód küldésekor a régi már nem működik.';

  @override
  String get signInWrongTotp =>
      'Hibás kód. Írja be a hitelesítő alkalmazásban most látható kódot.';

  @override
  String get signInTooManyCodes =>
      'Túl sok hibás kód. Kezdje elölről a bejelentkezést.';

  @override
  String get signInTimedOut =>
      'A bejelentkezés túl sokáig tartott. Kezdje újra.';

  @override
  String get signInNetwork =>
      'A Mozilla nem érhető el. Ellenőrizze az internetet, és próbálja újra.';

  @override
  String get signInDns =>
      'A DNS nem válaszolt. Kapcsolja be a rendszer-DNS-t a beállításokban, vagy állítsa vissza a beállításokat.';

  @override
  String get coreConnecting => 'Csatlakozás a magprogramhoz…';

  @override
  String get coreLost =>
      'Megszakadt a kapcsolat a magprogrammal. Újrapróbálás…';

  @override
  String get cantReachCore => 'A magprogram nem érhető el';

  @override
  String get startingCore => 'A magprogram indítása…';

  @override
  String get retry => 'Újra';

  @override
  String errNoCore(String path) {
    return 'A magprogram nem található az alkalmazás mellett ($path).';
  }

  @override
  String errCoreExited(String detail) {
    return 'A magprogram leállt: $detail';
  }

  @override
  String get errNotAnswering => 'A magprogram nem válaszol.';

  @override
  String get errRefused =>
      'A magprogram elutasította az alkalmazást; lehet, hogy egy másik példányhoz tartozik.';

  @override
  String get settingsTitle => 'Beállítások';

  @override
  String get settingsNoMatch => 'Nincs találat';

  @override
  String get sectionGeneral => 'Általános';

  @override
  String get language => 'Nyelv';

  @override
  String get languageSystem => 'Rendszer nyelve';

  @override
  String get theme => 'Téma';

  @override
  String get themeSystem => 'Rendszer';

  @override
  String get themeLight => 'Világos';

  @override
  String get themeDark => 'Sötét';

  @override
  String get closeBehavior => 'Az ablak bezárásakor';

  @override
  String get closeAsk => 'Mindig kérdezzen rá';

  @override
  String get closeTray => 'Elrejtés a rendszertálcára';

  @override
  String get closeQuit => 'Kilépés az alkalmazásból';

  @override
  String get sectionConnection => 'Kapcsolat';

  @override
  String get localProxy => 'Helyi proxy';

  @override
  String get systemProxy => 'Rendszerproxy';

  @override
  String get sectionRouting => 'Útválasztás';

  @override
  String get routingDirect => 'Közvetlen kapcsolat a helyi oldalakhoz';

  @override
  String get routingDirectHint =>
      'A kiválasztott ország oldalai és IP-címei a VPN-t megkerülve, közvetlenül nyílnak meg: így gyorsabbak, és nem fogyasztják az adatkeretet.';

  @override
  String get region => 'Ország';

  @override
  String get regionIr => 'Irán';

  @override
  String get regionCn => 'Kína';

  @override
  String get regionRu => 'Oroszország';

  @override
  String get regionAf => 'Afganisztán';

  @override
  String get regionTr => 'Törökország';

  @override
  String get regionId => 'Indonézia';

  @override
  String get regionBr => 'Brazília';

  @override
  String get regionNone => 'Nincs';

  @override
  String get saved => 'Mentve';

  @override
  String get dataFolder => 'Adatmappa';

  @override
  String get openFolder => 'Mappa megnyitása';

  @override
  String get unofficialNote =>
      'Nem hivatalos kliens. Nem áll kapcsolatban a Mozillával.';

  @override
  String get closeTitle => 'Bezárja az ablakot?';

  @override
  String get closeBody =>
      'A rendszertálcára rejtve a VPN csatlakozva marad. Kilépéskor a kapcsolat megszakad.';

  @override
  String get rememberChoice => 'Választás megjegyzése';

  @override
  String get minimizeToTray => 'Rendszertálcára';

  @override
  String get quit => 'Kilépés';

  @override
  String get trayOpen => 'Megnyitás';

  @override
  String get trayQuit => 'Kilépés';

  @override
  String get trayProxyOnly => 'Csak proxyszolgáltatás';

  @override
  String get traySetSystemProxy => 'Rendszerproxy beállítása';

  @override
  String errPortInUse(String port) {
    return 'A(z) $port portot egy másik program használja, ezért az alkalmazás nem éri el a magprogramot.';
  }

  @override
  String proxyPortInUse(String port) {
    return 'A(z) $port portot egy másik program használja, ezért a proxy nem tud elindulni.';
  }

  @override
  String get changePort => 'Port módosítása';

  @override
  String get portDialogTitle => 'Port kiválasztása';

  @override
  String portDialogBody(String port) {
    return 'A(z) $port port foglalt. Alább egy szabad portot javaslunk; megadhat másikat is.';
  }

  @override
  String get portChangeBody =>
      'Az alkalmazások ehhez a porthoz csatlakoznak. Válasszon egyet 1024 és 65535 között.';

  @override
  String get portLabel => 'Port';

  @override
  String get portInvalid => 'Adjon meg egy portot 1024 és 65535 között';

  @override
  String get portBusy => 'Ez a port is foglalt';

  @override
  String get portInUse => 'Ezt a portot egy másik program használja';

  @override
  String get save => 'Mentés';

  @override
  String get proxyPort => 'Proxyport';

  @override
  String get appPort => 'Alkalmazásport';

  @override
  String get welcomeTitle => 'Üdvözöljük';

  @override
  String get welcomeBody =>
      'Válassza ki a nyelvet és az országát. Az országa oldalai közvetlenül, VPN nélkül nyílnak meg: így gyorsabbak, és nem fogyasztják az adatkeretet.';

  @override
  String get start => 'Kezdés';

  @override
  String routingSuggestTitle(String country) {
    return 'Közvetlen kapcsolat: $country?';
  }

  @override
  String routingSuggestBody(String country) {
    return '$country oldalai és IP-címei közvetlenül, VPN nélkül nyílnának meg. Ezt az Útválasztás részben módosíthatja.';
  }

  @override
  String get yes => 'Igen';

  @override
  String get notNow => 'Most nem';

  @override
  String get navServers => 'Szerverek';

  @override
  String get navLogs => 'Naplók';

  @override
  String get realDelay => 'Valós késleltetés';

  @override
  String noticePort(String port) {
    return 'A Mozilla proxyja nem csatlakozik a(z) $port porthoz. Csak a 80-as, 443-as, 8080-as és 8443-as port megy át a VPN-en.';
  }

  @override
  String get noticeCommand => 'Ezt a kapcsolattípust a VPN nem támogatja.';

  @override
  String noticeTimes(int count, String time) {
    return '$count alkalommal, utoljára $time';
  }

  @override
  String get dismiss => 'Elvetés';

  @override
  String get modeRecommended => 'Ajánlott';

  @override
  String get modeFastest => 'Leggyorsabb';

  @override
  String get modeRecommendedHint => 'A Mozilla választja ki a helyszínt.';

  @override
  String get modeFastestHint =>
      'A legkisebb késleltetésű helyszín minden csatlakozáskor.';

  @override
  String get testDelay => 'Valós késleltetés mérése';

  @override
  String get testingDelay => 'Tesztelés… ez egy percig is eltarthat';

  @override
  String get search => 'Keresés';

  @override
  String get noAnswer => 'Nincs válasz';

  @override
  String get noLocationAnswered =>
      'A szerverek le vannak tiltva ezen az interneten. Nyomja meg a csatlakozás gombot a kezdőlapon; az alkalmazás magától utat talál a tiltás megkerülésére. Utána teszteljen újra.';

  @override
  String get dataUsage => 'Adathasználat';

  @override
  String get usageToday => 'Ma';

  @override
  String get usageYesterday => 'Tegnap';

  @override
  String get usageNone => 'Még nincs adathasználat.';

  @override
  String get usageDown => 'Letöltés';

  @override
  String get usageUp => 'Feltöltés';

  @override
  String get usageVpn => 'VPN-forgalom';

  @override
  String get usageDirect => 'Közvetlen forgalom';

  @override
  String get usageReset => 'Adathasználat nullázása';

  @override
  String get usageResetTitle => 'Adathasználat nullázása';

  @override
  String get usageResetBody =>
      'Az összes nap használati adatai törlődnek, és ez nem vonható vissza.';

  @override
  String get usageResetConfirm => 'Nullázás';

  @override
  String get usageTotal => 'Összesen';

  @override
  String get usageAll => 'Mind';

  @override
  String get usageWeek => 'Utolsó 7 nap';

  @override
  String get usageMonth => 'Utolsó 30 nap';

  @override
  String usagePage(int page, int pages) {
    return '$page. oldal / $pages';
  }

  @override
  String get usageNewer => 'Újabb napok';

  @override
  String get usageOlder => 'Régebbi napok';

  @override
  String delayProgress(int done, int total) {
    return '$done/$total tesztelve';
  }

  @override
  String get stopDelayTest => 'Leállítás';

  @override
  String testedAgo(String ago) {
    return 'Tesztelve: $ago';
  }

  @override
  String delaySummary(int answered, int total) {
    return '$answered / $total válaszolt';
  }

  @override
  String get noServers =>
      'Még nincsenek szerverek. Akkor jelennek meg, amikor a magprogram eléri a Mozillát.';

  @override
  String get levelAll => 'Összes';

  @override
  String get filter => 'Szűrő';

  @override
  String get follow => 'Automatikus görgetés';

  @override
  String get clear => 'Törlés';

  @override
  String get copyAll => 'Másolás';

  @override
  String get logsCopied => 'Naplók másolva';

  @override
  String get noLogs => 'Még nincsenek naplósorok.';

  @override
  String get sectionAccounts => 'Automatikus fiókváltás';

  @override
  String get switchThreshold => 'Váltási küszöb';

  @override
  String get switchThresholdHint =>
      'A következő fiók akkor veszi át, amikor az adatkeret ekkora része elfogyott.';

  @override
  String get signInMethod => 'Bejelentkezési mód';

  @override
  String get signInMethodBrowser => 'Bejelentkezés böngészővel';

  @override
  String get signInMethodApi => 'Közvetlen bejelentkezés';

  @override
  String get browserSignInBroken => 'A bejelentkezési oldal nem nyitható meg.';

  @override
  String get browserSignInBlocked =>
      'A Mozilla nem fejezte be a fiók hozzáadásának utolsó lépését (HTTP 406).';

  @override
  String get browserSignInFallback => 'Bejelentkezés e-maillel és jelszóval';

  @override
  String get backupExport => 'Biztonsági mentés készítése';

  @override
  String get backupImport => 'Biztonsági mentés importálása';

  @override
  String backupSaved(String name) {
    return 'Mentve: $name';
  }

  @override
  String get backupImportTitle => 'Hozzáadja ezeket a fiókokat?';

  @override
  String get backupAccountExists =>
      'Már hozzá van adva; a bejelentkezést a fájlból kapja';

  @override
  String get backupImportAction => 'Hozzáadás';

  @override
  String backupImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fiók hozzáadva',
    );
    return '$_temp0';
  }

  @override
  String get sectionDns => 'DNS';

  @override
  String get dnsPreset => 'DNS-szerverek';

  @override
  String get dnsSystem => 'Rendszer';

  @override
  String get dnsAuto => 'Automatikus (Cloudflare, Google, Quad9)';

  @override
  String get dnsCustom => 'Egyéni';

  @override
  String get dnsCustomHint =>
      'Soronként egy: https://…/dns-query, tls://… vagy egy IP-cím.';

  @override
  String get dnsFallback => 'Rendszer-DNS használata tartalékként';

  @override
  String get testDns => 'DNS tesztelése';

  @override
  String get transport => 'Protokoll';

  @override
  String get transportH3 => 'HTTP/3 (QUIC)';

  @override
  String get ipVersion => 'IP-verzió';

  @override
  String get ipVersionAuto => 'Automatikus (előbb IPv4, aztán IPv6)';

  @override
  String get ipVersionDual => 'Mindkettő egyszerre (dual-stack)';

  @override
  String get ipVersionV6First => 'Előbb IPv6, aztán IPv4';

  @override
  String get ipVersionV4 => 'Csak IPv4';

  @override
  String get ipVersionV6 => 'Csak IPv6';

  @override
  String get tunMtu => 'MTU';

  @override
  String get tunMtuHint =>
      'A VPN-interfész csomagmérete, 1280 és 9000 között. Üres: automatikus.';

  @override
  String get tunMtuInvalid => 'Egy szám 1280 és 9000 között, vagy üres';

  @override
  String get transportH2 => 'HTTP/2 (TCP)';

  @override
  String get transportH1 => 'HTTP/1.1 (TLS)';

  @override
  String get directRules => 'Közvetlen';

  @override
  String get directRulesHint =>
      'A lista webhelyei és címei VPN nélkül, közvetlenül a saját internetkapcsolatán nyílnak meg. A választott ország szabályai már itt vannak: sorokat adhat hozzá, módosíthat vagy törölhet. Másik ország választása lecseréli őket annak szabályaira.';

  @override
  String get restoreRegionRules => 'Az ország szabályainak visszaállítása';

  @override
  String get blockRules => 'Tiltás';

  @override
  String get blockRulesHint =>
      'A lista webhelyei és címei egyáltalán nem nyílnak meg, sem közvetlenül, sem VPN-en keresztül: hirdetésekhez vagy olyan oldalakhoz, amelyeket soha nem akar elérni.';

  @override
  String get rulesTitle => 'Szabályok';

  @override
  String get ruleSyntaxTitle => 'Hogyan írjunk szabályt';

  @override
  String get resolveDomains => 'IP-szabályok alkalmazása domainekre';

  @override
  String get routingLists => 'Geo-fájlok';

  @override
  String get listSource => 'Listák forrása';

  @override
  String get listSourceCustom => 'Kézzel megadva';

  @override
  String listsUpdatedAgo(String ago) {
    return 'Frissítve: $ago';
  }

  @override
  String get updateLists => 'Geo-fájlok frissítése';

  @override
  String get listsUpdated => 'A geo-fájlok frissültek.';

  @override
  String get testDestination => 'Útvonal tesztelése';

  @override
  String get destinationHint => 'Domain, IP-cím vagy URL';

  @override
  String get check => 'Ellenőrzés';

  @override
  String get routeDirect => 'Közvetlenül megy';

  @override
  String get routeProxy => 'A VPN-en át megy';

  @override
  String get routeBlock => 'Tiltva';

  @override
  String ruleMatched(String rule) {
    return 'Szabály: $rule';
  }

  @override
  String get portRefusedNote =>
      'A Mozilla proxyja nem csatlakozik ehhez a porthoz.';

  @override
  String get sectionAdvanced => 'Speciális';

  @override
  String get tlsFragment => 'TLS-fragmentálás';

  @override
  String get tlsFragmentAuto => 'Automatikus';

  @override
  String get tlsFragmentAutoHint =>
      'Más módszereket próbál ki, ha a szokásos kapcsolat sikertelen.';

  @override
  String get tlsFragmentOff => 'Kikapcsolva';

  @override
  String get tlsFragmentFirstByte => 'Első bájt';

  @override
  String get tlsFragmentSni => 'Kiszolgálónév (SNI)';

  @override
  String get tlsFragmentFirstByteHint =>
      'Az első bájtnál osztja ketté a TLS-fejlécet (0x16)';

  @override
  String get tlsFragmentSniHint =>
      'Több TCP-csomagra osztja a kiszolgálónevet (SNI)';

  @override
  String get tlsFragmentRecord => 'TLS-rekord';

  @override
  String get tlsFragmentRecordHint =>
      'Két TLS-rekordra osztja a kiszolgálónevet (SNI)';

  @override
  String get tlsFragmentOffHint => 'Normál TLS-kapcsolat';

  @override
  String get sectionBypass => 'Mozilla settings';

  @override
  String get sharedRelay => 'Megosztott átjátszó';

  @override
  String get sharedRelayHint =>
      'Az alkalmazás megosztott átjátszóinak használata, ha a Mozilla blokkolja a régiót. Az engedélyezett saját átjátszó elsőbbséget élvez.';

  @override
  String get personalRelay => 'Saját átjátszó';

  @override
  String get apiRelay => 'Közvetítő szerver';

  @override
  String get apiRelayUse => 'A továbbítószerver használata';

  @override
  String get apiRelayHint =>
      'Saját Cloudflare Worker, vagy relay.php a saját tárhelyén.\nCsak akkor használatos, ha a Mozilla közvetlenül nem válaszol: a bejelentkezés, a fiókok és a szerverlista megy rajta keresztül, a VPN-forgalom nem.';

  @override
  String get upstreamProxy => 'Felsőbb szintű proxy';

  @override
  String get upstreamProxyOn => 'A felsőbb szintű proxy be van kapcsolva';

  @override
  String get upstreamProxyAddress => 'Proxy címe';

  @override
  String get upstreamProxyPort => 'Port';

  @override
  String get upstreamProxyHint =>
      'A Mozillához vezető kapcsolat ezen a proxyn megy át, azokhoz a hálózatokhoz, amelyek letiltják vagy lassítják a Mozillát.\nHa a proxy ezen az eszközön fut, hagyja ki a VPN-ből.';

  @override
  String get upstreamProxyInvalid =>
      'Adja meg a proxy címét, például 127.0.0.1.';

  @override
  String get upstreamProxyInvalidPort =>
      'Adjon meg egy portot 1 és 65535 között.';

  @override
  String get upstreamProxyOwn =>
      'Ez az alkalmazás saját proxyja. Adjon meg egy másikat.';

  @override
  String get apiRelayInvalid => 'https:// címnek kell lennie.';

  @override
  String get listenAddress => 'Proxyhozzáférés';

  @override
  String get listenLocal => '127.0.0.1 · csak ez az eszköz';

  @override
  String get listenAll => '0.0.0.0 · minden hálózat (LAN)';

  @override
  String get proxyUsername => 'Proxy-felhasználónév';

  @override
  String get proxyPassword => 'Proxyjelszó';

  @override
  String get proxyLoginHint =>
      'Az alkalmazásoknak ezekkel kell bejelentkezniük. Hagyja mindkettőt üresen, ha nem kell bejelentkezés.';

  @override
  String get loginBothOrNone =>
      'Töltse ki mindkettőt, vagy hagyja üresen mindkettőt.';

  @override
  String get proxyLogin => 'Proxyhitelesítés';

  @override
  String get idleSleep => 'Alvás tétlenség után';

  @override
  String get sleepNever => 'Soha';

  @override
  String sleepMinutes(int count) {
    return '$count perc';
  }

  @override
  String get sleepHour => '1 óra';

  @override
  String get showPublicIp => 'Nyilvános IP megjelenítése';

  @override
  String get speedInNotification => 'Sebesség megjelenítése az értesítésben';

  @override
  String get showAppModeSwitch => 'Gyors VPN-módváltás';

  @override
  String get liveTraffic => 'Aktuális sebesség';

  @override
  String get totalTraffic => 'Teljes forgalom';

  @override
  String get verboseLogs => 'Részletes naplók';

  @override
  String get webDashboard => 'Webes vezérlőpult';

  @override
  String get webDashboardOpen => 'Megnyitás';

  @override
  String get webDashboardHint => 'Speciális beállítások és további eszközök';

  @override
  String numberInvalid(int min, int max) {
    return 'Adjon meg egy számot $min és $max között';
  }

  @override
  String get notifySwitchedTitle => 'Fiókváltás';

  @override
  String notifySwitchedBody(String name) {
    return 'Aktív fiók: $name.';
  }

  @override
  String get notifySignInTitle => 'Bejelentkezés szükséges';

  @override
  String get notifySignInBody =>
      'Egy fiókba újra be kell jelentkezni a Fiókok oldalon.';

  @override
  String get navAbout => 'Névjegy';

  @override
  String get appVersionLabel => 'Alkalmazás verziója';

  @override
  String get coreVersionLabel => 'Magprogram verziója';

  @override
  String get checkUpdates => 'Frissítések keresése';

  @override
  String get checkingUpdates => 'Keresés…';

  @override
  String get upToDate => 'A legújabb verziót használja.';

  @override
  String updateAvailable(String version) {
    return 'Elérhető a(z) $version verzió.';
  }

  @override
  String updateRequired(String version) {
    return 'Frissíts a(z) $version verzióra. Ez a frissítés szükséges.';
  }

  @override
  String get download => 'Letöltés';

  @override
  String updateCheckFailed(String error) {
    return 'Nem sikerült frissítéseket keresni: $error';
  }

  @override
  String get updateCheckNoNetwork =>
      'A BlueGate nem érhető el. Ellenőrizze az internetkapcsolatot, és próbálja újra.';

  @override
  String get updateNow => 'Frissítés';

  @override
  String updateDownloading(String version) {
    return 'A(z) $version verzió letöltése…';
  }

  @override
  String updateReady(String version) {
    return 'A(z) $version verzió készen áll a telepítésre.';
  }

  @override
  String updateInstalling(String version) {
    return 'A(z) $version verzió telepítése. Az alkalmazás bezárul, majd újra megnyílik.';
  }

  @override
  String updateFailed(String version) {
    return 'Nem sikerült frissíteni a(z) $version verzióra.';
  }

  @override
  String updateDone(String version) {
    return 'Frissítve a(z) $version verzióra.';
  }

  @override
  String updateRolledBack(String version) {
    return 'A(z) $version verzióra frissítés nem fejeződött be, ezért az alkalmazás visszaállt az előző verzióra.';
  }

  @override
  String get tapToConnect => 'Kattintson a csatlakozáshoz';

  @override
  String get tapToDisconnect => 'Kattintson a kapcsolat bontásához';

  @override
  String get startOnBoot => 'Indítás rendszerindításkor';

  @override
  String get connectOnStartup => 'Csatlakozás rendszerindításkor';

  @override
  String get autostartShowsWindow => 'Az alkalmazás ablakának megjelenítése';

  @override
  String get proxyServiceActive => 'A proxyszolgáltatás aktív';

  @override
  String get navHome => 'Kezdőlap';

  @override
  String get groupApp => 'Alkalmazás';

  @override
  String get groupNetwork => 'Hálózat';

  @override
  String get stateOff => 'Nincs csatlakozva';

  @override
  String get tapToConnectPhone => 'Koppintson a csatlakozáshoz';

  @override
  String get tapToDisconnectPhone => 'Koppintson a kapcsolat bontásához';

  @override
  String get tapToConnectTv => 'Nyomja meg az OK gombot a csatlakozáshoz';

  @override
  String get tapToDisconnectTv =>
      'Nyomja meg az OK gombot a kapcsolat bontásához';

  @override
  String lanAddress(String address) {
    return 'LAN $address';
  }

  @override
  String get recommendedLocation => 'Ajánlott helyszín';

  @override
  String dataLeftOf(String limit) {
    return '/ $limit';
  }

  @override
  String get homeLocation => 'Helyszín';

  @override
  String get connectedTo => 'Csatlakozva ide:';

  @override
  String get vpnNotAllowed =>
      'A VPN-hez az Ön engedélye szükséges. Koppintson újra a gombra, és engedélyezze.';

  @override
  String get dataUsedTitle => 'Felhasznált adat';

  @override
  String get monthlyData => 'Adat';

  @override
  String get bypassApps => 'Alkalmazásonkénti proxy';

  @override
  String get appClipboardImport => 'Importálás a vágólapról';

  @override
  String get appClipboardExport => 'Exportálás a vágólapra';

  @override
  String get appClipboardUnavailable => 'Nem sikerült elérni a vágólapot.';

  @override
  String get appClipboardNoMatches =>
      'Egyetlen telepített alkalmazás sem egyezik a vágólapon lévő csomagnevekkel.';

  @override
  String get appClipboardMerge => 'Egyesítés';

  @override
  String get appClipboardReplace => 'Csere';

  @override
  String appClipboardImportPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count telepített alkalmazás egyezik. Hozzáadja őket a jelenlegi kijelöléshez, vagy lecseréli a kijelölést?',
    );
    return '$_temp0';
  }

  @override
  String appClipboardImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alkalmazás importálva.',
    );
    return '$_temp0';
  }

  @override
  String appClipboardExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count csomagnév másolva.',
    );
    return '$_temp0';
  }

  @override
  String get connectRetrying =>
      'Nem sikerült csatlakozni. Ellenőrizze az internetet.';

  @override
  String get failUnreachable =>
      'Nem sikerült elérni a Mozilla szervereit. Próbáljon másik internetkapcsolatot.';

  @override
  String get failUpstreamProxy =>
      'Nem sikerült elérni a Mozillát a felsőbb szintű proxyn keresztül. Ellenőrizze, hogy fut-e.';

  @override
  String get failInsideVpn =>
      'Ez az internet már egy VPN-en keresztül megy. Kapcsolja ki.';

  @override
  String get failRefused =>
      'A Mozilla szervere elutasította a kapcsolatot. Próbálja újra néhány perc múlva.';

  @override
  String get failLocationRefused =>
      'Ez az ország nem érhető el a fiókja számára. Válasszon másik országot.';

  @override
  String get useRecommendedLocation => 'Az ajánlott helyszín használata';

  @override
  String exitMismatch(String exit, String chosen) {
    return 'Ezt választotta: $chosen, de az IP-címe ezt mutatja: $exit.';
  }

  @override
  String get failSignIn =>
      'A fiók bejelentkezése lejárt. Jelentkezzen be újra a Fiókok oldalon.';

  @override
  String get failQuota =>
      'Az e havi adatkeret elfogyott. Adjon hozzá egy másik fiókot.';

  @override
  String get failNotEntitled =>
      'A Mozilla nem engedi, hogy ez a fiók használja a VPN-t. Adjon hozzá egy másik fiókot.';

  @override
  String get failRegion =>
      'A Mozilla nem nyújtja szolgáltatását az Ön országában.';

  @override
  String get failServer =>
      'A Mozilla szolgáltatásában átmeneti hiba van. Az alkalmazás magától újrapróbálja.';

  @override
  String get failNoAccount =>
      'Egyik fiók sem áll készen. Nyissa meg a Fiókok oldalt.';

  @override
  String get failTestSite =>
      'Csatlakozott a szerverhez, de az oldalak nem nyílnak meg. Próbáljon másik országot.';

  @override
  String get failOther => 'Nem sikerült csatlakozni. Próbálja újra.';

  @override
  String get failNoInternet =>
      'Nincs internet. Ellenőrizze a Wi-Fit vagy a mobiladatot.';

  @override
  String get waitingForNetwork => 'Várakozás az internetkapcsolatra…';

  @override
  String proxyStartFailed(String port) {
    return 'A proxy nem tudott elindulni a(z) $port porton. Válasszon másik portot.';
  }

  @override
  String get connectionSettings => 'Kapcsolati beállítások';

  @override
  String get appModeExclude => 'Kijelöltek VPN nélkül';

  @override
  String get appModeInclude => 'Csak a kijelöltek VPN-nel';

  @override
  String get appModeExcludeHint =>
      'A kijelölt alkalmazások közvetlenül csatlakoznak, nem a VPN-en át: például a külföldi címeket elutasító banki alkalmazások.';

  @override
  String get appModeIncludeHint =>
      'Csak a kijelölt alkalmazások mennek a VPN-en át; a többiek közvetlenül csatlakoznak.';

  @override
  String get modeAllApps => 'Minden alkalmazás';

  @override
  String get modeAllAppsHint => 'Minden alkalmazás a VPN-en megy';

  @override
  String get modeSelectedApps => 'Kiválasztott alkalmazások';

  @override
  String get modeSelectedAppsHint => 'Csak a kiválasztott alkalmazások';

  @override
  String selectedAppsCount(String count) {
    return 'Kiválasztott alkalmazások  $count';
  }

  @override
  String get allTrafficThroughVpn => 'A telefon teljes forgalma a VPN-en megy.';

  @override
  String fromRegionList(String region) {
    return 'Javasolt: szerepel a(z) $region listán';
  }

  @override
  String get modeProxy => 'Proxy';

  @override
  String get connectionMode => 'Kapcsolati mód';

  @override
  String get modeProxyHint =>
      'Csak a proxy használatára beállított alkalmazások mennek rajta át.';

  @override
  String get modeSystemProxyHint =>
      'A Windows és a legtöbb alkalmazás a proxyn át megy.';

  @override
  String get modeSystemProxyHintOther =>
      'A böngészők és a legtöbb alkalmazás a proxyn át megy.';

  @override
  String get suggestedApps => 'Javasolt alkalmazások';

  @override
  String get showSystemApps => 'Rendszeralkalmazások megjelenítése';

  @override
  String suggestedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count javasolt alkalmazás kijelölve',
      one: '1 javasolt alkalmazás kijelölve',
      zero: 'A javasolt alkalmazások már ki vannak jelölve',
    );
    return '$_temp0';
  }

  @override
  String get autoSection => 'Automatikus';

  @override
  String get locationsSection => 'Helyszínek';

  @override
  String get dnsSummaryOk => 'A titkosított DNS működik';

  @override
  String dnsSummaryFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nevet nem sikerült feloldani',
      one: '1 nevet nem sikerült feloldani',
    );
    return '$_temp0';
  }

  @override
  String dnsVia(String server) {
    return 'ezen át: $server';
  }

  @override
  String dnsSummaryDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'A hálózat DNS-e $count névre szűrő címet adott vissza. Ezeknél az alkalmazás nem használja ezt a DNS-t.',
      one: 'A hálózat DNS-e 1 névre szűrő címet adott vissza. Ennél az alkalmazás nem használja ezt a DNS-t.',
    );
    return '$_temp0';
  }

  @override
  String get dnsAnswer => 'Válasz:';

  @override
  String get dnsNetworkAnswer => 'Hálózati DNS:';

  @override
  String get dnsFiltered => 'szűrt';

  @override
  String get rulesSyntaxTitle => 'Soronként egy szabály';

  @override
  String get ruleDomain => 'Az oldal és aldomainjei';

  @override
  String get ruleFull => 'Pontosan ez a név';

  @override
  String get ruleKeyword => 'A szót tartalmazó nevek';

  @override
  String get ruleGeosite => 'Egy címke oldalai a geo-fájlokban';

  @override
  String get ruleGeoip => 'Egy ország címei a geo-fájlokban';

  @override
  String get ruleIp => 'Egy cím vagy hálózat';

  @override
  String get modeVpn => 'VPN';

  @override
  String get modeProxyOnly => 'Csak proxy';

  @override
  String get noNetwork =>
      'Nincs internetkapcsolat. Kapcsolja be a Wi-Fit vagy a mobiladatot.';

  @override
  String get blockAds => 'Hirdetések tiltása';

  @override
  String systemProxyTakenBy(String address) {
    return 'Egy másik program a rendszerproxyt erre állította: $address, így a forgalom nem a VPN-en megy.';
  }

  @override
  String get systemProxyTakenOff =>
      'Egy másik program kikapcsolta a rendszerproxyt, így a forgalom nem a VPN-en megy.';

  @override
  String get setSystemProxyAgain => 'Beállítás újra';

  @override
  String get modeTun => 'TUN';

  @override
  String modeTunHint(String os) {
    return 'A $os teljes forgalma a VPN-en át megy.';
  }

  @override
  String get osWindows => 'Windows';

  @override
  String get osLinux => 'Linux';

  @override
  String get osMacos => 'macOS';

  @override
  String get tunInstallWaiting =>
      'Várakozás az engedélyre a TUN-szolgáltatás telepítéséhez…';

  @override
  String get tunInstallCancelled =>
      'A TUN módhoz egyszer rendszergazdai engedély kell. Az engedély nem érkezett meg, ezért a mód nem változott.';

  @override
  String tunInstallFailed(String error) {
    return 'A TUN-szolgáltatás telepítése nem sikerült: $error';
  }

  @override
  String get tunStarting => 'A TUN mód indul…';

  @override
  String get tunFailed => 'A TUN mód nem indult el. Újrapróbálkozás…';

  @override
  String get tunLost => 'A TUN mód váratlanul leállt. Újrapróbálkozás…';

  @override
  String get tunNotRunning => 'A TUN-szolgáltatás nem fut. Újrapróbálkozás…';

  @override
  String get tunMissing => 'A TUN-szolgáltatás nincs telepítve.';

  @override
  String get tunOutdated =>
      'A TUN-szolgáltatás régebbi, mint ez az alkalmazás. A TUN mód használatához telepítse újra.';

  @override
  String get tunAppOutdated =>
      'A TUN-szolgáltatás újabb, mint ez az alkalmazás. A TUN mód használatához frissítse az alkalmazást.';

  @override
  String get tunBusy =>
      'Az BlueGate VPN egy másik példánya használja a TUN módot.';

  @override
  String get tunNoDriver =>
      'A rendszer TUN-illesztőprogramja nem érhető el. Indítsa újra a számítógépet, és próbálja újra.';

  @override
  String get tunInstall => 'Telepítés';

  @override
  String get tunInstallAgain => 'Újratelepítés';

  @override
  String get trayTunMode => 'TUN mód (minden alkalmazás)';

  @override
  String get removeTunService => 'A TUN-szolgáltatás eltávolítása';

  @override
  String get removeTunServiceHint =>
      'Eltávolítja a rendszerszolgáltatást, amelyet a TUN mód használ. A TUN újbóli választása újra telepíti.';

  @override
  String get tunServiceRemoved => 'A TUN-szolgáltatás eltávolítva.';

  @override
  String get tunInstallPrompt =>
      'Az BlueGate VPN telepíteni szeretné a TUN mód szolgáltatását.';

  @override
  String get tunRemovePrompt =>
      'Az BlueGate VPN el szeretné távolítani a TUN mód szolgáltatását.';

  @override
  String tunRemoveFailed(String error) {
    return 'A TUN-szolgáltatás eltávolítása nem sikerült: $error';
  }

  @override
  String get sectionTun => 'TUN-beállítások';

  @override
  String get tunPrograms => 'VPN-t megkerülő programok';

  @override
  String get tunProgramsHint =>
      'Közvetlenül csatlakoznak, nem a Mozillán át. Csak VPN nélkül is működő programokhoz.';

  @override
  String get tunProgramsEmpty => 'Még nincs program.';

  @override
  String get addProgram => 'Program hozzáadása';

  @override
  String get programFiles => 'Programok';

  @override
  String get tunProgramAll => 'Teljes forgalom';

  @override
  String get tunProgramAllHint => 'A teljes program közvetlenül csatlakozik.';

  @override
  String get tunProgramUdp => 'Csak UDP';

  @override
  String get tunProgramUdpHint =>
      'Csak az UDP-je csatlakozik közvetlenül; a többi a VPN-en át megy.';

  @override
  String get udpNoticeSetting => 'Értesítés letiltott UDP-ről';

  @override
  String udpNoticeBody(String program) {
    return 'A(z) $program UDP-forgalma nem megy át a VPN-en.';
  }

  @override
  String get dontShowAgain => 'Ne mutassa többé';

  @override
  String get addRunningProgram => 'A futó programok közül';

  @override
  String get addProgramFile => 'Fájl kiválasztása…';

  @override
  String get addProgramName => 'Név beírása…';

  @override
  String get programNameHint =>
      'Egy program fájlneve, például steam.exe; a * bármilyen szöveget jelent (a steam* az összes Steam-program).';

  @override
  String get runningProgramsEmpty => 'Más program nem fut.';

  @override
  String get tabLog => 'Napló';

  @override
  String get tabConnections => 'Kapcsolatok';

  @override
  String get connectionsEmpty => 'Még nincs kapcsolat.';

  @override
  String connectionsOpen(int count) {
    return '$count nyitott';
  }

  @override
  String get connTime => 'Idő';

  @override
  String get connRoute => 'Szabály';

  @override
  String get connDestination => 'Cél';

  @override
  String get connInbound => 'Bejövő';

  @override
  String get connProtocol => 'Protokoll';

  @override
  String get connColumns => 'Oszlopok';

  @override
  String get connTraffic => 'Forgalom';

  @override
  String get connDuration => 'Időtartam';

  @override
  String get connRouteVpn => 'Proxy';

  @override
  String get connRouteDirect => 'Közvetlen';

  @override
  String get connRouteBlocked => 'Letiltva';

  @override
  String get connRoutePort => 'Port elutasítva';

  @override
  String get connRouteFailed => 'Sikertelen';

  @override
  String get testRelay => 'Átjátszó ellenőrzése';

  @override
  String get relayTestTitle => 'Átjátszó állapotvizsgálata';

  @override
  String get relayTestHint =>
      'Csak az átjátszót ellenőrzi. Nem küld Mozilla-kérést vagy fiókadatokat.';

  @override
  String get relayTestPassed => 'Az átjátszó kész';

  @override
  String get relayTestFailed => 'Az átjátszó állapota nem igazolható';

  @override
  String get relayTestCopy => 'Jelentés másolása';

  @override
  String get relayTestInterrupted =>
      'A teszt a teljes eredmény beérkezése előtt véget ért.';

  @override
  String get warp => 'WARP';

  @override
  String get warpHint =>
      'Ha a hálózata blokkolja a Mozillát, a kapcsolat a Cloudflare WARP-ján keresztül megy.';

  @override
  String get warpUnavailable => 'Ez a verzió nem tartalmazza a WARP-ot.';

  @override
  String get warpServer => 'WARP-szerver';

  @override
  String get warpSitesSee => 'Amit az oldalak látnak';

  @override
  String get warpLog => 'WARP-napló';

  @override
  String get warpHelped => 'WARP-on keresztül csatlakozva';

  @override
  String get warpNetwork => 'Az Ön hálózata';

  @override
  String get warpTest => 'WARP tesztelése';

  @override
  String get warpTesting => 'Tesztelés…';

  @override
  String get warpTestFailed => 'Nem működött';

  @override
  String get connRouteWarp => 'WARP';

  @override
  String get warpExit => 'A WARP saját kijárata';

  @override
  String get warpLogCopy => 'Napló másolása';

  @override
  String get warpLogClear => 'Napló törlése';

  @override
  String get warpPath => 'A kapcsolat útja';

  @override
  String get warpOnlyWarnTitle => 'Csak WARP legyen?';

  @override
  String get warpOnlyWarn =>
      'A Mozilla nem lesz használatban, és minden kapcsolat WARP-on át megy. Biztos?';

  @override
  String get warpOnlyConfirm => 'Bekapcsolás';

  @override
  String get failWarp => 'A WARP utat keres a csatlakozáshoz. Kérjük, várjon.';

  @override
  String get upstreamProxyTest => 'Teszt';

  @override
  String get upstreamProxyWorks => 'A proxy működik';

  @override
  String get upstreamProxyNoAnswer =>
      'Ezen a proxyn át nem jött válasz. Ellenőrizze a címet, a portot és a belépési adatokat.';

  @override
  String get warpMode => 'WARP mód';

  @override
  String get warpModeAuto => 'Automatikus';

  @override
  String get warpModeAutoHint =>
      'Először közvetlenül a Mozillához csatlakozik, ha az nem sikerül, WARP-on át.';

  @override
  String get warpModeAlways => 'Mindig WARP-on át';

  @override
  String get warpModeAlwaysHint =>
      'A Mozillához vezető kapcsolat mindig WARP-on át megy.';

  @override
  String get warpModeOnly => 'Csak WARP';

  @override
  String get warpModeOnlyHint =>
      'A Mozilla kimarad, és minden WARP-on át megy.';

  @override
  String get warpModeOff => 'Ki';

  @override
  String get warpModeOffHint => 'A WARP nincs használatban.';

  @override
  String get failWarpGaveUp => 'A WARP nem tudott csatlakozni. Próbálja újra.';

  @override
  String get resetSettings => 'Beállítások visszaállítása';

  @override
  String get resetSettingsText =>
      'Biztosan vissza szeretne térni az alapértelmezett beállításokhoz?';

  @override
  String get reset => 'Visszaállítás';

  @override
  String get resetSettingsDone => 'A beállítások visszaálltak';

  @override
  String get navProfiles => 'Profiles';

  @override
  String get engineMozilla => 'Mozilla';

  @override
  String get engineBlueGate => 'BlueGate';

  @override
  String get profilesEmpty => 'No profiles yet';

  @override
  String get profilesEmptyHint =>
      'Add a profile link or a subscription to connect with BlueGate.';

  @override
  String get addProfile => 'Add profile';

  @override
  String get addSubscription => 'Add subscription';

  @override
  String get profileLinksHint =>
      'Paste profile links, one per line (vless://, vmess://, trojan://, ss://)';

  @override
  String get subscriptionName => 'Name';

  @override
  String get subscriptionUrl => 'Subscription URL (https)';

  @override
  String get testAllProfiles => 'Test all';

  @override
  String get updateSubscription => 'Update';

  @override
  String get deleteProfile => 'Delete profile';

  @override
  String get deleteSubscription => 'Delete subscription';

  @override
  String get copyProfileLink => 'Copy link';

  @override
  String get invalidProfileLink => 'That is not a usable profile link.';

  @override
  String profilesAdded(int count) {
    return '$count profiles added';
  }

  @override
  String get profilesSearchHint => 'Search profiles';

  @override
  String subscriptionProfileCount(int count) {
    return '$count profiles';
  }

  @override
  String subscriptionUpdated(String date) {
    return 'Updated $date';
  }

  @override
  String get subscriptionNeverUpdated => 'Not updated yet';

  @override
  String get noProfileSelected => 'Choose a profile first.';

  @override
  String get profilePing => 'Ping';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get profileName => 'Name';

  @override
  String get profileLink => 'Profile link';

  @override
  String get profilesManual => 'My profiles';

  @override
  String get licenseTitle => 'BlueGate license';

  @override
  String get licenseActivate => 'Activate license';

  @override
  String get licenseCodeLabel => 'License code';

  @override
  String get licenseCodeHint => 'BG-XXXX-XXXX-XXXX-XXXX';

  @override
  String get licenseHint =>
      'Enter the code from the BlueGateShop bot to bring in your configs.';

  @override
  String get licenseActive => 'Active';

  @override
  String get licenseInactive => 'Inactive';

  @override
  String licenseExpiry(String date) {
    return 'Expires $date';
  }

  @override
  String get licenseNoExpiry => 'No expiry';

  @override
  String licenseQuota(String used, String total) {
    return '$used of $total';
  }

  @override
  String get licenseUnlimited => 'Unlimited';

  @override
  String licenseDevices(int count, int cap) {
    return '$count of $cap devices';
  }

  @override
  String get licenseRefresh => 'Refresh configs';

  @override
  String get licenseDeactivate => 'Deactivate this device';

  @override
  String get licenseDeactivateConfirm =>
      'Deactivate the license on this device? Its configs will be removed.';

  @override
  String get licenseActivated => 'License activated';

  @override
  String get licenseRefreshed => 'Configs updated';

  @override
  String get licenseErrInvalid => 'That license code is not valid.';

  @override
  String get licenseErrRevoked => 'This license was revoked. Contact support.';

  @override
  String get licenseErrExpired =>
      'Your subscription has expired. Renew it in the shop to reconnect.';

  @override
  String get licenseErrDepleted =>
      'Your traffic is used up. Renew or add traffic in the shop.';

  @override
  String get licenseErrDisabled =>
      'This subscription is disabled. Contact support.';

  @override
  String get licenseErrDeviceLimit =>
      'Device limit reached. Remove a device from the bot or panel, then try again.';

  @override
  String get licenseErrRate => 'Too many tries. Wait a bit and try again.';

  @override
  String get licenseErrUpstream =>
      'The shop could not fetch your configs right now. Try again soon.';

  @override
  String get licenseErrBusy => 'The shop is busy. Try again in a moment.';

  @override
  String get licenseErrUnauthorized =>
      'This device is no longer authorized. Activate the license again.';

  @override
  String get licenseErrNetwork =>
      'No connection to the shop. Check your internet and try again.';

  @override
  String get licenseErrUnknown => 'Something went wrong. Try again.';

  @override
  String get licenseErrUpgradeRequired =>
      'This app version is too old. Update BlueGate VPN from the original source you installed it from, then open it again. Your license and personal data are kept.';

  @override
  String licenseErrUpgradeRequiredMin(String version) {
    return 'This app version is too old - version $version or newer is required. Update BlueGate VPN from the original source you installed it from, then open it again. Your license and personal data are kept.';
  }

  @override
  String get xraySettings => 'BlueGate settings';

  @override
  String get xrayRouting => 'Routing';

  @override
  String get xrayRoutingGlobal => 'Global';

  @override
  String get xrayRoutingBypassLan => 'Bypass LAN';

  @override
  String get xrayRoutingBypassCnIr => 'Bypass China/Iran';

  @override
  String get xrayRemoteDns => 'Remote DNS';

  @override
  String get xrayRemoteDnsHint =>
      'Empty = default (1.1.1.1, 8.8.8.8). IP, hostname, or https:// DoH URL';

  @override
  String get xrayRemoteDnsInvalid => 'That DNS server is not usable.';

  @override
  String get xraySniffing => 'Sniffing';

  @override
  String get xraySniffingHint =>
      'Read the real destination from the traffic (needed for bypass rules).';

  @override
  String get xrayMux => 'Mux';

  @override
  String get xrayMuxHint => 'Multiplex connections over one link.';

  @override
  String get profilesSort => 'Sort';

  @override
  String get profilesSortNone => 'Default';

  @override
  String get profilesSortName => 'Name';

  @override
  String get profilesSortDelay => 'Delay';

  @override
  String get profilesFilterAll => 'All';

  @override
  String get profilesSelect => 'Select';

  @override
  String profilesSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get profilesTestSelected => 'Test selected';

  @override
  String get profilesDeleteSelected => 'Delete selected';

  @override
  String get subscriptionAutoUpdate => 'Subscription auto-update';

  @override
  String get subscriptionAutoUpdateOff => 'Off';

  @override
  String subscriptionAutoUpdateHours(int hours) {
    return '${hours}h';
  }

  @override
  String get scanQr => 'Scan QR';

  @override
  String get showQr => 'Show QR';

  @override
  String get qrScanFailed => 'No usable profile in that QR code.';

  @override
  String get licenseStorefrontHint =>
      'Get BlueGate configs ready to use — no links to copy or update by hand.';

  @override
  String get licenseBenefitAuto => 'Configs update automatically';

  @override
  String get licenseBenefitQuota => 'Quota and expiry always in view';

  @override
  String get licenseBenefitOneTap => 'One-tap connect';

  @override
  String get licenseBenefitDevices => 'Works on up to 3 devices';

  @override
  String get licenseFreeTrial => 'Free trial';

  @override
  String get licenseBuy => 'Buy subscription';

  @override
  String get licenseHaveCode => 'I have a code';

  @override
  String get licenseRenew => 'Renew';

  @override
  String get licenseRenewSoon =>
      'Your subscription is ending soon. Renew now to stay connected.';

  @override
  String get licenseQuotaAlmost =>
      'Your traffic is almost used up. Renew or add traffic to stay connected.';

  @override
  String get licenseBotOpenFailed => 'Could not open the bot. Try again.';

  @override
  String get licenseHomeTrial => 'Free trial';

  @override
  String get licenseHomeTrialHint => 'BlueGate · get configs from the bot';

  @override
  String get licenseHomeRenewHint => 'renew soon';

  @override
  String get telegramChannel => 'Telegram channel';

  @override
  String get importFromClipboard => 'Import from clipboard';

  @override
  String get clipboardEmpty =>
      'The clipboard is empty. Copy a subscription link or config links first.';

  @override
  String get clipboardIncompatible =>
      'Nothing importable in the clipboard. Copy a subscription link or config links first.';

  @override
  String importReport(int added, int skipped) {
    return '$added added, $skipped skipped';
  }

  @override
  String get licenseErrServer =>
      'The shop server answered unexpectedly. Try again later, or contact support.';

  @override
  String get addBlueGateLicense => 'Add BlueGate license';

  @override
  String get newProfile => 'New profile';

  @override
  String get duplicateProfile => 'Duplicate';

  @override
  String profileCopyName(String name) {
    return '$name copy';
  }

  @override
  String get editorProtocol => 'Protocol';

  @override
  String get editorSectionProtocol => 'Protocol';

  @override
  String get editorSectionBasic => 'Basic';

  @override
  String get editorSectionNetwork => 'Network';

  @override
  String get editorSectionSecurity => 'Security';

  @override
  String get editorAddress => 'Address';

  @override
  String get editorPort => 'Port';

  @override
  String get editorUuid => 'UUID';

  @override
  String get editorUsername => 'Username';

  @override
  String get editorEncryption => 'Encryption';

  @override
  String get editorFlow => 'Flow';

  @override
  String get editorMethod => 'Method';

  @override
  String get editorAlterId => 'Alter ID';

  @override
  String get editorVmessSecurity => 'Security cipher';

  @override
  String get editorTransport => 'Transport';

  @override
  String get editorHost => 'Host';

  @override
  String get editorPath => 'Path';

  @override
  String get editorServiceName => 'Service name';

  @override
  String get editorMode => 'Mode';

  @override
  String get editorHeaderType => 'Header type';

  @override
  String get editorSeed => 'Seed';

  @override
  String get editorSecurity => 'Security';

  @override
  String get editorSni => 'SNI';

  @override
  String get editorAlpn => 'ALPN';

  @override
  String get editorFingerprint => 'Fingerprint';

  @override
  String get editorAllowInsecure => 'Allow insecure';

  @override
  String get editorCipherSuites => 'Cipher suites';

  @override
  String get editorPublicKey => 'Public key';

  @override
  String get editorShortId => 'Short ID';

  @override
  String get editorSpiderX => 'Spider X';

  @override
  String get editorEch => 'ECH config list';

  @override
  String get editorPlugin => 'Plugin';

  @override
  String get editorCustomJson => 'Outbound JSON';

  @override
  String get editorErrorAddress => 'Enter the server address.';

  @override
  String get editorErrorRemarks => 'Enter the profile name.';

  @override
  String get editorErrorSecurity => 'Choose the stream security.';

  @override
  String get editorErrorPort => 'Enter a port between 1 and 65535.';

  @override
  String get editorErrorCredential => 'Enter the UUID or password.';

  @override
  String get editorErrorMethod => 'Enter the encryption method.';

  @override
  String get editorErrorAlterId => 'Alter ID cannot be negative.';

  @override
  String get editorErrorPublicKey => 'Reality needs a public key.';

  @override
  String get editorErrorJson => 'Enter valid outbound JSON with a protocol.';

  @override
  String get editorDialMode => 'Dial mode';

  @override
  String get editorTcpUserTimeout => 'TCP user timeout (ms)';

  @override
  String get editorTargetStrategy => 'Target strategy';

  @override
  String get editorBrowserDialer => 'Browser dialer';

  @override
  String get editorFinalMask => 'Final mask (JSON)';

  @override
  String get editorCurvePreferences => 'Curve preferences';

  @override
  String get editorSessionResumption => 'Session resumption';

  @override
  String get editorVerifyPeerCertByName => 'Verify peer cert by name';

  @override
  String get editorPinnedCA256 => 'Pinned CA SHA-256';

  @override
  String get editorErrorFinalMask => 'Final mask must be valid JSON.';

  @override
  String get editorErrorTcpUserTimeout =>
      'TCP user timeout cannot be negative.';

  @override
  String licenseDaysLeft(int days) {
    return '$days days left';
  }

  @override
  String licenseRemaining(String amount) {
    return '$amount remaining';
  }

  @override
  String get licenseExpiredTitle => 'Subscription expired';

  @override
  String get unsavedChangesTitle => 'Unsaved changes';

  @override
  String get unsavedChangesBody => 'You have unsaved changes. Discard them?';

  @override
  String get discardChanges => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get linkPreview => 'Link preview';

  @override
  String get linkPreviewInvalid =>
      'Complete the required fields to preview the link.';

  @override
  String get addCustomJsonProfile => 'Custom JSON profile';

  @override
  String get subscriptionSettings => 'Subscription settings';

  @override
  String get subscriptionEnabled => 'Enabled';

  @override
  String get subscriptionDisabled => 'Disabled';

  @override
  String get subscriptionFilter => 'Name filter (regex)';

  @override
  String get subscriptionFilterHint =>
      'Only configs whose name matches stay after an update';

  @override
  String get subscriptionUserAgent => 'Custom User-Agent';

  @override
  String get subscriptionHeaders => 'Custom headers';

  @override
  String get subscriptionHeadersHint =>
      'One header per line: Name: value. Sent only to this subscription link';

  @override
  String get subscriptionAutoTest => 'Test automatically after update';

  @override
  String get subscriptionOverrideAddress => 'Override server address';

  @override
  String get subscriptionOverridePort => 'Override port';

  @override
  String get subscriptionOverrideWarning =>
      'Warning: this changes the address or port of every config in this subscription. A wrong value breaks the connection.';

  @override
  String subscriptionOverridePreview(String from, String to) {
    return 'Preview: $from → $to';
  }

  @override
  String subscriptionUsage(String used, String total) {
    return '$used of $total';
  }

  @override
  String subscriptionExpires(String date) {
    return 'Expires $date';
  }

  @override
  String get subscriptionExpired => 'Expired';

  @override
  String get subscriptionInvalidFilter => 'That filter pattern is not valid.';

  @override
  String get subscriptionInvalidHeaders => 'Those headers are not valid.';

  @override
  String get subscriptionAutoUpdateDefault => 'Global default';

  @override
  String get licenseAutoRefresh => 'BlueGate auto-refresh';

  @override
  String get licenseAutoRefreshEveryOpen => 'Every open';

  @override
  String get licenseAutoTest => 'Test automatically after refresh';

  @override
  String get policyGroups => 'Policy groups';

  @override
  String get policyGroupAdd => 'New policy group';

  @override
  String get policyGroupName => 'Group name';

  @override
  String get policyAutoFailover => 'Auto failover';

  @override
  String get policyAutoFailoverHint =>
      'All BlueGate configs run as one group; a dead config switches automatically.';

  @override
  String policyMembers(int count) {
    return '$count configs';
  }

  @override
  String get policyGroupNeedsTwo => 'Pick at least two profiles.';

  @override
  String get policyGroupsAndChains => 'Groups & chains';

  @override
  String get proxyChainAdd => 'New proxy chain';

  @override
  String get proxyChainName => 'Chain name';

  @override
  String get proxyChainHint =>
      'Traffic goes through these in order; tap to add, arrows to reorder.';

  @override
  String get proxyChainNeedsTwo => 'Pick at least two profiles.';

  @override
  String get loginTitle => 'Sign in to BlueGate';

  @override
  String get loginHint =>
      'Sign in with Telegram to activate your free trial, or enter a license code.';

  @override
  String get loginTelegram => 'Sign in with Telegram';

  @override
  String get loginLicenseCode => 'Sign in with License Code';

  @override
  String get loginWaiting => 'Waiting for approval in the bot…';

  @override
  String get loginRejected => 'Sign-in was rejected in the bot.';

  @override
  String get loginExpired => 'The sign-in request expired. Try again.';

  @override
  String get loginTrialUsed =>
      'Your free trial was already used. Buy a subscription to continue.';

  @override
  String get loginTrialDisabled =>
      'Free trials are off right now. Buy a subscription or enter a code.';

  @override
  String get lockedTitle => 'Locked';

  @override
  String get lockedHint =>
      'This area needs an active license with access. Your data is kept.';

  @override
  String get licenseTrial => 'Free trial';

  @override
  String get licenseSwitch => 'Switch license';

  @override
  String get licenseCurrent => 'Current';

  @override
  String get backupPassphraseTitle => 'Backup passphrase';

  @override
  String get backupPassphraseHint =>
      'At least 12 characters. Anyone with this file and passphrase can use these accounts. If you lose the passphrase, the backup cannot be opened.';

  @override
  String get backupPassphraseConfirm => 'Repeat passphrase';

  @override
  String get backupPassphraseMismatch =>
      'Passphrases do not match or are too short.';

  @override
  String get backupLegacyWarning =>
      'This is an old unencrypted backup. Anyone with this file can use these accounts.';

  @override
  String get navPsiphon => 'Psiphon';

  @override
  String get enginePsiphon => 'Psiphon';

  @override
  String get psiphonRoute => 'Útvonal';

  @override
  String get psiphonRoutePsiphon => 'Psiphon';

  @override
  String get psiphonRouteWarpPsiphon => 'WARP -> Psiphon';

  @override
  String get psiphonRoutePsiphonWarp => 'Psiphon -> WARP';

  @override
  String get psiphonStartCountry => 'Psiphon induló ország';

  @override
  String psiphonFinalWarpExit(String country) {
    return 'Végső WARP kilépés: $country';
  }

  @override
  String get psiphonWarpCountryAuto => 'WARP ország: automatikus';

  @override
  String get psiphonReverseProtocolNote =>
      'A Psiphon → WARP MASQUE-réteg protokollt igényel; MASQUE-ra váltottunk.';

  @override
  String get psiphonCountry => 'Ország';

  @override
  String get psiphonAutomaticHint =>
      'A Psiphon választja ki helyetted a kilépési országot.';

  @override
  String get psiphonCountryUnavailable => 'Most nem érhető el';

  @override
  String get psiphonExitBadge => 'Kilépés';

  @override
  String psiphonActualExit(String country) {
    return 'Tényleges kilépés: $country';
  }

  @override
  String get psiphonNoCountries => 'Még nincsenek országok';

  @override
  String get psiphonNoCountriesHint =>
      'Csatlakozz egyszer, és az elérhető országok itt jelennek meg.';

  @override
  String get psiphonProtocol => 'Protokoll';

  @override
  String get psiphonConnect => 'Csatlakozás';

  @override
  String get psiphonDetailQueued => 'Waiting to start…';

  @override
  String get psiphonDetailStopping => 'Stopping the previous connection…';

  @override
  String get psiphonDetailStarting => 'Starting the engine…';

  @override
  String get psiphonDetailScanning => 'Scanning for a server…';

  @override
  String get psiphonDetailHandshake => 'Handshaking…';

  @override
  String get psiphonDetailExitLoc => 'Looking for the chosen exit country…';

  @override
  String get psiphonDetailProbing => 'Testing the connection…';

  @override
  String get psiphonDetailRollingBack =>
      'That did not work; returning to the previous settings…';

  @override
  String get psiphonDetailCancelling => 'Cancelling…';

  @override
  String get psiphonCancelled => 'Cancelled.';

  @override
  String get psiphonDisconnect => 'Leválasztás';

  @override
  String get psiphonAdvanced => 'Speciális beállítások';

  @override
  String get psiphonUdpNote =>
      'Psiphon útvonalakon csak a DNS használ UDP-t; a többi UDP (hívások, játékok, QUIC) blokkolva van, és soha nem megy közvetlenül.';

  @override
  String get psiphonErrorBusy => 'Már fut egy másik Psiphon-művelet.';

  @override
  String get psiphonErrorConnected => 'E művelet előtt válassz le.';

  @override
  String get psiphonErrorEngineMissing =>
      'A Psiphon-motor nincs ebben a verzióban.';

  @override
  String get psiphonErrorConfig => 'A Psiphon-konfiguráció nem érhető el.';

  @override
  String get psiphonErrorProbe =>
      'A kapcsolat nem vitt forgalmat. Próbálj másik országot vagy protokollt.';

  @override
  String get psiphonErrorStart => 'A kapcsolati motor nem tudott elindulni.';

  @override
  String get psiphonErrorGeneric => 'Valami hiba történt. Próbáld újra.';

  @override
  String get psiphonPencilCommon => 'Általános';

  @override
  String get psiphonPencilScan => 'Szkennelési mód';

  @override
  String get psiphonScanTurbo => 'Turbo';

  @override
  String get psiphonValueBalanced => 'Kiegyensúlyozott';

  @override
  String get psiphonScanThorough => 'Alapos';

  @override
  String get psiphonScanVerified => 'Ellenőrzött';

  @override
  String get psiphonScanIronclad => 'Páncélozott';

  @override
  String get psiphonPencilObfuscation => 'Obfuszkáció';

  @override
  String get psiphonValueAuto => 'Auto';

  @override
  String get psiphonValueOff => 'Ki';

  @override
  String get psiphonObfuscationLight => 'Enyhe';

  @override
  String get psiphonObfuscationFirewall => 'Tűzfal';

  @override
  String get psiphonObfuscationGfw => 'GFW';

  @override
  String get psiphonObfuscationAggressive => 'Agresszív';

  @override
  String get psiphonPencilIpVersion => 'IP-verzió';

  @override
  String get psiphonIpBoth => 'IPv4 + IPv6';

  @override
  String get psiphonPencilDns => 'DNS az alagútban';

  @override
  String get psiphonPencilDnsHint =>
      'Legfeljebb 4 IP-cím, vesszővel elválasztva. Üres: alapértelmezett.';

  @override
  String get psiphonPencilExitCountry => 'WARP kilépő ország';

  @override
  String get psiphonPencilExitHint =>
      'A WARP kilépési ország automatikusan választódik.';

  @override
  String get psiphonPencilQuickReconnect => 'Gyors újracsatlakozás';

  @override
  String get psiphonPencilQuickReconnectHint =>
      'Szakadás után gyors újracsatlakozás.';

  @override
  String get psiphonPencilReconnectDelay =>
      'Újracsatlakozási késleltetés (másodperc)';

  @override
  String get psiphonPencilZeroDefault => '0 vagy üres: alapértelmezett.';

  @override
  String get psiphonPencilTransport => 'Szállítás';

  @override
  String get psiphonPencilEndpoint => 'Endpoint';

  @override
  String get psiphonPencilOuterEndpoint => 'Külső endpoint';

  @override
  String get psiphonPencilInnerEndpoint => 'Belső endpoint';

  @override
  String get psiphonPencilEndpointHint => 'IP:port. Üres: automatikus.';

  @override
  String get psiphonPencilSni => 'SNI';

  @override
  String get psiphonPencilSniHint =>
      'Előbeállítás vagy hosztnév, pl. example.com.';

  @override
  String get psiphonPencilFragment => 'TLS-töredezettség';

  @override
  String get psiphonPencilFragmentSize => 'Töredék mérete (bájt)';

  @override
  String get psiphonPencilFragmentDelay => 'Töredék késleltetése (ms)';

  @override
  String get psiphonPencilEch => 'ECH';

  @override
  String get psiphonPencilOpener => 'Opener';

  @override
  String get psiphonPencilKeepalive => 'Keepalive (másodperc)';

  @override
  String get psiphonPencilNat64 => 'NAT64';

  @override
  String get psiphonPencilNat64Custom => 'Országlista';

  @override
  String get psiphonPencilNat64Hint =>
      'Országkódok vesszővel elválasztva, pl. DE, NL.';

  @override
  String get psiphonPencilConnection => 'Kapcsolat';

  @override
  String get psiphonConnectionCdn => 'CDN';

  @override
  String get psiphonConnectionDirect => 'Közvetlen';

  @override
  String get psiphonPencilCdnSets => 'CDN-készletek';

  @override
  String get psiphonPencilCdnHint => 'Válassz legalább egyet.';

  @override
  String get psiphonPencilReadyTimeout => 'Készültségi időkorlát (másodperc)';

  @override
  String get psiphonPencilReadyTimeoutHint =>
      '10 és 600 között. Alapértelmezett: 180.';

  @override
  String psiphonPencilResetProtocol(String protocol) {
    return '$protocol visszaállítása';
  }

  @override
  String get psiphonPencilResetAll => 'Minden haladó beállítás visszaállítása';

  @override
  String get psiphonPencilResetProtocolBody =>
      'Ennek a protokollnak a haladó beállításai alapértelmezetté válnak. Semmi nem mentődik, amíg meg nem nyomod a Mentést.';

  @override
  String get psiphonPencilResetAllBody =>
      'Minden haladó beállítás alapértelmezetté válik. Az útvonal, a protokoll és az ország marad. Semmi nem mentődik, amíg meg nem nyomod a Mentést.';

  @override
  String get psiphonPencilSaved => 'Haladó beállítások mentve.';

  @override
  String get psiphonPencilSavedLive =>
      'Mentve és alkalmazva. Az új beállítások átengedték a forgalmat, így maradnak.';

  @override
  String get psiphonPencilRolledBack =>
      'A korábbi beállításaid vannak továbbra is használatban.';

  @override
  String get psiphonPencilErrorDns =>
      'Adj meg legfeljebb 4 érvényes DNS IP-címet.';

  @override
  String get psiphonPencilErrorReconnectDelay =>
      'Az újracsatlakozási késleltetés 0 és 120 másodperc között legyen.';

  @override
  String get psiphonPencilErrorEndpoint =>
      'Add meg az endpointot IP:port formában, vagy hagyd üresen.';

  @override
  String get psiphonPencilErrorEndpointsDiffer =>
      'A külső és belső endpointnak különböznie kell.';

  @override
  String get psiphonPencilErrorSni =>
      'Adj meg előbeállítást vagy érvényes hosztnevet az SNI-hez.';

  @override
  String get psiphonPencilErrorFragmentSize =>
      'A töredék mérete 0 és 512 között legyen.';

  @override
  String get psiphonPencilErrorFragmentDelay =>
      'A töredék késleltetése 0 és 1000 ms között legyen.';

  @override
  String get psiphonPencilErrorKeepalive =>
      'A keepalive 0 és 120 másodperc között legyen.';

  @override
  String get psiphonPencilErrorNat64 =>
      'Add meg az országkódokat vesszővel elválasztva, pl. DE, NL.';

  @override
  String get psiphonPencilErrorCdnSets => 'Válassz legalább egy CDN-készletet.';

  @override
  String get psiphonPencilErrorReadyTimeout =>
      'A készültségi időkorlát 10 és 600 másodperc között legyen.';

  @override
  String get psiphonErrorInvalidSettings =>
      'Néhány beállítás érvénytelen. Ellenőrizd őket, és próbáld újra.';

  @override
  String get psiphonActions => 'Actions';

  @override
  String get psiphonRenewKey => 'New WARP key';

  @override
  String get psiphonRenewKeyHint =>
      'Registers a fresh WARP identity. The key is never shown.';

  @override
  String get psiphonRenewConfirmTitle => 'Get a new WARP key?';

  @override
  String get psiphonRenewConfirmBody =>
      'Your current WARP identity is replaced only after the new one registers successfully. Stay disconnected while it runs.';

  @override
  String get psiphonRenewDone => 'New WARP key is ready.';

  @override
  String get psiphonRenewFailed =>
      'Could not get a new WARP key. Your old key still works.';

  @override
  String get psiphonScanEndpoints => 'Scan endpoints';

  @override
  String get psiphonScanHint =>
      'A motor maga keresi meg a legjobb endpointot, és automatikusan elmenti. Néhány percig is eltarthat.';

  @override
  String get psiphonScanStart => 'Start scan';

  @override
  String get psiphonScanCancel => 'Cancel scan';

  @override
  String psiphonScanRunning(String elapsed) {
    return 'Keresés… $elapsed';
  }

  @override
  String psiphonScanFound(String elapsed) {
    return 'Endpoint megtalálva és elmentve ($elapsed).';
  }

  @override
  String psiphonScanNotFound(String elapsed) {
    return 'Nem található endpoint ($elapsed). Az előző endpoint megmarad.';
  }

  @override
  String get psiphonScanCancelled =>
      'A keresés megszakítva. Az előző endpoint megmarad.';

  @override
  String get psiphonScanFailed => 'The scan could not finish.';

  @override
  String get psiphonActionsDisconnectedOnly =>
      'Disconnect before using these actions.';

  @override
  String get psiphonCatalogConfig => 'Konfiguráció';

  @override
  String get psiphonCatalogHint =>
      'A szolgáltatója adja. A módosításai minden konfigurációhoz külön mentődnek.';

  @override
  String get psiphonCatalogEdited => 'Módosítva';

  @override
  String get psiphonCatalogResetProtocolBody =>
      'Ennek a protokollnak a beállításai visszaállnak a kapott konfigurációra. Semmi sem mentődik, amíg a Mentésre nem koppint.';

  @override
  String get psiphonCatalogResetAllBody =>
      'Minden beállítás visszaáll a kapott konfigurációra, az útvonalat, a protokollt és az országot is beleértve. Semmi sem mentődik, amíg a Mentésre nem koppint.';

  @override
  String get psiphonSettings => 'Psiphon-beállítások';

  @override
  String psiphonConnectedTo(String country) {
    return 'Csatlakozva: $country';
  }

  @override
  String get psiphonCountryWarpOnly => 'Csak WARP útvonalon nem használatos.';

  @override
  String get psiphonErrorExitUnavailable =>
      'The requested WARP country was not found on this network. Try WARP + Psiphon for that country.';

  @override
  String get sniSpoofing => 'SNI Spoofing';

  @override
  String get sniSpoofingDirect => 'Direct';

  @override
  String get sniSpoofingOn => 'Direct + SNI Spoofing';

  @override
  String get sniSpoofingFallback => 'SNI Spoofing failed; connected normally';

  @override
  String get sniSpoofingUnsupportedMacos => 'Not available on macOS';

  @override
  String get sniSpoofingUnsupportedKernel => 'Needs kernel 4.19 or newer';

  @override
  String get sniSpoofingUnsupportedWindows => 'Needs Windows 11 (64-bit)';

  @override
  String get sniSpoofingWindowsAdmin =>
      'Run as Administrator for the reliable method';

  @override
  String get sniSpoofingUnsupported => 'Not available on this platform';

  @override
  String get groupConnectionNetwork => 'Connection & network';

  @override
  String get groupAppAdvanced => 'App & advanced';

  @override
  String get mozillaSettingsSubtitle =>
      'These settings only affect the Mozilla connection.';

  @override
  String get settingsStatusOn => 'On';

  @override
  String get settingsStatusOff => 'Off';

  @override
  String get settingsStatusAuto => 'Auto';

  @override
  String get settingsGeneralSubtitle => 'Language, theme and app behavior';

  @override
  String get settingsServersSubtitle => 'Mozilla server locations';

  @override
  String get settingsProfilesSubtitle => 'BlueGate and personal profiles';

  @override
  String get settingsAccountsSubtitle => 'Accounts and licenses';

  @override
  String get settingsConnectionSubtitle => 'Connection mode and local proxy';

  @override
  String get settingsRoutingSubtitle => 'Choose what goes through the VPN';

  @override
  String get settingsDnsSubtitle => 'Name resolution inside the tunnel';

  @override
  String get settingsTunSubtitle => 'Programs that skip the VPN';

  @override
  String get settingsUsageSubtitle => 'Traffic used by the app';

  @override
  String get settingsWarpSubtitle => 'Alternate route to Mozilla';

  @override
  String get settingsRelaySubtitle => 'Reach Mozilla through a relay';

  @override
  String get settingsFragmentSubtitle => 'Split the first TLS handshake';

  @override
  String get settingsUpstreamProxySubtitle =>
      'Send Mozilla traffic through a proxy';

  @override
  String get settingsLogsSubtitle => 'Connection and app messages';

  @override
  String get settingsAboutSubtitle => 'Version and app information';

  @override
  String get settingsAdvancedSubtitle =>
      'Ports, dashboard and technical options';

  @override
  String get settingsResetSubtitle => 'Restore the default settings';

  @override
  String get licenseAccesses => 'Plan access';

  @override
  String get accessBlueGate => 'BlueGate configs';

  @override
  String get accessMozilla => 'Mozilla';

  @override
  String get accessPsiphon => 'Psiphon / WARP';

  @override
  String get accessPersonal => 'Personal profiles';

  @override
  String get accessDecoy => 'SNI Spoofing';

  @override
  String get accessCatalog => 'Admin catalog';

  @override
  String get accessNotInPlan => 'Not included in your plan. Your data is kept.';

  @override
  String get licenseDevicesTitle => 'Active devices';

  @override
  String get licenseDeviceCurrent => 'This device';

  @override
  String get licenseDeviceRemove => 'Remove device';

  @override
  String get licenseDeviceRemoveConfirm =>
      'Remove this device? It will lose access until it signs in again.';

  @override
  String get licenseDeviceRemoved => 'Device removed';

  @override
  String get licenseDevicesEmpty => 'No device list yet. Refresh to load it.';

  @override
  String get deviceLimitRemoveHint =>
      'Remove an old device, then sign in again.';
}
