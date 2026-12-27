.pragma library
// Moon rise, set and phase (low-precision formulas, good to a few minutes)
var rad = Math.PI / 180

function altitude(ms, lat, lng) {
    var d = ms / 86400000 - 0.5 + 2440588 - 2451545
    var M = rad * (134.963 + 13.064993 * d), F = rad * (93.272 + 13.229350 * d)
    var l = rad * (218.316 + 13.176396 * d) + rad * 6.289 * Math.sin(M), b = rad * 5.128 * Math.sin(F)
    var e = rad * 23.4397
    var ra = Math.atan2(Math.sin(l) * Math.cos(e) - Math.tan(b) * Math.sin(e), Math.cos(l))
    var dec = Math.asin(Math.sin(b) * Math.cos(e) + Math.cos(b) * Math.sin(e) * Math.sin(l))
    var H = rad * (280.16 + 360.9856235 * d) + rad * lng - ra
    var h = Math.asin(Math.sin(rad * lat) * Math.sin(dec) + Math.cos(rad * lat) * Math.cos(dec) * Math.cos(H))
    var r = Math.max(0, h)
    return h + 0.0002967 / Math.tan(r + 0.00312536 / (r + 0.08901179)) - 0.133 * rad
}

// the rise/set pair around "now": the current one if the moon is up, else the next
function pass(now, lat, lng) {
    var step = 600000, rise = 0, prev = altitude(now - 86400000, lat, lng)
    for (var t = now - 86400000 + step; t <= now + 172800000; t += step) {
        var h = altitude(t, lat, lng), cross = t - step + step * prev / (prev - h)
        if (prev < 0 && h >= 0) rise = cross
        else if (prev >= 0 && h < 0 && rise && cross > now) return { rise: rise, set: cross }
        prev = h
    }
    return null
}

function phase(ms) {
    var p = ((ms - 947182440000) / 86400000 / 29.530588853) % 1
    return p < 0 ? p + 1 : p
}
function phaseName(p) {
    return ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous", "Full moon",
            "Waning gibbous", "Last quarter", "Waning crescent"][Math.floor(p * 8 + 0.5) % 8]
}
