package com.bluegate.firefoxvpn

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.VpnService
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.os.PowerManager
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import android.util.Log
import android.widget.Toast
import java.io.File
import java.util.Locale
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * The Go core (core/mobile, built into libs/core.aar by gomobile) runs in
 * this process. While the UI is open it runs with the proxy off, so the
 * settings and the accounts work. Turned on (the app's button, the Quick
 * Settings tile), this service keeps the core running in the foreground.
 * In VPN mode it is also the phone's VPN: it runs hev-socks5-tunnel on the
 * VPN's TUN device (Tun2Socks), which sends every app's traffic to the core; the
 * app itself is left out of the VPN, so the core's own connections go straight
 * out. In proxy mode there is no VPN: only apps set up to use the local
 * proxy (127.0.0.1 and the proxy port) go through it. The notification's
 * Stop action turns it off.
 */
class CoreService : VpnService() {
    private val main = Handler(Looper.getMainLooper())

    /**
     * The country/notification watcher runs here, never on the main
     * looper: its Mobile bridge calls must not freeze the UI while
     * a Psiphon/WG switch probes or rolls back in the core.
     */
    private val watchThread = HandlerThread("core-watch").apply { start() }
    private val watch = Handler(watchThread.looper)

    /** The country the notification shows; "" for "Connecting…", NO_NETWORK for none. */
    @Volatile
    private var shownCountry: String? = null

    /** The local proxy the notification names (proxy mode); "" for none. */
    @Volatile
    private var shownProxy = ""

    /** The speed the notification shows (the user's choice); "" for none. */
    @Volatile
    private var shownSpeed = ""

    /** Android reported that no network is connected (no Wi-Fi, no mobile data). */
    @Volatile
    private var offline = false

    /** onDestroy ran: a network callback still in flight must not post again. */
    @Volatile
    private var destroyed = false

    /**
     * Keeps the notification on the country the traffic leaves from, and
     * the routing region's apps among the bypassed ones (checkSuggested).
     */
    private val watchCountry = object : Runnable {
        override fun run() {
            if (destroyed) return
            // Turned off: the notification goes with the service. Posting it
            // now, between Android removing it and onDestroy, would leave it
            // behind with no service.
            if (!on) return
            if (engineMode(this@CoreService) == ENGINE_XRAY) {
                // The Xray engine, not the Mozilla daemon: it and the tunnel
                // must both be up, or the VPN would hold traffic it cannot
                // carry.
                if (!mobile.Mobile.xrayRunning() || Tun2Socks.ended()) {
                    Log.e(TAG, "the Xray engine stopped; turning the VPN off")
                    turnOff(this@CoreService)
                    return
                }
                if (mobile.Mobile.xrayProbeError().isNotEmpty()) {
                    Log.e(TAG, "the Xray probe failed; turning the VPN off")
                    turnOff(this@CoreService)
                    return
                }
                val probed = mobile.Mobile.xrayConnected()
                val code = when {
                    offline -> NO_NETWORK
                    probed -> XRAY_CONNECTED
                    else -> ""
                }
                connected = on && !offline && probed
                ConnectWidget.updateAll(this@CoreService)
                if (code != shownCountry || shownProxy.isNotEmpty() || shownSpeed.isNotEmpty()) {
                    shownCountry = code
                    shownProxy = ""
                    shownSpeed = ""
                    getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, notification(code))
                }
                watch.postDelayed(this, COUNTRY_POLL_MS)
                return
            }
            if (!mobile.Mobile.running()) {
                Log.e(TAG, "the core stopped; turning the VPN off")
                turnOff(this@CoreService)
                return
            }
            // The core finished its attempts: the VPN and its notification go too.
            if (!mobile.Mobile.isOn()) {
                Log.w(TAG, "the connect was given up; turning the VPN off")
                turnOff(this@CoreService)
                return
            }
            // It could not start: without it the VPN would hold the phone's
            // traffic and carry none of it.
            if (Tun2Socks.ended()) {
                Log.e(TAG, "the VPN's tunnel ended; turning the VPN off")
                turnOff(this@CoreService)
                return
            }
            val code = when {
                mobile.Mobile.connectPending() -> ""
                offline -> NO_NETWORK
                mobile.Mobile.running() -> mobile.Mobile.exitCountry()
                else -> ""
            }
            connected = on && code.length == 2
            ConnectWidget.updateAll(this@CoreService)
            // Proxy mode names the address apps connect to; the VPN needs none.
            val proxy = if (usesVpn(this@CoreService) || !mobile.Mobile.running()) "" else mobile.Mobile.proxyAddress()
            val speed = if (showSpeed(this@CoreService) && !offline && mobile.Mobile.running()) speedText(mobile.Mobile.speed()) else ""
            if (code != shownCountry || proxy != shownProxy || speed != shownSpeed) {
                shownCountry = code
                shownProxy = proxy
                shownSpeed = speed
                getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, notification(code))
            }
            if (on && usesVpn(this@CoreService) && routingEnabled(this@CoreService) && appMode(this@CoreService) == MODE_EXCLUDE) {
                checkSuggested()
            }
            // The speed changes all the time: shown, it is read more often.
            watch.postDelayed(this, if (showSpeed(this@CoreService)) SPEED_POLL_MS else COUNTRY_POLL_MS)
        }
    }

    private var networkCallback: ConnectivityManager.NetworkCallback? = null

    /**
     * Tells the core about the phone's network (apps may not read the route
     * table): lost, and back or another one, so the core reconnects to
     * Mozilla at once, and the app and the notification say at once when
     * there is none. The VPN follows it as its underlying network.
     *
     * The network watched is the best one that is not a VPN. This app's own
     * default network is no good for that on Android 12 and later: it can be
     * this VPN, whatever the app list says, and then a switch from Wi-Fi to
     * mobile data reached no one, the VPN stayed on the Wi-Fi that was gone,
     * and apps said "Waiting for network".
     */
    private fun watchNetwork() {
        if (networkCallback != null) return
        val callback = object : ConnectivityManager.NetworkCallback() {
            private var current: Network? = null
            private var lost = false

            override fun onAvailable(network: Network) {
                // This VPN's own network is no underlying one.
                val caps = getSystemService(ConnectivityManager::class.java).getNetworkCapabilities(network)
                if (caps?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) == true) return
                // A captive portal is a network, but not internet access:
                // only a validated network counts as online.
                val validated = caps?.hasCapability(
                    NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true
                // A "no network" report from an earlier run of the VPN is
                // taken back too, or the core would wait for a network.
                val changed = (current != null && current != network) || (current == null && lost) || reportedDown
                current = network
                lost = false
                setUnderlyingNetworks(arrayOf(network))
                if (validated && changed) {
                    mobile.Mobile.networkChanged(true)
                    reportedDown = false
                } else if (!validated && !reportedDown) {
                    mobile.Mobile.networkChanged(false)
                    reportedDown = true
                }
                if (offline == validated) {
                    offline = !validated
                    refreshNotification()
                }
            }

            override fun onCapabilitiesChanged(
                network: Network,
                caps: NetworkCapabilities,
            ) {
                if (network != current) return
                val validated = caps.hasCapability(
                    NetworkCapabilities.NET_CAPABILITY_VALIDATED)
                if (validated && reportedDown) {
                    mobile.Mobile.networkChanged(true)
                    reportedDown = false
                } else if (!validated && !reportedDown) {
                    mobile.Mobile.networkChanged(false)
                    reportedDown = true
                }
                if (offline == validated) {
                    offline = !validated
                    refreshNotification()
                }
            }

            override fun onLost(network: Network) {
                if (network != current) return // another one took over already
                current = null
                lost = true
                setUnderlyingNetworks(null)
                mobile.Mobile.networkChanged(false)
                reportedDown = true
                offline = true
                refreshNotification()
            }
        }
        try {
            val connectivity = getSystemService(ConnectivityManager::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val request = NetworkRequest.Builder()
                    .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                    .addCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
                    .build()
                connectivity.registerBestMatchingNetworkCallback(request, callback, watch)
            } else {
                connectivity.registerDefaultNetworkCallback(callback, watch)
            }
            networkCallback = callback
            // With no network at all the callback reports nothing: say so now.
            if (!hasNetwork(connectivity)) {
                mobile.Mobile.networkChanged(false)
                reportedDown = true
                offline = true
                refreshNotification()
            }
        } catch (e: Exception) {
            Log.w(TAG, "watching the network failed", e)
        }
    }

    /** Whether a network other than a VPN can reach the internet. */
    @Suppress("DEPRECATION") // allNetworks: the one way to list them all
    private fun hasNetwork(connectivity: ConnectivityManager): Boolean =
        connectivity.allNetworks.any { network ->
            val caps = connectivity.getNetworkCapabilities(network)
            caps != null &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) &&
                !caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
        }

    /** Shows the network state in the notification now, not at the next poll. */
    private fun refreshNotification() {
        if (destroyed) return
        watch.removeCallbacks(watchCountry)
        watch.post(watchCountry)
    }

    private fun stopWatchingNetwork() {
        val callback = networkCallback ?: return
        networkCallback = null
        try {
            getSystemService(ConnectivityManager::class.java).unregisterNetworkCallback(callback)
        } catch (e: Exception) {
            // Not registered.
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            turnOff(this)
            return START_NOT_STICKY
        }
        if (intent?.action == ACTION_RECONNECT) {
            // New settings: the apps left out of the VPN, or the mode.
            if (on && !entitlementAllowed(this, engineMode(this))) {
                turnOff(this)
                return START_NOT_STICKY
            }
            if (on) {
                if (engineMode(this) == ENGINE_XRAY) {
                    if (!startTunnel(xray = true)) turnOff(this)
                } else if (usesVpn(this)) {
                    if (!startTunnel()) turnOff(this)
                } else {
                    stopTunnel()
                }
            }
            return START_STICKY
        }
        try {
            startInForeground()
        } catch (e: Throwable) {
            // Foreground-service restrictions must reach the caller as a
            // start error, not crash the process.
            Log.e(TAG, "the VPN service could not go foreground", e)
            completeXrayStart(e.message ?: e.javaClass.simpleName)
            on = false
            connected = false
            stopSelf()
            return START_NOT_STICKY
        }
        if ((intent?.hasExtra(EXTRA_XRAY_LINK) == true || engineMode(this) == ENGINE_XRAY) &&
            !entitlementAllowed(this, ENGINE_XRAY)) {
            completeXrayStart("entitlement_locked")
            turnOff(this)
            return START_NOT_STICKY
        }
        if (intent?.hasExtra(EXTRA_XRAY_LINK) == true || engineMode(this) == ENGINE_XRAY) {
            // The Xray engine instead of the Mozilla daemon: protect its
            // outbound sockets, start it for the stored profile link, and
            // run the tunnel to its socks inbound.
            val sealedLink = intent?.getStringExtra(EXTRA_XRAY_LINK)
            val options = intent?.getStringExtra(EXTRA_XRAY_OPTIONS) ?: xrayOptions(this)
            val link = if (sealedLink != null) unsealXrayLink(sealedLink) else xrayLink(this)
            var startError: String? = null
            val started = try {
                // The daemon carries the user's tun.mtu setting; starting
                // it (proxy off) makes Xray honor that MTU too instead of
                // always using the fixed default.
                startCore(this, on = false)?.let { throw IllegalStateException(it) }
                if (mobile.Mobile.running()) mobile.Mobile.setOn(false)
                mobile.Mobile.setXrayProtector(object : mobile.XrayProtector {
                    override fun protect(fd: Long): Boolean = this@CoreService.protect(fd.toInt())
                })
                if (link.isEmpty()) {
                    startError = "the stored Xray profile is unavailable"
                    false
                } else {
                    mobile.Mobile.startXrayWithOptions(link, options)
                    true
                }
            } catch (e: Throwable) {
                Log.e(TAG, "the Xray engine did not start", e)
                startError = e.message ?: e.javaClass.simpleName
                Toast.makeText(this, startError, Toast.LENGTH_LONG).show()
                false
            }
            if (!started || !startTunnel(xray = true)) {
                if (startError == null) startError = "the VPN tunnel did not start"
                completeXrayStart(startError)
                turnOff(this)
                return START_NOT_STICKY
            }
            // Persist only after the engine and tunnel are actually up:
            // a failed start must not leave engine=xray behind.
            prefs(this).edit()
                .putString(ENGINE, ENGINE_XRAY)
                .putString(
                    XRAY_LINK,
                    sealedLink
                        ?: prefs(this).getString(XRAY_LINK, null)
                            ?.takeIf { it.startsWith("enc:v1:") }
                        ?: sealXrayLink(link),
                )
                .putString(XRAY_OPTIONS, options)
                .apply()
            on = true
            offline = reportedDown
            QuickTile.refresh(this)
            ConnectWidget.updateAll(this)
            watch.removeCallbacks(watchCountry)
            watch.post(watchCountry)
            watchNetwork()
            completeXrayStart(null)
            return START_STICKY
        }
        if (!entitlementAllowed(this, engineMode(this))) {
            turnOff(this)
            return START_NOT_STICKY
        }
        // Started by turnOn, or again by the system after it ended the
        // process: either way the VPN is on.
        startCore(this, on = true)
        // On already after the button (Connect, which a SetOn would cancel);
        // this turns it on after the system restarted the service.
        if (!mobile.Mobile.isOn()) {
            if (intent == null) {
                mobile.Mobile.setOn(true)
            } else {
                turnOff(this)
                return START_NOT_STICKY
            }
        }
        if (usesVpn(this) && !startTunnel()) {
            turnOff(this)
            return START_NOT_STICKY
        }
        on = true
        offline = reportedDown
        QuickTile.refresh(this)
        ConnectWidget.updateAll(this)
        watch.removeCallbacks(watchCountry)
        watch.post(watchCountry)
        watchNetwork()
        return START_STICKY
    }

    /** Another VPN took over, or the user ended this one in the settings. */
    override fun onRevoke() {
        CrashReport.note("Android revoked the VPN (another VPN, or the settings)")
        turnOff(this)
    }

    override fun onTrimMemory(level: Int) {
        CrashReport.noteTrim("the VPN service", level)
        super.onTrimMemory(level)
    }

    @Deprecated("Deprecated in Java")
    override fun onLowMemory() {
        CrashReport.note("Android is low on memory (the VPN service)")
        @Suppress("DEPRECATION")
        super.onLowMemory()
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        CrashReport.note("the app was removed from the recent apps")
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        CrashReport.note("the VPN service ends")
        destroyed = true
        watch.removeCallbacks(watchCountry)
        watchThread.quitSafely()
        // A notification posted at the last moment goes too.
        getSystemService(NotificationManager::class.java).cancel(NOTIFICATION_ID)
        stopWatchingNetwork()
        stopTunnel()
        on = false
        connected = false
        QuickTile.refresh(this)
        ConnectWidget.updateAll(this)
        super.onDestroy()
    }

    /**
     * Sets up the VPN interface and runs the tunnel on its device: to the
     * Mozilla core's TUN listener, or with [xray] to the Xray engine's
     * socks inbound.
     */
    private fun startTunnel(xray: Boolean = false): Boolean {
        if (prepare(this) != null) {
            // No permission (revoked since): the app asks again.
            Log.w(TAG, "the VPN has no permission")
            return false
        }
        return try {
            // tun.mtu when the user set one, else the app's own, for
            // both engines (the Xray branch starts the daemon first so
            // the setting is readable).
            val mtu = mobile.Mobile.tunMTU().takeIf { it > 0 } ?: MTU
            val config = if (xray) {
                mobile.Mobile.xrayTunConfig(dataDir(this).absolutePath, mtu)
            } else {
                mobile.Mobile.tunConfig(mtu)
            }
            val builder = Builder()
                .setSession(getString(R.string.app_name))
                .setMtu(mtu)
                .addAddress("172.19.0.1", 30)
                .addRoute("0.0.0.0", 0)
                // The tunnel answers DNS sent here (core/mobile), with
                // addresses that stand for names.
                .addDnsServer("172.19.0.2")
                .addAddress("fdfe:dcba:9876::1", 126)
                .addRoute("::", 0)
            if (!applyApps(builder)) return false
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) builder.setMetered(false)
            val tun = builder.establish() ?: return false
            if (!Tun2Socks.start(config, tun)) {
                Log.e(TAG, "the VPN's tunnel did not start")
                return false
            }
            tunnelUpAt = System.currentTimeMillis()
            true
        } catch (e: Throwable) { // An Error too: the native library may not load.
            Log.e(TAG, "the VPN did not start", e)
            Toast.makeText(this, e.message ?: e.toString(), Toast.LENGTH_LONG).show()
            false
        }
    }

    /**
     * Which apps use the VPN (Routing in the settings): only the chosen
     * ones (Proxy selected apps), or all but this app and the chosen ones
     * (Bypass selected apps). Apps no longer installed are skipped.
     */
    private fun applyApps(builder: Builder): Boolean {
        if (!routingEnabled(this)) {
            builder.addDisallowedApplication(packageName)
            return true
        }
        fun each(packages: Set<String>, add: (String) -> Unit) {
            for (pkg in packages) {
                try {
                    add(pkg)
                } catch (e: PackageManager.NameNotFoundException) {
                    // Uninstalled since.
                }
            }
        }
        // Only the chosen apps that are still installed. With none, fail
        // closed: falling back to the bypass list would send apps the
        // user expected inside the VPN straight out (a traffic leak),
        // and an empty allow list would loop this app into itself.
        if (appMode(this) == MODE_INCLUDE) {
            var added = 0
            each(appSet(this, ONLY) - packageName) {
                builder.addAllowedApplication(it)
                added++
            }
            if (added == 0) {
                Log.e(TAG, "include mode has no installed chosen app; not starting the VPN")
                Toast.makeText(
                    this,
                    "No chosen app is installed for the VPN",
                    Toast.LENGTH_LONG,
                ).show()
                return false
            }
            return true
        }
        builder.addDisallowedApplication(packageName)
        each(appSet(this, BYPASS) - packageName) { builder.addDisallowedApplication(it) }
        return true
    }

    /** When the VPN interface last came up. */
    @Volatile
    private var tunnelUpAt = 0L

    /** A look at the region's apps runs in the background (checkSuggested). */
    private val suggesting = AtomicBoolean(false)

    /**
     * Keeps the region's apps up to date (suggest), off the UI's thread and
     * never while the VPN connects. The first time, before the user chose
     * any app, as soon as the region's list is there, and the VPN takes
     * them at once; after that every 3 days, once the VPN has run a while,
     * and the next connect takes the change: the running VPN is not cut.
     */
    private fun checkSuggested() {
        val first = !hasAppChoice(this)
        if (!first && (!suggestDue(this) || System.currentTimeMillis() - tunnelUpAt < SUGGEST_SETTLE_MS)) return
        if (!suggesting.compareAndSet(false, true)) return
        worker.execute {
            try {
                if (suggest(this) && first) {
                    main.post { if (on && !startTunnel()) turnOff(this) }
                }
            } finally {
                suggesting.set(false)
            }
        }
    }

    private fun startInForeground() {
        val manager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // No badge on the app icon: the notification is a state, not a
            // message (Samsung showed a "1"). A channel's badge setting is
            // fixed once created, so the old channel gives way to a new one.
            manager.deleteNotificationChannel(OLD_CHANNEL)
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, getString(R.string.notification_channel), NotificationManager.IMPORTANCE_LOW)
                    .apply { setShowBadge(false) },
            )
        }
        shownCountry = ""
        shownProxy = ""
        shownSpeed = ""
        val notification = notification("")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    /**
     * The VPN's notification: the flag and name (in the phone's language) of
     * the country [code] the traffic leaves from, or "Connecting…" while it
     * is unknown; a Stop action.
     */
    private fun notification(code: String): Notification {
        val state = when {
            code == NO_NETWORK -> getString(R.string.notification_no_network)
            code == XRAY_CONNECTED -> getString(R.string.notification_connected)
            code.length == 2 -> "${flag(code)}  ${Locale.Builder().setRegion(code).build().displayCountry}"
            else -> getString(R.string.notification_connecting)
        }
        // The speed beside the place, on the line shown when collapsed; the
        // proxy address (proxy mode) also while connecting, so the user sees
        // it is the proxy, not the VPN.
        val first = if (shownSpeed.isEmpty()) state else "$state  ·  $shownSpeed"
        val text = if (shownProxy.isEmpty()) first else "$first\n${getString(R.string.notification_proxy, shownProxy)}"
        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE,
        )
        val stop = PendingIntent.getService(
            this, 1, Intent(this, CoreService::class.java).setAction(ACTION_STOP),
            PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(R.drawable.ic_stat_logo)
            .setContentTitle(getString(R.string.app_name))
            .setContentText(text)
            .setStyle(Notification.BigTextStyle().bigText(text))
            .setContentIntent(open)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .addAction(Notification.Action.Builder(null, getString(R.string.notification_stop), stop).build())
            .build()
    }

    companion object {
        const val ACTION_STOP = "com.bluegate.firefoxvpn.STOP"
        private const val ACTION_RECONNECT = "com.bluegate.firefoxvpn.RECONNECT"
        private const val PREFS = "vpn"
        private const val MODE = "app_mode"
        const val MODE_EXCLUDE = "exclude"
        const val MODE_INCLUDE = "include"

        private const val CONNECTION = "connection_mode"

        /** The whole phone goes through the VPN. */
        const val MODE_VPN = "vpn"

        /** No VPN: only apps set up to use the local proxy. */
        const val MODE_PROXY = "proxy"

        private const val NO_NETWORK = "-"

        /** The notification state while the Xray engine runs (no country). */
        private const val XRAY_CONNECTED = "xray"

        private const val ENGINE = "engine"
        private const val XRAY_LINK = "xray_link"
        private const val XRAY_OPTIONS = "xray_options"

        /** The Mozilla/Firefox-account engine (the default). */
        const val ENGINE_MOZILLA = "mozilla"

        /** The Xray engine with a stored profile link (docs/xray-engine.md). */
        const val ENGINE_XRAY = "xray"

        /** The Psiphon (Aether) engine, run by the core like Mozilla. */
        const val ENGINE_AETHER = "aether"
        private const val GATE_MOZILLA = "entitlement_mozilla"
        private const val GATE_XRAY = "entitlement_xray"
        private const val GATE_AETHER = "entitlement_aether"
        private const val GATE_VALID_UNTIL = "entitlement_valid_until"
        private val expiryHandler = Handler(Looper.getMainLooper())

        /** Native reconnect gate reported by Dart's signed entitlement state. */
        fun reportEntitlementGate(
            context: Context,
            mozillaAllowed: Boolean,
            xrayAllowed: Boolean,
            aetherAllowed: Boolean,
            validUntil: Long,
            clearXrayLink: Boolean,
        ) {
            val edit = prefs(context).edit()
                .putBoolean(GATE_MOZILLA, mozillaAllowed)
                .putBoolean(GATE_XRAY, xrayAllowed)
                .putBoolean(GATE_AETHER, aetherAllowed)
                .putLong(GATE_VALID_UNTIL, validUntil)
            if (clearXrayLink) {
                edit.remove(XRAY_LINK).remove(XRAY_OPTIONS)
                // Only an Xray selection falls back to Mozilla; a
                // Psiphon selection keeps its engine (its own gate
                // above decides whether it may run).
                if (engineMode(context) == ENGINE_XRAY) {
                    edit.putString(ENGINE, ENGINE_MOZILLA)
                }
            }
            edit.apply()
            // Native expiry: stop a running service at validUntil even
            // if the Dart side is gone.
            expiryHandler.removeCallbacksAndMessages(null)
            val wait = validUntil - System.currentTimeMillis()
            if (wait > 0) {
                expiryHandler.postDelayed({
                    if (on && !entitlementAllowed(context, engineMode(context))) {
                        turnOff(context)
                    }
                }, wait)
            } else if (on) {
                turnOff(context)
            }
            if (clearXrayLink && on && engineMode(context) == ENGINE_XRAY) {
                turnOff(context)
            }
            QuickTile.refresh(context)
            ConnectWidget.updateAll(context)
        }

        fun entitlementAllowed(context: Context, engine: String): Boolean {
            val p = prefs(context)
            if (p.getLong(GATE_VALID_UNTIL, 0) <= System.currentTimeMillis()) return false
            return p.getBoolean(
                when (engine) {
                    ENGINE_XRAY -> GATE_XRAY
                    ENGINE_AETHER -> GATE_AETHER
                    else -> GATE_MOZILLA
                },
                false,
            )
        }

        /** Tile/widget reconnect the stored engine, never force Mozilla. */
        fun turnOnStored(context: Context): Boolean {
            val engine = engineMode(context)
            if (!entitlementAllowed(context, engine)) return false
            if (engine == ENGINE_XRAY) {
                val intent = Intent(context, CoreService::class.java)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
                on = true
                connected = false
                QuickTile.refresh(context)
                ConnectWidget.updateAll(context)
                return true
            }
            return turnOn(context, engine)
        }

        fun engineMode(context: Context): String =
            prefs(context).getString(ENGINE, ENGINE_MOZILLA) ?: ENGINE_MOZILLA

        /**
         * The profile share link the Xray engine runs, or "". Stored
         * sealed with an Android Keystore AES-GCM key (package 7: a
         * license config must not sit as plaintext in prefs); a
         * plaintext value from an older version is migrated on read.
         */
        fun xrayLink(context: Context): String {
            val stored = prefs(context).getString(XRAY_LINK, "") ?: ""
            if (stored.isEmpty()) return ""
            if (!stored.startsWith("enc:v1:")) {
                prefs(context).edit()
                    .putString(XRAY_LINK, sealXrayLink(stored)).apply()
                return stored
            }
            return unsealXrayLink(stored)
        }

        /** Opens a sealed link; "" when the Keystore key is gone. */
        fun unsealXrayLink(stored: String): String = try {
            val bytes = Base64.decode(
                stored.removePrefix("enc:v1:"), Base64.NO_WRAP)
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(
                Cipher.DECRYPT_MODE, xrayLinkKey(),
                GCMParameterSpec(128, bytes.copyOfRange(0, 12)))
            String(cipher.doFinal(bytes.copyOfRange(12, bytes.size)),
                Charsets.UTF_8)
        } catch (e: Exception) {
            ""
        }

        private fun xrayLinkKey(): SecretKey {
            val alias = "bluegate-xray-link"
            val store = KeyStore.getInstance("AndroidKeyStore")
                .apply { load(null) }
            (store.getEntry(alias, null) as? KeyStore.SecretKeyEntry)?.let {
                return it.secretKey
            }
            val generator = KeyGenerator.getInstance(
                KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
            generator.init(
                KeyGenParameterSpec.Builder(
                    alias,
                    KeyProperties.PURPOSE_ENCRYPT or
                        KeyProperties.PURPOSE_DECRYPT)
                    .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                    .setEncryptionPaddings(
                        KeyProperties.ENCRYPTION_PADDING_NONE)
                    .setKeySize(256)
                    .build())
            return generator.generateKey()
        }

        private fun sealXrayLink(link: String): String {
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE, xrayLinkKey())
            val sealed = cipher.doFinal(link.toByteArray(Charsets.UTF_8))
            return "enc:v1:" + Base64.encodeToString(
                cipher.iv + sealed, Base64.NO_WRAP)
        }

        /** The Xray settings JSON (routing/DNS/sniffing/mux), or "". */
        fun xrayOptions(context: Context): String =
            prefs(context).getString(XRAY_OPTIONS, "") ?: ""

        /**
         * Turns the Xray engine on for [link] (kept, so a system restart of
         * the service reconnects it) with the whole phone through the VPN.
         * The user must have given the VPN permission first, as [turnOn].
         */
        fun turnOnXray(
            context: Context,
            link: String,
            options: String = "",
            onResult: ((String?) -> Unit)? = null,
        ) {
            if (!entitlementAllowed(context, ENGINE_XRAY)) {
                onResult?.invoke("entitlement_locked")
                return
            }
            // Seal first (Keystore can fail) and hand the sealed link to
            // the service in the intent: prefs are written by the service
            // only after the engine and tunnel are up, so a foreground-
            // service refusal leaves the previous state untouched.
            val sealed = try {
                sealXrayLink(link)
            } catch (e: Throwable) {
                onResult?.invoke(e.message ?: e.javaClass.simpleName)
                return
            }
            // The Mozilla proxy must not hold the tunnel at the same time.
            if (mobile.Mobile.running()) mobile.Mobile.setOn(false)
            val intent = Intent(context, CoreService::class.java)
                .putExtra(EXTRA_XRAY_LINK, sealed)
                .putExtra(EXTRA_XRAY_OPTIONS, options)
            val superseded = synchronized(this) {
                val previous = pendingXrayStart
                pendingXrayStart = onResult
                previous
            }
            superseded?.invoke("superseded")
            if (onResult != null) {
                // Never leave the caller hanging if the service does not
                // report back.
                Handler(Looper.getMainLooper()).postDelayed({
                    val timedOut = synchronized(this) {
                        if (pendingXrayStart === onResult) {
                            pendingXrayStart = null
                            true
                        } else {
                            false
                        }
                    }
                    if (timedOut) onResult("the VPN service did not start")
                }, XRAY_START_TIMEOUT_MS)
            }
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (e: Throwable) {
                completeXrayStart(e.message ?: e.javaClass.simpleName)
                return
            }
            on = true
            connected = false
            QuickTile.refresh(context)
            ConnectWidget.updateAll(context)
        }

        private const val XRAY_START_TIMEOUT_MS = 20_000L
        private const val EXTRA_XRAY_LINK = "xray_link_sealed"
        private const val EXTRA_XRAY_OPTIONS = "xray_options_extra"

        /** The caller waiting for the Xray start result, if any. */
        private var pendingXrayStart: ((String?) -> Unit)? = null

        /** Reports the Xray start outcome to its caller exactly once. */
        fun completeXrayStart(error: String?) {
            val callback = synchronized(this) {
                val pending = pendingXrayStart
                pendingXrayStart = null
                pending
            }
            callback?.invoke(error)
        }

        private const val SHOW_SPEED = "show_speed"

        /** Whether the notification shows the speed (off unless chosen). */
        fun showSpeed(context: Context) = prefs(context).getBoolean(SHOW_SPEED, false)

        fun setShowSpeed(context: Context, on: Boolean) {
            prefs(context).edit().putBoolean(SHOW_SPEED, on).apply()
        }

        /** "↓ 1.2 MB/s  ↑ 35 KB/s" from the core's "down,up" in bytes per second. */
        fun speedText(downUp: String): String {
            val parts = downUp.split(",")
            val down = parts.getOrNull(0)?.toLongOrNull() ?: 0
            val up = parts.getOrNull(1)?.toLongOrNull() ?: 0
            return "↓ ${rate(down)}  ↑ ${rate(up)}"
        }

        private fun rate(bytes: Long): String = when {
            bytes >= 1024 * 1024 -> String.format(Locale.US, "%.1f MB/s", bytes / 1048576.0)
            bytes >= 1024 -> "${bytes / 1024} KB/s"
            else -> "$bytes B/s"
        }

        fun connectionMode(context: Context): String =
            prefs(context).getString(CONNECTION, MODE_VPN) ?: MODE_VPN

        fun usesVpn(context: Context) = connectionMode(context) != MODE_PROXY

        /** Keeps the mode; a running service switches to it at once. */
        fun setConnectionMode(context: Context, mode: String) {
            prefs(context).edit().putString(CONNECTION, if (mode == MODE_PROXY) MODE_PROXY else MODE_VPN).apply()
            reconnect(context)
        }

        /** Apps left out of the VPN, by the user. */
        const val BYPASS = "bypass_apps"

        /** In MODE_INCLUDE, the only apps that use the VPN. */
        const val ONLY = "only_apps"

        /** The routing region's apps the user unchecked: never added again by themselves. */
        const val DECLINED = "declined_apps"

        /** When suggest last looked at the installed apps. */
        private const val SUGGESTED_AT = "suggested_at"

        /** How often suggest looks for newly installed apps of the region's list. */
        private const val SUGGEST_EVERY_MS = 3L * 24 * 60 * 60 * 1000

        /** How long the VPN runs before a later look (checkSuggested). */
        private const val SUGGEST_SETTLE_MS = 2L * 60 * 1000

        /** Where the looks at the installed apps run. */
        private val worker = Executors.newSingleThreadExecutor()

        /** The user has a choice of bypassed apps (or the first look made one). */
        fun hasAppChoice(context: Context) = prefs(context).contains(BYPASS)

        /** suggest would look now. */
        fun suggestDue(context: Context) =
            System.currentTimeMillis() - prefs(context).getLong(SUGGESTED_AT, 0) >= SUGGEST_EVERY_MS

        private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

        fun appMode(context: Context): String = prefs(context).getString(MODE, MODE_EXCLUDE) ?: MODE_EXCLUDE

        fun appSet(context: Context, key: String): Set<String> = prefs(context).getStringSet(key, emptySet()) ?: emptySet()

        const val ROUTING_ENABLED = "routing_enabled"

        fun routingEnabled(context: Context): Boolean {
            val p = prefs(context)
            if (p.contains(ROUTING_ENABLED)) {
                return p.getBoolean(ROUTING_ENABLED, false)
            }
            return p.getString(MODE, MODE_EXCLUDE) == MODE_INCLUDE ||
                    (p.getStringSet(BYPASS, emptySet())?.isNotEmpty() == true)
        }

        /**
         * The phone's own settings for the log, beside the core's settings
         * line: VPN or proxy alone, which apps the VPN takes (counts, no
         * names), and whether Android may stop the app to save battery.
         */
        fun noteSettings(context: Context) {
            try {
                val apps = when {
                    !routingEnabled(context) -> "all"
                    appMode(context) == MODE_INCLUDE -> "only(${appSet(context, ONLY).size})"
                    else -> "bypass(${appSet(context, BYPASS).size})"
                }
                val power = context.getSystemService(PowerManager::class.java)
                val battery = if (power?.isIgnoringBatteryOptimizations(context.packageName) == true) "unrestricted" else "optimized"
                CrashReport.note("settings mode=${connectionMode(context)} apps=$apps battery=$battery")
            } catch (_: Throwable) {
            }
        }

        fun setRoutingEnabled(context: Context, on: Boolean) {
            val p = prefs(context)
            if (p.contains(ROUTING_ENABLED) && p.getBoolean(ROUTING_ENABLED, false) == on) return
            p.edit().putBoolean(ROUTING_ENABLED, on).apply()
            reconnect(context)
        }

        /** Keeps the app choice: the mode and the sets. */
        fun setAppRouting(context: Context, mode: String, sets: Map<String, Set<String>>) {
            val edit = prefs(context).edit().putString(MODE, mode)
            for ((key, packages) in sets) edit.putStringSet(key, packages)
            edit.apply()
        }

        /**
         * Keeps the routing region's suggested apps (core/routing) among the
         * bypassed ones: those installed are added, unless the user
         * unchecked them (DECLINED), and those no longer installed leave the
         * list. It looks at most every 3 days, unless [force] (the routing
         * page opens). Reports whether the bypassed apps changed.
         */
        fun suggest(context: Context, force: Boolean = false): Boolean {
            val p = prefs(context)
            val now = System.currentTimeMillis()
            if (!force && now - p.getLong(SUGGESTED_AT, 0) < SUGGEST_EVERY_MS) return false
            val region = regionAppList().toSet()
            // The list comes with the core: look again once it is there.
            if (region.isEmpty()) return false
            val installed = installedPackages(context)
            val before = appSet(context, BYPASS)
            var declined = appSet(context, DECLINED)
            if (!p.contains(SUGGESTED_AT) && p.contains(BYPASS)) {
                // From a version that suggested the whole list once: what
                // the user unchecked then stays out.
                declined = declined + (region intersect installed) - before
            }
            val after = before - (region - installed) + ((region intersect installed) - declined)
            p.edit()
                .putStringSet(BYPASS, after)
                .putStringSet(DECLINED, declined)
                .putLong(SUGGESTED_AT, now)
                .apply()
            return after != before
        }

        /** The packages installed on the phone. */
        private fun installedPackages(context: Context): Set<String> {
            @Suppress("DEPRECATION")
            return context.packageManager.getInstalledApplications(0).map { it.packageName }.toSet()
        }

        /** The routing region's suggested apps (core/routing). */
        fun regionAppList(): List<String> =
            if (mobile.Mobile.running()) mobile.Mobile.directApps().lines().filter { it.isNotBlank() } else emptyList()

        /** Sets the VPN interface up again, if on, with the current settings. */
        fun reconnect(context: Context) {
            if (!on) return
            context.startService(Intent(context, CoreService::class.java).setAction(ACTION_RECONNECT))
        }
        private const val CHANNEL = "status"
        private const val OLD_CHANNEL = "core"
        private const val NOTIFICATION_ID = 1
        private const val TAG = "CoreService"

        private const val COUNTRY_POLL_MS = 3000L
        private const val SPEED_POLL_MS = 2000L

        /** A country's flag emoji: its code in regional indicator letters. */
        fun flag(code: String): String =
            code.uppercase().filter { it in 'A'..'Z' }
                .map { String(Character.toChars(0x1F1E6 + (it - 'A'))) }
                .joinToString("")

        /** The VPN interface's MTU, which the tunnel gets too. */
        private const val MTU = 1500

        /** The core was last told that no network is connected. */
        @Volatile
        private var reportedDown = false

        /** The VPN is on: the service runs. */
        @Volatile
        var on = false
            private set

        /**
         * On and through: the exit country is known (the notification shows
         * it). On but not [connected] is "Connecting…", for the widget.
         */
        @Volatile
        var connected = false
            private set

        /** The core's data folder: accounts, settings, logs, the local token. */
        fun dataDir(context: Context): File = File(context.filesDir, "core")

        /**
         * Turns the proxy on, and in VPN mode the VPN. For the VPN the user
         * must have given the permission ([VpnService.prepare] returns
         * null). It throws when Android does
         * not let the service start now (from the background on Android 12
         * and later).
         */
        fun turnOn(context: Context, engine: String? = null): Boolean {
            val chosen = when (engine) {
                ENGINE_AETHER -> ENGINE_AETHER
                ENGINE_MOZILLA -> ENGINE_MOZILLA
                else -> engineMode(context).takeIf { it != ENGINE_XRAY }
                    ?: ENGINE_MOZILLA
            }
            if (!entitlementAllowed(context, chosen)) return false
            prefs(context).edit().putString(ENGINE, chosen).apply()
            mobile.Mobile.stopXray()
            val intent = Intent(context, CoreService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
            startCore(context, on = true)
            // The core owns the connection and any retries.
            mobile.Mobile.connect()
            on = true
            connected = false
            QuickTile.refresh(context)
            ConnectWidget.updateAll(context)
            return true
        }

        /** Ends the VPN's tunnel and its device, and the core's side of it. */
        private fun stopTunnel() {
            Tun2Socks.stop()
            mobile.Mobile.stopTun()
        }

        /** Turns the VPN and the proxy off; the core keeps its API. */
        fun turnOff(context: Context) {
            completeXrayStart("the VPN was turned off")
            stopTunnel()
            mobile.Mobile.stopXray()
            if (mobile.Mobile.running()) mobile.Mobile.setOn(false)
            on = false
            connected = false
            context.stopService(Intent(context, CoreService::class.java))
            QuickTile.refresh(context)
            ConnectWidget.updateAll(context)
        }

        /** Starts the core, with the proxy [on] or off, if it does not run. */
        @Synchronized
        fun startCore(context: Context, on: Boolean): String? {
            CrashReport.install(context)
            if (mobile.Mobile.running()) return null
            CrashReport.collectExits(context)
            CrashReport.collectLog(context)
            if ((context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0) {
                importFromComputer(context)
            } else {
                // Shared storage is writable by other apps on older Android:
                // a release build never takes data from there.
                File(context.getExternalFilesDir(null), "import").takeIf { it.exists() }?.deleteRecursively()
            }
            return try {
                // The phone's time zone: Go keeps UTC on Android, and a day
                // of data usage would start at UTC midnight.
                java.util.TimeZone.getDefault().let {
                    mobile.Mobile.setTimeZone(it.id, it.getOffset(System.currentTimeMillis()) / 1000)
                }
                // The WARP engine ships as libaether.so, an executable the
                // core runs (internal/warp); Android unpacks it here. Its
                // Psiphon helper ships beside it as libpsiphon.so; the core
                // only records that path for now (no Psiphon mode yet).
                mobile.Mobile.setWarpEngine(
                    File(context.applicationInfo.nativeLibraryDir, "libaether.so").absolutePath,
                )
                mobile.Mobile.setWarpHelper(
                    File(context.applicationInfo.nativeLibraryDir, "libpsiphon.so").absolutePath,
                )
                mobile.Mobile.start(dataDir(context).absolutePath, on)
                CrashReport.noteDevice(context)
                noteSettings(context)
                null
            } catch (e: Exception) {
                Log.e(TAG, "the core did not start", e)
                e.message ?: e.javaClass.simpleName
            }
        }

        /**
         * Takes a data folder copied from the computer (adb push to the
         * app's external files dir, `import/`): the accounts and the core's
         * settings, so the phone needs no new sign-in. A development aid in
         * debug builds only, until the app has its own export and import;
         * the copy is deleted.
         */
        private fun importFromComputer(context: Context) {
            val source = File(context.getExternalFilesDir(null), "import")
            if (!source.isDirectory) return
            val target = dataDir(context).apply { mkdirs() }
            try {
                for (name in listOf("config.json", "state.json", "selection.json")) {
                    val file = File(source, name)
                    if (file.isFile) file.copyTo(File(target, name), overwrite = true)
                }
                File(source, "accounts").takeIf { it.isDirectory }
                    ?.copyRecursively(File(target, "accounts"), overwrite = true)
                Log.i(TAG, "imported the data copied from the computer")
            } catch (e: Exception) {
                Log.e(TAG, "the import failed", e)
            } finally {
                source.deleteRecursively()
            }
        }

        @Synchronized
        fun stopCore() {
            Tun2Socks.stop()
            mobile.Mobile.stopXray()
            if (mobile.Mobile.running()) mobile.Mobile.stop()
        }
    }
}
