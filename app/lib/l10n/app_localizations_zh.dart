// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'BlueGate VPN';

  @override
  String get navOverview => '概览';

  @override
  String get navAccounts => '账户';

  @override
  String get navSettings => '设置';

  @override
  String get stateConnected => '已连接';

  @override
  String get stateConnecting => '正在连接…';

  @override
  String get stateDisconnecting => '正在断开连接…';

  @override
  String get stateWaiting => '等待中';

  @override
  String get waitingForAccount => '在“账户”页添加 Firefox 账户后即可连接。';

  @override
  String get waitingForEnabledAccount => '所有账户都已关闭。请在“账户”页启用一个。';

  @override
  String get stateError => '错误';

  @override
  String get stateUnknown => '未知';

  @override
  String get restartProxy => '重启代理';

  @override
  String copied(String value) {
    return '已复制 $value';
  }

  @override
  String get activeAccount => '当前账户';

  @override
  String get noActiveAccount => '暂无使用中的账户';

  @override
  String get quotaNotRead => '尚未获取流量信息';

  @override
  String get unlimited => '不限量';

  @override
  String usedOf(String used, String limit) {
    return '已用 $used / $limit';
  }

  @override
  String resets(String date) {
    return '$date 重置';
  }

  @override
  String switchAt(int percent) {
    return '流量用到 $percent% 时切换账户';
  }

  @override
  String get publicIp => '公网 IP';

  @override
  String get testConnection => '测试连接';

  @override
  String get testing => '正在测试…';

  @override
  String get testFailed => '失败';

  @override
  String milliseconds(int value) {
    return '$value ms';
  }

  @override
  String get justNow => '刚刚';

  @override
  String minutesAgo(int n) {
    return '$n 分钟前';
  }

  @override
  String hoursAgo(int n) {
    return '$n 小时前';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天前',
    );
    return '$_temp0';
  }

  @override
  String atTime(String time) {
    return '$time';
  }

  @override
  String durationDays(int d, int h) {
    return '$d 天 $h 小时';
  }

  @override
  String durationHours(int h, int m) {
    return '$h 小时 $m 分';
  }

  @override
  String durationMinutes(int m, int s) {
    return '$m 分 $s 秒';
  }

  @override
  String durationSeconds(int s) {
    return '$s 秒';
  }

  @override
  String accountsGuide(String size) {
    return '每个 Firefox 账户每月有 $size 流量。你可以添加多个账户：一个用完后，应用会自动切换到下一个。';
  }

  @override
  String get accountsGuideUnlimited => 'Firefox 账户目前流量不限量。';

  @override
  String accountsOrderNote(int percent) {
    return '按此列表顺序使用：每个账户用到 $percent%，最后一个用到流量耗尽。';
  }

  @override
  String get addAccount => '添加账户';

  @override
  String lowQuotaNotice(String size) {
    return '此账户的流量快用完了。再添加一个账户，可再获得 $size。';
  }

  @override
  String get noAccounts => '还没有账户';

  @override
  String get noAccountsHint => '添加 Firefox 账户即可连接。';

  @override
  String get delayTestFailed => '无法测量服务器延迟。请检查网络。';

  @override
  String get delayFromLastTest => '来自上次测试';

  @override
  String get createAccountTitle => '还没有 Firefox 账户？';

  @override
  String get createAccountHint =>
      '可在 accounts.firefox.com 免费注册，然后回到这里点击“添加账户”。';

  @override
  String get moveUp => '上移';

  @override
  String get moveDown => '下移';

  @override
  String get statusActive => '使用中';

  @override
  String get statusReady => '可用';

  @override
  String get statusNeedsSignIn => '需要登录';

  @override
  String get statusReserved => '备用';

  @override
  String get statusUnavailable => '不可用';

  @override
  String statusUnavailableUntil(String date) {
    return '$date 前不可用';
  }

  @override
  String get statusDisabled => '已停用';

  @override
  String get statusEnabled => '已启用';

  @override
  String get useNow => '立即使用';

  @override
  String get signInAgain => '重新登录';

  @override
  String reasonQuotaThreshold(int percent) {
    return '此账户已用掉 $percent% 的流量，已切换到下一个账户。';
  }

  @override
  String get reasonQuotaExhausted => '本月流量已用完；每月重置后会再次使用。';

  @override
  String get reasonSignInRequired => '请重新登录以使用此账户。';

  @override
  String get reasonSignInConfirm => 'Mozilla 要求确认登录：请点“重新登录”（只需验证码）。';

  @override
  String reasonSignInFailed(String detail) {
    return '自动登录失败（$detail）。请重新登录。';
  }

  @override
  String reasonSignInWait(String time) {
    return '上次自动登录后不久就失效了；下次尝试时间为 $time。';
  }

  @override
  String reasonSignInRetry(String detail, String time) {
    return '自动登录未能完成（$detail）；将在 $time 重试。';
  }

  @override
  String get reasonNotEntitled => 'Mozilla 拒绝了此账户；稍后会重试。';

  @override
  String get more => '更多';

  @override
  String get refreshQuota => '刷新流量';

  @override
  String get remove => '删除';

  @override
  String get removeTitle => '删除账户？';

  @override
  String removeBody(String name) {
    return '$name 及其保存的登录信息将从这台电脑上删除。之后可以重新添加。';
  }

  @override
  String get unlimitedQuota => '不限流量';

  @override
  String get signInTitle => '登录';

  @override
  String get signInIntro => '使用 Firefox 账户登录。';

  @override
  String get email => '邮箱';

  @override
  String get emailInvalid => '请输入账户邮箱';

  @override
  String get password => '密码';

  @override
  String get passwordEmpty => '请输入密码';

  @override
  String get show => '显示';

  @override
  String get hide => '隐藏';

  @override
  String get signIn => '登录';

  @override
  String get continueLabel => '继续';

  @override
  String get done => '完成';

  @override
  String get close => '关闭';

  @override
  String get noBrowserTitle => '此设备没有浏览器';

  @override
  String get noBrowserText => '请在手机或电脑上打开此地址：';

  @override
  String get cancel => '取消';

  @override
  String get back => 'Back';

  @override
  String get tryAgain => '重试';

  @override
  String get signingIn => '正在登录…';

  @override
  String get accountReady => '账户已就绪';

  @override
  String get accountReadyHint => '已添加到账户列表末尾。';

  @override
  String get captchaLabel => '图片中的字符';

  @override
  String get codeLabel => '验证码';

  @override
  String get captchaBroken => '无法显示验证码图片。';

  @override
  String stepEmailCode(String email) {
    return 'Mozilla 已向 $email 发送验证码，请在此输入。';
  }

  @override
  String get stepTotp => '请输入身份验证器应用中的验证码。';

  @override
  String stepUnblockCode(String email) {
    return 'Mozilla 检测到此次登录异常，已向 $email 发送解锁码，请在此输入。';
  }

  @override
  String get stepCaptcha => '请输入图片中的字符。';

  @override
  String stepEmailLink(String email) {
    return '请打开 Mozilla 发送到 $email 的确认链接，确认后将自动继续。';
  }

  @override
  String get signInFailed => '未能添加账户。';

  @override
  String get signInCancelled => '登录已取消。';

  @override
  String get signInNoAccount => '此邮箱没有 Firefox 账户。';

  @override
  String get signInNoAccountHint =>
      '请检查邮箱地址，或用它在 Mozilla 网站免费创建一个 Firefox 账户，在邮箱中确认后再在此添加。';

  @override
  String get createAccountButton => '创建 Firefox 账户';

  @override
  String get signInWrongPassword => '密码错误。';

  @override
  String get signInNoPassword =>
      '此账户没有密码：它是通过 Google 或 Apple 登录创建的。请先设置密码，然后在此用该密码登录。';

  @override
  String get setPasswordButton => '设置密码';

  @override
  String get signInTooManyAttempts => '尝试次数过多。请稍候再试。';

  @override
  String get signInUnblockRejected => '解锁码未被接受。请使用 Mozilla 最新邮件中的验证码。';

  @override
  String get signInWrongCode =>
      '验证码错误或已过期。请使用 Mozilla 最新邮件中的验证码；发送新验证码后，旧的即失效。';

  @override
  String get signInWrongTotp => '验证码错误。请输入身份验证器应用当前显示的验证码。';

  @override
  String get signInTooManyCodes => '错误的验证码过多。请重新开始登录。';

  @override
  String get signInTimedOut => '登录耗时过长。请重新开始。';

  @override
  String get signInNetwork => '无法连接 Mozilla。请检查网络后重试。';

  @override
  String get signInDns => 'DNS 没有响应。请在设置中打开系统 DNS，或重置设置。';

  @override
  String get coreConnecting => '正在连接核心…';

  @override
  String get coreLost => '与核心的连接已断开，正在重试…';

  @override
  String get cantReachCore => '无法连接到核心';

  @override
  String get startingCore => '正在启动核心…';

  @override
  String get retry => '重试';

  @override
  String errNoCore(String path) {
    return '在应用旁边找不到核心程序（$path）。';
  }

  @override
  String errCoreExited(String detail) {
    return '核心已停止：$detail';
  }

  @override
  String get errNotAnswering => '核心没有响应。';

  @override
  String get errRefused => '核心拒绝了本应用的连接，它可能属于另一个正在运行的副本。';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsNoMatch => '没有匹配结果';

  @override
  String get sectionGeneral => '常规';

  @override
  String get language => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get theme => '主题';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get closeBehavior => '关闭窗口时';

  @override
  String get closeAsk => '每次询问';

  @override
  String get closeTray => '最小化到托盘';

  @override
  String get closeQuit => '退出应用';

  @override
  String get sectionConnection => '连接';

  @override
  String get localProxy => '本地代理';

  @override
  String get systemProxy => '系统代理';

  @override
  String get sectionRouting => '分流';

  @override
  String get routingDirect => '本地网站直连';

  @override
  String get routingDirectHint => '所选国家的网站和 IP 不走 VPN，打开更快，也节省流量。';

  @override
  String get region => '国家';

  @override
  String get regionIr => '伊朗';

  @override
  String get regionCn => '中国';

  @override
  String get regionRu => '俄罗斯';

  @override
  String get regionAf => '阿富汗';

  @override
  String get regionTr => '土耳其';

  @override
  String get regionId => '印度尼西亚';

  @override
  String get regionBr => '巴西';

  @override
  String get regionNone => '无';

  @override
  String get saved => '已保存';

  @override
  String get dataFolder => '数据文件夹';

  @override
  String get openFolder => '打开文件夹';

  @override
  String get unofficialNote => '非官方客户端，与 Mozilla 无关。';

  @override
  String get closeTitle => '关闭窗口？';

  @override
  String get closeBody => '最小化到托盘后 VPN 保持连接；退出则会断开。';

  @override
  String get rememberChoice => '记住我的选择';

  @override
  String get minimizeToTray => '最小化到托盘';

  @override
  String get quit => '退出';

  @override
  String get trayOpen => '打开';

  @override
  String get trayQuit => '退出';

  @override
  String get trayProxyOnly => '仅代理服务';

  @override
  String get traySetSystemProxy => '设置系统代理';

  @override
  String errPortInUse(String port) {
    return '端口 $port 被其他程序占用，应用无法连接到核心。';
  }

  @override
  String proxyPortInUse(String port) {
    return '端口 $port 被其他程序占用，代理无法启动。';
  }

  @override
  String get changePort => '更改端口';

  @override
  String get portDialogTitle => '选择端口';

  @override
  String portDialogBody(String port) {
    return '端口 $port 已被占用。下方已推荐一个空闲端口，你也可以输入其他端口。';
  }

  @override
  String get portChangeBody => '其他应用通过此端口连接。请选择 1024 到 65535 之间的端口。';

  @override
  String get portLabel => '端口';

  @override
  String get portInvalid => '请输入 1024 到 65535 之间的端口';

  @override
  String get portBusy => '此端口也已被占用';

  @override
  String get portInUse => '其他程序正在使用此端口';

  @override
  String get save => '保存';

  @override
  String get proxyPort => '代理端口';

  @override
  String get appPort => '应用端口';

  @override
  String get welcomeTitle => '欢迎';

  @override
  String get welcomeBody => '请选择语言和所在国家。本国网站将直连访问，不走 VPN，速度更快，也节省流量。';

  @override
  String get start => '开始';

  @override
  String routingSuggestTitle(String country) {
    return '$country网站直连？';
  }

  @override
  String routingSuggestBody(String country) {
    return '$country的网站和 IP 将直连访问，不走 VPN。可在“分流”中更改。';
  }

  @override
  String get yes => '是';

  @override
  String get notNow => '暂不';

  @override
  String get navServers => '服务器';

  @override
  String get navLogs => '日志';

  @override
  String get realDelay => '真实延迟';

  @override
  String noticePort(String port) {
    return 'Mozilla 代理不支持端口 $port，只有 80、443、8080 和 8443 端口可以走 VPN。';
  }

  @override
  String get noticeCommand => 'VPN 不支持此类连接。';

  @override
  String noticeTimes(int count, String time) {
    return '$count 次，最近一次 $time';
  }

  @override
  String get dismiss => '忽略';

  @override
  String get modeRecommended => '推荐';

  @override
  String get modeFastest => '最快';

  @override
  String get modeRecommendedHint => '由 Mozilla 为你选择节点。';

  @override
  String get modeFastestHint => '每次连接时自动选择延迟最低的节点。';

  @override
  String get testDelay => '测试真实延迟';

  @override
  String get testingDelay => '正在测试…可能需要一分钟';

  @override
  String get search => '搜索';

  @override
  String get noAnswer => '无响应';

  @override
  String get noLocationAnswered =>
      '此网络屏蔽了服务器。请在主页点击连接按钮，应用会自行找到绕过屏蔽的路径。然后再测试一次。';

  @override
  String get dataUsage => '流量统计';

  @override
  String get usageToday => '今天';

  @override
  String get usageYesterday => '昨天';

  @override
  String get usageNone => '尚无使用记录。';

  @override
  String get usageDown => '下载';

  @override
  String get usageUp => '上传';

  @override
  String get usageVpn => 'VPN 流量';

  @override
  String get usageDirect => '直连流量';

  @override
  String get usageReset => '重置流量统计';

  @override
  String get usageResetTitle => '重置流量统计';

  @override
  String get usageResetBody => '所有日期的流量统计都将被删除，且无法恢复。';

  @override
  String get usageResetConfirm => '重置';

  @override
  String get usageTotal => '合计';

  @override
  String get usageAll => '全部';

  @override
  String get usageWeek => '最近 7 天';

  @override
  String get usageMonth => '最近 30 天';

  @override
  String usagePage(int page, int pages) {
    return '第 $page 页，共 $pages 页';
  }

  @override
  String get usageNewer => '较新的日期';

  @override
  String get usageOlder => '较早的日期';

  @override
  String delayProgress(int done, int total) {
    return '已测试 $done/$total';
  }

  @override
  String get stopDelayTest => '停止';

  @override
  String testedAgo(String ago) {
    return '$ago测试';
  }

  @override
  String delaySummary(int answered, int total) {
    return '$answered/$total 个节点有响应';
  }

  @override
  String get noServers => '暂无服务器。核心连接到 Mozilla 后即会显示。';

  @override
  String get levelAll => '全部';

  @override
  String get filter => '筛选';

  @override
  String get follow => '自动滚动';

  @override
  String get clear => '清空';

  @override
  String get copyAll => '复制';

  @override
  String get logsCopied => '日志已复制';

  @override
  String get noLogs => '暂无日志。';

  @override
  String get sectionAccounts => '自动切换账户';

  @override
  String get switchThreshold => '切换阈值';

  @override
  String get switchThresholdHint => '流量用到此比例时，自动切换到下一个账户。';

  @override
  String get signInMethod => '登录方式';

  @override
  String get signInMethodBrowser => '通过浏览器登录';

  @override
  String get signInMethodApi => '直接登录';

  @override
  String get browserSignInBroken => '无法打开登录页面。';

  @override
  String get browserSignInBlocked => 'Mozilla 未能完成添加账号的最后一步（HTTP 406）。';

  @override
  String get browserSignInFallback => '使用邮箱和密码登录';

  @override
  String get backupExport => '保存备份';

  @override
  String get backupImport => '导入备份';

  @override
  String backupSaved(String name) {
    return '已保存：$name';
  }

  @override
  String get backupImportTitle => '添加这些账户？';

  @override
  String get backupAccountExists => '已添加；将使用文件中的登录信息';

  @override
  String get backupImportAction => '添加';

  @override
  String backupImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已添加 $count 个账户',
    );
    return '$_temp0';
  }

  @override
  String get sectionDns => 'DNS';

  @override
  String get dnsPreset => 'DNS 服务器';

  @override
  String get dnsSystem => '系统';

  @override
  String get dnsAuto => '自动（Cloudflare、Google、Quad9）';

  @override
  String get dnsCustom => '自定义';

  @override
  String get dnsCustomHint => '每行一个：https://…/dns-query、tls://… 或 IP 地址。';

  @override
  String get dnsFallback => '回退到系统 DNS';

  @override
  String get testDns => '测试 DNS';

  @override
  String get transport => '协议';

  @override
  String get transportH3 => 'HTTP/3 (QUIC)';

  @override
  String get ipVersion => 'IP 版本';

  @override
  String get ipVersionAuto => '自动（先 IPv4，再 IPv6）';

  @override
  String get ipVersionDual => '同时使用两者（双栈）';

  @override
  String get ipVersionV6First => '先 IPv6，再 IPv4';

  @override
  String get ipVersionV4 => '仅 IPv4';

  @override
  String get ipVersionV6 => '仅 IPv6';

  @override
  String get tunMtu => 'MTU';

  @override
  String get tunMtuHint => 'VPN 接口的数据包大小，1280 到 9000。留空：自动。';

  @override
  String get tunMtuInvalid => '1280 到 9000 之间的数字，或留空';

  @override
  String get transportH2 => 'HTTP/2 (TCP)';

  @override
  String get transportH1 => 'HTTP/1.1 (TLS)';

  @override
  String get directRules => '直连';

  @override
  String get directRulesHint =>
      '此列表中的网站和地址不经过 VPN，直接通过你自己的网络打开。所选国家的规则已在此处：可以添加、修改或删除。选择其他国家会替换为该国的规则。';

  @override
  String get restoreRegionRules => '恢复该国家的默认规则';

  @override
  String get blockRules => '拦截';

  @override
  String get blockRulesHint =>
      '此列表中的网站和地址完全无法打开，无论直连还是通过 VPN：适用于广告或你永远不想访问的网站。';

  @override
  String get rulesTitle => '规则';

  @override
  String get ruleSyntaxTitle => '如何编写规则';

  @override
  String get resolveDomains => 'IP 规则也应用于域名';

  @override
  String get routingLists => 'Geo 文件';

  @override
  String get listSource => '列表来源';

  @override
  String get listSourceCustom => '手动设置';

  @override
  String listsUpdatedAgo(String ago) {
    return '更新于 $ago';
  }

  @override
  String get updateLists => '更新 Geo 文件';

  @override
  String get listsUpdated => 'Geo 文件已更新。';

  @override
  String get testDestination => '测试分流';

  @override
  String get destinationHint => '域名、IP 或网址';

  @override
  String get check => '检查';

  @override
  String get routeDirect => '直连';

  @override
  String get routeProxy => '走 VPN';

  @override
  String get routeBlock => '已拦截';

  @override
  String ruleMatched(String rule) {
    return '规则：$rule';
  }

  @override
  String get portRefusedNote => 'Mozilla 代理不支持此端口。';

  @override
  String get sectionAdvanced => '高级';

  @override
  String get tlsFragment => 'TLS 分片';

  @override
  String get tlsFragmentAuto => '自动';

  @override
  String get tlsFragmentAutoHint => '如果常规连接失败，则尝试其他方法。';

  @override
  String get tlsFragmentOff => '关闭';

  @override
  String get tlsFragmentFirstByte => '首字节';

  @override
  String get tlsFragmentSni => '服务器名称 (SNI)';

  @override
  String get tlsFragmentFirstByteHint => '在首字节处拆分 TLS 头部 (0x16)';

  @override
  String get tlsFragmentSniHint => '将服务器名称 (SNI) 拆分到多个 TCP 数据包';

  @override
  String get tlsFragmentRecord => 'TLS 记录';

  @override
  String get tlsFragmentRecordHint => '将服务器名称 (SNI) 拆分到两条 TLS 记录';

  @override
  String get tlsFragmentOffHint => '普通 TLS 连接';

  @override
  String get sectionBypass => 'Mozilla settings';

  @override
  String get sharedRelay => '共享中继';

  @override
  String get sharedRelayHint => '如果 Mozilla 屏蔽了你所在的地区，则使用应用的共享中继。已启用的个人中继优先。';

  @override
  String get personalRelay => '个人中继';

  @override
  String get apiRelay => '中继服务器';

  @override
  String get apiRelayUse => '使用中继服务器';

  @override
  String get apiRelayHint =>
      '你自己的 Cloudflare Worker，或你自己主机上的 relay.php。\n仅在 Mozilla 无法直接应答时使用：登录、账户和服务器列表经过它，VPN 流量不经过。';

  @override
  String get upstreamProxy => '上游代理';

  @override
  String get upstreamProxyOn => '上游代理已开启';

  @override
  String get upstreamProxyAddress => '代理地址';

  @override
  String get upstreamProxyPort => '端口';

  @override
  String get upstreamProxyHint =>
      '与 Mozilla 的连接通过此代理，适用于封锁或限速 Mozilla 的网络。\n如果代理运行在本设备上，请将其排除在 VPN 之外。';

  @override
  String get upstreamProxyInvalid => '请输入代理地址，例如 127.0.0.1。';

  @override
  String get upstreamProxyInvalidPort => '请输入 1 到 65535 之间的端口。';

  @override
  String get upstreamProxyOwn => '这是本应用自己的代理。请输入其他代理。';

  @override
  String get apiRelayInvalid => '必须是 https:// 地址。';

  @override
  String get listenAddress => '允许连接的设备';

  @override
  String get listenLocal => '127.0.0.1 · 仅本设备';

  @override
  String get listenAll => '0.0.0.0 · 所有网络（LAN）';

  @override
  String get proxyUsername => '代理用户名';

  @override
  String get proxyPassword => '代理密码';

  @override
  String get proxyLoginHint => '应用连接代理时需填写这些信息。两项都留空则无需验证。';

  @override
  String get loginBothOrNone => '请同时填写两项，或都留空。';

  @override
  String get proxyLogin => '代理认证';

  @override
  String get idleSleep => '空闲后休眠';

  @override
  String get sleepNever => '从不';

  @override
  String sleepMinutes(int count) {
    return '$count 分钟';
  }

  @override
  String get sleepHour => '1 小时';

  @override
  String get showPublicIp => '显示公网 IP';

  @override
  String get speedInNotification => '在通知中显示速度';

  @override
  String get showAppModeSwitch => '快速切换 VPN 模式';

  @override
  String get liveTraffic => '实时速度';

  @override
  String get totalTraffic => '总流量';

  @override
  String get verboseLogs => '详细日志';

  @override
  String get webDashboard => '网页控制面板';

  @override
  String get webDashboardOpen => '打开';

  @override
  String get webDashboardHint => '高级设置和更多工具';

  @override
  String numberInvalid(int min, int max) {
    return '请输入 $min 到 $max 之间的数字';
  }

  @override
  String get notifySwitchedTitle => '已切换账户';

  @override
  String notifySwitchedBody(String name) {
    return '现在使用 $name。';
  }

  @override
  String get notifySignInTitle => '需要登录';

  @override
  String get notifySignInBody => '有账户需要在“账户”页面重新登录。';

  @override
  String get navAbout => '关于';

  @override
  String get appVersionLabel => '应用版本';

  @override
  String get coreVersionLabel => '核心版本';

  @override
  String get checkUpdates => '检查更新';

  @override
  String get checkingUpdates => '正在检查…';

  @override
  String get upToDate => '已是最新版本。';

  @override
  String updateAvailable(String version) {
    return '新版本 $version 已发布。';
  }

  @override
  String updateRequired(String version) {
    return '请更新至 $version 版本。此更新为必要更新。';
  }

  @override
  String get download => '下载';

  @override
  String updateCheckFailed(String error) {
    return '无法检查更新：$error';
  }

  @override
  String get updateCheckNoNetwork => '无法连接到 BlueGate。请检查网络连接后重试。';

  @override
  String get updateNow => '更新';

  @override
  String updateDownloading(String version) {
    return '正在下载版本 $version…';
  }

  @override
  String updateReady(String version) {
    return '版本 $version 已可安装。';
  }

  @override
  String updateInstalling(String version) {
    return '正在安装版本 $version，应用将关闭并重新打开。';
  }

  @override
  String updateFailed(String version) {
    return '无法更新到版本 $version。';
  }

  @override
  String updateDone(String version) {
    return '已更新到版本 $version。';
  }

  @override
  String updateRolledBack(String version) {
    return '更新到版本 $version 未能完成，应用已恢复到之前的版本。';
  }

  @override
  String get tapToConnect => '点击连接';

  @override
  String get tapToDisconnect => '点击断开';

  @override
  String get startOnBoot => '开机启动';

  @override
  String get connectOnStartup => '开机自动连接';

  @override
  String get autostartShowsWindow => '显示应用窗口';

  @override
  String get proxyServiceActive => '代理服务运行中';

  @override
  String get navHome => '首页';

  @override
  String get groupApp => '应用';

  @override
  String get groupNetwork => '网络';

  @override
  String get stateOff => '已断开';

  @override
  String get tapToConnectPhone => '点击连接';

  @override
  String get tapToDisconnectPhone => '点击断开';

  @override
  String get tapToConnectTv => '按 OK 键连接';

  @override
  String get tapToDisconnectTv => '按 OK 键断开';

  @override
  String lanAddress(String address) {
    return '局域网 $address';
  }

  @override
  String get recommendedLocation => '推荐节点';

  @override
  String dataLeftOf(String limit) {
    return '共 $limit';
  }

  @override
  String get homeLocation => '节点';

  @override
  String get connectedTo => '已连接到';

  @override
  String get vpnNotAllowed => 'VPN 需要你的授权。请再次点击按钮并允许。';

  @override
  String get dataUsedTitle => '已用流量';

  @override
  String get monthlyData => '流量';

  @override
  String get bypassApps => '分应用代理';

  @override
  String get appClipboardImport => '从剪贴板导入';

  @override
  String get appClipboardExport => '导出到剪贴板';

  @override
  String get appClipboardUnavailable => '无法访问剪贴板。';

  @override
  String get appClipboardNoMatches => '剪贴板中的包名与任何已安装的应用都不匹配。';

  @override
  String get appClipboardMerge => '合并';

  @override
  String get appClipboardReplace => '替换';

  @override
  String appClipboardImportPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $count 个匹配的已安装应用。要将它们添加到当前选择，还是替换当前选择？',
    );
    return '$_temp0';
  }

  @override
  String appClipboardImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 个应用。',
    );
    return '$_temp0';
  }

  @override
  String appClipboardExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已复制 $count 个包名。',
    );
    return '$_temp0';
  }

  @override
  String get connectRetrying => '无法连接。请检查网络。';

  @override
  String get failUnreachable => '无法连接到 Mozilla 的服务器。请尝试其他网络。';

  @override
  String get failUpstreamProxy => '无法通过上游代理连接到 Mozilla。请检查代理是否正在运行。';

  @override
  String get failInsideVpn => '此网络已经通过 VPN。请将其关闭。';

  @override
  String get failRefused => 'Mozilla 服务器拒绝了连接。请几分钟后再试。';

  @override
  String get failLocationRefused => '这个国家不对你的账户开放。请选择其他国家。';

  @override
  String get useRecommendedLocation => '使用推荐节点';

  @override
  String exitMismatch(String exit, String chosen) {
    return '你选择了$chosen，但你的 IP 在$exit。';
  }

  @override
  String get failSignIn => '此账户的登录已过期。请在“账户”页重新登录。';

  @override
  String get failQuota => '本月流量已用完。请添加另一个账户。';

  @override
  String get failNotEntitled => 'Mozilla 不允许此账户使用 VPN。请添加另一个账户。';

  @override
  String get failRegion => 'Mozilla 不在你所在的国家提供服务。';

  @override
  String get failServer => 'Mozilla 服务暂时出现问题。应用会自动重试。';

  @override
  String get failNoAccount => '没有可用的账户。请打开“账户”页。';

  @override
  String get failTestSite => '已连接服务器，但网站打不开。请换一个国家试试。';

  @override
  String get failOther => '无法连接。请重试。';

  @override
  String get failNoInternet => '无网络连接。请检查 Wi-Fi 或移动数据。';

  @override
  String get waitingForNetwork => '正在等待网络连接…';

  @override
  String proxyStartFailed(String port) {
    return '代理无法在端口 $port 上启动。请选择其他端口。';
  }

  @override
  String get connectionSettings => '连接设置';

  @override
  String get appModeExclude => '绕行所选应用';

  @override
  String get appModeInclude => '仅代理所选应用';

  @override
  String get appModeExcludeHint => '所选应用直连，不走 VPN，例如拒绝境外 IP 的银行应用。';

  @override
  String get appModeIncludeHint => '仅所选应用走 VPN，其他应用直连。';

  @override
  String get modeAllApps => '所有应用';

  @override
  String get modeAllAppsHint => '所有应用都经过 VPN';

  @override
  String get modeSelectedApps => '选定的应用';

  @override
  String get modeSelectedAppsHint => '仅选定的应用';

  @override
  String selectedAppsCount(String count) {
    return '选定的应用  $count';
  }

  @override
  String get allTrafficThroughVpn => '手机的所有流量都经过 VPN。';

  @override
  String fromRegionList(String region) {
    return '推荐（$region列表）';
  }

  @override
  String get modeProxy => '代理';

  @override
  String get connectionMode => '连接模式';

  @override
  String get modeProxyHint => '仅对已设置代理的应用生效。';

  @override
  String get modeSystemProxyHint => 'Windows 和大多数应用都走代理。';

  @override
  String get modeSystemProxyHintOther => '浏览器和大多数应用都走代理。';

  @override
  String get suggestedApps => '推荐应用';

  @override
  String get showSystemApps => '显示系统应用';

  @override
  String suggestedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选中 $count 个推荐应用',
      zero: '推荐应用已全部选中',
    );
    return '$_temp0';
  }

  @override
  String get autoSection => '自动';

  @override
  String get locationsSection => '节点';

  @override
  String get dnsSummaryOk => '加密 DNS 工作正常';

  @override
  String dnsSummaryFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个域名解析失败',
    );
    return '$_temp0';
  }

  @override
  String dnsVia(String server) {
    return '经由 $server';
  }

  @override
  String dnsSummaryDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '当前网络的 DNS 对 $count 个域名返回了过滤地址，本应用不会采用这些结果。',
    );
    return '$_temp0';
  }

  @override
  String get dnsAnswer => '结果：';

  @override
  String get dnsNetworkAnswer => '网络 DNS：';

  @override
  String get dnsFiltered => '被过滤';

  @override
  String get rulesSyntaxTitle => '每行一条规则';

  @override
  String get ruleDomain => '该网站及其子域名';

  @override
  String get ruleFull => '仅匹配此域名';

  @override
  String get ruleKeyword => '包含此关键词的域名';

  @override
  String get ruleGeosite => 'Geo 文件中指定标签的网站';

  @override
  String get ruleGeoip => 'Geo 文件中指定国家的 IP';

  @override
  String get ruleIp => '单个 IP 或网段';

  @override
  String get modeVpn => 'VPN';

  @override
  String get modeProxyOnly => '仅代理';

  @override
  String get noNetwork => '无网络连接。请打开 Wi-Fi 或移动数据。';

  @override
  String get blockAds => '拦截广告';

  @override
  String systemProxyTakenBy(String address) {
    return '另一个程序将系统代理改为 $address，流量不再经过 VPN。';
  }

  @override
  String get systemProxyTakenOff => '另一个程序关闭了系统代理，流量不再经过 VPN。';

  @override
  String get setSystemProxyAgain => '重新设置';

  @override
  String get modeTun => 'TUN';

  @override
  String modeTunHint(String os) {
    return '$os 的所有流量都走 VPN。';
  }

  @override
  String get osWindows => 'Windows';

  @override
  String get osLinux => 'Linux';

  @override
  String get osMacos => 'macOS';

  @override
  String get tunInstallWaiting => '正在等待安装 TUN 服务的许可…';

  @override
  String get tunInstallCancelled => 'TUN 模式需要一次管理员权限。未获得权限，模式未更改。';

  @override
  String tunInstallFailed(String error) {
    return '无法安装 TUN 服务：$error';
  }

  @override
  String get tunStarting => '正在开启 TUN 模式…';

  @override
  String get tunFailed => 'TUN 模式未能开启，正在重试…';

  @override
  String get tunLost => 'TUN 模式意外停止，正在重试…';

  @override
  String get tunNotRunning => 'TUN 服务未在运行，正在重试…';

  @override
  String get tunMissing => 'TUN 服务未安装。';

  @override
  String get tunOutdated => 'TUN 服务比此应用旧。请重新安装以使用 TUN 模式。';

  @override
  String get tunAppOutdated => 'TUN 服务比此应用新。请更新应用以使用 TUN 模式。';

  @override
  String get tunBusy => '另一个 BlueGate VPN 副本正在使用 TUN 模式。';

  @override
  String get tunNoDriver => '系统的 TUN 驱动不可用。请重启电脑后重试。';

  @override
  String get tunInstall => '安装';

  @override
  String get tunInstallAgain => '重新安装';

  @override
  String get trayTunMode => 'TUN 模式（所有应用）';

  @override
  String get removeTunService => '移除 TUN 服务';

  @override
  String get removeTunServiceHint => '移除 TUN 模式使用的系统服务。再次选择 TUN 时会重新安装。';

  @override
  String get tunServiceRemoved => '已移除 TUN 服务。';

  @override
  String get tunInstallPrompt => 'BlueGate VPN 想要安装 TUN 模式的服务。';

  @override
  String get tunRemovePrompt => 'BlueGate VPN 想要移除 TUN 模式的服务。';

  @override
  String tunRemoveFailed(String error) {
    return '无法移除 TUN 服务：$error';
  }

  @override
  String get sectionTun => 'TUN 设置';

  @override
  String get tunPrograms => '绕过 VPN 的程序';

  @override
  String get tunProgramsHint => '它们直连，不经过 Mozilla。仅适用于不用 VPN 也能正常工作的程序。';

  @override
  String get tunProgramsEmpty => '还没有程序。';

  @override
  String get addProgram => '添加程序';

  @override
  String get programFiles => '程序';

  @override
  String get tunProgramAll => '全部流量';

  @override
  String get tunProgramAllHint => '整个程序直连。';

  @override
  String get tunProgramUdp => '仅 UDP';

  @override
  String get tunProgramUdpHint => '仅其 UDP 直连；其余流量走 VPN。';

  @override
  String get udpNoticeSetting => 'UDP 被拦截时提示';

  @override
  String udpNoticeBody(String program) {
    return '$program 的 UDP 流量无法经过 VPN。';
  }

  @override
  String get dontShowAgain => '不再显示';

  @override
  String get addRunningProgram => '从正在运行的程序中选择';

  @override
  String get addProgramFile => '选择文件…';

  @override
  String get addProgramName => '输入名称…';

  @override
  String get programNameHint =>
      '程序的文件名，例如 steam.exe；* 代表任意文字（steam* 即 Steam 的所有程序）。';

  @override
  String get runningProgramsEmpty => '没有其他正在运行的程序。';

  @override
  String get tabLog => '日志';

  @override
  String get tabConnections => '连接';

  @override
  String get connectionsEmpty => '暂无连接。';

  @override
  String connectionsOpen(int count) {
    return '$count 个打开';
  }

  @override
  String get connTime => '时间';

  @override
  String get connRoute => '规则';

  @override
  String get connDestination => '目标';

  @override
  String get connInbound => '入站';

  @override
  String get connProtocol => '协议';

  @override
  String get connColumns => '列';

  @override
  String get connTraffic => '流量';

  @override
  String get connDuration => '时长';

  @override
  String get connRouteVpn => '代理';

  @override
  String get connRouteDirect => '直连';

  @override
  String get connRouteBlocked => '已拦截';

  @override
  String get connRoutePort => '端口被拒';

  @override
  String get connRouteFailed => '失败';

  @override
  String get testRelay => '测试中继状态';

  @override
  String get relayTestTitle => '中继状态测试';

  @override
  String get relayTestHint => '仅检查中继，不向 Mozilla 发送请求或账户信息。';

  @override
  String get relayTestPassed => '中继已就绪';

  @override
  String get relayTestFailed => '无法确认中继状态';

  @override
  String get relayTestCopy => '复制报告';

  @override
  String get relayTestInterrupted => '测试在收到完整结果前结束。';

  @override
  String get warp => 'WARP';

  @override
  String get warpHint => '当您的网络屏蔽 Mozilla 时，连接将经由 Cloudflare 的 WARP。';

  @override
  String get warpUnavailable => '此版本不包含 WARP。';

  @override
  String get warpServer => 'WARP 服务器';

  @override
  String get warpSitesSee => '网站看到的';

  @override
  String get warpLog => 'WARP 日志';

  @override
  String get warpHelped => '已通过 WARP 连接';

  @override
  String get warpNetwork => '您的网络';

  @override
  String get warpTest => '测试 WARP';

  @override
  String get warpTesting => '正在测试…';

  @override
  String get warpTestFailed => '不可用';

  @override
  String get connRouteWarp => 'WARP';

  @override
  String get warpExit => 'WARP 自身的出口';

  @override
  String get warpLogCopy => '复制日志';

  @override
  String get warpLogClear => '清除日志';

  @override
  String get warpPath => '连接路径';

  @override
  String get warpOnlyWarnTitle => '仅使用 WARP？';

  @override
  String get warpOnlyWarn => '将不使用 Mozilla，所有连接都经过 WARP。确定吗？';

  @override
  String get warpOnlyConfirm => '开启';

  @override
  String get failWarp => 'WARP 正在寻找连接途径。请稍候。';

  @override
  String get upstreamProxyTest => '测试';

  @override
  String get upstreamProxyWorks => '代理可用';

  @override
  String get upstreamProxyNoAnswer => '通过此代理没有收到任何回应。请检查地址、端口和登录信息。';

  @override
  String get warpMode => 'WARP 模式';

  @override
  String get warpModeAuto => '自动';

  @override
  String get warpModeAutoHint => '先直接连接 Mozilla，不行再通过 WARP。';

  @override
  String get warpModeAlways => '始终通过 WARP';

  @override
  String get warpModeAlwaysHint => '与 Mozilla 的连接始终经过 WARP。';

  @override
  String get warpModeOnly => '仅 WARP';

  @override
  String get warpModeOnlyHint => '跳过 Mozilla，所有流量都经过 WARP。';

  @override
  String get warpModeOff => '关闭';

  @override
  String get warpModeOffHint => '不使用 WARP。';

  @override
  String get failWarpGaveUp => 'WARP 无法连接。请重试。';

  @override
  String get resetSettings => '重置设置';

  @override
  String get resetSettingsText => '确定要恢复为默认设置吗？';

  @override
  String get reset => '重置';

  @override
  String get resetSettingsDone => '设置已重置';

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
  String get psiphonRoute => '路线';

  @override
  String get psiphonRoutePsiphon => 'Psiphon';

  @override
  String get psiphonRouteWarpPsiphon => 'WARP -> Psiphon';

  @override
  String get psiphonRoutePsiphonWarp => 'Psiphon -> WARP';

  @override
  String get psiphonStartCountry => 'Psiphon 起始国家';

  @override
  String psiphonFinalWarpExit(String country) {
    return '最终 WARP 出口：$country';
  }

  @override
  String get psiphonWarpCountryAuto => 'WARP 国家：自动';

  @override
  String get psiphonReverseProtocolNote =>
      'Psiphon → WARP 需要 MASQUE 层协议；已切换到 MASQUE。';

  @override
  String get psiphonCountry => '国家';

  @override
  String get psiphonAutomaticHint => 'Psiphon 会为您选择出口国家。';

  @override
  String get psiphonCountryUnavailable => '目前不可用';

  @override
  String get psiphonExitBadge => '出口';

  @override
  String psiphonActualExit(String country) {
    return '实际出口：$country';
  }

  @override
  String get psiphonNoCountries => '尚无国家';

  @override
  String get psiphonNoCountriesHint => '连接一次后，可用国家会显示在这里。';

  @override
  String get psiphonProtocol => '协议';

  @override
  String get psiphonConnect => '连接';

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
  String get psiphonDisconnect => '断开连接';

  @override
  String get psiphonAdvanced => '高级设置';

  @override
  String get psiphonUdpNote =>
      '在 Psiphon 路线上只有 DNS 使用 UDP；其他 UDP（通话、游戏、QUIC）会被阻止，绝不直连。';

  @override
  String get psiphonErrorBusy => '另一个 Psiphon 操作已在运行。';

  @override
  String get psiphonErrorConnected => '请先断开连接再执行此操作。';

  @override
  String get psiphonErrorEngineMissing => '此版本不包含 Psiphon 引擎。';

  @override
  String get psiphonErrorConfig => 'Psiphon 配置不可用。';

  @override
  String get psiphonErrorProbe => '连接未能传输流量。请尝试其他国家或协议。';

  @override
  String get psiphonErrorStart => '连接引擎无法启动。';

  @override
  String get psiphonErrorGeneric => '出错了，请重试。';

  @override
  String get psiphonPencilCommon => '通用';

  @override
  String get psiphonPencilScan => '扫描模式';

  @override
  String get psiphonScanTurbo => '极速';

  @override
  String get psiphonValueBalanced => '均衡';

  @override
  String get psiphonScanThorough => '彻底';

  @override
  String get psiphonScanVerified => '已验证';

  @override
  String get psiphonScanIronclad => '铁壁';

  @override
  String get psiphonPencilObfuscation => '混淆';

  @override
  String get psiphonValueAuto => '自动';

  @override
  String get psiphonValueOff => '关闭';

  @override
  String get psiphonObfuscationLight => '轻度';

  @override
  String get psiphonObfuscationFirewall => '防火墙';

  @override
  String get psiphonObfuscationGfw => 'GFW';

  @override
  String get psiphonObfuscationAggressive => '激进';

  @override
  String get psiphonPencilIpVersion => 'IP 版本';

  @override
  String get psiphonIpBoth => 'IPv4 + IPv6';

  @override
  String get psiphonPencilDns => '隧道内 DNS';

  @override
  String get psiphonPencilDnsHint => '最多 4 个 IP 地址，用逗号分隔。留空：默认。';

  @override
  String get psiphonPencilExitCountry => 'WARP 出口国家';

  @override
  String get psiphonPencilExitHint => 'WARP 出口国家自动选择。';

  @override
  String get psiphonPencilQuickReconnect => '快速重连';

  @override
  String get psiphonPencilQuickReconnectHint => '断开后快速重新连接。';

  @override
  String get psiphonPencilReconnectDelay => '重连延迟（秒）';

  @override
  String get psiphonPencilZeroDefault => '0 或留空：默认。';

  @override
  String get psiphonPencilTransport => '传输';

  @override
  String get psiphonPencilEndpoint => '端点';

  @override
  String get psiphonPencilOuterEndpoint => '外层端点';

  @override
  String get psiphonPencilInnerEndpoint => '内层端点';

  @override
  String get psiphonPencilEndpointHint => 'IP:端口。留空：自动。';

  @override
  String get psiphonPencilSni => 'SNI';

  @override
  String get psiphonPencilSniHint => '预设或主机名，例如 example.com。';

  @override
  String get psiphonPencilFragment => 'TLS 分片';

  @override
  String get psiphonPencilFragmentSize => '分片大小（字节）';

  @override
  String get psiphonPencilFragmentDelay => '分片延迟（毫秒）';

  @override
  String get psiphonPencilEch => 'ECH';

  @override
  String get psiphonPencilOpener => 'Opener';

  @override
  String get psiphonPencilKeepalive => '保活（秒）';

  @override
  String get psiphonPencilNat64 => 'NAT64';

  @override
  String get psiphonPencilNat64Custom => '国家列表';

  @override
  String get psiphonPencilNat64Hint => '用逗号分隔的国家代码，例如 DE, NL。';

  @override
  String get psiphonPencilConnection => '连接';

  @override
  String get psiphonConnectionCdn => 'CDN';

  @override
  String get psiphonConnectionDirect => '直连';

  @override
  String get psiphonPencilCdnSets => 'CDN 集合';

  @override
  String get psiphonPencilCdnHint => '至少选择一个。';

  @override
  String get psiphonPencilReadyTimeout => '就绪超时（秒）';

  @override
  String get psiphonPencilReadyTimeoutHint => '10 到 600。默认：180。';

  @override
  String psiphonPencilResetProtocol(String protocol) {
    return '重置 $protocol';
  }

  @override
  String get psiphonPencilResetAll => '重置所有高级设置';

  @override
  String get psiphonPencilResetProtocolBody =>
      '此协议的高级设置将恢复默认。在您点按“保存”之前不会保存任何内容。';

  @override
  String get psiphonPencilResetAllBody =>
      '所有高级设置将恢复默认。路由、协议和国家保持不变。在您点按“保存”之前不会保存任何内容。';

  @override
  String get psiphonPencilSaved => '高级设置已保存。';

  @override
  String get psiphonPencilSavedLive => '已保存并应用。新设置已通过流量，因此保留。';

  @override
  String get psiphonPencilRolledBack => '您之前的设置仍在使用。';

  @override
  String get psiphonPencilErrorDns => '请输入最多 4 个有效的 DNS IP 地址。';

  @override
  String get psiphonPencilErrorReconnectDelay => '重连延迟必须为 0 到 120 秒。';

  @override
  String get psiphonPencilErrorEndpoint => '请以 IP:端口 形式输入端点，或留空。';

  @override
  String get psiphonPencilErrorEndpointsDiffer => '外层和内层端点必须不同。';

  @override
  String get psiphonPencilErrorSni => '请为 SNI 输入预设或有效主机名。';

  @override
  String get psiphonPencilErrorFragmentSize => '分片大小必须为 0 到 512。';

  @override
  String get psiphonPencilErrorFragmentDelay => '分片延迟必须为 0 到 1000 毫秒。';

  @override
  String get psiphonPencilErrorKeepalive => '保活必须为 0 到 120 秒。';

  @override
  String get psiphonPencilErrorNat64 => '请输入用逗号分隔的国家代码，例如 DE, NL。';

  @override
  String get psiphonPencilErrorCdnSets => '至少选择一个 CDN 集合。';

  @override
  String get psiphonPencilErrorReadyTimeout => '就绪超时必须为 10 到 600 秒。';

  @override
  String get psiphonErrorInvalidSettings => '某些设置无效。请检查后重试。';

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
  String get psiphonScanHint => '引擎会自行扫描最佳 endpoint 并自动保存，可能需要几分钟。';

  @override
  String get psiphonScanStart => 'Start scan';

  @override
  String get psiphonScanCancel => 'Cancel scan';

  @override
  String psiphonScanRunning(String elapsed) {
    return '正在扫描… $elapsed';
  }

  @override
  String psiphonScanFound(String elapsed) {
    return '已找到并保存 endpoint（$elapsed）。';
  }

  @override
  String psiphonScanNotFound(String elapsed) {
    return '未找到 endpoint（$elapsed），已保留之前的 endpoint。';
  }

  @override
  String get psiphonScanCancelled => '扫描已取消，已保留之前的 endpoint。';

  @override
  String get psiphonScanFailed => 'The scan could not finish.';

  @override
  String get psiphonActionsDisconnectedOnly =>
      'Disconnect before using these actions.';

  @override
  String get psiphonCatalogConfig => '配置';

  @override
  String get psiphonCatalogHint => '由您的服务提供。您的更改会按每个配置分别保存。';

  @override
  String get psiphonCatalogEdited => '已编辑';

  @override
  String get psiphonCatalogResetProtocolBody =>
      '此协议的设置将恢复为提供的配置。在您点按“保存”之前不会保存任何内容。';

  @override
  String get psiphonCatalogResetAllBody =>
      '所有设置都将恢复为提供的配置，包括路由、协议和国家/地区。在您点按“保存”之前不会保存任何内容。';

  @override
  String get psiphonSettings => 'Psiphon 设置';

  @override
  String psiphonConnectedTo(String country) {
    return '已连接到$country';
  }

  @override
  String get psiphonCountryWarpOnly => '仅 WARP 路线不使用。';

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

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get appTitle => 'BlueGate VPN';

  @override
  String get navOverview => '總覽';

  @override
  String get navAccounts => '帳號';

  @override
  String get navSettings => '設定';

  @override
  String get stateConnected => '已連線';

  @override
  String get stateConnecting => '正在連線…';

  @override
  String get stateDisconnecting => '正在中斷連線…';

  @override
  String get stateWaiting => '等待中';

  @override
  String get waitingForAccount => '請在「帳號」頁面新增 Firefox Account 以連線。';

  @override
  String get waitingForEnabledAccount => '所有帳號都已關閉。請在「帳號」頁面啟用一個。';

  @override
  String get stateError => '錯誤';

  @override
  String get stateUnknown => '未知';

  @override
  String get restartProxy => '重新啟動代理';

  @override
  String copied(String value) {
    return '已複製 $value';
  }

  @override
  String get activeAccount => '目前帳號';

  @override
  String get noActiveAccount => '沒有使用中的帳號';

  @override
  String get quotaNotRead => '尚未取得流量資訊';

  @override
  String get unlimited => '無限制';

  @override
  String usedOf(String used, String limit) {
    return '已用 $used / $limit';
  }

  @override
  String resets(String date) {
    return '$date 重新計算';
  }

  @override
  String switchAt(int percent) {
    return '達到 $percent% 時切換帳號';
  }

  @override
  String get publicIp => '公用 IP';

  @override
  String get testConnection => '測試連線';

  @override
  String get testing => '正在測試…';

  @override
  String get testFailed => '失敗';

  @override
  String milliseconds(int value) {
    return '$value 毫秒';
  }

  @override
  String get justNow => '剛剛';

  @override
  String minutesAgo(int n) {
    return '$n 分鐘前';
  }

  @override
  String hoursAgo(int n) {
    return '$n 小時前';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天前',
    );
    return '$_temp0';
  }

  @override
  String atTime(String time) {
    return '於 $time';
  }

  @override
  String durationDays(int d, int h) {
    return '$d 天 $h 小時';
  }

  @override
  String durationHours(int h, int m) {
    return '$h 小時 $m 分';
  }

  @override
  String durationMinutes(int m, int s) {
    return '$m 分 $s 秒';
  }

  @override
  String durationSeconds(int s) {
    return '$s 秒';
  }

  @override
  String accountsGuide(String size) {
    return '每個 Firefox 帳號每月有 $size 流量。你可以新增多個帳號：一個用完後，應用程式會自動切換到下一個。';
  }

  @override
  String get accountsGuideUnlimited => 'Firefox 帳號目前流量不限量。';

  @override
  String accountsOrderNote(int percent) {
    return '依此清單順序使用：每個帳戶用到 $percent%，最後一個用到流量用完。';
  }

  @override
  String get addAccount => '新增帳號';

  @override
  String lowQuotaNotice(String size) {
    return '此帳號的流量快用完了。再新增一個帳號，可再獲得 $size。';
  }

  @override
  String get noAccounts => '尚無帳號';

  @override
  String get noAccountsHint => '新增一個 Firefox Account 以連線。';

  @override
  String get delayTestFailed => '無法測量伺服器延遲。請檢查網路。';

  @override
  String get delayFromLastTest => '來自上次測試';

  @override
  String get createAccountTitle => '還沒有 Firefox Account？';

  @override
  String get createAccountHint => '可在 accounts.firefox.com 免費註冊，再回來點選「新增帳號」。';

  @override
  String get moveUp => '上移';

  @override
  String get moveDown => '下移';

  @override
  String get statusActive => '使用中';

  @override
  String get statusReady => '可用';

  @override
  String get statusNeedsSignIn => '需要登入';

  @override
  String get statusReserved => '已保留';

  @override
  String get statusUnavailable => '無法使用';

  @override
  String statusUnavailableUntil(String date) {
    return '$date 前無法使用';
  }

  @override
  String get statusDisabled => '已停用';

  @override
  String get statusEnabled => '已啟用';

  @override
  String get useNow => '立即使用';

  @override
  String get signInAgain => '重新登入';

  @override
  String reasonQuotaThreshold(int percent) {
    return '此帳號已用掉 $percent% 的流量，已切換到下一個帳號。';
  }

  @override
  String get reasonQuotaExhausted => '本月流量已用完；每月重設後會再次使用。';

  @override
  String get reasonSignInRequired => '請重新登入以使用此帳號。';

  @override
  String get reasonSignInConfirm => 'Mozilla 要求確認登入：請按「重新登入」（只需驗證碼）。';

  @override
  String reasonSignInFailed(String detail) {
    return '自動登入失敗（$detail）。請重新登入。';
  }

  @override
  String reasonSignInWait(String time) {
    return '上次自動登入後不久就失效了；下次嘗試時間為 $time。';
  }

  @override
  String reasonSignInRetry(String detail, String time) {
    return '自動登入未能完成（$detail）；將在 $time 重試。';
  }

  @override
  String get reasonNotEntitled => 'Mozilla 拒絕了此帳號；稍後會重試。';

  @override
  String get more => '更多';

  @override
  String get refreshQuota => '重新整理流量';

  @override
  String get remove => '移除';

  @override
  String get removeTitle => '要移除帳號嗎？';

  @override
  String removeBody(String name) {
    return '$name 及其儲存的登入資訊將從這台電腦上移除。之後可以重新新增。';
  }

  @override
  String get unlimitedQuota => '無限流量';

  @override
  String get signInTitle => '登入';

  @override
  String get signInIntro => '使用 Firefox Account 登入。';

  @override
  String get email => '電子郵件';

  @override
  String get emailInvalid => '請輸入帳號的電子郵件';

  @override
  String get password => '密碼';

  @override
  String get passwordEmpty => '請輸入密碼';

  @override
  String get show => '顯示';

  @override
  String get hide => '隱藏';

  @override
  String get signIn => '登入';

  @override
  String get continueLabel => '繼續';

  @override
  String get done => '完成';

  @override
  String get close => '關閉';

  @override
  String get noBrowserTitle => '此裝置沒有瀏覽器';

  @override
  String get noBrowserText => '請在手機或電腦上開啟此位址：';

  @override
  String get cancel => '取消';

  @override
  String get back => 'Back';

  @override
  String get tryAgain => '再試一次';

  @override
  String get signingIn => '正在登入…';

  @override
  String get accountReady => '帳號已就緒';

  @override
  String get accountReadyHint => '已排在帳號清單的最後。';

  @override
  String get captchaLabel => '圖片中的字元';

  @override
  String get codeLabel => '驗證碼';

  @override
  String get captchaBroken => '無法顯示 CAPTCHA 圖片。';

  @override
  String stepEmailCode(String email) {
    return 'Mozilla 已將驗證碼寄到 $email，請在此輸入。';
  }

  @override
  String get stepTotp => '請輸入驗證器應用程式中的驗證碼。';

  @override
  String stepUnblockCode(String email) {
    return 'Mozilla 認為這次登入異常，已將解除封鎖碼寄到 $email，請在此輸入。';
  }

  @override
  String get stepCaptcha => '請輸入圖片中的字元。';

  @override
  String stepEmailLink(String email) {
    return '請開啟 Mozilla 寄到 $email 的確認連結，之後會自動繼續。';
  }

  @override
  String get signInFailed => '未能新增帳號。';

  @override
  String get signInCancelled => '已取消登入。';

  @override
  String get signInNoAccount => '此電子郵件沒有 Firefox Account。';

  @override
  String get signInNoAccountHint =>
      '請檢查電子郵件地址，或用它在 Mozilla 網站免費建立 Firefox Account，從信箱確認後再在此新增。';

  @override
  String get createAccountButton => '建立 Firefox Account';

  @override
  String get signInWrongPassword => '密碼錯誤。';

  @override
  String get signInNoPassword =>
      '此帳號沒有密碼：它是透過 Google 或 Apple 登入建立的。請先設定密碼，再於此用該密碼登入。';

  @override
  String get setPasswordButton => '設定密碼';

  @override
  String get signInTooManyAttempts => '嘗試次數過多。請稍候再試。';

  @override
  String get signInUnblockRejected => '解除封鎖碼未被接受。請使用 Mozilla 最新郵件中的代碼。';

  @override
  String get signInWrongCode =>
      '驗證碼錯誤或已過期。請使用 Mozilla 最新郵件中的驗證碼；寄出新驗證碼後，舊的即失效。';

  @override
  String get signInWrongTotp => '驗證碼錯誤。請輸入驗證器應用程式目前顯示的驗證碼。';

  @override
  String get signInTooManyCodes => '錯誤的驗證碼過多。請重新開始登入。';

  @override
  String get signInTimedOut => '登入耗時過長。請重新開始。';

  @override
  String get signInNetwork => '無法連線到 Mozilla。請檢查網路後再試。';

  @override
  String get signInDns => 'DNS 沒有回應。請在設定中開啟系統 DNS，或重設設定。';

  @override
  String get coreConnecting => '正在連線到核心…';

  @override
  String get coreLost => '與核心的連線已中斷，正在重試…';

  @override
  String get cantReachCore => '無法連線到核心';

  @override
  String get startingCore => '正在啟動核心…';

  @override
  String get retry => '重試';

  @override
  String errNoCore(String path) {
    return '在應用程式旁找不到核心程式（$path）。';
  }

  @override
  String errCoreExited(String detail) {
    return '核心已停止：$detail';
  }

  @override
  String get errNotAnswering => '核心沒有回應。';

  @override
  String get errRefused => '核心拒絕連線，可能屬於另一個正在執行的副本。';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsNoMatch => '沒有符合的結果';

  @override
  String get sectionGeneral => '一般';

  @override
  String get language => '語言';

  @override
  String get languageSystem => '系統預設';

  @override
  String get theme => '主題';

  @override
  String get themeSystem => '跟隨系統';

  @override
  String get themeLight => '淺色';

  @override
  String get themeDark => '深色';

  @override
  String get closeBehavior => '關閉視窗時';

  @override
  String get closeAsk => '每次詢問';

  @override
  String get closeTray => '最小化到系統匣';

  @override
  String get closeQuit => '結束應用程式';

  @override
  String get sectionConnection => '連線';

  @override
  String get localProxy => '本機代理';

  @override
  String get systemProxy => '系統代理';

  @override
  String get sectionRouting => '分流';

  @override
  String get routingDirect => '本地網站直接連線';

  @override
  String get routingDirectHint => '所選國家的網站和 IP 不經過 VPN，開啟更快，也更省流量。';

  @override
  String get region => '國家';

  @override
  String get regionIr => '伊朗';

  @override
  String get regionCn => '中國';

  @override
  String get regionRu => '俄羅斯';

  @override
  String get regionAf => '阿富汗';

  @override
  String get regionTr => '土耳其';

  @override
  String get regionId => '印尼';

  @override
  String get regionBr => '巴西';

  @override
  String get regionNone => '無';

  @override
  String get saved => '已儲存';

  @override
  String get dataFolder => '資料儲存位置';

  @override
  String get openFolder => '開啟資料夾';

  @override
  String get unofficialNote => '非官方用戶端，與 Mozilla 無關。';

  @override
  String get closeTitle => '要關閉視窗嗎？';

  @override
  String get closeBody => '最小化到系統匣時，VPN 會保持連線；結束則會中斷連線。';

  @override
  String get rememberChoice => '記住我的選擇';

  @override
  String get minimizeToTray => '最小化到系統匣';

  @override
  String get quit => '結束';

  @override
  String get trayOpen => '開啟';

  @override
  String get trayQuit => '結束';

  @override
  String get trayProxyOnly => '僅代理服務';

  @override
  String get traySetSystemProxy => '設定系統代理';

  @override
  String errPortInUse(String port) {
    return '連接埠 $port 已被其他程式使用，應用程式無法連線到核心。';
  }

  @override
  String proxyPortInUse(String port) {
    return '連接埠 $port 已被其他程式使用，代理無法啟動。';
  }

  @override
  String get changePort => '變更連接埠';

  @override
  String get portDialogTitle => '選擇連接埠';

  @override
  String portDialogBody(String port) {
    return '連接埠 $port 已被佔用。下方已建議一個可用的連接埠，您也可以輸入其他連接埠。';
  }

  @override
  String get portChangeBody => '應用程式會連線到此連接埠。請選擇 1024 到 65535 之間的連接埠。';

  @override
  String get portLabel => '連接埠';

  @override
  String get portInvalid => '請輸入 1024 到 65535 之間的連接埠';

  @override
  String get portBusy => '這個連接埠也在使用中';

  @override
  String get portInUse => '其他程式正在使用此連接埠';

  @override
  String get save => '儲存';

  @override
  String get proxyPort => '代理連接埠';

  @override
  String get appPort => '應用程式連接埠';

  @override
  String get welcomeTitle => '歡迎';

  @override
  String get welcomeBody => '請選擇語言和國家。您所在國家的網站會直接開啟，不經過 VPN，速度更快，也更省流量。';

  @override
  String get start => '開始';

  @override
  String routingSuggestTitle(String country) {
    return '$country網站直接連線？';
  }

  @override
  String routingSuggestBody(String country) {
    return '$country的網站和 IP 將直接開啟，不經過 VPN。您可以在「分流」中變更。';
  }

  @override
  String get yes => '是';

  @override
  String get notNow => '暫時不要';

  @override
  String get navServers => '伺服器';

  @override
  String get navLogs => '記錄';

  @override
  String get realDelay => '真實延遲';

  @override
  String noticePort(String port) {
    return 'Mozilla 的代理不會連線到連接埠 $port。只有 80、443、8080 和 8443 連接埠會經過 VPN。';
  }

  @override
  String get noticeCommand => 'VPN 不支援此類連線。';

  @override
  String noticeTimes(int count, String time) {
    return '$count 次，最近一次 $time';
  }

  @override
  String get dismiss => '知道了';

  @override
  String get modeRecommended => '推薦';

  @override
  String get modeFastest => '最快';

  @override
  String get modeRecommendedHint => '由 Mozilla 為您選擇位置。';

  @override
  String get modeFastestHint => '每次連線時自動選擇延遲最低的位置。';

  @override
  String get testDelay => '測試真實延遲';

  @override
  String get testingDelay => '正在測試…可能需要一分鐘';

  @override
  String get search => '搜尋';

  @override
  String get noAnswer => '無回應';

  @override
  String get noLocationAnswered =>
      '此網路封鎖了伺服器。請在主頁點擊連線按鈕，應用程式會自行找到繞過封鎖的路徑。然後再測試一次。';

  @override
  String get dataUsage => '流量統計';

  @override
  String get usageToday => '今天';

  @override
  String get usageYesterday => '昨天';

  @override
  String get usageNone => '尚無使用紀錄。';

  @override
  String get usageDown => '下載';

  @override
  String get usageUp => '上傳';

  @override
  String get usageVpn => 'VPN 流量';

  @override
  String get usageDirect => '直連流量';

  @override
  String get usageReset => '重設流量統計';

  @override
  String get usageResetTitle => '重設流量統計';

  @override
  String get usageResetBody => '所有日期的流量統計都將被刪除，且無法復原。';

  @override
  String get usageResetConfirm => '重設';

  @override
  String get usageTotal => '合計';

  @override
  String get usageAll => '全部';

  @override
  String get usageWeek => '最近 7 天';

  @override
  String get usageMonth => '最近 30 天';

  @override
  String usagePage(int page, int pages) {
    return '第 $page 頁，共 $pages 頁';
  }

  @override
  String get usageNewer => '較新的日期';

  @override
  String get usageOlder => '較早的日期';

  @override
  String delayProgress(int done, int total) {
    return '已測試 $done/$total';
  }

  @override
  String get stopDelayTest => '停止';

  @override
  String testedAgo(String ago) {
    return '測試於 $ago';
  }

  @override
  String delaySummary(int answered, int total) {
    return '$total 個中有 $answered 個回應';
  }

  @override
  String get noServers => '尚無伺服器。核心連上 Mozilla 後就會顯示。';

  @override
  String get levelAll => '全部';

  @override
  String get filter => '篩選';

  @override
  String get follow => '自動捲動';

  @override
  String get clear => '清除';

  @override
  String get copyAll => '複製';

  @override
  String get logsCopied => '記錄已複製';

  @override
  String get noLogs => '尚無記錄。';

  @override
  String get sectionAccounts => '自動切換帳號';

  @override
  String get switchThreshold => '切換帳號門檻';

  @override
  String get switchThresholdHint => '流量用到此比例時，自動換下一個帳號。';

  @override
  String get signInMethod => '登入方式';

  @override
  String get signInMethodBrowser => '透過瀏覽器登入';

  @override
  String get signInMethodApi => '直接登入';

  @override
  String get browserSignInBroken => '無法開啟登入頁面。';

  @override
  String get browserSignInBlocked => 'Mozilla 未能完成新增帳號的最後一步（HTTP 406）。';

  @override
  String get browserSignInFallback => '使用電子郵件和密碼登入';

  @override
  String get backupExport => '儲存備份';

  @override
  String get backupImport => '匯入備份';

  @override
  String backupSaved(String name) {
    return '已儲存：$name';
  }

  @override
  String get backupImportTitle => '新增這些帳號？';

  @override
  String get backupAccountExists => '已新增；將使用檔案中的登入資訊';

  @override
  String get backupImportAction => '新增';

  @override
  String backupImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已新增 $count 個帳號',
    );
    return '$_temp0';
  }

  @override
  String get sectionDns => 'DNS';

  @override
  String get dnsPreset => 'DNS 伺服器';

  @override
  String get dnsSystem => '系統';

  @override
  String get dnsAuto => '自動（Cloudflare、Google、Quad9）';

  @override
  String get dnsCustom => '自訂';

  @override
  String get dnsCustomHint => '每行一個：https://…/dns-query、tls://… 或 IP 位址。';

  @override
  String get dnsFallback => '失敗時改用系統 DNS';

  @override
  String get testDns => '測試 DNS';

  @override
  String get transport => '通訊協定';

  @override
  String get transportH3 => 'HTTP/3 (QUIC)';

  @override
  String get ipVersion => 'IP 版本';

  @override
  String get ipVersionAuto => '自動（先 IPv4，再 IPv6）';

  @override
  String get ipVersionDual => '同時使用兩者（雙堆疊）';

  @override
  String get ipVersionV6First => '先 IPv6，再 IPv4';

  @override
  String get ipVersionV4 => '僅 IPv4';

  @override
  String get ipVersionV6 => '僅 IPv6';

  @override
  String get tunMtu => 'MTU';

  @override
  String get tunMtuHint => 'VPN 介面的封包大小，1280 到 9000。留空：自動。';

  @override
  String get tunMtuInvalid => '1280 到 9000 之間的數字，或留空';

  @override
  String get transportH2 => 'HTTP/2 (TCP)';

  @override
  String get transportH1 => 'HTTP/1.1 (TLS)';

  @override
  String get directRules => '直接連線';

  @override
  String get directRulesHint =>
      '此清單中的網站和位址不經過 VPN，直接透過你自己的網路開啟。所選國家的規則已在此處：可以新增、修改或刪除。選擇其他國家會換成該國的規則。';

  @override
  String get restoreRegionRules => '還原該地區的規則';

  @override
  String get blockRules => '封鎖';

  @override
  String get blockRulesHint => '此清單中的網站和位址完全無法開啟，無論直連或透過 VPN：適用於廣告或你永遠不想連上的網站。';

  @override
  String get rulesTitle => '規則';

  @override
  String get ruleSyntaxTitle => '如何撰寫規則';

  @override
  String get resolveDomains => 'IP 規則也套用於網域';

  @override
  String get routingLists => 'Geo 檔案';

  @override
  String get listSource => '清單來源';

  @override
  String get listSourceCustom => '手動設定';

  @override
  String listsUpdatedAgo(String ago) {
    return '更新於 $ago';
  }

  @override
  String get updateLists => '更新 Geo 檔案';

  @override
  String get listsUpdated => 'Geo 檔案已更新。';

  @override
  String get testDestination => '測試路由';

  @override
  String get destinationHint => '網域、IP 或網址';

  @override
  String get check => '檢查';

  @override
  String get routeDirect => '直接連線';

  @override
  String get routeProxy => '經過 VPN';

  @override
  String get routeBlock => '已封鎖';

  @override
  String ruleMatched(String rule) {
    return '規則：$rule';
  }

  @override
  String get portRefusedNote => 'Mozilla 的代理不會連線到此連接埠。';

  @override
  String get sectionAdvanced => '進階';

  @override
  String get tlsFragment => 'TLS 分片';

  @override
  String get tlsFragmentAuto => '自動';

  @override
  String get tlsFragmentAutoHint => '如果一般連線失敗，就嘗試其他方法。';

  @override
  String get tlsFragmentOff => '關閉';

  @override
  String get tlsFragmentFirstByte => '首位元組';

  @override
  String get tlsFragmentSni => '伺服器名稱 (SNI)';

  @override
  String get tlsFragmentFirstByteHint => '在首位元組處拆分 TLS 標頭 (0x16)';

  @override
  String get tlsFragmentSniHint => '將伺服器名稱 (SNI) 拆分到多個 TCP 封包';

  @override
  String get tlsFragmentRecord => 'TLS 記錄';

  @override
  String get tlsFragmentRecordHint => '將伺服器名稱 (SNI) 拆分到兩筆 TLS 記錄';

  @override
  String get tlsFragmentOffHint => '一般 TLS 連線';

  @override
  String get sectionBypass => 'Mozilla settings';

  @override
  String get sharedRelay => '共用中繼';

  @override
  String get sharedRelayHint => '如果 Mozilla 封鎖了你所在的地區，則使用應用程式的共用中繼。已啟用的個人中繼優先。';

  @override
  String get personalRelay => '個人中繼';

  @override
  String get apiRelay => '中繼伺服器';

  @override
  String get apiRelayUse => '使用中繼伺服器';

  @override
  String get apiRelayHint =>
      '你自己的 Cloudflare Worker，或你自己主機上的 relay.php。\n僅在 Mozilla 無法直接回應時使用：登入、帳戶和伺服器清單經過它，VPN 流量不經過。';

  @override
  String get upstreamProxy => '上游代理';

  @override
  String get upstreamProxyOn => '上游代理已開啟';

  @override
  String get upstreamProxyAddress => '代理位址';

  @override
  String get upstreamProxyPort => '連接埠';

  @override
  String get upstreamProxyHint =>
      '與 Mozilla 的連線會經過此代理，適用於封鎖或限速 Mozilla 的網路。\n如果代理在本裝置上執行，請將其排除在 VPN 之外。';

  @override
  String get upstreamProxyInvalid => '請輸入代理位址，例如 127.0.0.1。';

  @override
  String get upstreamProxyInvalidPort => '請輸入 1 到 65535 之間的連接埠。';

  @override
  String get upstreamProxyOwn => '這是本應用程式自己的代理。請輸入其他代理。';

  @override
  String get apiRelayInvalid => '必須是 https:// 位址。';

  @override
  String get listenAddress => '允許連線的裝置';

  @override
  String get listenLocal => '127.0.0.1 · 僅本裝置';

  @override
  String get listenAll => '0.0.0.0 · 所有網路（LAN）';

  @override
  String get proxyUsername => '代理使用者名稱';

  @override
  String get proxyPassword => '代理密碼';

  @override
  String get proxyLoginHint => '應用程式需使用這組帳密連線到代理。兩者都留空則不需驗證。';

  @override
  String get loginBothOrNone => '請同時填寫兩項，或都留空。';

  @override
  String get proxyLogin => '代理驗證';

  @override
  String get idleSleep => '閒置多久後休眠';

  @override
  String get sleepNever => '從不';

  @override
  String sleepMinutes(int count) {
    return '$count 分鐘';
  }

  @override
  String get sleepHour => '1 小時';

  @override
  String get showPublicIp => '顯示公用 IP';

  @override
  String get speedInNotification => '在通知中顯示速度';

  @override
  String get showAppModeSwitch => '快速切換 VPN 模式';

  @override
  String get liveTraffic => '即時速度';

  @override
  String get totalTraffic => '總流量';

  @override
  String get verboseLogs => '詳細記錄';

  @override
  String get webDashboard => '網頁控制台';

  @override
  String get webDashboardOpen => '開啟';

  @override
  String get webDashboardHint => '進階設定和更多工具';

  @override
  String numberInvalid(int min, int max) {
    return '請輸入 $min 到 $max 之間的數字';
  }

  @override
  String get notifySwitchedTitle => '已切換帳號';

  @override
  String notifySwitchedBody(String name) {
    return '現在使用 $name。';
  }

  @override
  String get notifySignInTitle => '需要登入';

  @override
  String get notifySignInBody => '有帳號需要在「帳號」頁面重新登入。';

  @override
  String get navAbout => '關於';

  @override
  String get appVersionLabel => '應用程式版本';

  @override
  String get coreVersionLabel => '核心版本';

  @override
  String get checkUpdates => '檢查更新';

  @override
  String get checkingUpdates => '正在檢查…';

  @override
  String get upToDate => '已是最新版本。';

  @override
  String updateAvailable(String version) {
    return '已有新版本 $version。';
  }

  @override
  String updateRequired(String version) {
    return '請更新至 $version 版本。此更新為必要更新。';
  }

  @override
  String get download => '下載';

  @override
  String updateCheckFailed(String error) {
    return '無法檢查更新：$error';
  }

  @override
  String get updateCheckNoNetwork => '無法連線到 BlueGate。請檢查網路連線後再試一次。';

  @override
  String get updateNow => '更新';

  @override
  String updateDownloading(String version) {
    return '正在下載版本 $version…';
  }

  @override
  String updateReady(String version) {
    return '版本 $version 已可安裝。';
  }

  @override
  String updateInstalling(String version) {
    return '正在安裝版本 $version，應用程式將關閉並重新開啟。';
  }

  @override
  String updateFailed(String version) {
    return '無法更新至版本 $version。';
  }

  @override
  String updateDone(String version) {
    return '已更新至版本 $version。';
  }

  @override
  String updateRolledBack(String version) {
    return '更新至版本 $version 未能完成，應用程式已恢復為先前的版本。';
  }

  @override
  String get tapToConnect => '按一下以連線';

  @override
  String get tapToDisconnect => '按一下以中斷連線';

  @override
  String get startOnBoot => '開機啟動';

  @override
  String get connectOnStartup => '開機自動連線';

  @override
  String get autostartShowsWindow => '顯示應用程式視窗';

  @override
  String get proxyServiceActive => '代理服務執行中';

  @override
  String get navHome => '首頁';

  @override
  String get groupApp => '應用程式';

  @override
  String get groupNetwork => '網路';

  @override
  String get stateOff => '未連線';

  @override
  String get tapToConnectPhone => '輕觸以連線';

  @override
  String get tapToDisconnectPhone => '輕觸以中斷連線';

  @override
  String get tapToConnectTv => '按 OK 鍵連線';

  @override
  String get tapToDisconnectTv => '按 OK 鍵中斷連線';

  @override
  String lanAddress(String address) {
    return 'LAN $address';
  }

  @override
  String get recommendedLocation => '推薦位置';

  @override
  String dataLeftOf(String limit) {
    return '共 $limit';
  }

  @override
  String get homeLocation => '位置';

  @override
  String get connectedTo => '已連線到';

  @override
  String get vpnNotAllowed => 'VPN 需要您的許可。請再次輕觸按鈕並允許。';

  @override
  String get dataUsedTitle => '已用流量';

  @override
  String get monthlyData => '流量';

  @override
  String get bypassApps => '個別應用程式代理';

  @override
  String get appClipboardImport => '從剪貼簿匯入';

  @override
  String get appClipboardExport => '匯出至剪貼簿';

  @override
  String get appClipboardUnavailable => '無法存取剪貼簿。';

  @override
  String get appClipboardNoMatches => '剪貼簿中的套件名稱與任何已安裝的應用程式都不相符。';

  @override
  String get appClipboardMerge => '合併';

  @override
  String get appClipboardReplace => '取代';

  @override
  String appClipboardImportPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $count 個相符的已安裝應用程式。要加入目前的選取清單，還是取代清單？',
    );
    return '$_temp0';
  }

  @override
  String appClipboardImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已匯入 $count 個應用程式。',
    );
    return '$_temp0';
  }

  @override
  String appClipboardExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已複製 $count 個套件名稱。',
    );
    return '$_temp0';
  }

  @override
  String get connectRetrying => '無法連線。請檢查網路。';

  @override
  String get failUnreachable => '無法連線到 Mozilla 的伺服器。請嘗試其他網路。';

  @override
  String get failUpstreamProxy => '無法透過上游代理連線到 Mozilla。請檢查代理是否正在執行。';

  @override
  String get failInsideVpn => '此網路已經通過 VPN。請將其關閉。';

  @override
  String get failRefused => 'Mozilla 伺服器拒絕了連線。請幾分鐘後再試。';

  @override
  String get failLocationRefused => '這個國家未對您的帳號開放。請選擇其他國家。';

  @override
  String get useRecommendedLocation => '使用推薦位置';

  @override
  String exitMismatch(String exit, String chosen) {
    return '您選擇了$chosen，但您的 IP 位於$exit。';
  }

  @override
  String get failSignIn => '此帳號的登入已過期。請在「帳號」頁面重新登入。';

  @override
  String get failQuota => '本月流量已用完。請新增另一個帳號。';

  @override
  String get failNotEntitled => 'Mozilla 不允許此帳號使用 VPN。請新增另一個帳號。';

  @override
  String get failRegion => 'Mozilla 不在您所在的國家提供服務。';

  @override
  String get failServer => 'Mozilla 服務暫時發生問題。應用程式會自動重試。';

  @override
  String get failNoAccount => '沒有可用的帳號。請開啟「帳號」頁面。';

  @override
  String get failTestSite => '已連線伺服器，但網站打不開。請換個國家試試。';

  @override
  String get failOther => '無法連線。請再試一次。';

  @override
  String get failNoInternet => '無網路連線。請檢查 Wi-Fi 或行動數據。';

  @override
  String get waitingForNetwork => '正在等待網路連線…';

  @override
  String proxyStartFailed(String port) {
    return '代理無法在連接埠 $port 上啟動。請選擇其他連接埠。';
  }

  @override
  String get connectionSettings => '連線設定';

  @override
  String get appModeExclude => '排除所選應用程式';

  @override
  String get appModeInclude => '僅代理所選應用程式';

  @override
  String get appModeExcludeHint => '所選應用程式直接連線，不經過 VPN：例如會拒絕境外 IP 的銀行應用程式。';

  @override
  String get appModeIncludeHint => '只有所選應用程式經過 VPN；其他應用程式直接連線。';

  @override
  String get modeAllApps => '所有應用程式';

  @override
  String get modeAllAppsHint => '所有應用程式都經過 VPN';

  @override
  String get modeSelectedApps => '選取的應用程式';

  @override
  String get modeSelectedAppsHint => '僅選取的應用程式';

  @override
  String selectedAppsCount(String count) {
    return '選取的應用程式  $count';
  }

  @override
  String get allTrafficThroughVpn => '手機的所有流量都經過 VPN。';

  @override
  String fromRegionList(String region) {
    return '推薦：列於$region清單中';
  }

  @override
  String get modeProxy => '代理';

  @override
  String get connectionMode => '連線模式';

  @override
  String get modeProxyHint => '只有已設定使用代理的應用程式會經過代理。';

  @override
  String get modeSystemProxyHint => 'Windows 和大多數應用程式都會經過代理。';

  @override
  String get modeSystemProxyHintOther => '瀏覽器和大多數應用程式都會經過代理。';

  @override
  String get suggestedApps => '推薦的應用程式';

  @override
  String get showSystemApps => '顯示系統應用程式';

  @override
  String suggestedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已選取 $count 個推薦的應用程式',
      one: '已選取 1 個推薦的應用程式',
      zero: '推薦的應用程式都已選取',
    );
    return '$_temp0';
  }

  @override
  String get autoSection => '自動';

  @override
  String get locationsSection => '位置';

  @override
  String get dnsSummaryOk => '加密 DNS 運作正常';

  @override
  String dnsSummaryFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個網域無法解析',
      one: '1 個網域無法解析',
    );
    return '$_temp0';
  }

  @override
  String dnsVia(String server) {
    return '透過 $server';
  }

  @override
  String dnsSummaryDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '您網路的 DNS 對 $count 個網域回傳了過濾用的位址，本應用程式不會用它解析這些網域。',
      one: '您網路的 DNS 對 1 個網域回傳了過濾用的位址，本應用程式不會用它解析這些網域。',
    );
    return '$_temp0';
  }

  @override
  String get dnsAnswer => '結果：';

  @override
  String get dnsNetworkAnswer => '網路 DNS：';

  @override
  String get dnsFiltered => '已過濾';

  @override
  String get rulesSyntaxTitle => '每行一條規則';

  @override
  String get ruleDomain => '該網站及其子網域';

  @override
  String get ruleFull => '完全符合此網域';

  @override
  String get ruleKeyword => '包含此關鍵字的網域';

  @override
  String get ruleGeosite => 'Geo 檔案中某個標籤的網站';

  @override
  String get ruleGeoip => 'Geo 檔案中某個國家的位址';

  @override
  String get ruleIp => '單一 IP 或網段';

  @override
  String get modeVpn => 'VPN';

  @override
  String get modeProxyOnly => '僅代理';

  @override
  String get noNetwork => '沒有網路連線。請開啟 Wi-Fi 或行動數據。';

  @override
  String get blockAds => '封鎖廣告';

  @override
  String systemProxyTakenBy(String address) {
    return '另一個程式將系統代理改為 $address，流量不再經過 VPN。';
  }

  @override
  String get systemProxyTakenOff => '另一個程式關閉了系統代理，流量不再經過 VPN。';

  @override
  String get setSystemProxyAgain => '重新設定';

  @override
  String get modeTun => 'TUN';

  @override
  String modeTunHint(String os) {
    return '$os 的所有流量都會經過 VPN。';
  }

  @override
  String get osWindows => 'Windows';

  @override
  String get osLinux => 'Linux';

  @override
  String get osMacos => 'macOS';

  @override
  String get tunInstallWaiting => '正在等待安裝 TUN 服務的許可…';

  @override
  String get tunInstallCancelled => 'TUN 模式需要一次系統管理員權限。未取得權限，模式未變更。';

  @override
  String tunInstallFailed(String error) {
    return '無法安裝 TUN 服務：$error';
  }

  @override
  String get tunStarting => '正在開啟 TUN 模式…';

  @override
  String get tunFailed => 'TUN 模式未能開啟，正在重試…';

  @override
  String get tunLost => 'TUN 模式意外停止，正在重試…';

  @override
  String get tunNotRunning => 'TUN 服務未在執行，正在重試…';

  @override
  String get tunMissing => 'TUN 服務未安裝。';

  @override
  String get tunOutdated => 'TUN 服務比此應用程式舊。請重新安裝以使用 TUN 模式。';

  @override
  String get tunAppOutdated => 'TUN 服務比此應用程式新。請更新應用程式以使用 TUN 模式。';

  @override
  String get tunBusy => '另一個 BlueGate VPN 副本正在使用 TUN 模式。';

  @override
  String get tunNoDriver => '系統的 TUN 驅動程式無法使用。請重新啟動電腦後再試一次。';

  @override
  String get tunInstall => '安裝';

  @override
  String get tunInstallAgain => '重新安裝';

  @override
  String get trayTunMode => 'TUN 模式（所有應用程式）';

  @override
  String get removeTunService => '移除 TUN 服務';

  @override
  String get removeTunServiceHint => '移除 TUN 模式使用的系統服務。再次選擇 TUN 時會重新安裝。';

  @override
  String get tunServiceRemoved => '已移除 TUN 服務。';

  @override
  String get tunInstallPrompt => 'BlueGate VPN 想要安裝 TUN 模式的服務。';

  @override
  String get tunRemovePrompt => 'BlueGate VPN 想要移除 TUN 模式的服務。';

  @override
  String tunRemoveFailed(String error) {
    return '無法移除 TUN 服務：$error';
  }

  @override
  String get sectionTun => 'TUN 設定';

  @override
  String get tunPrograms => '繞過 VPN 的程式';

  @override
  String get tunProgramsHint => '它們直接連線，不經過 Mozilla。僅適用於不用 VPN 也能正常運作的程式。';

  @override
  String get tunProgramsEmpty => '還沒有程式。';

  @override
  String get addProgram => '新增程式';

  @override
  String get programFiles => '程式';

  @override
  String get tunProgramAll => '全部流量';

  @override
  String get tunProgramAllHint => '整個程式直接連線。';

  @override
  String get tunProgramUdp => '僅 UDP';

  @override
  String get tunProgramUdpHint => '僅其 UDP 直接連線；其餘流量經過 VPN。';

  @override
  String get udpNoticeSetting => 'UDP 被封鎖時提示';

  @override
  String udpNoticeBody(String program) {
    return '$program 的 UDP 流量無法經過 VPN。';
  }

  @override
  String get dontShowAgain => '不再顯示';

  @override
  String get addRunningProgram => '從正在執行的程式中選擇';

  @override
  String get addProgramFile => '選擇檔案…';

  @override
  String get addProgramName => '輸入名稱…';

  @override
  String get programNameHint =>
      '程式的檔案名稱，例如 steam.exe；* 代表任意文字（steam* 即 Steam 的所有程式）。';

  @override
  String get runningProgramsEmpty => '沒有其他正在執行的程式。';

  @override
  String get tabLog => '記錄';

  @override
  String get tabConnections => '連線';

  @override
  String get connectionsEmpty => '尚無連線。';

  @override
  String connectionsOpen(int count) {
    return '$count 個開啟';
  }

  @override
  String get connTime => '時間';

  @override
  String get connRoute => '規則';

  @override
  String get connDestination => '目標';

  @override
  String get connInbound => '入站';

  @override
  String get connProtocol => '協定';

  @override
  String get connColumns => '欄';

  @override
  String get connTraffic => '流量';

  @override
  String get connDuration => '時長';

  @override
  String get connRouteVpn => '代理';

  @override
  String get connRouteDirect => '直連';

  @override
  String get connRouteBlocked => '已封鎖';

  @override
  String get connRoutePort => '連接埠被拒';

  @override
  String get connRouteFailed => '失敗';

  @override
  String get testRelay => '測試中繼狀態';

  @override
  String get relayTestTitle => '中繼狀態測試';

  @override
  String get relayTestHint => '僅檢查中繼，不向 Mozilla 傳送請求或帳戶資訊。';

  @override
  String get relayTestPassed => '中繼已就緒';

  @override
  String get relayTestFailed => '無法確認中繼狀態';

  @override
  String get relayTestCopy => '複製報告';

  @override
  String get relayTestInterrupted => '測試在收到完整結果前結束。';

  @override
  String get warp => 'WARP';

  @override
  String get warpHint => '當您的網路封鎖 Mozilla 時，連線將經由 Cloudflare 的 WARP。';

  @override
  String get warpUnavailable => '此版本不包含 WARP。';

  @override
  String get warpServer => 'WARP 伺服器';

  @override
  String get warpSitesSee => '網站看到的';

  @override
  String get warpLog => 'WARP 記錄';

  @override
  String get warpHelped => '已透過 WARP 連線';

  @override
  String get warpNetwork => '您的網路';

  @override
  String get warpTest => '測試 WARP';

  @override
  String get warpTesting => '正在測試…';

  @override
  String get warpTestFailed => '不可用';

  @override
  String get connRouteWarp => 'WARP';

  @override
  String get warpExit => 'WARP 自身的出口';

  @override
  String get warpLogCopy => '複製記錄';

  @override
  String get warpLogClear => '清除記錄';

  @override
  String get warpPath => '連線路徑';

  @override
  String get warpOnlyWarnTitle => '僅使用 WARP？';

  @override
  String get warpOnlyWarn => '將不使用 Mozilla，所有連線都經過 WARP。確定嗎？';

  @override
  String get warpOnlyConfirm => '開啟';

  @override
  String get failWarp => 'WARP 正在尋找連線途徑。請稍候。';

  @override
  String get upstreamProxyTest => '測試';

  @override
  String get upstreamProxyWorks => '代理可用';

  @override
  String get upstreamProxyNoAnswer => '透過此代理沒有收到任何回應。請檢查位址、連接埠和登入資訊。';

  @override
  String get warpMode => 'WARP 模式';

  @override
  String get warpModeAuto => '自動';

  @override
  String get warpModeAutoHint => '先直接連線 Mozilla，不行再透過 WARP。';

  @override
  String get warpModeAlways => '始終透過 WARP';

  @override
  String get warpModeAlwaysHint => '與 Mozilla 的連線始終經過 WARP。';

  @override
  String get warpModeOnly => '僅 WARP';

  @override
  String get warpModeOnlyHint => '跳過 Mozilla，所有流量都經過 WARP。';

  @override
  String get warpModeOff => '關閉';

  @override
  String get warpModeOffHint => '不使用 WARP。';

  @override
  String get failWarpGaveUp => 'WARP 無法連線。請重試。';

  @override
  String get resetSettings => '重設設定';

  @override
  String get resetSettingsText => '確定要恢復為預設設定嗎？';

  @override
  String get reset => '重設';

  @override
  String get resetSettingsDone => '設定已重設';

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
  String get psiphonRoute => '路線';

  @override
  String get psiphonRoutePsiphon => 'Psiphon';

  @override
  String get psiphonRouteWarpPsiphon => 'WARP -> Psiphon';

  @override
  String get psiphonRoutePsiphonWarp => 'Psiphon -> WARP';

  @override
  String get psiphonStartCountry => 'Psiphon 起始國家';

  @override
  String psiphonFinalWarpExit(String country) {
    return '最終 WARP 出口：$country';
  }

  @override
  String get psiphonWarpCountryAuto => 'WARP 國家：自動';

  @override
  String get psiphonReverseProtocolNote =>
      'Psiphon → WARP 需要 MASQUE 層協定；已切換到 MASQUE。';

  @override
  String get psiphonCountry => '國家';

  @override
  String get psiphonAutomaticHint => 'Psiphon 會為您選擇出口國家。';

  @override
  String get psiphonCountryUnavailable => '目前不可用';

  @override
  String get psiphonExitBadge => '出口';

  @override
  String psiphonActualExit(String country) {
    return '實際出口：$country';
  }

  @override
  String get psiphonNoCountries => '尚無國家';

  @override
  String get psiphonNoCountriesHint => '連線一次後，可用國家會顯示在這裡。';

  @override
  String get psiphonProtocol => '協定';

  @override
  String get psiphonConnect => '連線';

  @override
  String get psiphonDisconnect => '中斷連線';

  @override
  String get psiphonAdvanced => '進階設定';

  @override
  String get psiphonUdpNote =>
      '在 Psiphon 路線上只有 DNS 使用 UDP；其他 UDP（通話、遊戲、QUIC）會被阻止，絕不直連。';

  @override
  String get psiphonErrorBusy => '另一個 Psiphon 操作已在執行。';

  @override
  String get psiphonErrorConnected => '請先中斷連線再執行此操作。';

  @override
  String get psiphonErrorEngineMissing => '此版本不包含 Psiphon 引擎。';

  @override
  String get psiphonErrorConfig => 'Psiphon 設定不可用。';

  @override
  String get psiphonErrorProbe => '連線未能傳輸流量。請嘗試其他國家或協定。';

  @override
  String get psiphonErrorStart => '連線引擎無法啟動。';

  @override
  String get psiphonErrorGeneric => '發生錯誤，請重試。';

  @override
  String get psiphonPencilCommon => '通用';

  @override
  String get psiphonPencilScan => '掃描模式';

  @override
  String get psiphonScanTurbo => '極速';

  @override
  String get psiphonValueBalanced => '均衡';

  @override
  String get psiphonScanThorough => '徹底';

  @override
  String get psiphonScanVerified => '已驗證';

  @override
  String get psiphonScanIronclad => '鐵壁';

  @override
  String get psiphonPencilObfuscation => '混淆';

  @override
  String get psiphonValueAuto => '自動';

  @override
  String get psiphonValueOff => '關閉';

  @override
  String get psiphonObfuscationLight => '輕度';

  @override
  String get psiphonObfuscationFirewall => '防火牆';

  @override
  String get psiphonObfuscationGfw => 'GFW';

  @override
  String get psiphonObfuscationAggressive => '激進';

  @override
  String get psiphonPencilIpVersion => 'IP 版本';

  @override
  String get psiphonIpBoth => 'IPv4 + IPv6';

  @override
  String get psiphonPencilDns => '通道內 DNS';

  @override
  String get psiphonPencilDnsHint => '最多 4 個 IP 位址，以逗號分隔。留空：預設。';

  @override
  String get psiphonPencilExitCountry => 'WARP 出口國家';

  @override
  String get psiphonPencilExitHint => 'WARP 出口國家自動選擇。';

  @override
  String get psiphonPencilQuickReconnect => '快速重新連線';

  @override
  String get psiphonPencilQuickReconnectHint => '中斷後快速重新連線。';

  @override
  String get psiphonPencilReconnectDelay => '重新連線延遲（秒）';

  @override
  String get psiphonPencilZeroDefault => '0 或留空：預設。';

  @override
  String get psiphonPencilTransport => '傳輸';

  @override
  String get psiphonPencilEndpoint => '端點';

  @override
  String get psiphonPencilOuterEndpoint => '外層端點';

  @override
  String get psiphonPencilInnerEndpoint => '內層端點';

  @override
  String get psiphonPencilEndpointHint => 'IP:連接埠。留空：自動。';

  @override
  String get psiphonPencilSni => 'SNI';

  @override
  String get psiphonPencilSniHint => '預設或主機名稱，例如 example.com。';

  @override
  String get psiphonPencilFragment => 'TLS 分片';

  @override
  String get psiphonPencilFragmentSize => '分片大小（位元組）';

  @override
  String get psiphonPencilFragmentDelay => '分片延遲（毫秒）';

  @override
  String get psiphonPencilEch => 'ECH';

  @override
  String get psiphonPencilOpener => 'Opener';

  @override
  String get psiphonPencilKeepalive => '保活（秒）';

  @override
  String get psiphonPencilNat64 => 'NAT64';

  @override
  String get psiphonPencilNat64Custom => '國家清單';

  @override
  String get psiphonPencilNat64Hint => '以逗號分隔的國家代碼，例如 DE, NL。';

  @override
  String get psiphonPencilConnection => '連線';

  @override
  String get psiphonConnectionCdn => 'CDN';

  @override
  String get psiphonConnectionDirect => '直連';

  @override
  String get psiphonPencilCdnSets => 'CDN 集合';

  @override
  String get psiphonPencilCdnHint => '至少選擇一個。';

  @override
  String get psiphonPencilReadyTimeout => '就緒逾時（秒）';

  @override
  String get psiphonPencilReadyTimeoutHint => '10 到 600。預設：180。';

  @override
  String psiphonPencilResetProtocol(String protocol) {
    return '重設 $protocol';
  }

  @override
  String get psiphonPencilResetAll => '重設所有進階設定';

  @override
  String get psiphonPencilResetProtocolBody =>
      '此協定的進階設定將恢復預設。在您點按「儲存」之前不會儲存任何內容。';

  @override
  String get psiphonPencilResetAllBody =>
      '所有進階設定將恢復預設。路由、協定和國家保持不變。在您點按「儲存」之前不會儲存任何內容。';

  @override
  String get psiphonPencilSaved => '進階設定已儲存。';

  @override
  String get psiphonPencilSavedLive => '已儲存並套用。新設定已通過流量，因此保留。';

  @override
  String get psiphonPencilRolledBack => '您之前的設定仍在使用。';

  @override
  String get psiphonPencilErrorDns => '請輸入最多 4 個有效的 DNS IP 位址。';

  @override
  String get psiphonPencilErrorReconnectDelay => '重新連線延遲必須為 0 到 120 秒。';

  @override
  String get psiphonPencilErrorEndpoint => '請以 IP:連接埠 形式輸入端點，或留空。';

  @override
  String get psiphonPencilErrorEndpointsDiffer => '外層和內層端點必須不同。';

  @override
  String get psiphonPencilErrorSni => '請為 SNI 輸入預設或有效主機名稱。';

  @override
  String get psiphonPencilErrorFragmentSize => '分片大小必須為 0 到 512。';

  @override
  String get psiphonPencilErrorFragmentDelay => '分片延遲必須為 0 到 1000 毫秒。';

  @override
  String get psiphonPencilErrorKeepalive => '保活必須為 0 到 120 秒。';

  @override
  String get psiphonPencilErrorNat64 => '請輸入以逗號分隔的國家代碼，例如 DE, NL。';

  @override
  String get psiphonPencilErrorCdnSets => '至少選擇一個 CDN 集合。';

  @override
  String get psiphonPencilErrorReadyTimeout => '就緒逾時必須為 10 到 600 秒。';

  @override
  String get psiphonErrorInvalidSettings => '某些設定無效。請檢查後重試。';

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
  String get psiphonScanHint => '引擎會自行掃描最佳 endpoint 並自動儲存，可能需要幾分鐘。';

  @override
  String get psiphonScanStart => 'Start scan';

  @override
  String get psiphonScanCancel => 'Cancel scan';

  @override
  String psiphonScanRunning(String elapsed) {
    return '正在掃描… $elapsed';
  }

  @override
  String psiphonScanFound(String elapsed) {
    return '已找到並儲存 endpoint（$elapsed）。';
  }

  @override
  String psiphonScanNotFound(String elapsed) {
    return '未找到 endpoint（$elapsed），已保留之前的 endpoint。';
  }

  @override
  String get psiphonScanCancelled => '掃描已取消，已保留之前的 endpoint。';

  @override
  String get psiphonScanFailed => 'The scan could not finish.';

  @override
  String get psiphonActionsDisconnectedOnly =>
      'Disconnect before using these actions.';

  @override
  String get psiphonCatalogConfig => '設定';

  @override
  String get psiphonCatalogHint => '由您的服務提供。您的變更會依每個設定分別儲存。';

  @override
  String get psiphonCatalogEdited => '已編輯';

  @override
  String get psiphonCatalogResetProtocolBody =>
      '此通訊協定的設定將回復為提供的設定。在您點按「儲存」之前不會儲存任何內容。';

  @override
  String get psiphonCatalogResetAllBody =>
      '所有設定都將回復為提供的設定，包括路由、通訊協定和國家/地區。在您點按「儲存」之前不會儲存任何內容。';

  @override
  String get psiphonSettings => 'Psiphon 設定';

  @override
  String psiphonConnectedTo(String country) {
    return '已連接到$country';
  }

  @override
  String get psiphonCountryWarpOnly => '僅 WARP 路線不使用。';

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
