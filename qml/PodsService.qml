pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "PodsModel.js" as Model

// Watches librepods's published status.json and dispatches control verbs via
// librepods-ctl. Keeps optimistic UI state during the settle hold window so
// controls feel instantaneous over Bluetooth AAP.
Singleton {
    id: root

    readonly property string stateDir: {
        const xdg = Quickshell.env("XDG_STATE_HOME")
        const home = Quickshell.env("HOME") || "/tmp"
        return (xdg && xdg !== "" ? xdg : home + "/.local/state") + "/librepods"
    }
    readonly property string statePath: stateDir + "/status.json"
    readonly property string ctlBin: {
        const envCtl = Quickshell.env("CACHYPODS_CTL")
        if (envCtl && envCtl !== "") return envCtl
        const home = Quickshell.env("HOME")
        if (home && home !== "") return home + "/.local/bin/librepods-ctl"
        return "librepods-ctl"
    }

    // Core reactive state
    property bool daemonReachable: false
    property bool connected: false
    property string deviceName: ""
    property string modelName: ""
    property string modelNumber: ""
    property int modelInt: Model.MODEL_UNKNOWN
    property bool isProSeries: false
    property bool isHeadset: false
    property bool supportsNoiseOff: true
    property bool supportsNoiseControl: true
    property bool supportsAdaptive: false
    property bool supportsConversationalAwareness: false
    property bool supportsOneBudANC: false
    property int noiseMode: Model.NOISE_UNKNOWN
    property int adaptiveNoiseLevel: 0
    property bool oneBudANC: false
    property bool conversationalAwareness: false
    property int earDetectionBehavior: Model.EAR_PAUSE_ONE_OUT
    property int lidState: Model.LID_UNKNOWN
    property bool schemaTooNew: false
    property var left: Model.defaultPod()
    property var right: Model.defaultPod()
    property var caseBattery: ({ level: Model.LEVEL_UNKNOWN, charging: false })
    property var headset: ({ level: Model.LEVEL_UNKNOWN, charging: false })

    property string lastError: ""
    property string actionStatus: ""
    property bool busy: false
    property bool hideWhenDisconnected: (Quickshell.env("CACHYPODS_HIDE_WHEN_DISCONNECTED") || "1") !== "0"

    // Computed display helpers
    readonly property bool hasAirPods: daemonReachable && connected
    readonly property bool hasBattery: {
        if (!daemonReachable) return false
        if (isHeadset) return headset.level !== Model.LEVEL_UNKNOWN
        return left.level !== Model.LEVEL_UNKNOWN
            || right.level !== Model.LEVEL_UNKNOWN
            || effectiveCaseLevel !== Model.LEVEL_UNKNOWN
    }
    readonly property int effectiveCaseLevel: Model.effectiveCaseLevel(caseBattery, lidState)
    readonly property bool showBarItem: !hideWhenDisconnected || hasAirPods || hasBattery
    readonly property var availableModes: Model.availableModes(supportsNoiseControl, supportsNoiseOff, supportsAdaptive)
    readonly property bool lowBattery: {
        if (!hasAirPods) return false
        if (isHeadset) return headset.level !== Model.LEVEL_UNKNOWN && headset.level <= 20 && !headset.charging
        const lLow = left.level !== Model.LEVEL_UNKNOWN && left.level <= 20 && !left.charging
        const rLow = right.level !== Model.LEVEL_UNKNOWN && right.level <= 20 && !right.charging
        return lLow || rLow
    }
    readonly property bool anyCharging: {
        if (isHeadset) return headset.charging
        return left.charging || right.charging || caseBattery.charging
    }
    readonly property string title: (hasAirPods || hasBattery)
        ? (deviceName || modelName || "AirPods")
        : "AirPods"
    readonly property string statusText: {
        if (schemaTooNew) return "Update required"
        if (!daemonReachable) return "Service offline"
        if (hasAirPods) return "Connected"
        return hasBattery ? "Nearby" : "Disconnected"
    }
    readonly property string barLabel: {
        if (!hasBattery) return ""
        if (isHeadset) {
            return headset.level === Model.LEVEL_UNKNOWN ? ""
                : headset.level + "%" + (headset.charging ? "\u26a1" : "")
        }
        const parts = []
        if (left.level !== Model.LEVEL_UNKNOWN)
            parts.push("L " + left.level + "%" + (left.charging ? "\u26a1" : ""))
        if (right.level !== Model.LEVEL_UNKNOWN)
            parts.push("R " + right.level + "%" + (right.charging ? "\u26a1" : ""))
        if (parts.length === 0 && effectiveCaseLevel !== Model.LEVEL_UNKNOWN)
            parts.push("C " + effectiveCaseLevel + "%" + (caseBattery.charging ? "\u26a1" : ""))
        return parts.join(" ")
    }
    readonly property var assetNames: Model.modelAssets(modelInt, isProSeries, isHeadset)
    readonly property string podImageSource: Qt.resolvedUrl("assets/" + assetNames.pod)
    readonly property string caseImageSource: Qt.resolvedUrl("assets/" + assetNames.caseImg)

    // Optimistic update tracking
    property string _pendingField: ""
    property var _pendingValue: null
    property var _queued: null

    function _settle(field, reported) {
        if (_pendingField !== field) return reported
        if (reported === _pendingValue) {
            _clearPending()
            return reported
        }
        return _pendingValue
    }

    function _clearPending() {
        _pendingField = ""
        _pendingValue = null
        settleTimer.stop()
    }

    function _setOptimistic(field, value) {
        if (field === "noiseMode") noiseMode = value
        else if (field === "adaptiveNoiseLevel") adaptiveNoiseLevel = value
        else if (field === "oneBudANC") oneBudANC = value
        else if (field === "conversationalAwareness") conversationalAwareness = value
        else if (field === "earDetectionBehavior") earDetectionBehavior = value
    }

    function _applyStatus(raw) {
        const s = Model.parseStatus(raw)
        if (!s.ok) {
            daemonReachable = true
            connected = false
            schemaTooNew = s.schemaTooNew
            lastError = s.lastError
            return
        }
        daemonReachable = true
        schemaTooNew = false
        lastError = ""
        connected = s.connected
        deviceName = s.deviceName
        modelName = s.modelName
        modelNumber = s.modelNumber
        modelInt = s.modelInt
        isProSeries = s.isProSeries
        isHeadset = s.isHeadset
        supportsNoiseOff = s.supportsNoiseOff
        supportsNoiseControl = s.supportsNoiseControl
        supportsAdaptive = s.supportsAdaptive
        supportsConversationalAwareness = s.supportsConversationalAwareness
        supportsOneBudANC = s.supportsOneBudANC
        left = s.left
        right = s.right
        caseBattery = s.caseBattery
        headset = s.headset
        lidState = s.lidState
        noiseMode = _settle("noiseMode", s.noiseMode)
        adaptiveNoiseLevel = _settle("adaptiveNoiseLevel", s.adaptiveNoiseLevel)
        oneBudANC = _settle("oneBudANC", s.oneBudANC)
        conversationalAwareness = _settle("conversationalAwareness", s.conversationalAwareness)
        earDetectionBehavior = _settle("earDetectionBehavior", s.earDetectionBehavior)
    }

    function _stateGone() {
        daemonReachable = false
        connected = false
        schemaTooNew = false
        lastError = ""
        left = Model.defaultPod()
        right = Model.defaultPod()
        caseBattery = { level: Model.LEVEL_UNKNOWN, charging: false }
        headset = { level: Model.LEVEL_UNKNOWN, charging: false }
        lidState = Model.LID_UNKNOWN
    }

    function refresh() {
        statusFile.reload()
    }

    function _send(verb, field, optimistic) {
        if (!verb || verb === "") return
        if (busy) {
            _queued = { verb: verb, field: field, optimistic: optimistic }
            if (field) {
                _pendingField = field
                _pendingValue = optimistic
                _setOptimistic(field, optimistic)
                settleTimer.restart()
            }
            return
        }
        if (field) {
            _pendingField = field
            _pendingValue = optimistic
            _setOptimistic(field, optimistic)
            settleTimer.restart()
        }
        busy = true
        ctlProc.command = ["sh", "-c",
            'if [ -x "$1" ]; then exec "$1" "$2"; else exec librepods-ctl "$2"; fi',
            "cachypods-ctl", ctlBin, verb]
        ctlProc.running = true
    }

    function setNoiseMode(mode) {
        if (availableModes.indexOf(mode) < 0) return
        _send(Model.noiseModeVerb(mode), "noiseMode", mode)
    }

    function cycleNoiseMode() {
        if (!hasAirPods) return
        const modes = availableModes
        if (modes.length === 0) return
        const idx = modes.indexOf(noiseMode)
        const next = idx < 0 ? modes[0] : modes[(idx + 1) % modes.length]
        setNoiseMode(next)
    }

    function setAdaptiveLevel(level) {
        const clamped = Math.max(0, Math.min(100, Math.round(level)))
        _send("adaptive:" + clamped, "adaptiveNoiseLevel", clamped)
    }

    function setConversationalAwareness(enabled) {
        _send(enabled ? "ca:on" : "ca:off", "conversationalAwareness", enabled)
    }

    function setOneBudANC(enabled) {
        _send(enabled ? "onebud:on" : "onebud:off", "oneBudANC", enabled)
    }

    function setEarDetection(behavior) {
        if (behavior < 0 || behavior >= Model.EAR_BEHAVIOR_COUNT) return
        _send(Model.earDetectionVerb(behavior), "earDetectionBehavior", behavior)
    }

    function connectAirPods() {
        _send("connect", "", null)
    }

    function disconnectAirPods() {
        _send("disconnect", "", null)
    }

    function startDaemon() {
        actionStatus = "Starting librepods service\u2026"
        actionTimer.restart()
        Quickshell.execDetached(["systemctl", "--user", "start", "librepods.service"])
        delayedRefresh.restart()
    }

    FileView {
        id: statusFile
        path: root.statePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root._applyStatus(text())
        onLoadFailed: root._stateGone()
    }

    // Handles atomic QSaveFile renames and file creation/deletion when the
    // kernel watch is detached or status.json didn't exist at startup.
    Timer {
        interval: 2500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: statusFile.reload()
    }

    Timer {
        id: delayedRefresh
        interval: 1200
        onTriggered: statusFile.reload()
    }

    Timer {
        id: settleTimer
        interval: 4000
        onTriggered: {
            root._clearPending()
            statusFile.reload()
        }
    }

    Timer {
        id: actionTimer
        interval: 2400
        onTriggered: root.actionStatus = ""
    }

    Process {
        id: ctlProc
        property string errBuf: ""
        stderr: StdioCollector {
            onStreamFinished: ctlProc.errBuf = text.trim()
        }
        onExited: (exitCode) => {
            root.busy = false
            if (exitCode !== 0) {
                root._clearPending()
                root._queued = null
                const msg = ctlProc.errBuf !== "" ? ctlProc.errBuf : "librepods-ctl rejected the command"
                root.actionStatus = Model.elideError(msg)
                actionTimer.restart()
                statusFile.reload()
            }
            ctlProc.errBuf = ""
            if (root._queued) {
                const nxt = root._queued
                root._queued = null
                root._send(nxt.verb, nxt.field, nxt.optimistic)
            } else {
                statusFile.reload()
            }
        }
    }
}
