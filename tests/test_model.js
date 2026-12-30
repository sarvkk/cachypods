// Unit tests for qml/PodsModel.js (run with: node tests/test_model.js)
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const vm = require("node:vm")

const modelPath = path.join(__dirname, "..", "qml", "PodsModel.js")
const rawCode = fs.readFileSync(modelPath, "utf8").replace(/^\.pragma\s+library\s*/m, "")
const ctx = vm.createContext({})
vm.runInContext(rawCode, ctx, { filename: modelPath })
const M = ctx

// Empty / invalid input
let s = M.parseStatus("")
assert.equal(s.ok, false)
assert.match(s.lastError, /empty/i)

s = M.parseStatus("{not json")
assert.equal(s.ok, false)
assert.match(s.lastError, /read/i)

s = M.parseStatus(JSON.stringify({ connected: true }))
assert.equal(s.ok, false)
assert.match(s.lastError, /schema_version/)

s = M.parseStatus(JSON.stringify({ schema_version: 99 }))
assert.equal(s.ok, false)
assert.equal(s.schemaTooNew, true)

// Full AirPods Pro 2 payload
s = M.parseStatus(JSON.stringify({
    schema_version: 1,
    connected: true,
    device_name: "Sarvajit's AirPods",
    model_name: "AirPods Pro 2 (USB-C)",
    model_int: 6,
    is_pro_series: true,
    is_headset: false,
    supports_noise_off: true,
    supports_noise_control: true,
    supports_adaptive: true,
    supports_conversational_awareness: true,
    supports_one_bud_anc: true,
    noise_mode: 3,
    adaptive_noise_level: 65,
    one_bud_anc_mode: true,
    conversational_awareness: true,
    ear_detection_behavior: 1,
    lid_state: 0,
    left: { available: true, level: 82, charging: false, in_ear: true },
    right: { available: true, level: 78, charging: true, in_ear: false },
    case: { available: true, level: 95, charging: false },
    headset: { available: false, level: -1, charging: false }
}))
assert.equal(s.ok, true)
assert.equal(s.connected, true)
assert.equal(s.modelName, "AirPods Pro 2 (USB-C)")
assert.equal(s.left.level, 82)
assert.equal(s.left.inEar, true)
assert.equal(s.right.charging, true)
assert.equal(s.caseBattery.level, 95)
assert.equal(s.noiseMode, M.NOISE_ADAPTIVE)
assert.equal(s.adaptiveNoiseLevel, 65)
assert.equal(s.earDetectionBehavior, M.EAR_PAUSE_BOTH_OUT)
assert.equal(M.podMeta(s.left), "In ear")
assert.equal(M.podMeta(s.right), "Charging")
assert.equal(M.lidText(s.lidState), "Lid open")

// Available modes filtering
assert.deepEqual(Array.from(M.availableModes(false, true, true)), [])
assert.deepEqual(Array.from(M.availableModes(true, true, false)), [M.NOISE_OFF, M.NOISE_TRANSPARENCY, M.NOISE_ANC])
assert.deepEqual(Array.from(M.availableModes(true, false, true)), [M.NOISE_TRANSPARENCY, M.NOISE_ADAPTIVE, M.NOISE_ANC])
assert.deepEqual(Array.from(M.availableModes(true, true, true)), [M.NOISE_OFF, M.NOISE_TRANSPARENCY, M.NOISE_ADAPTIVE, M.NOISE_ANC])

// Effective case level hides phantom 0% when lid state unknown and not charging
assert.equal(M.effectiveCaseLevel({ level: 0, charging: false }, M.LID_UNKNOWN), M.LEVEL_UNKNOWN)
assert.equal(M.effectiveCaseLevel({ level: 0, charging: true }, M.LID_UNKNOWN), 0)
assert.equal(M.effectiveCaseLevel({ level: 0, charging: false }, M.LID_CLOSED), 0)
assert.equal(M.effectiveCaseLevel({ level: 42, charging: false }, M.LID_UNKNOWN), 42)

// Hardware artwork mapping
assert.equal(M.modelAssets(M.MODEL_AIRPODS_PRO_2_USBC, true, false).pod, "podpro.png")
assert.equal(M.modelAssets(M.MODEL_AIRPODS_PRO_2_USBC, true, false).caseImg, "podpro_case.png")
assert.equal(M.modelAssets(M.MODEL_AIRPODS_4, false, false).caseImg, "pod4_case.png")
assert.equal(M.modelAssets(M.MODEL_AIRPODS_3, false, false).caseImg, "pod3_case.png")
assert.equal(M.modelAssets(M.MODEL_AIRPODS_MAX_USBC, false, true).pod, "podmax.png")
assert.equal(M.modelAssets(M.MODEL_AIRPODS_2, false, false).pod, "pod.png")

// Verbs and formatting
assert.equal(M.noiseModeVerb(M.NOISE_ANC), "noise:anc")
assert.equal(M.earDetectionVerb(M.EAR_PAUSE_ONE_OUT), "ear:one")
assert.equal(M.levelText(M.LEVEL_UNKNOWN), "--")
assert.equal(M.levelText(50), "50%")
assert.equal(M.elideError("x".repeat(200)).length, M.ELIDED_ERROR_CHARS + 1)

console.log("All PodsModel tests passed.")
