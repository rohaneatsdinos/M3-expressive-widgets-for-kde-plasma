.pragma library
// Every rect is [x, y, w, h] in real pixels, built to stay inside a W x H card.
//
// One grid for every size:
//   P    padding, the same on all four sides of a card
//   G    gap between blocks (cover, title, bar, button groups)
//   KG   gap between buttons of one group
//   bh   one button height per layout; prev and next are always the same width
var KG = 4
var SIDE = 56, PLAY = 96 // width ratio of skip to play keys
function keyGap(h) { return Math.round(clamp(h * 0.136, 4, 8)) }
var BH_MIN = 28
var BH_MAX = 56
var APART = 16 // least space between centred keys and a button at the side

function clamp(v, a, b) { return Math.max(a, Math.min(b, v)) }

// ---------------------------------------------------------------- metrics
function metrics(o) {
    var W = o.W, H = o.H, m = Math.min(W, H)
    var P = o.style === 0 ? 4 : Math.round(clamp(m * 0.1, 6, 18))
    // a rounded card needs enough padding for a button to sit inside its corner
    if (o.style !== 0 && o.radius > P) {
        var e = clamp((H - 2 * P) * 0.22, 14, 24)
        if (o.radius > e) P = Math.max(P, Math.ceil((o.radius - e) * 0.293 + 3))
    }
    P = Math.max(P, o.minP || 0)
    P = Math.min(P, Math.max(4, Math.floor((m - 28) / 2)))
    var G = Math.round(clamp(P * 0.7, 6, 10))
    var PY = o.dots ? Math.max(P, o.dots.space) : P // equal above and below
    return { W: W, H: H, P: P, PY: PY, G: G, iw: W - 2 * P, ih: H - 2 * PY }
}

// how far in from the side a button row of height h, centred on cy, must start
// so that its end button keeps a visible gap from the rounded corner
function edgeGap(o) { return clamp(Math.min(o.W, o.H) * 0.08, 8, 14) }

// a small square button on a corner of the cover, slid inwards until it clears the card's curve
function onCover(o, a, size, right) {
    for (var d = 0; d <= a[2] / 2 - size / 2; d++) {
        var q = [right ? a[0] + a[2] - size - d : a[0] + d, a[1] + d, size, size]
        if (o.style === 0 || inside(q, size / 2, o.W, o.H, o.radius, edgeGap(o))) return q
    }
    return null
}

function clear(o, cy, h) {
    var R = o.radius, e = h / 2
    if (o.style === 0 || !(R > 0)) return 0
    var gap = edgeGap(o)
    var c = R - e - gap, dy = Math.max(0, Math.abs(cy - o.H / 2) - (o.H / 2 - R))
    return Math.ceil(c > dy ? R - Math.sqrt(c * c - dy * dy) - e : R - e)
}

// ---------------------------------------------------------------- button row
// Keys in their configured order, followed by the lyrics button: [keys] [lyrics]
function unit(k, h) { return k === "play" ? Math.round(h * 1.7) : h }

function rowMin(o, ks, ex, h, G) {
    var w = ks.reduce((t, k) => t + unit(k, h), 0) + keyGap(h) * Math.max(0, ks.length - 1)
    return w + (ex.length ? h + (ks.length ? G : 0) : 0)
}

// choose what fits: shrink to 32, drop lyrics button, shrink, then drop the skips
function fitRow(o, w, h, extras, G) {
    var ks = o.keys.slice(), ex = extras.slice()
    function shrink(min) {
        for (var t = h; t >= min; t--) if (rowMin(o, ks, ex, t, G) <= w) return t
        return 0
    }
    var got = shrink(Math.min(h, 32))
    if (!got) got = shrink(Math.min(h, BH_MIN))
    if (!got && ex.length) { ex = []; got = shrink(Math.min(h, BH_MIN)) }
    if (!got && ks.length > 1) {
        ks = ks.indexOf("play") >= 0 ? ["play"] : [ks[0]]
        got = shrink(Math.min(h, BH_MIN))
    }
    if (!got) got = Math.max(20, Math.floor(Math.min(h, w)))
    return { ks: ks, ex: ex, h: got }
}

function transport(o, ks, w, h) {
    var n = ks.length, room = w - keyGap(h) * (n - 1)
    var hasPlay = ks.indexOf("play") >= 0
    if (!hasPlay) { var side = Math.min(room / n, h * 1.8); return ks.map(() => side) }
    if (n === 1) return [Math.min(w, h * 3)]
    // one unit keeps skip : play at 56 : 96 at every size
    var unit = Math.min(room / (PLAY + SIDE * (n - 1)), h * 1.4 / 44)
    return ks.map(k => unit * (k === "play" ? PLAY : SIDE))
}

// the pressed button grows and its neighbours give way; the group keeps its width
function squeeze(ks, ws, h, pressed) {
    var i = ks.indexOf(pressed)
    if (i < 0 || ks.length < 2) return ws
    var spare = ws.map((v, j) => Math.abs(j - i) === 1 ? Math.max(0, v - h * 0.7) : 0)
    var total = spare.reduce((a, b) => a + b, 0)
    var want = Math.min(ws[i] / 3, total)
    if (want <= 0) return ws
    return ws.map((v, j) => j === i ? v + want : v - want * spare[j] / total)
}

// the tallest height, close to h, at which centred keys leave room for a button at each side; else 0
function apartHeight(o, ks, w, h, G) {
    for (var t = h; t >= Math.max(BH_MIN, Math.floor(h * 0.8)); t--)
        if (rowMin(o, ks, [], t, G) <= w - 2 * (t + APART)) return t
    // no room to mirror it: still keep the gap, with the keys a little off centre
    for (t = h; t >= BH_MIN; t--)
        if (rowMin(o, ks, [], t, G) <= w - t - APART) return t
    return 0
}

// place a fitted row; align: -1 left, 0 centre, 1 right
// When centred, only the transport keys are centred and the lyrics button keeps to the right side.
function placeRow(R, o, f, x, y, w, G, align) {
    var ks = f.ks, ex = f.ex, h = f.h
    var right = ex.length ? ex[0] : null
    if (align === 0 && right && ks.length) { // slightly smaller keys are worth a clear separation
        var t = apartHeight(o, ks, w, h, G)
        if (t) { y += (h - t) / 2; h = t }
    }
    var used = right ? h + (ks.length ? G : 0) : 0
    var apart = align === 0 && right && ks.length
    // leave the same room on both sides when the keys still fit, so they sit dead centre
    var side = h + APART
    var room = apart && rowMin(o, ks, [], h, G) <= w - 2 * side ? w - 2 * side
        : apart && rowMin(o, ks, [], h, G) <= w - side ? w - side : w - used
    var ws = ks.length ? transport(o, ks, room, h) : []
    var gap = keyGap(h)
    var keysW = ks.length ? ws.reduce((a, b) => a + b, 0) + gap * (ks.length - 1) : 0
    var total = used + keysW
    var at = apart ? x + Math.max(0, Math.min((w - keysW) / 2, w - total, w - h - APART - keysW))
        : x + (align < 0 ? 0 : align > 0 ? w - total : (w - total) / 2)
    squeeze(ks, ws, h, o.pressed).forEach((v, i) => { R[ks[i]] = [at, y, v, h]; at += v + gap })
    if (ks.length) at += G - gap
    if (right) R[right] = [apart ? x + w - h : at, y, h, h]
    if (ks.length < o.keys.length) R.round = true // a lone key is a plain pill
}

function extrasFor(o) {
    return o.toggle ? ["toggle"] : []
}

// the title, with the lyrics button at its end when the row had no room for it
function titleLine(R, o, x, y, w, h, G, needToggle) {
    if (needToggle && !R.toggle) {
        var s = Math.round(clamp(h, 22, 30))
        if (w - s - G >= 56) { R.toggle = [x + w - s, y + (h - s) / 2, s, s]; w -= s + G }
    }
    if (w >= 56 && h >= 18) R.title = [x, y, w, h]
}

// ---------------------------------------------------------------- layouts
// cover + play, for sizes where anything more would be cramped
function mini(o) {
    var W = o.W, H = o.H, R = {}, play = o.keys.indexOf("play") >= 0
    var p = Math.round(clamp(Math.min(W, H) * 0.08, 4, 10)), iw = W - 2 * p
    var ih = H - p - Math.max(p, o.dots ? o.dots.space : 0) // the page dots keep their strip
    var mid = p + ih / 2
    var wide = W >= ih * 1.5, tall = ih >= W * 1.5
    R.pad = p
    R.round = true
    if (o.cover === false) {
        buttonsOnly(R, o, p, p, iw, ih)
        return R
    }
    // play alone; with play turned off, the skips take its place
    var keys = play ? ["play"] : o.keys.slice()
    var one = () => [keys.indexOf("next") >= 0 ? "next" : keys[0]] // when only one fits
    var n = keys.length
    if (n && (wide || tall)) {
        var long = wide ? iw : ih, short = wide ? ih : iw
        var want = n > 1 ? clamp(short * 0.6, 24, 40) : 24
        var a = Math.min(short, long - p - n * want - (n - 1) * KG)
        if (n > 1 && a < 32) { keys = one(); n = 1; a = Math.min(short, long - p - 24) }
        var b = Math.min(a, Math.floor((long - p - a - (n - 1) * KG) / n), BH_MAX)
        var run = n * b + (n - 1) * KG
        var start = p + (long - a - p - run) / 2
        R.art = wide ? [start, mid - a / 2, a, a] : [(W - a) / 2, start, a, a]
        keys.forEach((k, i) => {
            var at = start + a + p + i * (b + KG)
            R[k] = wide ? [at, mid - b / 2, b, b] : [(W - b) / 2, at, b, b]
        })
    } else {
        var s = Math.min(iw, ih), x = (W - s) / 2, y = mid - s / 2
        R.art = [x, y, s, s]
        if (n) {
            var c = clamp(s * 0.45, Math.min(24, s), BH_MAX)
            if (n > 1) {
                var half = Math.floor((s - KG) / 2)
                if (half < 20) { keys = one(); n = 1 } else c = Math.min(c, half)
            }
            // on a rounded card, pull the buttons in from the corners until they sit inside the curve
            var inset = size => o.style !== 0 && o.radius > size / 2 ? Math.max(0, Math.ceil((o.radius - size / 2) * 0.293 + 2 - p)) : 0
            var d = inset(c)
            if (n > 1) { // two pulled in from opposite sides must still not meet
                while (c >= 20 && 2 * (c + inset(c)) + KG > s) c--
                if (c < 20) { keys = one(); n = 1; c = clamp(s * 0.45, Math.min(24, s), BH_MAX) }
                d = inset(c)
            }
            // one button sits bottom right; two take both bottom corners
            keys.forEach((k, i) => R[k] = [n > 1 && i === 0 ? x + d : x + s - c - d, y + s - c - d, c, c])
        }
    }
    return R
}

// no cover: the enabled buttons in a row, or stacked where the widget is tall
function buttonsOnly(R, o, x, y, w, h) {
    if (!o.keys.length) return
    if (w >= h) {
        var f = fitRow(o, w, Math.round(Math.min(h, BH_MAX)), [], 6)
        placeRow(R, o, f, x, y + (h - f.h) / 2, w, 6, 0)
        return
    }
    var keys = o.keys, b = Math.floor(Math.min(w, BH_MAX, (h - KG * (keys.length - 1)) / keys.length))
    if (b < 20) { keys = keys.indexOf("play") >= 0 ? ["play"] : [keys[0]]; b = Math.floor(Math.min(w, h, BH_MAX)) }
    var top = y + (h - b * keys.length - KG * (keys.length - 1)) / 2
    keys.forEach((k, i) => R[k] = [x + (w - b) / 2, top + i * (b + KG), b, b])
}

// Shape style: no card, the cover is the widget and the buttons sit on its corners
function shape(o) {
    var W = o.W, H = o.H, R = {}, keys = o.keys
    if (Math.min(W, H) < 150) return mini(o)
    var side = o.lyrics && W > H * 1.45, under = o.lyrics && !side && H >= 220
    var s = side ? Math.min(H, W * 0.6) : under ? Math.min(W, H - Math.max(70, H * 0.24)) : Math.min(W, H)
    var x = side ? 0 : (W - s) / 2, y = under || side ? 0 : (H - s) / 2
    var m = s * 0.05 // one inset for every overlaid button
    R.art = [x + s * 0.04, y + s * 0.04, s * 0.92, s * 0.92]
    var bh = Math.round(clamp(s * 0.17, BH_MIN, 48)) // the skips are arches, as wide as they are tall
    var skips = keys.filter(k => k !== "play"), px = x + s - m
    // same give and take as the Pill and Box keys: the pressed one grows, its neighbour gives way
    var ws = squeeze(skips, skips.map(() => bh), bh, o.pressed)
    for (var i = skips.length - 1; i >= 0; i--) { px -= ws[i]; R[skips[i]] = [px, y + m, ws[i], bh]; px -= keyGap(bh) }
    R.pair = true
    var ps = keys.indexOf("play") >= 0 ? Math.round(clamp(s * 0.34, 44, 88)) : 0
    var ts = Math.round(clamp(s * 0.12, 24, 34))
    if (ps) R.play = [x + m, y + s - m - ps, ps, ps]
    if (o.toggle) R.toggle = [x + s - m - ts, y + s - m - (ps || ts) / 2 - ts / 2, ts, ts]
    if (side) R.lyrics = [s + 8, 8, W - s - 16, H - 16]
    else if (under) R.lyrics = [0, s + 8, W, H - s - 8]
    return R
}

// short and wide: cover | title and bar (or lyrics) | buttons
function strip(o, M) {
    var R = {}, P = M.P, G = M.G, y = M.PY, ih = M.ih, iw = M.iw
    var bh = Math.round(clamp(ih, BH_MIN, 48))
    var words = o.lyrics ? 116 : 80
    var widthAt = h => o.keys.reduce((t, k) => t + Math.round(h * (k === "play" ? PLAY : SIDE) / 44), 0) + keyGap(h) * Math.max(0, o.keys.length - 1)
    // slightly smaller buttons are a good trade for keeping the cover and the title
    for (var t = bh; t >= 34; t -= 2)
        if (ih + G + words + G + widthAt(t) + (o.toggle ? t + G : 0) <= iw) { bh = t; break }
    var keyW = widthAt(bh)
    var extra = o.toggle ? bh + G : 0
    if (o.lyrics && keyW + extra + words + G > iw) keyW = Math.max(bh, iw - extra - words - G)
    var cover = o.lyrics || o.cover === false ? 0 : ih
    if (cover && cover + G + words + G + keyW + extra > iw && !(cover + G + words + G + keyW <= iw)) cover = 0
    var room = iw - (cover ? cover + G : 0)
    var text = room - keyW - extra - G
    var hasWords = text >= words
    if (!o.lyrics && o.cover !== false && !hasWords) cover = ih + G + bh <= iw ? ih : 0
    var x = P
    if (cover) { R.art = [x, y, ih, ih]; x += ih + G }
    var right = P + iw
    if (!hasWords) {
        placeRow(R, o, fitRow(o, right - x, bh, o.toggle ? ["toggle"] : [], G), x, y + (ih - bh) / 2, right - x, G, 0)
        var h2 = (R.play || R.prev || R.next || [0, 0, 0, bh])[3]
        for (var k of ["prev", "play", "next", "toggle"]) if (R[k]) R[k][1] = y + (ih - h2) / 2
        return R
    }
    var ex = o.toggle ? ["toggle"] : []
    var bw = keyW + extra
    var f = fitRow(o, bw, bh, ex, G)
    placeRow(R, o, f, right - bw, y + (ih - f.h) / 2, bw, G, 1)
    var lead = right - bw
    for (var key of ["prev", "play", "next", "toggle"]) if (R[key]) lead = Math.min(lead, R[key][0])
    var tw = lead - G - x
    if (o.lyrics) { if (tw >= 116 && ih >= 40) R.lyrics = [x, y, tw, ih] }
    else if (o.progress && ih >= 48 && tw >= 100) {
        var th = Math.min(ih - 20 - 2, 48), top = y + (ih - th - 22) / 2
        R.title = [x, top, tw, th]
        R.prog = [x, top + th + 2, tw, 20]
    } else if (o.progress && tw >= 320) {
        var half = Math.round((tw - G) * 0.45)
        R.title = [x, y, half, ih]
        R.prog = [x + half + G, y + (ih - 20) / 2, tw - half - G, 20]
    } else R.title = [x, y, tw, ih]
    return R
}

// narrow and tall: everything in one centred column
function column(o, M) {
    var R = { column: true }, G = M.G, iw = M.iw, ih = M.ih, x = M.P
    var w = Math.min(iw, BH_MAX), cx = (o.W - w) / 2
    var cover = o.cover !== false
    var keys = o.keys.slice(), art = cover ? Math.min(iw, Math.floor(ih * 0.35)) : 0
    var tall = k => k === "play" ? w : Math.round(w * 0.85)
    var stack = () => keys.reduce((t, k) => t + tall(k), 0) + KG * Math.max(0, keys.length - 1)
    if (cover && art + G + stack() > ih) art = Math.min(iw, Math.max(24, ih - G - stack()))
    if (art + G + stack() > ih && keys.indexOf("play") >= 0) { keys = ["play"]; art = cover ? Math.min(iw, ih - G - w) : 0 }
    var left = ih - art - G - stack()
    var toggle = o.toggle && left >= w + G
    if (toggle) left -= w + G
    var title = iw >= 56 && left >= 34 + G + 60
    if (title) left -= 34 + G
    var bar = o.progress && left >= 40 + G
    var len = bar ? Math.min(left - G, Math.max(56, ih * 0.45)) : 0
    var slack = left - (bar ? len + G : 0)
    var y = M.PY + slack / 2
    if (art >= 24) { R.art = [(o.W - art) / 2, y, art, art]; y += art + G }
    if (title) { R.title = [x, y, iw, 34]; y += 34 + G }
    if (bar) { R.prog = [(o.W - 22) / 2, y, 22, len]; R.vprog = true; y += len + G }
    if (keys.length < o.keys.length) R.round = true
    var sq = squeeze(keys, keys.map(tall), w, o.pressed)
    keys.forEach((k, i) => { R[k] = [cx, y, w, sq[i]]; y += sq[i] + KG })
    if (toggle) R.toggle = [cx, y - KG + G, w, w]
    return R
}

// wide: cover on the left, a column of title, bar and buttons exactly as tall as the cover
function side(o, M) {
    var R = {}, P = M.P, G = M.G, ih = M.ih, iw = M.iw
    var art = o.cover !== false
    var a = art ? Math.floor(Math.min(ih, iw * 0.44)) : 0
    var split = o.lyrics && iw - a - G >= 540
    var x = art ? P + a + G : P, cw = P + iw - x
    if (split) {
        var lw = Math.round(cw * 0.48)
        cw -= lw + G
        R.lyrics = [x + cw + G, M.PY, lw, ih]
    }
    var bh = Math.round(clamp(Math.min(ih * 0.24, cw * 0.17), BH_MIN, BH_MAX))
    var edge = Math.max(P, clear(o, M.PY + ih - bh / 2, bh)) // the row's distance from the side
    if (!art && !split) { x = edge; cw = o.W - 2 * edge }
    else if (!split) cw = Math.min(cw, o.W - edge - x)
    var f = fitRow(o, cw, bh, extrasFor(o), G)
    // if the lyrics button cannot stand apart, narrow the cover column until it can
    if (art && !split && f.ex.length && f.ks.length) {
        var t = Math.min(f.h, 28)
        var more = rowMin(o, f.ks, [], t, G) + 2 * (t + APART) - cw
        if (more > 0 && a - more >= 96) { a -= more; x -= more; cw += more; f = { ks: f.ks, ex: f.ex, h: t } }
    }
    var ph = o.progress && ih >= f.h + 22 + G + 24 ? 22 : 0
    // the column lines up with the cover when the cover can hold it
    var need = f.h + (ph ? ph + G : 0) + G + 40
    var colH = split || !o.lyrics ? ih : Math.min(ih, Math.max(a, need))
    var words = o.lyrics && !split && ih >= f.h + 96 + 2 * G
    if (words) colH = ih
    var top = M.PY + (ih - colH) / 2
    var by = top + colH - f.h, py = by - (ph ? ph + G : 0)
    if (art && o.lyrics && !split && underCover(R, o, M, f, a, x, cw, by, py, ph)) return R
    if (art) R.art = [P, M.PY + (ih - a) / 2, a, a]
    placeRow(R, o, f, x, by, cw, G, 0)
    if (ph) R.prog = [x, py, cw, ph]
    var room = py - G - top
    var lost = o.toggle && !R.toggle
    if (o.lyrics && !split) {
        var th = words ? 40 : 0
        if (th) titleLine(R, o, x, top, cw, th, G, lost)
        var ly = top + (th ? th + G : 0)
        if (py - G - ly >= 40 && cw >= 116) R.lyrics = [x, ly, cw, py - G - ly]
        else { // no room beside the cover: the words take its place
            for (var k of ["art", "title", "prev", "play", "next", "toggle", "prog"]) delete R[k]
            placeRow(R, o, fitRow(o, o.W - 2 * edge, bh, extrasFor(o), G), edge, by, o.W - 2 * edge, G, 0)
            if (ph) R.prog = [edge, py, o.W - 2 * edge, ph]
            if (py - G - M.PY >= 40) R.lyrics = [P, M.PY, iw, py - G - M.PY]
        }
    } else {
        // the names sit directly on the bar
        var h = Math.min(room, art ? Math.round(clamp(cw * 0.3, 40, 84)) : 120)
        titleLine(R, o, x, py - G - h, cw, h, G, lost)
    }
    return R
}

// cover with title and artist under it on the left; lyrics, bar and buttons on the right.
// Returns false, leaving R untouched, when either column would be too small.
function underCover(R, o, M, f, colW, x, cw, by, py, ph) {
    var P = M.P, G = M.G, th = 42
    var ty = Math.min(by + (f.h - th) / 2, M.PY + M.ih - th) // level with the buttons
    var a = Math.floor(Math.min(colW, ty - G - M.PY))
    var lh = py - G - M.PY
    if (a < 72 || lh < 56 || cw < 116) return false
    // keep the text clear of the card's bottom corner
    var r = o.radius, low = o.H - ty - th
    var inset = r > low ? Math.max(0, Math.ceil(r - Math.sqrt(r * r - (r - low) * (r - low))) + 3 - P) : 0
    if (colW - 2 * inset < 72) return false
    R.under = true
    R.art = [P + (colW - a) / 2, M.PY, a, a]
    R.title = [P + inset, ty, colW - 2 * inset, th]
    R.lyrics = [x, M.PY, cw, lh]
    if (ph) R.prog = [x, py, cw, ph]
    placeRow(R, o, f, x, by, cw, G, 0)
    return true
}

// square and portrait: cover, title, bar, buttons
function stack(o, M) {
    var R = {}, P = M.P, G = M.G, ih = M.ih, iw = M.iw, y0 = M.PY
    var bh = Math.round(clamp(Math.min(ih * 0.19, iw * 0.19), BH_MIN, BH_MAX))
    var rx = Math.max(P, clear(o, y0 + ih - bh / 2, bh)), rw = o.W - 2 * rx
    var f = fitRow(o, rw, bh, extrasFor(o), G)
    var ph = o.progress && ih >= f.h + 22 + 2 * G + 36 ? 22 : 0
    var by = y0 + ih - f.h, py = by - (ph ? ph + G : 0)
    placeRow(R, o, f, rx, by, rw, G, 0)
    if (ph) R.prog = [rx, py, rw, ph]
    var room = py - G - y0 // everything above the bar
    if (room < 18) return R
    var lost = o.toggle && !R.toggle

    var th = Math.round(clamp(ih * 0.17, 36, 64))
    if (o.lyrics) {
        var hh = room >= 220 ? Math.round(clamp(room * 0.22, 44, 80)) : room >= 100 ? 40 : 0
        if (hh >= 44 && o.cover !== false) { R.art = [P, y0, hh, hh]; titleLine(R, o, P + hh + G, y0, iw - hh - G, hh, G, lost) }
        else titleLine(R, o, P, y0, iw, hh || Math.min(28, room), G, lost)
        var ly = y0 + (hh ? hh + G : 0)
        if (hh && py - G - ly >= 40) R.lyrics = [P, ly, iw, py - G - ly]
        else if (!hh && room >= 40) {
            delete R.title
            if (R.toggle && R.toggle[1] < by) delete R.toggle
            R.lyrics = [P, y0, iw, room]
        }
        return R
    }
    if (o.cover === false) {
        var tall = Math.min(room, 120)
        titleLine(R, o, P, py - G - tall, iw, tall, G, lost)
        return R
    }
    var a = Math.floor(Math.min(iw, room - th - G))
    if (a >= Math.max(64, Math.min(iw, room) * 0.55)) { // big cover, title under it
        var slack = room - a - G - th
        R.art = [(o.W - a) / 2, y0 + slack / 2, a, a]
        titleLine(R, o, P, y0 + slack + a + G, iw, th, G, lost)
    } else { // cover beside the title
        var s = Math.floor(Math.min(room, iw * 0.45))
        var h = Math.min(room, 96)
        if (s >= 40 && iw - s - G >= 56) {
            R.art = [P, y0 + (room - s) / 2, s, s]
            titleLine(R, o, P + s + G, y0 + (room - h) / 2, iw - s - G, h, G, lost)
        } else titleLine(R, o, P, y0 + (room - h) / 2, iw, h, G, lost)
    }
    return R
}

// ---------------------------------------------------------------- choosing
function arrange(o) {
    var W = o.W, H = o.H
    if (o.style === 0) return shape(o)
    if ((Math.min(W, H) < 100 && Math.max(W, H) < 180) || Math.min(W, H) < 56 || (W < 120 && H < 150)) return mini(o)
    var M = metrics(o)
    var done = R => { if (R.pad === undefined) R.pad = M.P; return R }
    if (W < 140 && H >= W * 1.4) return done(column(o, M))
    if (H < 130 && W >= H * 1.6) return done(strip(o, M))
    if (H < 96) return mini(o)
    if (W >= H * 1.55) return done(side(o, M))
    return done(stack(o, M))
}

// does q sit inside a rounded card? buttons and covers are round, panels barely so
function contained(o, k, q, pad) {
    if (o.style === 0) return true
    var e = k === "title" || k === "prog" ? 0
        : k === "lyrics" || (k === "art" && o.boxy) ? Math.min(q[3] / 2, Math.max(10, o.radius - (pad || metrics(o).P)))
        : Math.min(q[2], q[3]) / 2
    return inside(q, e, o.W, o.H, o.radius, 1)
}

// same layout with evenly more padding until nothing crosses the card's curve
function settle(o) {
    var R
    for (var p = 0; p <= 34; p += 2) {
        R = arrange(Object.assign({}, o, { minP: p }))
        var ok = Object.keys(R).every(k => !Array.isArray(R[k]) || contained(o, k, R[k], R.pad))
        if (ok || o.style === 0) break
    }
    return R
}

// lyrics and current-media as small icons, when the main layout had no slot for them
function accessories(R, o) {
    var a = R.art
    if (o.source && o.H >= 92 && (a || o.cover === false)) chip(R, o)
    var t = R.title // read after the chip, which may have moved it
    if (o.toggle && !R.toggle) {
        if (t && t[2] - 30 >= 56 && contained(o, "toggle", [t[0] + t[2] - 28, t[1] + (t[3] - 28) / 2, 28, 28])) {
            var s = Math.round(clamp(t[3], 22, 28))
            R.toggle = [t[0] + t[2] - s, t[1] + (t[3] - s) / 2, s, s]
            R.title = [t[0], t[1], t[2] - s - 6, t[3]]
        } else if (a && a[2] >= 52) {
            var c = onCover(o, a, Math.round(clamp(a[2] * 0.3, 22, 30)), true)
            if (c) R.toggle = c
        }
    }
}

// the current-media chip: a free top-right corner, else the title line, else the cover
function chip(R, o) {
    var M = metrics(o), h = 22, a = R.art, t = R.title
    function free(q) {
        if (o.style !== 0 && !inside(q, h / 2, o.W, o.H, o.radius, edgeGap(o))) return false
        for (var k in R) {
            var r = R[k]
            if (Array.isArray(r) && q[0] < r[0] + r[2] + 6 && r[0] < q[0] + q[2] + 6 && q[1] < r[1] + r[3] + 2 && r[1] < q[1] + q[3] + 2) return false
        }
        return true
    }
    if (o.style !== 0) for (var w of [96, 72, 22]) {
        var q = [o.W - Math.max(M.P, clear(o, M.PY + h / 2, h)) - w, M.PY, w, h]
        if (q[0] <= o.W * 0.5) continue
        var under = q[1] + h + 2
        var trim = t && under > t[1] && q[0] < t[0] + t[2] + 6 && t[0] < q[0] + w + 6
        if (trim && t[1] + t[3] - under < 40) continue
        if (trim) R.title = [t[0], under, t[2], t[1] + t[3] - under]
        if (free(q)) { R.chip = q; return }
        if (trim) R.title = t
    }
    if (t && !R.under && t[2] - h - 6 >= 90) {
        var c = [t[0] + t[2] - h, t[1] + (t[3] - h) / 2, h, h]
        if (t[3] >= h && (o.style === 0 || inside(c, h / 2, o.W, o.H, o.radius, edgeGap(o)))) { R.chip = c; R.title = [t[0], t[1], t[2] - h - 6, t[3]]; return }
    }
    var k = a && a[2] >= 72 ? onCover(o, a, h, false) : null
    if (k) R.chip = k
}

function lay(o) {
    if (!(o && o.W > 0 && o.H > 0)) return {}
    var R = solve(o)
    // the ring needs a cover to follow; without one, fall back to the bar
    if (o.ring && !R.art) return solve(Object.assign({}, o, { ring: false, progress: true }))
    return R
}

function solve(o) {
    var wantSource = o.source
    var base = Object.assign({}, o, { lyrics: false, source: false })
    // is there a size of lyrics panel, with a way to close it, at this size?
    var on = null
    if (o.toggle) {
        on = settle(Object.assign({}, base, { lyrics: true }))
        accessories(on, Object.assign({}, base, { lyrics: true }))
        if (!(on.lyrics && on.toggle && on.lyrics[2] >= 116 && on.lyrics[3] >= 40)) on = null
    }
    var R
    if (on && o.lyrics) {
        R = on
        if (wantSource && o.H >= 92) chip(R, o)
    } else {
        var cfg = Object.assign({}, base, { toggle: !!on, source: wantSource })
        R = settle(cfg)
        accessories(R, cfg)
        if (on && !R.toggle) delete R.chip
        if (!on) delete R.toggle
    }
    if (R.prog && !R.vprog && R.prog[2] < 80) delete R.prog // too short to aim at
    return R
}

// page dots: five, plus a small one on any side with more; three only on small widgets
function dots(W, r, n, H) {
    var tight = Math.min(W, H) < 180
    var d = tight ? { size: 4, small: 2, gap: 3, pad: 2 } : { size: 6, small: 3, gap: 4, pad: 3 }
    d.max = tight ? 3 : 5       // full dots
    d.edge = !tight             // plus a small one on any side with more
    var width = () => {
        var full = Math.min(n, d.max), extra = d.edge ? Math.min(2, Math.max(0, n - d.max)) : 0
        return full * d.size + extra * d.small + (full + extra - 1) * d.gap + 4 * d.pad
    }
    d.w = width()
    d.h = d.size + 2 * d.pad
    var room = Math.max(2, (W - d.w) / 2 - 2)
    d.bottom = room >= r ? 3 : Math.max(3, Math.ceil(r - Math.sqrt(Math.max(0, r * r - (r - room) * (r - room)))))
    d.space = d.bottom + d.h + 2
    return d
}

// is a rect with corner radius e inside the card's rounded outline, m px clear of it?
function inside(q, e, W, H, r, m) {
    var k = m + e, c = Math.max(0, r - k)
    return [q[0] + e, q[0] + q[2] - e].every(x => [q[1] + e, q[1] + q[3] - e].every(y => {
        if (x < k - 0.01 || x > W - k + 0.01 || y < k - 0.01 || y > H - k + 0.01) return false
        var dx = Math.max(k + c - x, 0, x - (W - k - c)), dy = Math.max(k + c - y, 0, y - (H - k - c))
        return dx * dx + dy * dy <= c * c + 0.01
    }))
}

