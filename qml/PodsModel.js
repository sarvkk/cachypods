.pragma library

// Cachypods data model — JS port of ubupods/indicator/model.py & omarchy-pods/Model.js.
// Keeps full schema parity with the patched librepods daemon (schema_version: 1).

var NOISE_OFF = 0
var NOISE_ANC = 1
var NOISE_TRANSPARENCY = 2
var NOISE_ADAPTIVE = 3

var LID_OPEN = 0
var LID_CLOSED = 1
var LID_UNKNOWN = 2

var EAR_PAUSE_ONE_OUT = 0
var EAR_PAUSE_BOTH_OUT = 1
var EAR_DISABLED = 2

var SUPPORTED_SCHEMA = 1
var LEVEL_UNKNOWN = -1
var NOISE_UNKNOWN = -1
var EAR_BEHAVIOR_COUNT = 3

var MAX_ERROR_CHARS = 140
var ELIDED_ERROR_CHARS = 137

// Matches AirpodsTrayApp::Enums::AirPodsModel in daemon/enums.h
var MODEL_UNKNOWN = 0
var MODEL_AIRPODS_1 = 1
var MODEL_AIRPODS_2 = 2
var MODEL_AIRPODS_3 = 3
var MODEL_AIRPODS_PRO = 4
var MODEL_AIRPODS_PRO_2_LIGHTNING = 5
var MODEL_AIRPODS_PRO_2_USBC = 6
var MODEL_AIRPODS_MAX_LIGHTNING = 7
var MODEL_AIRPODS_MAX_USBC = 8
var MODEL_AIRPODS_4 = 9
var MODEL_AIRPODS_4_ANC = 10
var MODEL_AIRPODS_PRO_3 = 11
var MODEL_AIRPODS_MAX_2 = 12

function defaultPod() {
    return { level: LEVEL_UNKNOWN, charging: false, inEar: false }
}

function defaultStatus() {
    return {
        ok: false,
        lastError: "",
        schemaVersion: 0,
        schemaTooNew: false,
        connected: false,
        deviceName: "",
        modelName: "",
        modelNumber: "",
        modelInt: MODEL_UNKNOWN,
        isProSeries: false,
        isHeadset: false,
        supportsNoiseOff: true,
        supportsNoiseControl: true,
        supportsAdaptive: false,
        supportsConversationalAwareness: false,
        supportsOneBudANC: false,
        noiseMode: NOISE_UNKNOWN,
        adaptiveNoiseLevel: 0,
        oneBudANC: false,
        conversationalAwareness: false,
        earDetectionBehavior: EAR_PAUSE_ONE_OUT,
        lidState: LID_UNKNOWN,
        left: defaultPod(),
        right: defaultPod(),
        caseBattery: { level: LEVEL_UNKNOWN, charging: false },
        headset: { level: LEVEL_UNKNOWN, charging: false }
    }
}

function _intOr(v, fallback) {
    if (v === null || v === undefined || v === "" || typeof v === "boolean")
        return fallback
    var n = Number(v)
    if (!isFinite(n))
        return fallback
    return Math.trunc(n)
}

function _boolOr(v, fallback) {
    if (v === null || v === undefined)
        return fallback
    return v === true
}

function podFrom(raw) {
    var pod = defaultPod()
    if (!raw || typeof raw !== "object")
        return pod
    if (raw.available !== true)
        return pod
    pod.level = _intOr(raw.level, LEVEL_UNKNOWN)
    pod.charging = raw.charging === true
    pod.inEar = raw.in_ear === true
    return pod
}

function parseStatus(raw) {
    var status = defaultStatus()
    var text = raw === null || raw === undefined ? "" : String(raw).trim()
    if (text === "") {
        status.lastError = "The librepods status file is empty"
        return status
    }
    var parsed
    try {
        parsed = JSON.parse(text)
    } catch (e) {
        status.lastError = "Could not read the librepods status file"
        return status
    }
    if (!parsed || typeof parsed !== "object" || !Object.prototype.hasOwnProperty.call(parsed, "schema_version")) {
        status.lastError = "The librepods status file carried no schema_version"
        return status
    }
    status.schemaVersion = _intOr(parsed.schema_version, 0)
    if (status.schemaVersion > SUPPORTED_SCHEMA) {
        status.schemaTooNew = true
        status.lastError = "librepods speaks status schema " + status.schemaVersion + ", this panel reads " + SUPPORTED_SCHEMA
        return status
    }
    status.ok = true
    status.connected = parsed.connected === true
    status.deviceName = parsed.device_name ? String(parsed.device_name) : ""
    status.modelName = parsed.model_name ? String(parsed.model_name) : ""
    status.modelNumber = parsed.model_number ? String(parsed.model_number) : ""
    status.modelInt = _intOr(parsed.model_int, MODEL_UNKNOWN)
    status.isProSeries = parsed.is_pro_series === true
    status.isHeadset = parsed.is_headset === true
    status.supportsNoiseOff = parsed.supports_noise_off !== false
    status.supportsNoiseControl = _boolOr(parsed.supports_noise_control, true)
    status.supportsAdaptive = _boolOr(parsed.supports_adaptive, status.isProSeries)
    status.supportsConversationalAwareness = _boolOr(parsed.supports_conversational_awareness, status.isProSeries)
    status.supportsOneBudANC = _boolOr(parsed.supports_one_bud_anc, status.isProSeries)
    status.noiseMode = _intOr(parsed.noise_mode, NOISE_UNKNOWN)
    status.adaptiveNoiseLevel = Math.max(0, Math.min(100, _intOr(parsed.adaptive_noise_level, 0)))
    status.oneBudANC = parsed.one_bud_anc_mode === true
    status.conversationalAwareness = parsed.conversational_awareness === true
    status.earDetectionBehavior = _intOr(parsed.ear_detection_behavior, EAR_PAUSE_ONE_OUT)
    status.lidState = _intOr(parsed.lid_state, LID_UNKNOWN)
    status.left = podFrom(parsed.left)
    status.right = podFrom(parsed.right)
    var caseRaw = podFrom(parsed["case"])
    status.caseBattery = { level: caseRaw.level, charging: caseRaw.charging }
    var headsetRaw = podFrom(parsed.headset)
    status.headset = { level: headsetRaw.level, charging: headsetRaw.charging }
    return status
}

function availableModes(hasNoiseControl, hasOff, hasAdaptive) {
    if (!hasNoiseControl)
        return []
    var modes = []
    if (hasOff)
        modes.push(NOISE_OFF)
    modes.push(NOISE_TRANSPARENCY)
    if (hasAdaptive)
        modes.push(NOISE_ADAPTIVE)
    modes.push(NOISE_ANC)
    return modes
}

function noiseModeName(mode) {
    if (mode === NOISE_OFF) return "Off"
    if (mode === NOISE_ANC) return "Noise Cancellation"
    if (mode === NOISE_TRANSPARENCY) return "Transparency"
    if (mode === NOISE_ADAPTIVE) return "Adaptive"
    return "Unknown"
}

function noiseModeShort(mode) {
    if (mode === NOISE_OFF) return "Off"
    if (mode === NOISE_ANC) return "ANC"
    if (mode === NOISE_TRANSPARENCY) return "Transp."
    if (mode === NOISE_ADAPTIVE) return "Adaptive"
    return "?"
}

function noiseModeVerb(mode) {
    var verbs = ["noise:off", "noise:anc", "noise:transparency", "noise:adaptive"]
    return mode >= 0 && mode < verbs.length ? verbs[mode] : ""
}

function earDetectionVerb(behavior) {
    var verbs = ["ear:one", "ear:both", "ear:off"]
    return behavior >= 0 && behavior < verbs.length ? verbs[behavior] : ""
}

function earDetectionName(behavior) {
    if (behavior === EAR_PAUSE_ONE_OUT) return "Pause when one is out"
    if (behavior === EAR_PAUSE_BOTH_OUT) return "Pause when both are out"
    if (behavior === EAR_DISABLED) return "Never pause"
    return "Unknown"
}

function earDetectionShort(behavior) {
    if (behavior === EAR_PAUSE_ONE_OUT) return "One out"
    if (behavior === EAR_PAUSE_BOTH_OUT) return "Both out"
    if (behavior === EAR_DISABLED) return "Off"
    return "?"
}

function levelText(level) {
    return level === LEVEL_UNKNOWN ? "--" : String(level) + "%"
}

function levelFraction(level) {
    if (level === LEVEL_UNKNOWN)
        return 0
    return Math.max(0, Math.min(100, level)) / 100
}

function lidText(lidState) {
    if (lidState === LID_OPEN) return "Lid open"
    if (lidState === LID_CLOSED) return "Lid closed"
    return ""
}

function podMeta(pod) {
    if (!pod) return ""
    if (pod.charging) return "Charging"
    if (pod.inEar) return "In ear"
    if (pod.level !== LEVEL_UNKNOWN) return "Ready"
    return ""
}

function effectiveCaseLevel(caseBat, lidState) {
    if (!caseBat) return LEVEL_UNKNOWN
    // Cases frequently report 0% with unknown lid state when asleep / out of range.
    if (caseBat.level === 0 && !caseBat.charging && lidState === LID_UNKNOWN)
        return LEVEL_UNKNOWN
    return caseBat.level
}

function modelAssets(modelInt, isProSeries, isHeadset) {
    if (isHeadset
        || modelInt === MODEL_AIRPODS_MAX_LIGHTNING
        || modelInt === MODEL_AIRPODS_MAX_USBC
        || modelInt === MODEL_AIRPODS_MAX_2) {
        return { pod: "podmax.png", caseImg: "podmax.png" }
    }
    if (isProSeries
        || modelInt === MODEL_AIRPODS_PRO
        || modelInt === MODEL_AIRPODS_PRO_2_LIGHTNING
        || modelInt === MODEL_AIRPODS_PRO_2_USBC
        || modelInt === MODEL_AIRPODS_PRO_3) {
        return { pod: "podpro.png", caseImg: "podpro_case.png" }
    }
    if (modelInt === MODEL_AIRPODS_4 || modelInt === MODEL_AIRPODS_4_ANC) {
        return { pod: "pod3.png", caseImg: "pod4_case.png" }
    }
    if (modelInt === MODEL_AIRPODS_3) {
        return { pod: "pod3.png", caseImg: "pod3_case.png" }
    }
    return { pod: "pod.png", caseImg: "pod_case.png" }
}

function elideError(text) {
    var v = String(text || "").replace(/\s+/g, " ").trim()
    if (v.length > MAX_ERROR_CHARS)
        return v.slice(0, ELIDED_ERROR_CHARS) + "\u2026"
    return v
}
