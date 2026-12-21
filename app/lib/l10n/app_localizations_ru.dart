// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'BlueGate VPN';

  @override
  String get navOverview => 'Обзор';

  @override
  String get navAccounts => 'Аккаунты';

  @override
  String get navSettings => 'Настройки';

  @override
  String get stateConnected => 'Подключено';

  @override
  String get stateConnecting => 'Подключение…';

  @override
  String get stateDisconnecting => 'Отключение…';

  @override
  String get stateWaiting => 'Ожидание';

  @override
  String get waitingForAccount =>
      'Добавьте аккаунт Firefox на странице «Аккаунты», чтобы подключиться.';

  @override
  String get waitingForEnabledAccount =>
      'Все аккаунты выключены. Включите один на странице «Аккаунты».';

  @override
  String get stateError => 'Ошибка';

  @override
  String get stateUnknown => 'Неизвестно';

  @override
  String get restartProxy => 'Перезапустить прокси';

  @override
  String copied(String value) {
    return 'Скопировано: $value';
  }

  @override
  String get activeAccount => 'Активный аккаунт';

  @override
  String get noActiveAccount => 'Нет активного аккаунта';

  @override
  String get quotaNotRead => 'Остаток трафика ещё неизвестен';

  @override
  String get unlimited => 'Без ограничений';

  @override
  String usedOf(String used, String limit) {
    return 'использовано $used из $limit';
  }

  @override
  String resets(String date) {
    return 'обнулится $date';
  }

  @override
  String switchAt(int percent) {
    return 'Смена аккаунта при $percent%';
  }

  @override
  String get publicIp => 'Публичный IP';

  @override
  String get testConnection => 'Проверить';

  @override
  String get testing => 'Проверка…';

  @override
  String get testFailed => 'Ошибка';

  @override
  String milliseconds(int value) {
    return '$value мс';
  }

  @override
  String get justNow => 'только что';

  @override
  String minutesAgo(int n) {
    return '$n мин назад';
  }

  @override
  String hoursAgo(int n) {
    return '$n ч назад';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дней назад',
      few: '$count дня назад',
      one: '$count день назад',
    );
    return '$_temp0';
  }

  @override
  String atTime(String time) {
    return 'в $time';
  }

  @override
  String durationDays(int d, int h) {
    return '$d д $h ч';
  }

  @override
  String durationHours(int h, int m) {
    return '$h ч $m мин';
  }

  @override
  String durationMinutes(int m, int s) {
    return '$m мин $s с';
  }

  @override
  String durationSeconds(int s) {
    return '$s с';
  }

  @override
  String accountsGuide(String size) {
    return 'У каждого Firefox Account $size трафика в месяц. Можно добавить несколько: когда один закончится, приложение само перейдёт к следующему.';
  }

  @override
  String get accountsGuideUnlimited =>
      'У аккаунтов Firefox сейчас безлимитный трафик.';

  @override
  String accountsOrderNote(int percent) {
    return 'В порядке этого списка: каждый до $percent%, последний — пока не кончится трафик.';
  }

  @override
  String get addAccount => 'Добавить аккаунт';

  @override
  String lowQuotaNotice(String size) {
    return 'Трафик этого аккаунта заканчивается. Добавьте ещё один аккаунт — это ещё $size.';
  }

  @override
  String get noAccounts => 'Аккаунтов пока нет';

  @override
  String get noAccountsHint => 'Добавьте аккаунт Firefox, чтобы подключиться.';

  @override
  String get delayTestFailed =>
      'Не удалось измерить задержку серверов. Проверьте интернет.';

  @override
  String get delayFromLastTest => 'Из прошлой проверки';

  @override
  String get createAccountTitle => 'Нет Firefox Account?';

  @override
  String get createAccountHint =>
      'Создайте его бесплатно на accounts.firefox.com, затем вернитесь и нажмите «Добавить аккаунт».';

  @override
  String get moveUp => 'Вверх';

  @override
  String get moveDown => 'Вниз';

  @override
  String get statusActive => 'Активен';

  @override
  String get statusReady => 'Готов';

  @override
  String get statusNeedsSignIn => 'Нужен вход';

  @override
  String get statusReserved => 'В резерве';

  @override
  String get statusUnavailable => 'Недоступен';

  @override
  String statusUnavailableUntil(String date) {
    return 'Недоступен до $date';
  }

  @override
  String get statusDisabled => 'Отключён';

  @override
  String get statusEnabled => 'Включён';

  @override
  String get useNow => 'Использовать';

  @override
  String get signInAgain => 'Войти снова';

  @override
  String reasonQuotaThreshold(int percent) {
    return 'Аккаунт израсходовал $percent% трафика, поэтому подключился следующий.';
  }

  @override
  String get reasonQuotaExhausted =>
      'Трафик на этот месяц закончился; аккаунт снова используется после обнуления.';

  @override
  String get reasonSignInRequired =>
      'Войдите снова, чтобы использовать этот аккаунт.';

  @override
  String get reasonSignInConfirm =>
      'Mozilla просит подтвердить вход: нажмите «Войти снова» (нужен только код).';

  @override
  String reasonSignInFailed(String detail) {
    return 'Автоматический вход не удался ($detail). Войдите снова.';
  }

  @override
  String reasonSignInWait(String time) {
    return 'Последний автоматический вход вскоре перестал работать; следующая попытка в $time.';
  }

  @override
  String reasonSignInRetry(String detail, String time) {
    return 'Автоматический вход не завершился ($detail); повтор в $time.';
  }

  @override
  String get reasonNotEntitled =>
      'Mozilla отклонила этот аккаунт; повторим позже.';

  @override
  String get more => 'Ещё';

  @override
  String get refreshQuota => 'Проверить остаток трафика';

  @override
  String get remove => 'Удалить';

  @override
  String get removeTitle => 'Удалить аккаунт?';

  @override
  String removeBody(String name) {
    return '$name и сохранённые данные входа будут удалены с этого компьютера. Позже его можно добавить снова.';
  }

  @override
  String get unlimitedQuota => 'Безлимитный трафик';

  @override
  String get signInTitle => 'Вход';

  @override
  String get signInIntro => 'Войдите в аккаунт Firefox.';

  @override
  String get email => 'Эл. почта';

  @override
  String get emailInvalid => 'Введите почту аккаунта';

  @override
  String get password => 'Пароль';

  @override
  String get passwordEmpty => 'Введите пароль';

  @override
  String get show => 'Показать';

  @override
  String get hide => 'Скрыть';

  @override
  String get signIn => 'Войти';

  @override
  String get continueLabel => 'Продолжить';

  @override
  String get done => 'Готово';

  @override
  String get close => 'Закрыть';

  @override
  String get noBrowserTitle => 'На этом устройстве нет браузера';

  @override
  String get noBrowserText => 'Откройте этот адрес на телефоне или компьютере:';

  @override
  String get cancel => 'Отмена';

  @override
  String get back => 'Back';

  @override
  String get tryAgain => 'Повторить';

  @override
  String get signingIn => 'Вход…';

  @override
  String get accountReady => 'Аккаунт готов';

  @override
  String get accountReadyHint => 'Он добавлен в конец списка аккаунтов.';

  @override
  String get captchaLabel => 'Символы на картинке';

  @override
  String get codeLabel => 'Код';

  @override
  String get captchaBroken => 'Не удалось показать CAPTCHA.';

  @override
  String stepEmailCode(String email) {
    return 'Mozilla отправила код на $email. Введите его здесь.';
  }

  @override
  String get stepTotp => 'Введите код из приложения-аутентификатора.';

  @override
  String stepUnblockCode(String email) {
    return 'Mozilla сочла этот вход подозрительным и отправила код разблокировки на $email. Введите его здесь.';
  }

  @override
  String get stepCaptcha => 'Введите символы с картинки.';

  @override
  String stepEmailLink(String email) {
    return 'Откройте ссылку подтверждения, которую Mozilla отправила на $email. Дальше вход продолжится автоматически.';
  }

  @override
  String get signInFailed => 'Аккаунт не добавлен.';

  @override
  String get signInCancelled => 'Вход отменён.';

  @override
  String get signInNoAccount => 'Firefox Account с этой почтой не существует.';

  @override
  String get signInNoAccountHint =>
      'Проверьте адрес или создайте с ним бесплатный Firefox Account на сайте Mozilla, подтвердите его из письма, а затем добавьте здесь.';

  @override
  String get createAccountButton => 'Создать Firefox Account';

  @override
  String get signInWrongPassword => 'Неверный пароль.';

  @override
  String get signInNoPassword =>
      'У этого аккаунта нет пароля: он создан через вход с Google или Apple. Задайте пароль, а затем войдите с ним здесь.';

  @override
  String get setPasswordButton => 'Задать пароль';

  @override
  String get signInTooManyAttempts =>
      'Слишком много попыток. Подождите немного и попробуйте снова.';

  @override
  String get signInUnblockRejected =>
      'Код разблокировки не принят. Используйте код из последнего письма Mozilla.';

  @override
  String get signInWrongCode =>
      'Неверный или просроченный код. Используйте код из последнего письма Mozilla; старый код перестаёт работать, когда приходит новый.';

  @override
  String get signInWrongTotp =>
      'Неверный код. Введите код, который сейчас показывает приложение-аутентификатор.';

  @override
  String get signInTooManyCodes =>
      'Слишком много неверных кодов. Начните вход заново.';

  @override
  String get signInTimedOut =>
      'Вход занял слишком много времени. Начните заново.';

  @override
  String get signInNetwork =>
      'Не удалось связаться с Mozilla. Проверьте интернет и попробуйте снова.';

  @override
  String get signInDns =>
      'DNS не ответил. Включите системный DNS в настройках или сбросьте настройки.';

  @override
  String get coreConnecting => 'Подключение к ядру…';

  @override
  String get coreLost => 'Связь с ядром потеряна. Повторная попытка…';

  @override
  String get cantReachCore => 'Нет связи с ядром';

  @override
  String get startingCore => 'Запуск ядра…';

  @override
  String get retry => 'Повторить';

  @override
  String errNoCore(String path) {
    return 'Файл ядра не найден рядом с приложением ($path).';
  }

  @override
  String errCoreExited(String detail) {
    return 'Ядро остановилось: $detail';
  }

  @override
  String get errNotAnswering => 'Ядро не отвечает.';

  @override
  String get errRefused =>
      'Ядро отклонило подключение приложения: возможно, оно принадлежит другой копии.';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get settingsNoMatch => 'Ничего не найдено';

  @override
  String get sectionGeneral => 'Общие';

  @override
  String get language => 'Язык';

  @override
  String get languageSystem => 'Как в системе';

  @override
  String get theme => 'Тема';

  @override
  String get themeSystem => 'Системная';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get closeBehavior => 'При закрытии окна';

  @override
  String get closeAsk => 'Спрашивать каждый раз';

  @override
  String get closeTray => 'Свернуть в трей';

  @override
  String get closeQuit => 'Выйти из приложения';

  @override
  String get sectionConnection => 'Подключение';

  @override
  String get localProxy => 'Локальный прокси';

  @override
  String get systemProxy => 'Системный прокси';

  @override
  String get sectionRouting => 'Маршрутизация';

  @override
  String get routingDirect => 'Прямое подключение к местным сайтам';

  @override
  String get routingDirectHint =>
      'Сайты и IP выбранной страны открываются напрямую, мимо VPN: быстрее и без расхода трафика.';

  @override
  String get region => 'Страна';

  @override
  String get regionIr => 'Иран';

  @override
  String get regionCn => 'Китай';

  @override
  String get regionRu => 'Россия';

  @override
  String get regionAf => 'Афганистан';

  @override
  String get regionTr => 'Турция';

  @override
  String get regionId => 'Индонезия';

  @override
  String get regionBr => 'Бразилия';

  @override
  String get regionNone => 'Нет';

  @override
  String get saved => 'Сохранено';

  @override
  String get dataFolder => 'Папка данных';

  @override
  String get openFolder => 'Открыть папку';

  @override
  String get unofficialNote => 'Неофициальный клиент. Не связан с Mozilla.';

  @override
  String get closeTitle => 'Закрыть окно?';

  @override
  String get closeBody =>
      'Если свернуть окно в трей, VPN останется включённым. При выходе он отключится.';

  @override
  String get rememberChoice => 'Запомнить выбор';

  @override
  String get minimizeToTray => 'Свернуть в трей';

  @override
  String get quit => 'Выйти';

  @override
  String get trayOpen => 'Открыть';

  @override
  String get trayQuit => 'Выйти';

  @override
  String get trayProxyOnly => 'Только прокси-сервис';

  @override
  String get traySetSystemProxy => 'Включить системный прокси';

  @override
  String errPortInUse(String port) {
    return 'Порт $port занят другой программой, и приложение не может связаться с ядром.';
  }

  @override
  String proxyPortInUse(String port) {
    return 'Порт $port занят другой программой, и прокси не может запуститься.';
  }

  @override
  String get changePort => 'Сменить порт';

  @override
  String get portDialogTitle => 'Выбор порта';

  @override
  String portDialogBody(String port) {
    return 'Порт $port занят. Ниже предложен свободный порт; можно ввести другой.';
  }

  @override
  String get portChangeBody =>
      'Приложения подключаются к этому порту. Выберите порт от 1024 до 65535.';

  @override
  String get portLabel => 'Порт';

  @override
  String get portInvalid => 'Введите порт от 1024 до 65535';

  @override
  String get portBusy => 'Этот порт тоже занят';

  @override
  String get portInUse => 'Этот порт занят другой программой';

  @override
  String get save => 'Сохранить';

  @override
  String get proxyPort => 'Порт прокси';

  @override
  String get appPort => 'Порт приложения';

  @override
  String get welcomeTitle => 'Добро пожаловать';

  @override
  String get welcomeBody =>
      'Выберите язык и страну. Сайты вашей страны будут открываться напрямую, без VPN: так быстрее и не расходуется трафик.';

  @override
  String get start => 'Начать';

  @override
  String routingSuggestTitle(String country) {
    return 'Прямое подключение: $country?';
  }

  @override
  String routingSuggestBody(String country) {
    return 'Сайты и IP страны «$country» будут открываться напрямую, без VPN. Это можно изменить в разделе «Маршрутизация».';
  }

  @override
  String get yes => 'Да';

  @override
  String get notNow => 'Не сейчас';

  @override
  String get navServers => 'Серверы';

  @override
  String get navLogs => 'Логи';

  @override
  String get realDelay => 'Реальная задержка';

  @override
  String noticePort(String port) {
    return 'Прокси Mozilla не подключается к порту $port. Через VPN идут только порты 80, 443, 8080 и 8443.';
  }

  @override
  String get noticeCommand => 'Этот тип подключения не поддерживается VPN.';

  @override
  String noticeTimes(int count, String time) {
    return 'Раз: $count, последний — $time';
  }

  @override
  String get dismiss => 'Скрыть';

  @override
  String get modeRecommended => 'Рекомендуемый';

  @override
  String get modeFastest => 'Самый быстрый';

  @override
  String get modeRecommendedHint => 'Mozilla выбирает локацию за вас.';

  @override
  String get modeFastestHint =>
      'При каждом подключении выбирается локация с наименьшей задержкой.';

  @override
  String get testDelay => 'Проверить задержку';

  @override
  String get testingDelay => 'Проверка… это может занять до минуты';

  @override
  String get search => 'Поиск';

  @override
  String get noAnswer => 'Нет ответа';

  @override
  String get noLocationAnswered =>
      'Серверы заблокированы в этом интернете. Нажмите кнопку подключения на главной странице: приложение само найдёт путь в обход блокировки. Затем проверьте снова.';

  @override
  String get dataUsage => 'Расход трафика';

  @override
  String get usageToday => 'Сегодня';

  @override
  String get usageYesterday => 'Вчера';

  @override
  String get usageNone => 'Пока ничего не израсходовано.';

  @override
  String get usageDown => 'Загрузка';

  @override
  String get usageUp => 'Отправка';

  @override
  String get usageVpn => 'Трафик VPN';

  @override
  String get usageDirect => 'Прямой трафик';

  @override
  String get usageReset => 'Сбросить расход трафика';

  @override
  String get usageResetTitle => 'Сбросить расход трафика';

  @override
  String get usageResetBody =>
      'Статистика расхода за все дни будет удалена без возможности восстановления.';

  @override
  String get usageResetConfirm => 'Сбросить';

  @override
  String get usageTotal => 'Всего';

  @override
  String get usageAll => 'Всё время';

  @override
  String get usageWeek => '7 дней';

  @override
  String get usageMonth => '30 дней';

  @override
  String usagePage(int page, int pages) {
    return 'Страница $page из $pages';
  }

  @override
  String get usageNewer => 'Более новые дни';

  @override
  String get usageOlder => 'Более старые дни';

  @override
  String delayProgress(int done, int total) {
    return 'Проверено $done из $total';
  }

  @override
  String get stopDelayTest => 'Остановить';

  @override
  String testedAgo(String ago) {
    return 'Проверено $ago';
  }

  @override
  String delaySummary(int answered, int total) {
    return 'Ответили $answered из $total';
  }

  @override
  String get noServers =>
      'Серверов пока нет. Они появятся, когда ядро свяжется с Mozilla.';

  @override
  String get levelAll => 'Все';

  @override
  String get filter => 'Фильтр';

  @override
  String get follow => 'Автопрокрутка';

  @override
  String get clear => 'Очистить';

  @override
  String get copyAll => 'Копировать всё';

  @override
  String get logsCopied => 'Логи скопированы';

  @override
  String get noLogs => 'Логов пока нет.';

  @override
  String get sectionAccounts => 'Автосмена аккаунтов';

  @override
  String get switchThreshold => 'Менять аккаунт при';

  @override
  String get switchThresholdHint =>
      'Когда израсходована эта доля трафика, включается следующий аккаунт.';

  @override
  String get signInMethod => 'Способ входа';

  @override
  String get signInMethodBrowser => 'Вход через браузер';

  @override
  String get signInMethodApi => 'Прямой вход';

  @override
  String get browserSignInBroken => 'Не удалось открыть страницу входа.';

  @override
  String get browserSignInBlocked =>
      'Mozilla не завершила последний шаг добавления аккаунта (HTTP 406).';

  @override
  String get browserSignInFallback => 'Вход с почтой и паролем';

  @override
  String get backupExport => 'Сохранить резервную копию';

  @override
  String get backupImport => 'Импортировать резервную копию';

  @override
  String backupSaved(String name) {
    return 'Сохранено: $name';
  }

  @override
  String get backupImportTitle => 'Добавить эти аккаунты?';

  @override
  String get backupAccountExists => 'Уже добавлен; вход будет взят из файла';

  @override
  String get backupImportAction => 'Добавить';

  @override
  String backupImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавлено $count аккаунта',
      many: 'Добавлено $count аккаунтов',
      few: 'Добавлено $count аккаунта',
      one: 'Добавлен $count аккаунт',
    );
    return '$_temp0';
  }

  @override
  String get sectionDns => 'DNS';

  @override
  String get dnsPreset => 'DNS-серверы';

  @override
  String get dnsSystem => 'Системные';

  @override
  String get dnsAuto => 'Авто (Cloudflare, Google, Quad9)';

  @override
  String get dnsCustom => 'Свои';

  @override
  String get dnsCustomHint =>
      'По одному на строку: https://…/dns-query, tls://… или IP-адрес.';

  @override
  String get dnsFallback => 'Системный DNS как запасной';

  @override
  String get testDns => 'Проверить DNS';

  @override
  String get transport => 'Протокол';

  @override
  String get transportH3 => 'HTTP/3 (QUIC)';

  @override
  String get ipVersion => 'Версия IP';

  @override
  String get ipVersionAuto => 'Авто (сначала IPv4, затем IPv6)';

  @override
  String get ipVersionDual => 'Оба сразу (dual-stack)';

  @override
  String get ipVersionV6First => 'Сначала IPv6, затем IPv4';

  @override
  String get ipVersionV4 => 'Только IPv4';

  @override
  String get ipVersionV6 => 'Только IPv6';

  @override
  String get tunMtu => 'MTU';

  @override
  String get tunMtuHint =>
      'Размер пакета интерфейса VPN, от 1280 до 9000. Пусто: автоматически.';

  @override
  String get tunMtuInvalid => 'Число от 1280 до 9000 или пусто';

  @override
  String get transportH2 => 'HTTP/2 (TCP)';

  @override
  String get transportH1 => 'HTTP/1.1 (TLS)';

  @override
  String get directRules => 'Напрямую';

  @override
  String get directRulesHint =>
      'Сайты и адреса из этого списка открываются без VPN, напрямую через ваш интернет. Правила выбранной страны уже здесь: добавляйте, меняйте или удаляйте строки. Выбор другой страны заменит их её правилами.';

  @override
  String get restoreRegionRules => 'Вернуть правила страны';

  @override
  String get blockRules => 'Блокировать';

  @override
  String get blockRulesHint =>
      'Сайты и адреса из этого списка не открываются вообще — ни напрямую, ни через VPN: для рекламы или сайтов, которые не должны открываться никогда.';

  @override
  String get rulesTitle => 'Правила';

  @override
  String get ruleSyntaxTitle => 'Как написать правило';

  @override
  String get resolveDomains => 'Применять IP-правила к доменам';

  @override
  String get routingLists => 'Geo-файлы';

  @override
  String get listSource => 'Источник списков';

  @override
  String get listSourceCustom => 'Задано вручную';

  @override
  String listsUpdatedAgo(String ago) {
    return 'Обновлено $ago';
  }

  @override
  String get updateLists => 'Обновить geo-файлы';

  @override
  String get listsUpdated => 'Geo-файлы обновлены.';

  @override
  String get testDestination => 'Проверить маршрут';

  @override
  String get destinationHint => 'Домен, IP-адрес или URL';

  @override
  String get check => 'Проверить';

  @override
  String get routeDirect => 'Напрямую';

  @override
  String get routeProxy => 'Через VPN';

  @override
  String get routeBlock => 'Заблокировано';

  @override
  String ruleMatched(String rule) {
    return 'Правило: $rule';
  }

  @override
  String get portRefusedNote => 'Прокси Mozilla не подключается к этому порту.';

  @override
  String get sectionAdvanced => 'Дополнительно';

  @override
  String get tlsFragment => 'Фрагментация TLS';

  @override
  String get tlsFragmentAuto => 'Автоматически';

  @override
  String get tlsFragmentAutoHint =>
      'Пробует другие способы, если обычное подключение не удаётся.';

  @override
  String get tlsFragmentOff => 'Выключено';

  @override
  String get tlsFragmentFirstByte => 'Первый байт';

  @override
  String get tlsFragmentSni => 'Имя сервера (SNI)';

  @override
  String get tlsFragmentFirstByteHint =>
      'Разделяет заголовок TLS на первом байте (0x16)';

  @override
  String get tlsFragmentSniHint =>
      'Разбивает имя сервера (SNI) на несколько TCP-пакетов';

  @override
  String get tlsFragmentRecord => 'Запись TLS';

  @override
  String get tlsFragmentRecordHint =>
      'Разбивает имя сервера (SNI) на две записи TLS';

  @override
  String get tlsFragmentOffHint => 'Обычное подключение TLS';

  @override
  String get sectionBypass => 'Mozilla settings';

  @override
  String get sharedRelay => 'Общий ретранслятор';

  @override
  String get sharedRelayHint =>
      'Использовать общие ретрансляторы приложения, если Mozilla блокирует ваш регион. Включённый личный ретранслятор имеет приоритет.';

  @override
  String get personalRelay => 'Личный ретранслятор';

  @override
  String get apiRelay => 'Сервер-ретранслятор';

  @override
  String get apiRelayUse => 'Использовать сервер-ретранслятор';

  @override
  String get apiRelayHint =>
      'Ваш собственный Cloudflare Worker или relay.php на вашем хостинге.\nИспользуется, только когда Mozilla не отвечает напрямую: через него идут вход, аккаунты и список серверов, а не трафик VPN.';

  @override
  String get upstreamProxy => 'Вышестоящий прокси';

  @override
  String get upstreamProxyOn => 'Вышестоящий прокси включён';

  @override
  String get upstreamProxyAddress => 'Адрес прокси';

  @override
  String get upstreamProxyPort => 'Порт';

  @override
  String get upstreamProxyHint =>
      'Подключение к Mozilla идёт через этот прокси: для сетей, которые блокируют или замедляют Mozilla.\nЕсли прокси работает на этом устройстве, исключите его из VPN.';

  @override
  String get upstreamProxyInvalid =>
      'Введите адрес прокси, например 127.0.0.1.';

  @override
  String get upstreamProxyInvalidPort => 'Введите порт от 1 до 65535.';

  @override
  String get upstreamProxyOwn =>
      'Это прокси самого приложения. Введите другой.';

  @override
  String get apiRelayInvalid => 'Должен быть адрес https://.';

  @override
  String get listenAddress => 'Доступ к прокси';

  @override
  String get listenLocal => '127.0.0.1 · только это устройство';

  @override
  String get listenAll => '0.0.0.0 · все сети (LAN)';

  @override
  String get proxyUsername => 'Имя пользователя прокси';

  @override
  String get proxyPassword => 'Пароль прокси';

  @override
  String get proxyLoginHint =>
      'Приложениям нужно будет указать эти данные. Оставьте оба поля пустыми, чтобы прокси работал без пароля.';

  @override
  String get loginBothOrNone => 'Заполните оба поля или оставьте оба пустыми.';

  @override
  String get proxyLogin => 'Логин и пароль прокси';

  @override
  String get idleSleep => 'Спящий режим после простоя';

  @override
  String get sleepNever => 'Никогда';

  @override
  String sleepMinutes(int count) {
    return '$count мин';
  }

  @override
  String get sleepHour => '1 час';

  @override
  String get showPublicIp => 'Показывать публичный IP';

  @override
  String get speedInNotification => 'Показывать скорость в уведомлении';

  @override
  String get showAppModeSwitch => 'Быстрое переключение режима VPN';

  @override
  String get liveTraffic => 'Текущая скорость';

  @override
  String get totalTraffic => 'Всего трафика';

  @override
  String get verboseLogs => 'Подробные логи';

  @override
  String get webDashboard => 'Веб-панель';

  @override
  String get webDashboardOpen => 'Открыть';

  @override
  String get webDashboardHint => 'Расширенные настройки и другие инструменты';

  @override
  String numberInvalid(int min, int max) {
    return 'Введите число от $min до $max';
  }

  @override
  String get notifySwitchedTitle => 'Аккаунт сменён';

  @override
  String notifySwitchedBody(String name) {
    return 'Теперь используется $name.';
  }

  @override
  String get notifySignInTitle => 'Нужен вход';

  @override
  String get notifySignInBody =>
      'Войдите снова в один из аккаунтов на странице «Аккаунты».';

  @override
  String get navAbout => 'О программе';

  @override
  String get appVersionLabel => 'Версия приложения';

  @override
  String get coreVersionLabel => 'Версия ядра';

  @override
  String get checkUpdates => 'Проверить обновления';

  @override
  String get checkingUpdates => 'Проверка…';

  @override
  String get upToDate => 'У вас последняя версия.';

  @override
  String updateAvailable(String version) {
    return 'Доступна версия $version.';
  }

  @override
  String updateRequired(String version) {
    return 'Обновите приложение до версии $version. Это обновление необходимо.';
  }

  @override
  String get download => 'Скачать';

  @override
  String updateCheckFailed(String error) {
    return 'Не удалось проверить обновления: $error';
  }

  @override
  String get updateCheckNoNetwork =>
      'Не удалось связаться с BlueGate. Проверьте подключение к интернету и попробуйте ещё раз.';

  @override
  String get updateNow => 'Обновить';

  @override
  String updateDownloading(String version) {
    return 'Загрузка версии $version…';
  }

  @override
  String updateReady(String version) {
    return 'Версия $version готова к установке.';
  }

  @override
  String updateInstalling(String version) {
    return 'Установка версии $version. Приложение закроется и откроется снова.';
  }

  @override
  String updateFailed(String version) {
    return 'Не удалось обновиться до версии $version.';
  }

  @override
  String updateDone(String version) {
    return 'Обновлено до версии $version.';
  }

  @override
  String updateRolledBack(String version) {
    return 'Обновление до версии $version не завершилось, поэтому приложение вернулось к предыдущей версии.';
  }

  @override
  String get tapToConnect => 'Нажмите, чтобы подключиться';

  @override
  String get tapToDisconnect => 'Нажмите, чтобы отключиться';

  @override
  String get startOnBoot => 'Запускать при включении';

  @override
  String get connectOnStartup => 'Подключаться при включении';

  @override
  String get autostartShowsWindow => 'Показывать окно приложения';

  @override
  String get proxyServiceActive => 'Прокси-служба работает';

  @override
  String get navHome => 'Главная';

  @override
  String get groupApp => 'Приложение';

  @override
  String get groupNetwork => 'Сеть';

  @override
  String get stateOff => 'Отключено';

  @override
  String get tapToConnectPhone => 'Нажмите, чтобы подключиться';

  @override
  String get tapToDisconnectPhone => 'Нажмите, чтобы отключиться';

  @override
  String get tapToConnectTv => 'Нажмите OK, чтобы подключиться';

  @override
  String get tapToDisconnectTv => 'Нажмите OK, чтобы отключиться';

  @override
  String lanAddress(String address) {
    return 'LAN $address';
  }

  @override
  String get recommendedLocation => 'Рекомендуемая локация';

  @override
  String dataLeftOf(String limit) {
    return 'из $limit';
  }

  @override
  String get homeLocation => 'Локация';

  @override
  String get connectedTo => 'Подключено к';

  @override
  String get vpnNotAllowed =>
      'Для VPN нужно ваше разрешение. Нажмите кнопку ещё раз и разрешите подключение.';

  @override
  String get dataUsedTitle => 'Использовано';

  @override
  String get monthlyData => 'Трафик';

  @override
  String get bypassApps => 'Раздельное туннелирование';

  @override
  String get appClipboardImport => 'Импорт из буфера обмена';

  @override
  String get appClipboardExport => 'Экспорт в буфер обмена';

  @override
  String get appClipboardUnavailable =>
      'Не удалось получить доступ к буферу обмена.';

  @override
  String get appClipboardNoMatches =>
      'Имена пакетов в буфере обмена не совпадают ни с одним установленным приложением.';

  @override
  String get appClipboardMerge => 'Объединить';

  @override
  String get appClipboardReplace => 'Заменить';

  @override
  String appClipboardImportPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Найдено совпадений среди установленных приложений: $count. Добавить их к текущему списку или заменить его?',
    );
    return '$_temp0';
  }

  @override
  String appClipboardImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Импортировано приложений: $count.',
    );
    return '$_temp0';
  }

  @override
  String appClipboardExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Скопировано имён пакетов: $count.',
    );
    return '$_temp0';
  }

  @override
  String get connectRetrying => 'Не удалось подключиться. Проверьте интернет.';

  @override
  String get failUnreachable =>
      'Не удалось связаться с серверами Mozilla. Попробуйте другое подключение к интернету.';

  @override
  String get failUpstreamProxy =>
      'Не удалось связаться с Mozilla через вышестоящий прокси. Проверьте, что он работает.';

  @override
  String get failInsideVpn =>
      'Этот интернет уже идёт через VPN. Отключите его.';

  @override
  String get failRefused =>
      'Сервер Mozilla отклонил подключение. Попробуйте снова через несколько минут.';

  @override
  String get failLocationRefused =>
      'Эта страна недоступна для вашего аккаунта. Выберите другую страну.';

  @override
  String get useRecommendedLocation => 'Использовать рекомендуемую локацию';

  @override
  String exitMismatch(String exit, String chosen) {
    return 'Выбрано: $chosen, но ваш IP определяется как $exit.';
  }

  @override
  String get failSignIn =>
      'Сеанс этого аккаунта истёк. Войдите снова на странице «Аккаунты».';

  @override
  String get failQuota =>
      'Трафик этого месяца исчерпан. Добавьте другой аккаунт.';

  @override
  String get failNotEntitled =>
      'Mozilla не разрешает этому аккаунту пользоваться VPN. Добавьте другой аккаунт.';

  @override
  String get failRegion => 'Mozilla не предоставляет сервис в вашей стране.';

  @override
  String get failServer =>
      'Временная проблема в сервисе Mozilla. Приложение само попробует снова.';

  @override
  String get failNoAccount =>
      'Нет готового аккаунта. Откройте страницу «Аккаунты».';

  @override
  String get failTestSite =>
      'Подключено к серверу, но сайты не открываются. Попробуйте другую страну.';

  @override
  String get failOther => 'Не удалось подключиться. Попробуйте снова.';

  @override
  String get failNoInternet =>
      'Нет интернета. Проверьте Wi-Fi или мобильный интернет.';

  @override
  String get waitingForNetwork => 'Ожидание подключения к интернету…';

  @override
  String proxyStartFailed(String port) {
    return 'Прокси не удалось запустить на порту $port. Выберите другой порт.';
  }

  @override
  String get connectionSettings => 'Настройки подключения';

  @override
  String get appModeExclude => 'Выбранные приложения — напрямую';

  @override
  String get appModeInclude => 'Только выбранные — через VPN';

  @override
  String get appModeExcludeHint =>
      'Выбранные приложения подключаются напрямую, не через VPN: например, банковские, которые не пускают с зарубежных IP.';

  @override
  String get appModeIncludeHint =>
      'Через VPN идут только выбранные приложения; остальные подключаются напрямую.';

  @override
  String get modeAllApps => 'Все приложения';

  @override
  String get modeAllAppsHint => 'Все приложения идут через VPN';

  @override
  String get modeSelectedApps => 'Выбранные приложения';

  @override
  String get modeSelectedAppsHint => 'Только выбранные приложения';

  @override
  String selectedAppsCount(String count) {
    return 'Выбранные приложения  $count';
  }

  @override
  String get allTrafficThroughVpn => 'Весь трафик телефона идёт через VPN.';

  @override
  String fromRegionList(String region) {
    return 'Рекомендуется: есть в списке «$region»';
  }

  @override
  String get modeProxy => 'Прокси';

  @override
  String get connectionMode => 'Режим подключения';

  @override
  String get modeProxyHint =>
      'Через прокси идут только приложения, в которых он настроен.';

  @override
  String get modeSystemProxyHint =>
      'Через прокси идут Windows и большинство приложений.';

  @override
  String get modeSystemProxyHintOther =>
      'Через прокси идут браузеры и большинство приложений.';

  @override
  String get suggestedApps => 'Рекомендуемые приложения';

  @override
  String get showSystemApps => 'Показывать системные приложения';

  @override
  String suggestedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выбрано $count рекомендуемых приложений',
      few: 'Выбрано $count рекомендуемых приложения',
      one: 'Выбрано $count рекомендуемое приложение',
      zero: 'Рекомендуемые приложения уже выбраны',
    );
    return '$_temp0';
  }

  @override
  String get autoSection => 'Автоматически';

  @override
  String get locationsSection => 'Локации';

  @override
  String get dnsSummaryOk => 'Шифрованный DNS работает';

  @override
  String dnsSummaryFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не удалось разрешить $count имён',
      few: 'Не удалось разрешить $count имени',
      one: 'Не удалось разрешить $count имя',
    );
    return '$_temp0';
  }

  @override
  String dnsVia(String server) {
    return 'через $server';
  }

  @override
  String dnsSummaryDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'DNS вашей сети вернул адрес фильтра для $count имён. Приложение такие ответы не использует.',
      one:
          'DNS вашей сети вернул адрес фильтра для $count имени. Приложение такие ответы не использует.',
    );
    return '$_temp0';
  }

  @override
  String get dnsAnswer => 'Ответ:';

  @override
  String get dnsNetworkAnswer => 'DNS сети:';

  @override
  String get dnsFiltered => 'фильтруется';

  @override
  String get rulesSyntaxTitle => 'По одному правилу в строке';

  @override
  String get ruleDomain => 'Сайт и его поддомены';

  @override
  String get ruleFull => 'Только этот домен';

  @override
  String get ruleKeyword => 'Домены, содержащие слово';

  @override
  String get ruleGeosite => 'Сайты с тегом из geo-файлов';

  @override
  String get ruleGeoip => 'IP-адреса страны из geo-файлов';

  @override
  String get ruleIp => 'IP-адрес или подсеть';

  @override
  String get modeVpn => 'VPN';

  @override
  String get modeProxyOnly => 'Только прокси';

  @override
  String get noNetwork =>
      'Нет подключения к интернету. Включите Wi-Fi или мобильные данные.';

  @override
  String get blockAds => 'Блокировать рекламу';

  @override
  String systemProxyTakenBy(String address) {
    return 'Другая программа переключила системный прокси на $address, поэтому трафик идёт не через VPN.';
  }

  @override
  String get systemProxyTakenOff =>
      'Другая программа выключила системный прокси, поэтому трафик идёт не через VPN.';

  @override
  String get setSystemProxyAgain => 'Настроить снова';

  @override
  String get modeTun => 'TUN';

  @override
  String modeTunHint(String os) {
    return 'Весь трафик $os идёт через VPN.';
  }

  @override
  String get osWindows => 'Windows';

  @override
  String get osLinux => 'Linux';

  @override
  String get osMacos => 'macOS';

  @override
  String get tunInstallWaiting =>
      'Ожидание разрешения на установку службы TUN…';

  @override
  String get tunInstallCancelled =>
      'Режиму TUN один раз нужно разрешение администратора. Оно не было дано, поэтому режим не изменился.';

  @override
  String tunInstallFailed(String error) {
    return 'Не удалось установить службу TUN: $error';
  }

  @override
  String get tunStarting => 'Включение режима TUN…';

  @override
  String get tunFailed => 'Режим TUN не включился. Повторная попытка…';

  @override
  String get tunLost => 'Режим TUN неожиданно выключился. Повторная попытка…';

  @override
  String get tunNotRunning => 'Служба TUN не запущена. Повторная попытка…';

  @override
  String get tunMissing => 'Служба TUN не установлена.';

  @override
  String get tunOutdated =>
      'Служба TUN старше этого приложения. Установите её снова, чтобы пользоваться режимом TUN.';

  @override
  String get tunAppOutdated =>
      'Служба TUN новее этого приложения. Обновите приложение, чтобы пользоваться режимом TUN.';

  @override
  String get tunBusy => 'Режимом TUN пользуется другая копия BlueGate VPN.';

  @override
  String get tunNoDriver =>
      'Драйвер TUN в системе недоступен. Перезагрузите компьютер и повторите попытку.';

  @override
  String get tunInstall => 'Установить';

  @override
  String get tunInstallAgain => 'Установить снова';

  @override
  String get trayTunMode => 'Режим TUN (все приложения)';

  @override
  String get removeTunService => 'Удалить службу TUN';

  @override
  String get removeTunServiceHint =>
      'Удаляет системную службу, которую использует режим TUN. Если снова выбрать TUN, она установится заново.';

  @override
  String get tunServiceRemoved => 'Служба TUN удалена.';

  @override
  String get tunInstallPrompt =>
      'BlueGate VPN хочет установить службу для режима TUN.';

  @override
  String get tunRemovePrompt => 'BlueGate VPN хочет удалить службу режима TUN.';

  @override
  String tunRemoveFailed(String error) {
    return 'Не удалось удалить службу TUN: $error';
  }

  @override
  String get sectionTun => 'Настройки TUN';

  @override
  String get tunPrograms => 'Программы в обход VPN';

  @override
  String get tunProgramsHint =>
      'Подключаются напрямую, не через Mozilla. Только для программ, которые работают без VPN.';

  @override
  String get tunProgramsEmpty => 'Программ пока нет.';

  @override
  String get addProgram => 'Добавить программу';

  @override
  String get programFiles => 'Программы';

  @override
  String get tunProgramAll => 'Весь трафик';

  @override
  String get tunProgramAllHint => 'Вся программа подключается напрямую.';

  @override
  String get tunProgramUdp => 'Только UDP';

  @override
  String get tunProgramUdpHint =>
      'Напрямую идёт только её UDP; остальное — через VPN.';

  @override
  String get udpNoticeSetting => 'Уведомление о заблокированном UDP';

  @override
  String udpNoticeBody(String program) {
    return 'UDP-трафик программы $program не идёт через VPN.';
  }

  @override
  String get dontShowAgain => 'Больше не показывать';

  @override
  String get addRunningProgram => 'Из запущенных программ';

  @override
  String get addProgramFile => 'Выбрать файл…';

  @override
  String get addProgramName => 'Ввести имя…';

  @override
  String get programNameHint =>
      'Имя файла программы, например steam.exe; * означает любой текст (steam* — все программы Steam).';

  @override
  String get runningProgramsEmpty => 'Других запущенных программ нет.';

  @override
  String get tabLog => 'Лог';

  @override
  String get tabConnections => 'Подключения';

  @override
  String get connectionsEmpty => 'Подключений пока нет.';

  @override
  String connectionsOpen(int count) {
    return 'Открыто: $count';
  }

  @override
  String get connTime => 'Время';

  @override
  String get connRoute => 'Правило';

  @override
  String get connDestination => 'Назначение';

  @override
  String get connInbound => 'Вход';

  @override
  String get connProtocol => 'Протокол';

  @override
  String get connColumns => 'Столбцы';

  @override
  String get connTraffic => 'Трафик';

  @override
  String get connDuration => 'Длительность';

  @override
  String get connRouteVpn => 'Прокси';

  @override
  String get connRouteDirect => 'Напрямую';

  @override
  String get connRouteBlocked => 'Заблокировано';

  @override
  String get connRoutePort => 'Порт отклонён';

  @override
  String get connRouteFailed => 'Ошибка';

  @override
  String get testRelay => 'Проверить реле';

  @override
  String get relayTestTitle => 'Проверка реле';

  @override
  String get relayTestHint =>
      'Проверяется только реле. Запросы к Mozilla и данные аккаунта не отправляются.';

  @override
  String get relayTestPassed => 'Реле готово';

  @override
  String get relayTestFailed => 'Не удалось подтвердить исправность реле';

  @override
  String get relayTestCopy => 'Копировать отчёт';

  @override
  String get relayTestInterrupted =>
      'Проверка завершилась до получения полного результата.';

  @override
  String get warp => 'WARP';

  @override
  String get warpHint =>
      'Когда ваша сеть блокирует Mozilla, подключение идёт через WARP от Cloudflare.';

  @override
  String get warpUnavailable => 'WARP не входит в эту версию.';

  @override
  String get warpServer => 'Сервер WARP';

  @override
  String get warpSitesSee => 'Сайты видят';

  @override
  String get warpLog => 'Журнал WARP';

  @override
  String get warpHelped => 'Подключено через WARP';

  @override
  String get warpNetwork => 'Ваша сеть';

  @override
  String get warpTest => 'Проверить WARP';

  @override
  String get warpTesting => 'Проверка…';

  @override
  String get warpTestFailed => 'Не сработало';

  @override
  String get connRouteWarp => 'WARP';

  @override
  String get warpExit => 'Собственный выход WARP';

  @override
  String get warpLogCopy => 'Скопировать журнал';

  @override
  String get warpLogClear => 'Очистить журнал';

  @override
  String get warpPath => 'Путь подключения';

  @override
  String get warpOnlyWarnTitle => 'Использовать только WARP?';

  @override
  String get warpOnlyWarn =>
      'Mozilla не будет использоваться, все подключения пойдут через WARP. Вы уверены?';

  @override
  String get warpOnlyConfirm => 'Включить';

  @override
  String get failWarp => 'WARP ищет путь для подключения. Подождите.';

  @override
  String get upstreamProxyTest => 'Проверить';

  @override
  String get upstreamProxyWorks => 'Прокси работает';

  @override
  String get upstreamProxyNoAnswer =>
      'Через этот прокси ответ не пришёл. Проверьте адрес, порт и логин.';

  @override
  String get warpMode => 'Режим WARP';

  @override
  String get warpModeAuto => 'Автоматически';

  @override
  String get warpModeAutoHint =>
      'Сначала подключается к Mozilla напрямую, а если не выходит — через WARP.';

  @override
  String get warpModeAlways => 'Всегда через WARP';

  @override
  String get warpModeAlwaysHint =>
      'Подключение к Mozilla всегда идёт через WARP.';

  @override
  String get warpModeOnly => 'Только WARP';

  @override
  String get warpModeOnlyHint =>
      'Mozilla не используется, всё идёт через WARP.';

  @override
  String get warpModeOff => 'Выключено';

  @override
  String get warpModeOffHint => 'WARP не используется.';

  @override
  String get failWarpGaveUp =>
      'WARP не удалось подключиться. Попробуйте ещё раз.';

  @override
  String get resetSettings => 'Сбросить настройки';

  @override
  String get resetSettingsText =>
      'Вы уверены, что хотите вернуться к настройкам по умолчанию?';

  @override
  String get reset => 'Сбросить';

  @override
  String get resetSettingsDone => 'Настройки сброшены';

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
  String get psiphonRoute => 'Маршрут';

  @override
  String get psiphonRoutePsiphon => 'Psiphon';

  @override
  String get psiphonRouteWarpPsiphon => 'WARP -> Psiphon';

  @override
  String get psiphonRoutePsiphonWarp => 'Psiphon -> WARP';

  @override
  String get psiphonStartCountry => 'Страна старта Psiphon';

  @override
  String psiphonFinalWarpExit(String country) {
    return 'Финальный выход WARP: $country';
  }

  @override
  String get psiphonWarpCountryAuto => 'Страна WARP: автоматически';

  @override
  String get psiphonReverseProtocolNote =>
      'Psiphon → WARP нужен протокол уровня MASQUE; переключено на MASQUE.';

  @override
  String get psiphonCountry => 'Страна';

  @override
  String get psiphonAutomaticHint => 'Psiphon сам выбирает страну выхода.';

  @override
  String get psiphonCountryUnavailable => 'Сейчас недоступна';

  @override
  String get psiphonExitBadge => 'Выход';

  @override
  String psiphonActualExit(String country) {
    return 'Фактический выход: $country';
  }

  @override
  String get psiphonNoCountries => 'Стран пока нет';

  @override
  String get psiphonNoCountriesHint =>
      'Подключитесь один раз, и доступные страны появятся здесь.';

  @override
  String get psiphonProtocol => 'Протокол';

  @override
  String get psiphonConnect => 'Подключиться';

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
  String get psiphonDisconnect => 'Отключиться';

  @override
  String get psiphonAdvanced => 'Расширенные настройки';

  @override
  String get psiphonUdpNote =>
      'На маршрутах Psiphon UDP использует только DNS; остальной UDP (звонки, игры, QUIC) блокируется и никогда не идёт напрямую.';

  @override
  String get psiphonErrorBusy => 'Другая операция Psiphon уже выполняется.';

  @override
  String get psiphonErrorConnected => 'Отключитесь перед этим действием.';

  @override
  String get psiphonErrorEngineMissing => 'Движка Psiphon нет в этой сборке.';

  @override
  String get psiphonErrorConfig => 'Конфигурация Psiphon недоступна.';

  @override
  String get psiphonErrorProbe =>
      'Соединение не пропустило трафик. Попробуйте другую страну или протокол.';

  @override
  String get psiphonErrorStart => 'Движок соединения не смог запуститься.';

  @override
  String get psiphonErrorGeneric => 'Что-то пошло не так. Попробуйте ещё раз.';

  @override
  String get psiphonPencilCommon => 'Общие';

  @override
  String get psiphonPencilScan => 'Режим сканирования';

  @override
  String get psiphonScanTurbo => 'Турбо';

  @override
  String get psiphonValueBalanced => 'Сбалансированный';

  @override
  String get psiphonScanThorough => 'Тщательный';

  @override
  String get psiphonScanVerified => 'Проверенный';

  @override
  String get psiphonScanIronclad => 'Бронированный';

  @override
  String get psiphonPencilObfuscation => 'Обфускация';

  @override
  String get psiphonValueAuto => 'Авто';

  @override
  String get psiphonValueOff => 'Выкл';

  @override
  String get psiphonObfuscationLight => 'Лёгкая';

  @override
  String get psiphonObfuscationFirewall => 'Файрвол';

  @override
  String get psiphonObfuscationGfw => 'GFW';

  @override
  String get psiphonObfuscationAggressive => 'Агрессивная';

  @override
  String get psiphonPencilIpVersion => 'Версия IP';

  @override
  String get psiphonIpBoth => 'IPv4 + IPv6';

  @override
  String get psiphonPencilDns => 'DNS внутри туннеля';

  @override
  String get psiphonPencilDnsHint =>
      'До 4 IP-адресов через запятую. Пусто: по умолчанию.';

  @override
  String get psiphonPencilExitCountry => 'Страна выхода WARP';

  @override
  String get psiphonPencilExitHint =>
      'Страна выхода WARP выбирается автоматически.';

  @override
  String get psiphonPencilQuickReconnect => 'Быстрое переподключение';

  @override
  String get psiphonPencilQuickReconnectHint =>
      'Быстро переподключаться после обрыва.';

  @override
  String get psiphonPencilReconnectDelay =>
      'Задержка переподключения (секунды)';

  @override
  String get psiphonPencilZeroDefault => '0 или пусто: по умолчанию.';

  @override
  String get psiphonPencilTransport => 'Транспорт';

  @override
  String get psiphonPencilEndpoint => 'Эндпоинт';

  @override
  String get psiphonPencilOuterEndpoint => 'Внешний эндпоинт';

  @override
  String get psiphonPencilInnerEndpoint => 'Внутренний эндпоинт';

  @override
  String get psiphonPencilEndpointHint => 'IP:порт. Пусто: автоматически.';

  @override
  String get psiphonPencilSni => 'SNI';

  @override
  String get psiphonPencilSniHint =>
      'Пресет или имя хоста, например example.com.';

  @override
  String get psiphonPencilFragment => 'Фрагментация TLS';

  @override
  String get psiphonPencilFragmentSize => 'Размер фрагмента (байты)';

  @override
  String get psiphonPencilFragmentDelay => 'Задержка фрагмента (мс)';

  @override
  String get psiphonPencilEch => 'ECH';

  @override
  String get psiphonPencilOpener => 'Opener';

  @override
  String get psiphonPencilKeepalive => 'Keepalive (секунды)';

  @override
  String get psiphonPencilNat64 => 'NAT64';

  @override
  String get psiphonPencilNat64Custom => 'Список стран';

  @override
  String get psiphonPencilNat64Hint =>
      'Коды стран через запятую, например DE, NL.';

  @override
  String get psiphonPencilConnection => 'Соединение';

  @override
  String get psiphonConnectionCdn => 'CDN';

  @override
  String get psiphonConnectionDirect => 'Прямое';

  @override
  String get psiphonPencilCdnSets => 'Наборы CDN';

  @override
  String get psiphonPencilCdnHint => 'Выберите хотя бы один.';

  @override
  String get psiphonPencilReadyTimeout => 'Тайм-аут готовности (секунды)';

  @override
  String get psiphonPencilReadyTimeoutHint =>
      'От 10 до 600. По умолчанию: 180.';

  @override
  String psiphonPencilResetProtocol(String protocol) {
    return 'Сбросить $protocol';
  }

  @override
  String get psiphonPencilResetAll => 'Сбросить все расширенные настройки';

  @override
  String get psiphonPencilResetProtocolBody =>
      'Расширенные настройки этого протокола вернутся к значениям по умолчанию. Ничего не сохранится, пока вы не нажмёте «Сохранить».';

  @override
  String get psiphonPencilResetAllBody =>
      'Все расширенные настройки вернутся к значениям по умолчанию. Маршрут, протокол и страна останутся. Ничего не сохранится, пока вы не нажмёте «Сохранить».';

  @override
  String get psiphonPencilSaved => 'Расширенные настройки сохранены.';

  @override
  String get psiphonPencilSavedLive =>
      'Сохранено и применено. Новые настройки пропустили трафик, поэтому остаются.';

  @override
  String get psiphonPencilRolledBack =>
      'Ваши предыдущие настройки всё ещё используются.';

  @override
  String get psiphonPencilErrorDns =>
      'Введите до 4 действительных IP-адресов DNS.';

  @override
  String get psiphonPencilErrorReconnectDelay =>
      'Задержка переподключения должна быть от 0 до 120 секунд.';

  @override
  String get psiphonPencilErrorEndpoint =>
      'Введите эндпоинт в виде IP:порт или оставьте пустым.';

  @override
  String get psiphonPencilErrorEndpointsDiffer =>
      'Внешний и внутренний эндпоинты должны различаться.';

  @override
  String get psiphonPencilErrorSni =>
      'Введите пресет или действительное имя хоста для SNI.';

  @override
  String get psiphonPencilErrorFragmentSize =>
      'Размер фрагмента должен быть от 0 до 512.';

  @override
  String get psiphonPencilErrorFragmentDelay =>
      'Задержка фрагмента должна быть от 0 до 1000 мс.';

  @override
  String get psiphonPencilErrorKeepalive =>
      'Keepalive должен быть от 0 до 120 секунд.';

  @override
  String get psiphonPencilErrorNat64 =>
      'Введите коды стран через запятую, например DE, NL.';

  @override
  String get psiphonPencilErrorCdnSets => 'Выберите хотя бы один набор CDN.';

  @override
  String get psiphonPencilErrorReadyTimeout =>
      'Тайм-аут готовности должен быть от 10 до 600 секунд.';

  @override
  String get psiphonErrorInvalidSettings =>
      'Некоторые настройки недействительны. Проверьте их и попробуйте снова.';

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
      'Движок сам ищет лучший endpoint и сохраняет его автоматически. Это может занять несколько минут.';

  @override
  String get psiphonScanStart => 'Start scan';

  @override
  String get psiphonScanCancel => 'Cancel scan';

  @override
  String psiphonScanRunning(String elapsed) {
    return 'Сканирование… $elapsed';
  }

  @override
  String psiphonScanFound(String elapsed) {
    return 'Endpoint найден и сохранён ($elapsed).';
  }

  @override
  String psiphonScanNotFound(String elapsed) {
    return 'Endpoint не найден ($elapsed). Предыдущий endpoint сохранён.';
  }

  @override
  String get psiphonScanCancelled =>
      'Сканирование отменено. Предыдущий endpoint сохранён.';

  @override
  String get psiphonScanFailed => 'The scan could not finish.';

  @override
  String get psiphonActionsDisconnectedOnly =>
      'Disconnect before using these actions.';

  @override
  String get psiphonCatalogConfig => 'Конфигурация';

  @override
  String get psiphonCatalogHint =>
      'Предоставлена вашим сервисом. Ваши изменения сохраняются отдельно для каждой конфигурации.';

  @override
  String get psiphonCatalogEdited => 'Изменена';

  @override
  String get psiphonCatalogResetProtocolBody =>
      'Настройки этого протокола вернутся к предоставленной конфигурации. Ничего не сохранится, пока вы не нажмёте «Сохранить».';

  @override
  String get psiphonCatalogResetAllBody =>
      'Все настройки вернутся к предоставленной конфигурации, включая маршрут, протокол и страну. Ничего не сохранится, пока вы не нажмёте «Сохранить».';

  @override
  String get psiphonSettings => 'Настройки Psiphon';

  @override
  String psiphonConnectedTo(String country) {
    return 'Подключено: $country';
  }

  @override
  String get psiphonCountryWarpOnly =>
      'Не используется на маршруте только WARP.';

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
