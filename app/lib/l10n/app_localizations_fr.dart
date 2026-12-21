// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'BlueGate VPN';

  @override
  String get navOverview => 'Aperçu';

  @override
  String get navAccounts => 'Comptes';

  @override
  String get navSettings => 'Paramètres';

  @override
  String get stateConnected => 'Connecté';

  @override
  String get stateConnecting => 'Connexion…';

  @override
  String get stateDisconnecting => 'Déconnexion…';

  @override
  String get stateWaiting => 'En attente';

  @override
  String get waitingForAccount =>
      'Ajoutez un Firefox Account sur la page Comptes pour vous connecter.';

  @override
  String get waitingForEnabledAccount =>
      'Tous les comptes sont désactivés. Activez-en un sur la page Comptes.';

  @override
  String get stateError => 'Erreur';

  @override
  String get stateUnknown => 'Inconnu';

  @override
  String get restartProxy => 'Redémarrer le proxy';

  @override
  String copied(String value) {
    return '$value copié';
  }

  @override
  String get activeAccount => 'Compte actif';

  @override
  String get noActiveAccount => 'Aucun compte actif';

  @override
  String get quotaNotRead => 'Consommation pas encore vérifiée';

  @override
  String get unlimited => 'Illimité';

  @override
  String usedOf(String used, String limit) {
    return '$used utilisés sur $limit';
  }

  @override
  String resets(String date) {
    return 'remise à zéro le $date';
  }

  @override
  String switchAt(int percent) {
    return 'Changement de compte à $percent %';
  }

  @override
  String get publicIp => 'IP publique';

  @override
  String get testConnection => 'Tester la connexion';

  @override
  String get testing => 'Test en cours…';

  @override
  String get testFailed => 'Échec';

  @override
  String milliseconds(int value) {
    return '$value ms';
  }

  @override
  String get justNow => 'à l\'instant';

  @override
  String minutesAgo(int n) {
    return 'il y a $n min';
  }

  @override
  String hoursAgo(int n) {
    return 'il y a $n h';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count jours',
      one: 'il y a 1 jour',
    );
    return '$_temp0';
  }

  @override
  String atTime(String time) {
    return 'à $time';
  }

  @override
  String durationDays(int d, int h) {
    return '$d j $h h';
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
    return 'Chaque Firefox Account dispose de $size de données par mois. Vous pouvez en ajouter plusieurs : quand l’un est épuisé, l’application passe d’elle-même au suivant.';
  }

  @override
  String get accountsGuideUnlimited =>
      'Les comptes Firefox ont actuellement des données illimitées.';

  @override
  String accountsOrderNote(int percent) {
    return 'Dans l’ordre de cette liste : chacun jusqu’à $percent %, le dernier jusqu’à épuisement de ses données.';
  }

  @override
  String get addAccount => 'Ajouter un compte';

  @override
  String lowQuotaNotice(String size) {
    return 'Les données de ce compte sont presque épuisées. Ajoutez un autre compte pour obtenir $size de plus.';
  }

  @override
  String get noAccounts => 'Aucun compte pour l\'instant';

  @override
  String get noAccountsHint =>
      'Ajoutez un Firefox Account pour vous connecter.';

  @override
  String get delayTestFailed =>
      'Impossible de mesurer le délai des serveurs. Vérifiez votre connexion.';

  @override
  String get delayFromLastTest => 'Du test précédent';

  @override
  String get createAccountTitle => 'Pas de Firefox Account ?';

  @override
  String get createAccountHint =>
      'Créez-en un gratuitement sur accounts.firefox.com, puis revenez et appuyez sur Ajouter un compte.';

  @override
  String get moveUp => 'Monter';

  @override
  String get moveDown => 'Descendre';

  @override
  String get statusActive => 'Actif';

  @override
  String get statusReady => 'Prêt';

  @override
  String get statusNeedsSignIn => 'Reconnexion requise';

  @override
  String get statusReserved => 'Réservé';

  @override
  String get statusUnavailable => 'Indisponible';

  @override
  String statusUnavailableUntil(String date) {
    return 'Indisponible jusqu\'au $date';
  }

  @override
  String get statusDisabled => 'Désactivé';

  @override
  String get statusEnabled => 'Activé';

  @override
  String get useNow => 'Utiliser maintenant';

  @override
  String get signInAgain => 'Se reconnecter';

  @override
  String reasonQuotaThreshold(int percent) {
    return 'Ce compte a utilisé $percent % de ses données ; le compte suivant a pris le relais.';
  }

  @override
  String get reasonQuotaExhausted =>
      'Les données du mois sont épuisées ; il sera réutilisé après la remise à zéro mensuelle.';

  @override
  String get reasonSignInRequired =>
      'Reconnectez-vous pour utiliser ce compte.';

  @override
  String get reasonSignInConfirm =>
      'Mozilla demande de confirmer la connexion : appuyez sur « Se reconnecter » (seul le code est nécessaire).';

  @override
  String reasonSignInFailed(String detail) {
    return 'La connexion automatique a échoué ($detail). Reconnectez-vous.';
  }

  @override
  String reasonSignInWait(String time) {
    return 'La dernière connexion automatique a cessé de fonctionner peu après ; prochain essai à $time.';
  }

  @override
  String reasonSignInRetry(String detail, String time) {
    return 'La connexion automatique n’a pas abouti ($detail) ; nouvel essai à $time.';
  }

  @override
  String get reasonNotEntitled =>
      'Mozilla a refusé ce compte ; nouvel essai plus tard.';

  @override
  String get more => 'Plus';

  @override
  String get refreshQuota => 'Actualiser la consommation';

  @override
  String get remove => 'Supprimer';

  @override
  String get removeTitle => 'Supprimer le compte ?';

  @override
  String removeBody(String name) {
    return '$name et ses identifiants enregistrés seront supprimés de cet appareil. Vous pourrez l\'ajouter à nouveau plus tard.';
  }

  @override
  String get unlimitedQuota => 'Données illimitées';

  @override
  String get signInTitle => 'Connexion au compte';

  @override
  String get signInIntro => 'Connectez-vous avec un Firefox Account.';

  @override
  String get email => 'E-mail';

  @override
  String get emailInvalid => 'Saisissez l\'e-mail du compte';

  @override
  String get password => 'Mot de passe';

  @override
  String get passwordEmpty => 'Saisissez le mot de passe';

  @override
  String get show => 'Afficher';

  @override
  String get hide => 'Masquer';

  @override
  String get signIn => 'Se connecter';

  @override
  String get continueLabel => 'Continuer';

  @override
  String get done => 'Terminé';

  @override
  String get close => 'Fermer';

  @override
  String get noBrowserTitle => 'Pas de navigateur sur cet appareil';

  @override
  String get noBrowserText =>
      'Ouvrez cette adresse sur votre téléphone ou votre ordinateur :';

  @override
  String get cancel => 'Annuler';

  @override
  String get back => 'Back';

  @override
  String get tryAgain => 'Réessayer';

  @override
  String get signingIn => 'Connexion au compte…';

  @override
  String get accountReady => 'Compte prêt';

  @override
  String get accountReadyHint => 'Il a été ajouté en fin de liste.';

  @override
  String get captchaLabel => 'Caractères de l\'image';

  @override
  String get codeLabel => 'Code';

  @override
  String get captchaBroken => 'L\'image CAPTCHA n\'a pas pu être affichée.';

  @override
  String stepEmailCode(String email) {
    return 'Mozilla a envoyé un code à $email. Saisissez-le ici.';
  }

  @override
  String get stepTotp =>
      'Saisissez le code de votre application d\'authentification.';

  @override
  String stepUnblockCode(String email) {
    return 'Mozilla juge cette connexion inhabituelle et a envoyé un code de déblocage à $email. Saisissez-le ici.';
  }

  @override
  String get stepCaptcha => 'Tapez les caractères de l\'image.';

  @override
  String stepEmailLink(String email) {
    return 'Ouvrez le lien de confirmation envoyé par Mozilla à $email. La suite se fait automatiquement.';
  }

  @override
  String get signInFailed => 'Le compte n\'a pas été ajouté.';

  @override
  String get signInCancelled => 'Connexion annulée.';

  @override
  String get signInNoAccount =>
      'Aucun Firefox Account n\'existe pour cette adresse.';

  @override
  String get signInNoAccountHint =>
      'Vérifiez l\'adresse, ou créez avec elle un Firefox Account gratuit sur le site de Mozilla, confirmez-le depuis votre boîte de réception, puis ajoutez-le ici.';

  @override
  String get createAccountButton => 'Créer un Firefox Account';

  @override
  String get signInWrongPassword => 'Mot de passe incorrect.';

  @override
  String get signInNoPassword =>
      'Ce compte n\'a pas de mot de passe : il a été créé avec la connexion Google ou Apple. Définissez un mot de passe, puis connectez-vous ici avec.';

  @override
  String get setPasswordButton => 'Définir un mot de passe';

  @override
  String get signInTooManyAttempts =>
      'Trop de tentatives. Patientez un peu, puis réessayez.';

  @override
  String get signInUnblockRejected =>
      'Le code de déblocage n\'a pas été accepté. Utilisez le code du dernier e-mail de Mozilla.';

  @override
  String get signInWrongCode =>
      'Code incorrect ou expiré. Utilisez le code du dernier e-mail de Mozilla ; un ancien code ne fonctionne plus dès qu\'un nouveau est envoyé.';

  @override
  String get signInWrongTotp =>
      'Code incorrect. Saisissez le code que l\'application d\'authentification affiche maintenant.';

  @override
  String get signInTooManyCodes =>
      'Trop de codes incorrects. Recommencez la connexion.';

  @override
  String get signInTimedOut =>
      'La connexion a pris trop de temps. Recommencez.';

  @override
  String get signInNetwork =>
      'Impossible de joindre Mozilla. Vérifiez votre accès à Internet et réessayez.';

  @override
  String get signInDns =>
      'Le DNS n\'a pas répondu. Activez le DNS du système dans les réglages, ou réinitialisez les réglages.';

  @override
  String get coreConnecting => 'Connexion au moteur…';

  @override
  String get coreLost => 'Connexion au moteur perdue. Nouvelle tentative…';

  @override
  String get cantReachCore => 'Impossible de joindre le moteur';

  @override
  String get startingCore => 'Démarrage du moteur…';

  @override
  String get retry => 'Réessayer';

  @override
  String errNoCore(String path) {
    return 'Le moteur est introuvable dans le dossier de l\'application ($path).';
  }

  @override
  String errCoreExited(String detail) {
    return 'Le moteur s\'est arrêté : $detail';
  }

  @override
  String get errNotAnswering => 'Le moteur ne répond pas.';

  @override
  String get errRefused =>
      'Le moteur a refusé l\'application ; il appartient peut-être à une autre installation.';

  @override
  String get settingsTitle => 'Paramètres';

  @override
  String get settingsNoMatch => 'Aucun résultat';

  @override
  String get sectionGeneral => 'Général';

  @override
  String get language => 'Langue';

  @override
  String get languageSystem => 'Langue du système';

  @override
  String get theme => 'Thème';

  @override
  String get themeSystem => 'Système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get closeBehavior => 'À la fermeture de la fenêtre';

  @override
  String get closeAsk => 'Toujours demander';

  @override
  String get closeTray => 'Réduire dans la zone de notification';

  @override
  String get closeQuit => 'Quitter l\'application';

  @override
  String get sectionConnection => 'Connexion';

  @override
  String get localProxy => 'Proxy local';

  @override
  String get systemProxy => 'Proxy système';

  @override
  String get sectionRouting => 'Routage';

  @override
  String get routingDirect => 'Connexion directe pour les sites locaux';

  @override
  String get routingDirectHint =>
      'Les sites et IP du pays choisi contournent le VPN : ils s\'ouvrent plus vite et vous économisez des données.';

  @override
  String get region => 'Pays';

  @override
  String get regionIr => 'Iran';

  @override
  String get regionCn => 'Chine';

  @override
  String get regionRu => 'Russie';

  @override
  String get regionAf => 'Afghanistan';

  @override
  String get regionTr => 'Turquie';

  @override
  String get regionId => 'Indonésie';

  @override
  String get regionBr => 'Brésil';

  @override
  String get regionNone => 'Aucun';

  @override
  String get saved => 'Enregistré';

  @override
  String get dataFolder => 'Dossier de données';

  @override
  String get openFolder => 'Ouvrir le dossier';

  @override
  String get unofficialNote => 'Client non officiel. Non affilié à Mozilla.';

  @override
  String get closeTitle => 'Fermer la fenêtre ?';

  @override
  String get closeBody =>
      'Réduite dans la zone de notification, l\'application garde le VPN connecté. Si vous quittez, le VPN se déconnecte.';

  @override
  String get rememberChoice => 'Mémoriser mon choix';

  @override
  String get minimizeToTray => 'Réduire';

  @override
  String get quit => 'Quitter';

  @override
  String get trayOpen => 'Ouvrir';

  @override
  String get trayQuit => 'Quitter';

  @override
  String get trayProxyOnly => 'Service proxy seul';

  @override
  String get traySetSystemProxy => 'Définir le proxy système';

  @override
  String errPortInUse(String port) {
    return 'Le port $port est utilisé par un autre programme ; l\'application ne peut donc pas joindre son moteur.';
  }

  @override
  String proxyPortInUse(String port) {
    return 'Le port $port est utilisé par un autre programme ; le proxy ne peut donc pas démarrer.';
  }

  @override
  String get changePort => 'Changer de port';

  @override
  String get portDialogTitle => 'Choisir un port';

  @override
  String portDialogBody(String port) {
    return 'Le port $port est occupé. Un port libre est proposé ci-dessous ; vous pouvez en saisir un autre.';
  }

  @override
  String get portChangeBody =>
      'Les applications se connectent à ce port. Choisissez-en un entre 1024 et 65535.';

  @override
  String get portLabel => 'Port';

  @override
  String get portInvalid => 'Saisissez un port entre 1024 et 65535';

  @override
  String get portBusy => 'Ce port est aussi occupé';

  @override
  String get portInUse => 'Un autre programme utilise ce port';

  @override
  String get save => 'Enregistrer';

  @override
  String get proxyPort => 'Port du proxy';

  @override
  String get appPort => 'Port de l\'application';

  @override
  String get welcomeTitle => 'Bienvenue';

  @override
  String get welcomeBody =>
      'Choisissez votre langue et votre pays. Les sites de votre pays s\'ouvrent directement, sans le VPN : c\'est plus rapide et vous économisez des données.';

  @override
  String get start => 'Commencer';

  @override
  String routingSuggestTitle(String country) {
    return 'Connexion directe pour $country ?';
  }

  @override
  String routingSuggestBody(String country) {
    return 'Les sites et IP locaux ($country) s\'ouvriraient directement, sans le VPN. Vous pourrez modifier cela dans Routage.';
  }

  @override
  String get yes => 'Oui';

  @override
  String get notNow => 'Plus tard';

  @override
  String get navServers => 'Serveurs';

  @override
  String get navLogs => 'Journaux';

  @override
  String get realDelay => 'Latence réelle';

  @override
  String noticePort(String port) {
    return 'Le proxy de Mozilla ne se connecte pas au port $port. Seuls les ports 80, 443, 8080 et 8443 passent par le VPN.';
  }

  @override
  String get noticeCommand =>
      'Ce type de connexion n\'est pas pris en charge par le VPN.';

  @override
  String noticeTimes(int count, String time) {
    return '$count fois, la dernière $time';
  }

  @override
  String get dismiss => 'Ignorer';

  @override
  String get modeRecommended => 'Recommandé';

  @override
  String get modeFastest => 'Le plus rapide';

  @override
  String get modeRecommendedHint => 'Mozilla choisit l\'emplacement pour vous.';

  @override
  String get modeFastestHint =>
      'L\'emplacement avec la latence la plus faible à chaque connexion.';

  @override
  String get testDelay => 'Tester la latence réelle';

  @override
  String get testingDelay => 'Test en cours… cela peut prendre une minute';

  @override
  String get search => 'Rechercher';

  @override
  String get noAnswer => 'Pas de réponse';

  @override
  String get noLocationAnswered =>
      'Les serveurs sont bloqués sur cet accès à Internet. Appuyez sur le bouton de connexion de la page d\'accueil ; l\'application trouve elle-même un moyen de contourner le blocage. Puis testez à nouveau.';

  @override
  String get dataUsage => 'Consommation de données';

  @override
  String get usageToday => 'Aujourd\'hui';

  @override
  String get usageYesterday => 'Hier';

  @override
  String get usageNone => 'Rien n\'a encore été consommé.';

  @override
  String get usageDown => 'Téléchargement';

  @override
  String get usageUp => 'Envoi';

  @override
  String get usageVpn => 'Trafic VPN';

  @override
  String get usageDirect => 'Trafic direct';

  @override
  String get usageReset => 'Réinitialiser la consommation';

  @override
  String get usageResetTitle => 'Réinitialiser la consommation';

  @override
  String get usageResetBody =>
      'Les statistiques de consommation de tous les jours seront effacées. Cette action est irréversible.';

  @override
  String get usageResetConfirm => 'Réinitialiser';

  @override
  String get usageTotal => 'Total';

  @override
  String get usageAll => 'Tout';

  @override
  String get usageWeek => '7 derniers jours';

  @override
  String get usageMonth => '30 derniers jours';

  @override
  String usagePage(int page, int pages) {
    return 'Page $page sur $pages';
  }

  @override
  String get usageNewer => 'Jours plus récents';

  @override
  String get usageOlder => 'Jours plus anciens';

  @override
  String delayProgress(int done, int total) {
    return '$done sur $total testés';
  }

  @override
  String get stopDelayTest => 'Arrêter';

  @override
  String testedAgo(String ago) {
    return 'Testé $ago';
  }

  @override
  String delaySummary(int answered, int total) {
    return '$answered sur $total ont répondu';
  }

  @override
  String get noServers =>
      'Aucun serveur pour l\'instant. Ils apparaîtront dès que la connexion à Mozilla sera établie.';

  @override
  String get levelAll => 'Tous';

  @override
  String get filter => 'Filtrer';

  @override
  String get follow => 'Défilement auto';

  @override
  String get clear => 'Effacer';

  @override
  String get copyAll => 'Tout copier';

  @override
  String get logsCopied => 'Journaux copiés';

  @override
  String get noLogs => 'Aucune ligne de journal pour l\'instant.';

  @override
  String get sectionAccounts => 'Changement automatique de compte';

  @override
  String get switchThreshold => 'Changer de compte à';

  @override
  String get switchThresholdHint =>
      'Le compte suivant prend le relais lorsque ce pourcentage des données est consommé.';

  @override
  String get signInMethod => 'Méthode de connexion';

  @override
  String get signInMethodBrowser => 'Connexion par le navigateur';

  @override
  String get signInMethodApi => 'Connexion directe';

  @override
  String get browserSignInBroken =>
      'La page de connexion n\'a pas pu être ouverte.';

  @override
  String get browserSignInBlocked =>
      'Mozilla n’a pas terminé la dernière étape de l’ajout du compte (HTTP 406).';

  @override
  String get browserSignInFallback => 'Connexion avec e-mail et mot de passe';

  @override
  String get backupExport => 'Enregistrer une sauvegarde';

  @override
  String get backupImport => 'Importer une sauvegarde';

  @override
  String backupSaved(String name) {
    return 'Enregistré : $name';
  }

  @override
  String get backupImportTitle => 'Ajouter ces comptes ?';

  @override
  String get backupAccountExists =>
      'Déjà ajouté ; sa connexion sera reprise du fichier';

  @override
  String get backupImportAction => 'Ajouter';

  @override
  String backupImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comptes ajoutés',
      one: '1 compte ajouté',
    );
    return '$_temp0';
  }

  @override
  String get sectionDns => 'DNS';

  @override
  String get dnsPreset => 'Serveurs DNS';

  @override
  String get dnsSystem => 'Système';

  @override
  String get dnsAuto => 'Auto (Cloudflare, Google, Quad9)';

  @override
  String get dnsCustom => 'Personnalisé';

  @override
  String get dnsCustomHint =>
      'Un par ligne : https://…/dns-query, tls://… ou une adresse IP.';

  @override
  String get dnsFallback => 'Utiliser le DNS du système en secours';

  @override
  String get testDns => 'Tester le DNS';

  @override
  String get transport => 'Protocole';

  @override
  String get transportH3 => 'HTTP/3 (QUIC)';

  @override
  String get ipVersion => 'Version IP';

  @override
  String get ipVersionAuto => 'Automatique (IPv4 d\'abord, puis IPv6)';

  @override
  String get ipVersionDual => 'Les deux à la fois (dual-stack)';

  @override
  String get ipVersionV6First => 'IPv6 d\'abord, puis IPv4';

  @override
  String get ipVersionV4 => 'IPv4 uniquement';

  @override
  String get ipVersionV6 => 'IPv6 uniquement';

  @override
  String get tunMtu => 'MTU';

  @override
  String get tunMtuHint =>
      'Taille des paquets de l\'interface VPN, de 1280 à 9000. Vide : automatique.';

  @override
  String get tunMtuInvalid => 'Un nombre de 1280 à 9000, ou vide';

  @override
  String get transportH2 => 'HTTP/2 (TCP)';

  @override
  String get transportH1 => 'HTTP/1.1 (TLS)';

  @override
  String get directRules => 'Direct';

  @override
  String get directRulesHint =>
      'Les sites et adresses de cette liste s’ouvrent sans le VPN, directement par votre propre connexion. Les règles du pays choisi y sont déjà : ajoutez, modifiez ou supprimez des lignes. Choisir un autre pays les remplace par les siennes.';

  @override
  String get restoreRegionRules => 'Rétablir les règles du pays';

  @override
  String get blockRules => 'Bloquer';

  @override
  String get blockRulesHint =>
      'Les sites et adresses de cette liste ne s’ouvrent pas du tout, ni directement ni par le VPN : pour les publicités ou les sites que vous ne voulez jamais ouvrir.';

  @override
  String get rulesTitle => 'Règles';

  @override
  String get ruleSyntaxTitle => 'Comment écrire une règle';

  @override
  String get resolveDomains => 'Appliquer les règles IP aux domaines';

  @override
  String get routingLists => 'Fichiers Geo';

  @override
  String get listSource => 'Source des listes';

  @override
  String get listSourceCustom => 'Saisie manuelle';

  @override
  String listsUpdatedAgo(String ago) {
    return 'Mis à jour $ago';
  }

  @override
  String get updateLists => 'Mettre à jour les fichiers Geo';

  @override
  String get listsUpdated => 'Les fichiers Geo ont été mis à jour.';

  @override
  String get testDestination => 'Vérifier le routage d\'un site';

  @override
  String get destinationHint => 'Un nom, une adresse ou une URL';

  @override
  String get check => 'Vérifier';

  @override
  String get routeDirect => 'Passe en direct';

  @override
  String get routeProxy => 'Passe par le VPN';

  @override
  String get routeBlock => 'Bloqué';

  @override
  String ruleMatched(String rule) {
    return 'Règle : $rule';
  }

  @override
  String get portRefusedNote =>
      'Le proxy de Mozilla ne se connecte pas à ce port.';

  @override
  String get sectionAdvanced => 'Avancé';

  @override
  String get tlsFragment => 'Fragmentation TLS';

  @override
  String get tlsFragmentAuto => 'Automatique';

  @override
  String get tlsFragmentAutoHint =>
      'Essaie d’autres méthodes si la connexion habituelle échoue.';

  @override
  String get tlsFragmentOff => 'Désactivé';

  @override
  String get tlsFragmentFirstByte => 'Premier octet';

  @override
  String get tlsFragmentSni => 'Nom du serveur (SNI)';

  @override
  String get tlsFragmentFirstByteHint =>
      'Coupe l\'en-tête TLS au premier octet (0x16)';

  @override
  String get tlsFragmentSniHint =>
      'Répartit le nom du serveur (SNI) sur plusieurs paquets TCP';

  @override
  String get tlsFragmentRecord => 'Enregistrement TLS';

  @override
  String get tlsFragmentRecordHint =>
      'Répartit le nom du serveur (SNI) sur deux enregistrements TLS';

  @override
  String get tlsFragmentOffHint => 'Connexion TLS normale';

  @override
  String get sectionBypass => 'Mozilla settings';

  @override
  String get sharedRelay => 'Relais partagé';

  @override
  String get sharedRelayHint =>
      'Utiliser les relais partagés de l’application si Mozilla bloque votre région. Un relais personnel activé est prioritaire.';

  @override
  String get personalRelay => 'Relais personnel';

  @override
  String get apiRelay => 'Serveur relais';

  @override
  String get apiRelayUse => 'Utiliser le serveur relais';

  @override
  String get apiRelayHint =>
      'Votre propre Cloudflare Worker, ou relay.php sur votre hébergement.\nUtilisé seulement quand Mozilla ne répond pas directement : la connexion, les comptes et la liste des serveurs passent par lui, pas le trafic du VPN.';

  @override
  String get upstreamProxy => 'Proxy amont';

  @override
  String get upstreamProxyOn => 'Proxy amont activé';

  @override
  String get upstreamProxyAddress => 'Adresse du proxy';

  @override
  String get upstreamProxyPort => 'Port';

  @override
  String get upstreamProxyHint =>
      'La connexion à Mozilla passe par ce proxy, pour les réseaux qui bloquent ou ralentissent Mozilla.\nSi le proxy tourne sur cet appareil, laissez-le hors du VPN.';

  @override
  String get upstreamProxyInvalid =>
      'Saisissez l\'adresse du proxy, par exemple 127.0.0.1.';

  @override
  String get upstreamProxyInvalidPort => 'Saisissez un port de 1 à 65535.';

  @override
  String get upstreamProxyOwn =>
      'C\'est le proxy de cette application. Saisissez-en un autre.';

  @override
  String get apiRelayInvalid => 'Doit être une adresse https://.';

  @override
  String get listenAddress => 'Accès au proxy';

  @override
  String get listenLocal => '127.0.0.1 · cet appareil uniquement';

  @override
  String get listenAll => '0.0.0.0 · tous les réseaux (LAN)';

  @override
  String get proxyUsername => 'Nom d\'utilisateur du proxy';

  @override
  String get proxyPassword => 'Mot de passe du proxy';

  @override
  String get proxyLoginHint =>
      'Les applications doivent s\'identifier avec ces informations. Laissez les deux vides pour ne pas exiger d\'identification.';

  @override
  String get loginBothOrNone =>
      'Remplissez les deux, ou laissez les deux vides.';

  @override
  String get proxyLogin => 'Identifiants du proxy';

  @override
  String get idleSleep => 'Veille après inactivité';

  @override
  String get sleepNever => 'Jamais';

  @override
  String sleepMinutes(int count) {
    return '$count minutes';
  }

  @override
  String get sleepHour => '1 heure';

  @override
  String get showPublicIp => 'Afficher l\'IP publique';

  @override
  String get speedInNotification => 'Afficher la vitesse dans la notification';

  @override
  String get showAppModeSwitch => 'Changement rapide de mode VPN';

  @override
  String get liveTraffic => 'Débit actuel';

  @override
  String get totalTraffic => 'Trafic total';

  @override
  String get verboseLogs => 'Journaux détaillés';

  @override
  String get webDashboard => 'Tableau de bord web';

  @override
  String get webDashboardOpen => 'Ouvrir';

  @override
  String get webDashboardHint => 'Paramètres avancés et plus d\'outils';

  @override
  String numberInvalid(int min, int max) {
    return 'Saisissez un nombre entre $min et $max';
  }

  @override
  String get notifySwitchedTitle => 'Changement de compte';

  @override
  String notifySwitchedBody(String name) {
    return 'Vous utilisez maintenant $name.';
  }

  @override
  String get notifySignInTitle => 'Reconnexion requise';

  @override
  String get notifySignInBody => 'Reconnectez un compte sur la page Comptes.';

  @override
  String get navAbout => 'À propos';

  @override
  String get appVersionLabel => 'Version de l\'application';

  @override
  String get coreVersionLabel => 'Version du moteur';

  @override
  String get checkUpdates => 'Rechercher des mises à jour';

  @override
  String get checkingUpdates => 'Vérification…';

  @override
  String get upToDate => 'Vous avez la dernière version.';

  @override
  String updateAvailable(String version) {
    return 'La version $version est disponible.';
  }

  @override
  String updateRequired(String version) {
    return 'Veuillez passer à la version $version. Cette mise à jour est nécessaire.';
  }

  @override
  String get download => 'Télécharger';

  @override
  String updateCheckFailed(String error) {
    return 'Impossible de rechercher des mises à jour : $error';
  }

  @override
  String get updateCheckNoNetwork =>
      'Impossible de joindre BlueGate. Vérifiez votre connexion internet et réessayez.';

  @override
  String get updateNow => 'Mettre à jour';

  @override
  String updateDownloading(String version) {
    return 'Téléchargement de la version $version…';
  }

  @override
  String updateReady(String version) {
    return 'La version $version est prête à être installée.';
  }

  @override
  String updateInstalling(String version) {
    return 'Installation de la version $version. L\'application va se fermer puis se rouvrir.';
  }

  @override
  String updateFailed(String version) {
    return 'Impossible de passer à la version $version.';
  }

  @override
  String updateDone(String version) {
    return 'Mise à jour vers la version $version effectuée.';
  }

  @override
  String updateRolledBack(String version) {
    return 'La mise à jour vers la version $version n\'a pas abouti : l\'application est revenue à la version précédente.';
  }

  @override
  String get tapToConnect => 'Cliquez pour vous connecter';

  @override
  String get tapToDisconnect => 'Cliquez pour vous déconnecter';

  @override
  String get startOnBoot => 'Lancer au démarrage';

  @override
  String get connectOnStartup => 'Se connecter au démarrage';

  @override
  String get autostartShowsWindow => 'Afficher la fenêtre de l\'app';

  @override
  String get proxyServiceActive => 'Service proxy actif';

  @override
  String get navHome => 'Accueil';

  @override
  String get groupApp => 'Application';

  @override
  String get groupNetwork => 'Réseau';

  @override
  String get stateOff => 'Déconnecté';

  @override
  String get tapToConnectPhone => 'Touchez pour vous connecter';

  @override
  String get tapToDisconnectPhone => 'Touchez pour vous déconnecter';

  @override
  String get tapToConnectTv => 'Appuyez sur OK pour vous connecter';

  @override
  String get tapToDisconnectTv => 'Appuyez sur OK pour vous déconnecter';

  @override
  String lanAddress(String address) {
    return 'LAN $address';
  }

  @override
  String get recommendedLocation => 'Emplacement recommandé';

  @override
  String dataLeftOf(String limit) {
    return 'sur $limit';
  }

  @override
  String get homeLocation => 'Emplacement';

  @override
  String get connectedTo => 'Connecté à';

  @override
  String get vpnNotAllowed =>
      'Le VPN a besoin de votre autorisation. Touchez à nouveau le bouton et autorisez-le.';

  @override
  String get dataUsedTitle => 'Données utilisées';

  @override
  String get monthlyData => 'Données';

  @override
  String get bypassApps => 'Proxy par application';

  @override
  String get appClipboardImport => 'Importer depuis le presse-papiers';

  @override
  String get appClipboardExport => 'Exporter vers le presse-papiers';

  @override
  String get appClipboardUnavailable =>
      'Impossible d’accéder au presse-papiers.';

  @override
  String get appClipboardNoMatches =>
      'Aucune application installée ne correspond aux noms de paquets du presse-papiers.';

  @override
  String get appClipboardMerge => 'Fusionner';

  @override
  String get appClipboardReplace => 'Remplacer';

  @override
  String appClipboardImportPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count application(s) installée(s) correspondent. Les ajouter à la sélection actuelle ou la remplacer ?',
    );
    return '$_temp0';
  }

  @override
  String appClipboardImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count application(s) importée(s).',
    );
    return '$_temp0';
  }

  @override
  String appClipboardExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nom(s) de paquet copié(s).',
    );
    return '$_temp0';
  }

  @override
  String get connectRetrying =>
      'Connexion impossible. Vérifiez votre internet.';

  @override
  String get failUnreachable =>
      'Impossible de joindre les serveurs de Mozilla. Essayez une autre connexion Internet.';

  @override
  String get failUpstreamProxy =>
      'Impossible de joindre Mozilla via le proxy amont. Vérifiez qu\'il fonctionne.';

  @override
  String get failInsideVpn =>
      'Cette connexion passe déjà par un VPN. Désactivez-le.';

  @override
  String get failRefused =>
      'Le serveur de Mozilla a refusé la connexion. Réessayez dans quelques minutes.';

  @override
  String get failLocationRefused =>
      'Ce pays n\'est pas ouvert à votre compte. Choisissez un autre pays.';

  @override
  String get useRecommendedLocation => 'Utiliser l\'emplacement recommandé';

  @override
  String exitMismatch(String exit, String chosen) {
    return 'Pays choisi : $chosen ; pays de votre IP : $exit.';
  }

  @override
  String get failSignIn =>
      'La connexion de ce compte a expiré. Reconnectez-vous depuis la page Comptes.';

  @override
  String get failQuota =>
      'Les données de ce mois sont épuisées. Ajoutez un autre compte.';

  @override
  String get failNotEntitled =>
      'Mozilla n\'autorise pas ce compte à utiliser le VPN. Ajoutez un autre compte.';

  @override
  String get failRegion =>
      'Mozilla ne propose pas son service dans votre pays.';

  @override
  String get failServer =>
      'Le service de Mozilla a un problème temporaire. L\'application réessaie d\'elle-même.';

  @override
  String get failNoAccount =>
      'Aucun compte n\'est prêt. Ouvrez la page Comptes.';

  @override
  String get failTestSite =>
      'Connecté au serveur, mais les sites ne s\'ouvrent pas. Essayez un autre pays.';

  @override
  String get failOther => 'Connexion impossible. Réessayez.';

  @override
  String get failNoInternet =>
      'Pas d\'internet. Vérifiez le Wi-Fi ou les données mobiles.';

  @override
  String get waitingForNetwork => 'En attente d\'une connexion internet…';

  @override
  String proxyStartFailed(String port) {
    return 'Le proxy n\'a pas pu démarrer sur le port $port. Choisissez un autre port.';
  }

  @override
  String get connectionSettings => 'Paramètres de connexion';

  @override
  String get appModeExclude => 'Exclure les applications choisies';

  @override
  String get appModeInclude => 'VPN uniquement pour les applications choisies';

  @override
  String get appModeExcludeHint =>
      'Les applications choisies se connectent directement, sans le VPN : par exemple les applications bancaires qui refusent les adresses étrangères.';

  @override
  String get appModeIncludeHint =>
      'Seules les applications choisies passent par le VPN ; les autres se connectent directement.';

  @override
  String get modeAllApps => 'Toutes les apps';

  @override
  String get modeAllAppsHint => 'Toutes les apps passent par le VPN';

  @override
  String get modeSelectedApps => 'Apps sélectionnées';

  @override
  String get modeSelectedAppsHint => 'Seulement les apps sélectionnées';

  @override
  String selectedAppsCount(String count) {
    return 'Apps sélectionnées  $count';
  }

  @override
  String get allTrafficThroughVpn =>
      'Tout le trafic du téléphone passe par le VPN.';

  @override
  String fromRegionList(String region) {
    return 'Suggérée : liste $region';
  }

  @override
  String get modeProxy => 'Proxy';

  @override
  String get connectionMode => 'Mode de connexion';

  @override
  String get modeProxyHint =>
      'Seules les applications configurées pour utiliser le proxy passent par lui.';

  @override
  String get modeSystemProxyHint =>
      'Windows et la plupart des applications passent par le proxy.';

  @override
  String get modeSystemProxyHintOther =>
      'Les navigateurs et la plupart des applications passent par le proxy.';

  @override
  String get suggestedApps => 'Applications suggérées';

  @override
  String get showSystemApps => 'Afficher les applis système';

  @override
  String suggestedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count applications suggérées sélectionnées',
      one: '1 application suggérée sélectionnée',
      zero: 'Les applications suggérées sont déjà sélectionnées',
    );
    return '$_temp0';
  }

  @override
  String get autoSection => 'Automatique';

  @override
  String get locationsSection => 'Emplacements';

  @override
  String get dnsSummaryOk => 'Le DNS chiffré fonctionne';

  @override
  String dnsSummaryFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noms n\'ont pas été résolus',
      one: '1 nom n\'a pas été résolu',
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
          'Le DNS de votre réseau a renvoyé une adresse de filtrage pour $count noms. L\'application ignore ces réponses.',
      one: 'Le DNS de votre réseau a renvoyé une adresse de filtrage pour 1 nom. L\'application ignore cette réponse.',
    );
    return '$_temp0';
  }

  @override
  String get dnsAnswer => 'Réponse :';

  @override
  String get dnsNetworkAnswer => 'DNS du réseau :';

  @override
  String get dnsFiltered => 'filtré';

  @override
  String get rulesSyntaxTitle => 'Une règle par ligne';

  @override
  String get ruleDomain => 'Le site et ses sous-domaines';

  @override
  String get ruleFull => 'Exactement ce nom';

  @override
  String get ruleKeyword => 'Noms contenant le mot';

  @override
  String get ruleGeosite => 'Sites d\'un tag dans les fichiers Geo';

  @override
  String get ruleGeoip => 'Adresses d\'un pays dans les fichiers Geo';

  @override
  String get ruleIp => 'Une adresse ou un réseau';

  @override
  String get modeVpn => 'VPN';

  @override
  String get modeProxyOnly => 'Proxy uniquement';

  @override
  String get noNetwork =>
      'Pas de connexion Internet. Activez le Wi-Fi ou les données mobiles.';

  @override
  String get blockAds => 'Bloquer les publicités';

  @override
  String systemProxyTakenBy(String address) {
    return 'Un autre programme a réglé le proxy système sur $address ; le trafic ne passe donc plus par le VPN.';
  }

  @override
  String get systemProxyTakenOff =>
      'Un autre programme a désactivé le proxy système ; le trafic ne passe donc plus par le VPN.';

  @override
  String get setSystemProxyAgain => 'Le régler à nouveau';

  @override
  String get modeTun => 'TUN';

  @override
  String modeTunHint(String os) {
    return 'Tout le trafic de $os passe par le VPN.';
  }

  @override
  String get osWindows => 'Windows';

  @override
  String get osLinux => 'Linux';

  @override
  String get osMacos => 'macOS';

  @override
  String get tunInstallWaiting =>
      'En attente de l\'autorisation d\'installer le service TUN…';

  @override
  String get tunInstallCancelled =>
      'Le mode TUN a besoin une fois de l\'autorisation administrateur. Elle n\'a pas été donnée : le mode n\'a pas changé.';

  @override
  String tunInstallFailed(String error) {
    return 'Impossible d\'installer le service TUN : $error';
  }

  @override
  String get tunStarting => 'Démarrage du mode TUN…';

  @override
  String get tunFailed => 'Le mode TUN n\'a pas pu démarrer. Nouvel essai…';

  @override
  String get tunLost =>
      'Le mode TUN s\'est arrêté de manière inattendue. Nouvel essai…';

  @override
  String get tunNotRunning => 'Le service TUN ne fonctionne pas. Nouvel essai…';

  @override
  String get tunMissing => 'Le service TUN n\'est pas installé.';

  @override
  String get tunOutdated =>
      'Le service TUN est plus ancien que cette application. Réinstallez-le pour utiliser le mode TUN.';

  @override
  String get tunAppOutdated =>
      'Le service TUN est plus récent que cette application. Mettez l\'application à jour pour utiliser le mode TUN.';

  @override
  String get tunBusy => 'Une autre copie de BlueGate VPN utilise le mode TUN.';

  @override
  String get tunNoDriver =>
      'Le pilote TUN du système n\'est pas disponible. Redémarrez l\'ordinateur et réessayez.';

  @override
  String get tunInstall => 'Installer';

  @override
  String get tunInstallAgain => 'Réinstaller';

  @override
  String get trayTunMode => 'Mode TUN (toutes les applications)';

  @override
  String get removeTunService => 'Supprimer le service TUN';

  @override
  String get removeTunServiceHint =>
      'Supprime le service système utilisé par le mode TUN. Choisir TUN à nouveau le réinstalle.';

  @override
  String get tunServiceRemoved => 'Le service TUN a été supprimé.';

  @override
  String get tunInstallPrompt =>
      'BlueGate VPN veut installer le service du mode TUN.';

  @override
  String get tunRemovePrompt =>
      'BlueGate VPN veut supprimer le service du mode TUN.';

  @override
  String tunRemoveFailed(String error) {
    return 'Impossible de supprimer le service TUN : $error';
  }

  @override
  String get sectionTun => 'Réglages TUN';

  @override
  String get tunPrograms => 'Programmes hors VPN';

  @override
  String get tunProgramsHint =>
      'Ils se connectent directement, sans passer par Mozilla. Seulement pour les programmes qui fonctionnent sans VPN.';

  @override
  String get tunProgramsEmpty => 'Aucun programme pour l\'instant.';

  @override
  String get addProgram => 'Ajouter un programme';

  @override
  String get programFiles => 'Programmes';

  @override
  String get tunProgramAll => 'Tout le trafic';

  @override
  String get tunProgramAllHint => 'Tout le programme se connecte directement.';

  @override
  String get tunProgramUdp => 'UDP uniquement';

  @override
  String get tunProgramUdpHint =>
      'Seul son UDP se connecte directement ; le reste passe par le VPN.';

  @override
  String get udpNoticeSetting => 'Avis si l\'UDP est bloqué';

  @override
  String udpNoticeBody(String program) {
    return 'Le trafic UDP de $program ne passe pas par le VPN.';
  }

  @override
  String get dontShowAgain => 'Ne plus afficher';

  @override
  String get addRunningProgram => 'Parmi les programmes en cours';

  @override
  String get addProgramFile => 'Choisir un fichier…';

  @override
  String get addProgramName => 'Saisir un nom…';

  @override
  String get programNameHint =>
      'Le nom de fichier d\'un programme, comme steam.exe ; * remplace n\'importe quel texte (steam* désigne tous les programmes de Steam).';

  @override
  String get runningProgramsEmpty => 'Aucun autre programme n\'est en cours.';

  @override
  String get tabLog => 'Journal';

  @override
  String get tabConnections => 'Connexions';

  @override
  String get connectionsEmpty => 'Aucune connexion pour l\'instant.';

  @override
  String connectionsOpen(int count) {
    return '$count ouvertes';
  }

  @override
  String get connTime => 'Heure';

  @override
  String get connRoute => 'Règle';

  @override
  String get connDestination => 'Destination';

  @override
  String get connInbound => 'Entrée';

  @override
  String get connProtocol => 'Protocole';

  @override
  String get connColumns => 'Colonnes';

  @override
  String get connTraffic => 'Trafic';

  @override
  String get connDuration => 'Durée';

  @override
  String get connRouteVpn => 'Proxy';

  @override
  String get connRouteDirect => 'Direct';

  @override
  String get connRouteBlocked => 'Bloqué';

  @override
  String get connRoutePort => 'Port refusé';

  @override
  String get connRouteFailed => 'Échec';

  @override
  String get testRelay => 'Tester le relais';

  @override
  String get relayTestTitle => 'Test du relais';

  @override
  String get relayTestHint =>
      'Vérifie uniquement le relais. Aucune requête à Mozilla ni information de compte n’est envoyée.';

  @override
  String get relayTestPassed => 'Le relais est prêt';

  @override
  String get relayTestFailed => 'L’état du relais n’a pas pu être confirmé';

  @override
  String get relayTestCopy => 'Copier le rapport';

  @override
  String get relayTestInterrupted =>
      'Le test s’est terminé avant de recevoir un résultat complet.';

  @override
  String get warp => 'WARP';

  @override
  String get warpHint =>
      'Quand votre réseau bloque Mozilla, la connexion passe par WARP de Cloudflare.';

  @override
  String get warpUnavailable => 'WARP n\'est pas inclus dans cette version.';

  @override
  String get warpServer => 'Serveur WARP';

  @override
  String get warpSitesSee => 'Les sites voient';

  @override
  String get warpLog => 'Journal de WARP';

  @override
  String get warpHelped => 'Connecté via WARP';

  @override
  String get warpNetwork => 'Votre réseau';

  @override
  String get warpTest => 'Tester WARP';

  @override
  String get warpTesting => 'Test en cours…';

  @override
  String get warpTestFailed => 'N\'a pas fonctionné';

  @override
  String get connRouteWarp => 'WARP';

  @override
  String get warpExit => 'Sortie propre de WARP';

  @override
  String get warpLogCopy => 'Copier le journal';

  @override
  String get warpLogClear => 'Effacer le journal';

  @override
  String get warpPath => 'Chemin de la connexion';

  @override
  String get warpOnlyWarnTitle => 'Utiliser WARP uniquement ?';

  @override
  String get warpOnlyWarn =>
      'Mozilla ne sera pas utilisé et toutes les connexions passeront par WARP. Êtes-vous sûr ?';

  @override
  String get warpOnlyConfirm => 'Activer';

  @override
  String get failWarp => 'WARP cherche un chemin pour se connecter. Patientez.';

  @override
  String get upstreamProxyTest => 'Tester';

  @override
  String get upstreamProxyWorks => 'Le proxy fonctionne';

  @override
  String get upstreamProxyNoAnswer =>
      'Aucune réponse n\'est revenue par ce proxy. Vérifiez l\'adresse, le port et l\'identifiant.';

  @override
  String get warpMode => 'Mode WARP';

  @override
  String get warpModeAuto => 'Automatique';

  @override
  String get warpModeAutoHint =>
      'Se connecte d\'abord directement à Mozilla, puis via WARP en cas d\'échec.';

  @override
  String get warpModeAlways => 'Toujours via WARP';

  @override
  String get warpModeAlwaysHint =>
      'La connexion à Mozilla passe toujours par WARP.';

  @override
  String get warpModeOnly => 'WARP uniquement';

  @override
  String get warpModeOnlyHint =>
      'Mozilla est laissé de côté et tout passe par WARP.';

  @override
  String get warpModeOff => 'Désactivé';

  @override
  String get warpModeOffHint => 'WARP n\'est pas utilisé.';

  @override
  String get failWarpGaveUp => 'WARP n\'a pas pu se connecter. Réessayez.';

  @override
  String get resetSettings => 'Réinitialiser les réglages';

  @override
  String get resetSettingsText =>
      'Voulez-vous vraiment revenir aux réglages par défaut ?';

  @override
  String get reset => 'Réinitialiser';

  @override
  String get resetSettingsDone => 'Réglages réinitialisés';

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
  String get psiphonRoute => 'Route';

  @override
  String get psiphonRoutePsiphon => 'Psiphon';

  @override
  String get psiphonRouteWarpPsiphon => 'WARP -> Psiphon';

  @override
  String get psiphonRoutePsiphonWarp => 'Psiphon -> WARP';

  @override
  String get psiphonStartCountry => 'Pays de départ Psiphon';

  @override
  String psiphonFinalWarpExit(String country) {
    return 'Sortie finale WARP : $country';
  }

  @override
  String get psiphonWarpCountryAuto => 'Pays WARP : automatique';

  @override
  String get psiphonReverseProtocolNote =>
      'Psiphon → WARP exige un protocole de couche MASQUE ; basculé vers MASQUE.';

  @override
  String get psiphonCountry => 'Pays';

  @override
  String get psiphonAutomaticHint =>
      'Psiphon choisit le pays de sortie pour vous.';

  @override
  String get psiphonCountryUnavailable => 'Indisponible pour le moment';

  @override
  String get psiphonExitBadge => 'Sortie';

  @override
  String psiphonActualExit(String country) {
    return 'Sortie réelle : $country';
  }

  @override
  String get psiphonNoCountries => 'Aucun pays pour l\'instant';

  @override
  String get psiphonNoCountriesHint =>
      'Connectez-vous une fois et les pays disponibles apparaîtront ici.';

  @override
  String get psiphonProtocol => 'Protocole';

  @override
  String get psiphonConnect => 'Se connecter';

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
  String get psiphonDisconnect => 'Se déconnecter';

  @override
  String get psiphonAdvanced => 'Réglages avancés';

  @override
  String get psiphonUdpNote =>
      'Sur les routes Psiphon, seul le DNS utilise UDP ; le reste de l\'UDP (appels, jeux, QUIC) est bloqué et n\'est jamais envoyé en direct.';

  @override
  String get psiphonErrorBusy =>
      'Une autre opération Psiphon est déjà en cours.';

  @override
  String get psiphonErrorConnected => 'Déconnectez-vous avant cette action.';

  @override
  String get psiphonErrorEngineMissing =>
      'Le moteur Psiphon n\'est pas dans cette version.';

  @override
  String get psiphonErrorConfig =>
      'La configuration Psiphon n\'est pas disponible.';

  @override
  String get psiphonErrorProbe =>
      'La connexion n\'a transporté aucun trafic. Essayez un autre pays ou protocole.';

  @override
  String get psiphonErrorStart =>
      'Le moteur de connexion n\'a pas pu démarrer.';

  @override
  String get psiphonErrorGeneric => 'Une erreur s\'est produite. Réessayez.';

  @override
  String get psiphonPencilCommon => 'Commun';

  @override
  String get psiphonPencilScan => 'Mode de scan';

  @override
  String get psiphonScanTurbo => 'Turbo';

  @override
  String get psiphonValueBalanced => 'Équilibré';

  @override
  String get psiphonScanThorough => 'Approfondi';

  @override
  String get psiphonScanVerified => 'Vérifié';

  @override
  String get psiphonScanIronclad => 'Blindé';

  @override
  String get psiphonPencilObfuscation => 'Obfuscation';

  @override
  String get psiphonValueAuto => 'Auto';

  @override
  String get psiphonValueOff => 'Désactivé';

  @override
  String get psiphonObfuscationLight => 'Léger';

  @override
  String get psiphonObfuscationFirewall => 'Pare-feu';

  @override
  String get psiphonObfuscationGfw => 'GFW';

  @override
  String get psiphonObfuscationAggressive => 'Agressif';

  @override
  String get psiphonPencilIpVersion => 'Version IP';

  @override
  String get psiphonIpBoth => 'IPv4 + IPv6';

  @override
  String get psiphonPencilDns => 'DNS dans le tunnel';

  @override
  String get psiphonPencilDnsHint =>
      'Jusqu\'à 4 adresses IP, séparées par des virgules. Vide : par défaut.';

  @override
  String get psiphonPencilExitCountry => 'Pays de sortie WARP';

  @override
  String get psiphonPencilExitHint =>
      'Le pays de sortie WARP est choisi automatiquement.';

  @override
  String get psiphonPencilQuickReconnect => 'Reconnexion rapide';

  @override
  String get psiphonPencilQuickReconnectHint =>
      'Se reconnecter vite après une coupure.';

  @override
  String get psiphonPencilReconnectDelay => 'Délai de reconnexion (secondes)';

  @override
  String get psiphonPencilZeroDefault => '0 ou vide : par défaut.';

  @override
  String get psiphonPencilTransport => 'Transport';

  @override
  String get psiphonPencilEndpoint => 'Endpoint';

  @override
  String get psiphonPencilOuterEndpoint => 'Endpoint externe';

  @override
  String get psiphonPencilInnerEndpoint => 'Endpoint interne';

  @override
  String get psiphonPencilEndpointHint => 'IP:port. Vide : automatique.';

  @override
  String get psiphonPencilSni => 'SNI';

  @override
  String get psiphonPencilSniHint =>
      'Un préréglage ou un nom d\'hôte, par ex. example.com.';

  @override
  String get psiphonPencilFragment => 'Fragmentation TLS';

  @override
  String get psiphonPencilFragmentSize => 'Taille du fragment (octets)';

  @override
  String get psiphonPencilFragmentDelay => 'Délai du fragment (ms)';

  @override
  String get psiphonPencilEch => 'ECH';

  @override
  String get psiphonPencilOpener => 'Opener';

  @override
  String get psiphonPencilKeepalive => 'Keepalive (secondes)';

  @override
  String get psiphonPencilNat64 => 'NAT64';

  @override
  String get psiphonPencilNat64Custom => 'Liste de pays';

  @override
  String get psiphonPencilNat64Hint =>
      'Codes pays séparés par des virgules, par ex. DE, NL.';

  @override
  String get psiphonPencilConnection => 'Connexion';

  @override
  String get psiphonConnectionCdn => 'CDN';

  @override
  String get psiphonConnectionDirect => 'Direct';

  @override
  String get psiphonPencilCdnSets => 'Ensembles CDN';

  @override
  String get psiphonPencilCdnHint => 'Choisissez-en au moins un.';

  @override
  String get psiphonPencilReadyTimeout => 'Délai de préparation (secondes)';

  @override
  String get psiphonPencilReadyTimeoutHint => '10 à 600. Par défaut : 180.';

  @override
  String psiphonPencilResetProtocol(String protocol) {
    return 'Réinitialiser $protocol';
  }

  @override
  String get psiphonPencilResetAll => 'Réinitialiser tous les réglages avancés';

  @override
  String get psiphonPencilResetProtocolBody =>
      'Les réglages avancés de ce protocole reviennent à leurs valeurs par défaut. Rien n\'est enregistré avant d\'appuyer sur Enregistrer.';

  @override
  String get psiphonPencilResetAllBody =>
      'Tous les réglages avancés reviennent à leurs valeurs par défaut. La route, le protocole et le pays restent. Rien n\'est enregistré avant d\'appuyer sur Enregistrer.';

  @override
  String get psiphonPencilSaved => 'Réglages avancés enregistrés.';

  @override
  String get psiphonPencilSavedLive =>
      'Enregistré et appliqué. Les nouveaux réglages ont laissé passer le trafic, ils restent donc.';

  @override
  String get psiphonPencilRolledBack =>
      'Vos réglages précédents sont toujours utilisés.';

  @override
  String get psiphonPencilErrorDns =>
      'Saisissez jusqu\'à 4 adresses IP DNS valides.';

  @override
  String get psiphonPencilErrorReconnectDelay =>
      'Le délai de reconnexion doit être de 0 à 120 secondes.';

  @override
  String get psiphonPencilErrorEndpoint =>
      'Saisissez un endpoint au format IP:port ou laissez-le vide.';

  @override
  String get psiphonPencilErrorEndpointsDiffer =>
      'Les endpoints externe et interne doivent être différents.';

  @override
  String get psiphonPencilErrorSni =>
      'Saisissez un préréglage ou un nom d\'hôte valide pour SNI.';

  @override
  String get psiphonPencilErrorFragmentSize =>
      'La taille du fragment doit être de 0 à 512.';

  @override
  String get psiphonPencilErrorFragmentDelay =>
      'Le délai du fragment doit être de 0 à 1000 ms.';

  @override
  String get psiphonPencilErrorKeepalive =>
      'Keepalive doit être de 0 à 120 secondes.';

  @override
  String get psiphonPencilErrorNat64 =>
      'Saisissez les codes pays séparés par des virgules, par ex. DE, NL.';

  @override
  String get psiphonPencilErrorCdnSets =>
      'Choisissez au moins un ensemble CDN.';

  @override
  String get psiphonPencilErrorReadyTimeout =>
      'Le délai de préparation doit être de 10 à 600 secondes.';

  @override
  String get psiphonErrorInvalidSettings =>
      'Certains réglages ne sont pas valides. Vérifiez-les et réessayez.';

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
      'Le moteur recherche lui-même le meilleur endpoint et l\'enregistre automatiquement. Cela peut prendre quelques minutes.';

  @override
  String get psiphonScanStart => 'Start scan';

  @override
  String get psiphonScanCancel => 'Cancel scan';

  @override
  String psiphonScanRunning(String elapsed) {
    return 'Analyse en cours… $elapsed';
  }

  @override
  String psiphonScanFound(String elapsed) {
    return 'Endpoint trouvé et enregistré ($elapsed).';
  }

  @override
  String psiphonScanNotFound(String elapsed) {
    return 'Aucun endpoint trouvé ($elapsed). Votre endpoint précédent est conservé.';
  }

  @override
  String get psiphonScanCancelled =>
      'Analyse annulée. Votre endpoint précédent est conservé.';

  @override
  String get psiphonScanFailed => 'The scan could not finish.';

  @override
  String get psiphonActionsDisconnectedOnly =>
      'Disconnect before using these actions.';

  @override
  String get psiphonCatalogConfig => 'Configuration';

  @override
  String get psiphonCatalogHint =>
      'Fournie par votre service. Vos modifications sont enregistrées séparément pour chaque configuration.';

  @override
  String get psiphonCatalogEdited => 'Modifiée';

  @override
  String get psiphonCatalogResetProtocolBody =>
      'Les réglages de ce protocole reviennent à la configuration fournie. Rien n\'est enregistré tant que vous n\'appuyez pas sur Enregistrer.';

  @override
  String get psiphonCatalogResetAllBody =>
      'Tous les réglages reviennent à la configuration fournie, y compris l\'itinéraire, le protocole et le pays. Rien n\'est enregistré tant que vous n\'appuyez pas sur Enregistrer.';

  @override
  String get psiphonSettings => 'Paramètres Psiphon';

  @override
  String psiphonConnectedTo(String country) {
    return 'Connecté à $country';
  }

  @override
  String get psiphonCountryWarpOnly =>
      'Non utilisé sur la route WARP uniquement.';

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
