import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5
import "../weather.js" as Weather

// Same colour sources as the clock widget
Item {
    id: c
    property var cfg
    property var wallpaper
    visible: false

    Kirigami.ImageColors { id: wall; source: c.wallpaper || null }
    Timer { interval: 5000; repeat: true; running: c.mode === "wallpaper"; triggeredOnStart: true; onTriggered: if (wall.source) wall.update() }
    readonly property string mode: cfg.colorMode
    readonly property color seed: wall.source && wall.highlight.hslSaturation > 0.08 ? wall.highlight : Kirigami.Theme.highlightColor
    property var kde: []
    P5.DataSource {
        engine: "executable"
        interval: 3000
        connectedSources: c.mode === "kde-material-you" ? ["for g in View:BackgroundNormal Selection:BackgroundNormal View:ForegroundNormal; do kreadconfig6 --file kdeglobals --group Colors:${g%:*} --key ${g#*:}; done"] : []
        onNewData: (src, data) => {
            const list = data.stdout.trim().split("\n").map(l => {
                l = l.trim()
                if (/^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(l)) return l
                const v = l.split(",").map(Number)
                return v.length >= 3 && v.every(n => n >= 0 && n <= 255) ? Qt.rgba(v[0] / 255, v[1] / 255, v[2] / 255, 1) : null
            })
            c.kde = list.every(x => x !== null) ? list : []
        }
    }
    readonly property bool hasKde: mode === "kde-material-you" && kde.length === 3
    readonly property bool night: cfg.shade === "dark" || (cfg.shade === "auto" && Kirigami.Theme.backgroundColor.hslLightness < 0.5)
    function tone(s, d, l) { return Qt.hsla(Math.max(0, seed.hslHue), s, night ? d : l, 1) }

    readonly property color accent: mode === "custom" ? cfg.customAccent : mode === "wallpaper" ? tone(0.6, 0.76, 0.34) : hasKde ? kde[1] : Kirigami.Theme.highlightColor
    readonly property color base: mode === "custom" ? cfg.customFace : mode === "wallpaper" ? tone(0.3, 0.2, 0.92) : hasKde ? kde[0] : Kirigami.Theme.backgroundColor
    readonly property color wanted: mode === "custom" ? cfg.customText : mode === "wallpaper" ? tone(0.2, 0.92, 0.12) : hasKde ? kde[2] : Kirigami.Theme.textColor
    // a custom face colour is used exactly as picked; the others get the clock's tint
    readonly property color surface: mode === "custom" ? base : Qt.tint(base, Qt.alpha(accent, 0.28))
    // custom text is the person's choice; automatic text is kept readable
    readonly property color text: mode === "custom" ? wanted : Weather.readable(wanted, surface)
    readonly property color subText: Qt.alpha(text, 0.96)
    readonly property color container: Qt.tint(surface, Qt.alpha(text, 0.10))
    readonly property bool dark: text.hslLightness > 0.5
}
