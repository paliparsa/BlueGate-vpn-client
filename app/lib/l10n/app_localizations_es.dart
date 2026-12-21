// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'BlueGate VPN';

  @override
  String get navOverview => 'Resumen';

  @override
  String get navAccounts => 'Cuentas';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get stateConnected => 'Conectado';

  @override
  String get stateConnecting => 'Conectando…';

  @override
  String get stateDisconnecting => 'Desconectando…';

  @override
  String get stateWaiting => 'En espera';

  @override
  String get waitingForAccount =>
      'Agregue una Firefox Account en la página Cuentas para conectarse.';

  @override
  String get waitingForEnabledAccount =>
      'Todas las cuentas están desactivadas. Active una en la página Cuentas.';

  @override
  String get stateError => 'Error';

  @override
  String get stateUnknown => 'Desconocido';

  @override
  String get restartProxy => 'Reiniciar el proxy';

  @override
  String copied(String value) {
    return 'Copiado: $value';
  }

  @override
  String get activeAccount => 'Cuenta activa';

  @override
  String get noActiveAccount => 'Sin cuenta activa';

  @override
  String get quotaNotRead => 'Uso de datos aún sin consultar';

  @override
  String get unlimited => 'Ilimitado';

  @override
  String usedOf(String used, String limit) {
    return '$used de $limit usados';
  }

  @override
  String resets(String date) {
    return 'se reinicia el $date';
  }

  @override
  String switchAt(int percent) {
    return 'Cambia de cuenta al $percent %';
  }

  @override
  String get publicIp => 'IP pública';

  @override
  String get testConnection => 'Probar conexión';

  @override
  String get testing => 'Probando…';

  @override
  String get testFailed => 'Falló';

  @override
  String milliseconds(int value) {
    return '$value ms';
  }

  @override
  String get justNow => 'ahora mismo';

  @override
  String minutesAgo(int n) {
    return 'hace $n min';
  }

  @override
  String hoursAgo(int n) {
    return 'hace $n h';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count días',
      one: 'hace 1 día',
    );
    return '$_temp0';
  }

  @override
  String atTime(String time) {
    return 'a las $time';
  }

  @override
  String durationDays(int d, int h) {
    return '$d d $h h';
  }

  @override
  String durationHours(int h, int m) {
    return '$h h $m min';
  }

  @override
  String durationMinutes(int m, int s) {
    return '$m min $s s';
  }

  @override
  String durationSeconds(int s) {
    return '$s s';
  }

  @override
  String accountsGuide(String size) {
    return 'Cada Firefox Account tiene $size de datos al mes. Puede agregar varias: cuando una se agota, la aplicación pasa sola a la siguiente.';
  }

  @override
  String get accountsGuideUnlimited =>
      'Las cuentas de Firefox tienen datos ilimitados en este momento.';

  @override
  String accountsOrderNote(int percent) {
    return 'En el orden de esta lista: cada una hasta el $percent %, la última hasta agotar sus datos.';
  }

  @override
  String get addAccount => 'Agregar cuenta';

  @override
  String lowQuotaNotice(String size) {
    return 'Los datos de esta cuenta se están agotando. Agregue otra cuenta para tener $size más.';
  }

  @override
  String get noAccounts => 'Aún no hay cuentas';

  @override
  String get noAccountsHint => 'Agregue una Firefox Account para conectarse.';

  @override
  String get delayTestFailed =>
      'No se pudo medir el retraso de los servidores. Revise su internet.';

  @override
  String get delayFromLastTest => 'De la prueba anterior';

  @override
  String get createAccountTitle => '¿No tiene una Firefox Account?';

  @override
  String get createAccountHint =>
      'Cree una gratis en accounts.firefox.com, vuelva aquí y pulse Agregar cuenta.';

  @override
  String get moveUp => 'Subir';

  @override
  String get moveDown => 'Bajar';

  @override
  String get statusActive => 'Activa';

  @override
  String get statusReady => 'Lista';

  @override
  String get statusNeedsSignIn => 'Requiere iniciar sesión';

  @override
  String get statusReserved => 'Reservada';

  @override
  String get statusUnavailable => 'No disponible';

  @override
  String statusUnavailableUntil(String date) {
    return 'No disponible hasta $date';
  }

  @override
  String get statusDisabled => 'Desactivada';

  @override
  String get statusEnabled => 'Activada';

  @override
  String get useNow => 'Usar ahora';

  @override
  String get signInAgain => 'Volver a iniciar sesión';

  @override
  String reasonQuotaThreshold(int percent) {
    return 'Esta cuenta usó el $percent % de sus datos, así que la siguiente tomó el relevo.';
  }

  @override
  String get reasonQuotaExhausted =>
      'Los datos de este mes se agotaron; se vuelve a usar tras el reinicio mensual.';

  @override
  String get reasonSignInRequired =>
      'Inicie sesión de nuevo para usar esta cuenta.';

  @override
  String get reasonSignInConfirm =>
      'Mozilla pide confirmar el inicio de sesión: pulse «Volver a iniciar sesión» (solo hace falta el código).';

  @override
  String reasonSignInFailed(String detail) {
    return 'El inicio de sesión automático falló ($detail). Inicie sesión de nuevo.';
  }

  @override
  String reasonSignInWait(String time) {
    return 'El último inicio de sesión automático dejó de funcionar al poco tiempo; el próximo intento es a las $time.';
  }

  @override
  String reasonSignInRetry(String detail, String time) {
    return 'El inicio de sesión automático no terminó ($detail); se reintentará a las $time.';
  }

  @override
  String get reasonNotEntitled =>
      'Mozilla rechazó esta cuenta; se reintentará más tarde.';

  @override
  String get more => 'Más';

  @override
  String get refreshQuota => 'Actualizar uso de datos';

  @override
  String get remove => 'Quitar';

  @override
  String get removeTitle => '¿Quitar la cuenta?';

  @override
  String removeBody(String name) {
    return '$name y su inicio de sesión guardado se quitarán de este equipo. Puede agregarla de nuevo más tarde.';
  }

  @override
  String get unlimitedQuota => 'Datos ilimitados';

  @override
  String get signInTitle => 'Iniciar sesión';

  @override
  String get signInIntro => 'Inicie sesión con una Firefox Account.';

  @override
  String get email => 'Correo electrónico';

  @override
  String get emailInvalid => 'Ingrese el correo de la cuenta';

  @override
  String get password => 'Contraseña';

  @override
  String get passwordEmpty => 'Ingrese la contraseña';

  @override
  String get show => 'Mostrar';

  @override
  String get hide => 'Ocultar';

  @override
  String get signIn => 'Iniciar sesión';

  @override
  String get continueLabel => 'Continuar';

  @override
  String get done => 'Listo';

  @override
  String get close => 'Cerrar';

  @override
  String get noBrowserTitle => 'No hay navegador en este dispositivo';

  @override
  String get noBrowserText =>
      'Abra esta dirección en su teléfono o computadora:';

  @override
  String get cancel => 'Cancelar';

  @override
  String get back => 'Back';

  @override
  String get tryAgain => 'Reintentar';

  @override
  String get signingIn => 'Iniciando sesión…';

  @override
  String get accountReady => 'Cuenta lista';

  @override
  String get accountReadyHint => 'Se agregó al final de la lista de cuentas.';

  @override
  String get captchaLabel => 'Caracteres de la imagen';

  @override
  String get codeLabel => 'Código';

  @override
  String get captchaBroken => 'No se pudo mostrar la imagen CAPTCHA.';

  @override
  String stepEmailCode(String email) {
    return 'Mozilla envió un código a $email. Ingréselo aquí.';
  }

  @override
  String get stepTotp => 'Ingrese el código de su app de autenticación.';

  @override
  String stepUnblockCode(String email) {
    return 'Mozilla considera inusual este inicio de sesión y envió un código de desbloqueo a $email. Ingréselo aquí.';
  }

  @override
  String get stepCaptcha => 'Escriba los caracteres de la imagen.';

  @override
  String stepEmailLink(String email) {
    return 'Abra el enlace de confirmación que Mozilla envió a $email. El proceso continuará automáticamente.';
  }

  @override
  String get signInFailed => 'No se añadió la cuenta.';

  @override
  String get signInCancelled => 'Inicio de sesión cancelado.';

  @override
  String get signInNoAccount =>
      'No existe ninguna Firefox Account con este correo.';

  @override
  String get signInNoAccountHint =>
      'Revise el correo, o cree con él una Firefox Account gratuita en el sitio de Mozilla, confírmela desde su bandeja de entrada y luego añádala aquí.';

  @override
  String get createAccountButton => 'Crear una Firefox Account';

  @override
  String get signInWrongPassword => 'Contraseña incorrecta.';

  @override
  String get signInNoPassword =>
      'Esta cuenta no tiene contraseña: se creó iniciando sesión con Google o Apple. Establezca una contraseña y luego inicie sesión aquí con ella.';

  @override
  String get setPasswordButton => 'Establecer contraseña';

  @override
  String get signInTooManyAttempts =>
      'Demasiados intentos. Espere un rato y vuelva a intentarlo.';

  @override
  String get signInUnblockRejected =>
      'No se aceptó el código de desbloqueo. Use el código del correo más reciente de Mozilla.';

  @override
  String get signInWrongCode =>
      'Código incorrecto o caducado. Use el código del correo más reciente de Mozilla; un código anterior deja de funcionar al enviarse uno nuevo.';

  @override
  String get signInWrongTotp =>
      'Código incorrecto. Ingrese el código que muestra ahora la app de autenticación.';

  @override
  String get signInTooManyCodes =>
      'Demasiados códigos incorrectos. Vuelva a iniciar sesión desde el principio.';

  @override
  String get signInTimedOut =>
      'El inicio de sesión tardó demasiado. Vuelva a empezar.';

  @override
  String get signInNetwork =>
      'No se pudo conectar con Mozilla. Revise su internet y vuelva a intentarlo.';

  @override
  String get signInDns =>
      'El DNS no respondió. Active el DNS del sistema en Ajustes, o restablezca los ajustes.';

  @override
  String get coreConnecting => 'Conectando al núcleo…';

  @override
  String get coreLost => 'Se perdió la conexión con el núcleo. Reintentando…';

  @override
  String get cantReachCore => 'No se puede contactar al núcleo';

  @override
  String get startingCore => 'Iniciando el núcleo…';

  @override
  String get retry => 'Reintentar';

  @override
  String errNoCore(String path) {
    return 'No se encontró el programa del núcleo junto a la app ($path).';
  }

  @override
  String errCoreExited(String detail) {
    return 'El núcleo se detuvo: $detail';
  }

  @override
  String get errNotAnswering => 'El núcleo no responde.';

  @override
  String get errRefused =>
      'El núcleo rechazó la app; puede que pertenezca a otra copia.';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsNoMatch => 'No hay coincidencias';

  @override
  String get sectionGeneral => 'General';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Predeterminado del sistema';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get closeBehavior => 'Al cerrar la ventana';

  @override
  String get closeAsk => 'Preguntar siempre';

  @override
  String get closeTray => 'Minimizar a la bandeja';

  @override
  String get closeQuit => 'Salir de la app';

  @override
  String get sectionConnection => 'Conexión';

  @override
  String get localProxy => 'Proxy local';

  @override
  String get systemProxy => 'Proxy del sistema';

  @override
  String get sectionRouting => 'Enrutamiento';

  @override
  String get routingDirect => 'Conexión directa para sitios locales';

  @override
  String get routingDirectHint =>
      'Los sitios e IP del país elegido no pasan por la VPN: abren más rápido y ahorran datos.';

  @override
  String get region => 'País';

  @override
  String get regionIr => 'Irán';

  @override
  String get regionCn => 'China';

  @override
  String get regionRu => 'Rusia';

  @override
  String get regionAf => 'Afganistán';

  @override
  String get regionTr => 'Turquía';

  @override
  String get regionId => 'Indonesia';

  @override
  String get regionBr => 'Brasil';

  @override
  String get regionNone => 'Ninguno';

  @override
  String get saved => 'Guardado';

  @override
  String get dataFolder => 'Carpeta de datos';

  @override
  String get openFolder => 'Abrir carpeta';

  @override
  String get unofficialNote =>
      'Cliente no oficial. Sin afiliación con Mozilla.';

  @override
  String get closeTitle => '¿Cerrar la ventana?';

  @override
  String get closeBody =>
      'Si la minimiza a la bandeja, la VPN sigue conectada. Si sale, se desconecta.';

  @override
  String get rememberChoice => 'Recordar mi elección';

  @override
  String get minimizeToTray => 'Minimizar a la bandeja';

  @override
  String get quit => 'Salir';

  @override
  String get trayOpen => 'Abrir';

  @override
  String get trayQuit => 'Salir';

  @override
  String get trayProxyOnly => 'Solo servicio proxy';

  @override
  String get traySetSystemProxy => 'Configurar proxy del sistema';

  @override
  String errPortInUse(String port) {
    return 'Otro programa usa el puerto $port, por lo que la app no puede contactar a su núcleo.';
  }

  @override
  String proxyPortInUse(String port) {
    return 'Otro programa usa el puerto $port, por lo que el proxy no puede iniciarse.';
  }

  @override
  String get changePort => 'Cambiar puerto';

  @override
  String get portDialogTitle => 'Elija un puerto';

  @override
  String portDialogBody(String port) {
    return 'El puerto $port está ocupado. Abajo se sugiere un puerto libre; puede escribir otro.';
  }

  @override
  String get portChangeBody =>
      'Las aplicaciones se conectan a este puerto. Elija uno entre 1024 y 65535.';

  @override
  String get portLabel => 'Puerto';

  @override
  String get portInvalid => 'Ingrese un puerto entre 1024 y 65535';

  @override
  String get portBusy => 'Este puerto también está en uso';

  @override
  String get portInUse => 'Otro programa usa este puerto';

  @override
  String get save => 'Guardar';

  @override
  String get proxyPort => 'Puerto del proxy';

  @override
  String get appPort => 'Puerto de la app';

  @override
  String get welcomeTitle => 'Bienvenido';

  @override
  String get welcomeBody =>
      'Elija su idioma y su país. Los sitios de su país se abren directamente, sin la VPN: cargan más rápido y ahorran datos.';

  @override
  String get start => 'Comenzar';

  @override
  String routingSuggestTitle(String country) {
    return '¿Conexión directa para $country?';
  }

  @override
  String routingSuggestBody(String country) {
    return 'Los sitios e IP de $country se abrirían directamente, sin la VPN. Puede cambiarlo en Enrutamiento.';
  }

  @override
  String get yes => 'Sí';

  @override
  String get notNow => 'Ahora no';

  @override
  String get navServers => 'Servidores';

  @override
  String get navLogs => 'Registros';

  @override
  String get realDelay => 'Latencia real';

  @override
  String noticePort(String port) {
    return 'El proxy de Mozilla no se conecta al puerto $port. Solo los puertos 80, 443, 8080 y 8443 pasan por la VPN.';
  }

  @override
  String get noticeCommand =>
      'Este tipo de conexión no es compatible con la VPN.';

  @override
  String noticeTimes(int count, String time) {
    return '$count veces, la última $time';
  }

  @override
  String get dismiss => 'Descartar';

  @override
  String get modeRecommended => 'Recomendada';

  @override
  String get modeFastest => 'La más rápida';

  @override
  String get modeRecommendedHint => 'Mozilla elige la ubicación por usted.';

  @override
  String get modeFastestHint =>
      'La ubicación con menor latencia en cada conexión.';

  @override
  String get testDelay => 'Medir latencia real';

  @override
  String get testingDelay => 'Probando… puede tardar un minuto';

  @override
  String get search => 'Buscar';

  @override
  String get noAnswer => 'Sin respuesta';

  @override
  String get noLocationAnswered =>
      'Los servidores están bloqueados en este internet. Pulse el botón de conectar en la página principal; la app encontrará sola un camino para evitar el bloqueo. Después vuelva a probar.';

  @override
  String get dataUsage => 'Uso de datos';

  @override
  String get usageToday => 'Hoy';

  @override
  String get usageYesterday => 'Ayer';

  @override
  String get usageNone => 'Todavía no se ha usado nada.';

  @override
  String get usageDown => 'Descarga';

  @override
  String get usageUp => 'Subida';

  @override
  String get usageVpn => 'Tráfico VPN';

  @override
  String get usageDirect => 'Tráfico directo';

  @override
  String get usageReset => 'Restablecer el uso de datos';

  @override
  String get usageResetTitle => 'Restablecer el uso de datos';

  @override
  String get usageResetBody =>
      'Se borrarán las estadísticas de uso de todos los días y no se podrá deshacer.';

  @override
  String get usageResetConfirm => 'Restablecer';

  @override
  String get usageTotal => 'Total';

  @override
  String get usageAll => 'Todo';

  @override
  String get usageWeek => 'Últimos 7 días';

  @override
  String get usageMonth => 'Últimos 30 días';

  @override
  String usagePage(int page, int pages) {
    return 'Página $page de $pages';
  }

  @override
  String get usageNewer => 'Días más recientes';

  @override
  String get usageOlder => 'Días anteriores';

  @override
  String delayProgress(int done, int total) {
    return '$done de $total probados';
  }

  @override
  String get stopDelayTest => 'Detener';

  @override
  String testedAgo(String ago) {
    return 'Probado $ago';
  }

  @override
  String delaySummary(int answered, int total) {
    return '$answered de $total respondieron';
  }

  @override
  String get noServers =>
      'Aún no hay servidores. Aparecerán cuando el núcleo contacte a Mozilla.';

  @override
  String get levelAll => 'Todos';

  @override
  String get filter => 'Filtrar';

  @override
  String get follow => 'Desplazamiento automático';

  @override
  String get clear => 'Borrar';

  @override
  String get copyAll => 'Copiar';

  @override
  String get logsCopied => 'Registros copiados';

  @override
  String get noLogs => 'Aún no hay líneas de registro.';

  @override
  String get sectionAccounts => 'Cambio automático de cuenta';

  @override
  String get switchThreshold => 'Cambiar de cuenta al';

  @override
  String get switchThresholdHint =>
      'La siguiente cuenta toma el relevo cuando se consume este porcentaje de los datos.';

  @override
  String get signInMethod => 'Método de inicio de sesión';

  @override
  String get signInMethodBrowser => 'Iniciar sesión con el navegador';

  @override
  String get signInMethodApi => 'Iniciar sesión directamente';

  @override
  String get browserSignInBroken =>
      'No se pudo abrir la página de inicio de sesión.';

  @override
  String get browserSignInBlocked =>
      'Mozilla no completó el último paso para añadir la cuenta (HTTP 406).';

  @override
  String get browserSignInFallback => 'Iniciar sesión con correo y contraseña';

  @override
  String get backupExport => 'Guardar copia de seguridad';

  @override
  String get backupImport => 'Importar copia de seguridad';

  @override
  String backupSaved(String name) {
    return 'Guardado: $name';
  }

  @override
  String get backupImportTitle => '¿Agregar estas cuentas?';

  @override
  String get backupAccountExists =>
      'Ya agregada; tomará el inicio de sesión del archivo';

  @override
  String get backupImportAction => 'Agregar';

  @override
  String backupImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cuentas agregadas',
      one: '1 cuenta agregada',
    );
    return '$_temp0';
  }

  @override
  String get sectionDns => 'DNS';

  @override
  String get dnsPreset => 'Servidores DNS';

  @override
  String get dnsSystem => 'Sistema';

  @override
  String get dnsAuto => 'Automático (Cloudflare, Google, Quad9)';

  @override
  String get dnsCustom => 'Personalizado';

  @override
  String get dnsCustomHint =>
      'Uno por línea: https://…/dns-query, tls://… o una dirección IP.';

  @override
  String get dnsFallback => 'Usar el DNS del sistema como respaldo';

  @override
  String get testDns => 'Probar DNS';

  @override
  String get transport => 'Protocolo';

  @override
  String get transportH3 => 'HTTP/3 (QUIC)';

  @override
  String get ipVersion => 'Versión de IP';

  @override
  String get ipVersionAuto => 'Automático (IPv4 primero, luego IPv6)';

  @override
  String get ipVersionDual => 'Ambos a la vez (dual-stack)';

  @override
  String get ipVersionV6First => 'IPv6 primero, luego IPv4';

  @override
  String get ipVersionV4 => 'Solo IPv4';

  @override
  String get ipVersionV6 => 'Solo IPv6';

  @override
  String get tunMtu => 'MTU';

  @override
  String get tunMtuHint =>
      'Tamaño de paquete de la interfaz VPN, de 1280 a 9000. Vacío: automático.';

  @override
  String get tunMtuInvalid => 'Un número de 1280 a 9000, o vacío';

  @override
  String get transportH2 => 'HTTP/2 (TCP)';

  @override
  String get transportH1 => 'HTTP/1.1 (TLS)';

  @override
  String get directRules => 'Directo';

  @override
  String get directRulesHint =>
      'Los sitios y direcciones de esta lista se abren sin la VPN, directamente con tu propia conexión. Las reglas del país elegido ya están aquí: añade, cambia o quita líneas. Elegir otro país las reemplaza por las suyas.';

  @override
  String get restoreRegionRules => 'Restaurar las reglas del país';

  @override
  String get blockRules => 'Bloquear';

  @override
  String get blockRulesHint =>
      'Los sitios y direcciones de esta lista no se abren en absoluto, ni directamente ni a través de la VPN: para anuncios o sitios que nunca quieres abrir.';

  @override
  String get rulesTitle => 'Reglas';

  @override
  String get ruleSyntaxTitle => 'Cómo escribir una regla';

  @override
  String get resolveDomains => 'Aplicar reglas de IP a dominios';

  @override
  String get routingLists => 'Archivos geo';

  @override
  String get listSource => 'Origen de las listas';

  @override
  String get listSourceCustom => 'Manual';

  @override
  String listsUpdatedAgo(String ago) {
    return 'Actualizado $ago';
  }

  @override
  String get updateLists => 'Actualizar los archivos geo';

  @override
  String get listsUpdated => 'Los archivos geo se actualizaron.';

  @override
  String get testDestination => 'Comprobar la ruta de un sitio';

  @override
  String get destinationHint => 'Un nombre, una dirección o una URL';

  @override
  String get check => 'Comprobar';

  @override
  String get routeDirect => 'Conexión directa';

  @override
  String get routeProxy => 'Pasa por la VPN';

  @override
  String get routeBlock => 'Bloqueado';

  @override
  String ruleMatched(String rule) {
    return 'Regla: $rule';
  }

  @override
  String get portRefusedNote =>
      'El proxy de Mozilla no se conecta a este puerto.';

  @override
  String get sectionAdvanced => 'Avanzado';

  @override
  String get tlsFragment => 'Fragmentación TLS';

  @override
  String get tlsFragmentAuto => 'Automático';

  @override
  String get tlsFragmentAutoHint =>
      'Prueba otros métodos si falla la conexión normal.';

  @override
  String get tlsFragmentOff => 'Desactivado';

  @override
  String get tlsFragmentFirstByte => 'Primer byte';

  @override
  String get tlsFragmentSni => 'Nombre del servidor (SNI)';

  @override
  String get tlsFragmentFirstByteHint =>
      'Divide el encabezado TLS en el primer byte (0x16)';

  @override
  String get tlsFragmentSniHint =>
      'Divide el nombre del servidor (SNI) en varios paquetes TCP';

  @override
  String get tlsFragmentRecord => 'Registro TLS';

  @override
  String get tlsFragmentRecordHint =>
      'Divide el nombre del servidor (SNI) en dos registros TLS';

  @override
  String get tlsFragmentOffHint => 'Conexión TLS normal';

  @override
  String get sectionBypass => 'Mozilla settings';

  @override
  String get sharedRelay => 'Relé compartido';

  @override
  String get sharedRelayHint =>
      'Usar los relés compartidos de la aplicación si Mozilla bloquea tu región. Un relé personal activado tiene prioridad.';

  @override
  String get personalRelay => 'Relé personal';

  @override
  String get apiRelay => 'Servidor de retransmisión';

  @override
  String get apiRelayUse => 'Usar el servidor de retransmisión';

  @override
  String get apiRelayHint =>
      'Su propio Cloudflare Worker, o relay.php en su propio alojamiento.\nSolo se usa cuando Mozilla no responde directamente: el inicio de sesión, las cuentas y la lista de servidores pasan por él, no el tráfico de la VPN.';

  @override
  String get upstreamProxy => 'Proxy ascendente';

  @override
  String get upstreamProxyOn => 'Proxy ascendente activado';

  @override
  String get upstreamProxyAddress => 'Dirección del proxy';

  @override
  String get upstreamProxyPort => 'Puerto';

  @override
  String get upstreamProxyHint =>
      'La conexión con Mozilla pasa por este proxy, para redes que bloquean o ralentizan Mozilla.\nSi el proxy se ejecuta en este dispositivo, déjelo fuera de la VPN.';

  @override
  String get upstreamProxyInvalid =>
      'Introduzca la dirección del proxy, como 127.0.0.1.';

  @override
  String get upstreamProxyInvalidPort => 'Introduzca un puerto del 1 al 65535.';

  @override
  String get upstreamProxyOwn =>
      'Ese es el proxy de esta misma aplicación. Introduzca otro.';

  @override
  String get apiRelayInvalid => 'Debe ser una dirección https://.';

  @override
  String get listenAddress => 'Acceso al proxy';

  @override
  String get listenLocal => '127.0.0.1 · solo este dispositivo';

  @override
  String get listenAll => '0.0.0.0 · todas las redes (LAN)';

  @override
  String get proxyUsername => 'Usuario del proxy';

  @override
  String get proxyPassword => 'Contraseña del proxy';

  @override
  String get proxyLoginHint =>
      'Las apps deberán usar este usuario y contraseña. Deje ambos vacíos para no pedirlos.';

  @override
  String get loginBothOrNone => 'Complete ambos o deje ambos vacíos.';

  @override
  String get proxyLogin => 'Usuario y contraseña del proxy';

  @override
  String get idleSleep => 'Suspender tras inactividad';

  @override
  String get sleepNever => 'Nunca';

  @override
  String sleepMinutes(int count) {
    return '$count minutos';
  }

  @override
  String get sleepHour => '1 hora';

  @override
  String get showPublicIp => 'Mostrar la IP pública';

  @override
  String get speedInNotification => 'Mostrar la velocidad en la notificación';

  @override
  String get showAppModeSwitch => 'Cambio rápido de modo VPN';

  @override
  String get liveTraffic => 'Velocidad actual';

  @override
  String get totalTraffic => 'Tráfico total';

  @override
  String get verboseLogs => 'Registros detallados';

  @override
  String get webDashboard => 'Panel web';

  @override
  String get webDashboardOpen => 'Abrir';

  @override
  String get webDashboardHint => 'Ajustes avanzados y más herramientas';

  @override
  String numberInvalid(int min, int max) {
    return 'Ingrese un número entre $min y $max';
  }

  @override
  String get notifySwitchedTitle => 'Se cambió de cuenta';

  @override
  String notifySwitchedBody(String name) {
    return 'Ahora se usa $name.';
  }

  @override
  String get notifySignInTitle => 'Se requiere iniciar sesión';

  @override
  String get notifySignInBody =>
      'Una cuenta necesita volver a iniciar sesión. Vaya a la página Cuentas.';

  @override
  String get navAbout => 'Acerca de';

  @override
  String get appVersionLabel => 'Versión de la app';

  @override
  String get coreVersionLabel => 'Versión del núcleo';

  @override
  String get checkUpdates => 'Buscar actualizaciones';

  @override
  String get checkingUpdates => 'Buscando…';

  @override
  String get upToDate => 'Tiene la última versión.';

  @override
  String updateAvailable(String version) {
    return 'La versión $version está disponible.';
  }

  @override
  String updateRequired(String version) {
    return 'Actualiza a la versión $version. Esta actualización es necesaria.';
  }

  @override
  String get download => 'Descargar';

  @override
  String updateCheckFailed(String error) {
    return 'No se pudieron buscar actualizaciones: $error';
  }

  @override
  String get updateCheckNoNetwork =>
      'No se pudo conectar con BlueGate. Comprueba tu conexión a internet e inténtalo de nuevo.';

  @override
  String get updateNow => 'Actualizar';

  @override
  String updateDownloading(String version) {
    return 'Descargando la versión $version…';
  }

  @override
  String updateReady(String version) {
    return 'La versión $version está lista para instalarse.';
  }

  @override
  String updateInstalling(String version) {
    return 'Instalando la versión $version. La app se cerrará y se volverá a abrir.';
  }

  @override
  String updateFailed(String version) {
    return 'No se pudo actualizar a la versión $version.';
  }

  @override
  String updateDone(String version) {
    return 'Actualizada a la versión $version.';
  }

  @override
  String updateRolledBack(String version) {
    return 'La actualización a la versión $version no terminó, así que la app volvió a la versión anterior.';
  }

  @override
  String get tapToConnect => 'Haga clic para conectar';

  @override
  String get tapToDisconnect => 'Haga clic para desconectar';

  @override
  String get startOnBoot => 'Iniciar al arrancar';

  @override
  String get connectOnStartup => 'Conectar al arrancar';

  @override
  String get autostartShowsWindow => 'Mostrar la ventana de la app';

  @override
  String get proxyServiceActive => 'Servicio de proxy activo';

  @override
  String get navHome => 'Inicio';

  @override
  String get groupApp => 'App';

  @override
  String get groupNetwork => 'Red';

  @override
  String get stateOff => 'Desconectado';

  @override
  String get tapToConnectPhone => 'Toque para conectar';

  @override
  String get tapToDisconnectPhone => 'Toque para desconectar';

  @override
  String get tapToConnectTv => 'Pulse OK para conectar';

  @override
  String get tapToDisconnectTv => 'Pulse OK para desconectar';

  @override
  String lanAddress(String address) {
    return 'LAN $address';
  }

  @override
  String get recommendedLocation => 'Ubicación recomendada';

  @override
  String dataLeftOf(String limit) {
    return 'de $limit';
  }

  @override
  String get homeLocation => 'Ubicación';

  @override
  String get connectedTo => 'Conectado a';

  @override
  String get vpnNotAllowed =>
      'La VPN necesita su permiso. Toque el botón de nuevo y permítalo.';

  @override
  String get dataUsedTitle => 'Datos usados';

  @override
  String get monthlyData => 'Datos';

  @override
  String get bypassApps => 'Proxy por app';

  @override
  String get appClipboardImport => 'Importar desde el portapapeles';

  @override
  String get appClipboardExport => 'Exportar al portapapeles';

  @override
  String get appClipboardUnavailable => 'No se pudo acceder al portapapeles.';

  @override
  String get appClipboardNoMatches =>
      'Ninguna app instalada coincide con los nombres de paquete del portapapeles.';

  @override
  String get appClipboardMerge => 'Combinar';

  @override
  String get appClipboardReplace => 'Reemplazar';

  @override
  String appClipboardImportPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Coincidencias entre las apps instaladas: $count. ¿Quieres añadirlas a la selección actual o reemplazarla?',
    );
    return '$_temp0';
  }

  @override
  String appClipboardImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Apps importadas: $count.',
    );
    return '$_temp0';
  }

  @override
  String appClipboardExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nombres de paquete copiados: $count.',
    );
    return '$_temp0';
  }

  @override
  String get connectRetrying => 'No se pudo conectar. Revise su internet.';

  @override
  String get failUnreachable =>
      'No se pudo llegar a los servidores de Mozilla. Pruebe con otra conexión a internet.';

  @override
  String get failUpstreamProxy =>
      'No se pudo llegar a Mozilla a través del proxy ascendente. Compruebe que esté en funcionamiento.';

  @override
  String get failInsideVpn => 'Este internet ya pasa por una VPN. Desactívela.';

  @override
  String get failRefused =>
      'El servidor de Mozilla rechazó la conexión. Vuelva a intentarlo en unos minutos.';

  @override
  String get failLocationRefused =>
      'Este país no está disponible para su cuenta. Elija otro país.';

  @override
  String get useRecommendedLocation => 'Usar la ubicación recomendada';

  @override
  String exitMismatch(String exit, String chosen) {
    return 'Eligió $chosen, pero su IP está en $exit.';
  }

  @override
  String get failSignIn =>
      'La sesión de esta cuenta caducó. Vuelva a iniciar sesión en la página Cuentas.';

  @override
  String get failQuota =>
      'Los datos de este mes se agotaron. Añada otra cuenta.';

  @override
  String get failNotEntitled =>
      'Mozilla no permite que esta cuenta use la VPN. Añada otra cuenta.';

  @override
  String get failRegion => 'Mozilla no ofrece su servicio en su país.';

  @override
  String get failServer =>
      'El servicio de Mozilla tiene un problema temporal. La aplicación lo reintentará sola.';

  @override
  String get failNoAccount =>
      'Ninguna cuenta está lista. Abra la página Cuentas.';

  @override
  String get failTestSite =>
      'Conectado al servidor, pero los sitios no abren. Pruebe otro país.';

  @override
  String get failOther => 'No se pudo conectar. Inténtelo de nuevo.';

  @override
  String get failNoInternet =>
      'Sin internet. Revise el Wi-Fi o los datos móviles.';

  @override
  String get waitingForNetwork => 'Esperando una conexión a internet…';

  @override
  String proxyStartFailed(String port) {
    return 'El proxy no pudo iniciarse en el puerto $port. Elige otro puerto.';
  }

  @override
  String get connectionSettings => 'Ajustes de conexión';

  @override
  String get appModeExclude => 'Excluir apps seleccionadas';

  @override
  String get appModeInclude => 'Solo apps seleccionadas';

  @override
  String get appModeExcludeHint =>
      'Las apps seleccionadas se conectan directamente, sin la VPN: por ejemplo, apps bancarias que rechazan direcciones extranjeras.';

  @override
  String get appModeIncludeHint =>
      'Solo las apps seleccionadas pasan por la VPN; las demás se conectan directamente.';

  @override
  String get modeAllApps => 'Todas las apps';

  @override
  String get modeAllAppsHint => 'Todas las apps pasan por la VPN';

  @override
  String get modeSelectedApps => 'Apps seleccionadas';

  @override
  String get modeSelectedAppsHint => 'Solo las apps seleccionadas';

  @override
  String selectedAppsCount(String count) {
    return 'Apps seleccionadas  $count';
  }

  @override
  String get allTrafficThroughVpn =>
      'Todo el tráfico del teléfono pasa por la VPN.';

  @override
  String fromRegionList(String region) {
    return 'Sugerida: en la lista de $region';
  }

  @override
  String get modeProxy => 'Proxy';

  @override
  String get connectionMode => 'Modo de conexión';

  @override
  String get modeProxyHint =>
      'Solo las apps configuradas para usar el proxy pasan por él.';

  @override
  String get modeSystemProxyHint =>
      'Windows y la mayoría de las apps pasan por el proxy.';

  @override
  String get modeSystemProxyHintOther =>
      'Los navegadores y la mayoría de las apps pasan por el proxy.';

  @override
  String get suggestedApps => 'Apps sugeridas';

  @override
  String get showSystemApps => 'Mostrar apps del sistema';

  @override
  String suggestedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count apps sugeridas seleccionadas',
      one: '1 app sugerida seleccionada',
      zero: 'Las apps sugeridas ya están seleccionadas',
    );
    return '$_temp0';
  }

  @override
  String get autoSection => 'Automático';

  @override
  String get locationsSection => 'Ubicaciones';

  @override
  String get dnsSummaryOk => 'El DNS cifrado funciona';

  @override
  String dnsSummaryFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nombres no se resolvieron',
      one: '1 nombre no se resolvió',
    );
    return '$_temp0';
  }

  @override
  String dnsVia(String server) {
    return 'a través de $server';
  }

  @override
  String dnsSummaryDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'El DNS de su red respondió a $count nombres con una dirección de filtrado. Esta app no lo usa para esos nombres.',
      one: 'El DNS de su red respondió a 1 nombre con una dirección de filtrado. Esta app no lo usa para ese nombre.',
    );
    return '$_temp0';
  }

  @override
  String get dnsAnswer => 'Respuesta:';

  @override
  String get dnsNetworkAnswer => 'DNS de la red:';

  @override
  String get dnsFiltered => 'filtrado';

  @override
  String get rulesSyntaxTitle => 'Una regla por línea';

  @override
  String get ruleDomain => 'El sitio y sus subdominios';

  @override
  String get ruleFull => 'Exactamente este nombre';

  @override
  String get ruleKeyword => 'Nombres que contienen la palabra';

  @override
  String get ruleGeosite => 'Sitios de una etiqueta en los archivos geo';

  @override
  String get ruleGeoip => 'Direcciones de un país en los archivos geo';

  @override
  String get ruleIp => 'Una dirección o una red';

  @override
  String get modeVpn => 'VPN';

  @override
  String get modeProxyOnly => 'Solo proxy';

  @override
  String get noNetwork =>
      'Sin conexión a internet. Active el Wi-Fi o los datos móviles.';

  @override
  String get blockAds => 'Bloquear anuncios';

  @override
  String systemProxyTakenBy(String address) {
    return 'Otro programa cambió el proxy del sistema a $address, así que el tráfico no pasa por la VPN.';
  }

  @override
  String get systemProxyTakenOff =>
      'Otro programa desactivó el proxy del sistema, así que el tráfico no pasa por la VPN.';

  @override
  String get setSystemProxyAgain => 'Volver a configurarlo';

  @override
  String get modeTun => 'TUN';

  @override
  String modeTunHint(String os) {
    return 'Todo el tráfico de $os pasa por la VPN.';
  }

  @override
  String get osWindows => 'Windows';

  @override
  String get osLinux => 'Linux';

  @override
  String get osMacos => 'macOS';

  @override
  String get tunInstallWaiting =>
      'Esperando permiso para instalar el servicio TUN…';

  @override
  String get tunInstallCancelled =>
      'El modo TUN necesita permiso de administrador una vez. No se concedió, así que el modo no cambió.';

  @override
  String tunInstallFailed(String error) {
    return 'No se pudo instalar el servicio TUN: $error';
  }

  @override
  String get tunStarting => 'Iniciando el modo TUN…';

  @override
  String get tunFailed => 'El modo TUN no pudo iniciarse. Reintentando…';

  @override
  String get tunLost =>
      'El modo TUN se detuvo de forma inesperada. Reintentando…';

  @override
  String get tunNotRunning =>
      'El servicio TUN no se está ejecutando. Reintentando…';

  @override
  String get tunMissing => 'El servicio TUN no está instalado.';

  @override
  String get tunOutdated =>
      'El servicio TUN es más antiguo que esta app. Vuelva a instalarlo para usar el modo TUN.';

  @override
  String get tunAppOutdated =>
      'El servicio TUN es más reciente que esta app. Actualice la app para usar el modo TUN.';

  @override
  String get tunBusy => 'Otra copia de BlueGate VPN está usando el modo TUN.';

  @override
  String get tunNoDriver =>
      'El controlador TUN del sistema no está disponible. Reinicia el ordenador e inténtalo de nuevo.';

  @override
  String get tunInstall => 'Instalar';

  @override
  String get tunInstallAgain => 'Volver a instalar';

  @override
  String get trayTunMode => 'Modo TUN (todas las apps)';

  @override
  String get removeTunService => 'Quitar el servicio TUN';

  @override
  String get removeTunServiceHint =>
      'Quita el servicio del sistema que usa el modo TUN. Al elegir TUN otra vez, se vuelve a instalar.';

  @override
  String get tunServiceRemoved => 'Se quitó el servicio TUN.';

  @override
  String get tunInstallPrompt =>
      'BlueGate VPN quiere instalar el servicio para el modo TUN.';

  @override
  String get tunRemovePrompt =>
      'BlueGate VPN quiere quitar el servicio del modo TUN.';

  @override
  String tunRemoveFailed(String error) {
    return 'No se pudo quitar el servicio TUN: $error';
  }

  @override
  String get sectionTun => 'Ajustes de TUN';

  @override
  String get tunPrograms => 'Programas que no usan la VPN';

  @override
  String get tunProgramsHint =>
      'Se conectan directamente, no a través de Mozilla. Solo para programas que funcionan sin VPN.';

  @override
  String get tunProgramsEmpty => 'Aún no hay programas.';

  @override
  String get addProgram => 'Añadir programa';

  @override
  String get programFiles => 'Programas';

  @override
  String get tunProgramAll => 'Todo el tráfico';

  @override
  String get tunProgramAllHint => 'Todo el programa se conecta directamente.';

  @override
  String get tunProgramUdp => 'Solo UDP';

  @override
  String get tunProgramUdpHint =>
      'Solo su UDP se conecta directamente; el resto pasa por la VPN.';

  @override
  String get udpNoticeSetting => 'Aviso de UDP bloqueado';

  @override
  String udpNoticeBody(String program) {
    return 'El tráfico UDP de $program no pasa por la VPN.';
  }

  @override
  String get dontShowAgain => 'No volver a mostrar';

  @override
  String get addRunningProgram => 'De los programas en ejecución';

  @override
  String get addProgramFile => 'Elegir un archivo…';

  @override
  String get addProgramName => 'Escribir un nombre…';

  @override
  String get programNameHint =>
      'El nombre de archivo de un programa, como steam.exe; * significa cualquier texto (steam* son todos los programas de Steam).';

  @override
  String get runningProgramsEmpty => 'No hay otros programas en ejecución.';

  @override
  String get tabLog => 'Registro';

  @override
  String get tabConnections => 'Conexiones';

  @override
  String get connectionsEmpty => 'Aún no hay conexiones.';

  @override
  String connectionsOpen(int count) {
    return '$count abiertas';
  }

  @override
  String get connTime => 'Hora';

  @override
  String get connRoute => 'Regla';

  @override
  String get connDestination => 'Destino';

  @override
  String get connInbound => 'Entrada';

  @override
  String get connProtocol => 'Protocolo';

  @override
  String get connColumns => 'Columnas';

  @override
  String get connTraffic => 'Tráfico';

  @override
  String get connDuration => 'Duración';

  @override
  String get connRouteVpn => 'Proxy';

  @override
  String get connRouteDirect => 'Directo';

  @override
  String get connRouteBlocked => 'Bloqueado';

  @override
  String get connRoutePort => 'Puerto rechazado';

  @override
  String get connRouteFailed => 'Fallido';

  @override
  String get testRelay => 'Comprobar el relé';

  @override
  String get relayTestTitle => 'Prueba del relé';

  @override
  String get relayTestHint =>
      'Solo comprueba el relé. No envía solicitudes a Mozilla ni datos de la cuenta.';

  @override
  String get relayTestPassed => 'El relé está listo';

  @override
  String get relayTestFailed => 'No se pudo confirmar el estado del relé';

  @override
  String get relayTestCopy => 'Copiar informe';

  @override
  String get relayTestInterrupted =>
      'La prueba terminó antes de recibir un resultado completo.';

  @override
  String get warp => 'WARP';

  @override
  String get warpHint =>
      'Cuando tu red bloquea Mozilla, la conexión pasa por WARP de Cloudflare.';

  @override
  String get warpUnavailable => 'WARP no está incluido en esta versión.';

  @override
  String get warpServer => 'Servidor de WARP';

  @override
  String get warpSitesSee => 'Los sitios ven';

  @override
  String get warpLog => 'Registro de WARP';

  @override
  String get warpHelped => 'Conectado mediante WARP';

  @override
  String get warpNetwork => 'Tu red';

  @override
  String get warpTest => 'Probar WARP';

  @override
  String get warpTesting => 'Probando…';

  @override
  String get warpTestFailed => 'No funcionó';

  @override
  String get connRouteWarp => 'WARP';

  @override
  String get warpExit => 'Salida propia de WARP';

  @override
  String get warpLogCopy => 'Copiar el registro';

  @override
  String get warpLogClear => 'Borrar el registro';

  @override
  String get warpPath => 'Ruta de la conexión';

  @override
  String get warpOnlyWarnTitle => '¿Usar solo WARP?';

  @override
  String get warpOnlyWarn =>
      'No se usará Mozilla y todas las conexiones pasarán por WARP. ¿Seguro?';

  @override
  String get warpOnlyConfirm => 'Activar';

  @override
  String get failWarp =>
      'WARP está buscando una vía de conexión. Espere, por favor.';

  @override
  String get upstreamProxyTest => 'Probar';

  @override
  String get upstreamProxyWorks => 'El proxy funciona';

  @override
  String get upstreamProxyNoAnswer =>
      'No llegó respuesta a través de este proxy. Revise la dirección, el puerto y el inicio de sesión.';

  @override
  String get warpMode => 'Modo WARP';

  @override
  String get warpModeAuto => 'Automático';

  @override
  String get warpModeAutoHint =>
      'Primero se conecta a Mozilla directamente y, si falla, a través de WARP.';

  @override
  String get warpModeAlways => 'Siempre a través de WARP';

  @override
  String get warpModeAlwaysHint =>
      'La conexión con Mozilla siempre pasa por WARP.';

  @override
  String get warpModeOnly => 'Solo WARP';

  @override
  String get warpModeOnlyHint => 'Se omite Mozilla y todo pasa por WARP.';

  @override
  String get warpModeOff => 'Desactivado';

  @override
  String get warpModeOffHint => 'No se usa WARP.';

  @override
  String get failWarpGaveUp => 'WARP no pudo conectarse. Inténtelo de nuevo.';

  @override
  String get resetSettings => 'Restablecer ajustes';

  @override
  String get resetSettingsText =>
      '¿Seguro que quieres volver a los ajustes predeterminados?';

  @override
  String get reset => 'Restablecer';

  @override
  String get resetSettingsDone => 'Ajustes restablecidos';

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
  String get psiphonRoute => 'Ruta';

  @override
  String get psiphonRoutePsiphon => 'Psiphon';

  @override
  String get psiphonRouteWarpPsiphon => 'WARP -> Psiphon';

  @override
  String get psiphonRoutePsiphonWarp => 'Psiphon -> WARP';

  @override
  String get psiphonStartCountry => 'País inicial de Psiphon';

  @override
  String psiphonFinalWarpExit(String country) {
    return 'Salida final WARP: $country';
  }

  @override
  String get psiphonWarpCountryAuto => 'País WARP: automático';

  @override
  String get psiphonReverseProtocolNote =>
      'Psiphon → WARP necesita un protocolo de capa MASQUE; se cambió a MASQUE.';

  @override
  String get psiphonCountry => 'País';

  @override
  String get psiphonAutomaticHint => 'Psiphon elige el país de salida por ti.';

  @override
  String get psiphonCountryUnavailable => 'No disponible ahora';

  @override
  String get psiphonExitBadge => 'Salida';

  @override
  String psiphonActualExit(String country) {
    return 'Salida real: $country';
  }

  @override
  String get psiphonNoCountries => 'Aún no hay países';

  @override
  String get psiphonNoCountriesHint =>
      'Conéctate una vez y los países disponibles aparecerán aquí.';

  @override
  String get psiphonProtocol => 'Protocolo';

  @override
  String get psiphonConnect => 'Conectar';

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
  String get psiphonDisconnect => 'Desconectar';

  @override
  String get psiphonAdvanced => 'Ajustes avanzados';

  @override
  String get psiphonUdpNote =>
      'En las rutas Psiphon solo el DNS usa UDP; el resto del UDP (llamadas, juegos, QUIC) se bloquea y nunca se envía directo.';

  @override
  String get psiphonErrorBusy => 'Ya hay otra operación de Psiphon en curso.';

  @override
  String get psiphonErrorConnected => 'Desconéctate antes de esta acción.';

  @override
  String get psiphonErrorEngineMissing =>
      'El motor Psiphon no está en esta versión.';

  @override
  String get psiphonErrorConfig =>
      'La configuración de Psiphon no está disponible.';

  @override
  String get psiphonErrorProbe =>
      'La conexión no transportó tráfico. Prueba otro país o protocolo.';

  @override
  String get psiphonErrorStart => 'El motor de conexión no pudo iniciarse.';

  @override
  String get psiphonErrorGeneric => 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String get psiphonPencilCommon => 'Común';

  @override
  String get psiphonPencilScan => 'Modo de escaneo';

  @override
  String get psiphonScanTurbo => 'Turbo';

  @override
  String get psiphonValueBalanced => 'Equilibrado';

  @override
  String get psiphonScanThorough => 'Exhaustivo';

  @override
  String get psiphonScanVerified => 'Verificado';

  @override
  String get psiphonScanIronclad => 'Blindado';

  @override
  String get psiphonPencilObfuscation => 'Ofuscación';

  @override
  String get psiphonValueAuto => 'Auto';

  @override
  String get psiphonValueOff => 'Desactivado';

  @override
  String get psiphonObfuscationLight => 'Ligero';

  @override
  String get psiphonObfuscationFirewall => 'Cortafuegos';

  @override
  String get psiphonObfuscationGfw => 'GFW';

  @override
  String get psiphonObfuscationAggressive => 'Agresivo';

  @override
  String get psiphonPencilIpVersion => 'Versión IP';

  @override
  String get psiphonIpBoth => 'IPv4 + IPv6';

  @override
  String get psiphonPencilDns => 'DNS dentro del túnel';

  @override
  String get psiphonPencilDnsHint =>
      'Hasta 4 direcciones IP, separadas por comas. Vacío: predeterminado.';

  @override
  String get psiphonPencilExitCountry => 'País de salida WARP';

  @override
  String get psiphonPencilExitHint =>
      'El país de salida WARP se elige automáticamente.';

  @override
  String get psiphonPencilQuickReconnect => 'Reconexión rápida';

  @override
  String get psiphonPencilQuickReconnectHint =>
      'Reconectar rápido tras una caída.';

  @override
  String get psiphonPencilReconnectDelay => 'Retraso de reconexión (segundos)';

  @override
  String get psiphonPencilZeroDefault => '0 o vacío: predeterminado.';

  @override
  String get psiphonPencilTransport => 'Transporte';

  @override
  String get psiphonPencilEndpoint => 'Endpoint';

  @override
  String get psiphonPencilOuterEndpoint => 'Endpoint externo';

  @override
  String get psiphonPencilInnerEndpoint => 'Endpoint interno';

  @override
  String get psiphonPencilEndpointHint => 'IP:puerto. Vacío: automático.';

  @override
  String get psiphonPencilSni => 'SNI';

  @override
  String get psiphonPencilSniHint =>
      'Un preajuste o un nombre de host, p. ej. example.com.';

  @override
  String get psiphonPencilFragment => 'Fragmentación TLS';

  @override
  String get psiphonPencilFragmentSize => 'Tamaño del fragmento (bytes)';

  @override
  String get psiphonPencilFragmentDelay => 'Retraso del fragmento (ms)';

  @override
  String get psiphonPencilEch => 'ECH';

  @override
  String get psiphonPencilOpener => 'Opener';

  @override
  String get psiphonPencilKeepalive => 'Keepalive (segundos)';

  @override
  String get psiphonPencilNat64 => 'NAT64';

  @override
  String get psiphonPencilNat64Custom => 'Lista de países';

  @override
  String get psiphonPencilNat64Hint =>
      'Códigos de país separados por comas, p. ej. DE, NL.';

  @override
  String get psiphonPencilConnection => 'Conexión';

  @override
  String get psiphonConnectionCdn => 'CDN';

  @override
  String get psiphonConnectionDirect => 'Directo';

  @override
  String get psiphonPencilCdnSets => 'Conjuntos CDN';

  @override
  String get psiphonPencilCdnHint => 'Elige al menos uno.';

  @override
  String get psiphonPencilReadyTimeout => 'Tiempo de espera listo (segundos)';

  @override
  String get psiphonPencilReadyTimeoutHint => '10 a 600. Predeterminado: 180.';

  @override
  String psiphonPencilResetProtocol(String protocol) {
    return 'Restablecer $protocol';
  }

  @override
  String get psiphonPencilResetAll => 'Restablecer todos los ajustes avanzados';

  @override
  String get psiphonPencilResetProtocolBody =>
      'Los ajustes avanzados de este protocolo vuelven a sus valores predeterminados. Nada se guarda hasta que pulses Guardar.';

  @override
  String get psiphonPencilResetAllBody =>
      'Todos los ajustes avanzados vuelven a sus valores predeterminados. La ruta, el protocolo y el país se quedan. Nada se guarda hasta que pulses Guardar.';

  @override
  String get psiphonPencilSaved => 'Ajustes avanzados guardados.';

  @override
  String get psiphonPencilSavedLive =>
      'Guardado y aplicado. Los nuevos ajustes pasaron tráfico, así que se quedan.';

  @override
  String get psiphonPencilRolledBack => 'Tus ajustes anteriores siguen en uso.';

  @override
  String get psiphonPencilErrorDns =>
      'Introduce hasta 4 direcciones IP DNS válidas.';

  @override
  String get psiphonPencilErrorReconnectDelay =>
      'El retraso de reconexión debe ser de 0 a 120 segundos.';

  @override
  String get psiphonPencilErrorEndpoint =>
      'Introduce un endpoint como IP:puerto o déjalo vacío.';

  @override
  String get psiphonPencilErrorEndpointsDiffer =>
      'Los endpoints externo e interno deben ser diferentes.';

  @override
  String get psiphonPencilErrorSni =>
      'Introduce un preajuste o un nombre de host válido para SNI.';

  @override
  String get psiphonPencilErrorFragmentSize =>
      'El tamaño del fragmento debe ser de 0 a 512.';

  @override
  String get psiphonPencilErrorFragmentDelay =>
      'El retraso del fragmento debe ser de 0 a 1000 ms.';

  @override
  String get psiphonPencilErrorKeepalive =>
      'Keepalive debe ser de 0 a 120 segundos.';

  @override
  String get psiphonPencilErrorNat64 =>
      'Introduce códigos de país separados por comas, p. ej. DE, NL.';

  @override
  String get psiphonPencilErrorCdnSets => 'Elige al menos un conjunto CDN.';

  @override
  String get psiphonPencilErrorReadyTimeout =>
      'El tiempo de espera listo debe ser de 10 a 600 segundos.';

  @override
  String get psiphonErrorInvalidSettings =>
      'Algunos ajustes no son válidos. Revísalos e inténtalo de nuevo.';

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
      'El motor busca por sí mismo el mejor endpoint y lo guarda automáticamente. Puede tardar unos minutos.';

  @override
  String get psiphonScanStart => 'Start scan';

  @override
  String get psiphonScanCancel => 'Cancel scan';

  @override
  String psiphonScanRunning(String elapsed) {
    return 'Escaneando… $elapsed';
  }

  @override
  String psiphonScanFound(String elapsed) {
    return 'Endpoint encontrado y guardado ($elapsed).';
  }

  @override
  String psiphonScanNotFound(String elapsed) {
    return 'No se encontró ningún endpoint ($elapsed). Se mantiene tu endpoint anterior.';
  }

  @override
  String get psiphonScanCancelled =>
      'Escaneo cancelado. Se mantiene tu endpoint anterior.';

  @override
  String get psiphonScanFailed => 'The scan could not finish.';

  @override
  String get psiphonActionsDisconnectedOnly =>
      'Disconnect before using these actions.';

  @override
  String get psiphonCatalogConfig => 'Configuración';

  @override
  String get psiphonCatalogHint =>
      'Proporcionada por tu servicio. Tus cambios se guardan por separado para cada configuración.';

  @override
  String get psiphonCatalogEdited => 'Editada';

  @override
  String get psiphonCatalogResetProtocolBody =>
      'Los ajustes de este protocolo vuelven a la configuración proporcionada. Nada se guarda hasta que toques Guardar.';

  @override
  String get psiphonCatalogResetAllBody =>
      'Todos los ajustes vuelven a la configuración proporcionada, incluidos la ruta, el protocolo y el país. Nada se guarda hasta que toques Guardar.';

  @override
  String get psiphonSettings => 'Ajustes de Psiphon';

  @override
  String psiphonConnectedTo(String country) {
    return 'Conectado a $country';
  }

  @override
  String get psiphonCountryWarpOnly => 'No se usa en la ruta solo WARP.';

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
