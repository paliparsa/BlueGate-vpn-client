// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get appTitle => 'BlueGate VPN';

  @override
  String get navOverview => 'نمای کلی';

  @override
  String get navAccounts => 'حساب‌ها';

  @override
  String get navSettings => 'تنظیمات';

  @override
  String get stateConnected => 'متصل';

  @override
  String get stateConnecting => 'در حال اتصال…';

  @override
  String get stateDisconnecting => 'در حال قطع اتصال…';

  @override
  String get stateWaiting => 'در انتظار';

  @override
  String get waitingForAccount =>
      'برای اتصال، در بخش حساب‌ها یک Firefox Account اضافه کنید.';

  @override
  String get waitingForEnabledAccount =>
      'همه حساب‌ها خاموش هستند. یکی را در صفحه حساب‌ها روشن کنید.';

  @override
  String get stateError => 'خطا';

  @override
  String get stateUnknown => 'نامشخص';

  @override
  String get restartProxy => 'راه‌اندازی دوباره پروکسی';

  @override
  String copied(String value) {
    return '$value کپی شد';
  }

  @override
  String get activeAccount => 'حساب فعال';

  @override
  String get noActiveAccount => 'حساب فعالی نیست';

  @override
  String get quotaNotRead => 'حجم هنوز خوانده نشده';

  @override
  String get unlimited => 'نامحدود';

  @override
  String usedOf(String used, String limit) {
    return '$used از $limit مصرف شده';
  }

  @override
  String resets(String date) {
    return 'ریست در $date';
  }

  @override
  String switchAt(int percent) {
    return 'تعویض حساب در $percent٪';
  }

  @override
  String get publicIp => 'IP عمومی';

  @override
  String get testConnection => 'تست اتصال';

  @override
  String get testing => 'در حال تست…';

  @override
  String get testFailed => 'ناموفق';

  @override
  String milliseconds(int value) {
    return '$value میلی‌ثانیه';
  }

  @override
  String get justNow => 'همین الان';

  @override
  String minutesAgo(int n) {
    return '$n دقیقه پیش';
  }

  @override
  String hoursAgo(int n) {
    return '$n ساعت پیش';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count روز پیش',
    );
    return '$_temp0';
  }

  @override
  String atTime(String time) {
    return 'ساعت $time';
  }

  @override
  String durationDays(int d, int h) {
    return '$d روز و $h ساعت';
  }

  @override
  String durationHours(int h, int m) {
    return '$h ساعت و $m دقیقه';
  }

  @override
  String durationMinutes(int m, int s) {
    return '$m دقیقه و $s ثانیه';
  }

  @override
  String durationSeconds(int s) {
    return '$s ثانیه';
  }

  @override
  String accountsGuide(String size) {
    return 'هر حساب Firefox ماهی $size حجم دارد. می‌توانید چند حساب اضافه کنید؛ وقتی حجم یکی تمام شود، برنامه خودش به حساب بعدی می‌رود.';
  }

  @override
  String get accountsGuideUnlimited =>
      'حجم ماهانه حساب‌های Firefox در حال حاضر نامحدود است.';

  @override
  String accountsOrderNote(int percent) {
    return 'به ترتیب همین فهرست؛ هر حساب تا $percent٪ و آخرین حساب تا تمام شدن حجم.';
  }

  @override
  String get addAccount => 'افزودن حساب';

  @override
  String lowQuotaNotice(String size) {
    return 'حجم این حساب رو به اتمام است. با افزودن یک حساب دیگر، $size حجم بیشتر خواهید داشت.';
  }

  @override
  String get noAccounts => 'هنوز حسابی نیست';

  @override
  String get noAccountsHint => 'برای اتصال یک Firefox Account اضافه کنید.';

  @override
  String get delayTestFailed =>
      'تاخیر سرورها اندازه‌گیری نشد. اینترنت را بررسی کنید.';

  @override
  String get delayFromLastTest => 'از تست قبلی';

  @override
  String get createAccountTitle => 'حساب Firefox ندارید؟';

  @override
  String get createAccountHint =>
      'در accounts.firefox.com یک حساب رایگان بسازید، بعد برگردید و «افزودن حساب» را بزنید.';

  @override
  String get moveUp => 'بالا بردن';

  @override
  String get moveDown => 'پایین بردن';

  @override
  String get statusActive => 'فعال';

  @override
  String get statusReady => 'آماده';

  @override
  String get statusNeedsSignIn => 'نیاز به ورود';

  @override
  String get statusReserved => 'رزرو';

  @override
  String get statusUnavailable => 'در دسترس نیست';

  @override
  String statusUnavailableUntil(String date) {
    return 'تا $date در دسترس نیست';
  }

  @override
  String get statusDisabled => 'غیرفعال';

  @override
  String get statusEnabled => 'فعال';

  @override
  String get useNow => 'انتخاب';

  @override
  String get signInAgain => 'ورود دوباره';

  @override
  String reasonQuotaThreshold(int percent) {
    return 'حجم این حساب به $percent٪ رسید و حساب بعدی فعال شد.';
  }

  @override
  String get reasonQuotaExhausted =>
      'حجم این ماه تمام شده؛ بعد از ریست ماهانه دوباره استفاده می‌شود.';

  @override
  String get reasonSignInRequired =>
      'برای استفاده از این حساب، دوباره وارد شوید.';

  @override
  String get reasonSignInConfirm =>
      'موزیلا می‌خواهد ورود تایید شود: «ورود دوباره» را بزنید (فقط کد لازم است).';

  @override
  String reasonSignInFailed(String detail) {
    return 'ورود خودکار ناموفق بود ($detail). دوباره وارد شوید.';
  }

  @override
  String reasonSignInWait(String time) {
    return 'ورود خودکار قبلی کمی بعد از کار افتاد؛ تلاش بعدی ساعت $time است.';
  }

  @override
  String reasonSignInRetry(String detail, String time) {
    return 'ورود خودکار کامل نشد ($detail)؛ ساعت $time دوباره تلاش می‌شود.';
  }

  @override
  String get reasonNotEntitled =>
      'موزیلا این حساب را نپذیرفت؛ بعدا دوباره تلاش می‌شود.';

  @override
  String get more => 'بیشتر';

  @override
  String get refreshQuota => 'به‌روزرسانی حجم';

  @override
  String get remove => 'حذف';

  @override
  String get removeTitle => 'حساب حذف شود؟';

  @override
  String removeBody(String name) {
    return '$name و اطلاعات ورود ذخیره‌شده آن از این کامپیوتر حذف می‌شود. بعدا می‌توانید دوباره اضافه‌اش کنید.';
  }

  @override
  String get unlimitedQuota => 'حجم نامحدود';

  @override
  String get signInTitle => 'ورود';

  @override
  String get signInIntro => 'با Firefox Account وارد شوید.';

  @override
  String get email => 'ایمیل';

  @override
  String get emailInvalid => 'ایمیل حساب را وارد کنید';

  @override
  String get password => 'رمز عبور';

  @override
  String get passwordEmpty => 'رمز عبور را وارد کنید';

  @override
  String get show => 'نمایش';

  @override
  String get hide => 'پنهان';

  @override
  String get signIn => 'ورود';

  @override
  String get continueLabel => 'ادامه';

  @override
  String get done => 'تمام';

  @override
  String get close => 'بستن';

  @override
  String get noBrowserTitle => 'این دستگاه مرورگر ندارد';

  @override
  String get noBrowserText => 'این آدرس را روی گوشی یا کامپیوتر باز کنید:';

  @override
  String get cancel => 'انصراف';

  @override
  String get back => 'بازگشت';

  @override
  String get tryAgain => 'تلاش دوباره';

  @override
  String get signingIn => 'در حال ورود…';

  @override
  String get accountReady => 'حساب آماده است';

  @override
  String get accountReadyHint => 'به انتهای فهرست حساب‌ها اضافه شد.';

  @override
  String get captchaLabel => 'حروف داخل تصویر';

  @override
  String get codeLabel => 'کد';

  @override
  String get captchaBroken => 'تصویر CAPTCHA نمایش داده نشد.';

  @override
  String stepEmailCode(String email) {
    return 'موزیلا یک کد به $email فرستاد. آن را اینجا وارد کنید.';
  }

  @override
  String get stepTotp => 'کد برنامه احراز هویت (Authenticator) را وارد کنید.';

  @override
  String stepUnblockCode(String email) {
    return 'موزیلا این ورود را غیرعادی می‌داند و یک کد رفع مسدودی به $email فرستاد. آن را اینجا وارد کنید.';
  }

  @override
  String get stepCaptcha => 'حروف داخل تصویر را وارد کنید.';

  @override
  String stepEmailLink(String email) {
    return 'لینک تاییدی را که موزیلا به $email فرستاد باز کنید. ادامه کار خودکار است.';
  }

  @override
  String get signInFailed => 'حساب اضافه نشد.';

  @override
  String get signInCancelled => 'ورود لغو شد.';

  @override
  String get signInNoAccount => 'هیچ Firefox Account با این ایمیل وجود ندارد.';

  @override
  String get signInNoAccountHint =>
      'ایمیل را بررسی کنید، یا با همین ایمیل یک Firefox Account رایگان در سایت موزیلا بسازید، آن را از صندوق ایمیلتان تایید کنید و بعد اینجا اضافه‌اش کنید.';

  @override
  String get createAccountButton => 'ساخت Firefox Account';

  @override
  String get signInWrongPassword => 'رمز عبور اشتباه است.';

  @override
  String get signInNoPassword =>
      'این حساب رمز ندارد؛ با گوگل یا اپل ساخته شده است. یک رمز بگذارید و بعد با همان رمز اینجا وارد شوید.';

  @override
  String get setPasswordButton => 'ساختن رمز';

  @override
  String get signInTooManyAttempts =>
      'تلاش‌ها بیش از حد بود. کمی صبر کنید و دوباره امتحان کنید.';

  @override
  String get signInUnblockRejected =>
      'کد رفع مسدودی پذیرفته نشد. کد آخرین ایمیل موزیلا را وارد کنید.';

  @override
  String get signInWrongCode =>
      'کد اشتباه است یا منقضی شده. کد آخرین ایمیل موزیلا را وارد کنید؛ با ارسال کد جدید، کد قبلی دیگر کار نمی‌کند.';

  @override
  String get signInWrongTotp =>
      'کد اشتباه است. کدی را که الان برنامه احراز هویت نشان می‌دهد وارد کنید.';

  @override
  String get signInTooManyCodes =>
      'کدهای اشتباه زیادی وارد شد. ورود را از اول شروع کنید.';

  @override
  String get signInTimedOut => 'ورود بیش از حد طول کشید. دوباره شروع کنید.';

  @override
  String get signInNetwork =>
      'به موزیلا وصل نشد. اینترنت را بررسی کنید و دوباره امتحان کنید.';

  @override
  String get signInDns =>
      'DNS جواب نداد. در تنظیمات، DNS سیستم را روشن کنید یا تنظیمات را به حالت پیش‌فرض برگردانید.';

  @override
  String get coreConnecting => 'در حال اتصال به هسته…';

  @override
  String get coreLost => 'ارتباط با هسته قطع شد. در حال تلاش دوباره…';

  @override
  String get cantReachCore => 'دسترسی به هسته ممکن نیست';

  @override
  String get startingCore => 'در حال اجرای هسته…';

  @override
  String get retry => 'تلاش دوباره';

  @override
  String errNoCore(String path) {
    return 'برنامه هسته کنار اپ پیدا نشد ($path).';
  }

  @override
  String errCoreExited(String detail) {
    return 'هسته متوقف شد: $detail';
  }

  @override
  String get errNotAnswering => 'هسته پاسخ نمی‌دهد.';

  @override
  String get errRefused => 'هسته اپ را نپذیرفت؛ شاید متعلق به نسخه دیگری باشد.';

  @override
  String get settingsTitle => 'تنظیمات';

  @override
  String get settingsNoMatch => 'چیزی پیدا نشد';

  @override
  String get sectionGeneral => 'عمومی';

  @override
  String get language => 'زبان';

  @override
  String get languageSystem => 'پیش‌فرض سیستم';

  @override
  String get theme => 'تم';

  @override
  String get themeSystem => 'سیستم';

  @override
  String get themeLight => 'روشن';

  @override
  String get themeDark => 'تیره';

  @override
  String get closeBehavior => 'هنگام بستن پنجره';

  @override
  String get closeAsk => 'هر بار بپرس';

  @override
  String get closeTray => 'پنهان شدن کنار ساعت';

  @override
  String get closeQuit => 'خروج از برنامه';

  @override
  String get sectionConnection => 'اتصال';

  @override
  String get localProxy => 'پروکسی محلی';

  @override
  String get systemProxy => 'پروکسی سیستم';

  @override
  String get sectionRouting => 'مسیریابی';

  @override
  String get routingDirect => 'اتصال مستقیم برای سایت‌های داخلی';

  @override
  String get routingDirectHint =>
      'سایت‌ها و IP های کشور انتخاب‌شده از VPN عبور نمی‌کنند: سریع‌تر باز می‌شوند و از حجم کم نمی‌کنند.';

  @override
  String get region => 'کشور';

  @override
  String get regionIr => 'ایران';

  @override
  String get regionCn => 'چین';

  @override
  String get regionRu => 'روسیه';

  @override
  String get regionAf => 'افغانستان';

  @override
  String get regionTr => 'ترکیه';

  @override
  String get regionId => 'اندونزی';

  @override
  String get regionBr => 'برزیل';

  @override
  String get regionNone => 'هیچ‌کدام';

  @override
  String get saved => 'ذخیره شد';

  @override
  String get dataFolder => 'پوشه داده';

  @override
  String get openFolder => 'باز کردن پوشه';

  @override
  String get unofficialNote => 'کلاینت غیررسمی. وابسته به Mozilla نیست.';

  @override
  String get closeTitle => 'پنجره بسته شود؟';

  @override
  String get closeBody =>
      'وقتی برنامه کنار ساعت پنهان باشد، VPN وصل می‌ماند. با خروج، قطع می‌شود.';

  @override
  String get rememberChoice => 'انتخابم را به خاطر بسپار';

  @override
  String get minimizeToTray => 'پنهان شدن کنار ساعت';

  @override
  String get quit => 'خروج';

  @override
  String get trayOpen => 'باز کردن';

  @override
  String get trayQuit => 'خروج';

  @override
  String get trayProxyOnly => 'فقط سرویس پروکسی';

  @override
  String get traySetSystemProxy => 'تنظیم پروکسی سیستم';

  @override
  String errPortInUse(String port) {
    return 'پورت $port در اختیار برنامه دیگری است و اپ نمی‌تواند به هسته‌اش وصل شود.';
  }

  @override
  String proxyPortInUse(String port) {
    return 'پورت $port در اختیار برنامه دیگری است و پروکسی اجرا نمی‌شود.';
  }

  @override
  String get changePort => 'تغییر پورت';

  @override
  String get portDialogTitle => 'انتخاب پورت';

  @override
  String portDialogBody(String port) {
    return 'پورت $port اشغال است. یک پورت آزاد در زیر پیشنهاد شده؛ می‌توانید پورت دیگری هم وارد کنید.';
  }

  @override
  String get portChangeBody =>
      'برنامه‌ها به این پورت وصل می‌شوند. یک پورت بین 1024 تا 65535 انتخاب کنید.';

  @override
  String get portLabel => 'پورت';

  @override
  String get portInvalid => 'یک پورت بین 1024 تا 65535 وارد کنید';

  @override
  String get portBusy => 'این پورت هم اشغال است';

  @override
  String get portInUse => 'برنامه دیگری از این پورت استفاده می‌کند';

  @override
  String get save => 'ذخیره';

  @override
  String get proxyPort => 'پورت پروکسی';

  @override
  String get appPort => 'پورت اپ';

  @override
  String get welcomeTitle => 'خوش آمدید';

  @override
  String get welcomeBody =>
      'زبان و کشورتان را انتخاب کنید. سایت‌های کشورتان مستقیم و بدون VPN باز می‌شوند؛ سریع‌تر است و از حجم کم نمی‌کند.';

  @override
  String get start => 'شروع';

  @override
  String routingSuggestTitle(String country) {
    return 'مسیریابی مستقیم برای $country؟';
  }

  @override
  String routingSuggestBody(String country) {
    return 'سایت‌ها و IP های $country مستقیم و بدون VPN باز می‌شوند. بعدا در بخش مسیریابی قابل تغییر است.';
  }

  @override
  String get yes => 'بله';

  @override
  String get notNow => 'فعلا نه';

  @override
  String get navServers => 'سرورها';

  @override
  String get navLogs => 'لاگ‌ها';

  @override
  String get realDelay => 'تاخیر واقعی';

  @override
  String noticePort(String port) {
    return 'پروکسی موزیلا به پورت $port وصل نمی‌شود. فقط پورت‌های 80، 443، 8080 و 8443 از VPN عبور می‌کنند.';
  }

  @override
  String get noticeCommand => 'این نوع اتصال در VPN پشتیبانی نمی‌شود.';

  @override
  String noticeTimes(int count, String time) {
    return '$count بار، آخرین بار $time';
  }

  @override
  String get dismiss => 'بستن';

  @override
  String get modeRecommended => 'پیشنهادی';

  @override
  String get modeFastest => 'سریع‌ترین';

  @override
  String get modeRecommendedHint => 'موزیلا لوکیشن را برایتان انتخاب می‌کند.';

  @override
  String get modeFastestHint => 'لوکیشنی با کمترین تاخیر در هر اتصال.';

  @override
  String get testDelay => 'تست تاخیر واقعی';

  @override
  String get testingDelay => 'در حال تست… ممکن است یک دقیقه طول بکشد';

  @override
  String get search => 'جستجو';

  @override
  String get noAnswer => 'بی‌پاسخ';

  @override
  String get noLocationAnswered =>
      'سرورها روی این اینترنت فیلتر هستند. در صفحه اصلی دکمه اتصال را بزنید؛ برنامه خودش راه دور زدن فیلتر را پیدا می‌کند. بعد دوباره تست کنید.';

  @override
  String get dataUsage => 'مصرف داده';

  @override
  String get usageToday => 'امروز';

  @override
  String get usageYesterday => 'دیروز';

  @override
  String get usageNone => 'هنوز مصرفی ثبت نشده است.';

  @override
  String get usageDown => 'دانلود';

  @override
  String get usageUp => 'آپلود';

  @override
  String get usageVpn => 'ترافیک VPN';

  @override
  String get usageDirect => 'ترافیک مستقیم';

  @override
  String get usageReset => 'ریست مصرف داده';

  @override
  String get usageResetTitle => 'ریست مصرف داده';

  @override
  String get usageResetBody =>
      'آمار مصرف همه روزها پاک می‌شود و قابل برگشت نیست.';

  @override
  String get usageResetConfirm => 'ریست';

  @override
  String get usageTotal => 'مجموع';

  @override
  String get usageAll => 'همه';

  @override
  String get usageWeek => '۷ روز اخیر';

  @override
  String get usageMonth => '۳۰ روز اخیر';

  @override
  String usagePage(int page, int pages) {
    return 'صفحه $page از $pages';
  }

  @override
  String get usageNewer => 'روزهای جدیدتر';

  @override
  String get usageOlder => 'روزهای قدیمی‌تر';

  @override
  String delayProgress(int done, int total) {
    return '$done از $total تست شد';
  }

  @override
  String get stopDelayTest => 'توقف';

  @override
  String testedAgo(String ago) {
    return 'تست‌شده $ago';
  }

  @override
  String delaySummary(int answered, int total) {
    return '$answered از $total پاسخ دادند';
  }

  @override
  String get noServers =>
      'هنوز سروری نیست. وقتی هسته به موزیلا وصل شود، سرورها نمایش داده می‌شوند.';

  @override
  String get levelAll => 'همه';

  @override
  String get filter => 'فیلتر';

  @override
  String get follow => 'اسکرول خودکار';

  @override
  String get clear => 'پاک کردن';

  @override
  String get copyAll => 'کپی';

  @override
  String get logsCopied => 'لاگ‌ها کپی شد';

  @override
  String get noLogs => 'هنوز لاگی نیست.';

  @override
  String get sectionAccounts => 'تعویض خودکار حساب';

  @override
  String get switchThreshold => 'تعویض حساب در';

  @override
  String get switchThresholdHint =>
      'وقتی این مقدار از حجم مصرف شود، حساب بعدی جایگزین می‌شود.';

  @override
  String get signInMethod => 'روش ورود';

  @override
  String get signInMethodBrowser => 'ورود با مرورگر';

  @override
  String get signInMethodApi => 'ورود مستقیم';

  @override
  String get browserSignInBroken => 'صفحه ورود باز نشد.';

  @override
  String get browserSignInBlocked =>
      'موزیلا درخواست نهایی افزودن حساب را نپذیرفت (خطای ۴۰۶).';

  @override
  String get browserSignInFallback => 'ورود با ایمیل و رمز عبور';

  @override
  String get backupExport => 'گرفتن بک‌آپ';

  @override
  String get backupImport => 'ایمپورت بک‌آپ';

  @override
  String backupSaved(String name) {
    return 'بک‌آپ ذخیره شد: $name';
  }

  @override
  String get backupImportTitle => 'این حساب‌ها اضافه شوند؟';

  @override
  String get backupAccountExists => 'از قبل هست؛ ورودش از بک‌آپ گرفته می‌شود';

  @override
  String get backupImportAction => 'افزودن';

  @override
  String backupImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حساب اضافه شد',
    );
    return '$_temp0';
  }

  @override
  String get sectionDns => 'DNS';

  @override
  String get dnsPreset => 'سرورهای DNS';

  @override
  String get dnsSystem => 'سیستم';

  @override
  String get dnsAuto => 'خودکار (Cloudflare، Google، Quad9)';

  @override
  String get dnsCustom => 'سفارشی';

  @override
  String get dnsCustomHint =>
      'هر خط یکی: https://…/dns-query، tls://… یا یک نشانی IP.';

  @override
  String get dnsFallback => 'استفاده از DNS سیستم اگر این‌ها پاسخ ندهند';

  @override
  String get testDns => 'تست DNS';

  @override
  String get transport => 'پروتکل';

  @override
  String get transportH3 => 'HTTP/3 (QUIC)';

  @override
  String get ipVersion => 'نسخه IP';

  @override
  String get ipVersionAuto => 'خودکار (اول IPv4، بعد IPv6)';

  @override
  String get ipVersionDual => 'هر دو هم‌زمان (Dual-Stack)';

  @override
  String get ipVersionV6First => 'اول IPv6، بعد IPv4';

  @override
  String get ipVersionV4 => 'فقط IPv4';

  @override
  String get ipVersionV6 => 'فقط IPv6';

  @override
  String get tunMtu => 'MTU';

  @override
  String get tunMtuHint =>
      'اندازه بسته‌های رابط VPN، از ۱۲۸۰ تا ۹۰۰۰. خالی: خودکار.';

  @override
  String get tunMtuInvalid => 'عددی از ۱۲۸۰ تا ۹۰۰۰، یا خالی';

  @override
  String get transportH2 => 'HTTP/2 (TCP)';

  @override
  String get transportH1 => 'HTTP/1.1 (TLS)';

  @override
  String get directRules => 'مستقیم';

  @override
  String get directRulesHint =>
      'سایت‌ها و آدرس‌های این فهرست بدون VPN و مستقیم با اینترنت خودتان باز می‌شوند. قوانین کشوری که انتخاب کرده‌اید از قبل اینجا هست: می‌توانید خطی اضافه، ویرایش یا حذف کنید. با انتخاب کشور دیگر، قوانین آن کشور جایگزین می‌شوند.';

  @override
  String get restoreRegionRules => 'بازگرداندن قوانین کشور';

  @override
  String get blockRules => 'مسدود';

  @override
  String get blockRulesHint =>
      'سایت‌ها و آدرس‌های این فهرست اصلا باز نمی‌شوند، نه مستقیم و نه از VPN: برای تبلیغات یا سایت‌هایی که نمی‌خواهید هیچ‌وقت باز شوند.';

  @override
  String get rulesTitle => 'قوانین';

  @override
  String get ruleSyntaxTitle => 'راهنمای نوشتن قانون';

  @override
  String get resolveDomains => 'اعمال قوانین IP روی دامنه‌ها';

  @override
  String get routingLists => 'فایل‌های Geo';

  @override
  String get listSource => 'منبع فهرست‌ها';

  @override
  String get listSourceCustom => 'تنظیم دستی';

  @override
  String listsUpdatedAgo(String ago) {
    return 'به‌روزرسانی: $ago';
  }

  @override
  String get updateLists => 'به‌روزرسانی فایل‌های Geo';

  @override
  String get listsUpdated => 'فایل‌های Geo به‌روز شدند.';

  @override
  String get testDestination => 'بررسی مسیر یک سایت';

  @override
  String get destinationHint => 'یک نام، نشانی یا URL';

  @override
  String get check => 'بررسی';

  @override
  String get routeDirect => 'مستقیم وصل می‌شود';

  @override
  String get routeProxy => 'از VPN عبور می‌کند';

  @override
  String get routeBlock => 'مسدود';

  @override
  String ruleMatched(String rule) {
    return 'قانون: $rule';
  }

  @override
  String get portRefusedNote => 'پروکسی موزیلا به این پورت وصل نمی‌شود.';

  @override
  String get sectionAdvanced => 'پیشرفته';

  @override
  String get tlsFragment => 'فرگمنت TLS';

  @override
  String get tlsFragmentAuto => 'خودکار';

  @override
  String get tlsFragmentAutoHint => 'اگر اتصال عادی نشد، بقیه را امتحان می‌کند';

  @override
  String get tlsFragmentOff => 'غیرفعال';

  @override
  String get tlsFragmentFirstByte => 'بایت اول';

  @override
  String get tlsFragmentSni => 'نام سرور (SNI)';

  @override
  String get tlsFragmentFirstByteHint => 'جدا کردن هدر TLS از بایت اول';

  @override
  String get tlsFragmentSniHint => 'نام سرور در چند بسته TCP';

  @override
  String get tlsFragmentRecord => 'دو تکه کردن TLS';

  @override
  String get tlsFragmentRecordHint => 'نام سرور در دو تکه TLS';

  @override
  String get tlsFragmentOffHint => 'اتصال عادی TLS';

  @override
  String get sectionBypass => 'تنظیمات Mozilla';

  @override
  String get sharedRelay => 'رله اشتراکی';

  @override
  String get sharedRelayHint =>
      'اگر موزیلا دسترسی از منطقه شما را محدود کرده، از رله‌های اشتراکی برنامه استفاده می‌شود. رله شخصیِ فعال در اولویت است.';

  @override
  String get personalRelay => 'رله شخصی';

  @override
  String get apiRelay => 'سرور رله';

  @override
  String get apiRelayUse => 'استفاده از سرور رله';

  @override
  String get apiRelayHint =>
      'Cloudflare Worker خودتان، یا فایل relay.php روی هاست خودتان.\nفقط وقتی موزیلا مستقیم جواب ندهد استفاده می‌شود: لاگین، حساب‌ها و لیست سرورها از آن عبور می‌کنند، نه ترافیک VPN.';

  @override
  String get upstreamProxy => 'پروکسی بالادستی';

  @override
  String get upstreamProxyOn => 'پروکسی بالادستی روشن است';

  @override
  String get upstreamProxyAddress => 'آدرس پروکسی';

  @override
  String get upstreamProxyPort => 'پورت';

  @override
  String get upstreamProxyHint =>
      'اتصال به موزیلا از این پروکسی عبور می‌کند؛ برای شبکه‌هایی که موزیلا را مسدود یا کند می‌کنند.\nاگر پروکسی روی همین دستگاه است، آن را از VPN خارج کنید.';

  @override
  String get upstreamProxyInvalid =>
      'آدرس پروکسی را وارد کنید؛ مثلا 127.0.0.1.';

  @override
  String get upstreamProxyInvalidPort => 'پورتی بین 1 تا 65535 وارد کنید.';

  @override
  String get upstreamProxyOwn =>
      'این پروکسی خود همین برنامه است. پروکسی دیگری وارد کنید.';

  @override
  String get apiRelayInvalid => 'باید یک آدرس https:// باشد.';

  @override
  String get listenAddress => 'دسترسی به پروکسی';

  @override
  String get listenLocal => '127.0.0.1 · فقط همین دستگاه';

  @override
  String get listenAll => '0.0.0.0 · همه شبکه‌ها (LAN)';

  @override
  String get proxyUsername => 'نام کاربری پروکسی';

  @override
  String get proxyPassword => 'رمز عبور پروکسی';

  @override
  String get proxyLoginHint =>
      'برنامه‌ها برای استفاده از پروکسی باید این‌ها را وارد کنند. برای استفاده بدون رمز، هر دو را خالی بگذارید.';

  @override
  String get loginBothOrNone => 'هر دو را پر کنید، یا هر دو را خالی بگذارید.';

  @override
  String get proxyLogin => 'نام کاربری و رمز پروکسی';

  @override
  String get idleSleep => 'توقف موقت هنگام عدم استفاده';

  @override
  String get sleepNever => 'هرگز';

  @override
  String sleepMinutes(int count) {
    return '$count دقیقه';
  }

  @override
  String get sleepHour => '۱ ساعت';

  @override
  String get showPublicIp => 'نمایش IP عمومی';

  @override
  String get speedInNotification => 'نمایش سرعت در اعلان';

  @override
  String get showAppModeSwitch => 'تغییر سریع حالت VPN';

  @override
  String get liveTraffic => 'سرعت لحظه‌ای';

  @override
  String get totalTraffic => 'ترافیک کل';

  @override
  String get verboseLogs => 'لاگ کامل';

  @override
  String get webDashboard => 'داشبورد وب';

  @override
  String get webDashboardOpen => 'باز کردن';

  @override
  String get webDashboardHint => 'تنظیمات پیشرفته و ابزارهای بیشتر';

  @override
  String numberInvalid(int min, int max) {
    return 'عددی از $min تا $max وارد کنید';
  }

  @override
  String get notifySwitchedTitle => 'حساب عوض شد';

  @override
  String notifySwitchedBody(String name) {
    return 'الان از $name استفاده می‌شود.';
  }

  @override
  String get notifySignInTitle => 'نیاز به ورود';

  @override
  String get notifySignInBody =>
      'یکی از حساب‌ها باید در صفحه حساب‌ها دوباره وارد شود.';

  @override
  String get navAbout => 'درباره';

  @override
  String get appVersionLabel => 'نسخه برنامه';

  @override
  String get coreVersionLabel => 'نسخه هسته';

  @override
  String get checkUpdates => 'بررسی به‌روزرسانی';

  @override
  String get checkingUpdates => 'در حال بررسی…';

  @override
  String get upToDate => 'آخرین نسخه را دارید.';

  @override
  String updateAvailable(String version) {
    return 'نسخه $version منتشر شده است.';
  }

  @override
  String updateRequired(String version) {
    return 'لطفا به نسخه $version به‌روزرسانی کنید. این به‌روزرسانی ضروری است.';
  }

  @override
  String get download => 'دانلود';

  @override
  String updateCheckFailed(String error) {
    return 'بررسی به‌روزرسانی ممکن نشد: $error';
  }

  @override
  String get updateCheckNoNetwork =>
      'اتصال به سرور به‌روزرسانی برقرار نشد. اتصال اینترنت را بررسی کنید و دوباره امتحان کنید.';

  @override
  String get updateNow => 'به‌روزرسانی';

  @override
  String updateDownloading(String version) {
    return 'در حال دانلود نسخه $version…';
  }

  @override
  String updateReady(String version) {
    return 'نسخه $version آماده نصب است.';
  }

  @override
  String updateInstalling(String version) {
    return 'در حال نصب نسخه $version؛ برنامه بسته و دوباره باز می‌شود.';
  }

  @override
  String updateFailed(String version) {
    return 'به‌روزرسانی به نسخه $version انجام نشد.';
  }

  @override
  String updateDone(String version) {
    return 'برنامه به نسخه $version به‌روز شد.';
  }

  @override
  String updateRolledBack(String version) {
    return 'به‌روزرسانی به نسخه $version کامل نشد و برنامه به نسخه قبلی برگشت.';
  }

  @override
  String get tapToConnect => 'برای اتصال کلیک کنید';

  @override
  String get tapToDisconnect => 'برای قطع اتصال کلیک کنید';

  @override
  String get startOnBoot => 'اجرا با روشن شدن سیستم';

  @override
  String get connectOnStartup => 'اتصال خودکار هنگام روشن شدن';

  @override
  String get autostartShowsWindow => 'نمایش پنجره برنامه';

  @override
  String get proxyServiceActive => 'سرویس پروکسی فعال';

  @override
  String get navHome => 'خانه';

  @override
  String get groupApp => 'برنامه';

  @override
  String get groupNetwork => 'شبکه';

  @override
  String get stateOff => 'قطع';

  @override
  String get tapToConnectPhone => 'برای اتصال ضربه بزنید';

  @override
  String get tapToDisconnectPhone => 'برای قطع اتصال ضربه بزنید';

  @override
  String get tapToConnectTv => 'برای اتصال OK را بزنید';

  @override
  String get tapToDisconnectTv => 'برای قطع اتصال OK را بزنید';

  @override
  String lanAddress(String address) {
    return 'شبکه محلی $address';
  }

  @override
  String get recommendedLocation => 'لوکیشن پیشنهادی';

  @override
  String dataLeftOf(String limit) {
    return 'از $limit';
  }

  @override
  String get homeLocation => 'لوکیشن';

  @override
  String get connectedTo => 'متصل به';

  @override
  String get vpnNotAllowed =>
      'VPN به اجازه شما نیاز دارد. دوباره دکمه را بزنید و اجازه دهید.';

  @override
  String get dataUsedTitle => 'حجم مصرف‌شده';

  @override
  String get monthlyData => 'حجم';

  @override
  String get bypassApps => 'انتخاب برنامه‌ها';

  @override
  String get appClipboardImport => 'وارد کردن از کلیپ‌بورد';

  @override
  String get appClipboardExport => 'کپی در کلیپ‌بورد';

  @override
  String get appClipboardUnavailable => 'دسترسی به کلیپ‌بورد ممکن نبود.';

  @override
  String get appClipboardNoMatches =>
      'نام‌های بسته در کلیپ‌بورد با هیچ برنامه نصب‌شده‌ای مطابقت ندارند.';

  @override
  String get appClipboardMerge => 'ادغام';

  @override
  String get appClipboardReplace => 'جایگزینی';

  @override
  String appClipboardImportPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count برنامه نصب‌شده پیدا شد.',
    );
    return '$_temp0 به فهرست فعلی اضافه شوند یا جای آن را بگیرند؟';
  }

  @override
  String appClipboardImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count برنامه وارد شد.',
    );
    return '$_temp0';
  }

  @override
  String appClipboardExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نام بسته کپی شد.',
    );
    return '$_temp0';
  }

  @override
  String get connectRetrying => 'اتصال برقرار نشد. اینترنت را بررسی کنید.';

  @override
  String get failUnreachable =>
      'اتصال به سرورهای موزیلا برقرار نشد. اینترنت دیگری را امتحان کنید.';

  @override
  String get failUpstreamProxy =>
      'اتصال به موزیلا از طریق پروکسی بالادستی برقرار نشد. روشن بودن پروکسی را بررسی کنید.';

  @override
  String get failInsideVpn =>
      'این اینترنت از قبل از یک VPN عبور می‌کند. آن را خاموش کنید.';

  @override
  String get failRefused =>
      'سرور موزیلا اتصال را رد کرد. چند دقیقه دیگر دوباره امتحان کنید.';

  @override
  String get failLocationRefused =>
      'این کشور برای حساب شما باز نیست. کشور دیگری انتخاب کنید.';

  @override
  String get useRecommendedLocation => 'استفاده از لوکیشن پیشنهادی';

  @override
  String exitMismatch(String exit, String chosen) {
    return '$chosen را انتخاب کردید، اما IP شما مال $exit است.';
  }

  @override
  String get failSignIn =>
      'ورود این حساب منقضی شده. از صفحه حساب‌ها دوباره وارد شوید.';

  @override
  String get failQuota => 'حجم این ماه تمام شده. حساب دیگری اضافه کنید.';

  @override
  String get failNotEntitled =>
      'این حساب از طرف موزیلا اجازه VPN ندارد. حساب دیگری اضافه کنید.';

  @override
  String get failRegion => 'سرویس موزیلا در کشور شما ارائه نمی‌شود.';

  @override
  String get failServer =>
      'سرویس موزیلا موقتا مشکل دارد. برنامه خودش دوباره تلاش می‌کند.';

  @override
  String get failNoAccount => 'هیچ حسابی آماده نیست. صفحه حساب‌ها را باز کنید.';

  @override
  String get failTestSite =>
      'به سرور وصل شد، اما سایت‌ها باز نمی‌شوند. کشور دیگری را امتحان کنید.';

  @override
  String get failOther => 'اتصال برقرار نشد. دوباره امتحان کنید.';

  @override
  String get failNoInternet =>
      'اینترنت وصل نیست. Wi-Fi یا اینترنت موبایل را بررسی کنید.';

  @override
  String get waitingForNetwork => 'منتظر اتصال اینترنت…';

  @override
  String proxyStartFailed(String port) {
    return 'پروکسی روی پورت $port اجرا نشد. پورت دیگری انتخاب کنید.';
  }

  @override
  String get connectionSettings => 'تنظیمات اتصال';

  @override
  String get appModeExclude => 'اتصال مستقیم برنامه‌های انتخاب‌شده';

  @override
  String get appModeInclude => 'فقط برنامه‌های انتخاب‌شده از VPN';

  @override
  String get appModeExcludeHint =>
      'برنامه‌های انتخاب‌شده مستقیم وصل می‌شوند، نه از VPN؛ مثلا اپ‌های بانکی که آدرس خارجی را نمی‌پذیرند.';

  @override
  String get appModeIncludeHint =>
      'فقط برنامه‌های انتخاب‌شده از VPN عبور می‌کنند؛ بقیه مستقیم وصل می‌شوند.';

  @override
  String get modeAllApps => 'تمام برنامه‌ها';

  @override
  String get modeAllAppsHint => 'عبور تمام برنامه‌ها از VPN';

  @override
  String get modeSelectedApps => 'برنامه‌های انتخابی';

  @override
  String get modeSelectedAppsHint => 'فقط برنامه‌های انتخاب‌شده';

  @override
  String selectedAppsCount(String count) {
    return 'برنامه‌های انتخاب‌شده  $count';
  }

  @override
  String get allTrafficThroughVpn => 'کل ترافیک گوشی از VPN عبور می‌کند.';

  @override
  String fromRegionList(String region) {
    return 'پیشنهادی: در فهرست $region';
  }

  @override
  String get modeProxy => 'پروکسی';

  @override
  String get connectionMode => 'حالت اتصال';

  @override
  String get modeProxyHint =>
      'فقط برنامه‌هایی که برای پروکسی تنظیم شده‌اند از آن استفاده می‌کنند.';

  @override
  String get modeSystemProxyHint =>
      'ویندوز و بیشتر برنامه‌ها از پروکسی عبور می‌کنند.';

  @override
  String get modeSystemProxyHintOther =>
      'مرورگرها و بیشتر برنامه‌ها از پروکسی عبور می‌کنند.';

  @override
  String get suggestedApps => 'برنامه‌های پیشنهادی';

  @override
  String get showSystemApps => 'نمایش برنامه‌های سیستمی';

  @override
  String suggestedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count برنامه پیشنهادی انتخاب شد',
      zero: 'برنامه‌های پیشنهادی از قبل انتخاب شده‌اند',
    );
    return '$_temp0';
  }

  @override
  String get autoSection => 'خودکار';

  @override
  String get locationsSection => 'لوکیشن‌ها';

  @override
  String get dnsSummaryOk => 'DNS رمزنگاری‌شده کار می‌کند';

  @override
  String dnsSummaryFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نام پیدا نشد',
    );
    return '$_temp0';
  }

  @override
  String dnsVia(String server) {
    return 'از طریق $server';
  }

  @override
  String dnsSummaryDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'DNS شبکه شما برای $count نام آدرس فیلترینگ داد. این برنامه برای آن‌ها از آن استفاده نمی‌کند.',
    );
    return '$_temp0';
  }

  @override
  String get dnsAnswer => 'پاسخ:';

  @override
  String get dnsNetworkAnswer => 'DNS شبکه:';

  @override
  String get dnsFiltered => 'فیلتر شده';

  @override
  String get rulesSyntaxTitle => 'هر خط یک قانون';

  @override
  String get ruleDomain => 'سایت و زیردامنه‌هایش';

  @override
  String get ruleFull => 'دقیقا همین نام';

  @override
  String get ruleKeyword => 'نام‌هایی که این کلمه را دارند';

  @override
  String get ruleGeosite => 'سایت‌های یک برچسب در فایل‌های Geo';

  @override
  String get ruleGeoip => 'آدرس‌های یک کشور در فایل‌های Geo';

  @override
  String get ruleIp => 'یک آدرس یا یک شبکه';

  @override
  String get modeVpn => 'VPN';

  @override
  String get modeProxyOnly => 'فقط پروکسی';

  @override
  String get noNetwork =>
      'اتصال اینترنت برقرار نیست. اینترنت موبایل یا Wi-Fi را روشن کنید.';

  @override
  String get blockAds => 'مسدود کردن تبلیغات';

  @override
  String systemProxyTakenBy(String address) {
    return 'برنامه دیگری پروکسی سیستم را روی $address گذاشته و ترافیک از VPN نمی‌رود.';
  }

  @override
  String get systemProxyTakenOff =>
      'برنامه دیگری پروکسی سیستم را خاموش کرده و ترافیک از VPN نمی‌رود.';

  @override
  String get setSystemProxyAgain => 'دوباره تنظیم کن';

  @override
  String get modeTun => 'حالت TUN';

  @override
  String modeTunHint(String os) {
    return 'کل ترافیک $os از VPN عبور می‌کند.';
  }

  @override
  String get osWindows => 'ویندوز';

  @override
  String get osLinux => 'لینوکس';

  @override
  String get osMacos => 'مک';

  @override
  String get tunInstallWaiting => 'در انتظار اجازه برای نصب سرویس TUN…';

  @override
  String get tunInstallCancelled =>
      'حالت TUN یک بار اجازه Administrator لازم دارد. این اجازه داده نشد و حالت عوض نشد.';

  @override
  String tunInstallFailed(String error) {
    return 'نصب سرویس TUN ممکن نشد: $error';
  }

  @override
  String get tunStarting => 'در حال روشن کردن حالت TUN…';

  @override
  String get tunFailed => 'حالت TUN روشن نشد؛ دوباره تلاش می‌شود…';

  @override
  String get tunLost => 'حالت TUN ناگهان خاموش شد؛ دوباره تلاش می‌شود…';

  @override
  String get tunNotRunning => 'سرویس TUN اجرا نمی‌شود؛ دوباره تلاش می‌شود…';

  @override
  String get tunMissing => 'سرویس TUN نصب نیست.';

  @override
  String get tunOutdated =>
      'سرویس TUN از این برنامه قدیمی‌تر است. برای استفاده از حالت TUN دوباره نصبش کنید.';

  @override
  String get tunAppOutdated =>
      'سرویس TUN از این برنامه جدیدتر است. برای استفاده از حالت TUN برنامه را به‌روز کنید.';

  @override
  String get tunBusy =>
      'حالت TUN را نسخه دیگری از BlueGate VPN استفاده می‌کند.';

  @override
  String get tunNoDriver =>
      'درایور TUN سیستم در دسترس نیست. سیستم را ری‌استارت کنید و دوباره امتحان کنید.';

  @override
  String get tunInstall => 'نصب';

  @override
  String get tunInstallAgain => 'نصب دوباره';

  @override
  String get trayTunMode => 'حالت TUN (همه برنامه‌ها)';

  @override
  String get removeTunService => 'حذف سرویس TUN';

  @override
  String get removeTunServiceHint =>
      'سرویس سیستمی که حالت TUN از آن استفاده می‌کند حذف می‌شود. با انتخاب دوباره حالت TUN، دوباره نصب می‌شود.';

  @override
  String get tunServiceRemoved => 'سرویس TUN حذف شد.';

  @override
  String get tunInstallPrompt =>
      'برای حالت TUN، سرویس BlueGate VPN باید نصب شود.';

  @override
  String get tunRemovePrompt =>
      'برای حذف حالت TUN، سرویس BlueGate VPN باید حذف شود.';

  @override
  String tunRemoveFailed(String error) {
    return 'حذف سرویس TUN ممکن نشد: $error';
  }

  @override
  String get sectionTun => 'تنظیمات TUN';

  @override
  String get tunPrograms => 'برنامه‌های بدون VPN';

  @override
  String get tunProgramsHint =>
      'مستقیم وصل می‌شوند، نه از موزیلا؛ فقط برای برنامه‌هایی که بدون VPN کار می‌کنند.';

  @override
  String get tunProgramsEmpty => 'هنوز برنامه‌ای اضافه نشده است.';

  @override
  String get addProgram => 'افزودن برنامه';

  @override
  String get programFiles => 'برنامه‌ها';

  @override
  String get tunProgramAll => 'همه ترافیک';

  @override
  String get tunProgramAllHint => 'کل برنامه مستقیم وصل می‌شود.';

  @override
  String get tunProgramUdp => 'فقط UDP';

  @override
  String get tunProgramUdpHint =>
      'فقط ترافیک UDP آن مستقیم وصل می‌شود؛ بقیه از VPN عبور می‌کند.';

  @override
  String get udpNoticeSetting => 'اعلان مسدود شدن UDP';

  @override
  String udpNoticeBody(String program) {
    return 'ترافیک UDP برنامه $program از VPN عبور نمی‌کند.';
  }

  @override
  String get dontShowAgain => 'دیگر نشان نده';

  @override
  String get addRunningProgram => 'از برنامه‌های در حال اجرا';

  @override
  String get addProgramFile => 'انتخاب فایل…';

  @override
  String get addProgramName => 'نوشتن نام…';

  @override
  String get programNameHint =>
      'نام فایل برنامه، مثل steam.exe؛ علامت * یعنی هر متنی (steam* یعنی همه برنامه‌های Steam).';

  @override
  String get runningProgramsEmpty => 'برنامه دیگری در حال اجرا نیست.';

  @override
  String get tabLog => 'لاگ';

  @override
  String get tabConnections => 'اتصال‌ها';

  @override
  String get connectionsEmpty => 'هنوز اتصالی نیست.';

  @override
  String connectionsOpen(int count) {
    return 'باز: $count';
  }

  @override
  String get connTime => 'زمان';

  @override
  String get connRoute => 'قانون';

  @override
  String get connDestination => 'مقصد';

  @override
  String get connInbound => 'ورودی';

  @override
  String get connProtocol => 'پروتکل';

  @override
  String get connColumns => 'ستون‌ها';

  @override
  String get connTraffic => 'حجم';

  @override
  String get connDuration => 'مدت';

  @override
  String get connRouteVpn => 'پروکسی';

  @override
  String get connRouteDirect => 'مستقیم';

  @override
  String get connRouteBlocked => 'مسدود';

  @override
  String get connRoutePort => 'پورت غیرمجاز';

  @override
  String get connRouteFailed => 'ناموفق';

  @override
  String get testRelay => 'تست سلامت رله';

  @override
  String get relayTestTitle => 'تست سلامت رله';

  @override
  String get relayTestHint =>
      'فقط خود رله بررسی می‌شود؛ درخواستی به موزیلا یا اطلاعات حساب ارسال نمی‌شود.';

  @override
  String get relayTestPassed => 'رله آماده است';

  @override
  String get relayTestFailed => 'سلامت رله تایید نشد';

  @override
  String get relayTestCopy => 'کپی گزارش';

  @override
  String get relayTestInterrupted => 'تست پیش از دریافت نتیجه کامل متوقف شد.';

  @override
  String get warp => 'WARP';

  @override
  String get warpHint =>
      'وقتی موزیلا در اینترنت شما مسدود شده باشد، اتصال از طریق WARP کلودفلر برقرار می‌شود.';

  @override
  String get warpUnavailable => 'WARP در این نسخه نیست.';

  @override
  String get warpServer => 'سرور WARP';

  @override
  String get warpSitesSee => 'کشوری که سایت‌ها می‌بینند';

  @override
  String get warpLog => 'لاگ WARP';

  @override
  String get warpHelped => 'با کمک WARP وصل شد';

  @override
  String get warpNetwork => 'اینترنت شما';

  @override
  String get warpTest => 'تست WARP';

  @override
  String get warpTesting => 'در حال تست…';

  @override
  String get warpTestFailed => 'کار نکرد';

  @override
  String get connRouteWarp => 'WARP';

  @override
  String get warpExit => 'خروجی خود WARP';

  @override
  String get warpLogCopy => 'کپی لاگ';

  @override
  String get warpLogClear => 'پاک کردن لاگ';

  @override
  String get warpPath => 'مسیر اتصال';

  @override
  String get warpOnlyWarnTitle => 'فقط WARP روشن شود؟';

  @override
  String get warpOnlyWarn =>
      'از موزیلا استفاده نمی‌شود و همه کانکشن‌ها از WARP می‌روند. مطمئن هستید؟';

  @override
  String get warpOnlyConfirm => 'روشن شود';

  @override
  String get failWarp => 'WARP در حال پیدا کردن راه اتصال است. لطفا صبر کنید.';

  @override
  String get upstreamProxyTest => 'تست';

  @override
  String get upstreamProxyWorks => 'پروکسی کار می‌کند';

  @override
  String get upstreamProxyNoAnswer =>
      'از این پروکسی جوابی نیامد. آدرس، پورت و نام کاربری و رمز را بررسی کنید.';

  @override
  String get warpMode => 'حالت WARP';

  @override
  String get warpModeAuto => 'خودکار';

  @override
  String get warpModeAutoHint =>
      'اول مستقیم به موزیلا وصل می‌شود؛ اگر نشد، از WARP.';

  @override
  String get warpModeAlways => 'همیشه از WARP';

  @override
  String get warpModeAlwaysHint => 'اتصال به موزیلا همیشه از WARP می‌گذرد.';

  @override
  String get warpModeOnly => 'فقط WARP';

  @override
  String get warpModeOnlyHint => 'موزیلا کنار می‌رود و همه چیز از WARP می‌رود.';

  @override
  String get warpModeOff => 'خاموش';

  @override
  String get warpModeOffHint => 'از WARP استفاده نمی‌شود.';

  @override
  String get failWarpGaveUp => 'WARP وصل نشد. دوباره امتحان کنید.';

  @override
  String get resetSettings => 'تنظیم مجدد به حالت پیش‌فرض';

  @override
  String get resetSettingsText =>
      'آیا مطمئن هستید که می‌خواهید به تنظیمات پیش‌فرض برگردید؟';

  @override
  String get reset => 'تنظیم مجدد';

  @override
  String get resetSettingsDone => 'تنظیمات به حالت پیش‌فرض برگشت';

  @override
  String get navProfiles => 'پروفایل‌ها';

  @override
  String get engineMozilla => 'موزیلا';

  @override
  String get engineBlueGate => 'بلوگیت';

  @override
  String get profilesEmpty => 'هنوز پروفایلی نیست';

  @override
  String get profilesEmptyHint =>
      'یه لینک پروفایل یا سابسکریپشن اضافه کن تا با بلوگیت وصل شی.';

  @override
  String get addProfile => 'افزودن پروفایل';

  @override
  String get addSubscription => 'افزودن سابسکریپشن';

  @override
  String get profileLinksHint =>
      'لینک‌های پروفایل رو بچسبون، هر خط یکی (vless:// ،vmess:// ،trojan:// ،ss://)';

  @override
  String get subscriptionName => 'نام';

  @override
  String get subscriptionUrl => 'آدرس سابسکریپشن (https)';

  @override
  String get testAllProfiles => 'تست همه';

  @override
  String get updateSubscription => 'به‌روزرسانی';

  @override
  String get deleteProfile => 'حذف پروفایل';

  @override
  String get deleteSubscription => 'حذف سابسکریپشن';

  @override
  String get copyProfileLink => 'کپی لینک';

  @override
  String get invalidProfileLink => 'این لینک پروفایل قابل استفاده نیست.';

  @override
  String profilesAdded(int count) {
    return '$count پروفایل اضافه شد';
  }

  @override
  String get profilesSearchHint => 'جستجوی پروفایل';

  @override
  String subscriptionProfileCount(int count) {
    return '$count پروفایل';
  }

  @override
  String subscriptionUpdated(String date) {
    return 'به‌روزرسانی: $date';
  }

  @override
  String get subscriptionNeverUpdated => 'هنوز به‌روز نشده';

  @override
  String get noProfileSelected => 'اول یه پروفایل انتخاب کن.';

  @override
  String get profilePing => 'پینگ';

  @override
  String get editProfile => 'ویرایش پروفایل';

  @override
  String get profileName => 'نام';

  @override
  String get profileLink => 'لینک پروفایل';

  @override
  String get profilesManual => 'پروفایل‌های من';

  @override
  String get licenseTitle => 'لایسنس بلوگیت';

  @override
  String get licenseActivate => 'فعال‌سازی لایسنس';

  @override
  String get licenseCodeLabel => 'کد لایسنس';

  @override
  String get licenseCodeHint => 'BG-XXXX-XXXX-XXXX-XXXX';

  @override
  String get licenseHint =>
      'کدی که از بات فروشگاه گرفتی رو وارد کن تا کانفیگ‌هات بیان داخل اپ.';

  @override
  String get licenseActive => 'فعال';

  @override
  String get licenseInactive => 'غیرفعال';

  @override
  String licenseExpiry(String date) {
    return 'انقضا: $date';
  }

  @override
  String get licenseNoExpiry => 'بدون انقضا';

  @override
  String licenseQuota(String used, String total) {
    return '$used از $total';
  }

  @override
  String get licenseUnlimited => 'نامحدود';

  @override
  String licenseDevices(int count, int cap) {
    return '$count از $cap دستگاه';
  }

  @override
  String get licenseRefresh => 'به‌روزرسانی کانفیگ‌ها';

  @override
  String get licenseDeactivate => 'غیرفعال کردن این دستگاه';

  @override
  String get licenseDeactivateConfirm =>
      'لایسنس روی این دستگاه غیرفعال بشه؟ کانفیگ‌هاش حذف می‌شن.';

  @override
  String get licenseActivated => 'لایسنس فعال شد';

  @override
  String get licenseRefreshed => 'کانفیگ‌ها به‌روز شد';

  @override
  String get licenseErrInvalid => 'این کد لایسنس معتبر نیست.';

  @override
  String get licenseErrRevoked =>
      'این لایسنس لغو شده؛ با پشتیبانی در تماس باش.';

  @override
  String get licenseErrExpired =>
      'اشتراکت تموم شده؛ از فروشگاه تمدیدش کن تا دوباره وصل شی.';

  @override
  String get licenseErrDepleted =>
      'حجم اشتراکت تموم شده؛ از فروشگاه تمدید کن یا حجم بخر.';

  @override
  String get licenseErrDisabled =>
      'این اشتراک غیرفعاله؛ با پشتیبانی در تماس باش.';

  @override
  String get licenseErrDeviceLimit =>
      'سقف دستگاه پر شده؛ یه دستگاه رو از بات یا پنل حذف کن و دوباره امتحان کن.';

  @override
  String get licenseErrRate =>
      'تلاش‌ها زیاد شده؛ یه کم صبر کن و دوباره امتحان کن.';

  @override
  String get licenseErrUpstream =>
      'فروشگاه الان نتونست کانفیگ‌هات رو بیاره؛ یه کم بعد دوباره امتحان کن.';

  @override
  String get licenseErrBusy => 'فروشگاه شلوغه؛ یه لحظه دیگه دوباره امتحان کن.';

  @override
  String get licenseErrUnauthorized =>
      'این دستگاه دیگه مجاز نیست؛ لایسنس رو دوباره فعال کن.';

  @override
  String get licenseErrNetwork =>
      'به فروشگاه وصل نشد؛ اینترنتت رو چک کن و دوباره امتحان کن.';

  @override
  String get licenseErrUnknown => 'یه مشکلی پیش اومد؛ دوباره امتحان کن.';

  @override
  String get licenseErrUpgradeRequired =>
      'نسخه این برنامه قدیمیه. BlueGate VPN رو از همون منبع اصلی که ازش نصبش کردی به‌روز کن و دوباره بازش کن. لایسنس و اطلاعات شخصیت حفظ می‌شن.';

  @override
  String licenseErrUpgradeRequiredMin(String version) {
    return 'نسخه این برنامه قدیمیه؛ نسخه $version یا جدیدتر لازمه. BlueGate VPN رو از همون منبع اصلی که ازش نصبش کردی به‌روز کن و دوباره بازش کن. لایسنس و اطلاعات شخصیت حفظ می‌شن.';
  }

  @override
  String get xraySettings => 'تنظیمات BlueGate';

  @override
  String get xrayRouting => 'مسیریابی';

  @override
  String get xrayRoutingGlobal => 'سراسری';

  @override
  String get xrayRoutingBypassLan => 'عبور از شبکه محلی';

  @override
  String get xrayRoutingBypassCnIr => 'عبور از چین/ایران';

  @override
  String get xrayRemoteDns => 'DNS راه‌دور';

  @override
  String get xrayRemoteDnsHint =>
      'خالی = پیش‌فرض (1.1.1.1، 8.8.8.8). آی‌پی، نام میزبان یا آدرس https:// DoH';

  @override
  String get xrayRemoteDnsInvalid => 'این سرور DNS قابل استفاده نیست.';

  @override
  String get xraySniffing => 'اسنیفینگ';

  @override
  String get xraySniffingHint =>
      'مقصد واقعی را از ترافیک می‌خواند (برای قوانین عبور لازم است).';

  @override
  String get xrayMux => 'Mux';

  @override
  String get xrayMuxHint => 'چند اتصال روی یک لینک.';

  @override
  String get profilesSort => 'مرتب‌سازی';

  @override
  String get profilesSortNone => 'پیش‌فرض';

  @override
  String get profilesSortName => 'نام';

  @override
  String get profilesSortDelay => 'پینگ';

  @override
  String get profilesFilterAll => 'همه';

  @override
  String get profilesSelect => 'انتخاب';

  @override
  String profilesSelectedCount(int count) {
    return '$count انتخاب شده';
  }

  @override
  String get profilesTestSelected => 'تست انتخاب‌شده‌ها';

  @override
  String get profilesDeleteSelected => 'حذف انتخاب‌شده‌ها';

  @override
  String get subscriptionAutoUpdate => 'به‌روزرسانی خودکار اشتراک';

  @override
  String get subscriptionAutoUpdateOff => 'خاموش';

  @override
  String subscriptionAutoUpdateHours(int hours) {
    return '$hours ساعت';
  }

  @override
  String get scanQr => 'اسکن QR';

  @override
  String get showQr => 'نمایش QR';

  @override
  String get qrScanFailed => 'در این کد QR پروفایل قابل استفاده‌ای نبود.';

  @override
  String get licenseStorefrontHint =>
      'کانفیگ‌های بلوگیت رو آماده تحویل بگیر؛ بدون کپی کردن لینک و آپدیت دستی.';

  @override
  String get licenseBenefitAuto => 'کانفیگ‌ها خودکار به‌روز می‌شن';

  @override
  String get licenseBenefitQuota => 'حجم و انقضا همیشه جلو چشمت';

  @override
  String get licenseBenefitOneTap => 'اتصال با یک کلیک';

  @override
  String get licenseBenefitDevices => 'روی حداکثر ۳ دستگاه';

  @override
  String get licenseFreeTrial => 'تست رایگان';

  @override
  String get licenseBuy => 'خرید اشتراک';

  @override
  String get licenseHaveCode => 'کد دارم';

  @override
  String get licenseRenew => 'تمدید';

  @override
  String get licenseRenewSoon =>
      'اشتراکت داره تموم می‌شه؛ تمدید کن تا وصل بمونی.';

  @override
  String get licenseQuotaAlmost =>
      'حجمت داره تموم می‌شه؛ تمدید کن یا حجم بخر تا وصل بمونی.';

  @override
  String get licenseBotOpenFailed => 'بات باز نشد؛ دوباره امتحان کن.';

  @override
  String get licenseHomeTrial => 'تست رایگان';

  @override
  String get licenseHomeTrialHint => 'بلوگیت · کانفیگ رو از بات بگیر';

  @override
  String get licenseHomeRenewHint => 'به‌زودی تمدید کن';

  @override
  String get telegramChannel => 'کانال تلگرام';

  @override
  String get importFromClipboard => 'ایمپورت از کلیپ‌بورد';

  @override
  String get clipboardEmpty =>
      'کلیپ‌بورد خالیه؛ اول لینک سابسکریپشن یا کانفیگ رو کپی کن.';

  @override
  String get clipboardIncompatible =>
      'توی کلیپ‌بورد چیزی برای ایمپورت نیست؛ لینک سابسکریپشن یا کانفیگ رو کپی کن.';

  @override
  String importReport(int added, int skipped) {
    return '$added تا اضافه شد، $skipped تا رد شد';
  }

  @override
  String get licenseErrServer =>
      'سرور فروشگاه جواب درستی نداد؛ یه کم بعد دوباره امتحان کن یا با پشتیبانی در تماس باش.';

  @override
  String get addBlueGateLicense => 'افزودن لایسنس بلوگیت';

  @override
  String get newProfile => 'کانفیگ جدید';

  @override
  String get duplicateProfile => 'دوبل کردن';

  @override
  String profileCopyName(String name) {
    return '$name کپی';
  }

  @override
  String get editorProtocol => 'پروتکل';

  @override
  String get editorSectionProtocol => 'پروتکل';

  @override
  String get editorSectionBasic => 'پایه';

  @override
  String get editorSectionNetwork => 'شبکه';

  @override
  String get editorSectionSecurity => 'امنیت';

  @override
  String get editorAddress => 'آدرس';

  @override
  String get editorPort => 'پورت';

  @override
  String get editorUuid => 'UUID';

  @override
  String get editorUsername => 'نام کاربری';

  @override
  String get editorEncryption => 'Encryption';

  @override
  String get editorFlow => 'Flow';

  @override
  String get editorMethod => 'متد';

  @override
  String get editorAlterId => 'Alter ID';

  @override
  String get editorVmessSecurity => 'سایفر امنیت';

  @override
  String get editorTransport => 'ترنسپورت';

  @override
  String get editorHost => 'هاست';

  @override
  String get editorPath => 'Path';

  @override
  String get editorServiceName => 'نام سرویس';

  @override
  String get editorMode => 'Mode';

  @override
  String get editorHeaderType => 'نوع هدر';

  @override
  String get editorSeed => 'Seed';

  @override
  String get editorSecurity => 'امنیت';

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
  String get editorPublicKey => 'کلید عمومی';

  @override
  String get editorShortId => 'Short ID';

  @override
  String get editorSpiderX => 'Spider X';

  @override
  String get editorEch => 'ECH config list';

  @override
  String get editorPlugin => 'Plugin';

  @override
  String get editorCustomJson => 'JSON خروجی';

  @override
  String get editorErrorAddress => 'آدرس سرور را وارد کن.';

  @override
  String get editorErrorRemarks => 'نام پروفایل را وارد کن.';

  @override
  String get editorErrorSecurity => 'امنیت اتصال را انتخاب کن.';

  @override
  String get editorErrorPort => 'پورتی بین ۱ تا ۶۵۵۳۵ وارد کن.';

  @override
  String get editorErrorCredential => 'UUID یا پسورد را وارد کن.';

  @override
  String get editorErrorMethod => 'متد رمزنگاری را وارد کن.';

  @override
  String get editorErrorAlterId => 'Alter ID نمی‌تواند منفی باشد.';

  @override
  String get editorErrorPublicKey => 'ریالیتی به کلید عمومی نیاز دارد.';

  @override
  String get editorErrorJson => 'JSON خروجی معتبر با protocol وارد کن.';

  @override
  String get editorDialMode => 'حالت Dial';

  @override
  String get editorTcpUserTimeout => 'مهلت TCP کاربر (ms)';

  @override
  String get editorTargetStrategy => 'استراتژی مقصد';

  @override
  String get editorBrowserDialer => 'Browser dialer';

  @override
  String get editorFinalMask => 'Final mask (JSON)';

  @override
  String get editorCurvePreferences => 'Curve preferences';

  @override
  String get editorSessionResumption => 'ازسرگیری نشست';

  @override
  String get editorVerifyPeerCertByName => 'بررسی گواهی با نام';

  @override
  String get editorPinnedCA256 => 'Pinned CA SHA-256';

  @override
  String get editorErrorFinalMask => 'Final mask باید JSON معتبر باشد.';

  @override
  String get editorErrorTcpUserTimeout => 'مهلت TCP نمی‌تواند منفی باشد.';

  @override
  String licenseDaysLeft(int days) {
    return '$days روز مانده';
  }

  @override
  String licenseRemaining(String amount) {
    return '$amount باقی مانده';
  }

  @override
  String get licenseExpiredTitle => 'اشتراک منقضی شده است';

  @override
  String get unsavedChangesTitle => 'تغییرات ذخیره‌نشده';

  @override
  String get unsavedChangesBody => 'تغییرات ذخیره‌نشده داری. دور بندازیشون؟';

  @override
  String get discardChanges => 'دور بنداز';

  @override
  String get keepEditing => 'ادامه ویرایش';

  @override
  String get linkPreview => 'پیش‌نمایش لینک';

  @override
  String get linkPreviewInvalid =>
      'برای پیش‌نمایش لینک، فیلدهای لازم رو کامل کن.';

  @override
  String get addCustomJsonProfile => 'پروفایل JSON سفارشی';

  @override
  String get subscriptionSettings => 'تنظیمات اشتراک';

  @override
  String get subscriptionEnabled => 'فعال';

  @override
  String get subscriptionDisabled => 'غیرفعال';

  @override
  String get subscriptionFilter => 'فیلتر نام (regex)';

  @override
  String get subscriptionFilterHint =>
      'فقط کانفیگ‌هایی که اسمشان با این الگو جور است بعد از به‌روزرسانی می‌مانند';

  @override
  String get subscriptionUserAgent => 'User-Agent سفارشی';

  @override
  String get subscriptionHeaders => 'هدرهای سفارشی';

  @override
  String get subscriptionHeadersHint =>
      'هر خط یک هدر: Name: value — فقط به همین لینک اشتراک فرستاده می‌شود';

  @override
  String get subscriptionAutoTest => 'تست خودکار بعد از به‌روزرسانی';

  @override
  String get subscriptionOverrideAddress => 'جایگزینی آدرس سرور';

  @override
  String get subscriptionOverridePort => 'جایگزینی پورت';

  @override
  String get subscriptionOverrideWarning =>
      'هشدار: آدرس یا پورت همه کانفیگ‌های این اشتراک عوض می‌شود؛ اگر اشتباه باشد اتصال کار نمی‌کند.';

  @override
  String subscriptionOverridePreview(String from, String to) {
    return 'پیش‌نمایش: $from → $to';
  }

  @override
  String subscriptionUsage(String used, String total) {
    return '$used از $total';
  }

  @override
  String subscriptionExpires(String date) {
    return 'انقضا $date';
  }

  @override
  String get subscriptionExpired => 'منقضی شده';

  @override
  String get subscriptionInvalidFilter => 'الگوی فیلتر درست نیست.';

  @override
  String get subscriptionInvalidHeaders => 'هدرها درست نیستند.';

  @override
  String get subscriptionAutoUpdateDefault => 'پیش‌فرض سراسری';

  @override
  String get licenseAutoRefresh => 'به‌روزرسانی خودکار BlueGate';

  @override
  String get licenseAutoRefreshEveryOpen => 'هر بار باز شدن';

  @override
  String get licenseAutoTest => 'تست خودکار بعد از به‌روزرسانی';

  @override
  String get policyGroups => 'گروه‌های Policy';

  @override
  String get policyGroupAdd => 'گروه Policy جدید';

  @override
  String get policyGroupName => 'اسم گروه';

  @override
  String get policyAutoFailover => 'جابه‌جایی خودکار';

  @override
  String get policyAutoFailoverHint =>
      'همه کانفیگ‌های BlueGate یک گروه می‌شن؛ کانفیگ خراب خودکار عوض می‌شه.';

  @override
  String policyMembers(int count) {
    return '$count کانفیگ';
  }

  @override
  String get policyGroupNeedsTwo => 'حداقل دو پروفایل انتخاب کن.';

  @override
  String get policyGroupsAndChains => 'گروه‌ها و زنجیره‌ها';

  @override
  String get proxyChainAdd => 'زنجیره پروکسی جدید';

  @override
  String get proxyChainName => 'اسم زنجیره';

  @override
  String get proxyChainHint =>
      'ترافیک به همین ترتیب رد می‌شه؛ برای اضافه‌کردن بزن، با فلش‌ها جابه‌جا کن.';

  @override
  String get proxyChainNeedsTwo => 'حداقل دو پروفایل انتخاب کن.';

  @override
  String get loginTitle => 'ورود به بلوگیت';

  @override
  String get loginHint =>
      'با تلگرام وارد شو تا لایسنس آزمایشی رایگان فعال بشه، یا کد لایسنس رو وارد کن.';

  @override
  String get loginTelegram => 'ورود با تلگرام';

  @override
  String get loginLicenseCode => 'ورود با کد لایسنس';

  @override
  String get loginWaiting => 'منتظر تایید در ربات…';

  @override
  String get loginRejected => 'ورود در ربات رد شد.';

  @override
  String get loginExpired => 'درخواست ورود منقضی شد؛ دوباره امتحان کن.';

  @override
  String get loginTrialUsed =>
      'لایسنس آزمایشی‌ات قبلا استفاده شده؛ برای ادامه اشتراک بخر.';

  @override
  String get loginTrialDisabled =>
      'لایسنس آزمایشی فعلا خاموشه؛ اشتراک بخر یا کد وارد کن.';

  @override
  String get lockedTitle => 'قفل‌شده';

  @override
  String get lockedHint => 'برای استفاده از این امکان وارد شو.';

  @override
  String get licenseTrial => 'لایسنس آزمایشی';

  @override
  String get licenseSwitch => 'تعویض لایسنس';

  @override
  String get licenseCurrent => 'فعلی';

  @override
  String get backupPassphraseTitle => 'رمز بکاپ';

  @override
  String get backupPassphraseHint =>
      'حداقل ۱۲ نویسه. هرکس این فایل و رمز را داشته باشد می‌تواند از حساب‌ها استفاده کند. اگر رمز را گم کنی، بکاپ باز نمی‌شود.';

  @override
  String get backupPassphraseConfirm => 'تکرار رمز بکاپ';

  @override
  String get backupPassphraseMismatch => 'رمزها یکی نیستند یا کوتاه‌اند.';

  @override
  String get backupLegacyWarning =>
      'این بکاپ قدیمی و رمزنگاری‌نشده است. هرکس این فایل را داشته باشد می‌تواند از حساب‌ها استفاده کند.';

  @override
  String get navPsiphon => 'سایفون';

  @override
  String get enginePsiphon => 'سایفون';

  @override
  String get psiphonRoute => 'مسیر';

  @override
  String get psiphonRoutePsiphon => 'سایفون';

  @override
  String get psiphonRouteWarpPsiphon => 'WARP -> سایفون';

  @override
  String get psiphonRoutePsiphonWarp => 'سایفون -> WARP';

  @override
  String get psiphonStartCountry => 'کشور شروع سایفون';

  @override
  String psiphonFinalWarpExit(String country) {
    return 'خروجی نهایی WARP: $country';
  }

  @override
  String get psiphonWarpCountryAuto => 'کشور WARP: خودکار';

  @override
  String get psiphonReverseProtocolNote =>
      'مسیر سایفون ← WARP به پروتکل لایه MASQUE نیاز دارد؛ به MASQUE برگشت.';

  @override
  String get psiphonCountry => 'کشور';

  @override
  String get psiphonAutomaticHint => 'سایفون کشور خروجی را خودش انتخاب می‌کند.';

  @override
  String get psiphonCountryUnavailable => 'الان در دسترس نیست';

  @override
  String get psiphonExitBadge => 'خروجی';

  @override
  String psiphonActualExit(String country) {
    return 'خروجی واقعی: $country';
  }

  @override
  String get psiphonNoCountries => 'هنوز کشوری نیست';

  @override
  String get psiphonNoCountriesHint =>
      'یک بار وصل شو تا کشورهای در دسترس اینجا بیایند.';

  @override
  String get psiphonProtocol => 'پروتکل';

  @override
  String get psiphonConnect => 'اتصال';

  @override
  String get psiphonDetailQueued => 'در انتظار شروع…';

  @override
  String get psiphonDetailStopping => 'در حال قطع اتصال قبلی…';

  @override
  String get psiphonDetailStarting => 'در حال روشن کردن موتور…';

  @override
  String get psiphonDetailScanning => 'در حال پیدا کردن سرور…';

  @override
  String get psiphonDetailHandshake => 'در حال دست‌دهی…';

  @override
  String get psiphonDetailExitLoc => 'در حال پیدا کردن کشور خروجی انتخاب‌شده…';

  @override
  String get psiphonDetailProbing => 'در حال تست اتصال…';

  @override
  String get psiphonDetailRollingBack => 'نشد؛ در حال برگشت به تنظیمات قبلی…';

  @override
  String get psiphonDetailCancelling => 'در حال لغو…';

  @override
  String get psiphonCancelled => 'لغو شد.';

  @override
  String get psiphonDisconnect => 'قطع اتصال';

  @override
  String get psiphonAdvanced => 'تنظیمات پیشرفته';

  @override
  String get psiphonUdpNote =>
      'در مسیرهای سایفون فقط DNS با UDP می‌رود؛ بقیه UDP (تماس، بازی، QUIC) بسته می‌شود و هیچ‌وقت مستقیم نمی‌رود.';

  @override
  String get psiphonErrorBusy => 'یک عملیات سایفون دیگر در حال اجراست.';

  @override
  String get psiphonErrorConnected => 'قبل از این کار اتصال را قطع کن.';

  @override
  String get psiphonErrorEngineMissing => 'موتور سایفون در این نسخه نیست.';

  @override
  String get psiphonErrorConfig => 'پیکربندی سایفون در دسترس نیست.';

  @override
  String get psiphonErrorProbe =>
      'اتصال ترافیک را رد نکرد. کشور یا پروتکل دیگری را امتحان کن.';

  @override
  String get psiphonErrorStart => 'موتور اتصال شروع نشد.';

  @override
  String get psiphonErrorGeneric => 'مشکلی پیش آمد. دوباره امتحان کن.';

  @override
  String get psiphonPencilCommon => 'عمومی';

  @override
  String get psiphonPencilScan => 'حالت اسکن';

  @override
  String get psiphonScanTurbo => 'توربو';

  @override
  String get psiphonValueBalanced => 'متعادل';

  @override
  String get psiphonScanThorough => 'دقیق';

  @override
  String get psiphonScanVerified => 'تاییدشده';

  @override
  String get psiphonScanIronclad => 'زرهی';

  @override
  String get psiphonPencilObfuscation => 'مبهم‌سازی';

  @override
  String get psiphonValueAuto => 'خودکار';

  @override
  String get psiphonValueOff => 'خاموش';

  @override
  String get psiphonObfuscationLight => 'سبک';

  @override
  String get psiphonObfuscationFirewall => 'فایروال';

  @override
  String get psiphonObfuscationGfw => 'GFW';

  @override
  String get psiphonObfuscationAggressive => 'تهاجمی';

  @override
  String get psiphonPencilIpVersion => 'نسخه IP';

  @override
  String get psiphonIpBoth => 'IPv4 + IPv6';

  @override
  String get psiphonPencilDns => 'DNS داخل تونل';

  @override
  String get psiphonPencilDnsHint =>
      'حداکثر ۴ آدرس IP، با ویرگول جدا کن. خالی: پیش‌فرض.';

  @override
  String get psiphonPencilExitCountry => 'کشور خروجی WARP';

  @override
  String get psiphonPencilExitHint => 'کشور خروجی WARP خودکار انتخاب می‌شود.';

  @override
  String get psiphonPencilQuickReconnect => 'اتصال مجدد سریع';

  @override
  String get psiphonPencilQuickReconnectHint =>
      'بعد از قطع شدن، سریع دوباره وصل شو.';

  @override
  String get psiphonPencilReconnectDelay => 'تاخیر اتصال مجدد (ثانیه)';

  @override
  String get psiphonPencilZeroDefault => '۰ یا خالی: پیش‌فرض.';

  @override
  String get psiphonPencilTransport => 'انتقال';

  @override
  String get psiphonPencilEndpoint => 'اندپوینت';

  @override
  String get psiphonPencilOuterEndpoint => 'اندپوینت بیرونی';

  @override
  String get psiphonPencilInnerEndpoint => 'اندپوینت داخلی';

  @override
  String get psiphonPencilEndpointHint => 'IP:port. خالی: خودکار.';

  @override
  String get psiphonPencilSni => 'SNI';

  @override
  String get psiphonPencilSniHint =>
      'یک پیش‌فرض یا نام میزبان، مثل example.com.';

  @override
  String get psiphonPencilFragment => 'تکه‌تکه‌سازی TLS';

  @override
  String get psiphonPencilFragmentSize => 'اندازه تکه (بایت)';

  @override
  String get psiphonPencilFragmentDelay => 'تاخیر تکه (میلی‌ثانیه)';

  @override
  String get psiphonPencilEch => 'ECH';

  @override
  String get psiphonPencilOpener => 'Opener';

  @override
  String get psiphonPencilKeepalive => 'نگه‌داری اتصال (ثانیه)';

  @override
  String get psiphonPencilNat64 => 'NAT64';

  @override
  String get psiphonPencilNat64Custom => 'فهرست کشورها';

  @override
  String get psiphonPencilNat64Hint => 'کد کشورها با ویرگول، مثل DE, NL.';

  @override
  String get psiphonPencilConnection => 'نوع اتصال';

  @override
  String get psiphonConnectionCdn => 'CDN';

  @override
  String get psiphonConnectionDirect => 'مستقیم';

  @override
  String get psiphonPencilCdnSets => 'مجموعه‌های CDN';

  @override
  String get psiphonPencilCdnHint => 'حداقل یکی را انتخاب کن.';

  @override
  String get psiphonPencilReadyTimeout => 'مهلت آماده‌شدن (ثانیه)';

  @override
  String get psiphonPencilReadyTimeoutHint => '۱۰ تا ۶۰۰. پیش‌فرض: ۱۸۰.';

  @override
  String psiphonPencilResetProtocol(String protocol) {
    return 'بازنشانی $protocol';
  }

  @override
  String get psiphonPencilResetAll => 'بازنشانی همه تنظیمات پیشرفته';

  @override
  String get psiphonPencilResetProtocolBody =>
      'تنظیمات پیشرفته این پروتکل به پیش‌فرض برمی‌گردد. تا وقتی ذخیره را نزنی چیزی ذخیره نمی‌شود.';

  @override
  String get psiphonPencilResetAllBody =>
      'همه تنظیمات پیشرفته به پیش‌فرض برمی‌گردد. مسیر، پروتکل و کشور می‌مانند. تا وقتی ذخیره را نزنی چیزی ذخیره نمی‌شود.';

  @override
  String get psiphonPencilSaved => 'تنظیمات پیشرفته ذخیره شد.';

  @override
  String get psiphonPencilSavedLive =>
      'ذخیره و اعمال شد. تنظیمات جدید ترافیک را رد کردند، پس می‌مانند.';

  @override
  String get psiphonPencilRolledBack =>
      'تنظیمات قبلی‌ات هنوز در حال استفاده است.';

  @override
  String get psiphonPencilErrorDns =>
      'حداکثر ۴ آدرس IP معتبر برای DNS وارد کن.';

  @override
  String get psiphonPencilErrorReconnectDelay =>
      'تاخیر اتصال مجدد باید ۰ تا ۱۲۰ ثانیه باشد.';

  @override
  String get psiphonPencilErrorEndpoint =>
      'اندپوینت را به شکل IP:port وارد کن یا خالی بگذار.';

  @override
  String get psiphonPencilErrorEndpointsDiffer =>
      'اندپوینت بیرونی و داخلی باید متفاوت باشند.';

  @override
  String get psiphonPencilErrorSni =>
      'برای SNI یک پیش‌فرض یا نام میزبان معتبر وارد کن.';

  @override
  String get psiphonPencilErrorFragmentSize => 'اندازه تکه باید ۰ تا ۵۱۲ باشد.';

  @override
  String get psiphonPencilErrorFragmentDelay =>
      'تاخیر تکه باید ۰ تا ۱۰۰۰ میلی‌ثانیه باشد.';

  @override
  String get psiphonPencilErrorKeepalive =>
      'نگه‌داری اتصال باید ۰ تا ۱۲۰ ثانیه باشد.';

  @override
  String get psiphonPencilErrorNat64 =>
      'کد کشورها را با ویرگول وارد کن، مثل DE, NL.';

  @override
  String get psiphonPencilErrorCdnSets => 'حداقل یک مجموعه CDN انتخاب کن.';

  @override
  String get psiphonPencilErrorReadyTimeout =>
      'مهلت آماده‌شدن باید ۱۰ تا ۶۰۰ ثانیه باشد.';

  @override
  String get psiphonErrorInvalidSettings =>
      'بعضی تنظیمات معتبر نیستند. بررسی‌شان کن و دوباره امتحان کن.';

  @override
  String get psiphonActions => 'اقدام‌ها';

  @override
  String get psiphonRenewKey => 'کلید جدید WARP';

  @override
  String get psiphonRenewKeyHint =>
      'یک هویت تازه WARP ثبت می‌کند؛ کلید هرگز نشان داده نمی‌شود.';

  @override
  String get psiphonRenewConfirmTitle => 'کلید جدید WARP بگیری؟';

  @override
  String get psiphonRenewConfirmBody =>
      'هویت فعلی فقط وقتی عوض می‌شود که هویت جدید با موفقیت ثبت شود. تا پایان کار قطع بمان.';

  @override
  String get psiphonRenewDone => 'کلید جدید WARP آماده است.';

  @override
  String get psiphonRenewFailed =>
      'کلید جدید گرفته نشد؛ کلید قبلی هنوز کار می‌کند.';

  @override
  String get psiphonScanEndpoints => 'اسکن endpoint';

  @override
  String get psiphonScanHint =>
      'موتور خودش بهترین endpoint را اسکن می‌کند و خودکار ذخیره‌اش می‌کند؛ ممکن است چند دقیقه طول بکشد.';

  @override
  String get psiphonScanStart => 'شروع اسکن';

  @override
  String get psiphonScanCancel => 'لغو اسکن';

  @override
  String psiphonScanRunning(String elapsed) {
    return 'در حال اسکن… $elapsed';
  }

  @override
  String psiphonScanFound(String elapsed) {
    return 'endpoint پیدا و ذخیره شد ($elapsed).';
  }

  @override
  String psiphonScanNotFound(String elapsed) {
    return 'endpointی پیدا نشد ($elapsed)؛ endpoint قبلی‌ات سر جایش ماند.';
  }

  @override
  String get psiphonScanCancelled =>
      'اسکن لغو شد؛ endpoint قبلی‌ات سر جایش ماند.';

  @override
  String get psiphonScanFailed => 'اسکن کامل نشد.';

  @override
  String get psiphonActionsDisconnectedOnly => 'برای این اقدام‌ها اول قطع شو.';

  @override
  String get psiphonCatalogConfig => 'کانفیگ';

  @override
  String get psiphonCatalogHint =>
      'از طرف سرویس شما ارائه شده است. تغییرهای شما برای هر کانفیگ جدا ذخیره می‌شود.';

  @override
  String get psiphonCatalogEdited => 'ویرایش‌شده';

  @override
  String get psiphonCatalogResetProtocolBody =>
      'تنظیمات این پروتکل به کانفیگ ارائه‌شده برمی‌گردد. تا وقتی ذخیره را نزنی چیزی ذخیره نمی‌شود.';

  @override
  String get psiphonCatalogResetAllBody =>
      'همه تنظیمات به کانفیگ ارائه‌شده برمی‌گردد، از جمله مسیر، پروتکل و کشور. تا وقتی ذخیره را نزنی چیزی ذخیره نمی‌شود.';

  @override
  String get psiphonSettings => 'تنظیمات سایفون';

  @override
  String psiphonConnectedTo(String country) {
    return 'متصل به $country';
  }

  @override
  String get psiphonCountryWarpOnly => 'در مسیر فقط WARP استفاده نمی‌شود.';

  @override
  String get psiphonErrorExitUnavailable =>
      'کشور درخواستی WARP روی این شبکه پیدا نشد. برای همان کشور WARP + Psiphon را امتحان کن.';

  @override
  String get sniSpoofing => 'SNI Spoofing';

  @override
  String get sniSpoofingDirect => 'مستقیم';

  @override
  String get sniSpoofingOn => 'مستقیم + SNI Spoofing';

  @override
  String get sniSpoofingFallback => 'SNI Spoofing نشد؛ عادی وصل شد';

  @override
  String get sniSpoofingUnsupportedMacos => 'روی macOS در دسترس نیست';

  @override
  String get sniSpoofingUnsupportedKernel => 'کرنل 4.19 یا جدیدتر لازم است';

  @override
  String get sniSpoofingUnsupportedWindows => 'ویندوز ۱۱ (۶۴ بیتی) لازم است';

  @override
  String get sniSpoofingWindowsAdmin =>
      'برای روش مطمئن، با Administrator اجرا کن';

  @override
  String get sniSpoofingUnsupported => 'روی این پلتفرم در دسترس نیست';

  @override
  String get groupConnectionNetwork => 'اتصال و شبکه';

  @override
  String get groupAppAdvanced => 'برنامه و پیشرفته';

  @override
  String get mozillaSettingsSubtitle =>
      'این تنظیمات فقط روی اتصال Mozilla اثر دارند.';

  @override
  String get settingsStatusOn => 'روشن';

  @override
  String get settingsStatusOff => 'خاموش';

  @override
  String get settingsStatusAuto => 'خودکار';

  @override
  String get settingsGeneralSubtitle => 'زبان، ظاهر و رفتار برنامه';

  @override
  String get settingsServersSubtitle => 'موقعیت‌های سرور Mozilla';

  @override
  String get settingsProfilesSubtitle => 'پروفایل‌های BlueGate و شخصی';

  @override
  String get settingsAccountsSubtitle => 'حساب‌ها و لایسنس‌ها';

  @override
  String get settingsConnectionSubtitle => 'حالت اتصال و پروکسی محلی';

  @override
  String get settingsRoutingSubtitle => 'مشخص کن چه چیزی از VPN رد شود';

  @override
  String get settingsDnsSubtitle => 'تبدیل نام دامنه داخل تونل';

  @override
  String get settingsTunSubtitle => 'برنامه‌هایی که از VPN رد نمی‌شوند';

  @override
  String get settingsUsageSubtitle => 'ترافیک مصرف‌شده برنامه';

  @override
  String get settingsWarpSubtitle => 'مسیر جایگزین برای رسیدن به Mozilla';

  @override
  String get settingsRelaySubtitle => 'رسیدن به Mozilla از راه سرور رله';

  @override
  String get settingsFragmentSubtitle => 'تکه‌تکه‌کردن شروع اتصال TLS';

  @override
  String get settingsUpstreamProxySubtitle =>
      'فرستادن ترافیک Mozilla از راه پروکسی';

  @override
  String get settingsLogsSubtitle => 'پیام‌های اتصال و برنامه';

  @override
  String get settingsAboutSubtitle => 'نسخه و اطلاعات برنامه';

  @override
  String get settingsAdvancedSubtitle => 'پورت‌ها، داشبورد و گزینه‌های فنی';

  @override
  String get settingsResetSubtitle => 'برگرداندن تنظیمات به حالت پیش‌فرض';

  @override
  String get licenseAccesses => 'دسترسی‌های پلن';

  @override
  String get accessBlueGate => 'کانفیگ‌های BlueGate';

  @override
  String get accessMozilla => 'Mozilla';

  @override
  String get accessPsiphon => 'Psiphon / WARP';

  @override
  String get accessPersonal => 'پروفایل‌های شخصی';

  @override
  String get accessDecoy => 'SNI Spoofing';

  @override
  String get accessCatalog => 'کاتالوگ مدیر';

  @override
  String get accessNotInPlan => 'در پلن شما نیست. اطلاعاتتان حفظ می‌شود.';

  @override
  String get licenseDevicesTitle => 'دستگاه‌های فعال';

  @override
  String get licenseDeviceCurrent => 'این دستگاه';

  @override
  String get licenseDeviceRemove => 'حذف دستگاه';

  @override
  String get licenseDeviceRemoveConfirm =>
      'این دستگاه حذف شود؟ تا ورود دوباره دسترسی نخواهد داشت.';

  @override
  String get licenseDeviceRemoved => 'دستگاه حذف شد';

  @override
  String get licenseDevicesEmpty =>
      'هنوز فهرست دستگاه‌ها نیامده. برای دریافت، به‌روزرسانی کنید.';

  @override
  String get deviceLimitRemoveHint =>
      'یک دستگاه قدیمی را حذف کنید، بعد دوباره وارد شوید.';
}
