import QtQuick
import Quickshell
import "../components"
import "../themes"
import "PodsModel.js" as Model

// Liquid Glass AirPods panel styled directly with the active Material3 theme
// tokens (glassTint, glassBorder, glassRadius, chromeEdges, fontFamily).
Rectangle {
    id: panel

    property var screen: null
    property real show: 1
    signal dismiss()

    readonly property int pad: 14
    readonly property color accent: Material3.primary
    readonly property color ink: Material3.glassInk
    readonly property color dim: Material3.glassDim
    readonly property int animMs: Material3.reduceMotion ? 0 : Material3.durationShort

    function batteryColor(level, charging) {
        if (charging) return Material3.primary
        if (level === Model.LEVEL_UNKNOWN) return Material3.glassDim
        if (level <= 15) return Material3.error
        if (level <= 30) return Material3.tertiary
        return Material3.success
    }

    function openBluetoothSettings() {
        Quickshell.execDetached(["sh", "-c",
            'qs -d -n -p "$1"; qs ipc -p "$1" call settings open bluetooth',
            "open-settings", Quickshell.shellPath("ControlCenter.qml")])
        panel.dismiss()
    }

    width: 348
    height: content.implicitHeight + pad * 2
    radius: Material3.glassRadius(20)
    color: Material3.glassTint
    border.width: 1
    border.color: Material3.glassBorder

    Glass { screen: panel.screen; follow: panel.show }

    // Keep clicks inside the card; clicks outside dismiss via parent MouseArea.
    MouseArea { anchors.fill: parent }

    // ── Inline liquid-glass primitives ──────────────────────────

    component GlassTile: Rectangle {
        radius: Material3.glassRadius(14)
        color: Material3.glassFill(0.07)
        border.width: 1
        border.color: Material3.glassFill(0.08)
    }

    component SectionLabel: Text {
        color: Material3.glassDim
        font.family: Material3.fontFamily
        font.pixelSize: 10
        font.weight: Font.DemiBold
        font.letterSpacing: 0.9
    }

    component GlassToggle: Item {
        id: sw
        property bool on: false
        property bool disabled: false
        signal toggled(bool next)

        width: 38
        height: 22
        opacity: disabled ? 0.5 : 1

        Rectangle {
            anchors.fill: parent
            radius: 11
            color: sw.on ? Material3.primary : Material3.glassFill(0.18)
            border.width: 1
            border.color: sw.on ? Material3.withAlpha(Material3.primary, 0.4) : Material3.glassFill(0.08)
            Behavior on color { ColorAnimation { duration: Material3.reduceMotion ? 0 : 150 } }
        }
        Rectangle {
            x: sw.on ? 18 : 2
            y: 2
            width: 18
            height: 18
            radius: 9
            color: sw.on ? Material3.on.primary : "#ffffff"
            Behavior on x {
                NumberAnimation {
                    duration: Material3.reduceMotion ? 0 : 160
                    easing.type: Easing.OutCubic
                }
            }
        }
        TapHandler {
            enabled: !sw.disabled
            onTapped: sw.toggled(!sw.on)
        }
    }

    component BatteryCell: GlassTile {
        id: cell
        property string label: ""
        property string imageSource: ""
        property bool mirrorImage: false
        property int level: Model.LEVEL_UNKNOWN
        property bool charging: false
        property bool inEar: false
        property string meta: ""
        property color barColor: Material3.success

        readonly property bool available: level !== Model.LEVEL_UNKNOWN
        readonly property real fraction: Model.levelFraction(level)

        height: 114

        Column {
            anchors.centerIn: parent
            width: parent.width - 14
            spacing: 5

            Item {
                width: parent.width
                height: 40

                Image {
                    anchors.centerIn: parent
                    source: cell.imageSource
                    width: 40
                    height: 38
                    fillMode: Image.PreserveAspectFit
                    mipmap: true
                    smooth: true
                    mirror: cell.mirrorImage
                    opacity: !cell.available ? 0.28 : (cell.meta === "Ready" ? 0.72 : 1.0)
                    Behavior on opacity { NumberAnimation { duration: Material3.reduceMotion ? 0 : 180 } }
                }

                // Small charging / in-ear indicator dot in top-right corner of artwork
                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    width: 16
                    height: 16
                    radius: 8
                    visible: cell.charging
                    color: Material3.withAlpha(Material3.primary, 0.22)
                    border.width: 1
                    border.color: Material3.withAlpha(Material3.primary, 0.5)

                    Icon {
                        anchors.centerIn: parent
                        name: "bolt"
                        size: 10
                        fill: true
                        color: Material3.primary
                    }
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 4

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: cell.label
                    color: Material3.glassDim
                    font.family: Material3.fontFamily
                    font.pixelSize: 10
                    font.weight: Font.Medium
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Model.levelText(cell.level)
                    color: cell.available ? Material3.glassInk : Material3.glassDim
                    font.family: Material3.fontFamilyMono
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
            }

            // Animated battery meter
            Rectangle {
                width: parent.width
                height: 5
                radius: 3
                color: Material3.glassFill(0.14)
                clip: true

                Rectangle {
                    width: cell.available ? Math.max(4, parent.width * cell.fraction) : 0
                    height: parent.height
                    radius: 3
                    color: cell.barColor
                    Behavior on width {
                        NumberAnimation {
                            duration: Material3.reduceMotion ? 0 : 280
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on color { ColorAnimation { duration: Material3.reduceMotion ? 0 : 200 } }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: cell.meta !== "" ? cell.meta : "\u00a0"
                color: cell.charging ? Material3.primary
                    : cell.inEar ? Material3.success
                    : Material3.glassDim
                font.family: Material3.fontFamily
                font.pixelSize: 10
                font.weight: cell.charging || cell.inEar ? Font.Medium : Font.Normal
                elide: Text.ElideRight
            }
        }
    }

    component ActionPill: Rectangle {
        id: pill
        property string label: ""
        property string iconName: ""
        property bool accentFill: false
        signal tapped()

        height: 28
        implicitWidth: pillRow.implicitWidth + 18
        radius: Material3.glassRadius(10)
        color: accentFill
            ? Material3.primary
            : (pillHover.hovered ? Material3.glassFill(0.16) : Material3.glassFill(0.09))
        border.width: 1
        border.color: accentFill ? "transparent" : Material3.glassFill(0.08)

        Behavior on color { ColorAnimation { duration: Material3.reduceMotion ? 0 : 120 } }

        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 5

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: pill.iconName !== ""
                name: pill.iconName !== "" ? pill.iconName : "circle"
                size: 13
                color: pill.accentFill ? Material3.on.primary : Material3.glassInk
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: pill.label
                color: pill.accentFill ? Material3.on.primary : Material3.glassInk
                font.family: Material3.fontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }
        HoverHandler { id: pillHover }
        TapHandler { onTapped: pill.tapped() }
    }

    // ── Main Content ────────────────────────────────────────────

    Column {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: panel.pad
        spacing: 12

        // 1. Header
        Item {
            width: parent.width
            height: 48

            // Hero icon bubble
            Rectangle {
                id: heroBadge
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 44
                height: 44
                radius: Material3.glassRadius(14)
                color: PodsService.hasAirPods
                    ? Material3.withAlpha(Material3.primary, 0.16)
                    : Material3.glassFill(0.08)
                border.width: 1
                border.color: PodsService.hasAirPods
                    ? Material3.withAlpha(Material3.primary, 0.35)
                    : Material3.glassFill(0.08)

                Image {
                    anchors.centerIn: parent
                    source: PodsService.podImageSource
                    width: 28
                    height: 30
                    fillMode: Image.PreserveAspectFit
                    mipmap: true
                    smooth: true
                    opacity: PodsService.hasAirPods ? 1.0 : 0.45
                }
            }

            Column {
                anchors.left: heroBadge.right
                anchors.leftMargin: 11
                anchors.right: headerBtn.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Text {
                    width: parent.width
                    text: PodsService.title
                    color: panel.ink
                    font.family: Material3.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }

                Row {
                    spacing: 6

                    // Status dot
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 6
                        height: 6
                        radius: 3
                        color: PodsService.schemaTooNew || !PodsService.daemonReachable
                            ? Material3.error
                            : PodsService.hasAirPods ? Material3.success
                            : PodsService.hasBattery ? Material3.info
                            : Material3.glassDim
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            const m = PodsService.modelName
                            if (PodsService.hasAirPods && m && m !== PodsService.deviceName)
                                return m + " \u00b7 " + PodsService.statusText
                            return PodsService.statusText
                        }
                        color: panel.dim
                        font.family: Material3.fontFamily
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }
                }
            }

            // Connect / Disconnect / Start quick button
            Rectangle {
                id: headerBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 30
                height: 30
                radius: 15
                color: headerBtnHover.hovered ? Material3.glassFill(0.18) : Material3.glassFill(0.09)
                border.width: 1
                border.color: Material3.glassFill(0.08)

                Icon {
                    anchors.centerIn: parent
                    name: !PodsService.daemonReachable ? "play"
                        : PodsService.hasAirPods ? "link_off"
                        : "bluetooth_connected"
                    size: 15
                    color: !PodsService.daemonReachable ? Material3.primary
                        : PodsService.hasAirPods ? Material3.glassInk
                        : Material3.primary
                }
                HoverHandler { id: headerBtnHover }
                TapHandler {
                    onTapped: {
                        if (!PodsService.daemonReachable) PodsService.startDaemon()
                        else if (PodsService.hasAirPods) PodsService.disconnectAirPods()
                        else PodsService.connectAirPods()
                    }
                }
            }
        }

        // 2. Inline error / offline banner
        GlassTile {
            width: parent.width
            height: bannerCol.implicitHeight + 16
            visible: PodsService.actionStatus !== ""
                || PodsService.lastError !== ""
                || (!PodsService.daemonReachable && !PodsService.schemaTooNew)
                || (!PodsService.hasAirPods && PodsService.daemonReachable && !PodsService.schemaTooNew)
            color: (PodsService.actionStatus !== "" || PodsService.lastError !== "" || PodsService.schemaTooNew)
                ? Material3.withAlpha(Material3.error, 0.14)
                : Material3.glassFill(0.06)
            border.color: (PodsService.actionStatus !== "" || PodsService.lastError !== "" || PodsService.schemaTooNew)
                ? Material3.withAlpha(Material3.error, 0.35)
                : Material3.glassFill(0.08)

            Column {
                id: bannerCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 8

                Row {
                    width: parent.width
                    spacing: 8

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: (PodsService.actionStatus !== "" || PodsService.lastError !== "" || PodsService.schemaTooNew)
                            ? "warning" : "info"
                        size: 15
                        color: (PodsService.actionStatus !== "" || PodsService.lastError !== "" || PodsService.schemaTooNew)
                            ? Material3.error : Material3.info
                    }

                    Text {
                        width: parent.width - 23
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            if (PodsService.actionStatus !== "") return PodsService.actionStatus
                            if (PodsService.lastError !== "") return PodsService.lastError
                            if (!PodsService.daemonReachable) return "librepods daemon is not running."
                            return "Connect your AirPods in Bluetooth to adjust noise controls."
                        }
                        color: panel.ink
                        font.family: Material3.fontFamily
                        font.pixelSize: 11
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }
                }

                ActionPill {
                    visible: !PodsService.daemonReachable && !PodsService.schemaTooNew
                    label: "Start Service"
                    iconName: "play"
                    accentFill: true
                    onTapped: PodsService.startDaemon()
                }
            }
        }

        // 3. Battery Section
        Column {
            width: parent.width
            spacing: 7
            visible: PodsService.hasBattery

            SectionLabel { text: "BATTERY" }

            // AirPods Max single headset layout
            GlassTile {
                width: parent.width
                height: 68
                visible: PodsService.isHeadset

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 14
                    spacing: 12

                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        source: PodsService.podImageSource
                        width: 44
                        height: 44
                        fillMode: Image.PreserveAspectFit
                        mipmap: true
                        smooth: true
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 56
                        spacing: 6

                        Row {
                            width: parent.width

                            Text {
                                text: "Headphones"
                                color: panel.ink
                                font.family: Material3.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }
                            Item { width: Math.max(0, parent.width - 140); height: 1 }
                            Text {
                                anchors.right: undefined
                                text: PodsService.headset.charging ? "Charging \u00b7 " : ""
                                color: Material3.primary
                                font.family: Material3.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                            Text {
                                text: Model.levelText(PodsService.headset.level)
                                color: panel.ink
                                font.family: Material3.fontFamilyMono
                                font.pixelSize: 13
                                font.weight: Font.Bold
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 6
                            radius: 3
                            color: Material3.glassFill(0.14)
                            clip: true

                            Rectangle {
                                width: Math.max(0, parent.width * Model.levelFraction(PodsService.headset.level))
                                height: parent.height
                                radius: 3
                                color: panel.batteryColor(PodsService.headset.level, PodsService.headset.charging)
                                Behavior on width {
                                    NumberAnimation {
                                        duration: Material3.reduceMotion ? 0 : 280
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Standard AirPods 3-tile bento row
            Row {
                width: parent.width
                spacing: 8
                visible: !PodsService.isHeadset

                readonly property real tileW: (width - spacing * 2) / 3

                BatteryCell {
                    width: parent.tileW
                    label: "L"
                    imageSource: PodsService.podImageSource
                    level: PodsService.left.level
                    charging: PodsService.left.charging
                    inEar: PodsService.left.inEar
                    meta: Model.podMeta(PodsService.left)
                    barColor: panel.batteryColor(PodsService.left.level, PodsService.left.charging)
                }

                BatteryCell {
                    width: parent.tileW
                    label: "R"
                    imageSource: PodsService.podImageSource
                    mirrorImage: true
                    level: PodsService.right.level
                    charging: PodsService.right.charging
                    inEar: PodsService.right.inEar
                    meta: Model.podMeta(PodsService.right)
                    barColor: panel.batteryColor(PodsService.right.level, PodsService.right.charging)
                }

                BatteryCell {
                    width: parent.tileW
                    label: "Case"
                    imageSource: PodsService.caseImageSource
                    level: PodsService.effectiveCaseLevel
                    charging: PodsService.caseBattery.charging
                    inEar: false
                    meta: Model.lidText(PodsService.lidState) || (PodsService.caseBattery.charging ? "Charging" : "")
                    barColor: panel.batteryColor(PodsService.effectiveCaseLevel, PodsService.caseBattery.charging)
                }
            }
        }

        // 4. Listening Mode Segmented Selector
        Column {
            width: parent.width
            spacing: 7
            visible: PodsService.hasAirPods && PodsService.availableModes.length > 0

            Row {
                width: parent.width
                SectionLabel { text: "LISTENING MODE" }
                Item { width: 8; height: 1 }
                Text {
                    text: Model.noiseModeName(PodsService.noiseMode)
                    color: Material3.primary
                    font.family: Material3.fontFamily
                    font.pixelSize: 10
                    font.weight: Font.Medium
                }
            }

            Rectangle {
                id: modeTrack
                width: parent.width
                height: 54
                radius: Material3.glassRadius(14)
                color: Material3.glassFill(0.08)
                border.width: 1
                border.color: Material3.glassFill(0.08)

                readonly property var modes: PodsService.availableModes
                readonly property int activeIndex: modes.indexOf(PodsService.noiseMode)
                readonly property real segW: modes.length > 0 ? (width - 8) / modes.length : 0

                // Gliding active liquid-glass pill
                Rectangle {
                    visible: modeTrack.activeIndex >= 0
                    x: 4 + Math.max(0, modeTrack.activeIndex) * modeTrack.segW
                    y: 4
                    width: modeTrack.segW
                    height: modeTrack.height - 8
                    radius: Material3.glassRadius(10)
                    color: Material3.primary

                    Behavior on x {
                        NumberAnimation {
                            duration: Material3.reduceMotion ? 0 : 210
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Row {
                    anchors.fill: parent
                    anchors.margins: 4

                    Repeater {
                        model: modeTrack.modes

                        delegate: Item {
                            required property int modelData
                            readonly property bool selected: modelData === PodsService.noiseMode

                            width: modeTrack.segW
                            height: parent.height

                            Rectangle {
                                anchors.fill: parent
                                radius: Material3.glassRadius(10)
                                color: Material3.glassWash
                                opacity: !selected && segHover.hovered ? 0.08 : 0
                            }

                            Column {
                                anchors.centerIn: parent
                                spacing: 2

                                Icon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    name: modelData === Model.NOISE_OFF ? "volume_off"
                                        : modelData === Model.NOISE_TRANSPARENCY ? "mic"
                                        : modelData === Model.NOISE_ADAPTIVE ? "tune"
                                        : "headphones"
                                    size: 15
                                    fill: selected
                                    color: selected ? Material3.on.primary : Material3.glassInk
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: Model.noiseModeShort(modelData)
                                    color: selected ? Material3.on.primary : Material3.glassInk
                                    font.family: Material3.fontFamily
                                    font.pixelSize: 10
                                    font.weight: selected ? Font.DemiBold : Font.Medium
                                }
                            }

                            HoverHandler { id: segHover }
                            TapHandler {
                                onTapped: PodsService.setNoiseMode(modelData)
                            }
                        }
                    }
                }
            }
        }

        // 5. Adaptive Noise Level (only while in Adaptive mode on H2 hardware)
        GlassTile {
            width: parent.width
            height: adaptiveCol.implicitHeight + 20
            visible: PodsService.hasAirPods
                && PodsService.supportsAdaptive
                && PodsService.noiseMode === Model.NOISE_ADAPTIVE

            Column {
                id: adaptiveCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 8

                Row {
                    width: parent.width

                    Text {
                        text: "Adaptive Level"
                        color: panel.ink
                        font.family: Material3.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }
                    Item { width: Math.max(0, parent.width - 135); height: 1 }
                    Text {
                        text: Math.round(adaptiveSlider.value) + "%"
                        color: Material3.primary
                        font.family: Material3.fontFamilyMono
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }
                }

                Item {
                    id: adaptiveSlider
                    width: parent.width
                    height: 24

                    property real value: PodsService.adaptiveNoiseLevel
                    readonly property bool dragging: sliderArea.pressed
                    readonly property real frac: Math.max(0, Math.min(1, value / 100))
                    readonly property real travel: Math.max(1, width - height)

                    Binding {
                        target: adaptiveSlider
                        property: "value"
                        value: PodsService.adaptiveNoiseLevel
                        when: !adaptiveSlider.dragging
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: Material3.glassFill(0.14)
                    }
                    Rectangle {
                        width: adaptiveSlider.frac * adaptiveSlider.travel + adaptiveSlider.height
                        height: parent.height
                        radius: height / 2
                        color: Material3.primary
                    }
                    Rectangle {
                        x: adaptiveSlider.frac * adaptiveSlider.travel
                        width: adaptiveSlider.height
                        height: adaptiveSlider.height
                        radius: height / 2
                        color: "#ffffff"
                        border.width: 1
                        border.color: Qt.rgba(0, 0, 0, 0.2)
                    }
                    Icon {
                        x: 6
                        anchors.verticalCenter: parent.verticalCenter
                        name: "tune"
                        size: 12
                        fill: true
                        color: Material3.on.primary
                    }
                    MouseArea {
                        id: sliderArea
                        anchors.fill: parent
                        preventStealing: true
                        function update(x) {
                            const f = Math.max(0, Math.min(1, (x - adaptiveSlider.height / 2) / adaptiveSlider.travel))
                            adaptiveSlider.value = Math.round(f * 100)
                        }
                        onPressed: (m) => update(m.x)
                        onPositionChanged: (m) => { if (pressed) update(m.x) }
                        onReleased: PodsService.setAdaptiveLevel(adaptiveSlider.value)
                    }
                }

                Row {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: [0, 25, 50, 75, 100]

                        delegate: Rectangle {
                            required property int modelData
                            readonly property bool active: Math.round(PodsService.adaptiveNoiseLevel) === modelData

                            width: (adaptiveCol.width - 24) / 5
                            height: 22
                            radius: Material3.glassRadius(7)
                            color: active
                                ? Material3.withAlpha(Material3.primary, 0.24)
                                : (presetHover.hovered ? Material3.glassFill(0.12) : Material3.glassFill(0.06))
                            border.width: 1
                            border.color: active
                                ? Material3.withAlpha(Material3.primary, 0.5)
                                : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: modelData + "%"
                                color: active ? Material3.primary : Material3.glassDim
                                font.family: Material3.fontFamilyMono
                                font.pixelSize: 10
                                font.weight: active ? Font.Bold : Font.Normal
                            }
                            HoverHandler { id: presetHover }
                            TapHandler { onTapped: PodsService.setAdaptiveLevel(modelData) }
                        }
                    }
                }
            }
        }

        // 6. Smart Playback Controls
        Column {
            width: parent.width
            spacing: 7
            visible: PodsService.hasAirPods

            SectionLabel { text: "CONTROLS" }

            GlassTile {
                width: parent.width
                height: controlsCol.implicitHeight + 16

                Column {
                    id: controlsCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10

                    // Conversation Awareness
                    Item {
                        width: parent.width
                        height: 28
                        visible: PodsService.supportsConversationalAwareness

                        Column {
                            anchors.left: parent.left
                            anchors.right: caToggle.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                text: "Conversation Awareness"
                                color: panel.ink
                                font.family: Material3.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }
                            Text {
                                text: "Lowers volume while speaking"
                                color: panel.dim
                                font.family: Material3.fontFamily
                                font.pixelSize: 10
                            }
                        }

                        GlassToggle {
                            id: caToggle
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            on: PodsService.conversationalAwareness
                            disabled: PodsService.busy
                            onToggled: (next) => PodsService.setConversationalAwareness(next)
                        }
                    }

                    // Divider
                    Rectangle {
                        width: parent.width
                        height: 1
                        visible: PodsService.supportsConversationalAwareness && PodsService.supportsOneBudANC
                        color: Material3.glassFill(0.1)
                    }

                    // One-Bud ANC
                    Item {
                        width: parent.width
                        height: 28
                        visible: PodsService.supportsOneBudANC

                        Column {
                            anchors.left: parent.left
                            anchors.right: oneBudToggle.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                text: "One-Bud Noise Cancellation"
                                color: panel.ink
                                font.family: Material3.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }
                            Text {
                                text: "Allow ANC with one AirPod in"
                                color: panel.dim
                                font.family: Material3.fontFamily
                                font.pixelSize: 10
                            }
                        }

                        GlassToggle {
                            id: oneBudToggle
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            on: PodsService.oneBudANC
                            disabled: PodsService.busy
                            onToggled: (next) => PodsService.setOneBudANC(next)
                        }
                    }

                    // Divider
                    Rectangle {
                        width: parent.width
                        height: 1
                        visible: PodsService.supportsConversationalAwareness || PodsService.supportsOneBudANC
                        color: Material3.glassFill(0.1)
                    }

                    // Ear Detection segmented selector
                    Column {
                        width: parent.width
                        spacing: 6

                        Text {
                            text: "Ear Detection Pause"
                            color: panel.ink
                            font.family: Material3.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }

                        Rectangle {
                            id: earTrack
                            width: parent.width
                            height: 28
                            radius: Material3.glassRadius(9)
                            color: Material3.glassFill(0.08)

                            readonly property real segW: (width - 6) / 3

                            Rectangle {
                                x: 3 + PodsService.earDetectionBehavior * earTrack.segW
                                y: 3
                                width: earTrack.segW
                                height: earTrack.height - 6
                                radius: Material3.glassRadius(7)
                                color: Material3.primaryContainer
                                border.width: 1
                                border.color: Material3.withAlpha(Material3.primary, 0.35)

                                Behavior on x {
                                    NumberAnimation {
                                        duration: Material3.reduceMotion ? 0 : 180
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }

                            Row {
                                anchors.fill: parent
                                anchors.margins: 3

                                Repeater {
                                    model: [Model.EAR_PAUSE_ONE_OUT, Model.EAR_PAUSE_BOTH_OUT, Model.EAR_DISABLED]

                                    delegate: Item {
                                        required property int modelData
                                        readonly property bool selected: modelData === PodsService.earDetectionBehavior

                                        width: earTrack.segW
                                        height: parent.height

                                        Text {
                                            anchors.centerIn: parent
                                            text: Model.earDetectionShort(modelData)
                                            color: selected ? Material3.primary : Material3.glassDim
                                            font.family: Material3.fontFamily
                                            font.pixelSize: 10
                                            font.weight: selected ? Font.DemiBold : Font.Medium
                                        }
                                        TapHandler {
                                            onTapped: PodsService.setEarDetection(modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // 7. Footer Actions
        Item {
            width: parent.width
            height: 28

            ActionPill {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                label: "Refresh"
                iconName: "refresh"
                onTapped: PodsService.refresh()
            }

            ActionPill {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                label: "Bluetooth\u2026"
                iconName: "bluetooth"
                onTapped: panel.openBluetoothSettings()
            }
        }
    }

    ChromeEdge { radius: panel.radius; restIntensity: 0.45 }
}
