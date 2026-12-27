import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "components"
import "m3"
import "weather.js" as Weather

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    toolTipMainText: placeName
    toolTipSubText: errorText

    readonly property var cfg: Plasmoid.configuration
    readonly property bool square: cfg.widgetSize === 1
    readonly property int style: cfg.widgetSize    // 0 pill, 1 square, 2 bar
    // the bundled face, under whatever name the system registers it; old rounded choices move to it
    function face(name) { return /^Google Sans (17pt|Flex Rounded)/.test(name) ? semibold.name : name }
    readonly property string textFont: face(cfg.textFont)
    readonly property string numberFont: face(cfg.numberFont)
    property var air: null
    readonly property var customIcons: {
        try { return JSON.parse(cfg.customIcons || "{}") } catch (e) { return {} }
    }
    FontLoader { source: Qt.resolvedUrl("../fonts/GoogleSansFlex_9pt-Black.ttf") }
    FontLoader { id: semibold; source: Qt.resolvedUrl("../fonts/GoogleSans_17pt-SemiBold.ttf") }
    Binding { target: M3Motion; property: "bounciness"; value: root.cfg.bounciness / 100 }
    readonly property string location: Plasmoid.configuration.location.trim()
    readonly property bool fahrenheit: Plasmoid.configuration.temperatureUnit === 1

    property var forecast: null
    property var place: null
    property string errorText: ""
    property int requestId: 0   // replies to older requests are ignored
    readonly property string placeName: place ? place.name : location

    function formatTemp(celsius) {
        if (celsius === undefined || celsius === null) return "--°"
        return Math.round(fahrenheit ? celsius * 9 / 5 + 32 : celsius) + "°"
    }

    function getJson(url, onDone, onRejected) {
        const id = ++requestId
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || id !== requestId) return
            if (xhr.status !== 200) {
                console.warn("M3 Expressive Weather:", xhr.status, xhr.responseText, url)
                if (xhr.status === 400 && onRejected) return onRejected()
                // status 0 means the request never got an answer
                fail(i18n("Couldn't update weather") + (xhr.status ? " (HTTP " + xhr.status + ")" : " (no connection)"))
                return
            }
            try {
                onDone(JSON.parse(xhr.responseText))
            } catch (e) {
                fail(i18n("Couldn't update weather") + " (" + e.message + ")")
                console.warn("M3 Expressive Weather:", e)
            }
        }
        xhr.open("GET", url)
        xhr.send()
    }

    function fail(message) {
        errorText = message
        retryTimer.restart()
    }

    function refresh() {
        retryTimer.stop()
        if (!location) {
            requestId++
            errorText = i18n("Set a location")
        } else if (!place) {
            findPlace()
        } else {
            fetchForecast()
        }
    }

    function findPlace() {
        const name = location.split(",")[0].trim()
        getJson("https://geocoding-api.open-meteo.com/v1/search?count=20&language=en&format=json&name="
                + encodeURIComponent(name), data => {
            const hit = Weather.pickPlace(data.results, location)
            if (!hit) {
                errorText = i18n("Location not found")
                return
            }
            place = hit
            fetchForecast()
        })
    }

    // air quality comes from a second service; the weather still shows if it fails
    function fetchAir() {
        const id = requestId
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || id !== requestId) return
            try {
                if (xhr.status === 200) air = JSON.parse(xhr.responseText).current
            } catch (e) {
                console.warn("M3 Expressive Weather:", e)
            }
        }
        xhr.open("GET", "https://air-quality-api.open-meteo.com/v1/air-quality?latitude=" + place.latitude
                 + "&longitude=" + place.longitude + "&current=us_aqi,european_aqi,alder_pollen,birch_pollen,"
                 + "grass_pollen,mugwort_pollen,olive_pollen,ragweed_pollen&timezone=auto")
        xhr.send()
    }

    function fetchForecast(basic) {
        const fields = "temperature_2m,apparent_temperature,weather_code,is_day,cloud_cover,"
                     + "wind_speed_10m,precipitation,rain,showers,snowfall"
        const extra = basic ? "" : ",relative_humidity_2m,dew_point_2m,uv_index,visibility,pressure_msl,wind_gusts_10m,wind_direction_10m"
        getJson("https://api.open-meteo.com/v1/forecast?latitude=" + place.latitude
                + "&longitude=" + place.longitude
                + "&current=" + fields + extra
                + "&hourly=" + fields + ",precipitation_probability"
                + "&daily=temperature_2m_max,temperature_2m_min,weather_code,cloud_cover_mean,precipitation_sum,sunrise,sunset"
                + "&timezone=auto&forecast_days=7", data => {
            forecast = Weather.parseForecast(data)
            errorText = ""
            fetchAir()
        }, basic ? null : () => fetchForecast(true))   // detail fields refused: fetch the plain forecast
    }

    onLocationChanged: {
        place = null
        forecast = null
        air = null
        errorText = ""
        Qt.callLater(refresh)
    }
    Component.onCompleted: Qt.callLater(refresh)

    Timer {
        interval: 15 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
    Timer {
        id: retryTimer
        interval: 60 * 1000
        onTriggered: root.refresh()
    }

    fullRepresentation: Item {
        id: view

        Layout.minimumWidth: [100, 140, 220][root.style]
        Layout.minimumHeight: [100, 130, 64][root.style]
        Layout.preferredWidth: [200, 448, 390][root.style]
        Layout.preferredHeight: [200, 359, 104][root.style]

        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.Window

        Colors {
            id: colors
            cfg: root.cfg
            wallpaper: Plasmoid.containment.wallpaperGraphicsObject
        }

        Loader {
            anchors.fill: parent
            sourceComponent: [pillView, squareView, barView][root.style]
        }
        Component {
            id: pillView
            PillWidget { weather: root; palette_: colors }
        }
        Component {
            id: barView
            BarWidget { weather: root; palette_: colors }
        }
        Component {
            id: squareView
            SquareWidget { weather: root; palette_: colors }
        }
    }
}
