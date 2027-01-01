package com.mtpali.firefoxvpn

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Handler
import android.os.Looper
import kotlin.concurrent.thread

/** One opt-in sharing session, owned by the current TUN, not the Activity. */
internal object VpnHotspot {
    private val main = Handler(Looper.getMainLooper())
    private var tunnel = false
    private var current: Session? = null
    var listener: ((String) -> Unit)? = null
    var state = "off"
        private set(value) {
            field = value
            listener?.invoke(value)
        }

    fun tunnelChanged(ready: Boolean) {
        if (Looper.myLooper() != Looper.getMainLooper()) {
            main.post { tunnelChanged(ready) }
            return
        }
        tunnel = ready
        current?.stop("off")
    }

    fun set(context: Context, enabled: Boolean): String {
        if (!enabled) {
            current?.stop("off") ?: run { state = "off" }
        } else if (current == null) {
            if (!tunnel || !CoreService.on || !CoreService.usesVpn(context)) {
                state = "vpn"
            } else {
                val session = Session(context.applicationContext)
                current = session
                state = "starting"
                session.launch()
            }
        }
        return state
    }

    // Reuse the service's existing notification tick. No timer or process
    // exists for sharing while the switch is off.
    fun tick() {
        current?.checkInterfaces()
    }

    private class Session(val app: Context) {
        private var process: Process? = null
        private var approved = false
        private var untilCheck = 5
        private var ap: String? = null
        private var stopping: String? = null
        private var watching = false
        private val timeout = Runnable { stop("timeout") }
        private val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                val active = intent.getStringArrayListExtra("tetherArray") ?: return
                val name = ap ?: return
                if (name !in active) stop("wifi")
            }
        }

        fun launch() {
            main.postDelayed(timeout, 45000L)
            thread(name = "VPN-hotspot", isDaemon = true) {
                var outcome = "root"
                var child: Process? = null
                try {
                    // This is a fixed APK resource. No argument, executable
                    // name or command is supplied by the UI or a client.
                    val script = app.resources.openRawResource(R.raw.vpn_hotspot)
                        .bufferedReader().use { it.readText() }
                    val p = ProcessBuilder("su", "-c", script)
                        .redirectErrorStream(true).start()
                    child = p
                    main.post {
                        process = p
                        if (stopping != null) closePipe()
                    }
                    p.inputStream.bufferedReader().useLines { lines ->
                        lines.forEach { line ->
                            if (!line.startsWith("VPNHS:")) return@forEach
                            val event = line.removePrefix("VPNHS:")
                            when {
                                event == "rooted" -> {
                                    outcome = "rules"
                                    main.post {
                                        approved = true
                                        if (stopping == null && tunnel) send("start") else closePipe()
                                    }
                                }
                                event.startsWith("active:") -> {
                                    outcome = "lost"
                                    main.post { activated(event.substringAfter(':')) }
                                }
                                event in setOf("root", "vpn", "wifi", "forward", "conflict",
                                    "rules", "cleanup", "offload") -> outcome = event
                            }
                        }
                    }
                    p.waitFor()
                } catch (_: Exception) {
                    // Missing su, declined access or an interrupted session.
                } finally {
                    runCatching { child?.outputStream?.close() }
                    main.post { finish(outcome) }
                }
            }
        }

        private fun activated(name: String) {
            if (stopping != null || !approved || !tunnel) return
            main.removeCallbacks(timeout)
            ap = name
            val filter = IntentFilter("android.net.conn.TETHER_STATE_CHANGED")
            // Some Android builds omit this broadcast. The address check
            // also tears down the session when the AP disappears.
            watching = runCatching {
                if (Build.VERSION.SDK_INT >= 33) {
                    app.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
                } else {
                    @Suppress("UnspecifiedRegisterReceiverFlag")
                    app.registerReceiver(receiver, filter)
                }
                true
            }.getOrDefault(false)
            state = "on"
        }

        fun checkInterfaces() {
            if (ap == null || stopping != null || --untilCheck > 0) return
            untilCheck = 5
            send("check")
        }

        private fun send(message: String) {
            try {
                val pipe = process?.outputStream ?: return
                pipe.write((message + "\n").toByteArray())
                pipe.flush()
            } catch (_: Exception) {
                stop("lost")
            }
        }

        fun stop(reason: String) {
            if (stopping != null) return
            stopping = reason
            main.removeCallbacks(timeout)
            state = "stopping"
            closePipe()
        }

        private fun closePipe() {
            // EOF lets the shell revert rules in reverse order. A process
            // still at the su prompt has not been sent the start command.
            runCatching { process?.outputStream?.close() }
            if (!approved) runCatching { process?.destroy() }
        }

        private fun finish(result: String) {
            main.removeCallbacks(timeout)
            if (watching) runCatching { app.unregisterReceiver(receiver) }
            if (current !== this) return
            current = null
            state = if (result == "cleanup") result else stopping ?: result
        }
    }
}
