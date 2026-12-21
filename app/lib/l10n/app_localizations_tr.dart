// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'BlueGate VPN';

  @override
  String get navOverview => 'Genel bakış';

  @override
  String get navAccounts => 'Hesaplar';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get stateConnected => 'Bağlı';

  @override
  String get stateConnecting => 'Bağlanıyor…';

  @override
  String get stateDisconnecting => 'Bağlantı kesiliyor…';

  @override
  String get stateWaiting => 'Beklemede';

  @override
  String get waitingForAccount =>
      'Bağlanmak için Hesaplar sayfasından bir Firefox Account ekleyin.';

  @override
  String get waitingForEnabledAccount =>
      'Tüm hesaplar kapalı. Hesaplar sayfasından birini açın.';

  @override
  String get stateError => 'Hata';

  @override
  String get stateUnknown => 'Bilinmiyor';

  @override
  String get restartProxy => 'Proxy\'yi yeniden başlat';

  @override
  String copied(String value) {
    return '$value kopyalandı';
  }

  @override
  String get activeAccount => 'Etkin hesap';

  @override
  String get noActiveAccount => 'Etkin hesap yok';

  @override
  String get quotaNotRead => 'Kota bilgisi henüz alınmadı';

  @override
  String get unlimited => 'Sınırsız';

  @override
  String usedOf(String used, String limit) {
    return '$used / $limit kullanıldı';
  }

  @override
  String resets(String date) {
    return '$date tarihinde sıfırlanır';
  }

  @override
  String switchAt(int percent) {
    return 'Kota %$percent dolunca hesap değişir';
  }

  @override
  String get publicIp => 'Genel IP';

  @override
  String get testConnection => 'Bağlantıyı test et';

  @override
  String get testing => 'Test ediliyor…';

  @override
  String get testFailed => 'Başarısız';

  @override
  String milliseconds(int value) {
    return '$value ms';
  }

  @override
  String get justNow => 'az önce';

  @override
  String minutesAgo(int n) {
    return '$n dk önce';
  }

  @override
  String hoursAgo(int n) {
    return '$n sa önce';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün önce',
    );
    return '$_temp0';
  }

  @override
  String atTime(String time) {
    return 'saat $time';
  }

  @override
  String durationDays(int d, int h) {
    return '${d}g ${h}sa';
  }

  @override
  String durationHours(int h, int m) {
    return '${h}sa ${m}dk';
  }

  @override
  String durationMinutes(int m, int s) {
    return '${m}dk ${s}sn';
  }

  @override
  String durationSeconds(int s) {
    return '${s}sn';
  }

  @override
  String accountsGuide(String size) {
    return 'Her Firefox Account\'un ayda $size kotası var. Birden fazla hesap ekleyebilirsiniz: biri bitince uygulama kendiliğinden sıradakine geçer.';
  }

  @override
  String get accountsGuideUnlimited =>
      'Firefox hesaplarında şu anda sınırsız veri var.';

  @override
  String accountsOrderNote(int percent) {
    return 'Bu listedeki sırayla: her biri %$percent oranına kadar, sonuncusu verisi bitene kadar.';
  }

  @override
  String get addAccount => 'Hesap ekle';

  @override
  String lowQuotaNotice(String size) {
    return 'Bu hesabın kotası bitmek üzere. Bir hesap daha ekleyerek $size daha kazanın.';
  }

  @override
  String get noAccounts => 'Henüz hesap yok';

  @override
  String get noAccountsHint => 'Bağlanmak için bir Firefox Account ekleyin.';

  @override
  String get delayTestFailed =>
      'Sunucuların gecikmesi ölçülemedi. İnternetinizi kontrol edin.';

  @override
  String get delayFromLastTest => 'Önceki testten';

  @override
  String get createAccountTitle => 'Firefox Account\'unuz yok mu?';

  @override
  String get createAccountHint =>
      'accounts.firefox.com adresinden ücretsiz bir hesap oluşturun, ardından buraya dönüp Hesap ekle\'ye basın.';

  @override
  String get moveUp => 'Yukarı taşı';

  @override
  String get moveDown => 'Aşağı taşı';

  @override
  String get statusActive => 'Kullanımda';

  @override
  String get statusReady => 'Hazır';

  @override
  String get statusNeedsSignIn => 'Oturum açılmalı';

  @override
  String get statusReserved => 'Yedekte';

  @override
  String get statusUnavailable => 'Kullanılamıyor';

  @override
  String statusUnavailableUntil(String date) {
    return '$date tarihine kadar kullanılamaz';
  }

  @override
  String get statusDisabled => 'Devre dışı';

  @override
  String get statusEnabled => 'Etkin';

  @override
  String get useNow => 'Şimdi kullan';

  @override
  String get signInAgain => 'Yeniden oturum aç';

  @override
  String reasonQuotaThreshold(int percent) {
    return 'Bu hesap verisinin %$percent kadarını kullandı; sıradaki hesap devreye girdi.';
  }

  @override
  String get reasonQuotaExhausted =>
      'Bu ayın kotası bitti; aylık sıfırlamadan sonra yeniden kullanılır.';

  @override
  String get reasonSignInRequired =>
      'Bu hesabı kullanmak için yeniden giriş yapın.';

  @override
  String get reasonSignInConfirm =>
      'Mozilla girişin onaylanmasını istiyor: «Yeniden oturum aç» düğmesine basın (yalnızca kod gerekir).';

  @override
  String reasonSignInFailed(String detail) {
    return 'Otomatik giriş başarısız oldu ($detail). Yeniden giriş yapın.';
  }

  @override
  String reasonSignInWait(String time) {
    return 'Son otomatik giriş kısa süre sonra çalışmayı bıraktı; sonraki deneme $time.';
  }

  @override
  String reasonSignInRetry(String detail, String time) {
    return 'Otomatik giriş tamamlanamadı ($detail); $time saatinde yeniden denenecek.';
  }

  @override
  String get reasonNotEntitled =>
      'Mozilla bu hesabı reddetti; daha sonra yeniden denenecek.';

  @override
  String get more => 'Daha fazla';

  @override
  String get refreshQuota => 'Kotayı yenile';

  @override
  String get remove => 'Kaldır';

  @override
  String get removeTitle => 'Hesap kaldırılsın mı?';

  @override
  String removeBody(String name) {
    return '$name ve kayıtlı oturumu bu bilgisayardan kaldırılacak. Daha sonra yeniden ekleyebilirsiniz.';
  }

  @override
  String get unlimitedQuota => 'Sınırsız kota';

  @override
  String get signInTitle => 'Oturum aç';

  @override
  String get signInIntro => 'Bir Firefox Account ile oturum açın.';

  @override
  String get email => 'E-posta';

  @override
  String get emailInvalid => 'Hesabın e-posta adresini girin';

  @override
  String get password => 'Parola';

  @override
  String get passwordEmpty => 'Parolayı girin';

  @override
  String get show => 'Göster';

  @override
  String get hide => 'Gizle';

  @override
  String get signIn => 'Oturum aç';

  @override
  String get continueLabel => 'Devam';

  @override
  String get done => 'Tamam';

  @override
  String get close => 'Kapat';

  @override
  String get noBrowserTitle => 'Bu cihazda tarayıcı yok';

  @override
  String get noBrowserText =>
      'Bu adresi telefonunuzda veya bilgisayarınızda açın:';

  @override
  String get cancel => 'İptal';

  @override
  String get back => 'Back';

  @override
  String get tryAgain => 'Tekrar dene';

  @override
  String get signingIn => 'Oturum açılıyor…';

  @override
  String get accountReady => 'Hesap hazır';

  @override
  String get accountReadyHint => 'Hesap sırasının sonuna eklendi.';

  @override
  String get captchaLabel => 'Resimdeki karakterler';

  @override
  String get codeLabel => 'Kod';

  @override
  String get captchaBroken => 'CAPTCHA resmi gösterilemedi.';

  @override
  String stepEmailCode(String email) {
    return 'Mozilla, $email adresine bir kod gönderdi. Kodu buraya girin.';
  }

  @override
  String get stepTotp => 'Kimlik doğrulama uygulamanızdaki kodu girin.';

  @override
  String stepUnblockCode(String email) {
    return 'Mozilla bu oturum açma girişimini olağan dışı buldu ve $email adresine bir engel kaldırma kodu gönderdi. Kodu buraya girin.';
  }

  @override
  String get stepCaptcha => 'Resimdeki karakterleri yazın.';

  @override
  String stepEmailLink(String email) {
    return 'Mozilla\'nın $email adresine gönderdiği onay bağlantısını açın. İşlem kendiliğinden devam eder.';
  }

  @override
  String get signInFailed => 'Hesap eklenmedi.';

  @override
  String get signInCancelled => 'Oturum açma iptal edildi.';

  @override
  String get signInNoAccount => 'Bu e-postayla bir Firefox Account yok.';

  @override
  String get signInNoAccountHint =>
      'E-postayı kontrol edin ya da bu e-postayla Mozilla\'nın sitesinde ücretsiz bir Firefox Account oluşturun, gelen kutunuzdan onaylayın ve buraya ekleyin.';

  @override
  String get createAccountButton => 'Firefox Account oluştur';

  @override
  String get signInWrongPassword => 'Parola yanlış.';

  @override
  String get signInNoPassword =>
      'Bu hesabın parolası yok: Google veya Apple ile oturum açılarak oluşturulmuş. Bir parola belirleyin, ardından onunla burada oturum açın.';

  @override
  String get setPasswordButton => 'Parola belirle';

  @override
  String get signInTooManyAttempts =>
      'Çok fazla deneme yapıldı. Biraz bekleyip yeniden deneyin.';

  @override
  String get signInUnblockRejected =>
      'Engel kaldırma kodu kabul edilmedi. Mozilla\'nın son e-postasındaki kodu kullanın.';

  @override
  String get signInWrongCode =>
      'Kod yanlış veya süresi dolmuş. Mozilla\'nın son e-postasındaki kodu kullanın; yeni kod gönderilince eskisi çalışmaz.';

  @override
  String get signInWrongTotp =>
      'Kod yanlış. Kimlik doğrulama uygulamasının şu an gösterdiği kodu girin.';

  @override
  String get signInTooManyCodes =>
      'Çok fazla yanlış kod girildi. Oturum açmaya baştan başlayın.';

  @override
  String get signInTimedOut => 'Oturum açma çok uzun sürdü. Yeniden başlayın.';

  @override
  String get signInNetwork =>
      'Mozilla\'ya ulaşılamadı. İnternetinizi kontrol edip yeniden deneyin.';

  @override
  String get signInDns =>
      'DNS yanıt vermedi. Ayarlarda sistem DNS\'ini açın veya ayarları sıfırlayın.';

  @override
  String get coreConnecting => 'Çekirdeğe bağlanılıyor…';

  @override
  String get coreLost => 'Çekirdekle bağlantı koptu. Yeniden deneniyor…';

  @override
  String get cantReachCore => 'Çekirdeğe ulaşılamıyor';

  @override
  String get startingCore => 'Çekirdek başlatılıyor…';

  @override
  String get retry => 'Yeniden dene';

  @override
  String errNoCore(String path) {
    return 'Çekirdek programı uygulamanın yanında bulunamadı ($path).';
  }

  @override
  String errCoreExited(String detail) {
    return 'Çekirdek durdu: $detail';
  }

  @override
  String get errNotAnswering => 'Çekirdek yanıt vermiyor.';

  @override
  String get errRefused =>
      'Çekirdek uygulamayı reddetti; başka bir kopyaya ait olabilir.';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsNoMatch => 'Sonuç yok';

  @override
  String get sectionGeneral => 'Genel';

  @override
  String get language => 'Dil';

  @override
  String get languageSystem => 'Sistem varsayılanı';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get closeBehavior => 'Pencere kapatılırken';

  @override
  String get closeAsk => 'Her seferinde sor';

  @override
  String get closeTray => 'Sistem tepsisine küçült';

  @override
  String get closeQuit => 'Uygulamadan çık';

  @override
  String get sectionConnection => 'Bağlantı';

  @override
  String get localProxy => 'Yerel proxy';

  @override
  String get systemProxy => 'Sistem proxy\'si';

  @override
  String get sectionRouting => 'Yönlendirme';

  @override
  String get routingDirect => 'Yerel siteler için doğrudan bağlantı';

  @override
  String get routingDirectHint =>
      'Seçilen ülkenin siteleri ve IP\'leri VPN kullanmadan açılır: daha hızlı yüklenir ve kotanızı harcamaz.';

  @override
  String get region => 'Ülke';

  @override
  String get regionIr => 'İran';

  @override
  String get regionCn => 'Çin';

  @override
  String get regionRu => 'Rusya';

  @override
  String get regionAf => 'Afganistan';

  @override
  String get regionTr => 'Türkiye';

  @override
  String get regionId => 'Endonezya';

  @override
  String get regionBr => 'Brezilya';

  @override
  String get regionNone => 'Hiçbiri';

  @override
  String get saved => 'Kaydedildi';

  @override
  String get dataFolder => 'Veri klasörü';

  @override
  String get openFolder => 'Klasörü aç';

  @override
  String get unofficialNote =>
      'Resmî olmayan istemci. Mozilla ile bir ilişkisi yoktur.';

  @override
  String get closeTitle => 'Pencere kapatılsın mı?';

  @override
  String get closeBody =>
      'Tepsiye küçültülünce VPN bağlı kalır. Çıkarsanız bağlantı kesilir.';

  @override
  String get rememberChoice => 'Seçimimi hatırla';

  @override
  String get minimizeToTray => 'Tepsiye küçült';

  @override
  String get quit => 'Çık';

  @override
  String get trayOpen => 'Aç';

  @override
  String get trayQuit => 'Çık';

  @override
  String get trayProxyOnly => 'Yalnızca proxy hizmeti';

  @override
  String get traySetSystemProxy => 'Sistem proxy\'sini ayarla';

  @override
  String errPortInUse(String port) {
    return '$port portu başka bir program tarafından kullanılıyor, bu yüzden uygulama çekirdeğine ulaşamıyor.';
  }

  @override
  String proxyPortInUse(String port) {
    return '$port portu başka bir program tarafından kullanılıyor, bu yüzden proxy başlatılamıyor.';
  }

  @override
  String get changePort => 'Portu değiştir';

  @override
  String get portDialogTitle => 'Port seçin';

  @override
  String portDialogBody(String port) {
    return '$port portu kullanımda. Aşağıda boş bir port önerildi; isterseniz başka bir port yazabilirsiniz.';
  }

  @override
  String get portChangeBody =>
      'Uygulamalar bu porta bağlanır. 1024 ile 65535 arasında bir port seçin.';

  @override
  String get portLabel => 'Port';

  @override
  String get portInvalid => '1024 ile 65535 arasında bir port girin';

  @override
  String get portBusy => 'Bu port da kullanımda';

  @override
  String get portInUse => 'Bu portu başka bir program kullanıyor';

  @override
  String get save => 'Kaydet';

  @override
  String get proxyPort => 'Proxy portu';

  @override
  String get appPort => 'Uygulama portu';

  @override
  String get welcomeTitle => 'Hoş geldiniz';

  @override
  String get welcomeBody =>
      'Dilinizi ve ülkenizi seçin. Ülkenizin siteleri VPN olmadan doğrudan açılır; böylece daha hızlı yüklenir ve kotanızı harcamaz.';

  @override
  String get start => 'Başla';

  @override
  String routingSuggestTitle(String country) {
    return '$country siteleri doğrudan açılsın mı?';
  }

  @override
  String routingSuggestBody(String country) {
    return '$country siteleri ve IP\'leri VPN olmadan doğrudan açılır. Bunu Yönlendirme bölümünden değiştirebilirsiniz.';
  }

  @override
  String get yes => 'Evet';

  @override
  String get notNow => 'Şimdi değil';

  @override
  String get navServers => 'Sunucular';

  @override
  String get navLogs => 'Günlükler';

  @override
  String get realDelay => 'Gerçek gecikme';

  @override
  String noticePort(String port) {
    return 'Mozilla\'nın proxy\'si $port portuna bağlanmaz. Yalnızca 80, 443, 8080 ve 8443 portları VPN üzerinden geçer.';
  }

  @override
  String get noticeCommand => 'Bu bağlantı türü VPN\'de desteklenmiyor.';

  @override
  String noticeTimes(int count, String time) {
    return '$count kez, son: $time';
  }

  @override
  String get dismiss => 'Kapat';

  @override
  String get modeRecommended => 'Önerilen';

  @override
  String get modeFastest => 'En hızlı';

  @override
  String get modeRecommendedHint => 'Konumu Mozilla sizin için seçer.';

  @override
  String get modeFastestHint => 'Her bağlantıda en düşük gecikmeli konum.';

  @override
  String get testDelay => 'Gerçek gecikmeyi test et';

  @override
  String get testingDelay => 'Test ediliyor… bu bir dakika sürebilir';

  @override
  String get search => 'Ara';

  @override
  String get noAnswer => 'Yanıt yok';

  @override
  String get noLocationAnswered =>
      'Sunucular bu internette engelli. Ana sayfada bağlan düğmesine basın; uygulama engeli aşmanın yolunu kendisi bulur. Sonra yeniden test edin.';

  @override
  String get dataUsage => 'Veri kullanımı';

  @override
  String get usageToday => 'Bugün';

  @override
  String get usageYesterday => 'Dün';

  @override
  String get usageNone => 'Henüz kullanım yok.';

  @override
  String get usageDown => 'İndirme';

  @override
  String get usageUp => 'Yükleme';

  @override
  String get usageVpn => 'VPN trafiği';

  @override
  String get usageDirect => 'Doğrudan trafik';

  @override
  String get usageReset => 'Veri kullanımını sıfırla';

  @override
  String get usageResetTitle => 'Veri kullanımını sıfırla';

  @override
  String get usageResetBody =>
      'Tüm günlerin kullanım istatistikleri silinecek ve bu geri alınamaz.';

  @override
  String get usageResetConfirm => 'Sıfırla';

  @override
  String get usageTotal => 'Toplam';

  @override
  String get usageAll => 'Tümü';

  @override
  String get usageWeek => 'Son 7 gün';

  @override
  String get usageMonth => 'Son 30 gün';

  @override
  String usagePage(int page, int pages) {
    return 'Sayfa $page / $pages';
  }

  @override
  String get usageNewer => 'Daha yeni günler';

  @override
  String get usageOlder => 'Daha eski günler';

  @override
  String delayProgress(int done, int total) {
    return '$total konumdan $done tanesi test edildi';
  }

  @override
  String get stopDelayTest => 'Durdur';

  @override
  String testedAgo(String ago) {
    return '$ago test edildi';
  }

  @override
  String delaySummary(int answered, int total) {
    return '$total konumdan $answered tanesi yanıt verdi';
  }

  @override
  String get noServers =>
      'Henüz sunucu yok. Çekirdek Mozilla\'ya ulaşınca burada görünür.';

  @override
  String get levelAll => 'Tümü';

  @override
  String get filter => 'Filtre';

  @override
  String get follow => 'Otomatik kaydır';

  @override
  String get clear => 'Temizle';

  @override
  String get copyAll => 'Kopyala';

  @override
  String get logsCopied => 'Günlükler kopyalandı';

  @override
  String get noLogs => 'Henüz günlük satırı yok.';

  @override
  String get sectionAccounts => 'Otomatik hesap değiştirme';

  @override
  String get switchThreshold => 'Hesap değiştirme eşiği';

  @override
  String get switchThresholdHint =>
      'Kotanın bu kadarı dolunca sıradaki hesaba geçilir.';

  @override
  String get signInMethod => 'Giriş yöntemi';

  @override
  String get signInMethodBrowser => 'Tarayıcıyla giriş';

  @override
  String get signInMethodApi => 'Doğrudan giriş';

  @override
  String get browserSignInBroken => 'Giriş sayfası açılamadı.';

  @override
  String get browserSignInBlocked =>
      'Mozilla, hesabı eklemenin son adımını tamamlamadı (HTTP 406).';

  @override
  String get browserSignInFallback => 'E-posta ve parola ile giriş';

  @override
  String get backupExport => 'Yedeği kaydet';

  @override
  String get backupImport => 'Yedeği içe aktar';

  @override
  String backupSaved(String name) {
    return 'Kaydedildi: $name';
  }

  @override
  String get backupImportTitle => 'Bu hesaplar eklensin mi?';

  @override
  String get backupAccountExists => 'Zaten ekli; oturumu dosyadan alınacak';

  @override
  String get backupImportAction => 'Ekle';

  @override
  String backupImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hesap eklendi',
    );
    return '$_temp0';
  }

  @override
  String get sectionDns => 'DNS';

  @override
  String get dnsPreset => 'DNS sunucuları';

  @override
  String get dnsSystem => 'Sistem';

  @override
  String get dnsAuto => 'Otomatik (Cloudflare, Google, Quad9)';

  @override
  String get dnsCustom => 'Özel';

  @override
  String get dnsCustomHint =>
      'Her satıra bir tane: https://…/dns-query, tls://… veya bir IP adresi.';

  @override
  String get dnsFallback => 'Gerekirse sistem DNS\'ine geri dön';

  @override
  String get testDns => 'DNS\'i test et';

  @override
  String get transport => 'Protokol';

  @override
  String get transportH3 => 'HTTP/3 (QUIC)';

  @override
  String get ipVersion => 'IP sürümü';

  @override
  String get ipVersionAuto => 'Otomatik (önce IPv4, sonra IPv6)';

  @override
  String get ipVersionDual => 'İkisi birden (dual-stack)';

  @override
  String get ipVersionV6First => 'Önce IPv6, sonra IPv4';

  @override
  String get ipVersionV4 => 'Yalnızca IPv4';

  @override
  String get ipVersionV6 => 'Yalnızca IPv6';

  @override
  String get tunMtu => 'MTU';

  @override
  String get tunMtuHint =>
      'VPN arayüzünün paket boyutu, 1280 ile 9000 arası. Boş: otomatik.';

  @override
  String get tunMtuInvalid => '1280 ile 9000 arası bir sayı ya da boş';

  @override
  String get transportH2 => 'HTTP/2 (TCP)';

  @override
  String get transportH1 => 'HTTP/1.1 (TLS)';

  @override
  String get directRules => 'Doğrudan';

  @override
  String get directRulesHint =>
      'Bu listedeki siteler ve adresler VPN olmadan, doğrudan kendi internetinizle açılır. Seçilen ülkenin kuralları zaten burada: satır ekleyebilir, değiştirebilir veya silebilirsiniz. Başka bir ülke seçmek bunları o ülkenin kurallarıyla değiştirir.';

  @override
  String get restoreRegionRules => 'Ülke kurallarını geri yükle';

  @override
  String get blockRules => 'Engelle';

  @override
  String get blockRulesHint =>
      'Bu listedeki siteler ve adresler hiç açılmaz; ne doğrudan ne de VPN üzerinden: reklamlar veya asla açılmasını istemediğiniz siteler için.';

  @override
  String get rulesTitle => 'Kurallar';

  @override
  String get ruleSyntaxTitle => 'Kural nasıl yazılır';

  @override
  String get resolveDomains => 'IP kurallarını alan adlarına da uygula';

  @override
  String get routingLists => 'Geo dosyaları';

  @override
  String get listSource => 'Liste kaynağı';

  @override
  String get listSourceCustom => 'Elle ayarlandı';

  @override
  String listsUpdatedAgo(String ago) {
    return 'Güncellendi: $ago';
  }

  @override
  String get updateLists => 'Geo dosyalarını güncelle';

  @override
  String get listsUpdated => 'Geo dosyaları güncellendi.';

  @override
  String get testDestination => 'Bir sitenin rotasını test et';

  @override
  String get destinationHint => 'Alan adı, IP adresi veya URL';

  @override
  String get check => 'Kontrol et';

  @override
  String get routeDirect => 'Doğrudan gider';

  @override
  String get routeProxy => 'VPN üzerinden gider';

  @override
  String get routeBlock => 'Engellendi';

  @override
  String ruleMatched(String rule) {
    return 'Kural: $rule';
  }

  @override
  String get portRefusedNote => 'Mozilla\'nın proxy\'si bu porta bağlanmaz.';

  @override
  String get sectionAdvanced => 'Gelişmiş';

  @override
  String get tlsFragment => 'TLS parçalama';

  @override
  String get tlsFragmentAuto => 'Otomatik';

  @override
  String get tlsFragmentAutoHint =>
      'Normal bağlantı kurulamazsa diğer yöntemleri dener.';

  @override
  String get tlsFragmentOff => 'Kapalı';

  @override
  String get tlsFragmentFirstByte => 'İlk bayt';

  @override
  String get tlsFragmentSni => 'Sunucu adı (SNI)';

  @override
  String get tlsFragmentFirstByteHint =>
      'TLS başlığını ilk baytta böler (0x16)';

  @override
  String get tlsFragmentSniHint =>
      'Sunucu adını (SNI) birkaç TCP paketine böler';

  @override
  String get tlsFragmentRecord => 'TLS kaydı';

  @override
  String get tlsFragmentRecordHint =>
      'Sunucu adını (SNI) iki TLS kaydına böler';

  @override
  String get tlsFragmentOffHint => 'Normal TLS bağlantısı';

  @override
  String get sectionBypass => 'Mozilla settings';

  @override
  String get sharedRelay => 'Paylaşılan aktarıcı';

  @override
  String get sharedRelayHint =>
      'Mozilla bölgenizi engellerse uygulamanın paylaşılan aktarıcılarını kullanın. Etkin kişisel aktarıcı önceliklidir.';

  @override
  String get personalRelay => 'Kişisel aktarıcı';

  @override
  String get apiRelay => 'Aktarma sunucusu';

  @override
  String get apiRelayUse => 'Aktarma sunucusunu kullan';

  @override
  String get apiRelayHint =>
      'Kendi Cloudflare Worker\'ınız veya kendi barındırmanızdaki relay.php.\nYalnızca Mozilla doğrudan yanıt vermediğinde kullanılır: ondan giriş, hesaplar ve sunucu listesi geçer, VPN trafiği geçmez.';

  @override
  String get upstreamProxy => 'Üst proxy';

  @override
  String get upstreamProxyOn => 'Üst proxy açık';

  @override
  String get upstreamProxyAddress => 'Proxy adresi';

  @override
  String get upstreamProxyPort => 'Port';

  @override
  String get upstreamProxyHint =>
      'Mozilla bağlantısı bu proxy üzerinden geçer; Mozilla\'yı engelleyen veya yavaşlatan ağlar için.\nProxy bu cihazda çalışıyorsa onu VPN dışında bırakın.';

  @override
  String get upstreamProxyInvalid => 'Proxy adresini girin, örneğin 127.0.0.1.';

  @override
  String get upstreamProxyInvalidPort => '1 ile 65535 arasında bir port girin.';

  @override
  String get upstreamProxyOwn =>
      'Bu, uygulamanın kendi proxy\'si. Başka bir tane girin.';

  @override
  String get apiRelayInvalid => 'https:// adresi olmalıdır.';

  @override
  String get listenAddress => 'Proxy erişimi';

  @override
  String get listenLocal => '127.0.0.1 · yalnızca bu cihaz';

  @override
  String get listenAll => '0.0.0.0 · tüm ağlar (LAN)';

  @override
  String get proxyUsername => 'Proxy kullanıcı adı';

  @override
  String get proxyPassword => 'Proxy parolası';

  @override
  String get proxyLoginHint =>
      'Uygulamalar bu bilgilerle bağlanmalıdır. Parolasız kullanım için ikisini de boş bırakın.';

  @override
  String get loginBothOrNone =>
      'İkisini de doldurun ya da ikisini de boş bırakın.';

  @override
  String get proxyLogin => 'Proxy kullanıcı adı ve parolası';

  @override
  String get idleSleep => 'Boşta kalınca uykuya geç';

  @override
  String get sleepNever => 'Asla';

  @override
  String sleepMinutes(int count) {
    return '$count dakika';
  }

  @override
  String get sleepHour => '1 saat';

  @override
  String get showPublicIp => 'Genel IP\'yi göster';

  @override
  String get speedInNotification => 'Bildirimde hızı göster';

  @override
  String get showAppModeSwitch => 'Hızlı VPN modu değiştirme';

  @override
  String get liveTraffic => 'Anlık hız';

  @override
  String get totalTraffic => 'Toplam trafik';

  @override
  String get verboseLogs => 'Ayrıntılı günlükler';

  @override
  String get webDashboard => 'Web paneli';

  @override
  String get webDashboardOpen => 'Aç';

  @override
  String get webDashboardHint => 'Gelişmiş ayarlar ve daha fazla araç';

  @override
  String numberInvalid(int min, int max) {
    return '$min ile $max arasında bir sayı girin';
  }

  @override
  String get notifySwitchedTitle => 'Hesap değiştirildi';

  @override
  String notifySwitchedBody(String name) {
    return 'Şu an $name kullanılıyor.';
  }

  @override
  String get notifySignInTitle => 'Oturum açmanız gerekiyor';

  @override
  String get notifySignInBody =>
      'Hesaplar sayfasından bir hesapta yeniden oturum açın.';

  @override
  String get navAbout => 'Hakkında';

  @override
  String get appVersionLabel => 'Uygulama sürümü';

  @override
  String get coreVersionLabel => 'Çekirdek sürümü';

  @override
  String get checkUpdates => 'Güncellemeleri kontrol et';

  @override
  String get checkingUpdates => 'Kontrol ediliyor…';

  @override
  String get upToDate => 'En son sürümü kullanıyorsunuz.';

  @override
  String updateAvailable(String version) {
    return '$version sürümü mevcut.';
  }

  @override
  String updateRequired(String version) {
    return 'Lütfen $version sürümüne güncelleyin. Bu güncelleme gereklidir.';
  }

  @override
  String get download => 'İndir';

  @override
  String updateCheckFailed(String error) {
    return 'Güncellemeler kontrol edilemedi: $error';
  }

  @override
  String get updateCheckNoNetwork =>
      'BlueGate\'a ulaşılamadı. İnternet bağlantınızı kontrol edip tekrar deneyin.';

  @override
  String get updateNow => 'Güncelle';

  @override
  String updateDownloading(String version) {
    return '$version sürümü indiriliyor…';
  }

  @override
  String updateReady(String version) {
    return '$version sürümü kurulmaya hazır.';
  }

  @override
  String updateInstalling(String version) {
    return '$version sürümü kuruluyor. Uygulama kapanıp yeniden açılacak.';
  }

  @override
  String updateFailed(String version) {
    return '$version sürümüne güncellenemedi.';
  }

  @override
  String updateDone(String version) {
    return '$version sürümüne güncellendi.';
  }

  @override
  String updateRolledBack(String version) {
    return '$version sürümüne güncelleme tamamlanmadı, bu yüzden uygulama önceki sürüme döndü.';
  }

  @override
  String get tapToConnect => 'Bağlanmak için tıklayın';

  @override
  String get tapToDisconnect => 'Bağlantıyı kesmek için tıklayın';

  @override
  String get startOnBoot => 'Açılışta başlat';

  @override
  String get connectOnStartup => 'Açılışta bağlan';

  @override
  String get autostartShowsWindow => 'Uygulama penceresini göster';

  @override
  String get proxyServiceActive => 'Proxy hizmeti etkin';

  @override
  String get navHome => 'Ana sayfa';

  @override
  String get groupApp => 'Uygulama';

  @override
  String get groupNetwork => 'Ağ';

  @override
  String get stateOff => 'Bağlı değil';

  @override
  String get tapToConnectPhone => 'Bağlanmak için dokunun';

  @override
  String get tapToDisconnectPhone => 'Bağlantıyı kesmek için dokunun';

  @override
  String get tapToConnectTv => 'Bağlanmak için OK tuşuna basın';

  @override
  String get tapToDisconnectTv => 'Bağlantıyı kesmek için OK tuşuna basın';

  @override
  String lanAddress(String address) {
    return 'LAN $address';
  }

  @override
  String get recommendedLocation => 'Önerilen konum';

  @override
  String dataLeftOf(String limit) {
    return '/ $limit';
  }

  @override
  String get homeLocation => 'Konum';

  @override
  String get connectedTo => 'Bağlı konum';

  @override
  String get vpnNotAllowed =>
      'VPN için izniniz gerekiyor. Düğmeye tekrar dokunun ve izin verin.';

  @override
  String get dataUsedTitle => 'Kullanılan veri';

  @override
  String get monthlyData => 'Veri';

  @override
  String get bypassApps => 'Uygulama bazlı proxy';

  @override
  String get appClipboardImport => 'Panodan içe aktar';

  @override
  String get appClipboardExport => 'Panoya aktar';

  @override
  String get appClipboardUnavailable => 'Panoya erişilemedi.';

  @override
  String get appClipboardNoMatches =>
      'Panodaki paket adlarıyla eşleşen yüklü uygulama yok.';

  @override
  String get appClipboardMerge => 'Birleştir';

  @override
  String get appClipboardReplace => 'Değiştir';

  @override
  String appClipboardImportPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count yüklü uygulama eşleşti. Eşleşmeler mevcut seçime eklensin mi, yoksa seçimin yerini mi alsın?',
    );
    return '$_temp0';
  }

  @override
  String appClipboardImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uygulama içe aktarıldı.',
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
  String get connectRetrying => 'Bağlanılamadı. İnternetinizi kontrol edin.';

  @override
  String get failUnreachable =>
      'Mozilla sunucularına ulaşılamadı. Başka bir internet bağlantısı deneyin.';

  @override
  String get failUpstreamProxy =>
      'Üst proxy üzerinden Mozilla\'ya ulaşılamadı. Proxy\'nin çalıştığını kontrol edin.';

  @override
  String get failInsideVpn =>
      'Bu internet zaten bir VPN üzerinden geçiyor. Onu kapatın.';

  @override
  String get failRefused =>
      'Mozilla sunucusu bağlantıyı reddetti. Birkaç dakika sonra tekrar deneyin.';

  @override
  String get failLocationRefused =>
      'Bu ülke hesabınıza açık değil. Başka bir ülke seçin.';

  @override
  String get useRecommendedLocation => 'Önerilen konumu kullan';

  @override
  String exitMismatch(String exit, String chosen) {
    return 'Seçtiğiniz ülke: $chosen; IP adresinizin ülkesi: $exit.';
  }

  @override
  String get failSignIn =>
      'Bu hesabın oturumu sona erdi. Hesaplar sayfasından yeniden giriş yapın.';

  @override
  String get failQuota => 'Bu ayın verisi bitti. Başka bir hesap ekleyin.';

  @override
  String get failNotEntitled =>
      'Mozilla bu hesabın VPN kullanmasına izin vermiyor. Başka bir hesap ekleyin.';

  @override
  String get failRegion => 'Mozilla ülkenizde hizmet vermiyor.';

  @override
  String get failServer =>
      'Mozilla hizmetinde geçici bir sorun var. Uygulama kendisi tekrar deneyecek.';

  @override
  String get failNoAccount => 'Hazır hesap yok. Hesaplar sayfasını açın.';

  @override
  String get failTestSite =>
      'Sunucuya bağlandı ama siteler açılmıyor. Başka bir ülke deneyin.';

  @override
  String get failOther => 'Bağlanılamadı. Tekrar deneyin.';

  @override
  String get failNoInternet =>
      'İnternet yok. Wi-Fi\'yi veya mobil veriyi kontrol edin.';

  @override
  String get waitingForNetwork => 'İnternet bağlantısı bekleniyor…';

  @override
  String proxyStartFailed(String port) {
    return 'Proxy $port portunda başlatılamadı. Başka bir port seçin.';
  }

  @override
  String get connectionSettings => 'Bağlantı ayarları';

  @override
  String get appModeExclude => 'Seçili uygulamaları hariç tut';

  @override
  String get appModeInclude => 'Yalnızca seçili uygulamalar';

  @override
  String get appModeExcludeHint =>
      'Seçili uygulamalar VPN yerine doğrudan bağlanır: örneğin yabancı adresleri reddeden bankacılık uygulamaları.';

  @override
  String get appModeIncludeHint =>
      'Yalnızca seçili uygulamalar VPN üzerinden gider; diğerleri doğrudan bağlanır.';

  @override
  String get modeAllApps => 'Tüm uygulamalar';

  @override
  String get modeAllAppsHint => 'Tüm uygulamalar VPN üzerinden geçer';

  @override
  String get modeSelectedApps => 'Seçili uygulamalar';

  @override
  String get modeSelectedAppsHint => 'Yalnızca seçili uygulamalar';

  @override
  String selectedAppsCount(String count) {
    return 'Seçili uygulamalar  $count';
  }

  @override
  String get allTrafficThroughVpn =>
      'Telefonun tüm trafiği VPN üzerinden geçer.';

  @override
  String fromRegionList(String region) {
    return 'Önerilen: $region listesinde';
  }

  @override
  String get modeProxy => 'Proxy';

  @override
  String get connectionMode => 'Bağlantı modu';

  @override
  String get modeProxyHint =>
      'Yalnızca proxy ayarı yapılmış uygulamalar proxy\'den geçer.';

  @override
  String get modeSystemProxyHint =>
      'Windows ve çoğu uygulama proxy üzerinden geçer.';

  @override
  String get modeSystemProxyHintOther =>
      'Tarayıcılar ve çoğu uygulama proxy üzerinden geçer.';

  @override
  String get suggestedApps => 'Önerilen uygulamalar';

  @override
  String get showSystemApps => 'Sistem uygulamalarını göster';

  @override
  String suggestedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count önerilen uygulama seçildi',
      one: '1 önerilen uygulama seçildi',
      zero: 'Önerilen uygulamalar zaten seçili',
    );
    return '$_temp0';
  }

  @override
  String get autoSection => 'Otomatik';

  @override
  String get locationsSection => 'Konumlar';

  @override
  String get dnsSummaryOk => 'Şifreli DNS çalışıyor';

  @override
  String dnsSummaryFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alan adı çözümlenemedi',
      one: '1 alan adı çözümlenemedi',
    );
    return '$_temp0';
  }

  @override
  String dnsVia(String server) {
    return '$server üzerinden';
  }

  @override
  String dnsSummaryDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ağınızın DNS\'i $count alan adı için filtreleme adresi döndürdü. Bu uygulama bu yanıtları kullanmaz.',
      one: 'Ağınızın DNS\'i 1 alan adı için filtreleme adresi döndürdü. Bu uygulama o yanıtı kullanmaz.',
    );
    return '$_temp0';
  }

  @override
  String get dnsAnswer => 'Yanıt:';

  @override
  String get dnsNetworkAnswer => 'Ağ DNS\'i:';

  @override
  String get dnsFiltered => 'filtrelendi';

  @override
  String get rulesSyntaxTitle => 'Her satıra bir kural';

  @override
  String get ruleDomain => 'Site ve alt alan adları';

  @override
  String get ruleFull => 'Yalnızca bu alan adı';

  @override
  String get ruleKeyword => 'Bu kelimeyi içeren alan adları';

  @override
  String get ruleGeosite => 'Geo dosyalarında bir etiketteki siteler';

  @override
  String get ruleGeoip => 'Geo dosyalarında bir ülkenin IP adresleri';

  @override
  String get ruleIp => 'Bir IP adresi veya ağ';

  @override
  String get modeVpn => 'VPN';

  @override
  String get modeProxyOnly => 'Yalnızca proxy';

  @override
  String get noNetwork =>
      'İnternet bağlantısı yok. Wi-Fi\'yi veya mobil veriyi açın.';

  @override
  String get blockAds => 'Reklamları engelle';

  @override
  String systemProxyTakenBy(String address) {
    return 'Başka bir program sistem proxy\'sini $address olarak değiştirdi, bu yüzden trafik VPN\'den geçmiyor.';
  }

  @override
  String get systemProxyTakenOff =>
      'Başka bir program sistem proxy\'sini kapattı, bu yüzden trafik VPN\'den geçmiyor.';

  @override
  String get setSystemProxyAgain => 'Yeniden ayarla';

  @override
  String get modeTun => 'TUN';

  @override
  String modeTunHint(String os) {
    return 'Tüm $os trafiği VPN üzerinden geçer.';
  }

  @override
  String get osWindows => 'Windows';

  @override
  String get osLinux => 'Linux';

  @override
  String get osMacos => 'macOS';

  @override
  String get tunInstallWaiting =>
      'TUN hizmetini yüklemek için izin bekleniyor…';

  @override
  String get tunInstallCancelled =>
      'TUN modu bir kez yönetici izni gerektirir. İzin verilmedi, bu yüzden mod değişmedi.';

  @override
  String tunInstallFailed(String error) {
    return 'TUN hizmeti yüklenemedi: $error';
  }

  @override
  String get tunStarting => 'TUN modu açılıyor…';

  @override
  String get tunFailed => 'TUN modu açılamadı. Yeniden deneniyor…';

  @override
  String get tunLost =>
      'TUN modu beklenmedik şekilde kapandı. Yeniden deneniyor…';

  @override
  String get tunNotRunning => 'TUN hizmeti çalışmıyor. Yeniden deneniyor…';

  @override
  String get tunMissing => 'TUN hizmeti yüklü değil.';

  @override
  String get tunOutdated =>
      'TUN hizmeti bu uygulamadan eski. TUN modunu kullanmak için yeniden yükleyin.';

  @override
  String get tunAppOutdated =>
      'TUN hizmeti bu uygulamadan yeni. TUN modunu kullanmak için uygulamayı güncelleyin.';

  @override
  String get tunBusy =>
      'BlueGate VPN\'in başka bir kopyası TUN modunu kullanıyor.';

  @override
  String get tunNoDriver =>
      'Sistemin TUN sürücüsü kullanılamıyor. Bilgisayarı yeniden başlatıp tekrar deneyin.';

  @override
  String get tunInstall => 'Yükle';

  @override
  String get tunInstallAgain => 'Yeniden yükle';

  @override
  String get trayTunMode => 'TUN modu (tüm uygulamalar)';

  @override
  String get removeTunService => 'TUN hizmetini kaldır';

  @override
  String get removeTunServiceHint =>
      'TUN modunun kullandığı sistem hizmetini kaldırır. TUN yeniden seçildiğinde yeniden yüklenir.';

  @override
  String get tunServiceRemoved => 'TUN hizmeti kaldırıldı.';

  @override
  String get tunInstallPrompt =>
      'BlueGate VPN, TUN modu için hizmeti yüklemek istiyor.';

  @override
  String get tunRemovePrompt =>
      'BlueGate VPN, TUN modunun hizmetini kaldırmak istiyor.';

  @override
  String tunRemoveFailed(String error) {
    return 'TUN hizmeti kaldırılamadı: $error';
  }

  @override
  String get sectionTun => 'TUN ayarları';

  @override
  String get tunPrograms => 'VPN\'i atlayan programlar';

  @override
  String get tunProgramsHint =>
      'Mozilla üzerinden değil, doğrudan bağlanırlar. Yalnızca VPN olmadan çalışan programlar için.';

  @override
  String get tunProgramsEmpty => 'Henüz program yok.';

  @override
  String get addProgram => 'Program ekle';

  @override
  String get programFiles => 'Programlar';

  @override
  String get tunProgramAll => 'Tüm trafik';

  @override
  String get tunProgramAllHint => 'Programın tamamı doğrudan bağlanır.';

  @override
  String get tunProgramUdp => 'Yalnızca UDP';

  @override
  String get tunProgramUdpHint =>
      'Yalnızca UDP\'si doğrudan bağlanır; geri kalanı VPN\'den geçer.';

  @override
  String get udpNoticeSetting => 'Engellenen UDP bildirimi';

  @override
  String udpNoticeBody(String program) {
    return '$program programının UDP trafiği VPN\'den geçmez.';
  }

  @override
  String get dontShowAgain => 'Bir daha gösterme';

  @override
  String get addRunningProgram => 'Çalışan programlardan';

  @override
  String get addProgramFile => 'Dosya seç…';

  @override
  String get addProgramName => 'Ad yaz…';

  @override
  String get programNameHint =>
      'Programın dosya adı, ör. steam.exe; * herhangi bir metin demektir (steam*, Steam\'in tüm programlarıdır).';

  @override
  String get runningProgramsEmpty => 'Çalışan başka program yok.';

  @override
  String get tabLog => 'Günlük';

  @override
  String get tabConnections => 'Bağlantılar';

  @override
  String get connectionsEmpty => 'Henüz bağlantı yok.';

  @override
  String connectionsOpen(int count) {
    return '$count açık';
  }

  @override
  String get connTime => 'Zaman';

  @override
  String get connRoute => 'Kural';

  @override
  String get connDestination => 'Hedef';

  @override
  String get connInbound => 'Giriş';

  @override
  String get connProtocol => 'Protokol';

  @override
  String get connColumns => 'Sütunlar';

  @override
  String get connTraffic => 'Trafik';

  @override
  String get connDuration => 'Süre';

  @override
  String get connRouteVpn => 'Proxy';

  @override
  String get connRouteDirect => 'Doğrudan';

  @override
  String get connRouteBlocked => 'Engellendi';

  @override
  String get connRoutePort => 'Port reddedildi';

  @override
  String get connRouteFailed => 'Başarısız';

  @override
  String get testRelay => 'Röle sağlığını test et';

  @override
  String get relayTestTitle => 'Röle sağlık testi';

  @override
  String get relayTestHint =>
      'Yalnızca röle kontrol edilir. Mozilla isteği veya hesap bilgisi gönderilmez.';

  @override
  String get relayTestPassed => 'Röle hazır';

  @override
  String get relayTestFailed => 'Rölenin sağlığı doğrulanamadı';

  @override
  String get relayTestCopy => 'Raporu kopyala';

  @override
  String get relayTestInterrupted => 'Test, tam sonuç alınmadan sona erdi.';

  @override
  String get warp => 'WARP';

  @override
  String get warpHint =>
      'Ağınız Mozilla\'yı engellediğinde bağlantı Cloudflare\'in WARP\'ı üzerinden geçer.';

  @override
  String get warpUnavailable => 'WARP bu sürümde yok.';

  @override
  String get warpServer => 'WARP sunucusu';

  @override
  String get warpSitesSee => 'Sitelerin gördüğü';

  @override
  String get warpLog => 'WARP günlüğü';

  @override
  String get warpHelped => 'WARP ile bağlandı';

  @override
  String get warpNetwork => 'Ağınız';

  @override
  String get warpTest => 'WARP\'ı test et';

  @override
  String get warpTesting => 'Test ediliyor…';

  @override
  String get warpTestFailed => 'Çalışmadı';

  @override
  String get connRouteWarp => 'WARP';

  @override
  String get warpExit => 'WARP\'ın kendi çıkışı';

  @override
  String get warpLogCopy => 'Günlüğü kopyala';

  @override
  String get warpLogClear => 'Günlüğü temizle';

  @override
  String get warpPath => 'Bağlantı yolu';

  @override
  String get warpOnlyWarnTitle => 'Yalnızca WARP kullanılsın mı?';

  @override
  String get warpOnlyWarn =>
      'Mozilla kullanılmayacak ve tüm bağlantılar WARP üzerinden gidecek. Emin misiniz?';

  @override
  String get warpOnlyConfirm => 'Aç';

  @override
  String get failWarp => 'WARP bağlanmak için bir yol arıyor. Lütfen bekleyin.';

  @override
  String get upstreamProxyTest => 'Test et';

  @override
  String get upstreamProxyWorks => 'Proxy çalışıyor';

  @override
  String get upstreamProxyNoAnswer =>
      'Bu proxy üzerinden yanıt gelmedi. Adresi, portu ve giriş bilgilerini kontrol edin.';

  @override
  String get warpMode => 'WARP modu';

  @override
  String get warpModeAuto => 'Otomatik';

  @override
  String get warpModeAutoHint =>
      'Önce Mozilla\'ya doğrudan bağlanır, olmazsa WARP üzerinden.';

  @override
  String get warpModeAlways => 'Her zaman WARP üzerinden';

  @override
  String get warpModeAlwaysHint =>
      'Mozilla\'ya bağlantı her zaman WARP üzerinden geçer.';

  @override
  String get warpModeOnly => 'Yalnızca WARP';

  @override
  String get warpModeOnlyHint =>
      'Mozilla atlanır ve her şey WARP üzerinden gider.';

  @override
  String get warpModeOff => 'Kapalı';

  @override
  String get warpModeOffHint => 'WARP kullanılmaz.';

  @override
  String get failWarpGaveUp => 'WARP bağlanamadı. Tekrar deneyin.';

  @override
  String get resetSettings => 'Ayarları sıfırla';

  @override
  String get resetSettingsText =>
      'Varsayılan ayarlara dönmek istediğinizden emin misiniz?';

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
  String get psiphonRoute => 'Rota';

  @override
  String get psiphonRoutePsiphon => 'Psiphon';

  @override
  String get psiphonRouteWarpPsiphon => 'WARP -> Psiphon';

  @override
  String get psiphonRoutePsiphonWarp => 'Psiphon -> WARP';

  @override
  String get psiphonStartCountry => 'Psiphon başlangıç ülkesi';

  @override
  String psiphonFinalWarpExit(String country) {
    return 'Son WARP çıkışı: $country';
  }

  @override
  String get psiphonWarpCountryAuto => 'WARP ülkesi: otomatik';

  @override
  String get psiphonReverseProtocolNote =>
      'Psiphon → WARP, MASQUE katmanı protokolü gerektirir; MASQUE\'a geçildi.';

  @override
  String get psiphonCountry => 'Ülke';

  @override
  String get psiphonAutomaticHint => 'Psiphon çıkış ülkesini sizin için seçer.';

  @override
  String get psiphonCountryUnavailable => 'Şu anda kullanılamıyor';

  @override
  String get psiphonExitBadge => 'Çıkış';

  @override
  String psiphonActualExit(String country) {
    return 'Gerçek çıkış: $country';
  }

  @override
  String get psiphonNoCountries => 'Henüz ülke yok';

  @override
  String get psiphonNoCountriesHint =>
      'Bir kez bağlanın, kullanılabilir ülkeler burada görünsün.';

  @override
  String get psiphonProtocol => 'Protokol';

  @override
  String get psiphonConnect => 'Bağlan';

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
  String get psiphonDisconnect => 'Bağlantıyı kes';

  @override
  String get psiphonAdvanced => 'Gelişmiş ayarlar';

  @override
  String get psiphonUdpNote =>
      'Psiphon rotalarında yalnızca DNS UDP kullanır; diğer UDP (aramalar, oyunlar, QUIC) engellenir ve asla doğrudan gönderilmez.';

  @override
  String get psiphonErrorBusy => 'Başka bir Psiphon işlemi zaten çalışıyor.';

  @override
  String get psiphonErrorConnected => 'Bu işlemden önce bağlantıyı kesin.';

  @override
  String get psiphonErrorEngineMissing => 'Psiphon motoru bu sürümde yok.';

  @override
  String get psiphonErrorConfig => 'Psiphon yapılandırması kullanılamıyor.';

  @override
  String get psiphonErrorProbe =>
      'Bağlantı trafik taşımadı. Başka bir ülke veya protokol deneyin.';

  @override
  String get psiphonErrorStart => 'Bağlantı motoru başlatılamadı.';

  @override
  String get psiphonErrorGeneric => 'Bir şeyler ters gitti. Tekrar deneyin.';

  @override
  String get psiphonPencilCommon => 'Genel';

  @override
  String get psiphonPencilScan => 'Tarama modu';

  @override
  String get psiphonScanTurbo => 'Turbo';

  @override
  String get psiphonValueBalanced => 'Dengeli';

  @override
  String get psiphonScanThorough => 'Kapsamlı';

  @override
  String get psiphonScanVerified => 'Doğrulanmış';

  @override
  String get psiphonScanIronclad => 'Zırhlı';

  @override
  String get psiphonPencilObfuscation => 'Gizleme';

  @override
  String get psiphonValueAuto => 'Otomatik';

  @override
  String get psiphonValueOff => 'Kapalı';

  @override
  String get psiphonObfuscationLight => 'Hafif';

  @override
  String get psiphonObfuscationFirewall => 'Güvenlik duvarı';

  @override
  String get psiphonObfuscationGfw => 'GFW';

  @override
  String get psiphonObfuscationAggressive => 'Agresif';

  @override
  String get psiphonPencilIpVersion => 'IP sürümü';

  @override
  String get psiphonIpBoth => 'IPv4 + IPv6';

  @override
  String get psiphonPencilDns => 'Tünel içinde DNS';

  @override
  String get psiphonPencilDnsHint =>
      'Virgülle ayrılmış en fazla 4 IP adresi. Boş: varsayılan.';

  @override
  String get psiphonPencilExitCountry => 'WARP çıkış ülkesi';

  @override
  String get psiphonPencilExitHint => 'WARP çıkış ülkesi otomatik seçilir.';

  @override
  String get psiphonPencilQuickReconnect => 'Hızlı yeniden bağlanma';

  @override
  String get psiphonPencilQuickReconnectHint =>
      'Kopmadan sonra hızlıca yeniden bağlan.';

  @override
  String get psiphonPencilReconnectDelay =>
      'Yeniden bağlanma gecikmesi (saniye)';

  @override
  String get psiphonPencilZeroDefault => '0 veya boş: varsayılan.';

  @override
  String get psiphonPencilTransport => 'Taşıma';

  @override
  String get psiphonPencilEndpoint => 'Endpoint';

  @override
  String get psiphonPencilOuterEndpoint => 'Dış endpoint';

  @override
  String get psiphonPencilInnerEndpoint => 'İç endpoint';

  @override
  String get psiphonPencilEndpointHint => 'IP:port. Boş: otomatik.';

  @override
  String get psiphonPencilSni => 'SNI';

  @override
  String get psiphonPencilSniHint =>
      'Bir hazır ayar veya ana bilgisayar adı, örn. example.com.';

  @override
  String get psiphonPencilFragment => 'TLS parçalama';

  @override
  String get psiphonPencilFragmentSize => 'Parça boyutu (bayt)';

  @override
  String get psiphonPencilFragmentDelay => 'Parça gecikmesi (ms)';

  @override
  String get psiphonPencilEch => 'ECH';

  @override
  String get psiphonPencilOpener => 'Opener';

  @override
  String get psiphonPencilKeepalive => 'Keepalive (saniye)';

  @override
  String get psiphonPencilNat64 => 'NAT64';

  @override
  String get psiphonPencilNat64Custom => 'Ülke listesi';

  @override
  String get psiphonPencilNat64Hint =>
      'Virgülle ayrılmış ülke kodları, örn. DE, NL.';

  @override
  String get psiphonPencilConnection => 'Bağlantı';

  @override
  String get psiphonConnectionCdn => 'CDN';

  @override
  String get psiphonConnectionDirect => 'Doğrudan';

  @override
  String get psiphonPencilCdnSets => 'CDN kümeleri';

  @override
  String get psiphonPencilCdnHint => 'En az birini seçin.';

  @override
  String get psiphonPencilReadyTimeout => 'Hazır olma zaman aşımı (saniye)';

  @override
  String get psiphonPencilReadyTimeoutHint =>
      '10 ile 600 arası. Varsayılan: 180.';

  @override
  String psiphonPencilResetProtocol(String protocol) {
    return '$protocol sıfırla';
  }

  @override
  String get psiphonPencilResetAll => 'Tüm gelişmiş ayarları sıfırla';

  @override
  String get psiphonPencilResetProtocolBody =>
      'Bu protokolün gelişmiş ayarları varsayılanlara döner. Kaydet\'e basana kadar hiçbir şey kaydedilmez.';

  @override
  String get psiphonPencilResetAllBody =>
      'Tüm gelişmiş ayarlar varsayılanlara döner. Rota, protokol ve ülke kalır. Kaydet\'e basana kadar hiçbir şey kaydedilmez.';

  @override
  String get psiphonPencilSaved => 'Gelişmiş ayarlar kaydedildi.';

  @override
  String get psiphonPencilSavedLive =>
      'Kaydedildi ve uygulandı. Yeni ayarlar trafiği geçirdi, bu yüzden kalıyor.';

  @override
  String get psiphonPencilRolledBack => 'Önceki ayarlarınız hâlâ kullanılıyor.';

  @override
  String get psiphonPencilErrorDns => 'En fazla 4 geçerli DNS IP adresi girin.';

  @override
  String get psiphonPencilErrorReconnectDelay =>
      'Yeniden bağlanma gecikmesi 0 ile 120 saniye arasında olmalıdır.';

  @override
  String get psiphonPencilErrorEndpoint =>
      'Endpointi IP:port olarak girin veya boş bırakın.';

  @override
  String get psiphonPencilErrorEndpointsDiffer =>
      'Dış ve iç endpoint farklı olmalıdır.';

  @override
  String get psiphonPencilErrorSni =>
      'SNI için bir hazır ayar veya geçerli ana bilgisayar adı girin.';

  @override
  String get psiphonPencilErrorFragmentSize =>
      'Parça boyutu 0 ile 512 arasında olmalıdır.';

  @override
  String get psiphonPencilErrorFragmentDelay =>
      'Parça gecikmesi 0 ile 1000 ms arasında olmalıdır.';

  @override
  String get psiphonPencilErrorKeepalive =>
      'Keepalive 0 ile 120 saniye arasında olmalıdır.';

  @override
  String get psiphonPencilErrorNat64 =>
      'Ülke kodlarını virgülle girin, örn. DE, NL.';

  @override
  String get psiphonPencilErrorCdnSets => 'En az bir CDN kümesi seçin.';

  @override
  String get psiphonPencilErrorReadyTimeout =>
      'Hazır olma zaman aşımı 10 ile 600 saniye arasında olmalıdır.';

  @override
  String get psiphonErrorInvalidSettings =>
      'Bazı ayarlar geçerli değil. Kontrol edip tekrar deneyin.';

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
      'Motor en iyi endpoint\'i kendisi tarar ve otomatik kaydeder. Birkaç dakika sürebilir.';

  @override
  String get psiphonScanStart => 'Start scan';

  @override
  String get psiphonScanCancel => 'Cancel scan';

  @override
  String psiphonScanRunning(String elapsed) {
    return 'Taranıyor… $elapsed';
  }

  @override
  String psiphonScanFound(String elapsed) {
    return 'Endpoint bulundu ve kaydedildi ($elapsed).';
  }

  @override
  String psiphonScanNotFound(String elapsed) {
    return 'Endpoint bulunamadı ($elapsed). Önceki endpoint korundu.';
  }

  @override
  String get psiphonScanCancelled =>
      'Tarama iptal edildi. Önceki endpoint korundu.';

  @override
  String get psiphonScanFailed => 'The scan could not finish.';

  @override
  String get psiphonActionsDisconnectedOnly =>
      'Disconnect before using these actions.';

  @override
  String get psiphonCatalogConfig => 'Yapılandırma';

  @override
  String get psiphonCatalogHint =>
      'Hizmetiniz tarafından sağlanır. Değişiklikleriniz her yapılandırma için ayrı kaydedilir.';

  @override
  String get psiphonCatalogEdited => 'Düzenlendi';

  @override
  String get psiphonCatalogResetProtocolBody =>
      'Bu protokolün ayarları sağlanan yapılandırmaya döner. Kaydet\'e dokunana kadar hiçbir şey kaydedilmez.';

  @override
  String get psiphonCatalogResetAllBody =>
      'Rota, protokol ve ülke dahil tüm ayarlar sağlanan yapılandırmaya döner. Kaydet\'e dokunana kadar hiçbir şey kaydedilmez.';

  @override
  String get psiphonSettings => 'Psiphon ayarları';

  @override
  String psiphonConnectedTo(String country) {
    return '$country ülkesine bağlı';
  }

  @override
  String get psiphonCountryWarpOnly => 'Yalnızca WARP rotasında kullanılmaz.';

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
