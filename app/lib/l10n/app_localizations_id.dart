// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'BlueGate VPN';

  @override
  String get navOverview => 'Ringkasan';

  @override
  String get navAccounts => 'Akun';

  @override
  String get navSettings => 'Pengaturan';

  @override
  String get stateConnected => 'Terhubung';

  @override
  String get stateConnecting => 'Menghubungkan…';

  @override
  String get stateDisconnecting => 'Memutuskan koneksi…';

  @override
  String get stateWaiting => 'Menunggu';

  @override
  String get waitingForAccount =>
      'Tambahkan Firefox Account di halaman Akun untuk terhubung.';

  @override
  String get waitingForEnabledAccount =>
      'Semua akun dinonaktifkan. Aktifkan salah satu di halaman Akun.';

  @override
  String get stateError => 'Error';

  @override
  String get stateUnknown => 'Tidak diketahui';

  @override
  String get restartProxy => 'Mulai ulang proxy';

  @override
  String copied(String value) {
    return '$value disalin';
  }

  @override
  String get activeAccount => 'Akun aktif';

  @override
  String get noActiveAccount => 'Tidak ada akun aktif';

  @override
  String get quotaNotRead => 'Kuota belum dicek';

  @override
  String get unlimited => 'Tanpa batas';

  @override
  String usedOf(String used, String limit) {
    return '$used dari $limit terpakai';
  }

  @override
  String resets(String date) {
    return 'reset $date';
  }

  @override
  String switchAt(int percent) {
    return 'Ganti akun pada $percent%';
  }

  @override
  String get publicIp => 'IP publik';

  @override
  String get testConnection => 'Uji koneksi';

  @override
  String get testing => 'Menguji…';

  @override
  String get testFailed => 'Gagal';

  @override
  String milliseconds(int value) {
    return '$value ms';
  }

  @override
  String get justNow => 'baru saja';

  @override
  String minutesAgo(int n) {
    return '$n menit lalu';
  }

  @override
  String hoursAgo(int n) {
    return '$n jam lalu';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hari lalu',
    );
    return '$_temp0';
  }

  @override
  String atTime(String time) {
    return 'pukul $time';
  }

  @override
  String durationDays(int d, int h) {
    return '${d}h ${h}j';
  }

  @override
  String durationHours(int h, int m) {
    return '${h}j ${m}m';
  }

  @override
  String durationMinutes(int m, int s) {
    return '${m}m ${s}d';
  }

  @override
  String durationSeconds(int s) {
    return '${s}d';
  }

  @override
  String accountsGuide(String size) {
    return 'Setiap Firefox Account punya kuota $size per bulan. Anda bisa menambahkan beberapa akun: saat satu habis, aplikasi otomatis pindah ke akun berikutnya.';
  }

  @override
  String get accountsGuideUnlimited =>
      'Akun Firefox saat ini punya kuota tanpa batas.';

  @override
  String accountsOrderNote(int percent) {
    return 'Sesuai urutan daftar ini: masing-masing sampai $percent%, yang terakhir sampai datanya habis.';
  }

  @override
  String get addAccount => 'Tambah akun';

  @override
  String lowQuotaNotice(String size) {
    return 'Kuota akun ini hampir habis. Tambahkan akun lain untuk mendapat $size lagi.';
  }

  @override
  String get noAccounts => 'Belum ada akun';

  @override
  String get noAccountsHint => 'Tambahkan Firefox Account untuk terhubung.';

  @override
  String get delayTestFailed =>
      'Tidak dapat mengukur jeda server. Periksa internet Anda.';

  @override
  String get delayFromLastTest => 'Dari tes sebelumnya';

  @override
  String get createAccountTitle => 'Belum punya Firefox Account?';

  @override
  String get createAccountHint =>
      'Buat gratis di accounts.firefox.com, lalu kembali dan tekan Tambah akun.';

  @override
  String get moveUp => 'Naikkan';

  @override
  String get moveDown => 'Turunkan';

  @override
  String get statusActive => 'Aktif';

  @override
  String get statusReady => 'Siap';

  @override
  String get statusNeedsSignIn => 'Perlu masuk';

  @override
  String get statusReserved => 'Cadangan';

  @override
  String get statusUnavailable => 'Tidak tersedia';

  @override
  String statusUnavailableUntil(String date) {
    return 'Tidak tersedia hingga $date';
  }

  @override
  String get statusDisabled => 'Nonaktif';

  @override
  String get statusEnabled => 'Aktif';

  @override
  String get useNow => 'Gunakan sekarang';

  @override
  String get signInAgain => 'Masuk lagi';

  @override
  String reasonQuotaThreshold(int percent) {
    return 'Akun ini telah memakai $percent% datanya, jadi akun berikutnya mengambil alih.';
  }

  @override
  String get reasonQuotaExhausted =>
      'Kuota bulan ini habis; dipakai lagi setelah reset bulanan.';

  @override
  String get reasonSignInRequired => 'Masuk lagi untuk memakai akun ini.';

  @override
  String get reasonSignInConfirm =>
      'Mozilla meminta konfirmasi masuk: tekan Masuk lagi (hanya perlu kode).';

  @override
  String reasonSignInFailed(String detail) {
    return 'Masuk otomatis gagal ($detail). Masuk lagi.';
  }

  @override
  String reasonSignInWait(String time) {
    return 'Masuk otomatis terakhir segera berhenti berfungsi; percobaan berikutnya pukul $time.';
  }

  @override
  String reasonSignInRetry(String detail, String time) {
    return 'Masuk otomatis tidak selesai ($detail); dicoba lagi pukul $time.';
  }

  @override
  String get reasonNotEntitled =>
      'Mozilla menolak akun ini; akan dicoba lagi nanti.';

  @override
  String get more => 'Lainnya';

  @override
  String get refreshQuota => 'Perbarui kuota';

  @override
  String get remove => 'Hapus';

  @override
  String get removeTitle => 'Hapus akun?';

  @override
  String removeBody(String name) {
    return '$name dan data login yang tersimpan akan dihapus dari komputer ini. Anda bisa menambahkannya lagi nanti.';
  }

  @override
  String get unlimitedQuota => 'Kuota tanpa batas';

  @override
  String get signInTitle => 'Masuk';

  @override
  String get signInIntro => 'Masuk dengan Firefox Account.';

  @override
  String get email => 'Email';

  @override
  String get emailInvalid => 'Masukkan email akun';

  @override
  String get password => 'Kata sandi';

  @override
  String get passwordEmpty => 'Masukkan kata sandi';

  @override
  String get show => 'Tampilkan';

  @override
  String get hide => 'Sembunyikan';

  @override
  String get signIn => 'Masuk';

  @override
  String get continueLabel => 'Lanjutkan';

  @override
  String get done => 'Selesai';

  @override
  String get close => 'Tutup';

  @override
  String get noBrowserTitle => 'Tidak ada browser di perangkat ini';

  @override
  String get noBrowserText => 'Buka alamat ini di ponsel atau komputer Anda:';

  @override
  String get cancel => 'Batal';

  @override
  String get back => 'Back';

  @override
  String get tryAgain => 'Coba lagi';

  @override
  String get signingIn => 'Sedang masuk…';

  @override
  String get accountReady => 'Akun siap';

  @override
  String get accountReadyHint => 'Akun ditambahkan di urutan terakhir.';

  @override
  String get captchaLabel => 'Teks pada gambar';

  @override
  String get codeLabel => 'Kode';

  @override
  String get captchaBroken => 'Gambar CAPTCHA tidak dapat ditampilkan.';

  @override
  String stepEmailCode(String email) {
    return 'Mozilla mengirim kode ke $email. Masukkan di sini.';
  }

  @override
  String get stepTotp => 'Masukkan kode dari aplikasi autentikator Anda.';

  @override
  String stepUnblockCode(String email) {
    return 'Mozilla menganggap upaya masuk ini tidak biasa dan mengirim kode buka blokir ke $email. Masukkan di sini.';
  }

  @override
  String get stepCaptcha => 'Ketik teks pada gambar.';

  @override
  String stepEmailLink(String email) {
    return 'Buka tautan konfirmasi yang dikirim Mozilla ke $email. Proses akan berlanjut otomatis.';
  }

  @override
  String get signInFailed => 'Akun tidak ditambahkan.';

  @override
  String get signInCancelled => 'Masuk dibatalkan.';

  @override
  String get signInNoAccount => 'Tidak ada Firefox Account dengan email ini.';

  @override
  String get signInNoAccountHint =>
      'Periksa emailnya, atau buat Firefox Account gratis dengan email ini di situs Mozilla, konfirmasi dari kotak masuk Anda, lalu tambahkan di sini.';

  @override
  String get createAccountButton => 'Buat Firefox Account';

  @override
  String get signInWrongPassword => 'Kata sandi salah.';

  @override
  String get signInNoPassword =>
      'Akun ini tidak punya kata sandi: dibuat dengan masuk lewat Google atau Apple. Atur kata sandi, lalu masuk di sini dengannya.';

  @override
  String get setPasswordButton => 'Atur kata sandi';

  @override
  String get signInTooManyAttempts =>
      'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';

  @override
  String get signInUnblockRejected =>
      'Kode pembuka blokir tidak diterima. Gunakan kode dari email terbaru Mozilla.';

  @override
  String get signInWrongCode =>
      'Kode salah atau kedaluwarsa. Gunakan kode dari email terbaru Mozilla; kode lama tidak berlaku lagi saat kode baru dikirim.';

  @override
  String get signInWrongTotp =>
      'Kode salah. Masukkan kode yang ditampilkan aplikasi autentikator sekarang.';

  @override
  String get signInTooManyCodes =>
      'Terlalu banyak kode salah. Mulai masuk dari awal.';

  @override
  String get signInTimedOut => 'Proses masuk terlalu lama. Mulai lagi.';

  @override
  String get signInNetwork =>
      'Mozilla tidak dapat dihubungi. Periksa internet Anda lalu coba lagi.';

  @override
  String get signInDns =>
      'DNS tidak menjawab. Aktifkan DNS sistem di Pengaturan, atau atur ulang pengaturan.';

  @override
  String get coreConnecting => 'Menghubungkan ke core…';

  @override
  String get coreLost => 'Koneksi ke core terputus. Mencoba lagi…';

  @override
  String get cantReachCore => 'Tidak dapat terhubung ke core';

  @override
  String get startingCore => 'Memulai core…';

  @override
  String get retry => 'Coba lagi';

  @override
  String errNoCore(String path) {
    return 'Program core tidak ditemukan di samping aplikasi ($path).';
  }

  @override
  String errCoreExited(String detail) {
    return 'Core berhenti: $detail';
  }

  @override
  String get errNotAnswering => 'Core tidak merespons.';

  @override
  String get errRefused =>
      'Core menolak aplikasi; mungkin core ini milik salinan aplikasi lain.';

  @override
  String get settingsTitle => 'Pengaturan';

  @override
  String get settingsNoMatch => 'Tidak ada yang cocok';

  @override
  String get sectionGeneral => 'Umum';

  @override
  String get language => 'Bahasa';

  @override
  String get languageSystem => 'Bawaan sistem';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeDark => 'Gelap';

  @override
  String get closeBehavior => 'Saat menutup jendela';

  @override
  String get closeAsk => 'Selalu tanya';

  @override
  String get closeTray => 'Minimalkan ke tray';

  @override
  String get closeQuit => 'Keluar dari aplikasi';

  @override
  String get sectionConnection => 'Koneksi';

  @override
  String get localProxy => 'Proxy lokal';

  @override
  String get systemProxy => 'Proxy sistem';

  @override
  String get sectionRouting => 'Perutean';

  @override
  String get routingDirect => 'Koneksi langsung untuk situs lokal';

  @override
  String get routingDirectHint =>
      'Situs dan IP dari negara yang dipilih tidak lewat VPN, jadi lebih cepat dibuka dan hemat kuota.';

  @override
  String get region => 'Negara';

  @override
  String get regionIr => 'Iran';

  @override
  String get regionCn => 'Tiongkok';

  @override
  String get regionRu => 'Rusia';

  @override
  String get regionAf => 'Afganistan';

  @override
  String get regionTr => 'Turki';

  @override
  String get regionId => 'Indonesia';

  @override
  String get regionBr => 'Brasil';

  @override
  String get regionNone => 'Tidak ada';

  @override
  String get saved => 'Tersimpan';

  @override
  String get dataFolder => 'Folder data';

  @override
  String get openFolder => 'Buka folder';

  @override
  String get unofficialNote =>
      'Klien tidak resmi. Tidak berafiliasi dengan Mozilla.';

  @override
  String get closeTitle => 'Tutup jendela?';

  @override
  String get closeBody =>
      'Saat di tray, VPN tetap terhubung. Keluar akan memutus VPN.';

  @override
  String get rememberChoice => 'Ingat pilihan saya';

  @override
  String get minimizeToTray => 'Minimalkan ke tray';

  @override
  String get quit => 'Keluar';

  @override
  String get trayOpen => 'Buka';

  @override
  String get trayQuit => 'Keluar';

  @override
  String get trayProxyOnly => 'Hanya layanan proxy';

  @override
  String get traySetSystemProxy => 'Atur proxy sistem';

  @override
  String errPortInUse(String port) {
    return 'Port $port dipakai program lain, sehingga aplikasi tidak dapat terhubung ke core.';
  }

  @override
  String proxyPortInUse(String port) {
    return 'Port $port dipakai program lain, sehingga proxy tidak dapat dimulai.';
  }

  @override
  String get changePort => 'Ganti port';

  @override
  String get portDialogTitle => 'Pilih port';

  @override
  String portDialogBody(String port) {
    return 'Port $port sudah dipakai. Berikut port yang masih kosong; Anda juga bisa mengetik port lain.';
  }

  @override
  String get portChangeBody =>
      'Aplikasi terhubung ke port ini. Pilih antara 1024 dan 65535.';

  @override
  String get portLabel => 'Port';

  @override
  String get portInvalid => 'Masukkan port dari 1024 hingga 65535';

  @override
  String get portBusy => 'Port ini juga sedang dipakai';

  @override
  String get portInUse => 'Program lain memakai port ini';

  @override
  String get save => 'Simpan';

  @override
  String get proxyPort => 'Port proxy';

  @override
  String get appPort => 'Port aplikasi';

  @override
  String get welcomeTitle => 'Selamat datang';

  @override
  String get welcomeBody =>
      'Pilih bahasa dan negara Anda. Situs dari negara Anda dibuka langsung tanpa VPN, jadi lebih cepat dan hemat kuota.';

  @override
  String get start => 'Mulai';

  @override
  String routingSuggestTitle(String country) {
    return 'Buka situs $country secara langsung?';
  }

  @override
  String routingSuggestBody(String country) {
    return 'Situs dan IP $country akan dibuka langsung tanpa VPN. Anda bisa mengubahnya di Perutean.';
  }

  @override
  String get yes => 'Ya';

  @override
  String get notNow => 'Nanti saja';

  @override
  String get navServers => 'Server';

  @override
  String get navLogs => 'Log';

  @override
  String get realDelay => 'Ping asli';

  @override
  String noticePort(String port) {
    return 'Proxy Mozilla tidak bisa terhubung ke port $port. Hanya port 80, 443, 8080, dan 8443 yang bisa lewat VPN.';
  }

  @override
  String get noticeCommand => 'Jenis koneksi ini tidak didukung oleh VPN.';

  @override
  String noticeTimes(int count, String time) {
    return '$count kali, terakhir $time';
  }

  @override
  String get dismiss => 'Tutup';

  @override
  String get modeRecommended => 'Disarankan';

  @override
  String get modeFastest => 'Tercepat';

  @override
  String get modeRecommendedHint => 'Mozilla memilihkan lokasi untuk Anda.';

  @override
  String get modeFastestHint =>
      'Lokasi dengan ping terendah, dipilih di setiap koneksi.';

  @override
  String get testDelay => 'Uji ping asli';

  @override
  String get testingDelay => 'Menguji… bisa sampai satu menit';

  @override
  String get search => 'Cari';

  @override
  String get noAnswer => 'Tidak merespons';

  @override
  String get noLocationAnswered =>
      'Server diblokir di internet ini. Tekan tombol sambung di halaman utama; aplikasi akan menemukan sendiri jalan untuk melewati blokir. Lalu uji lagi.';

  @override
  String get dataUsage => 'Penggunaan data';

  @override
  String get usageToday => 'Hari ini';

  @override
  String get usageYesterday => 'Kemarin';

  @override
  String get usageNone => 'Belum ada yang digunakan.';

  @override
  String get usageDown => 'Unduh';

  @override
  String get usageUp => 'Unggah';

  @override
  String get usageVpn => 'Lalu lintas VPN';

  @override
  String get usageDirect => 'Lalu lintas langsung';

  @override
  String get usageReset => 'Atur ulang penggunaan data';

  @override
  String get usageResetTitle => 'Atur ulang penggunaan data';

  @override
  String get usageResetBody =>
      'Statistik penggunaan semua hari akan dihapus dan tidak dapat dibatalkan.';

  @override
  String get usageResetConfirm => 'Atur ulang';

  @override
  String get usageTotal => 'Total';

  @override
  String get usageAll => 'Semua';

  @override
  String get usageWeek => '7 hari terakhir';

  @override
  String get usageMonth => '30 hari terakhir';

  @override
  String usagePage(int page, int pages) {
    return 'Halaman $page dari $pages';
  }

  @override
  String get usageNewer => 'Hari lebih baru';

  @override
  String get usageOlder => 'Hari lebih lama';

  @override
  String delayProgress(int done, int total) {
    return '$done dari $total diuji';
  }

  @override
  String get stopDelayTest => 'Hentikan';

  @override
  String testedAgo(String ago) {
    return 'Diuji $ago';
  }

  @override
  String delaySummary(int answered, int total) {
    return '$answered dari $total merespons';
  }

  @override
  String get noServers =>
      'Belum ada server. Server akan muncul setelah core terhubung ke Mozilla.';

  @override
  String get levelAll => 'Semua';

  @override
  String get filter => 'Filter';

  @override
  String get follow => 'Gulir otomatis';

  @override
  String get clear => 'Bersihkan';

  @override
  String get copyAll => 'Salin';

  @override
  String get logsCopied => 'Log disalin';

  @override
  String get noLogs => 'Belum ada baris log.';

  @override
  String get sectionAccounts => 'Ganti akun otomatis';

  @override
  String get switchThreshold => 'Ganti akun pada';

  @override
  String get switchThresholdHint =>
      'Pindah ke akun berikutnya saat kuota sudah terpakai sebanyak ini.';

  @override
  String get signInMethod => 'Metode masuk';

  @override
  String get signInMethodBrowser => 'Masuk lewat peramban';

  @override
  String get signInMethodApi => 'Masuk langsung';

  @override
  String get browserSignInBroken => 'Halaman masuk tidak dapat dibuka.';

  @override
  String get browserSignInBlocked =>
      'Mozilla tidak menyelesaikan langkah terakhir untuk menambahkan akun (HTTP 406).';

  @override
  String get browserSignInFallback => 'Masuk dengan email dan kata sandi';

  @override
  String get backupExport => 'Simpan cadangan';

  @override
  String get backupImport => 'Impor cadangan';

  @override
  String backupSaved(String name) {
    return 'Tersimpan: $name';
  }

  @override
  String get backupImportTitle => 'Tambahkan akun-akun ini?';

  @override
  String get backupAccountExists =>
      'Sudah ada; info masuknya diambil dari file';

  @override
  String get backupImportAction => 'Tambah';

  @override
  String backupImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count akun ditambahkan',
    );
    return '$_temp0';
  }

  @override
  String get sectionDns => 'DNS';

  @override
  String get dnsPreset => 'Server DNS';

  @override
  String get dnsSystem => 'Sistem';

  @override
  String get dnsAuto => 'Otomatis (Cloudflare, Google, Quad9)';

  @override
  String get dnsCustom => 'Kustom';

  @override
  String get dnsCustomHint =>
      'Satu per baris: https://…/dns-query, tls://…, atau alamat IP.';

  @override
  String get dnsFallback => 'Gunakan DNS sistem sebagai cadangan';

  @override
  String get testDns => 'Uji DNS';

  @override
  String get transport => 'Protokol';

  @override
  String get transportH3 => 'HTTP/3 (QUIC)';

  @override
  String get ipVersion => 'Versi IP';

  @override
  String get ipVersionAuto => 'Otomatis (IPv4 dulu, lalu IPv6)';

  @override
  String get ipVersionDual => 'Keduanya sekaligus (dual-stack)';

  @override
  String get ipVersionV6First => 'IPv6 dulu, lalu IPv4';

  @override
  String get ipVersionV4 => 'Hanya IPv4';

  @override
  String get ipVersionV6 => 'Hanya IPv6';

  @override
  String get tunMtu => 'MTU';

  @override
  String get tunMtuHint =>
      'Ukuran paket antarmuka VPN, 1280 hingga 9000. Kosong: otomatis.';

  @override
  String get tunMtuInvalid => 'Angka dari 1280 hingga 9000, atau kosong';

  @override
  String get transportH2 => 'HTTP/2 (TCP)';

  @override
  String get transportH1 => 'HTTP/1.1 (TLS)';

  @override
  String get directRules => 'Langsung';

  @override
  String get directRulesHint =>
      'Situs dan alamat dalam daftar ini dibuka tanpa VPN, langsung lewat internet Anda sendiri. Aturan negara yang dipilih sudah ada di sini: tambah, ubah, atau hapus baris. Memilih negara lain menggantinya dengan aturan negara itu.';

  @override
  String get restoreRegionRules => 'Pulihkan aturan negara';

  @override
  String get blockRules => 'Blokir';

  @override
  String get blockRulesHint =>
      'Situs dan alamat dalam daftar ini tidak bisa dibuka sama sekali, baik langsung maupun lewat VPN: untuk iklan atau situs yang tidak pernah ingin Anda buka.';

  @override
  String get rulesTitle => 'Aturan';

  @override
  String get ruleSyntaxTitle => 'Cara menulis aturan';

  @override
  String get resolveDomains => 'Terapkan aturan IP ke domain';

  @override
  String get routingLists => 'File geo';

  @override
  String get listSource => 'Sumber daftar';

  @override
  String get listSourceCustom => 'Diatur manual';

  @override
  String listsUpdatedAgo(String ago) {
    return 'Diperbarui $ago';
  }

  @override
  String get updateLists => 'Perbarui file geo';

  @override
  String get listsUpdated => 'File geo telah diperbarui.';

  @override
  String get testDestination => 'Uji tujuan';

  @override
  String get destinationHint => 'Domain, alamat IP, atau URL';

  @override
  String get check => 'Periksa';

  @override
  String get routeDirect => 'Langsung';

  @override
  String get routeProxy => 'Melalui VPN';

  @override
  String get routeBlock => 'Diblokir';

  @override
  String ruleMatched(String rule) {
    return 'Aturan: $rule';
  }

  @override
  String get portRefusedNote =>
      'Proxy Mozilla tidak bisa terhubung ke port ini.';

  @override
  String get sectionAdvanced => 'Lanjutan';

  @override
  String get tlsFragment => 'Fragmentasi TLS';

  @override
  String get tlsFragmentAuto => 'Otomatis';

  @override
  String get tlsFragmentAutoHint =>
      'Mencoba cara lain jika koneksi biasa gagal.';

  @override
  String get tlsFragmentOff => 'Nonaktif';

  @override
  String get tlsFragmentFirstByte => 'Byte pertama';

  @override
  String get tlsFragmentSni => 'Nama server (SNI)';

  @override
  String get tlsFragmentFirstByteHint =>
      'Memisahkan header TLS pada byte pertama (0x16)';

  @override
  String get tlsFragmentSniHint =>
      'Membagi nama server (SNI) ke beberapa paket TCP';

  @override
  String get tlsFragmentRecord => 'Rekaman TLS';

  @override
  String get tlsFragmentRecordHint =>
      'Membagi nama server (SNI) ke dua rekaman TLS';

  @override
  String get tlsFragmentOffHint => 'Koneksi TLS biasa';

  @override
  String get sectionBypass => 'Mozilla settings';

  @override
  String get sharedRelay => 'Relai bersama';

  @override
  String get sharedRelayHint =>
      'Gunakan relai bersama aplikasi jika Mozilla memblokir wilayah Anda. Relai pribadi yang aktif diprioritaskan.';

  @override
  String get personalRelay => 'Relai pribadi';

  @override
  String get apiRelay => 'Server relay';

  @override
  String get apiRelayUse => 'Gunakan server relay';

  @override
  String get apiRelayHint =>
      'Cloudflare Worker milik Anda, atau relay.php di hosting Anda sendiri.\nHanya dipakai saat Mozilla tidak menjawab langsung: proses masuk, akun, dan daftar server melewatinya, bukan lalu lintas VPN.';

  @override
  String get upstreamProxy => 'Proxy upstream';

  @override
  String get upstreamProxyOn => 'Proxy upstream aktif';

  @override
  String get upstreamProxyAddress => 'Alamat proxy';

  @override
  String get upstreamProxyPort => 'Port';

  @override
  String get upstreamProxyHint =>
      'Koneksi ke Mozilla melewati proxy ini, untuk jaringan yang memblokir atau memperlambat Mozilla.\nJika proxy berjalan di perangkat ini, keluarkan dari VPN.';

  @override
  String get upstreamProxyInvalid =>
      'Masukkan alamat proxy, misalnya 127.0.0.1.';

  @override
  String get upstreamProxyInvalidPort => 'Masukkan port dari 1 sampai 65535.';

  @override
  String get upstreamProxyOwn =>
      'Itu proxy milik aplikasi ini. Masukkan yang lain.';

  @override
  String get apiRelayInvalid => 'Harus berupa alamat https://.';

  @override
  String get listenAddress => 'Akses proxy';

  @override
  String get listenLocal => '127.0.0.1 · hanya perangkat ini';

  @override
  String get listenAll => '0.0.0.0 · semua jaringan (LAN)';

  @override
  String get proxyUsername => 'Nama pengguna proxy';

  @override
  String get proxyPassword => 'Kata sandi proxy';

  @override
  String get proxyLoginHint =>
      'Aplikasi harus login dengan data ini. Kosongkan keduanya jika tidak perlu login.';

  @override
  String get loginBothOrNone => 'Isi keduanya, atau biarkan keduanya kosong.';

  @override
  String get proxyLogin => 'Login proxy';

  @override
  String get idleSleep => 'Tidur jika tidak aktif selama';

  @override
  String get sleepNever => 'Tidak pernah';

  @override
  String sleepMinutes(int count) {
    return '$count menit';
  }

  @override
  String get sleepHour => '1 jam';

  @override
  String get showPublicIp => 'Tampilkan IP publik';

  @override
  String get speedInNotification => 'Tampilkan kecepatan di notifikasi';

  @override
  String get showAppModeSwitch => 'Ganti mode VPN dengan cepat';

  @override
  String get liveTraffic => 'Kecepatan saat ini';

  @override
  String get totalTraffic => 'Total lalu lintas';

  @override
  String get verboseLogs => 'Log terperinci';

  @override
  String get webDashboard => 'Dasbor web';

  @override
  String get webDashboardOpen => 'Buka';

  @override
  String get webDashboardHint => 'Pengaturan lanjutan dan alat lainnya';

  @override
  String numberInvalid(int min, int max) {
    return 'Masukkan angka dari $min hingga $max';
  }

  @override
  String get notifySwitchedTitle => 'Akun diganti';

  @override
  String notifySwitchedBody(String name) {
    return 'Sekarang menggunakan $name.';
  }

  @override
  String get notifySignInTitle => 'Perlu masuk';

  @override
  String get notifySignInBody =>
      'Sebuah akun harus masuk lagi di halaman Akun.';

  @override
  String get navAbout => 'Tentang';

  @override
  String get appVersionLabel => 'Versi aplikasi';

  @override
  String get coreVersionLabel => 'Versi core';

  @override
  String get checkUpdates => 'Periksa pembaruan';

  @override
  String get checkingUpdates => 'Memeriksa…';

  @override
  String get upToDate => 'Anda memiliki versi terbaru.';

  @override
  String updateAvailable(String version) {
    return 'Versi $version tersedia.';
  }

  @override
  String updateRequired(String version) {
    return 'Perbarui ke versi $version. Pembaruan ini diperlukan.';
  }

  @override
  String get download => 'Unduh';

  @override
  String updateCheckFailed(String error) {
    return 'Tidak dapat memeriksa pembaruan: $error';
  }

  @override
  String get updateCheckNoNetwork =>
      'Tidak dapat menghubungi BlueGate. Periksa koneksi internet Anda lalu coba lagi.';

  @override
  String get updateNow => 'Perbarui';

  @override
  String updateDownloading(String version) {
    return 'Mengunduh versi $version…';
  }

  @override
  String updateReady(String version) {
    return 'Versi $version siap dipasang.';
  }

  @override
  String updateInstalling(String version) {
    return 'Memasang versi $version. Aplikasi akan tertutup lalu terbuka lagi.';
  }

  @override
  String updateFailed(String version) {
    return 'Gagal memperbarui ke versi $version.';
  }

  @override
  String updateDone(String version) {
    return 'Diperbarui ke versi $version.';
  }

  @override
  String updateRolledBack(String version) {
    return 'Pembaruan ke versi $version tidak selesai, jadi aplikasi kembali ke versi sebelumnya.';
  }

  @override
  String get tapToConnect => 'Klik untuk terhubung';

  @override
  String get tapToDisconnect => 'Klik untuk memutus koneksi';

  @override
  String get startOnBoot => 'Mulai saat sistem menyala';

  @override
  String get connectOnStartup => 'Sambungkan saat sistem menyala';

  @override
  String get autostartShowsWindow => 'Tampilkan jendela aplikasi';

  @override
  String get proxyServiceActive => 'Layanan proxy aktif';

  @override
  String get navHome => 'Beranda';

  @override
  String get groupApp => 'Aplikasi';

  @override
  String get groupNetwork => 'Jaringan';

  @override
  String get stateOff => 'Tidak terhubung';

  @override
  String get tapToConnectPhone => 'Ketuk untuk terhubung';

  @override
  String get tapToDisconnectPhone => 'Ketuk untuk memutus koneksi';

  @override
  String get tapToConnectTv => 'Tekan OK untuk terhubung';

  @override
  String get tapToDisconnectTv => 'Tekan OK untuk memutus koneksi';

  @override
  String lanAddress(String address) {
    return 'LAN $address';
  }

  @override
  String get recommendedLocation => 'Lokasi yang disarankan';

  @override
  String dataLeftOf(String limit) {
    return 'dari $limit';
  }

  @override
  String get homeLocation => 'Lokasi';

  @override
  String get connectedTo => 'Terhubung ke';

  @override
  String get vpnNotAllowed =>
      'VPN memerlukan izin Anda. Ketuk tombol lagi dan izinkan.';

  @override
  String get dataUsedTitle => 'Data terpakai';

  @override
  String get monthlyData => 'Kuota';

  @override
  String get bypassApps => 'Proxy per aplikasi';

  @override
  String get appClipboardImport => 'Impor dari papan klip';

  @override
  String get appClipboardExport => 'Ekspor ke papan klip';

  @override
  String get appClipboardUnavailable => 'Papan klip tidak dapat diakses.';

  @override
  String get appClipboardNoMatches =>
      'Tidak ada aplikasi terinstal yang cocok dengan nama paket di papan klip.';

  @override
  String get appClipboardMerge => 'Gabungkan';

  @override
  String get appClipboardReplace => 'Ganti';

  @override
  String appClipboardImportPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ditemukan $count aplikasi terinstal yang cocok. Tambahkan ke pilihan saat ini atau ganti pilihan?',
    );
    return '$_temp0';
  }

  @override
  String appClipboardImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aplikasi diimpor.',
    );
    return '$_temp0';
  }

  @override
  String appClipboardExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nama paket disalin.',
    );
    return '$_temp0';
  }

  @override
  String get connectRetrying => 'Tidak dapat terhubung. Periksa internet Anda.';

  @override
  String get failUnreachable =>
      'Tidak dapat menjangkau server Mozilla. Coba koneksi internet lain.';

  @override
  String get failUpstreamProxy =>
      'Tidak dapat menjangkau Mozilla melalui proxy upstream. Pastikan proxy berjalan.';

  @override
  String get failInsideVpn =>
      'Internet ini sudah melewati VPN. Matikan VPN tersebut.';

  @override
  String get failRefused =>
      'Server Mozilla menolak koneksi. Coba lagi dalam beberapa menit.';

  @override
  String get failLocationRefused =>
      'Negara ini tidak terbuka untuk akun Anda. Pilih negara lain.';

  @override
  String get useRecommendedLocation => 'Gunakan lokasi yang disarankan';

  @override
  String exitMismatch(String exit, String chosen) {
    return 'Anda memilih $chosen, tetapi IP Anda berada di $exit.';
  }

  @override
  String get failSignIn =>
      'Sesi masuk akun ini sudah kedaluwarsa. Masuk lagi di halaman Akun.';

  @override
  String get failQuota => 'Kuota bulan ini habis. Tambahkan akun lain.';

  @override
  String get failNotEntitled =>
      'Mozilla tidak mengizinkan akun ini memakai VPN. Tambahkan akun lain.';

  @override
  String get failRegion =>
      'Mozilla tidak menyediakan layanannya di negara Anda.';

  @override
  String get failServer =>
      'Layanan Mozilla sedang bermasalah sementara. Aplikasi akan mencoba lagi sendiri.';

  @override
  String get failNoAccount => 'Tidak ada akun yang siap. Buka halaman Akun.';

  @override
  String get failTestSite =>
      'Terhubung ke server, tetapi situs tidak terbuka. Coba negara lain.';

  @override
  String get failOther => 'Tidak dapat terhubung. Coba lagi.';

  @override
  String get failNoInternet =>
      'Tidak ada internet. Periksa Wi-Fi atau data seluler.';

  @override
  String get waitingForNetwork => 'Menunggu koneksi internet…';

  @override
  String proxyStartFailed(String port) {
    return 'Proxy tidak dapat dimulai di port $port. Pilih port lain.';
  }

  @override
  String get connectionSettings => 'Pengaturan koneksi';

  @override
  String get appModeExclude => 'Kecualikan aplikasi terpilih';

  @override
  String get appModeInclude => 'Hanya aplikasi terpilih';

  @override
  String get appModeExcludeHint =>
      'Aplikasi terpilih terhubung langsung, tidak lewat VPN; misalnya aplikasi bank yang menolak IP luar negeri.';

  @override
  String get appModeIncludeHint =>
      'Hanya aplikasi terpilih yang lewat VPN; aplikasi lain terhubung langsung.';

  @override
  String get modeAllApps => 'Semua aplikasi';

  @override
  String get modeAllAppsHint => 'Semua aplikasi lewat VPN';

  @override
  String get modeSelectedApps => 'Aplikasi terpilih';

  @override
  String get modeSelectedAppsHint => 'Hanya aplikasi terpilih';

  @override
  String selectedAppsCount(String count) {
    return 'Aplikasi terpilih  $count';
  }

  @override
  String get allTrafficThroughVpn => 'Semua lalu lintas ponsel lewat VPN.';

  @override
  String fromRegionList(String region) {
    return 'Disarankan: ada di daftar $region';
  }

  @override
  String get modeProxy => 'Proxy';

  @override
  String get connectionMode => 'Mode koneksi';

  @override
  String get modeProxyHint =>
      'Hanya aplikasi yang diatur memakai proxy yang lewat proxy.';

  @override
  String get modeSystemProxyHint =>
      'Windows dan sebagian besar aplikasi lewat proxy.';

  @override
  String get modeSystemProxyHintOther =>
      'Browser dan sebagian besar aplikasi lewat proxy.';

  @override
  String get suggestedApps => 'Aplikasi yang disarankan';

  @override
  String get showSystemApps => 'Tampilkan aplikasi sistem';

  @override
  String suggestedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aplikasi yang disarankan dipilih',
      one: '1 aplikasi yang disarankan dipilih',
      zero: 'Aplikasi yang disarankan sudah dipilih',
    );
    return '$_temp0';
  }

  @override
  String get autoSection => 'Otomatis';

  @override
  String get locationsSection => 'Lokasi';

  @override
  String get dnsSummaryOk => 'DNS terenkripsi berfungsi';

  @override
  String dnsSummaryFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nama tidak dapat di-resolve',
      one: '1 nama tidak dapat di-resolve',
    );
    return '$_temp0';
  }

  @override
  String dnsVia(String server) {
    return 'melalui $server';
  }

  @override
  String dnsSummaryDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'DNS jaringan Anda menjawab $count nama dengan alamat pemblokiran. Aplikasi ini tidak memakai jawaban tersebut.',
      one: 'DNS jaringan Anda menjawab 1 nama dengan alamat pemblokiran. Aplikasi ini tidak memakai jawaban tersebut.',
    );
    return '$_temp0';
  }

  @override
  String get dnsAnswer => 'Jawaban:';

  @override
  String get dnsNetworkAnswer => 'DNS jaringan:';

  @override
  String get dnsFiltered => 'diblokir';

  @override
  String get rulesSyntaxTitle => 'Satu aturan per baris';

  @override
  String get ruleDomain => 'Situs dan subdomainnya';

  @override
  String get ruleFull => 'Persis nama ini';

  @override
  String get ruleKeyword => 'Nama yang mengandung kata ini';

  @override
  String get ruleGeosite => 'Situs dari sebuah tag di file geo';

  @override
  String get ruleGeoip => 'Alamat dari sebuah negara di file geo';

  @override
  String get ruleIp => 'Alamat atau jaringan';

  @override
  String get modeVpn => 'VPN';

  @override
  String get modeProxyOnly => 'Hanya proxy';

  @override
  String get noNetwork =>
      'Tidak ada koneksi internet. Nyalakan Wi-Fi atau data seluler.';

  @override
  String get blockAds => 'Blokir iklan';

  @override
  String systemProxyTakenBy(String address) {
    return 'Program lain mengubah proxy sistem ke $address, jadi lalu lintas tidak melewati VPN.';
  }

  @override
  String get systemProxyTakenOff =>
      'Program lain mematikan proxy sistem, jadi lalu lintas tidak melewati VPN.';

  @override
  String get setSystemProxyAgain => 'Atur lagi';

  @override
  String get modeTun => 'TUN';

  @override
  String modeTunHint(String os) {
    return 'Semua lalu lintas $os lewat VPN.';
  }

  @override
  String get osWindows => 'Windows';

  @override
  String get osLinux => 'Linux';

  @override
  String get osMacos => 'macOS';

  @override
  String get tunInstallWaiting => 'Menunggu izin untuk memasang layanan TUN…';

  @override
  String get tunInstallCancelled =>
      'Mode TUN memerlukan izin administrator sekali. Izin tidak diberikan, jadi mode tidak berubah.';

  @override
  String tunInstallFailed(String error) {
    return 'Tidak dapat memasang layanan TUN: $error';
  }

  @override
  String get tunStarting => 'Menyalakan mode TUN…';

  @override
  String get tunFailed => 'Mode TUN tidak dapat menyala. Mencoba lagi…';

  @override
  String get tunLost => 'Mode TUN berhenti tiba-tiba. Mencoba lagi…';

  @override
  String get tunNotRunning => 'Layanan TUN tidak berjalan. Mencoba lagi…';

  @override
  String get tunMissing => 'Layanan TUN belum dipasang.';

  @override
  String get tunOutdated =>
      'Layanan TUN lebih lama dari aplikasi ini. Pasang lagi untuk memakai mode TUN.';

  @override
  String get tunAppOutdated =>
      'Layanan TUN lebih baru dari aplikasi ini. Perbarui aplikasi untuk memakai mode TUN.';

  @override
  String get tunBusy => 'Salinan lain BlueGate VPN sedang memakai mode TUN.';

  @override
  String get tunNoDriver =>
      'Driver TUN sistem tidak tersedia. Mulai ulang komputer lalu coba lagi.';

  @override
  String get tunInstall => 'Pasang';

  @override
  String get tunInstallAgain => 'Pasang lagi';

  @override
  String get trayTunMode => 'Mode TUN (semua aplikasi)';

  @override
  String get removeTunService => 'Hapus layanan TUN';

  @override
  String get removeTunServiceHint =>
      'Menghapus layanan sistem yang dipakai mode TUN. Memilih TUN lagi akan memasangnya kembali.';

  @override
  String get tunServiceRemoved => 'Layanan TUN telah dihapus.';

  @override
  String get tunInstallPrompt =>
      'BlueGate VPN ingin memasang layanan untuk mode TUN.';

  @override
  String get tunRemovePrompt =>
      'BlueGate VPN ingin menghapus layanan mode TUN.';

  @override
  String tunRemoveFailed(String error) {
    return 'Tidak dapat menghapus layanan TUN: $error';
  }

  @override
  String get sectionTun => 'Pengaturan TUN';

  @override
  String get tunPrograms => 'Program yang melewati VPN';

  @override
  String get tunProgramsHint =>
      'Terhubung langsung, tidak lewat Mozilla. Hanya untuk program yang berfungsi tanpa VPN.';

  @override
  String get tunProgramsEmpty => 'Belum ada program.';

  @override
  String get addProgram => 'Tambah program';

  @override
  String get programFiles => 'Program';

  @override
  String get tunProgramAll => 'Semua lalu lintas';

  @override
  String get tunProgramAllHint => 'Seluruh program terhubung langsung.';

  @override
  String get tunProgramUdp => 'Hanya UDP';

  @override
  String get tunProgramUdpHint =>
      'Hanya UDP-nya yang terhubung langsung; sisanya lewat VPN.';

  @override
  String get udpNoticeSetting => 'Pemberitahuan UDP yang diblokir';

  @override
  String udpNoticeBody(String program) {
    return 'Lalu lintas UDP $program tidak lewat VPN.';
  }

  @override
  String get dontShowAgain => 'Jangan tampilkan lagi';

  @override
  String get addRunningProgram => 'Dari program yang berjalan';

  @override
  String get addProgramFile => 'Pilih file…';

  @override
  String get addProgramName => 'Ketik nama…';

  @override
  String get programNameHint =>
      'Nama file program, misalnya steam.exe; * berarti teks apa saja (steam* adalah semua program Steam).';

  @override
  String get runningProgramsEmpty => 'Tidak ada program lain yang berjalan.';

  @override
  String get tabLog => 'Log';

  @override
  String get tabConnections => 'Koneksi';

  @override
  String get connectionsEmpty => 'Belum ada koneksi.';

  @override
  String connectionsOpen(int count) {
    return '$count terbuka';
  }

  @override
  String get connTime => 'Waktu';

  @override
  String get connRoute => 'Aturan';

  @override
  String get connDestination => 'Tujuan';

  @override
  String get connInbound => 'Masuk';

  @override
  String get connProtocol => 'Protokol';

  @override
  String get connColumns => 'Kolom';

  @override
  String get connTraffic => 'Lalu lintas';

  @override
  String get connDuration => 'Durasi';

  @override
  String get connRouteVpn => 'Proxy';

  @override
  String get connRouteDirect => 'Langsung';

  @override
  String get connRouteBlocked => 'Diblokir';

  @override
  String get connRoutePort => 'Port ditolak';

  @override
  String get connRouteFailed => 'Gagal';

  @override
  String get testRelay => 'Uji kesehatan relai';

  @override
  String get relayTestTitle => 'Uji kesehatan relai';

  @override
  String get relayTestHint =>
      'Hanya memeriksa relai. Tidak mengirim permintaan Mozilla atau informasi akun.';

  @override
  String get relayTestPassed => 'Relai siap';

  @override
  String get relayTestFailed => 'Kesehatan relai tidak dapat dipastikan';

  @override
  String get relayTestCopy => 'Salin laporan';

  @override
  String get relayTestInterrupted =>
      'Pengujian berakhir sebelum hasil lengkap diterima.';

  @override
  String get warp => 'WARP';

  @override
  String get warpHint =>
      'Saat jaringan Anda memblokir Mozilla, koneksi melewati WARP dari Cloudflare.';

  @override
  String get warpUnavailable => 'WARP tidak disertakan dalam versi ini.';

  @override
  String get warpServer => 'Server WARP';

  @override
  String get warpSitesSee => 'Yang dilihat situs';

  @override
  String get warpLog => 'Log WARP';

  @override
  String get warpHelped => 'Tersambung melalui WARP';

  @override
  String get warpNetwork => 'Jaringan Anda';

  @override
  String get warpTest => 'Uji WARP';

  @override
  String get warpTesting => 'Menguji…';

  @override
  String get warpTestFailed => 'Tidak berfungsi';

  @override
  String get connRouteWarp => 'WARP';

  @override
  String get warpExit => 'Jalur keluar WARP sendiri';

  @override
  String get warpLogCopy => 'Salin log';

  @override
  String get warpLogClear => 'Hapus log';

  @override
  String get warpPath => 'Jalur koneksi';

  @override
  String get warpOnlyWarnTitle => 'Pakai WARP saja?';

  @override
  String get warpOnlyWarn =>
      'Mozilla tidak akan dipakai, dan semua koneksi lewat WARP. Anda yakin?';

  @override
  String get warpOnlyConfirm => 'Nyalakan';

  @override
  String get failWarp => 'WARP sedang mencari jalur koneksi. Harap tunggu.';

  @override
  String get upstreamProxyTest => 'Uji';

  @override
  String get upstreamProxyWorks => 'Proxy berfungsi';

  @override
  String get upstreamProxyNoAnswer =>
      'Tidak ada balasan melalui proxy ini. Periksa alamat, port, dan info masuknya.';

  @override
  String get warpMode => 'Mode WARP';

  @override
  String get warpModeAuto => 'Otomatis';

  @override
  String get warpModeAutoHint =>
      'Terhubung langsung ke Mozilla dulu, lalu lewat WARP jika gagal.';

  @override
  String get warpModeAlways => 'Selalu lewat WARP';

  @override
  String get warpModeAlwaysHint => 'Koneksi ke Mozilla selalu lewat WARP.';

  @override
  String get warpModeOnly => 'Hanya WARP';

  @override
  String get warpModeOnlyHint => 'Mozilla dilewati dan semuanya lewat WARP.';

  @override
  String get warpModeOff => 'Mati';

  @override
  String get warpModeOffHint => 'WARP tidak dipakai.';

  @override
  String get failWarpGaveUp => 'WARP gagal tersambung. Coba lagi.';

  @override
  String get resetSettings => 'Atur ulang pengaturan';

  @override
  String get resetSettingsText => 'Yakin ingin kembali ke pengaturan bawaan?';

  @override
  String get reset => 'Atur ulang';

  @override
  String get resetSettingsDone => 'Pengaturan diatur ulang';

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
  String get psiphonRoute => 'Rute';

  @override
  String get psiphonRoutePsiphon => 'Psiphon';

  @override
  String get psiphonRouteWarpPsiphon => 'WARP -> Psiphon';

  @override
  String get psiphonRoutePsiphonWarp => 'Psiphon -> WARP';

  @override
  String get psiphonStartCountry => 'Negara awal Psiphon';

  @override
  String psiphonFinalWarpExit(String country) {
    return 'Keluar akhir WARP: $country';
  }

  @override
  String get psiphonWarpCountryAuto => 'Negara WARP: otomatis';

  @override
  String get psiphonReverseProtocolNote =>
      'Psiphon → WARP memerlukan protokol lapisan MASQUE; dialihkan ke MASQUE.';

  @override
  String get psiphonCountry => 'Negara';

  @override
  String get psiphonAutomaticHint =>
      'Psiphon memilih negara keluar untuk Anda.';

  @override
  String get psiphonCountryUnavailable => 'Tidak tersedia sekarang';

  @override
  String get psiphonExitBadge => 'Keluar';

  @override
  String psiphonActualExit(String country) {
    return 'Keluar sebenarnya: $country';
  }

  @override
  String get psiphonNoCountries => 'Belum ada negara';

  @override
  String get psiphonNoCountriesHint =>
      'Hubungkan sekali dan negara yang tersedia akan muncul di sini.';

  @override
  String get psiphonProtocol => 'Protokol';

  @override
  String get psiphonConnect => 'Hubungkan';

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
  String get psiphonDisconnect => 'Putuskan';

  @override
  String get psiphonAdvanced => 'Pengaturan lanjutan';

  @override
  String get psiphonUdpNote =>
      'Di rute Psiphon hanya DNS yang memakai UDP; UDP lain (panggilan, game, QUIC) diblokir dan tidak pernah dikirim langsung.';

  @override
  String get psiphonErrorBusy => 'Operasi Psiphon lain sudah berjalan.';

  @override
  String get psiphonErrorConnected => 'Putuskan koneksi sebelum tindakan ini.';

  @override
  String get psiphonErrorEngineMissing =>
      'Mesin Psiphon tidak ada di build ini.';

  @override
  String get psiphonErrorConfig => 'Konfigurasi Psiphon tidak tersedia.';

  @override
  String get psiphonErrorProbe =>
      'Koneksi tidak membawa lalu lintas. Coba negara atau protokol lain.';

  @override
  String get psiphonErrorStart => 'Mesin koneksi tidak dapat dimulai.';

  @override
  String get psiphonErrorGeneric => 'Terjadi kesalahan. Coba lagi.';

  @override
  String get psiphonPencilCommon => 'Umum';

  @override
  String get psiphonPencilScan => 'Mode pemindaian';

  @override
  String get psiphonScanTurbo => 'Turbo';

  @override
  String get psiphonValueBalanced => 'Seimbang';

  @override
  String get psiphonScanThorough => 'Menyeluruh';

  @override
  String get psiphonScanVerified => 'Terverifikasi';

  @override
  String get psiphonScanIronclad => 'Ironclad';

  @override
  String get psiphonPencilObfuscation => 'Obfuskasi';

  @override
  String get psiphonValueAuto => 'Otomatis';

  @override
  String get psiphonValueOff => 'Mati';

  @override
  String get psiphonObfuscationLight => 'Ringan';

  @override
  String get psiphonObfuscationFirewall => 'Firewall';

  @override
  String get psiphonObfuscationGfw => 'GFW';

  @override
  String get psiphonObfuscationAggressive => 'Agresif';

  @override
  String get psiphonPencilIpVersion => 'Versi IP';

  @override
  String get psiphonIpBoth => 'IPv4 + IPv6';

  @override
  String get psiphonPencilDns => 'DNS di dalam tunnel';

  @override
  String get psiphonPencilDnsHint =>
      'Hingga 4 alamat IP, dipisahkan koma. Kosong: bawaan.';

  @override
  String get psiphonPencilExitCountry => 'Negara keluar WARP';

  @override
  String get psiphonPencilExitHint => 'Negara keluar WARP dipilih otomatis.';

  @override
  String get psiphonPencilQuickReconnect => 'Sambung ulang cepat';

  @override
  String get psiphonPencilQuickReconnectHint =>
      'Sambung ulang dengan cepat setelah terputus.';

  @override
  String get psiphonPencilReconnectDelay => 'Penundaan sambung ulang (detik)';

  @override
  String get psiphonPencilZeroDefault => '0 atau kosong: bawaan.';

  @override
  String get psiphonPencilTransport => 'Transport';

  @override
  String get psiphonPencilEndpoint => 'Endpoint';

  @override
  String get psiphonPencilOuterEndpoint => 'Endpoint luar';

  @override
  String get psiphonPencilInnerEndpoint => 'Endpoint dalam';

  @override
  String get psiphonPencilEndpointHint => 'IP:port. Kosong: otomatis.';

  @override
  String get psiphonPencilSni => 'SNI';

  @override
  String get psiphonPencilSniHint => 'Preset atau nama host, mis. example.com.';

  @override
  String get psiphonPencilFragment => 'Fragmentasi TLS';

  @override
  String get psiphonPencilFragmentSize => 'Ukuran fragmen (byte)';

  @override
  String get psiphonPencilFragmentDelay => 'Penundaan fragmen (ms)';

  @override
  String get psiphonPencilEch => 'ECH';

  @override
  String get psiphonPencilOpener => 'Opener';

  @override
  String get psiphonPencilKeepalive => 'Keepalive (detik)';

  @override
  String get psiphonPencilNat64 => 'NAT64';

  @override
  String get psiphonPencilNat64Custom => 'Daftar negara';

  @override
  String get psiphonPencilNat64Hint =>
      'Kode negara dipisahkan koma, mis. DE, NL.';

  @override
  String get psiphonPencilConnection => 'Koneksi';

  @override
  String get psiphonConnectionCdn => 'CDN';

  @override
  String get psiphonConnectionDirect => 'Langsung';

  @override
  String get psiphonPencilCdnSets => 'Set CDN';

  @override
  String get psiphonPencilCdnHint => 'Pilih setidaknya satu.';

  @override
  String get psiphonPencilReadyTimeout => 'Batas waktu siap (detik)';

  @override
  String get psiphonPencilReadyTimeoutHint => '10 hingga 600. Bawaan: 180.';

  @override
  String psiphonPencilResetProtocol(String protocol) {
    return 'Atur ulang $protocol';
  }

  @override
  String get psiphonPencilResetAll => 'Atur ulang semua pengaturan lanjutan';

  @override
  String get psiphonPencilResetProtocolBody =>
      'Pengaturan lanjutan protokol ini kembali ke bawaan. Tidak ada yang disimpan sampai kamu mengetuk Simpan.';

  @override
  String get psiphonPencilResetAllBody =>
      'Semua pengaturan lanjutan kembali ke bawaan. Rute, protokol, dan negara tetap. Tidak ada yang disimpan sampai kamu mengetuk Simpan.';

  @override
  String get psiphonPencilSaved => 'Pengaturan lanjutan disimpan.';

  @override
  String get psiphonPencilSavedLive =>
      'Disimpan dan diterapkan. Pengaturan baru melewatkan trafik, jadi tetap dipakai.';

  @override
  String get psiphonPencilRolledBack =>
      'Pengaturan sebelumnya masih digunakan.';

  @override
  String get psiphonPencilErrorDns =>
      'Masukkan hingga 4 alamat IP DNS yang valid.';

  @override
  String get psiphonPencilErrorReconnectDelay =>
      'Penundaan sambung ulang harus 0 hingga 120 detik.';

  @override
  String get psiphonPencilErrorEndpoint =>
      'Masukkan endpoint sebagai IP:port, atau kosongkan.';

  @override
  String get psiphonPencilErrorEndpointsDiffer =>
      'Endpoint luar dan dalam harus berbeda.';

  @override
  String get psiphonPencilErrorSni =>
      'Masukkan preset atau nama host yang valid untuk SNI.';

  @override
  String get psiphonPencilErrorFragmentSize =>
      'Ukuran fragmen harus 0 hingga 512.';

  @override
  String get psiphonPencilErrorFragmentDelay =>
      'Penundaan fragmen harus 0 hingga 1000 ms.';

  @override
  String get psiphonPencilErrorKeepalive =>
      'Keepalive harus 0 hingga 120 detik.';

  @override
  String get psiphonPencilErrorNat64 =>
      'Masukkan kode negara dipisahkan koma, mis. DE, NL.';

  @override
  String get psiphonPencilErrorCdnSets => 'Pilih setidaknya satu set CDN.';

  @override
  String get psiphonPencilErrorReadyTimeout =>
      'Batas waktu siap harus 10 hingga 600 detik.';

  @override
  String get psiphonErrorInvalidSettings =>
      'Beberapa pengaturan tidak valid. Periksa dan coba lagi.';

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
      'Mesin memindai endpoint terbaik sendiri dan menyimpannya secara otomatis. Ini bisa memakan waktu beberapa menit.';

  @override
  String get psiphonScanStart => 'Start scan';

  @override
  String get psiphonScanCancel => 'Cancel scan';

  @override
  String psiphonScanRunning(String elapsed) {
    return 'Memindai… $elapsed';
  }

  @override
  String psiphonScanFound(String elapsed) {
    return 'Endpoint ditemukan dan disimpan ($elapsed).';
  }

  @override
  String psiphonScanNotFound(String elapsed) {
    return 'Tidak ada endpoint ditemukan ($elapsed). Endpoint sebelumnya tetap dipakai.';
  }

  @override
  String get psiphonScanCancelled =>
      'Pemindaian dibatalkan. Endpoint sebelumnya tetap dipakai.';

  @override
  String get psiphonScanFailed => 'The scan could not finish.';

  @override
  String get psiphonActionsDisconnectedOnly =>
      'Disconnect before using these actions.';

  @override
  String get psiphonCatalogConfig => 'Konfigurasi';

  @override
  String get psiphonCatalogHint =>
      'Disediakan oleh layanan Anda. Perubahan Anda disimpan terpisah untuk setiap konfigurasi.';

  @override
  String get psiphonCatalogEdited => 'Diedit';

  @override
  String get psiphonCatalogResetProtocolBody =>
      'Pengaturan protokol ini kembali ke konfigurasi yang disediakan. Tidak ada yang disimpan sampai Anda mengetuk Simpan.';

  @override
  String get psiphonCatalogResetAllBody =>
      'Semua pengaturan kembali ke konfigurasi yang disediakan, termasuk rute, protokol, dan negara. Tidak ada yang disimpan sampai Anda mengetuk Simpan.';

  @override
  String get psiphonSettings => 'Pengaturan Psiphon';

  @override
  String psiphonConnectedTo(String country) {
    return 'Terhubung ke $country';
  }

  @override
  String get psiphonCountryWarpOnly => 'Tidak digunakan pada rute khusus WARP.';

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
