// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Azerbaijani (`az`).
class AppLocalizationsAz extends AppLocalizations {
  AppLocalizationsAz([String locale = 'az']) : super(locale);

  @override
  String get appTitle => 'BlueGate VPN';

  @override
  String get navOverview => 'İcmal';

  @override
  String get navAccounts => 'Hesablar';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get stateConnected => 'Qoşulub';

  @override
  String get stateConnecting => 'Qoşulur…';

  @override
  String get stateDisconnecting => 'Bağlantı kəsilir…';

  @override
  String get stateWaiting => 'Gözləyir';

  @override
  String get waitingForAccount =>
      'Qoşulmaq üçün Hesablar səhifəsində Firefox Account əlavə edin.';

  @override
  String get waitingForEnabledAccount =>
      'Bütün hesablar söndürülüb. Hesablar səhifəsində birini yandırın.';

  @override
  String get stateError => 'Xəta';

  @override
  String get stateUnknown => 'Naməlum';

  @override
  String get restartProxy => 'Proksini yenidən başlat';

  @override
  String copied(String value) {
    return '$value kopyalandı';
  }

  @override
  String get activeAccount => 'Aktiv hesab';

  @override
  String get noActiveAccount => 'Aktiv hesab yoxdur';

  @override
  String get quotaNotRead => 'Trafik hələ yoxlanılmayıb';

  @override
  String get unlimited => 'Limitsiz';

  @override
  String usedOf(String used, String limit) {
    return '$used / $limit istifadə olunub';
  }

  @override
  String resets(String date) {
    return '$date tarixində sıfırlanır';
  }

  @override
  String switchAt(int percent) {
    return '$percent%-də hesab dəyişir';
  }

  @override
  String get publicIp => 'Xarici IP';

  @override
  String get testConnection => 'Bağlantını yoxla';

  @override
  String get testing => 'Yoxlanılır…';

  @override
  String get testFailed => 'Uğursuz';

  @override
  String milliseconds(int value) {
    return '$value ms';
  }

  @override
  String get justNow => 'indicə';

  @override
  String minutesAgo(int n) {
    return '$n dəq əvvəl';
  }

  @override
  String hoursAgo(int n) {
    return '$n saat əvvəl';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün əvvəl',
    );
    return '$_temp0';
  }

  @override
  String atTime(String time) {
    return 'saat $time';
  }

  @override
  String durationDays(int d, int h) {
    return '${d}g ${h}s';
  }

  @override
  String durationHours(int h, int m) {
    return '${h}s ${m}dəq';
  }

  @override
  String durationMinutes(int m, int s) {
    return '${m}dəq ${s}san';
  }

  @override
  String durationSeconds(int s) {
    return '${s}san';
  }

  @override
  String accountsGuide(String size) {
    return 'Hər Firefox Account-un ayda $size trafiki var. Bir neçə hesab əlavə edə bilərsiniz: biri bitəndə tətbiq özü növbətiyə keçir.';
  }

  @override
  String get accountsGuideUnlimited =>
      'Firefox hesablarının hal-hazırda limitsiz trafiki var.';

  @override
  String accountsOrderNote(int percent) {
    return 'Bu siyahının sırası ilə: hər hesab $percent%-dək, sonuncu isə datası bitənədək.';
  }

  @override
  String get addAccount => 'Hesab əlavə et';

  @override
  String lowQuotaNotice(String size) {
    return 'Bu hesabın trafiki bitmək üzrədir. Daha bir hesab əlavə etsəniz, $size əlavə trafikiniz olacaq.';
  }

  @override
  String get noAccounts => 'Hələ hesab yoxdur';

  @override
  String get noAccountsHint => 'Qoşulmaq üçün Firefox Account əlavə edin.';

  @override
  String get delayTestFailed =>
      'Serverlərin gecikməsi ölçülə bilmədi. İnterneti yoxlayın.';

  @override
  String get delayFromLastTest => 'Əvvəlki testdən';

  @override
  String get createAccountTitle => 'Firefox Account hesabınız yoxdur?';

  @override
  String get createAccountHint =>
      'accounts.firefox.com saytında pulsuz hesab yaradın, sonra qayıdıb «Hesab əlavə et» düyməsini basın.';

  @override
  String get moveUp => 'Yuxarı';

  @override
  String get moveDown => 'Aşağı';

  @override
  String get statusActive => 'Aktiv';

  @override
  String get statusReady => 'Hazır';

  @override
  String get statusNeedsSignIn => 'Giriş lazımdır';

  @override
  String get statusReserved => 'Ehtiyatda';

  @override
  String get statusUnavailable => 'Əlçatmaz';

  @override
  String statusUnavailableUntil(String date) {
    return '$date tarixinədək əlçatmaz';
  }

  @override
  String get statusDisabled => 'Deaktiv';

  @override
  String get statusEnabled => 'Aktiv';

  @override
  String get useNow => 'İndi istifadə et';

  @override
  String get signInAgain => 'Yenidən daxil ol';

  @override
  String reasonQuotaThreshold(int percent) {
    return 'Bu hesabın həcmi $percent%-ə çatdı və növbəti hesab aktivləşdi.';
  }

  @override
  String get reasonQuotaExhausted =>
      'Bu ayın trafiki bitib; aylıq sıfırlamadan sonra yenidən istifadə olunur.';

  @override
  String get reasonSignInRequired =>
      'Bu hesabdan istifadə etmək üçün yenidən daxil olun.';

  @override
  String get reasonSignInConfirm =>
      'Mozilla girişin təsdiqini istəyir: «Yenidən daxil ol» düyməsini basın (yalnız kod lazımdır).';

  @override
  String reasonSignInFailed(String detail) {
    return 'Avtomatik giriş alınmadı ($detail). Yenidən daxil olun.';
  }

  @override
  String reasonSignInWait(String time) {
    return 'Son avtomatik giriş qısa müddət sonra işləməyi dayandırdı; növbəti cəhd saat $time-dadır.';
  }

  @override
  String reasonSignInRetry(String detail, String time) {
    return 'Avtomatik giriş başa çatmadı ($detail); saat $time-da yenidən cəhd ediləcək.';
  }

  @override
  String get reasonNotEntitled =>
      'Mozilla bu hesabı qəbul etmədi; sonra yenidən cəhd ediləcək.';

  @override
  String get more => 'Daha çox';

  @override
  String get refreshQuota => 'Trafiki yenilə';

  @override
  String get remove => 'Sil';

  @override
  String get removeTitle => 'Hesab silinsin?';

  @override
  String removeBody(String name) {
    return '$name və onun saxlanmış giriş məlumatları bu kompüterdən silinəcək. Sonra yenidən əlavə edə bilərsiniz.';
  }

  @override
  String get unlimitedQuota => 'Limitsiz trafik';

  @override
  String get signInTitle => 'Giriş';

  @override
  String get signInIntro => 'Firefox Account ilə daxil olun.';

  @override
  String get email => 'E-poçt';

  @override
  String get emailInvalid => 'Hesabın e-poçt ünvanını daxil edin';

  @override
  String get password => 'Parol';

  @override
  String get passwordEmpty => 'Parolu daxil edin';

  @override
  String get show => 'Göstər';

  @override
  String get hide => 'Gizlət';

  @override
  String get signIn => 'Daxil ol';

  @override
  String get continueLabel => 'Davam et';

  @override
  String get done => 'Hazır';

  @override
  String get close => 'Bağla';

  @override
  String get noBrowserTitle => 'Bu cihazda brauzer yoxdur';

  @override
  String get noBrowserText =>
      'Bu ünvanı telefonunuzda və ya kompüterinizdə açın:';

  @override
  String get cancel => 'Ləğv et';

  @override
  String get back => 'Back';

  @override
  String get tryAgain => 'Yenidən cəhd et';

  @override
  String get signingIn => 'Daxil olunur…';

  @override
  String get accountReady => 'Hesab hazırdır';

  @override
  String get accountReadyHint => 'Hesablar siyahısının sonuna əlavə olundu.';

  @override
  String get captchaLabel => 'Şəkildəki simvollar';

  @override
  String get codeLabel => 'Kod';

  @override
  String get captchaBroken => 'CAPTCHA şəkli göstərilə bilmədi.';

  @override
  String stepEmailCode(String email) {
    return 'Mozilla $email ünvanına kod göndərdi. Onu buraya daxil edin.';
  }

  @override
  String get stepTotp => 'Autentifikator tətbiqindəki kodu daxil edin.';

  @override
  String stepUnblockCode(String email) {
    return 'Mozilla bu girişi şübhəli hesab etdi və $email ünvanına blokdan çıxarma kodu göndərdi. Onu buraya daxil edin.';
  }

  @override
  String get stepCaptcha => 'Şəkildəki simvolları yazın.';

  @override
  String stepEmailLink(String email) {
    return 'Mozilla-nın $email ünvanına göndərdiyi təsdiq linkini açın. Sonra hər şey avtomatik davam edəcək.';
  }

  @override
  String get signInFailed => 'Hesab əlavə olunmadı.';

  @override
  String get signInCancelled => 'Giriş ləğv edildi.';

  @override
  String get signInNoAccount => 'Bu e-poçtla Firefox Account yoxdur.';

  @override
  String get signInNoAccountHint =>
      'E-poçtu yoxlayın və ya bu e-poçtla Mozilla saytında pulsuz Firefox Account yaradın, onu poçt qutunuzdan təsdiqləyin, sonra buraya əlavə edin.';

  @override
  String get createAccountButton => 'Firefox Account yarat';

  @override
  String get signInWrongPassword => 'Şifrə səhvdir.';

  @override
  String get signInNoPassword =>
      'Bu hesabın şifrəsi yoxdur: Google və ya Apple ilə giriş vasitəsilə yaradılıb. Şifrə təyin edin, sonra onunla burada daxil olun.';

  @override
  String get setPasswordButton => 'Şifrə təyin et';

  @override
  String get signInTooManyAttempts =>
      'Çox cəhd edildi. Bir az gözləyin və yenidən cəhd edin.';

  @override
  String get signInUnblockRejected =>
      'Blokdan çıxarma kodu qəbul olunmadı. Mozilla-nın son məktubundakı kodu istifadə edin.';

  @override
  String get signInWrongCode =>
      'Kod səhvdir və ya vaxtı keçib. Mozilla-nın son məktubundakı kodu istifadə edin; yeni kod göndəriləndə köhnəsi işləmir.';

  @override
  String get signInWrongTotp =>
      'Kod səhvdir. Autentifikator tətbiqinin indi göstərdiyi kodu daxil edin.';

  @override
  String get signInTooManyCodes =>
      'Çox səhv kod daxil edildi. Girişə yenidən başlayın.';

  @override
  String get signInTimedOut => 'Giriş çox uzun çəkdi. Yenidən başlayın.';

  @override
  String get signInNetwork =>
      'Mozilla-ya qoşulmaq mümkün olmadı. İnterneti yoxlayın və yenidən cəhd edin.';

  @override
  String get signInDns =>
      'DNS cavab vermədi. Ayarlarda sistem DNS-ini yandırın və ya ayarları sıfırlayın.';

  @override
  String get coreConnecting => 'Nüvəyə qoşulur…';

  @override
  String get coreLost => 'Nüvə ilə əlaqə kəsildi. Yenidən cəhd edilir…';

  @override
  String get cantReachCore => 'Nüvəyə qoşulmaq mümkün deyil';

  @override
  String get startingCore => 'Nüvə işə salınır…';

  @override
  String get retry => 'Yenidən cəhd et';

  @override
  String errNoCore(String path) {
    return 'Nüvə proqramı tətbiqin yanında tapılmadı ($path).';
  }

  @override
  String errCoreExited(String detail) {
    return 'Nüvə dayandı: $detail';
  }

  @override
  String get errNotAnswering => 'Nüvə cavab vermir.';

  @override
  String get errRefused =>
      'Nüvə tətbiqi qəbul etmədi; ola bilsin ki, o, tətbiqin başqa nüsxəsinə aiddir.';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsNoMatch => 'Heç nə tapılmadı';

  @override
  String get sectionGeneral => 'Ümumi';

  @override
  String get language => 'Dil';

  @override
  String get languageSystem => 'Sistem dili';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Açıq';

  @override
  String get themeDark => 'Tünd';

  @override
  String get closeBehavior => 'Pəncərə bağlananda';

  @override
  String get closeAsk => 'Hər dəfə soruş';

  @override
  String get closeTray => 'Saatın yanında gizlət';

  @override
  String get closeQuit => 'Tətbiqdən çıx';

  @override
  String get sectionConnection => 'Bağlantı';

  @override
  String get localProxy => 'Lokal proksi';

  @override
  String get systemProxy => 'Sistem proksisi';

  @override
  String get sectionRouting => 'Marşrutlaşdırma';

  @override
  String get routingDirect => 'Yerli saytlar üçün birbaşa bağlantı';

  @override
  String get routingDirectHint =>
      'Seçilmiş ölkənin saytları və IP-ləri VPN-dən keçmir: daha sürətli açılır və trafikə qənaət olunur.';

  @override
  String get region => 'Ölkə';

  @override
  String get regionIr => 'İran';

  @override
  String get regionCn => 'Çin';

  @override
  String get regionRu => 'Rusiya';

  @override
  String get regionAf => 'Əfqanıstan';

  @override
  String get regionTr => 'Türkiyə';

  @override
  String get regionId => 'İndoneziya';

  @override
  String get regionBr => 'Braziliya';

  @override
  String get regionNone => 'Heç biri';

  @override
  String get saved => 'Saxlanıldı';

  @override
  String get dataFolder => 'Məlumat qovluğu';

  @override
  String get openFolder => 'Qovluğu aç';

  @override
  String get unofficialNote =>
      'Qeyri-rəsmi tətbiq. Mozilla ilə əlaqəsi yoxdur.';

  @override
  String get closeTitle => 'Pəncərə bağlansın?';

  @override
  String get closeBody =>
      'Saatın yanında gizlədiləndə VPN qoşulu qalır. Tətbiqdən çıxanda isə VPN söndürülür.';

  @override
  String get rememberChoice => 'Seçimimi yadda saxla';

  @override
  String get minimizeToTray => 'Saatın yanında gizlət';

  @override
  String get quit => 'Çıx';

  @override
  String get trayOpen => 'Aç';

  @override
  String get trayQuit => 'Çıx';

  @override
  String get trayProxyOnly => 'Yalnız proksi xidməti';

  @override
  String get traySetSystemProxy => 'Sistem proksisini qur';

  @override
  String errPortInUse(String port) {
    return '$port portu başqa proqram tərəfindən istifadə olunur, buna görə tətbiq nüvəyə qoşula bilmir.';
  }

  @override
  String proxyPortInUse(String port) {
    return '$port portu başqa proqram tərəfindən istifadə olunur, buna görə proksi işə düşə bilmir.';
  }

  @override
  String get changePort => 'Portu dəyiş';

  @override
  String get portDialogTitle => 'Port seçin';

  @override
  String portDialogBody(String port) {
    return '$port portu məşğuldur. Aşağıda boş port təklif olunur; başqasını da yaza bilərsiniz.';
  }

  @override
  String get portChangeBody =>
      'Tətbiqlər bu porta qoşulur. 1024 ilə 65535 arasında bir port seçin.';

  @override
  String get portLabel => 'Port';

  @override
  String get portInvalid => '1024-dən 65535-ə qədər port daxil edin';

  @override
  String get portBusy => 'Bu port da məşğuldur';

  @override
  String get portInUse => 'Bu portdan başqa proqram istifadə edir';

  @override
  String get save => 'Saxla';

  @override
  String get proxyPort => 'Proksi portu';

  @override
  String get appPort => 'Tətbiq portu';

  @override
  String get welcomeTitle => 'Xoş gəlmisiniz';

  @override
  String get welcomeBody =>
      'Dilinizi və ölkənizi seçin. Ölkənizin saytları VPN olmadan birbaşa açılır: bu, daha sürətlidir və trafikə qənaət edir.';

  @override
  String get start => 'Başla';

  @override
  String routingSuggestTitle(String country) {
    return '$country saytları birbaşa açılsın?';
  }

  @override
  String routingSuggestBody(String country) {
    return '$country saytları və IP-ləri VPN olmadan birbaşa açılacaq. Bunu Marşrutlaşdırma bölməsində dəyişə bilərsiniz.';
  }

  @override
  String get yes => 'Bəli';

  @override
  String get notNow => 'İndi yox';

  @override
  String get navServers => 'Serverlər';

  @override
  String get navLogs => 'Loglar';

  @override
  String get realDelay => 'Real gecikmə';

  @override
  String noticePort(String port) {
    return 'Mozilla-nın proksisi $port portuna qoşulmur. Yalnız 80, 443, 8080 və 8443 portları VPN-dən keçir.';
  }

  @override
  String get noticeCommand => 'Bu bağlantı növü VPN-də dəstəklənmir.';

  @override
  String noticeTimes(int count, String time) {
    return '$count dəfə, sonuncu: $time';
  }

  @override
  String get dismiss => 'Bağla';

  @override
  String get modeRecommended => 'Tövsiyə olunan';

  @override
  String get modeFastest => 'Ən sürətli';

  @override
  String get modeRecommendedHint => 'Məkanı Mozilla sizin üçün seçir.';

  @override
  String get modeFastestHint => 'Hər qoşulanda ən az gecikməli məkan seçilir.';

  @override
  String get testDelay => 'Real gecikməni yoxla';

  @override
  String get testingDelay => 'Yoxlanılır… bu bir dəqiqə çəkə bilər';

  @override
  String get search => 'Axtar';

  @override
  String get noAnswer => 'Cavab yoxdur';

  @override
  String get noLocationAnswered =>
      'Serverlər bu internetdə bloklanıb. Əsas səhifədə qoşulma düyməsinə basın; tətbiq bloku keçməyin yolunu özü tapacaq. Sonra yenidən yoxlayın.';

  @override
  String get dataUsage => 'Məlumat istifadəsi';

  @override
  String get usageToday => 'Bu gün';

  @override
  String get usageYesterday => 'Dünən';

  @override
  String get usageNone => 'Hələ heç nə istifadə olunmayıb.';

  @override
  String get usageDown => 'Endirmə';

  @override
  String get usageUp => 'Yükləmə';

  @override
  String get usageVpn => 'VPN trafiki';

  @override
  String get usageDirect => 'Birbaşa trafik';

  @override
  String get usageReset => 'Məlumat istifadəsini sıfırla';

  @override
  String get usageResetTitle => 'Məlumat istifadəsini sıfırla';

  @override
  String get usageResetBody =>
      'Bütün günlərin istifadə statistikası silinəcək və bunu geri qaytarmaq mümkün deyil.';

  @override
  String get usageResetConfirm => 'Sıfırla';

  @override
  String get usageTotal => 'Cəmi';

  @override
  String get usageAll => 'Hamısı';

  @override
  String get usageWeek => 'Son 7 gün';

  @override
  String get usageMonth => 'Son 30 gün';

  @override
  String usagePage(int page, int pages) {
    return 'Səhifə $page / $pages';
  }

  @override
  String get usageNewer => 'Daha yeni günlər';

  @override
  String get usageOlder => 'Daha köhnə günlər';

  @override
  String delayProgress(int done, int total) {
    return '$total yerdən $done yoxlanıldı';
  }

  @override
  String get stopDelayTest => 'Dayandır';

  @override
  String testedAgo(String ago) {
    return 'Yoxlanıb: $ago';
  }

  @override
  String delaySummary(int answered, int total) {
    return '$total serverdən $answered cavab verdi';
  }

  @override
  String get noServers =>
      'Hələ server yoxdur. Nüvə Mozilla-ya qoşulandan sonra görünəcək.';

  @override
  String get levelAll => 'Hamısı';

  @override
  String get filter => 'Filtr';

  @override
  String get follow => 'Avtomatik sürüşdürmə';

  @override
  String get clear => 'Təmizlə';

  @override
  String get copyAll => 'Kopyala';

  @override
  String get logsCopied => 'Loglar kopyalandı';

  @override
  String get noLogs => 'Hələ log yoxdur.';

  @override
  String get sectionAccounts => 'Avtomatik hesab dəyişmə';

  @override
  String get switchThreshold => 'Hesab dəyişmə həddi';

  @override
  String get switchThresholdHint =>
      'Trafikin bu qədəri istifadə olunanda növbəti hesaba keçilir.';

  @override
  String get signInMethod => 'Giriş üsulu';

  @override
  String get signInMethodBrowser => 'Brauzerlə giriş';

  @override
  String get signInMethodApi => 'Birbaşa giriş';

  @override
  String get browserSignInBroken => 'Giriş səhifəsi açıla bilmədi.';

  @override
  String get browserSignInBlocked =>
      'Mozilla hesabın əlavə edilməsinin son addımını tamamlamadı (HTTP 406).';

  @override
  String get browserSignInFallback => 'E-poçt və şifrə ilə giriş';

  @override
  String get backupExport => 'Ehtiyat nüsxəni saxla';

  @override
  String get backupImport => 'Ehtiyat nüsxəni idxal et';

  @override
  String backupSaved(String name) {
    return 'Saxlanıldı: $name';
  }

  @override
  String get backupImportTitle => 'Bu hesablar əlavə edilsin?';

  @override
  String get backupAccountExists =>
      'Artıq əlavə edilib; girişi fayldan alınacaq';

  @override
  String get backupImportAction => 'Əlavə et';

  @override
  String backupImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hesab əlavə edildi',
    );
    return '$_temp0';
  }

  @override
  String get sectionDns => 'DNS';

  @override
  String get dnsPreset => 'DNS serverləri';

  @override
  String get dnsSystem => 'Sistem';

  @override
  String get dnsAuto => 'Avtomatik (Cloudflare, Google, Quad9)';

  @override
  String get dnsCustom => 'Fərdi';

  @override
  String get dnsCustomHint =>
      'Hər sətirdə bir: https://…/dns-query, tls://… və ya IP ünvanı.';

  @override
  String get dnsFallback => 'Lazım olsa sistem DNS-inə keç';

  @override
  String get testDns => 'DNS-i yoxla';

  @override
  String get transport => 'Protokol';

  @override
  String get transportH3 => 'HTTP/3 (QUIC)';

  @override
  String get ipVersion => 'IP versiyası';

  @override
  String get ipVersionAuto => 'Avtomatik (əvvəl IPv4, sonra IPv6)';

  @override
  String get ipVersionDual => 'Hər ikisi birlikdə (dual-stack)';

  @override
  String get ipVersionV6First => 'Əvvəl IPv6, sonra IPv4';

  @override
  String get ipVersionV4 => 'Yalnız IPv4';

  @override
  String get ipVersionV6 => 'Yalnız IPv6';

  @override
  String get tunMtu => 'MTU';

  @override
  String get tunMtuHint =>
      'VPN interfeysinin paket ölçüsü, 1280-dən 9000-ə qədər. Boş: avtomatik.';

  @override
  String get tunMtuInvalid => '1280-dən 9000-ə qədər rəqəm və ya boş';

  @override
  String get transportH2 => 'HTTP/2 (TCP)';

  @override
  String get transportH1 => 'HTTP/1.1 (TLS)';

  @override
  String get directRules => 'Birbaşa';

  @override
  String get directRulesHint =>
      'Bu siyahıdakı saytlar və ünvanlar VPN olmadan, birbaşa öz internetinizlə açılır. Seçdiyiniz ölkənin qaydaları artıq buradadır: sətir əlavə edə, dəyişə və ya silə bilərsiniz. Başqa ölkə seçmək onları həmin ölkənin qaydaları ilə əvəz edir.';

  @override
  String get restoreRegionRules => 'Ölkə qaydalarını bərpa et';

  @override
  String get blockRules => 'Blokla';

  @override
  String get blockRulesHint =>
      'Bu siyahıdakı saytlar və ünvanlar ümumiyyətlə açılmır — nə birbaşa, nə də VPN ilə: reklamlar və ya heç vaxt açılmasını istəmədiyiniz saytlar üçün.';

  @override
  String get rulesTitle => 'Qaydalar';

  @override
  String get ruleSyntaxTitle => 'Qayda necə yazılır';

  @override
  String get resolveDomains => 'IP qaydalarını domenlərə də tətbiq et';

  @override
  String get routingLists => 'Geo faylları';

  @override
  String get listSource => 'Siyahı mənbəyi';

  @override
  String get listSourceCustom => 'Əl ilə təyin edilib';

  @override
  String listsUpdatedAgo(String ago) {
    return 'Yeniləndi: $ago';
  }

  @override
  String get updateLists => 'Geo fayllarını yenilə';

  @override
  String get listsUpdated => 'Geo faylları yeniləndi.';

  @override
  String get testDestination => 'Marşrutu yoxla';

  @override
  String get destinationHint => 'Sayt adı, IP ünvanı və ya URL';

  @override
  String get check => 'Yoxla';

  @override
  String get routeDirect => 'Birbaşa qoşulur';

  @override
  String get routeProxy => 'VPN-dən keçir';

  @override
  String get routeBlock => 'Bloklanıb';

  @override
  String ruleMatched(String rule) {
    return 'Qayda: $rule';
  }

  @override
  String get portRefusedNote => 'Mozilla-nın proksisi bu porta qoşulmur.';

  @override
  String get sectionAdvanced => 'Əlavə';

  @override
  String get tlsFragment => 'TLS fraqmentasiyası';

  @override
  String get tlsFragmentAuto => 'Avtomatik';

  @override
  String get tlsFragmentAutoHint =>
      'Adi bağlantı alınmasa, başqa üsulları sınayır.';

  @override
  String get tlsFragmentOff => 'Söndürülüb';

  @override
  String get tlsFragmentFirstByte => 'Birinci bayt';

  @override
  String get tlsFragmentSni => 'Server adı (SNI)';

  @override
  String get tlsFragmentFirstByteHint =>
      'TLS başlığını birinci baytda bölür (0x16)';

  @override
  String get tlsFragmentSniHint =>
      'Server adını (SNI) bir neçə TCP paketinə bölür';

  @override
  String get tlsFragmentRecord => 'TLS qeydi';

  @override
  String get tlsFragmentRecordHint =>
      'Server adını (SNI) iki TLS qeydinə bölür';

  @override
  String get tlsFragmentOffHint => 'Adi TLS bağlantısı';

  @override
  String get sectionBypass => 'Mozilla settings';

  @override
  String get sharedRelay => 'Paylaşılan rele';

  @override
  String get sharedRelayHint =>
      'Mozilla regionunuzu bloklayarsa tətbiqin paylaşılan relelərindən istifadə edin. Aktiv şəxsi rele üstünlük təşkil edir.';

  @override
  String get personalRelay => 'Şəxsi rele';

  @override
  String get apiRelay => 'Relay serveri';

  @override
  String get apiRelayUse => 'Relay serverindən istifadə et';

  @override
  String get apiRelayHint =>
      'Öz Cloudflare Worker-iniz və ya öz hostinqinizdəki relay.php.\nYalnız Mozilla birbaşa cavab vermədikdə istifadə olunur: ondan giriş, hesablar və server siyahısı keçir, VPN trafiki yox.';

  @override
  String get upstreamProxy => 'Yuxarı proksi';

  @override
  String get upstreamProxyOn => 'Yuxarı proksi aktivdir';

  @override
  String get upstreamProxyAddress => 'Proksi ünvanı';

  @override
  String get upstreamProxyPort => 'Port';

  @override
  String get upstreamProxyHint =>
      'Mozilla ilə bağlantı bu proksidən keçir; Mozilla-nı bloklayan və ya yavaşladan şəbəkələr üçün.\nProksi bu cihazdadırsa, onu VPN-dən kənarda saxlayın.';

  @override
  String get upstreamProxyInvalid =>
      'Proksi ünvanını daxil edin, məsələn 127.0.0.1.';

  @override
  String get upstreamProxyInvalidPort => '1-dən 65535-ə qədər port daxil edin.';

  @override
  String get upstreamProxyOwn =>
      'Bu, tətbiqin öz proksisidir. Başqasını daxil edin.';

  @override
  String get apiRelayInvalid => 'https:// ünvanı olmalıdır.';

  @override
  String get listenAddress => 'Proksiyə kim qoşula bilər';

  @override
  String get listenLocal => '127.0.0.1 · yalnız bu cihaz';

  @override
  String get listenAll => '0.0.0.0 · bütün şəbəkələr (LAN)';

  @override
  String get proxyUsername => 'Proksi istifadəçi adı';

  @override
  String get proxyPassword => 'Proksi parolu';

  @override
  String get proxyLoginHint =>
      'Tətbiqlər proksiyə bu ad və parolla qoşulmalıdır. Parolsuz istifadə üçün hər ikisini boş qoyun.';

  @override
  String get loginBothOrNone =>
      'Hər ikisini doldurun və ya hər ikisini boş qoyun.';

  @override
  String get proxyLogin => 'Proksi adı və parolu';

  @override
  String get idleSleep => 'Trafik olmayanda yuxu rejimi';

  @override
  String get sleepNever => 'Heç vaxt';

  @override
  String sleepMinutes(int count) {
    return '$count dəqiqə';
  }

  @override
  String get sleepHour => '1 saat';

  @override
  String get showPublicIp => 'Xarici IP-ni göstər';

  @override
  String get speedInNotification => 'Bildirişdə sürəti göstər';

  @override
  String get showAppModeSwitch => 'Sürətli VPN rejimi dəyişimi';

  @override
  String get liveTraffic => 'Cari sürət';

  @override
  String get totalTraffic => 'Ümumi trafik';

  @override
  String get verboseLogs => 'Ətraflı loglar';

  @override
  String get webDashboard => 'Veb panel';

  @override
  String get webDashboardOpen => 'Aç';

  @override
  String get webDashboardHint => 'Qabaqcıl ayarlar və daha çox alət';

  @override
  String numberInvalid(int min, int max) {
    return '$min ilə $max arasında rəqəm daxil edin';
  }

  @override
  String get notifySwitchedTitle => 'Hesab dəyişdi';

  @override
  String notifySwitchedBody(String name) {
    return 'İndi $name istifadə olunur.';
  }

  @override
  String get notifySignInTitle => 'Giriş lazımdır';

  @override
  String get notifySignInBody =>
      'Hesablar səhifəsində bir hesaba yenidən daxil olmaq lazımdır.';

  @override
  String get navAbout => 'Haqqında';

  @override
  String get appVersionLabel => 'Tətbiq versiyası';

  @override
  String get coreVersionLabel => 'Nüvə versiyası';

  @override
  String get checkUpdates => 'Yeniləmələri yoxla';

  @override
  String get checkingUpdates => 'Yoxlanılır…';

  @override
  String get upToDate => 'Ən son versiyadan istifadə edirsiniz.';

  @override
  String updateAvailable(String version) {
    return '$version versiyası mövcuddur.';
  }

  @override
  String updateRequired(String version) {
    return 'Zəhmət olmasa $version versiyasına yeniləyin. Bu yeniləmə tələb olunur.';
  }

  @override
  String get download => 'Yüklə';

  @override
  String updateCheckFailed(String error) {
    return 'Yeniləmələri yoxlamaq mümkün olmadı: $error';
  }

  @override
  String get updateCheckNoNetwork =>
      'BlueGate-a qoşulmaq mümkün olmadı. İnternet bağlantınızı yoxlayın və yenidən cəhd edin.';

  @override
  String get updateNow => 'Yenilə';

  @override
  String updateDownloading(String version) {
    return '$version versiyası endirilir…';
  }

  @override
  String updateReady(String version) {
    return '$version versiyası quraşdırılmağa hazırdır.';
  }

  @override
  String updateInstalling(String version) {
    return '$version versiyası quraşdırılır. Tətbiq bağlanıb yenidən açılacaq.';
  }

  @override
  String updateFailed(String version) {
    return '$version versiyasına yeniləmək mümkün olmadı.';
  }

  @override
  String updateDone(String version) {
    return '$version versiyasına yeniləndi.';
  }

  @override
  String updateRolledBack(String version) {
    return '$version versiyasına yeniləmə başa çatmadı, ona görə tətbiq əvvəlki versiyaya qayıtdı.';
  }

  @override
  String get tapToConnect => 'Qoşulmaq üçün klikləyin';

  @override
  String get tapToDisconnect => 'Bağlantını kəsmək üçün klikləyin';

  @override
  String get startOnBoot => 'Sistem açılanda başlat';

  @override
  String get connectOnStartup => 'Açılışda avtomatik qoşul';

  @override
  String get autostartShowsWindow => 'Proqramın pəncərəsini göstər';

  @override
  String get proxyServiceActive => 'Proksi xidməti aktivdir';

  @override
  String get navHome => 'Ana səhifə';

  @override
  String get groupApp => 'Tətbiq';

  @override
  String get groupNetwork => 'Şəbəkə';

  @override
  String get stateOff => 'Qoşulmayıb';

  @override
  String get tapToConnectPhone => 'Qoşulmaq üçün toxunun';

  @override
  String get tapToDisconnectPhone => 'Bağlantını kəsmək üçün toxunun';

  @override
  String get tapToConnectTv => 'Qoşulmaq üçün OK düyməsini basın';

  @override
  String get tapToDisconnectTv => 'Bağlantını kəsmək üçün OK düyməsini basın';

  @override
  String lanAddress(String address) {
    return 'LAN $address';
  }

  @override
  String get recommendedLocation => 'Tövsiyə olunan məkan';

  @override
  String dataLeftOf(String limit) {
    return '/ $limit';
  }

  @override
  String get homeLocation => 'Məkan';

  @override
  String get connectedTo => 'Qoşulub:';

  @override
  String get vpnNotAllowed =>
      'VPN-in işləməsi üçün icazə lazımdır. Düyməyə yenidən toxunun və icazə verin.';

  @override
  String get dataUsedTitle => 'İstifadə olunan trafik';

  @override
  String get monthlyData => 'Trafik';

  @override
  String get bypassApps => 'Tətbiqlər üzrə proksi';

  @override
  String get appClipboardImport => 'Mübadilə buferindən idxal et';

  @override
  String get appClipboardExport => 'Mübadilə buferinə köçür';

  @override
  String get appClipboardUnavailable =>
      'Mübadilə buferinə daxil olmaq mümkün olmadı.';

  @override
  String get appClipboardNoMatches =>
      'Mübadilə buferindəki paket adlarına uyğun quraşdırılmış tətbiq yoxdur.';

  @override
  String get appClipboardMerge => 'Birləşdir';

  @override
  String get appClipboardReplace => 'Əvəz et';

  @override
  String appClipboardImportPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Quraşdırılmış $count tətbiq tapıldı. Onları cari seçimə əlavə etmək, yoxsa seçimi əvəz etmək istəyirsiniz?',
    );
    return '$_temp0';
  }

  @override
  String appClipboardImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tətbiq idxal edildi.',
    );
    return '$_temp0';
  }

  @override
  String appClipboardExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paket adı kopyalandı.',
    );
    return '$_temp0';
  }

  @override
  String get connectRetrying => 'Qoşulmaq alınmadı. İnterneti yoxlayın.';

  @override
  String get failUnreachable =>
      'Mozilla serverlərinə qoşulmaq mümkün olmadı. Başqa internet bağlantısını sınayın.';

  @override
  String get failUpstreamProxy =>
      'Yuxarı proksi vasitəsilə Mozilla-ya qoşulmaq mümkün olmadı. Proksinin işlədiyini yoxlayın.';

  @override
  String get failInsideVpn => 'Bu internet artıq VPN-dən keçir. Onu söndürün.';

  @override
  String get failRefused =>
      'Mozilla serveri bağlantını rədd etdi. Bir neçə dəqiqədən sonra yenidən cəhd edin.';

  @override
  String get failLocationRefused =>
      'Bu ölkə hesabınız üçün açıq deyil. Başqa ölkə seçin.';

  @override
  String get useRecommendedLocation => 'Tövsiyə olunan məkandan istifadə et';

  @override
  String exitMismatch(String exit, String chosen) {
    return 'Seçdiyiniz ölkə: $chosen, IP ünvanınızın ölkəsi: $exit.';
  }

  @override
  String get failSignIn =>
      'Bu hesabın girişinin müddəti bitib. Hesablar səhifəsində yenidən daxil olun.';

  @override
  String get failQuota => 'Bu ayın trafiki bitib. Başqa hesab əlavə edin.';

  @override
  String get failNotEntitled =>
      'Mozilla bu hesaba VPN-dən istifadə etməyə icazə vermir. Başqa hesab əlavə edin.';

  @override
  String get failRegion => 'Mozilla ölkənizdə xidmət göstərmir.';

  @override
  String get failServer =>
      'Mozilla xidmətində müvəqqəti problem var. Proqram özü yenidən cəhd edir.';

  @override
  String get failNoAccount => 'Hazır hesab yoxdur. Hesablar səhifəsini açın.';

  @override
  String get failTestSite =>
      'Serverə qoşuldu, amma saytlar açılmır. Başqa ölkəni sınayın.';

  @override
  String get failOther => 'Qoşulmaq alınmadı. Yenidən cəhd edin.';

  @override
  String get failNoInternet =>
      'İnternet yoxdur. Wi-Fi və ya mobil interneti yoxlayın.';

  @override
  String get waitingForNetwork => 'İnternet bağlantısı gözlənilir…';

  @override
  String proxyStartFailed(String port) {
    return 'Proksi $port portunda işə düşmədi. Başqa port seçin.';
  }

  @override
  String get connectionSettings => 'Bağlantı ayarları';

  @override
  String get appModeExclude => 'Seçilmiş tətbiqlər VPN-siz';

  @override
  String get appModeInclude => 'Yalnız seçilmiş tətbiqlər VPN ilə';

  @override
  String get appModeExcludeHint =>
      'Seçilmiş tətbiqlər VPN-siz, birbaşa qoşulur: məsələn, xarici IP-ləri qəbul etməyən bank tətbiqləri.';

  @override
  String get appModeIncludeHint =>
      'Yalnız seçilmiş tətbiqlər VPN-dən keçir; digərləri birbaşa qoşulur.';

  @override
  String get modeAllApps => 'Bütün tətbiqlər';

  @override
  String get modeAllAppsHint => 'Bütün tətbiqlər VPN-dən keçir';

  @override
  String get modeSelectedApps => 'Seçilmiş tətbiqlər';

  @override
  String get modeSelectedAppsHint => 'Yalnız seçilmiş tətbiqlər';

  @override
  String selectedAppsCount(String count) {
    return 'Seçilmiş tətbiqlər  $count';
  }

  @override
  String get allTrafficThroughVpn => 'Telefonun bütün trafiki VPN-dən keçir.';

  @override
  String fromRegionList(String region) {
    return 'Təklif: $region siyahısından';
  }

  @override
  String get modeProxy => 'Proksi';

  @override
  String get connectionMode => 'Bağlantı rejimi';

  @override
  String get modeProxyHint => 'Yalnız proksi ayarlanmış tətbiqlər ondan keçir.';

  @override
  String get modeSystemProxyHint =>
      'Windows və əksər tətbiqlər proksidən keçir.';

  @override
  String get modeSystemProxyHintOther =>
      'Brauzerlər və əksər tətbiqlər proksidən keçir.';

  @override
  String get suggestedApps => 'Təklif olunan tətbiqlər';

  @override
  String get showSystemApps => 'Sistem tətbiqlərini göstər';

  @override
  String suggestedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count təklif olunan tətbiq seçildi',
      one: '1 təklif olunan tətbiq seçildi',
      zero: 'Təklif olunan tətbiqlər artıq seçilib',
    );
    return '$_temp0';
  }

  @override
  String get autoSection => 'Avtomatik';

  @override
  String get locationsSection => 'Məkanlar';

  @override
  String get dnsSummaryOk => 'Şifrəli DNS işləyir';

  @override
  String dnsSummaryFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count domen üçün cavab alınmadı',
      one: '1 domen üçün cavab alınmadı',
    );
    return '$_temp0';
  }

  @override
  String dnsVia(String server) {
    return '$server vasitəsilə';
  }

  @override
  String dnsSummaryDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Şəbəkənizin DNS-i $count domen üçün filtr ünvanı qaytardı. Bu tətbiq həmin domenlər üçün o DNS-dən istifadə etmir.',
      one: 'Şəbəkənizin DNS-i 1 domen üçün filtr ünvanı qaytardı. Bu tətbiq həmin domen üçün o DNS-dən istifadə etmir.',
    );
    return '$_temp0';
  }

  @override
  String get dnsAnswer => 'Cavab:';

  @override
  String get dnsNetworkAnswer => 'Şəbəkə DNS-i:';

  @override
  String get dnsFiltered => 'filtrlənib';

  @override
  String get rulesSyntaxTitle => 'Hər sətirdə bir qayda';

  @override
  String get ruleDomain => 'Sayt və onun subdomenləri';

  @override
  String get ruleFull => 'Yalnız bu domen';

  @override
  String get ruleKeyword => 'Bu sözü daxil edən domenlər';

  @override
  String get ruleGeosite => 'Geo fayllarında teqə aid saytlar';

  @override
  String get ruleGeoip => 'Geo fayllarında ölkəyə aid IP-lər';

  @override
  String get ruleIp => 'IP ünvanı və ya şəbəkə';

  @override
  String get modeVpn => 'VPN';

  @override
  String get modeProxyOnly => 'Yalnız proksi';

  @override
  String get noNetwork =>
      'İnternet bağlantısı yoxdur. Wi-Fi və ya mobil datanı yandırın.';

  @override
  String get blockAds => 'Reklamları blokla';

  @override
  String systemProxyTakenBy(String address) {
    return 'Başqa proqram sistem proksisini $address ünvanına qoydu, ona görə trafik VPN-dən keçmir.';
  }

  @override
  String get systemProxyTakenOff =>
      'Başqa proqram sistem proksisini söndürdü, ona görə trafik VPN-dən keçmir.';

  @override
  String get setSystemProxyAgain => 'Yenidən qur';

  @override
  String get modeTun => 'TUN';

  @override
  String modeTunHint(String os) {
    return 'Bütün $os trafiki VPN-dən keçir.';
  }

  @override
  String get osWindows => 'Windows';

  @override
  String get osLinux => 'Linux';

  @override
  String get osMacos => 'macOS';

  @override
  String get tunInstallWaiting =>
      'TUN xidmətini quraşdırmaq üçün icazə gözlənilir…';

  @override
  String get tunInstallCancelled =>
      'TUN rejimi bir dəfə administrator icazəsi tələb edir. İcazə verilmədi, ona görə rejim dəyişmədi.';

  @override
  String tunInstallFailed(String error) {
    return 'TUN xidmətini quraşdırmaq alınmadı: $error';
  }

  @override
  String get tunStarting => 'TUN rejimi işə salınır…';

  @override
  String get tunFailed => 'TUN rejimi işə düşmədi. Yenidən cəhd edilir…';

  @override
  String get tunLost =>
      'TUN rejimi gözlənilmədən dayandı. Yenidən cəhd edilir…';

  @override
  String get tunNotRunning => 'TUN xidməti işləmir. Yenidən cəhd edilir…';

  @override
  String get tunMissing => 'TUN xidməti quraşdırılmayıb.';

  @override
  String get tunOutdated =>
      'TUN xidməti bu tətbiqdən köhnədir. TUN rejimindən istifadə etmək üçün onu yenidən quraşdırın.';

  @override
  String get tunAppOutdated =>
      'TUN xidməti bu tətbiqdən yenidir. TUN rejimindən istifadə etmək üçün tətbiqi yeniləyin.';

  @override
  String get tunBusy =>
      'BlueGate VPN-in başqa nüsxəsi TUN rejimindən istifadə edir.';

  @override
  String get tunNoDriver =>
      'Sistemin TUN sürücüsü əlçatan deyil. Kompüteri yenidən başladın və yenidən cəhd edin.';

  @override
  String get tunInstall => 'Quraşdır';

  @override
  String get tunInstallAgain => 'Yenidən quraşdır';

  @override
  String get trayTunMode => 'TUN rejimi (bütün tətbiqlər)';

  @override
  String get removeTunService => 'TUN xidmətini sil';

  @override
  String get removeTunServiceHint =>
      'TUN rejiminin istifadə etdiyi sistem xidmətini silir. TUN yenidən seçiləndə yenidən quraşdırılır.';

  @override
  String get tunServiceRemoved => 'TUN xidməti silindi.';

  @override
  String get tunInstallPrompt =>
      'BlueGate VPN TUN rejimi üçün xidməti quraşdırmaq istəyir.';

  @override
  String get tunRemovePrompt =>
      'BlueGate VPN TUN rejiminin xidmətini silmək istəyir.';

  @override
  String tunRemoveFailed(String error) {
    return 'TUN xidmətini silmək alınmadı: $error';
  }

  @override
  String get sectionTun => 'TUN ayarları';

  @override
  String get tunPrograms => 'VPN-siz proqramlar';

  @override
  String get tunProgramsHint =>
      'Mozilla üzərindən deyil, birbaşa qoşulurlar. Yalnız VPN-siz işləyən proqramlar üçün.';

  @override
  String get tunProgramsEmpty => 'Hələ proqram yoxdur.';

  @override
  String get addProgram => 'Proqram əlavə et';

  @override
  String get programFiles => 'Proqramlar';

  @override
  String get tunProgramAll => 'Bütün trafik';

  @override
  String get tunProgramAllHint => 'Bütün proqram birbaşa qoşulur.';

  @override
  String get tunProgramUdp => 'Yalnız UDP';

  @override
  String get tunProgramUdpHint =>
      'Yalnız onun UDP-si birbaşa qoşulur; qalanı VPN üzərindən gedir.';

  @override
  String get udpNoticeSetting => 'Bloklanmış UDP bildirişi';

  @override
  String udpNoticeBody(String program) {
    return '$program proqramının UDP trafiki VPN-dən keçmir.';
  }

  @override
  String get dontShowAgain => 'Bir daha göstərmə';

  @override
  String get addRunningProgram => 'İşləyən proqramlardan';

  @override
  String get addProgramFile => 'Fayl seç…';

  @override
  String get addProgramName => 'Ad yaz…';

  @override
  String get programNameHint =>
      'Proqramın fayl adı, məsələn steam.exe; * istənilən mətn deməkdir (steam* bütün Steam proqramlarıdır).';

  @override
  String get runningProgramsEmpty => 'Başqa işləyən proqram yoxdur.';

  @override
  String get tabLog => 'Log';

  @override
  String get tabConnections => 'Bağlantılar';

  @override
  String get connectionsEmpty => 'Hələ bağlantı yoxdur.';

  @override
  String connectionsOpen(int count) {
    return '$count açıq';
  }

  @override
  String get connTime => 'Vaxt';

  @override
  String get connRoute => 'Qayda';

  @override
  String get connDestination => 'Təyinat';

  @override
  String get connInbound => 'Giriş';

  @override
  String get connProtocol => 'Protokol';

  @override
  String get connColumns => 'Sütunlar';

  @override
  String get connTraffic => 'Trafik';

  @override
  String get connDuration => 'Müddət';

  @override
  String get connRouteVpn => 'Proksi';

  @override
  String get connRouteDirect => 'Birbaşa';

  @override
  String get connRouteBlocked => 'Bloklanıb';

  @override
  String get connRoutePort => 'Port rədd edildi';

  @override
  String get connRouteFailed => 'Uğursuz';

  @override
  String get testRelay => 'Relay sağlamlığını yoxla';

  @override
  String get relayTestTitle => 'Relay sağlamlıq testi';

  @override
  String get relayTestHint =>
      'Yalnız relay yoxlanılır. Mozilla-ya sorğu və hesab məlumatı göndərilmir.';

  @override
  String get relayTestPassed => 'Relay hazırdır';

  @override
  String get relayTestFailed => 'Relay sağlamlığı təsdiqlənmədi';

  @override
  String get relayTestCopy => 'Hesabatı köçür';

  @override
  String get relayTestInterrupted => 'Tam nəticə alınmadan test başa çatdı.';

  @override
  String get warp => 'WARP';

  @override
  String get warpHint =>
      'Şəbəkəniz Mozilla-nı bloklayanda bağlantı Cloudflare-in WARP-ı üzərindən gedir.';

  @override
  String get warpUnavailable => 'WARP bu versiyada yoxdur.';

  @override
  String get warpServer => 'WARP serveri';

  @override
  String get warpSitesSee => 'Saytların gördüyü';

  @override
  String get warpLog => 'WARP jurnalı';

  @override
  String get warpHelped => 'WARP vasitəsilə qoşulub';

  @override
  String get warpNetwork => 'Şəbəkəniz';

  @override
  String get warpTest => 'WARP-ı yoxla';

  @override
  String get warpTesting => 'Yoxlanılır…';

  @override
  String get warpTestFailed => 'İşləmədi';

  @override
  String get connRouteWarp => 'WARP';

  @override
  String get warpExit => 'WARP-ın öz çıxışı';

  @override
  String get warpLogCopy => 'Jurnalı kopyala';

  @override
  String get warpLogClear => 'Jurnalı təmizlə';

  @override
  String get warpPath => 'Bağlantı yolu';

  @override
  String get warpOnlyWarnTitle => 'Yalnız WARP istifadə edilsin?';

  @override
  String get warpOnlyWarn =>
      'Mozilla istifadə olunmayacaq və bütün bağlantılar WARP vasitəsilə gedəcək. Əminsiniz?';

  @override
  String get warpOnlyConfirm => 'Aç';

  @override
  String get failWarp => 'WARP qoşulma yolu axtarır. Zəhmət olmasa gözləyin.';

  @override
  String get upstreamProxyTest => 'Yoxla';

  @override
  String get upstreamProxyWorks => 'Proksi işləyir';

  @override
  String get upstreamProxyNoAnswer =>
      'Bu proksi vasitəsilə heç bir cavab gəlmədi. Ünvanı, portu və girişi yoxlayın.';

  @override
  String get warpMode => 'WARP rejimi';

  @override
  String get warpModeAuto => 'Avtomatik';

  @override
  String get warpModeAutoHint =>
      'Əvvəlcə Mozilla-ya birbaşa qoşulur, alınmasa WARP vasitəsilə.';

  @override
  String get warpModeAlways => 'Həmişə WARP vasitəsilə';

  @override
  String get warpModeAlwaysHint =>
      'Mozilla-ya qoşulma həmişə WARP vasitəsilə gedir.';

  @override
  String get warpModeOnly => 'Yalnız WARP';

  @override
  String get warpModeOnlyHint =>
      'Mozilla kənarda qalır və hər şey WARP vasitəsilə gedir.';

  @override
  String get warpModeOff => 'Söndürülüb';

  @override
  String get warpModeOffHint => 'WARP istifadə olunmur.';

  @override
  String get failWarpGaveUp => 'WARP qoşula bilmədi. Yenidən cəhd edin.';

  @override
  String get resetSettings => 'Ayarları sıfırla';

  @override
  String get resetSettingsText =>
      'Standart ayarlara qayıtmaq istədiyinizə əminsiniz?';

  @override
  String get reset => 'Sıfırla';

  @override
  String get resetSettingsDone => 'Ayarlar sıfırlandı';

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
  String get psiphonRoute => 'Marşrut';

  @override
  String get psiphonRoutePsiphon => 'Psiphon';

  @override
  String get psiphonRouteWarpPsiphon => 'WARP -> Psiphon';

  @override
  String get psiphonRoutePsiphonWarp => 'Psiphon -> WARP';

  @override
  String get psiphonStartCountry => 'Psiphon başlanğıc ölkəsi';

  @override
  String psiphonFinalWarpExit(String country) {
    return 'Yekun WARP çıxışı: $country';
  }

  @override
  String get psiphonWarpCountryAuto => 'WARP ölkəsi: avtomatik';

  @override
  String get psiphonReverseProtocolNote =>
      'Psiphon → WARP MASQUE qat protokolu tələb edir; MASQUE-a keçildi.';

  @override
  String get psiphonCountry => 'Ölkə';

  @override
  String get psiphonAutomaticHint => 'Psiphon çıxış ölkəsini sizin üçün seçir.';

  @override
  String get psiphonCountryUnavailable => 'İndi mövcud deyil';

  @override
  String get psiphonExitBadge => 'Çıxış';

  @override
  String psiphonActualExit(String country) {
    return 'Faktiki çıxış: $country';
  }

  @override
  String get psiphonNoCountries => 'Hələ ölkə yoxdur';

  @override
  String get psiphonNoCountriesHint =>
      'Bir dəfə qoşulun, mövcud ölkələr burada görünəcək.';

  @override
  String get psiphonProtocol => 'Protokol';

  @override
  String get psiphonConnect => 'Qoşul';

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
  String get psiphonDisconnect => 'Bağlantını kəs';

  @override
  String get psiphonAdvanced => 'Ətraflı parametrlər';

  @override
  String get psiphonUdpNote =>
      'Psiphon marşrutlarında yalnız DNS UDP istifadə edir; digər UDP (zənglər, oyunlar, QUIC) bloklanır və heç vaxt birbaşa göndərilmir.';

  @override
  String get psiphonErrorBusy => 'Başqa bir Psiphon əməliyyatı artıq işləyir.';

  @override
  String get psiphonErrorConnected => 'Bu əməliyyatdan əvvəl bağlantını kəsin.';

  @override
  String get psiphonErrorEngineMissing =>
      'Psiphon mühərriki bu versiyada yoxdur.';

  @override
  String get psiphonErrorConfig => 'Psiphon konfiqurasiyası mövcud deyil.';

  @override
  String get psiphonErrorProbe =>
      'Bağlantı trafik ötürmədi. Başqa ölkə və ya protokol sınayın.';

  @override
  String get psiphonErrorStart => 'Bağlantı mühərriki başlaya bilmədi.';

  @override
  String get psiphonErrorGeneric => 'Nəsə səhv getdi. Yenidən sınayın.';

  @override
  String get psiphonPencilCommon => 'Ümumi';

  @override
  String get psiphonPencilScan => 'Skan rejimi';

  @override
  String get psiphonScanTurbo => 'Turbo';

  @override
  String get psiphonValueBalanced => 'Balanslı';

  @override
  String get psiphonScanThorough => 'Ətraflı';

  @override
  String get psiphonScanVerified => 'Yoxlanılmış';

  @override
  String get psiphonScanIronclad => 'Zirehli';

  @override
  String get psiphonPencilObfuscation => 'Qarışdırma';

  @override
  String get psiphonValueAuto => 'Avto';

  @override
  String get psiphonValueOff => 'Söndür';

  @override
  String get psiphonObfuscationLight => 'Yüngül';

  @override
  String get psiphonObfuscationFirewall => 'Firewall';

  @override
  String get psiphonObfuscationGfw => 'GFW';

  @override
  String get psiphonObfuscationAggressive => 'Aqressiv';

  @override
  String get psiphonPencilIpVersion => 'IP versiyası';

  @override
  String get psiphonIpBoth => 'IPv4 + IPv6';

  @override
  String get psiphonPencilDns => 'Tunel daxilində DNS';

  @override
  String get psiphonPencilDnsHint =>
      'Vergüllə ayrılmış 4-ə qədər IP ünvanı. Boş: standart.';

  @override
  String get psiphonPencilExitCountry => 'WARP çıxış ölkəsi';

  @override
  String get psiphonPencilExitHint => 'WARP çıxış ölkəsi avtomatik seçilir.';

  @override
  String get psiphonPencilQuickReconnect => 'Sürətli yenidən qoşulma';

  @override
  String get psiphonPencilQuickReconnectHint =>
      'Kəsildikdən sonra sürətlə yenidən qoşul.';

  @override
  String get psiphonPencilReconnectDelay =>
      'Yenidən qoşulma gecikməsi (saniyə)';

  @override
  String get psiphonPencilZeroDefault => '0 və ya boş: standart.';

  @override
  String get psiphonPencilTransport => 'Nəqliyyat';

  @override
  String get psiphonPencilEndpoint => 'Endpoint';

  @override
  String get psiphonPencilOuterEndpoint => 'Xarici endpoint';

  @override
  String get psiphonPencilInnerEndpoint => 'Daxili endpoint';

  @override
  String get psiphonPencilEndpointHint => 'IP:port. Boş: avtomatik.';

  @override
  String get psiphonPencilSni => 'SNI';

  @override
  String get psiphonPencilSniHint =>
      'Hazır variant və ya host adı, məs. example.com.';

  @override
  String get psiphonPencilFragment => 'TLS parçalama';

  @override
  String get psiphonPencilFragmentSize => 'Parça ölçüsü (bayt)';

  @override
  String get psiphonPencilFragmentDelay => 'Parça gecikməsi (ms)';

  @override
  String get psiphonPencilEch => 'ECH';

  @override
  String get psiphonPencilOpener => 'Opener';

  @override
  String get psiphonPencilKeepalive => 'Keepalive (saniyə)';

  @override
  String get psiphonPencilNat64 => 'NAT64';

  @override
  String get psiphonPencilNat64Custom => 'Ölkə siyahısı';

  @override
  String get psiphonPencilNat64Hint =>
      'Vergüllə ayrılmış ölkə kodları, məs. DE, NL.';

  @override
  String get psiphonPencilConnection => 'Bağlantı';

  @override
  String get psiphonConnectionCdn => 'CDN';

  @override
  String get psiphonConnectionDirect => 'Birbaşa';

  @override
  String get psiphonPencilCdnSets => 'CDN dəstləri';

  @override
  String get psiphonPencilCdnHint => 'Ən azı birini seçin.';

  @override
  String get psiphonPencilReadyTimeout => 'Hazır olma vaxtı (saniyə)';

  @override
  String get psiphonPencilReadyTimeoutHint => '10-dan 600-ə. Standart: 180.';

  @override
  String psiphonPencilResetProtocol(String protocol) {
    return '$protocol sıfırla';
  }

  @override
  String get psiphonPencilResetAll => 'Bütün ətraflı parametrləri sıfırla';

  @override
  String get psiphonPencilResetProtocolBody =>
      'Bu protokolun ətraflı parametrləri standarta qayıdır. Saxla düyməsini basana qədər heç nə saxlanılmır.';

  @override
  String get psiphonPencilResetAllBody =>
      'Bütün ətraflı parametrlər standarta qayıdır. Marşrut, protokol və ölkə qalır. Saxla düyməsini basana qədər heç nə saxlanılmır.';

  @override
  String get psiphonPencilSaved => 'Ətraflı parametrlər saxlanıldı.';

  @override
  String get psiphonPencilSavedLive =>
      'Saxlanıldı və tətbiq olundu. Yeni parametrlər trafiki keçirdi, ona görə qalır.';

  @override
  String get psiphonPencilRolledBack =>
      'Əvvəlki parametrləriniz hələ də istifadə olunur.';

  @override
  String get psiphonPencilErrorDns =>
      '4-ə qədər etibarlı DNS IP ünvanı daxil edin.';

  @override
  String get psiphonPencilErrorReconnectDelay =>
      'Yenidən qoşulma gecikməsi 0-120 saniyə olmalıdır.';

  @override
  String get psiphonPencilErrorEndpoint =>
      'Endpointi IP:port kimi daxil edin və ya boş qoyun.';

  @override
  String get psiphonPencilErrorEndpointsDiffer =>
      'Xarici və daxili endpoint fərqli olmalıdır.';

  @override
  String get psiphonPencilErrorSni =>
      'SNI üçün hazır variant və ya etibarlı host adı daxil edin.';

  @override
  String get psiphonPencilErrorFragmentSize => 'Parça ölçüsü 0-512 olmalıdır.';

  @override
  String get psiphonPencilErrorFragmentDelay =>
      'Parça gecikməsi 0-1000 ms olmalıdır.';

  @override
  String get psiphonPencilErrorKeepalive => 'Keepalive 0-120 saniyə olmalıdır.';

  @override
  String get psiphonPencilErrorNat64 =>
      'Ölkə kodlarını vergüllə daxil edin, məs. DE, NL.';

  @override
  String get psiphonPencilErrorCdnSets => 'Ən azı bir CDN dəsti seçin.';

  @override
  String get psiphonPencilErrorReadyTimeout =>
      'Hazır olma vaxtı 10-600 saniyə olmalıdır.';

  @override
  String get psiphonErrorInvalidSettings =>
      'Bəzi parametrlər etibarlı deyil. Yoxlayıb yenidən sınayın.';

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
      'Mühərrik ən yaxşı endpoint-i özü axtarır və avtomatik yadda saxlayır. Bir neçə dəqiqə çəkə bilər.';

  @override
  String get psiphonScanStart => 'Start scan';

  @override
  String get psiphonScanCancel => 'Cancel scan';

  @override
  String psiphonScanRunning(String elapsed) {
    return 'Skan edilir… $elapsed';
  }

  @override
  String psiphonScanFound(String elapsed) {
    return 'Endpoint tapıldı və yadda saxlanıldı ($elapsed).';
  }

  @override
  String psiphonScanNotFound(String elapsed) {
    return 'Endpoint tapılmadı ($elapsed). Əvvəlki endpoint saxlanıldı.';
  }

  @override
  String get psiphonScanCancelled =>
      'Skan ləğv edildi. Əvvəlki endpoint saxlanıldı.';

  @override
  String get psiphonScanFailed => 'The scan could not finish.';

  @override
  String get psiphonActionsDisconnectedOnly =>
      'Disconnect before using these actions.';

  @override
  String get psiphonCatalogConfig => 'Konfiqurasiya';

  @override
  String get psiphonCatalogHint =>
      'Xidmətiniz tərəfindən təqdim olunur. Dəyişiklikləriniz hər konfiqurasiya üçün ayrıca saxlanılır.';

  @override
  String get psiphonCatalogEdited => 'Redaktə edilib';

  @override
  String get psiphonCatalogResetProtocolBody =>
      'Bu protokolun parametrləri təqdim olunan konfiqurasiyaya qayıdır. Saxla düyməsini basana qədər heç nə saxlanılmır.';

  @override
  String get psiphonCatalogResetAllBody =>
      'Bütün parametrlər, o cümlədən marşrut, protokol və ölkə təqdim olunan konfiqurasiyaya qayıdır. Saxla düyməsini basana qədər heç nə saxlanılmır.';

  @override
  String get psiphonSettings => 'Psiphon parametrləri';

  @override
  String psiphonConnectedTo(String country) {
    return '$country ölkəsinə qoşulub';
  }

  @override
  String get psiphonCountryWarpOnly =>
      'Yalnız WARP marşrutunda istifadə olunmur.';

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
