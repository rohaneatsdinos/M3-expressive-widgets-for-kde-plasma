import QtQuick
import QtQuick.Effects
import "m3"
Item {
    id: l
    property string title
    property string artist
    property real position: 0   // ms
    property real duration: 0   // seconds, 0 when unknown
    property bool active: false
    property color color
    property string family
    property real rond: 0
    property var lines: []
    property string status: ""
    property int request: 0
    property var pending: null
    property var hits: []       // synced results for this song
    property string chosen: ""  // the LRC text on show
    property var cache: new Map()
    property int tries: 0
    readonly property string key: active && title ? title + "\n" + artist : ""
    readonly property int current: {
        if (!lines.length) return -1
        let i = -1
        while (i + 1 < lines.length && lines[i + 1].t <= position) i++
        return i
    }
    property bool browsing: false
    property real dragPos: 0
    signal seek(real ms)

    function _cancel() {
        request++
        delay.stop()
        limit.stop()
        retry.stop()
        if (pending) {
            const x = pending
            pending = null
            x.abort()
        }
    }
    onKeyChanged: {
        browsing = false
        resume.stop()
        _cancel()
        lines = []
        status = ""
        hits = []
        chosen = ""
        tries = 0
        if (!key) return
        if (cache.has(key)) show(cache.get(key))
        else delay.restart()
    }
    // the length often arrives after the title
    onDurationChanged: if (hits.length > 1) pick()
    Component.onDestruction: {
        resume.stop()
        _cancel()
    }

    Timer { id: resume; interval: 4000; onTriggered: l.browsing = false }

    // where the column sits when line i is in focus
    function lineTop(i) {
        const item = rows.itemAt(i)
        return item ? item.y + item.height / 2 - view.height * 0.45 : 0
    }
    // free scrolling, never pulled to a line: a wheel notch covers about three lines
    function scrollBy(e) {
        const dy = e.pixelDelta.y ? e.pixelDelta.y * 2.2 : e.angleDelta.y / 120 * size * 6
        if (!dy) return
        const from = browsing ? dragPos : scroll.value
        dragPos = Math.max(lineTop(0), Math.min(lineTop(lines.length - 1), from - dy))
        browsing = true
        resume.restart()
    }

    MouseArea {
        anchors.fill: parent; acceptedButtons: Qt.NoButton
        onWheel: e => {
            e.accepted = true // never turns the page from here
            if (l.lines.length) l.scrollBy(e)
        }
    }
    Timer { id: delay; interval: 600; onTriggered: l.load() }
    Timer { id: limit; interval: 10000; onTriggered: { l._cancel(); l.fail("Couldn't reach lrclib.net") } }
    Timer { id: retry; onTriggered: l.load() }

    // three more attempts, after 5, 15 and 45 seconds
    function fail(message) {
        status = message
        if (tries >= 3) return
        retry.interval = 5000 * Math.pow(3, tries++)
        retry.restart()
    }

    function show(found) {
        hits = found
        pick()
    }

    // the result whose length is closest to the song's, so live cuts and remixes lose
    function pick() {
        const off = h => Math.abs(h.duration - duration)
        const best = duration > 0 ? hits.reduce((a, h) => !a || off(h) < off(a) ? h : a, null) : hits[0]
        const raw = best?.synced ?? ""
        if (!raw || raw !== chosen) {
            chosen = raw
            lines = parseLrc(raw)
        }
        status = lines.length ? "" : "No synced lyrics"
    }

    function remember(songKey, found) {
        cache.set(songKey, found)
        if (cache.size > 20) cache.delete(cache.keys().next().value)
    }

    function parseLrc(raw) {
        if (typeof raw !== "string" || !raw.length) return []
        const rows = raw.split(/\r?\n/)
        let offsetMs = 0
        for (let r = 0; r < rows.length; r++) {
            const om = rows[r].match(/^\[offset:\s*([+-]?\d+)\s*\]$/i)
            if (om) offsetMs = parseInt(om[1], 10) || 0
        }
        const out = []
        for (let r = 0; r < rows.length; r++) {
            let rest = rows[r]
            const times = []
            while (true) {
                const m = rest.match(/^\[(\d+):(\d+(?:\.\d+)?)\]/)
                if (!m) break
                const t = (parseInt(m[1], 10) * 60 + parseFloat(m[2])) * 1000 - offsetMs
                if (Number.isFinite(t)) times.push(Math.max(0, t))
                rest = rest.slice(m[0].length)
            }
            if (!times.length) continue
            const text = rest.trim() || "♪"
            for (let k = 0; k < times.length; k++) out.push({ t: times[k], s: text })
        }
        out.sort((a, b) => a.t - b.t)
        return out
    }

    function load() {
        _cancel()
        const id = request
        if (!key) return
        status = "Finding lyrics…"
        const x = new XMLHttpRequest()
        pending = x
        limit.restart()
        x.open("GET", "https://lrclib.net/api/search?track_name=" + encodeURIComponent(title) + "&artist_name=" + encodeURIComponent(artist))
        x.onreadystatechange = () => {
            if (x.readyState !== 4 || id !== request) return
            limit.stop(); pending = null
            if (x.status !== 200) { fail("Couldn't reach lrclib.net"); return }
            let found
            try {
                found = JSON.parse(x.responseText)
                    .filter(r => r && typeof r.syncedLyrics === "string" && r.syncedLyrics.trim())
                    .map(r => ({ duration: Number(r.duration) || 0, synced: r.syncedLyrics }))
            } catch (err) {
                fail("Couldn't read the lyrics")
                return
            }
            if (found.length) remember(key, found) // an empty answer is asked again next time
            show(found)
        }
        x.send()
    }
    readonly property real size: Math.max(13, Math.min(26, width / 13, Math.max(height / 5.5, 13)))
    Text {
        anchors.centerIn: parent; width: Math.max(0, parent.width - 16); horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
        text: l.status; color: l.color; font.family: l.family; font.pixelSize: l.size; font.variableAxes: ({ "ROND": l.rond, "wght": 500, "opsz": l.size })
    }
    // off while new lines are laid out, so a new song starts in place
    property bool settled: false
    onLinesChanged: { settled = false; settle.restart() }
    Timer { id: settle; interval: 120; onTriggered: l.settled = true }
    Item {
        id: view
        readonly property int now: Math.max(0, l.current)
        readonly property int focusLine: l.lines.length ? Math.min(l.lines.length - 1, now) : -1
        readonly property Item focusItem: rows.count > 0 && focusLine >= 0 && focusLine < rows.count ? rows.itemAt(focusLine) : null
        anchors.fill: parent
        anchors.leftMargin: Math.min(18, l.width * 0.06); anchors.rightMargin: anchors.leftMargin
        anchors.topMargin: Math.min(14, l.height * 0.08); anchors.bottomMargin: anchors.topMargin
        clip: true
        layer.enabled: l.active && l.lines.length > 0 && width > 0 && height > 0
        layer.effect: MultiEffect { maskEnabled: true; maskSource: fade; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
        M3Spring {
            id: scroll
            target: l.browsing ? l.dragPos
                : view.focusItem ? view.focusItem.y + view.focusItem.height / 2 - view.height * 0.45 : 0
            // quick under the wheel, a little softer when following the song
            stiffness: l.browsing ? 900 : 320
            damping: 1; epsilon: 0.15
            immediate: !l.settled
        }
        Column {
            width: parent.width
            y: -scroll.value
            spacing: l.size * 0.45
            Repeater {
                id: rows
                model: l.lines
                delegate: Text {
                    required property var modelData
                    required property int index
                    readonly property bool main: index === view.now
                    width: view.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                    maximumLineCount: Math.max(1, Math.floor(view.height / (l.size * 1.4))); elide: Text.ElideRight
                    // the font builds letters from overlapping outlines, which QtRendering draws as edges
                    renderType: Text.NativeRendering
                    text: modelData.s; color: l.color; font.family: l.family; font.pixelSize: l.size
                    // one weight for every line, so nothing rewraps when the highlight moves
                    // the wght axis already makes the bundled font bold; Bold on top can thicken it twice
                    font.weight: l.family.indexOf("Google Sans Flex") === 0 ? Font.Normal : Font.Bold
                    font.variableAxes: ({ "ROND": l.rond, "wght": 700, "opsz": l.size })
                    opacity: main ? 1 : l.browsing ? 0.7 : 0.4
                    Behavior on opacity { NumberAnimation { duration: M3Motion.slowEffects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.slowEffects.curve } }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { l.browsing = false; l.seek(modelData.t) }
                    }
                }
            }
        }
    }
    Rectangle {
        id: fade
        width: Math.max(1, view.width); height: Math.max(1, view.height); visible: false; layer.enabled: view.layer.enabled
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.18; color: "white" }
            GradientStop { position: 0.82; color: "white" }
            GradientStop { position: 1; color: "transparent" }
        }
    }
}
