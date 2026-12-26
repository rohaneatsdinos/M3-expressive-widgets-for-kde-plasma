import QtQuick
import "m3"
import QtQuick.Dialogs

Item {
    id: al
    property var p
    readonly property var app: p.app
    readonly property bool h24: app.cfg.hourFormat === "24h"
    property string mode: "list"       // list, dial, sheet
    property bool minutes: false
    property bool fromSheet: false
    property int idx: -1
    property int h: 7
    property int m: 0
    property int oldH: 7
    property int oldM: 0
    property var days: [false, false, false, false, false, false, false]
    property string name: ""
    property string sound: ""
    function time(hh, mm) { return Qt.formatTime(new Date(2000, 0, 1, hh, mm), h24 ? "HH:mm" : "h:mm AP") }
    function open(i) {
        const now = new Date(), a = i < 0 ? { h: now.getHours(), m: now.getMinutes() } : app.alarms[i]
        idx = i; h = a.h; m = a.m; days = (a.days || [0, 0, 0, 0, 0, 0, 0]).map(Boolean); name = a.name || ""; sound = a.sound || ""
        minutes = false; fromSheet = false; mode = i < 0 ? "dial" : "sheet"
    }
    function save() {
        const list = app.alarms.slice(), a = { h: h, m: m, on: true, days: days, name: name, sound: sound }
        if (idx < 0) list.push(a); else list[idx] = a
        app.saveAlarms(list); mode = "list"
    }
    function remove() { if (idx >= 0) app.saveAlarms(app.alarms.filter((a, i) => i !== idx)); mode = "list" }
    function toggle(i) { const list = app.alarms.slice(); list[i] = Object.assign({}, list[i], { on: !list[i].on }); app.saveAlarms(list) }

    function repeats(d) {
        const on = [0, 1, 2, 3, 4, 5, 6].filter(i => d && d[i])
        return !on.length ? "Once" : on.length === 7 ? "Every day" : on.map(i => Qt.locale().dayName(i, Locale.ShortFormat)).join(" ")
    }
    component Label: Text {
        color: al.app.fgSurface
        verticalAlignment: Text.AlignVCenter
        fontSizeMode: Text.Fit
        font { family: al.p.fam; pixelSize: al.p.u }
    }
    component Pill: Rectangle {
        signal tapped
        readonly property bool down: press.pressed
        radius: down ? al.p.u * 0.4 : al.p.u * 0.95
        color: al.app.card
        scale: pop.value
        M3Press { id: pop; down: press.pressed }
        Behavior on radius { M3Anim {} }
        Behavior on color { M3Color {} }
        Rectangle {
            anchors.fill: parent; radius: parent.radius
            color: Qt.alpha(al.app.fgSurface, press.pressed ? 0.12 : press.containsMouse ? 0.08 : 0)
            Behavior on color { M3Color {} }
        }
        MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; onClicked: parent.tapped() }
    }
    component View: Item {
        property string name
        anchors.fill: parent
        opacity: al.mode === name ? 1 : 0
        scale: al.mode === name ? 1 : 0.9
        visible: opacity > 0
        enabled: al.mode === name
        Behavior on opacity { M3Anim { token: M3Motion.defaultEffects } }
        Behavior on scale { M3Anim { token: M3Motion.defaultSpatial } }
    }

    View {
        name: "list"
        ListView {
            x: al.p.u; y: al.p.u; width: al.p.u * 10; height: al.p.u * 7.4
            clip: true; spacing: al.p.u * 0.2
            model: al.app.alarms.length
            delegate: Pill {
                id: row
                required property int index
                readonly property var a: al.app.alarms[index] || ({ h: 0, m: 0, on: false })
                // like Google Clock: an active card is tinted, its text coloured and heavier
                readonly property bool darkCard: al.app.panel.hslLightness < 0.5
                readonly property color ink: a.on ? (darkCard ? Qt.lighter(al.app.primary, 1.3) : Qt.darker(al.app.primary, 2.4)) : Qt.tint(al.app.panel, Qt.alpha(al.app.fgSurface, 0.82))
                readonly property string face: al.p.fam
                width: al.p.u * 10; height: al.p.u * 3.6
                radius: down ? al.p.u * 0.6 : al.p.u * 1.2
                color: a.on ? Qt.tint(al.app.panel, Qt.alpha(al.app.primary, 0.34)) : Qt.tint(al.app.panel, Qt.alpha(al.app.fgSurface, 0.05))
                onTapped: al.open(index)
                Label { x: al.p.u * 1.2; y: al.p.u * 0.6; width: al.p.u * 7.6; height: al.p.u * 0.9; text: row.a.name || al.repeats(row.a.days); color: row.ink; font { family: row.face; pixelSize: al.p.u * 0.75; weight: row.a.on ? Font.Medium : Font.Normal } }
                Label { x: al.p.u * 1.2; y: al.p.u * 1.6; width: al.p.u * 5.2; height: al.p.u * 1.5; text: al.time(row.a.h, row.a.m); color: row.ink; font { family: row.face; pixelSize: al.p.u * 1.8; weight: row.a.on ? Font.Medium : Font.Light } }
                // Material 3 switch: 52 x 32 track, thumb 16 off and 24 on
                Item {
                    id: sw
                    readonly property real k: al.p.u * 1.6 / 32
                    x: parent.width - width - al.p.u; y: al.p.u * 1.55
                    width: 52 * k; height: 32 * k
                    property real t: row.a.on ? 1 : 0
                    property real fill: row.a.on ? 1 : 0
                    Behavior on t { M3Anim {} }
                    Behavior on fill { M3Anim { token: M3Motion.fastEffects } }
                    readonly property color off: Qt.tint(al.app.panel, Qt.alpha(al.app.fgSurface, 0.55))
                    Rectangle { anchors.fill: parent; radius: height / 2; color: Qt.tint(al.app.panel, Qt.alpha(al.app.fgSurface, 0.12)); border { width: 2 * sw.k; color: sw.off } }
                    Rectangle { anchors.fill: parent; radius: height / 2; color: darkCard ? Qt.lighter(al.app.primary, 1.3) : al.app.primary; opacity: sw.fill }
                    Rectangle {
                        width: (flip.pressed ? 28 : 16 + 8 * sw.t) * sw.k; height: width; radius: width / 2
                        scale: thumb.value
                        M3Press { id: thumb; down: flip.pressed }
                        Behavior on width { enabled: flip.pressed; M3Anim {} }
                        x: (16 + 20 * sw.t) * sw.k - width / 2; anchors.verticalCenter: parent.verticalCenter
                        readonly property color on: !darkCard ? "#ffffff" : Qt.darker(al.app.primary, 3.2)
                        color: Qt.tint(sw.off, Qt.alpha(on, sw.fill))
                    }
                    MouseArea { id: flip; anchors.fill: parent; onClicked: al.toggle(row.index) }
                }
            }
        }
        Label { anchors.horizontalCenter: parent.horizontalCenter; y: al.p.u * 4.2; visible: !al.app.alarms.length; text: "No alarms" }
    }

    View {
        name: "dial"
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: al.p.u; spacing: al.p.u * 0.35
            Repeater {
                model: al.h24 ? 2 : 3
                Pill {
                    required property int index
                    readonly property bool sel: index < 2 && al.minutes === (index === 1)
                    width: al.p.u * 3; height: al.p.u * 1.6
                    color: sel ? al.app.primary : al.app.card
                    onTapped: if (index === 2) al.h = (al.h + 12) % 24; else al.minutes = index === 1
                    TextInput {
                        id: input
                        visible: parent.index < 2
                        anchors.fill: parent
                        horizontalAlignment: TextInput.AlignHCenter; verticalAlignment: TextInput.AlignVCenter
                        color: parent.sel ? al.app.fgPrimary : al.app.fgSurface
                        font { family: al.p.fam; pixelSize: al.p.u * 1.2 }
                        maximumLength: 2; inputMethodHints: Qt.ImhDigitsOnly
                        validator: IntValidator { bottom: 0; top: 59 }
                        Binding on text { when: !input.activeFocus; value: al.p.pad(input.parent.index ? al.m : al.h24 ? al.h : al.h % 12 || 12); restoreMode: Binding.RestoreNone }
                        onActiveFocusChanged: if (activeFocus) { al.minutes = parent.index === 1; selectAll() }
                        onTextEdited: {
                            const v = Number(text)
                            if (parent.index) al.m = v
                            else if (al.h24 && v < 24) al.h = v
                            else if (!al.h24 && v >= 1 && v <= 12) al.h = v % 12 + (al.h >= 12 ? 12 : 0)
                        }
                    }
                    Label { visible: parent.index === 2; anchors.fill: parent; horizontalAlignment: Text.AlignHCenter; text: al.h >= 12 ? "PM" : "AM" }
                }
            }
        }
        Timer { id: toMinutes; interval: 120; onTriggered: { al.minutes = true; if (al.idx < 0 && !al.fromSheet) al.m = 0 } }
        Rectangle {
            id: dial
            anchors.horizontalCenter: parent.horizontalCenter; y: al.p.u * 2.75; width: al.p.u * 5.9; height: width; radius: width / 2
            color: al.app.card
            readonly property bool inner: !al.minutes && al.h24 && (al.h === 0 || al.h > 12)
            function reach(isInner) { return al.p.u * (isInner ? 1.5 : 2.45) }
            Item {
                anchors.fill: parent
                rotation: al.minutes ? al.m * 6 : (al.h % 12) * 30
                Behavior on rotation { enabled: !drag.pressed; RotationAnimation { duration: 450; easing.type: Easing.OutBack; easing.overshoot: 2.4 * M3Motion.bounciness; direction: RotationAnimation.Shortest } }
                Rectangle { x: parent.width / 2 - 1; y: parent.height / 2 - height; width: 2; height: dial.reach(dial.inner); color: al.app.primary }
                Rectangle { x: parent.width / 2 - width / 2; y: parent.height / 2 - dial.reach(dial.inner) - height / 2; width: al.p.u; height: width; radius: width / 2; color: al.app.primary }
            }
            Repeater {
                model: al.h24 && !al.minutes ? 24 : 12
                Label {
                    required property int index
                    readonly property bool isInner: index >= 12
                    readonly property int v: al.minutes ? index * 5 : !al.h24 ? index || 12 : isInner ? (index === 12 ? 0 : index) : index || 12
                    readonly property bool on: al.minutes ? v === al.m : al.h24 ? v === al.h : v === (al.h % 12 || 12)
                    x: dial.width / 2 + dial.reach(isInner) * Math.sin(index * Math.PI / 6) - width / 2
                    y: dial.height / 2 - dial.reach(isInner) * Math.cos(index * Math.PI / 6) - height / 2
                    text: al.minutes || v === 0 ? al.p.pad(v) : v
                    color: on ? al.app.fgPrimary : al.app.fgSurface
                    font.pixelSize: al.p.u * (isInner ? 0.55 : 0.7)
                }
            }
            MouseArea {
                id: drag
                anchors.fill: parent
                preventStealing: true
                function set(e) {
                    const dx = e.x - width / 2, dy = height / 2 - e.y
                    const turn = (Math.atan2(dx, dy) / (2 * Math.PI) + 1) % 1
                    if (al.minutes) { al.m = Math.round(turn * 60) % 60; return }
                    const n = Math.round(turn * 12) % 12
                    if (!al.h24) al.h = n + (al.h >= 12 ? 12 : 0)
                    else if (Math.hypot(dx, dy) < al.p.u * 2) al.h = n ? n + 12 : 0
                    else al.h = n || 12
                }
                onPressed: e => { forceActiveFocus(); toMinutes.stop(); set(e) }
                onPositionChanged: e => set(e)
                // the hand swings back to 00 when minute selection starts
                onReleased: if (!al.minutes) toMinutes.restart()
            }
        }
    }

    View {
        name: "sheet"
        Label { x: al.p.u; y: al.p.u; width: al.p.u * 6.8; height: al.p.u * 1.7; text: al.time(al.h, al.m); font.pixelSize: al.p.u * 1.8 }
        Pill { x: al.p.u * 8.2; y: al.p.u; width: al.p.u * 2.8; height: al.p.u * 1.7; onTapped: { al.oldH = al.h; al.oldM = al.m; al.fromSheet = true; al.minutes = false; al.mode = "dial" } Label { anchors.fill: parent; horizontalAlignment: Text.AlignHCenter; text: "Edit" } }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: al.p.u * 3; spacing: al.p.u * 0.2
            Repeater {
                model: ["S", "M", "T", "W", "T", "F", "S"]
                Rectangle {
                    required property int index
                    required property string modelData
                    width: al.p.u * 1.25; height: width
                    radius: al.days[index] ? width / 2 : al.p.u * 0.3
                    color: al.days[index] ? al.app.primary : al.app.card
                    scale: chip.value
                    M3Press { id: chip; down: dayArea.pressed }
                    Behavior on radius { M3Anim {} }
                    Behavior on color { M3Color {} }
                    // centred on the capital letter itself, not the font's line box
                    TextMetrics { id: cap; font: day.font; text: "H" }
                    Label {
                        id: day
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: parent.height / 2 - (baselineOffset + cap.tightBoundingRect.y + cap.tightBoundingRect.height / 2)
                        fontSizeMode: Text.FixedSize
                        text: parent.modelData; color: al.days[parent.index] ? al.app.fgPrimary : al.app.fgSurface; font.pixelSize: al.p.u * 0.7
                    }
                    MouseArea { id: dayArea; anchors.fill: parent; onClicked: { const d = al.days.slice(); d[parent.index] = !d[parent.index]; al.days = d } }
                }
            }
        }
        Pill {
            x: al.p.u; y: al.p.u * 4.55; width: al.p.u * 10; height: al.p.u * 1.8
            onTapped: label.forceActiveFocus()
            TextInput {
                id: label
                anchors { fill: parent; leftMargin: al.p.u; rightMargin: al.p.u }
                verticalAlignment: TextInput.AlignVCenter; clip: true
                color: al.app.fgSurface
                font { family: al.p.fam; pixelSize: al.p.u * 0.9 }
                Binding on text { when: !label.activeFocus; value: al.name; restoreMode: Binding.RestoreNone }
                onTextEdited: al.name = text
                Label { visible: !label.text && !label.activeFocus; anchors.fill: parent; text: "Alarm name"; opacity: 0.6 }
            }
        }
        Pill {
            x: al.p.u; y: al.p.u * 6.55; width: al.p.u * 10; height: al.p.u * 1.8
            onTapped: pick.open()
            Label { x: al.p.u; width: al.p.u * 8; height: parent.height; elide: Text.ElideRight; text: al.sound ? decodeURIComponent(al.sound.split("/").pop()) : "Sound: default" }
            Label { x: al.p.u * 8.8; height: parent.height; visible: al.sound; text: "✕"; MouseArea { anchors.fill: parent; anchors.margins: -al.p.u * 0.4; onClicked: al.sound = "" } }
        }
        FileDialog { id: pick; nameFilters: ["Audio (*.wav *.ogg *.oga *.mp3 *.flac)"]; onAccepted: al.sound = selectedFile.toString() }
    }

    readonly property bool enterBusy: alarmSplit.enterBusy
    SplitBar {
        id: alarmSplit
        p: al.p
        fab: true
        split: al.mode !== "list"
        icons: [al.mode === "list" ? "list-add" : "dialog-ok-apply", al.mode === "sheet" && al.idx >= 0 ? "edit-delete" : "dialog-cancel"]
        onTapped: i => {
            if (i === 1) {
                if (al.mode === "sheet") al.remove()
                else if (!al.fromSheet) al.mode = "list"
                else { al.h = al.oldH; al.m = al.oldM; al.mode = "sheet" }
            }
            else if (al.mode === "list") al.open(-1)
            else if (al.mode === "dial") al.mode = "sheet"
            else al.save()
        }
    }
}
