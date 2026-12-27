.pragma library

// Meteocons (fill) file for each weather slot
var FILES = {
    "blizzard": "extreme-snow",
    "blowing_snow": "wind-snow",
    "clear_day": "clear-day",
    "clear_night": "clear-night",
    "cloudy": "cloudy",
    "cloudy_with_rain": "overcast-drizzle",
    "cloudy_with_snow": "overcast-snow",
    "cloudy_with_sunny": "overcast-day",
    "drizzle": "drizzle",
    "flurries": "partly-cloudy-day-snow",
    "haze_fog_dust_smoke": "fog",
    "heavy_rain": "extreme-rain",
    "heavy_snow": "extreme-snow",
    "hurricane": "hurricane",
    "icy": "snowflake",
    "isolated_scattered_thunderstorms_day": "thunderstorms-day",
    "isolated_scattered_thunderstorms_night": "thunderstorms-night",
    "isolated_thunderstorms": "thunderstorms",
    "mixed_rain_hail_sleet": "sleet",
    "mixed_rain_snow": "sleet",
    "mostly_clear_day": "mostly-clear-day",
    "mostly_clear_night": "mostly-clear-night",
    "mostly_cloudy_day": "overcast-day",
    "mostly_cloudy_night": "overcast-night",
    "partly_cloudy_day": "partly-cloudy-day",
    "partly_cloudy_night": "partly-cloudy-night",
    "rain_with_cloudy": "overcast-rain",
    "rain_with_snow": "sleet",
    "rain_with_sunny": "partly-cloudy-day-rain",
    "scattered_showers_day": "partly-cloudy-day-rain",
    "scattered_showers_night": "partly-cloudy-night-rain",
    "scattered_snow_showers_day": "partly-cloudy-day-snow",
    "scattered_snow_showers_night": "partly-cloudy-night-snow",
    "showers_rain": "rain",
    "showers_snow": "snow",
    "sleet_hail": "hail",
    "snow_with_cloudy": "overcast-snow",
    "snow_with_rain": "sleet",
    "snow_with_sunny": "partly-cloudy-day-snow",
    "strong_thunderstorms": "thunderstorms-extreme-rain",
    "sunny_with_cloudy": "mostly-clear-day",
    "sunny_with_rain": "mostly-clear-day-rain",
    "sunny_with_snow": "mostly-clear-day-snow",
    "thunderstorms": "thunderstorms-rain",
    "tropical_storm_hurricane": "cyclone",
    "umbrella": "umbrella",
    "very_cold": "thermometer-snow",
    "very_hot": "sun-hot",
    "windy": "wind"
}

function iconFile(name) {
    return "weather/" + (FILES[slot(name)] || "cloudy") + ".png"
}

// w: {code, isDay, cloud (%), wind (km/h), feels (°C), rain (mm), snow (cm), precip (mm), chance (%)}
// Open-Meteo has no tornado data, so the tornado icon is never chosen.
function iconName(w, dark) {
    var c = w.code, day = !!w.isDay
    var dn = function (d, n) { return day ? d : n }
    var dry = c <= 3
    var snowing = (c >= 71 && c <= 77) || c === 85 || c === 86
    var raining = (c >= 61 && c <= 65) || (c >= 80 && c <= 82)

    if (w.wind >= 118) return "hurricane"
    if (w.wind >= 89 && w.precip > 0) return "tropical_storm_hurricane"
    if (snowing && w.wind >= 56) return "blizzard"
    if (snowing && w.wind >= 39) return "blowing_snow"
    if (dry && w.wind >= 39) return "windy"
    if (dry && w.feels >= 40) return "very_hot"
    if (dry && w.feels <= -15) return "very_cold"
    if ((c === 2 || c === 3) && w.chance >= 70) return "umbrella"
    if (snowing && w.rain > 0) return c >= 85 ? "rain_with_snow" : "snow_with_rain"
    if (raining && w.snow > 0) return c >= 80 ? "rain_with_snow" : "mixed_rain_snow"

    switch (c) {
    case 0: return day ? (dark ? "sunny" : "clear_day") : "clear_night"
    case 1:
        if (w.cloud >= 35) return dn("sunny_with_cloudy", "mostly_clear_night")
        return dn(dark ? "mostly_sunny" : "mostly_clear_day", "mostly_clear_night")
    case 2:
        if (w.cloud >= 70) return dn("mostly_cloudy_day", "mostly_cloudy_night")
        return dn(dark ? "partly_cloudy" : "partly_cloudy_day", "partly_cloudy_night")
    case 3: return day && w.cloud < 95 ? "cloudy_with_sunny" : "cloudy"
    case 45: return "haze_fog_dust_smoke"
    case 48: case 56: case 57: return "icy"
    case 51: case 53: return "drizzle"
    case 55: return "cloudy_with_rain"
    case 61: return "rain_with_cloudy"
    case 63: return "showers_rain"
    case 65: case 82: return "heavy_rain"
    case 66: return "mixed_rain_hail_sleet"
    case 67: return "sleet_hail"
    case 71: return "flurries"
    case 73: return w.cloud >= 95 ? "showers_snow" : "snow_with_cloudy"
    case 75: case 86: return "heavy_snow"
    case 77: return "cloudy_with_snow"
    case 80:
        if (day && w.cloud < 40) return "sunny_with_rain"
        return dn("scattered_showers_day", "scattered_showers_night")
    case 81: return dn("rain_with_sunny", "showers_rain")
    case 85:
        if (day && w.cloud < 40) return "sunny_with_snow"
        if (day && w.cloud < 60) return "snow_with_sunny"
        return dn("scattered_snow_showers_day", "scattered_snow_showers_night")
    case 95:
        if (w.cloud < 75) return dn("isolated_scattered_thunderstorms_day", "isolated_scattered_thunderstorms_night")
        return w.precip < 1 ? "isolated_thunderstorms" : "thunderstorms"
    case 96: case 99: return "strong_thunderstorms"
    }
    return "cloudy"
}

// one custom-icon slot per kind of weather, whatever the light or dark theme calls it
var SAME = { sunny: "clear_day", mostly_sunny: "mostly_clear_day", partly_cloudy: "partly_cloudy_day" }
function slot(name) { return SAME[name] || name }

function clock(ms, offsetSeconds) {
    return new Date(ms + offsetSeconds * 1000).toISOString().slice(11, 16)
}

function condition(code, isDay) {
    var names = {
        1: "Mostly clear", 2: "Partly cloudy", 3: "Cloudy", 45: "Fog", 48: "Freezing fog",
        51: "Light drizzle", 53: "Drizzle", 55: "Heavy drizzle", 56: "Freezing drizzle",
        57: "Freezing drizzle", 61: "Light rain", 63: "Rain", 65: "Heavy rain",
        66: "Freezing rain", 67: "Freezing rain", 71: "Light snow", 73: "Snow",
        75: "Heavy snow", 77: "Snow grains", 80: "Light showers", 81: "Showers",
        82: "Heavy showers", 85: "Snow showers", 86: "Heavy snow showers",
        95: "Thunderstorm", 96: "Hail storm", 99: "Severe hail storm"
    }
    if (code === 0) return isDay ? "Clear day" : "Clear night"
    return names[code] || "Unknown"
}

function hourLabel(isoTime) {
    var h = parseInt(isoTime.slice(11, 13), 10)
    return (h % 12 || 12) + (h < 12 ? " AM" : " PM")
}

// Picks the geocoding hit matching the text after the comma, e.g. "London, Canada"
function pickPlace(results, query) {
    var q = query.split(",").slice(1).join(",").trim().toLowerCase()
    if (!results || !results.length) return null
    if (!q) return results[0]
    for (var i = 0; i < results.length; i++) {
        var r = results[i]
        var fields = [r.country, r.country_code, r.admin1, r.admin2]
        for (var j = 0; j < fields.length; j++)
            if (fields[j] && fields[j].toLowerCase() === q) return r
    }
    return null
}

function parseForecast(data) {
    var cur = data.current, hr = data.hourly
    function read(src, i) {
        var v = function (k) { return i === null ? src[k] : src[k][i] }
        return {
            time: v("time"), temp: v("temperature_2m"), code: v("weather_code"),
            isDay: v("is_day"), cloud: v("cloud_cover"), wind: v("wind_speed_10m"),
            feels: v("apparent_temperature"), rain: v("rain") + v("showers"),
            snow: v("snowfall"), precip: v("precipitation"),
            chance: i === null ? 0 : v("precipitation_probability")
        }
    }
    var now = read(cur, null), hours = [now]
    for (var i = 0; i < hr.time.length && hours.length < 24; i++)
        if (hr.time[i] > cur.time) hours.push(read(hr, i))
    var d = data.daily, days = []
    var off = data.utc_offset_seconds || 0
    function utc(iso) { return Date.parse(iso + ":00Z") - off * 1000 }
    var detail = {
        offset: off, at: utc(cur.time),
        humidity: cur.relative_humidity_2m, dew: cur.dew_point_2m, uv: cur.uv_index,
        visibility: cur.visibility, pressure: cur.pressure_msl, wind: cur.wind_speed_10m,
        gusts: cur.wind_gusts_10m, direction: cur.wind_direction_10m,
        rainToday: d.precipitation_sum[0], sunrise: utc(d.sunrise[0]), sunset: utc(d.sunset[0])
    }
    for (var n = 1; n < d.time.length; n++)
        days.push({
            date: d.time[n], high: d.temperature_2m_max[n], low: d.temperature_2m_min[n],
            code: d.weather_code[n], isDay: 1, cloud: d.cloud_cover_mean[n], wind: 0,
            feels: 20, rain: 0, snow: 0, precip: d.precipitation_sum[n], chance: 0
        })
    return {
        days: days, now: now, hours: hours, detail: detail,
        high: data.daily.temperature_2m_max[0], low: data.daily.temperature_2m_min[0]
    }
}

function dayName(isoDate) {
    var p = isoDate.split("-")
    return ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        [new Date(p[0], p[1] - 1, p[2]).getDay()]
}

function luminance(c) {
    function lin(v) { return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4) }
    return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b)
}

function readable(preferred, background) {
    var a = luminance(preferred), b = luminance(background)
    if ((Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05) >= 4.5) return preferred
    return b > 0.18 ? "#101010" : "#ffffff"
}
