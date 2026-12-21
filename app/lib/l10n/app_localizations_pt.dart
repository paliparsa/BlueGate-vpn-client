// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'BlueGate VPN';

  @override
  String get navOverview => 'Visão geral';

  @override
  String get navAccounts => 'Contas';

  @override
  String get navSettings => 'Configurações';

  @override
  String get stateConnected => 'Conectado';

  @override
  String get stateConnecting => 'Conectando…';

  @override
  String get stateDisconnecting => 'Desconectando…';

  @override
  String get stateWaiting => 'Aguardando';

  @override
  String get waitingForAccount =>
      'Adicione uma Firefox Account na página Contas para conectar.';

  @override
  String get waitingForEnabledAccount =>
      'Todas as contas estão desativadas. Ative uma na página Contas.';

  @override
  String get stateError => 'Erro';

  @override
  String get stateUnknown => 'Desconhecido';

  @override
  String get restartProxy => 'Reiniciar o proxy';

  @override
  String copied(String value) {
    return '$value copiado';
  }

  @override
  String get activeAccount => 'Conta ativa';

  @override
  String get noActiveAccount => 'Nenhuma conta ativa';

  @override
  String get quotaNotRead => 'Franquia ainda não verificada';

  @override
  String get unlimited => 'Ilimitado';

  @override
  String usedOf(String used, String limit) {
    return '$used de $limit usados';
  }

  @override
  String resets(String date) {
    return 'zera em $date';
  }

  @override
  String switchAt(int percent) {
    return 'Troca de conta em $percent%';
  }

  @override
  String get publicIp => 'IP público';

  @override
  String get testConnection => 'Testar conexão';

  @override
  String get testing => 'Testando…';

  @override
  String get testFailed => 'Falhou';

  @override
  String milliseconds(int value) {
    return '$value ms';
  }

  @override
  String get justNow => 'agora mesmo';

  @override
  String minutesAgo(int n) {
    return 'há $n min';
  }

  @override
  String hoursAgo(int n) {
    return 'há $n h';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'há $count dias',
      one: 'há 1 dia',
    );
    return '$_temp0';
  }

  @override
  String atTime(String time) {
    return 'às $time';
  }

  @override
  String durationDays(int d, int h) {
    return '${d}d ${h}h';
  }

  @override
  String durationHours(int h, int m) {
    return '${h}h ${m}min';
  }

  @override
  String durationMinutes(int m, int s) {
    return '${m}min ${s}s';
  }

  @override
  String durationSeconds(int s) {
    return '${s}s';
  }

  @override
  String accountsGuide(String size) {
    return 'Cada Firefox Account tem $size de franquia por mês. Você pode adicionar várias: quando uma acaba, o app passa sozinho para a próxima.';
  }

  @override
  String get accountsGuideUnlimited =>
      'As contas Firefox têm dados ilimitados no momento.';

  @override
  String accountsOrderNote(int percent) {
    return 'Na ordem desta lista: cada uma até $percent%, a última até acabarem os dados.';
  }

  @override
  String get addAccount => 'Adicionar conta';

  @override
  String lowQuotaNotice(String size) {
    return 'A franquia desta conta está acabando. Adicione outra conta para ter mais $size.';
  }

  @override
  String get noAccounts => 'Nenhuma conta ainda';

  @override
  String get noAccountsHint => 'Adicione uma Firefox Account para conectar.';

  @override
  String get delayTestFailed =>
      'Não foi possível medir o atraso dos servidores. Verifique sua internet.';

  @override
  String get delayFromLastTest => 'Do teste anterior';

  @override
  String get createAccountTitle => 'Não tem uma Firefox Account?';

  @override
  String get createAccountHint =>
      'Crie uma grátis em accounts.firefox.com, depois volte e toque em Adicionar conta.';

  @override
  String get moveUp => 'Mover para cima';

  @override
  String get moveDown => 'Mover para baixo';

  @override
  String get statusActive => 'Ativa';

  @override
  String get statusReady => 'Pronta';

  @override
  String get statusNeedsSignIn => 'Requer login';

  @override
  String get statusReserved => 'Reservada';

  @override
  String get statusUnavailable => 'Indisponível';

  @override
  String statusUnavailableUntil(String date) {
    return 'Indisponível até $date';
  }

  @override
  String get statusDisabled => 'Desativada';

  @override
  String get statusEnabled => 'Ativada';

  @override
  String get useNow => 'Usar agora';

  @override
  String get signInAgain => 'Entrar novamente';

  @override
  String reasonQuotaThreshold(int percent) {
    return 'Esta conta usou $percent% dos dados, então a próxima assumiu.';
  }

  @override
  String get reasonQuotaExhausted =>
      'A franquia deste mês acabou; volta a ser usada após a renovação mensal.';

  @override
  String get reasonSignInRequired => 'Entre de novo para usar esta conta.';

  @override
  String get reasonSignInConfirm =>
      'A Mozilla pede para confirmar o login: toque em «Entrar novamente» (só o código é necessário).';

  @override
  String reasonSignInFailed(String detail) {
    return 'O login automático falhou ($detail). Entre de novo.';
  }

  @override
  String reasonSignInWait(String time) {
    return 'O último login automático parou de funcionar logo depois; a próxima tentativa é às $time.';
  }

  @override
  String reasonSignInRetry(String detail, String time) {
    return 'O login automático não terminou ($detail); nova tentativa às $time.';
  }

  @override
  String get reasonNotEntitled =>
      'A Mozilla recusou esta conta; nova tentativa mais tarde.';

  @override
  String get more => 'Mais';

  @override
  String get refreshQuota => 'Atualizar franquia';

  @override
  String get remove => 'Remover';

  @override
  String get removeTitle => 'Remover conta?';

  @override
  String removeBody(String name) {
    return '$name e o login salvo serão removidos deste computador. Você pode adicioná-la novamente depois.';
  }

  @override
  String get unlimitedQuota => 'Franquia ilimitada';

  @override
  String get signInTitle => 'Entrar';

  @override
  String get signInIntro => 'Entre com uma Firefox Account.';

  @override
  String get email => 'E-mail';

  @override
  String get emailInvalid => 'Digite o e-mail da conta';

  @override
  String get password => 'Senha';

  @override
  String get passwordEmpty => 'Digite a senha';

  @override
  String get show => 'Mostrar';

  @override
  String get hide => 'Ocultar';

  @override
  String get signIn => 'Entrar';

  @override
  String get continueLabel => 'Continuar';

  @override
  String get done => 'Concluído';

  @override
  String get close => 'Fechar';

  @override
  String get noBrowserTitle => 'Não há navegador neste dispositivo';

  @override
  String get noBrowserText =>
      'Abra este endereço no seu celular ou computador:';

  @override
  String get cancel => 'Cancelar';

  @override
  String get back => 'Back';

  @override
  String get tryAgain => 'Tentar novamente';

  @override
  String get signingIn => 'Entrando…';

  @override
  String get accountReady => 'Conta pronta';

  @override
  String get accountReadyHint => 'Ela foi adicionada ao final da lista.';

  @override
  String get captchaLabel => 'Caracteres da imagem';

  @override
  String get codeLabel => 'Código';

  @override
  String get captchaBroken => 'Não foi possível mostrar a imagem do CAPTCHA.';

  @override
  String stepEmailCode(String email) {
    return 'A Mozilla enviou um código para $email. Digite-o aqui.';
  }

  @override
  String get stepTotp => 'Digite o código do seu app autenticador.';

  @override
  String stepUnblockCode(String email) {
    return 'A Mozilla considerou este login incomum e enviou um código de desbloqueio para $email. Digite-o aqui.';
  }

  @override
  String get stepCaptcha => 'Digite os caracteres da imagem.';

  @override
  String stepEmailLink(String email) {
    return 'Abra o link de confirmação que a Mozilla enviou para $email. O app continua automaticamente.';
  }

  @override
  String get signInFailed => 'A conta não foi adicionada.';

  @override
  String get signInCancelled => 'Entrada cancelada.';

  @override
  String get signInNoAccount => 'Não existe Firefox Account com este e-mail.';

  @override
  String get signInNoAccountHint =>
      'Confira o e-mail, ou crie com ele uma Firefox Account gratuita no site da Mozilla, confirme-a pela sua caixa de entrada e depois adicione-a aqui.';

  @override
  String get createAccountButton => 'Criar uma Firefox Account';

  @override
  String get signInWrongPassword => 'Senha incorreta.';

  @override
  String get signInNoPassword =>
      'Esta conta não tem senha: foi criada com o login do Google ou da Apple. Defina uma senha e depois entre aqui com ela.';

  @override
  String get setPasswordButton => 'Definir senha';

  @override
  String get signInTooManyAttempts =>
      'Tentativas demais. Aguarde um pouco e tente de novo.';

  @override
  String get signInUnblockRejected =>
      'O código de desbloqueio não foi aceito. Use o código do e-mail mais recente da Mozilla.';

  @override
  String get signInWrongCode =>
      'Código errado ou expirado. Use o código do e-mail mais recente da Mozilla; um código antigo para de funcionar quando um novo é enviado.';

  @override
  String get signInWrongTotp =>
      'Código errado. Digite o código que o app autenticador mostra agora.';

  @override
  String get signInTooManyCodes =>
      'Códigos errados demais. Comece a entrada de novo.';

  @override
  String get signInTimedOut => 'A entrada demorou demais. Comece de novo.';

  @override
  String get signInNetwork =>
      'Não foi possível alcançar a Mozilla. Verifique sua internet e tente de novo.';

  @override
  String get signInDns =>
      'O DNS não respondeu. Ative o DNS do sistema nas configurações, ou redefina as configurações.';

  @override
  String get coreConnecting => 'Conectando ao núcleo…';

  @override
  String get coreLost =>
      'A conexão com o núcleo foi perdida. Tentando novamente…';

  @override
  String get cantReachCore => 'Não foi possível conectar ao núcleo';

  @override
  String get startingCore => 'Iniciando o núcleo…';

  @override
  String get retry => 'Tentar de novo';

  @override
  String errNoCore(String path) {
    return 'O núcleo não foi encontrado na pasta do app ($path).';
  }

  @override
  String errCoreExited(String detail) {
    return 'O núcleo parou: $detail';
  }

  @override
  String get errNotAnswering => 'O núcleo não está respondendo.';

  @override
  String get errRefused =>
      'O núcleo recusou a conexão; talvez ele pertença a outra cópia do app.';

  @override
  String get settingsTitle => 'Configurações';

  @override
  String get settingsNoMatch => 'Nenhum resultado';

  @override
  String get sectionGeneral => 'Geral';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Padrão do sistema';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Escuro';

  @override
  String get closeBehavior => 'Ao fechar a janela';

  @override
  String get closeAsk => 'Perguntar sempre';

  @override
  String get closeTray => 'Minimizar para a bandeja';

  @override
  String get closeQuit => 'Sair do app';

  @override
  String get sectionConnection => 'Conexão';

  @override
  String get localProxy => 'Proxy local';

  @override
  String get systemProxy => 'Proxy do sistema';

  @override
  String get sectionRouting => 'Roteamento';

  @override
  String get routingDirect => 'Conexão direta para sites locais';

  @override
  String get routingDirectHint =>
      'Sites e IPs do país escolhido não passam pela VPN: abrem mais rápido e não gastam a franquia.';

  @override
  String get region => 'País';

  @override
  String get regionIr => 'Irã';

  @override
  String get regionCn => 'China';

  @override
  String get regionRu => 'Rússia';

  @override
  String get regionAf => 'Afeganistão';

  @override
  String get regionTr => 'Turquia';

  @override
  String get regionId => 'Indonésia';

  @override
  String get regionBr => 'Brasil';

  @override
  String get regionNone => 'Nenhum';

  @override
  String get saved => 'Salvo';

  @override
  String get dataFolder => 'Pasta de dados';

  @override
  String get openFolder => 'Abrir pasta';

  @override
  String get unofficialNote =>
      'Cliente não oficial. Sem vínculo com a Mozilla.';

  @override
  String get closeTitle => 'Fechar a janela?';

  @override
  String get closeBody =>
      'Minimizada na bandeja, a VPN continua conectada. Ao sair, ela é desligada.';

  @override
  String get rememberChoice => 'Lembrar minha escolha';

  @override
  String get minimizeToTray => 'Minimizar para a bandeja';

  @override
  String get quit => 'Sair';

  @override
  String get trayOpen => 'Abrir';

  @override
  String get trayQuit => 'Sair';

  @override
  String get trayProxyOnly => 'Somente serviço de proxy';

  @override
  String get traySetSystemProxy => 'Definir proxy do sistema';

  @override
  String errPortInUse(String port) {
    return 'A porta $port está sendo usada por outro programa, por isso o app não consegue se conectar ao núcleo.';
  }

  @override
  String proxyPortInUse(String port) {
    return 'A porta $port está sendo usada por outro programa, por isso o proxy não consegue iniciar.';
  }

  @override
  String get changePort => 'Trocar porta';

  @override
  String get portDialogTitle => 'Escolha uma porta';

  @override
  String portDialogBody(String port) {
    return 'A porta $port está ocupada. Uma porta livre é sugerida abaixo; você pode digitar outra.';
  }

  @override
  String get portChangeBody =>
      'Os apps se conectam a esta porta. Escolha uma entre 1024 e 65535.';

  @override
  String get portLabel => 'Porta';

  @override
  String get portInvalid => 'Digite uma porta de 1024 a 65535';

  @override
  String get portBusy => 'Esta porta também está em uso';

  @override
  String get portInUse => 'Outro programa usa esta porta';

  @override
  String get save => 'Salvar';

  @override
  String get proxyPort => 'Porta do proxy';

  @override
  String get appPort => 'Porta do app';

  @override
  String get welcomeTitle => 'Boas-vindas';

  @override
  String get welcomeBody =>
      'Escolha seu idioma e seu país. Os sites do seu país abrem diretamente, sem a VPN: mais rápido e sem gastar a franquia.';

  @override
  String get start => 'Começar';

  @override
  String routingSuggestTitle(String country) {
    return '$country: abrir sites diretamente?';
  }

  @override
  String routingSuggestBody(String country) {
    return 'Sites e IPs do país escolhido ($country) abririam diretamente, sem a VPN. Você pode mudar isso em Roteamento.';
  }

  @override
  String get yes => 'Sim';

  @override
  String get notNow => 'Agora não';

  @override
  String get navServers => 'Servidores';

  @override
  String get navLogs => 'Logs';

  @override
  String get realDelay => 'Latência real';

  @override
  String noticePort(String port) {
    return 'O proxy da Mozilla não se conecta à porta $port. Apenas as portas 80, 443, 8080 e 8443 passam pela VPN.';
  }

  @override
  String get noticeCommand =>
      'Este tipo de conexão não é compatível com a VPN.';

  @override
  String noticeTimes(int count, String time) {
    return '$count vezes, última às $time';
  }

  @override
  String get dismiss => 'Dispensar';

  @override
  String get modeRecommended => 'Recomendado';

  @override
  String get modeFastest => 'Mais rápido';

  @override
  String get modeRecommendedHint => 'A Mozilla escolhe o local para você.';

  @override
  String get modeFastestHint => 'O local com menor latência a cada conexão.';

  @override
  String get testDelay => 'Testar latência real';

  @override
  String get testingDelay => 'Testando… isso pode levar um minuto';

  @override
  String get search => 'Pesquisar';

  @override
  String get noAnswer => 'Sem resposta';

  @override
  String get noLocationAnswered =>
      'Os servidores estão bloqueados nesta internet. Toque no botão de conectar na página inicial; o app encontra sozinho um caminho para contornar o bloqueio. Depois teste de novo.';

  @override
  String get dataUsage => 'Uso de dados';

  @override
  String get usageToday => 'Hoje';

  @override
  String get usageYesterday => 'Ontem';

  @override
  String get usageNone => 'Nada foi usado ainda.';

  @override
  String get usageDown => 'Download';

  @override
  String get usageUp => 'Upload';

  @override
  String get usageVpn => 'Tráfego VPN';

  @override
  String get usageDirect => 'Tráfego direto';

  @override
  String get usageReset => 'Zerar o uso de dados';

  @override
  String get usageResetTitle => 'Zerar o uso de dados';

  @override
  String get usageResetBody =>
      'As estatísticas de uso de todos os dias serão apagadas, e isso não pode ser desfeito.';

  @override
  String get usageResetConfirm => 'Zerar';

  @override
  String get usageTotal => 'Total';

  @override
  String get usageAll => 'Tudo';

  @override
  String get usageWeek => 'Últimos 7 dias';

  @override
  String get usageMonth => 'Últimos 30 dias';

  @override
  String usagePage(int page, int pages) {
    return 'Página $page de $pages';
  }

  @override
  String get usageNewer => 'Dias mais recentes';

  @override
  String get usageOlder => 'Dias anteriores';

  @override
  String delayProgress(int done, int total) {
    return '$done de $total testados';
  }

  @override
  String get stopDelayTest => 'Parar';

  @override
  String testedAgo(String ago) {
    return 'Testado $ago';
  }

  @override
  String delaySummary(int answered, int total) {
    return '$answered de $total responderam';
  }

  @override
  String get noServers =>
      'Nenhum servidor ainda. Eles aparecem assim que o núcleo se conectar à Mozilla.';

  @override
  String get levelAll => 'Todos';

  @override
  String get filter => 'Filtrar';

  @override
  String get follow => 'Rolagem automática';

  @override
  String get clear => 'Limpar';

  @override
  String get copyAll => 'Copiar';

  @override
  String get logsCopied => 'Logs copiados';

  @override
  String get noLogs => 'Nenhuma linha de log ainda.';

  @override
  String get sectionAccounts => 'Troca automática de conta';

  @override
  String get switchThreshold => 'Trocar de conta em';

  @override
  String get switchThresholdHint =>
      'A próxima conta assume quando esta porcentagem da franquia for consumida.';

  @override
  String get signInMethod => 'Método de login';

  @override
  String get signInMethodBrowser => 'Entrar pelo navegador';

  @override
  String get signInMethodApi => 'Entrar diretamente';

  @override
  String get browserSignInBroken => 'Não foi possível abrir a página de login.';

  @override
  String get browserSignInBlocked =>
      'A Mozilla não concluiu a última etapa para adicionar a conta (HTTP 406).';

  @override
  String get browserSignInFallback => 'Entrar com e-mail e senha';

  @override
  String get backupExport => 'Salvar backup';

  @override
  String get backupImport => 'Importar backup';

  @override
  String backupSaved(String name) {
    return 'Salvo: $name';
  }

  @override
  String get backupImportTitle => 'Adicionar estas contas?';

  @override
  String get backupAccountExists => 'Já adicionada; o login virá do arquivo';

  @override
  String get backupImportAction => 'Adicionar';

  @override
  String backupImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contas adicionadas',
      one: '1 conta adicionada',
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
      'Um por linha: https://…/dns-query, tls://… ou um endereço IP.';

  @override
  String get dnsFallback => 'Usar o DNS do sistema como alternativa';

  @override
  String get testDns => 'Testar DNS';

  @override
  String get transport => 'Protocolo';

  @override
  String get transportH3 => 'HTTP/3 (QUIC)';

  @override
  String get ipVersion => 'Versão do IP';

  @override
  String get ipVersionAuto => 'Automático (IPv4 primeiro, depois IPv6)';

  @override
  String get ipVersionDual => 'Ambos ao mesmo tempo (dual-stack)';

  @override
  String get ipVersionV6First => 'IPv6 primeiro, depois IPv4';

  @override
  String get ipVersionV4 => 'Somente IPv4';

  @override
  String get ipVersionV6 => 'Somente IPv6';

  @override
  String get tunMtu => 'MTU';

  @override
  String get tunMtuHint =>
      'Tamanho do pacote da interface VPN, de 1280 a 9000. Vazio: automático.';

  @override
  String get tunMtuInvalid => 'Um número de 1280 a 9000, ou vazio';

  @override
  String get transportH2 => 'HTTP/2 (TCP)';

  @override
  String get transportH1 => 'HTTP/1.1 (TLS)';

  @override
  String get directRules => 'Direto';

  @override
  String get directRulesHint =>
      'Os sites e endereços desta lista abrem sem a VPN, direto pela sua própria internet. As regras do país escolhido já estão aqui: adicione, altere ou remova linhas. Escolher outro país as substitui pelas dele.';

  @override
  String get restoreRegionRules => 'Restaurar as regras do país';

  @override
  String get blockRules => 'Bloquear';

  @override
  String get blockRulesHint =>
      'Os sites e endereços desta lista não abrem de jeito nenhum, nem direto nem pela VPN: para anúncios ou sites que você nunca quer acessar.';

  @override
  String get rulesTitle => 'Regras';

  @override
  String get ruleSyntaxTitle => 'Como escrever uma regra';

  @override
  String get resolveDomains => 'Aplicar regras de IP aos domínios';

  @override
  String get routingLists => 'Arquivos geo';

  @override
  String get listSource => 'Origem das listas';

  @override
  String get listSourceCustom => 'Definido manualmente';

  @override
  String listsUpdatedAgo(String ago) {
    return 'Atualizado $ago';
  }

  @override
  String get updateLists => 'Atualizar os arquivos geo';

  @override
  String get listsUpdated => 'Os arquivos geo foram atualizados.';

  @override
  String get testDestination => 'Testar a rota de um site';

  @override
  String get destinationHint => 'Um nome, um endereço ou uma URL';

  @override
  String get check => 'Verificar';

  @override
  String get routeDirect => 'Vai direto';

  @override
  String get routeProxy => 'Passa pela VPN';

  @override
  String get routeBlock => 'Bloqueado';

  @override
  String ruleMatched(String rule) {
    return 'Regra: $rule';
  }

  @override
  String get portRefusedNote =>
      'O proxy da Mozilla não se conecta a esta porta.';

  @override
  String get sectionAdvanced => 'Avançado';

  @override
  String get tlsFragment => 'Fragmentação TLS';

  @override
  String get tlsFragmentAuto => 'Automático';

  @override
  String get tlsFragmentAutoHint =>
      'Testa outros métodos se a conexão normal falhar.';

  @override
  String get tlsFragmentOff => 'Desativado';

  @override
  String get tlsFragmentFirstByte => 'Primeiro byte';

  @override
  String get tlsFragmentSni => 'Nome do servidor (SNI)';

  @override
  String get tlsFragmentFirstByteHint =>
      'Divide o cabeçalho TLS no primeiro byte (0x16)';

  @override
  String get tlsFragmentSniHint =>
      'Divide o nome do servidor (SNI) em vários pacotes TCP';

  @override
  String get tlsFragmentRecord => 'Registro TLS';

  @override
  String get tlsFragmentRecordHint =>
      'Divide o nome do servidor (SNI) em dois registros TLS';

  @override
  String get tlsFragmentOffHint => 'Conexão TLS normal';

  @override
  String get sectionBypass => 'Mozilla settings';

  @override
  String get sharedRelay => 'Relay compartilhado';

  @override
  String get sharedRelayHint =>
      'Usar os relays compartilhados do aplicativo se a Mozilla bloquear sua região. Um relay pessoal ativado tem prioridade.';

  @override
  String get personalRelay => 'Relay pessoal';

  @override
  String get apiRelay => 'Servidor de retransmissão';

  @override
  String get apiRelayUse => 'Usar o servidor de retransmissão';

  @override
  String get apiRelayHint =>
      'Seu próprio Cloudflare Worker, ou relay.php na sua própria hospedagem.\nUsado só quando a Mozilla não responde diretamente: o login, as contas e a lista de servidores passam por ele, não o tráfego da VPN.';

  @override
  String get upstreamProxy => 'Proxy upstream';

  @override
  String get upstreamProxyOn => 'Proxy upstream ativado';

  @override
  String get upstreamProxyAddress => 'Endereço do proxy';

  @override
  String get upstreamProxyPort => 'Porta';

  @override
  String get upstreamProxyHint =>
      'A conexão com a Mozilla passa por este proxy, para redes que bloqueiam ou deixam a Mozilla lenta.\nSe o proxy roda neste dispositivo, deixe-o fora da VPN.';

  @override
  String get upstreamProxyInvalid =>
      'Digite o endereço do proxy, como 127.0.0.1.';

  @override
  String get upstreamProxyInvalidPort => 'Digite uma porta de 1 a 65535.';

  @override
  String get upstreamProxyOwn =>
      'Esse é o proxy do próprio aplicativo. Digite outro.';

  @override
  String get apiRelayInvalid => 'Deve ser um endereço https://.';

  @override
  String get listenAddress => 'Acesso ao proxy';

  @override
  String get listenLocal => '127.0.0.1 · somente este dispositivo';

  @override
  String get listenAll => '0.0.0.0 · todas as redes (LAN)';

  @override
  String get proxyUsername => 'Usuário do proxy';

  @override
  String get proxyPassword => 'Senha do proxy';

  @override
  String get proxyLoginHint =>
      'Os apps terão que usar este usuário e senha. Deixe os dois em branco para não exigir senha.';

  @override
  String get loginBothOrNone => 'Preencha os dois ou deixe os dois vazios.';

  @override
  String get proxyLogin => 'Usuário e senha do proxy';

  @override
  String get idleSleep => 'Pausar após inatividade de';

  @override
  String get sleepNever => 'Nunca';

  @override
  String sleepMinutes(int count) {
    return '$count minutos';
  }

  @override
  String get sleepHour => '1 hora';

  @override
  String get showPublicIp => 'Mostrar o IP público';

  @override
  String get speedInNotification => 'Mostrar a velocidade na notificação';

  @override
  String get showAppModeSwitch => 'Troca rápida de modo da VPN';

  @override
  String get liveTraffic => 'Velocidade atual';

  @override
  String get totalTraffic => 'Tráfego total';

  @override
  String get verboseLogs => 'Logs detalhados';

  @override
  String get webDashboard => 'Painel web';

  @override
  String get webDashboardOpen => 'Abrir';

  @override
  String get webDashboardHint => 'Configurações avançadas e mais ferramentas';

  @override
  String numberInvalid(int min, int max) {
    return 'Digite um número de $min a $max';
  }

  @override
  String get notifySwitchedTitle => 'Conta trocada';

  @override
  String notifySwitchedBody(String name) {
    return 'Usando agora $name.';
  }

  @override
  String get notifySignInTitle => 'Login necessário';

  @override
  String get notifySignInBody =>
      'Uma conta precisa fazer login novamente. Abra a página Contas.';

  @override
  String get navAbout => 'Sobre';

  @override
  String get appVersionLabel => 'Versão do app';

  @override
  String get coreVersionLabel => 'Versão do núcleo';

  @override
  String get checkUpdates => 'Verificar atualizações';

  @override
  String get checkingUpdates => 'Verificando…';

  @override
  String get upToDate => 'Você tem a versão mais recente.';

  @override
  String updateAvailable(String version) {
    return 'A versão $version está disponível.';
  }

  @override
  String updateRequired(String version) {
    return 'Atualize para a versão $version. Esta atualização é necessária.';
  }

  @override
  String get download => 'Baixar';

  @override
  String updateCheckFailed(String error) {
    return 'Não foi possível verificar atualizações: $error';
  }

  @override
  String get updateCheckNoNetwork =>
      'Não foi possível acessar o BlueGate. Verifique sua conexão com a internet e tente novamente.';

  @override
  String get updateNow => 'Atualizar';

  @override
  String updateDownloading(String version) {
    return 'Baixando a versão $version…';
  }

  @override
  String updateReady(String version) {
    return 'A versão $version está pronta para instalar.';
  }

  @override
  String updateInstalling(String version) {
    return 'Instalando a versão $version. O app vai fechar e abrir de novo.';
  }

  @override
  String updateFailed(String version) {
    return 'Não foi possível atualizar para a versão $version.';
  }

  @override
  String updateDone(String version) {
    return 'Atualizado para a versão $version.';
  }

  @override
  String updateRolledBack(String version) {
    return 'A atualização para a versão $version não terminou, então o app voltou para a versão anterior.';
  }

  @override
  String get tapToConnect => 'Clique para conectar';

  @override
  String get tapToDisconnect => 'Clique para desconectar';

  @override
  String get startOnBoot => 'Iniciar com o sistema';

  @override
  String get connectOnStartup => 'Conectar ao iniciar o sistema';

  @override
  String get autostartShowsWindow => 'Mostrar a janela do app';

  @override
  String get proxyServiceActive => 'Serviço de proxy ativo';

  @override
  String get navHome => 'Início';

  @override
  String get groupApp => 'App';

  @override
  String get groupNetwork => 'Rede';

  @override
  String get stateOff => 'Desconectado';

  @override
  String get tapToConnectPhone => 'Toque para conectar';

  @override
  String get tapToDisconnectPhone => 'Toque para desconectar';

  @override
  String get tapToConnectTv => 'Pressione OK para conectar';

  @override
  String get tapToDisconnectTv => 'Pressione OK para desconectar';

  @override
  String lanAddress(String address) {
    return 'LAN $address';
  }

  @override
  String get recommendedLocation => 'Local recomendado';

  @override
  String dataLeftOf(String limit) {
    return 'de $limit';
  }

  @override
  String get homeLocation => 'Local';

  @override
  String get connectedTo => 'Conectado a';

  @override
  String get vpnNotAllowed =>
      'A VPN precisa da sua permissão. Toque no botão de novo e permita.';

  @override
  String get dataUsedTitle => 'Dados usados';

  @override
  String get monthlyData => 'Dados';

  @override
  String get bypassApps => 'Proxy por app';

  @override
  String get appClipboardImport => 'Importar da área de transferência';

  @override
  String get appClipboardExport => 'Exportar para a área de transferência';

  @override
  String get appClipboardUnavailable =>
      'Não foi possível acessar a área de transferência.';

  @override
  String get appClipboardNoMatches =>
      'Nenhum app instalado corresponde aos nomes de pacote na área de transferência.';

  @override
  String get appClipboardMerge => 'Mesclar';

  @override
  String get appClipboardReplace => 'Substituir';

  @override
  String appClipboardImportPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Correspondências entre os apps instalados: $count. Quer adicioná-las à seleção atual ou substituir a seleção?',
    );
    return '$_temp0';
  }

  @override
  String appClipboardImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Apps importados: $count.',
    );
    return '$_temp0';
  }

  @override
  String appClipboardExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nomes de pacote copiados: $count.',
    );
    return '$_temp0';
  }

  @override
  String get connectRetrying =>
      'Não foi possível conectar. Verifique sua internet.';

  @override
  String get failUnreachable =>
      'Não foi possível alcançar os servidores da Mozilla. Tente outra conexão de internet.';

  @override
  String get failUpstreamProxy =>
      'Não foi possível alcançar a Mozilla pelo proxy upstream. Verifique se ele está em execução.';

  @override
  String get failInsideVpn => 'Esta internet já passa por uma VPN. Desative-a.';

  @override
  String get failRefused =>
      'O servidor da Mozilla recusou a conexão. Tente de novo em alguns minutos.';

  @override
  String get failLocationRefused =>
      'Este país não está disponível para sua conta. Escolha outro país.';

  @override
  String get useRecommendedLocation => 'Usar o local recomendado';

  @override
  String exitMismatch(String exit, String chosen) {
    return 'País escolhido: $chosen. País do seu IP: $exit.';
  }

  @override
  String get failSignIn =>
      'O login desta conta expirou. Entre novamente na página Contas.';

  @override
  String get failQuota => 'Os dados deste mês acabaram. Adicione outra conta.';

  @override
  String get failNotEntitled =>
      'A Mozilla não permite que esta conta use a VPN. Adicione outra conta.';

  @override
  String get failRegion => 'A Mozilla não oferece o serviço no seu país.';

  @override
  String get failServer =>
      'O serviço da Mozilla está com um problema temporário. O app tentará de novo sozinho.';

  @override
  String get failNoAccount =>
      'Nenhuma conta está pronta. Abra a página Contas.';

  @override
  String get failTestSite =>
      'Conectado ao servidor, mas os sites não abrem. Tente outro país.';

  @override
  String get failOther => 'Não foi possível conectar. Tente de novo.';

  @override
  String get failNoInternet =>
      'Sem internet. Verifique o Wi-Fi ou os dados móveis.';

  @override
  String get waitingForNetwork => 'Aguardando conexão com a internet…';

  @override
  String proxyStartFailed(String port) {
    return 'O proxy não conseguiu iniciar na porta $port. Escolha outra porta.';
  }

  @override
  String get connectionSettings => 'Configurações de conexão';

  @override
  String get appModeExclude => 'Excluir apps selecionados';

  @override
  String get appModeInclude => 'Somente apps selecionados';

  @override
  String get appModeExcludeHint =>
      'Os apps selecionados se conectam diretamente, sem a VPN: por exemplo, apps de banco que recusam endereços estrangeiros.';

  @override
  String get appModeIncludeHint =>
      'Apenas os apps selecionados passam pela VPN; os outros se conectam diretamente.';

  @override
  String get modeAllApps => 'Todos os apps';

  @override
  String get modeAllAppsHint => 'Todos os apps passam pela VPN';

  @override
  String get modeSelectedApps => 'Apps selecionados';

  @override
  String get modeSelectedAppsHint => 'Somente os apps selecionados';

  @override
  String selectedAppsCount(String count) {
    return 'Apps selecionados  $count';
  }

  @override
  String get allTrafficThroughVpn =>
      'Todo o tráfego do telefone passa pela VPN.';

  @override
  String fromRegionList(String region) {
    return 'Sugerido pela lista: $region';
  }

  @override
  String get modeProxy => 'Proxy';

  @override
  String get connectionMode => 'Modo de conexão';

  @override
  String get modeProxyHint =>
      'Apenas os apps configurados para usar o proxy passam por ele.';

  @override
  String get modeSystemProxyHint =>
      'O Windows e a maioria dos apps passam pelo proxy.';

  @override
  String get modeSystemProxyHintOther =>
      'Os navegadores e a maioria dos apps passam pelo proxy.';

  @override
  String get suggestedApps => 'Apps sugeridos';

  @override
  String get showSystemApps => 'Mostrar apps do sistema';

  @override
  String suggestedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count apps sugeridos selecionados',
      one: '1 app sugerido selecionado',
      zero: 'Os apps sugeridos já estão selecionados',
    );
    return '$_temp0';
  }

  @override
  String get autoSection => 'Automático';

  @override
  String get locationsSection => 'Locais';

  @override
  String get dnsSummaryOk => 'O DNS criptografado está funcionando';

  @override
  String dnsSummaryFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nomes não foram resolvidos',
      one: '1 nome não foi resolvido',
    );
    return '$_temp0';
  }

  @override
  String dnsVia(String server) {
    return 'via $server';
  }

  @override
  String dnsSummaryDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'O DNS da sua rede respondeu $count nomes com um endereço de bloqueio. Este app não usa esse DNS para eles.',
      one: 'O DNS da sua rede respondeu 1 nome com um endereço de bloqueio. Este app não usa esse DNS para ele.',
    );
    return '$_temp0';
  }

  @override
  String get dnsAnswer => 'Resposta:';

  @override
  String get dnsNetworkAnswer => 'DNS da rede:';

  @override
  String get dnsFiltered => 'filtrado';

  @override
  String get rulesSyntaxTitle => 'Uma regra por linha';

  @override
  String get ruleDomain => 'O site e seus subdomínios';

  @override
  String get ruleFull => 'Exatamente este nome';

  @override
  String get ruleKeyword => 'Nomes que contêm a palavra';

  @override
  String get ruleGeosite => 'Sites de uma tag nos arquivos geo';

  @override
  String get ruleGeoip => 'Endereços de um país nos arquivos geo';

  @override
  String get ruleIp => 'Um endereço ou uma rede';

  @override
  String get modeVpn => 'VPN';

  @override
  String get modeProxyOnly => 'Somente proxy';

  @override
  String get noNetwork =>
      'Sem conexão com a internet. Ative o Wi-Fi ou os dados móveis.';

  @override
  String get blockAds => 'Bloquear anúncios';

  @override
  String systemProxyTakenBy(String address) {
    return 'Outro programa mudou o proxy do sistema para $address, então o tráfego não passa pela VPN.';
  }

  @override
  String get systemProxyTakenOff =>
      'Outro programa desativou o proxy do sistema, então o tráfego não passa pela VPN.';

  @override
  String get setSystemProxyAgain => 'Configurar de novo';

  @override
  String get modeTun => 'TUN';

  @override
  String modeTunHint(String os) {
    return 'Todo o tráfego do $os passa pela VPN.';
  }

  @override
  String get osWindows => 'Windows';

  @override
  String get osLinux => 'Linux';

  @override
  String get osMacos => 'macOS';

  @override
  String get tunInstallWaiting =>
      'Aguardando permissão para instalar o serviço TUN…';

  @override
  String get tunInstallCancelled =>
      'O modo TUN precisa de permissão de administrador uma vez. Ela não foi dada, então o modo não mudou.';

  @override
  String tunInstallFailed(String error) {
    return 'Não foi possível instalar o serviço TUN: $error';
  }

  @override
  String get tunStarting => 'Iniciando o modo TUN…';

  @override
  String get tunFailed => 'O modo TUN não pôde iniciar. Tentando de novo…';

  @override
  String get tunLost => 'O modo TUN parou inesperadamente. Tentando de novo…';

  @override
  String get tunNotRunning =>
      'O serviço TUN não está em execução. Tentando de novo…';

  @override
  String get tunMissing => 'O serviço TUN não está instalado.';

  @override
  String get tunOutdated =>
      'O serviço TUN é mais antigo que este app. Instale-o de novo para usar o modo TUN.';

  @override
  String get tunAppOutdated =>
      'O serviço TUN é mais novo que este app. Atualize o app para usar o modo TUN.';

  @override
  String get tunBusy => 'Outra cópia do BlueGate VPN está usando o modo TUN.';

  @override
  String get tunNoDriver =>
      'O driver TUN do sistema não está disponível. Reinicie o computador e tente novamente.';

  @override
  String get tunInstall => 'Instalar';

  @override
  String get tunInstallAgain => 'Instalar de novo';

  @override
  String get trayTunMode => 'Modo TUN (todos os apps)';

  @override
  String get removeTunService => 'Remover o serviço TUN';

  @override
  String get removeTunServiceHint =>
      'Remove o serviço do sistema que o modo TUN usa. Escolher TUN de novo o instala outra vez.';

  @override
  String get tunServiceRemoved => 'O serviço TUN foi removido.';

  @override
  String get tunInstallPrompt =>
      'O BlueGate VPN quer instalar o serviço do modo TUN.';

  @override
  String get tunRemovePrompt =>
      'O BlueGate VPN quer remover o serviço do modo TUN.';

  @override
  String tunRemoveFailed(String error) {
    return 'Não foi possível remover o serviço TUN: $error';
  }

  @override
  String get sectionTun => 'Configurações de TUN';

  @override
  String get tunPrograms => 'Programas fora da VPN';

  @override
  String get tunProgramsHint =>
      'Eles se conectam diretamente, não pela Mozilla. Só para programas que funcionam sem VPN.';

  @override
  String get tunProgramsEmpty => 'Nenhum programa ainda.';

  @override
  String get addProgram => 'Adicionar programa';

  @override
  String get programFiles => 'Programas';

  @override
  String get tunProgramAll => 'Todo o tráfego';

  @override
  String get tunProgramAllHint => 'O programa inteiro se conecta diretamente.';

  @override
  String get tunProgramUdp => 'Só UDP';

  @override
  String get tunProgramUdpHint =>
      'Só o UDP dele se conecta diretamente; o resto passa pela VPN.';

  @override
  String get udpNoticeSetting => 'Aviso de UDP bloqueado';

  @override
  String udpNoticeBody(String program) {
    return 'O tráfego UDP de $program não passa pela VPN.';
  }

  @override
  String get dontShowAgain => 'Não mostrar de novo';

  @override
  String get addRunningProgram => 'Dos programas em execução';

  @override
  String get addProgramFile => 'Escolher um arquivo…';

  @override
  String get addProgramName => 'Digitar um nome…';

  @override
  String get programNameHint =>
      'O nome do arquivo de um programa, como steam.exe; * significa qualquer texto (steam* são todos os programas do Steam).';

  @override
  String get runningProgramsEmpty => 'Nenhum outro programa está em execução.';

  @override
  String get tabLog => 'Log';

  @override
  String get tabConnections => 'Conexões';

  @override
  String get connectionsEmpty => 'Ainda não há conexões.';

  @override
  String connectionsOpen(int count) {
    return '$count abertas';
  }

  @override
  String get connTime => 'Hora';

  @override
  String get connRoute => 'Regra';

  @override
  String get connDestination => 'Destino';

  @override
  String get connInbound => 'Entrada';

  @override
  String get connProtocol => 'Protocolo';

  @override
  String get connColumns => 'Colunas';

  @override
  String get connTraffic => 'Tráfego';

  @override
  String get connDuration => 'Duração';

  @override
  String get connRouteVpn => 'Proxy';

  @override
  String get connRouteDirect => 'Direto';

  @override
  String get connRouteBlocked => 'Bloqueado';

  @override
  String get connRoutePort => 'Porta recusada';

  @override
  String get connRouteFailed => 'Falhou';

  @override
  String get testRelay => 'Testar o relé';

  @override
  String get relayTestTitle => 'Teste do relé';

  @override
  String get relayTestHint =>
      'Verifica apenas o relé. Não envia pedidos à Mozilla nem dados da conta.';

  @override
  String get relayTestPassed => 'O relé está pronto';

  @override
  String get relayTestFailed => 'Não foi possível confirmar o estado do relé';

  @override
  String get relayTestCopy => 'Copiar relatório';

  @override
  String get relayTestInterrupted =>
      'O teste terminou antes de receber um resultado completo.';

  @override
  String get warp => 'WARP';

  @override
  String get warpHint =>
      'Quando sua rede bloqueia a Mozilla, a conexão passa pelo WARP da Cloudflare.';

  @override
  String get warpUnavailable => 'WARP não está incluído nesta versão.';

  @override
  String get warpServer => 'Servidor do WARP';

  @override
  String get warpSitesSee => 'Os sites veem';

  @override
  String get warpLog => 'Registro do WARP';

  @override
  String get warpHelped => 'Conectado via WARP';

  @override
  String get warpNetwork => 'Sua rede';

  @override
  String get warpTest => 'Testar WARP';

  @override
  String get warpTesting => 'Testando…';

  @override
  String get warpTestFailed => 'Não funcionou';

  @override
  String get connRouteWarp => 'WARP';

  @override
  String get warpExit => 'Saída própria do WARP';

  @override
  String get warpLogCopy => 'Copiar o registro';

  @override
  String get warpLogClear => 'Limpar o registro';

  @override
  String get warpPath => 'Caminho da conexão';

  @override
  String get warpOnlyWarnTitle => 'Usar só o WARP?';

  @override
  String get warpOnlyWarn =>
      'A Mozilla não será usada, e todas as conexões passarão pelo WARP. Tem certeza?';

  @override
  String get warpOnlyConfirm => 'Ativar';

  @override
  String get failWarp =>
      'O WARP está procurando um caminho para conectar. Aguarde.';

  @override
  String get upstreamProxyTest => 'Testar';

  @override
  String get upstreamProxyWorks => 'O proxy funciona';

  @override
  String get upstreamProxyNoAnswer =>
      'Nenhuma resposta voltou por este proxy. Verifique o endereço, a porta e o login.';

  @override
  String get warpMode => 'Modo WARP';

  @override
  String get warpModeAuto => 'Automático';

  @override
  String get warpModeAutoHint =>
      'Conecta-se à Mozilla diretamente primeiro e, se falhar, pelo WARP.';

  @override
  String get warpModeAlways => 'Sempre pelo WARP';

  @override
  String get warpModeAlwaysHint =>
      'A conexão com a Mozilla sempre passa pelo WARP.';

  @override
  String get warpModeOnly => 'Só WARP';

  @override
  String get warpModeOnlyHint =>
      'A Mozilla fica de fora e tudo passa pelo WARP.';

  @override
  String get warpModeOff => 'Desativado';

  @override
  String get warpModeOffHint => 'O WARP não é usado.';

  @override
  String get failWarpGaveUp =>
      'O WARP não conseguiu conectar. Tente novamente.';

  @override
  String get resetSettings => 'Redefinir configurações';

  @override
  String get resetSettingsText =>
      'Tem certeza de que quer voltar às configurações padrão?';

  @override
  String get reset => 'Redefinir';

  @override
  String get resetSettingsDone => 'Configurações redefinidas';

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
  String get psiphonStartCountry => 'País inicial do Psiphon';

  @override
  String psiphonFinalWarpExit(String country) {
    return 'Saída final WARP: $country';
  }

  @override
  String get psiphonWarpCountryAuto => 'País WARP: automático';

  @override
  String get psiphonReverseProtocolNote =>
      'Psiphon → WARP precisa de um protocolo de camada MASQUE; mudou para MASQUE.';

  @override
  String get psiphonCountry => 'País';

  @override
  String get psiphonAutomaticHint =>
      'O Psiphon escolhe o país de saída por você.';

  @override
  String get psiphonCountryUnavailable => 'Indisponível agora';

  @override
  String get psiphonExitBadge => 'Saída';

  @override
  String psiphonActualExit(String country) {
    return 'Saída real: $country';
  }

  @override
  String get psiphonNoCountries => 'Ainda sem países';

  @override
  String get psiphonNoCountriesHint =>
      'Conecte-se uma vez e os países disponíveis aparecerão aqui.';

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
  String get psiphonAdvanced => 'Configurações avançadas';

  @override
  String get psiphonUdpNote =>
      'Nas rotas Psiphon só o DNS usa UDP; o restante do UDP (chamadas, jogos, QUIC) é bloqueado e nunca enviado direto.';

  @override
  String get psiphonErrorBusy =>
      'Outra operação do Psiphon já está em andamento.';

  @override
  String get psiphonErrorConnected => 'Desconecte-se antes desta ação.';

  @override
  String get psiphonErrorEngineMissing =>
      'O motor Psiphon não está nesta versão.';

  @override
  String get psiphonErrorConfig =>
      'A configuração do Psiphon não está disponível.';

  @override
  String get psiphonErrorProbe =>
      'A conexão não transportou tráfego. Tente outro país ou protocolo.';

  @override
  String get psiphonErrorStart => 'O motor de conexão não pôde iniciar.';

  @override
  String get psiphonErrorGeneric => 'Algo deu errado. Tente novamente.';

  @override
  String get psiphonPencilCommon => 'Comum';

  @override
  String get psiphonPencilScan => 'Modo de varredura';

  @override
  String get psiphonScanTurbo => 'Turbo';

  @override
  String get psiphonValueBalanced => 'Equilibrado';

  @override
  String get psiphonScanThorough => 'Completo';

  @override
  String get psiphonScanVerified => 'Verificado';

  @override
  String get psiphonScanIronclad => 'Blindado';

  @override
  String get psiphonPencilObfuscation => 'Ofuscação';

  @override
  String get psiphonValueAuto => 'Auto';

  @override
  String get psiphonValueOff => 'Desligado';

  @override
  String get psiphonObfuscationLight => 'Leve';

  @override
  String get psiphonObfuscationFirewall => 'Firewall';

  @override
  String get psiphonObfuscationGfw => 'GFW';

  @override
  String get psiphonObfuscationAggressive => 'Agressivo';

  @override
  String get psiphonPencilIpVersion => 'Versão IP';

  @override
  String get psiphonIpBoth => 'IPv4 + IPv6';

  @override
  String get psiphonPencilDns => 'DNS dentro do túnel';

  @override
  String get psiphonPencilDnsHint =>
      'Até 4 endereços IP, separados por vírgulas. Vazio: padrão.';

  @override
  String get psiphonPencilExitCountry => 'País de saída WARP';

  @override
  String get psiphonPencilExitHint =>
      'O país de saída WARP é escolhido automaticamente.';

  @override
  String get psiphonPencilQuickReconnect => 'Reconexão rápida';

  @override
  String get psiphonPencilQuickReconnectHint =>
      'Reconectar rapidamente após uma queda.';

  @override
  String get psiphonPencilReconnectDelay => 'Atraso de reconexão (segundos)';

  @override
  String get psiphonPencilZeroDefault => '0 ou vazio: padrão.';

  @override
  String get psiphonPencilTransport => 'Transporte';

  @override
  String get psiphonPencilEndpoint => 'Endpoint';

  @override
  String get psiphonPencilOuterEndpoint => 'Endpoint externo';

  @override
  String get psiphonPencilInnerEndpoint => 'Endpoint interno';

  @override
  String get psiphonPencilEndpointHint => 'IP:porta. Vazio: automático.';

  @override
  String get psiphonPencilSni => 'SNI';

  @override
  String get psiphonPencilSniHint =>
      'Uma predefinição ou um nome de host, ex. example.com.';

  @override
  String get psiphonPencilFragment => 'Fragmentação TLS';

  @override
  String get psiphonPencilFragmentSize => 'Tamanho do fragmento (bytes)';

  @override
  String get psiphonPencilFragmentDelay => 'Atraso do fragmento (ms)';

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
      'Códigos de país separados por vírgulas, ex. DE, NL.';

  @override
  String get psiphonPencilConnection => 'Conexão';

  @override
  String get psiphonConnectionCdn => 'CDN';

  @override
  String get psiphonConnectionDirect => 'Direto';

  @override
  String get psiphonPencilCdnSets => 'Conjuntos CDN';

  @override
  String get psiphonPencilCdnHint => 'Escolha pelo menos um.';

  @override
  String get psiphonPencilReadyTimeout =>
      'Tempo limite de prontidão (segundos)';

  @override
  String get psiphonPencilReadyTimeoutHint => '10 a 600. Padrão: 180.';

  @override
  String psiphonPencilResetProtocol(String protocol) {
    return 'Redefinir $protocol';
  }

  @override
  String get psiphonPencilResetAll =>
      'Redefinir todas as configurações avançadas';

  @override
  String get psiphonPencilResetProtocolBody =>
      'As configurações avançadas deste protocolo voltam aos padrões. Nada é salvo até você tocar em Salvar.';

  @override
  String get psiphonPencilResetAllBody =>
      'Todas as configurações avançadas voltam aos padrões. Rota, protocolo e país permanecem. Nada é salvo até você tocar em Salvar.';

  @override
  String get psiphonPencilSaved => 'Configurações avançadas salvas.';

  @override
  String get psiphonPencilSavedLive =>
      'Salvo e aplicado. As novas configurações passaram tráfego, então permanecem.';

  @override
  String get psiphonPencilRolledBack =>
      'Suas configurações anteriores ainda estão em uso.';

  @override
  String get psiphonPencilErrorDns =>
      'Insira até 4 endereços IP de DNS válidos.';

  @override
  String get psiphonPencilErrorReconnectDelay =>
      'O atraso de reconexão deve ser de 0 a 120 segundos.';

  @override
  String get psiphonPencilErrorEndpoint =>
      'Insira um endpoint como IP:porta ou deixe vazio.';

  @override
  String get psiphonPencilErrorEndpointsDiffer =>
      'Os endpoints externo e interno devem ser diferentes.';

  @override
  String get psiphonPencilErrorSni =>
      'Insira uma predefinição ou um nome de host válido para SNI.';

  @override
  String get psiphonPencilErrorFragmentSize =>
      'O tamanho do fragmento deve ser de 0 a 512.';

  @override
  String get psiphonPencilErrorFragmentDelay =>
      'O atraso do fragmento deve ser de 0 a 1000 ms.';

  @override
  String get psiphonPencilErrorKeepalive =>
      'Keepalive deve ser de 0 a 120 segundos.';

  @override
  String get psiphonPencilErrorNat64 =>
      'Insira códigos de país separados por vírgulas, ex. DE, NL.';

  @override
  String get psiphonPencilErrorCdnSets => 'Escolha pelo menos um conjunto CDN.';

  @override
  String get psiphonPencilErrorReadyTimeout =>
      'O tempo limite de prontidão deve ser de 10 a 600 segundos.';

  @override
  String get psiphonErrorInvalidSettings =>
      'Algumas configurações não são válidas. Verifique e tente novamente.';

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
      'O motor procura o melhor endpoint por conta própria e guarda-o automaticamente. Pode demorar alguns minutos.';

  @override
  String get psiphonScanStart => 'Start scan';

  @override
  String get psiphonScanCancel => 'Cancel scan';

  @override
  String psiphonScanRunning(String elapsed) {
    return 'A verificar… $elapsed';
  }

  @override
  String psiphonScanFound(String elapsed) {
    return 'Endpoint encontrado e guardado ($elapsed).';
  }

  @override
  String psiphonScanNotFound(String elapsed) {
    return 'Nenhum endpoint encontrado ($elapsed). O endpoint anterior foi mantido.';
  }

  @override
  String get psiphonScanCancelled =>
      'Verificação cancelada. O endpoint anterior foi mantido.';

  @override
  String get psiphonScanFailed => 'The scan could not finish.';

  @override
  String get psiphonActionsDisconnectedOnly =>
      'Disconnect before using these actions.';

  @override
  String get psiphonCatalogConfig => 'Configuração';

  @override
  String get psiphonCatalogHint =>
      'Fornecida pelo seu serviço. As suas alterações são guardadas separadamente para cada configuração.';

  @override
  String get psiphonCatalogEdited => 'Editada';

  @override
  String get psiphonCatalogResetProtocolBody =>
      'As definições deste protocolo voltam à configuração fornecida. Nada é guardado até tocar em Guardar.';

  @override
  String get psiphonCatalogResetAllBody =>
      'Todas as definições voltam à configuração fornecida, incluindo a rota, o protocolo e o país. Nada é guardado até tocar em Guardar.';

  @override
  String get psiphonSettings => 'Definições do Psiphon';

  @override
  String psiphonConnectedTo(String country) {
    return 'Ligado a $country';
  }

  @override
  String get psiphonCountryWarpOnly => 'Não é usado na rota só WARP.';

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
