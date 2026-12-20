// Pure date and format math for the clock widget and its calendar panel.
// Everything here is locale- and Qt-free so it can be unit tested under node
// (test/shell.d/clock-test.sh); the QML owns month/weekday naming through
// Qt.locale() and Translations.

var MS_PER_DAY = 86400000

// Weekday indices match both JS Date.getDay() and QML's Locale.Sunday…
// Locale.Saturday, so a locale's firstDayOfWeek can be passed straight in.
var WEEKDAY_NAMES = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]

var SHAMSI_WEEKDAYS_LONG = ["Yekshanbe", "Doshanbe", "Seshanbe", "Chaharshanbe", "Panjshanbe", "Jome", "Shanbe"]
var SHAMSI_WEEKDAYS_SHORT = ["Yek", "Do", "Se", "Cha", "Pan", "Jom", "Sha"]
var SHAMSI_MONTHS_LONG = [
  "Farvardin", "Ordibehesht", "Khordad", "Tir", "Mordad", "Shahrivar",
  "Mehr", "Aban", "Azar", "Dey", "Bahman", "Esfand"
]
var SHAMSI_MONTHS_SHORT = [
  "Far", "Ord", "Kho", "Tir", "Mor", "Sha",
  "Meh", "Aba", "Azar", "Dey", "Bah", "Esf"
]

// Break years for the Borkowski algorithm used by jalaali-js / Iran's official
// Solar Hijri calendar (valid for Jalali years -61 through 3177).
var JALALI_BREAKS = [
  -61, 9, 38, 199, 426, 686, 756, 818, 1111, 1181, 1210, 1635,
  2060, 2097, 2192, 2262, 2324, 2394, 2456, 3178
]

function jalaliDiv(a, b) {
  var q = a / b
  return q < 0 ? Math.ceil(q) : Math.floor(q)
}

function jalaliMod(a, b) {
  return a - jalaliDiv(a, b) * b
}

// Converts a Gregorian calendar date to its Julian Day Number (at 00:00 UT).
function g2d(gy, gm1, gd) {
  var d = jalaliDiv((gy + jalaliDiv(gm1 - 8, 6) + 100100) * 1461, 4)
    + jalaliDiv(153 * jalaliMod(gm1 + 9, 12) + 2, 5)
    + gd - 34840408
  d = d - jalaliDiv(jalaliDiv(gy + 100100 + jalaliDiv(gm1 - 8, 6), 100) * 3, 4) + 752
  return d
}

// Converts a Julian Day Number back to a Gregorian calendar date (1-based month).
function d2g(jdn) {
  var j = 4 * jdn + 139361631
  j = j + jalaliDiv(jalaliDiv(4 * jdn + 183187720, 146097) * 3, 4) * 4 - 3908
  var i = jalaliDiv(jalaliMod(j, 1461), 4) * 5 + 308
  var gd = jalaliDiv(jalaliMod(i, 153), 5) + 1
  var gm = jalaliMod(jalaliDiv(i, 153), 12) + 1
  var gy = jalaliDiv(j, 1461) - 100100 + jalaliDiv(8 - gm, 6)
  return { gy: gy, gm: gm, gd: gd }
}

// Computes leap status and Gregorian equinox offset for a Jalali year.
function jalaliBreakInfo(jy) {
  var bl = JALALI_BREAKS.length
  var gy = jy + 621
  var leapJ = -14
  var jp = JALALI_BREAKS[0]
  var jm = 0
  var jump = 0
  var leap = 0
  var n = 0

  if (jy < jp || jy >= JALALI_BREAKS[bl - 1])
    throw new Error("Invalid Jalali year " + jy)

  for (var i = 1; i < bl; i++) {
    jm = JALALI_BREAKS[i]
    jump = jm - jp
    if (jy < jm) break
    leapJ = leapJ + jalaliDiv(jump, 33) * 8 + jalaliDiv(jalaliMod(jump, 33), 4)
    jp = jm
  }
  n = jy - jp

  leapJ = leapJ + jalaliDiv(n, 33) * 8 + jalaliDiv(jalaliMod(n, 33) + 3, 4)
  if (jalaliMod(jump, 33) === 4 && jump - n === 4)
    leapJ += 1

  var leapG = jalaliDiv(gy, 4) - jalaliDiv((jalaliDiv(gy, 100) + 1) * 3, 4) - 150
  var march = 20 + leapJ - leapG

  if (jump - n < 6)
    n = n - jump + jalaliDiv(jump + 4, 33) * 33
  leap = jalaliMod(jalaliMod(n + 1, 33) - 1, 4)
  if (leap === -1) leap = 4

  return { leap: leap, gy: gy, march: march }
}

function j2d(jy, jm1, jd) {
  var r = jalaliBreakInfo(jy)
  return g2d(r.gy, 3, r.march) + (jm1 - 1) * 31 - jalaliDiv(jm1, 7) * (jm1 - 7) + jd - 1
}

function d2j(jdn) {
  var gy = d2g(jdn).gy
  var jy = gy - 621
  var r = jalaliBreakInfo(jy)
  var jdn1f = g2d(gy, 3, r.march)
  var k = jdn - jdn1f
  var jm = 0
  var jd = 0

  if (k >= 0) {
    if (k <= 185) {
      jm = 1 + jalaliDiv(k, 31)
      jd = jalaliMod(k, 31) + 1
      return { jy: jy, jm: jm, jd: jd }
    }
    k -= 186
  } else {
    jy -= 1
    k += 179
    if (r.leap === 1) k += 1
  }
  jm = 7 + jalaliDiv(k, 30)
  jd = jalaliMod(k, 30) + 1
  return { jy: jy, jm: jm, jd: jd }
}

// Public 0-based-month wrappers matching JS Date conventions.
function gregorianToJalali(year, month, day) {
  var j = d2j(g2d(year, Number(month) + 1, day))
  return { year: j.jy, month: j.jm - 1, day: j.jd }
}

function jalaliToGregorian(year, month, day) {
  var g = d2g(j2d(year, Number(month) + 1, day))
  return { year: g.gy, month: g.gm - 1, day: g.gd }
}

function isJalaliLeapYear(year) {
  return jalaliBreakInfo(year).leap === 0
}

function jalaliMonthLength(year, month) {
  var m = Number(month)
  if (m <= 5) return 31
  if (m <= 10) return 30
  return isJalaliLeapYear(year) ? 30 : 29
}

function jalaliDayOfYear(year, month, day) {
  var m = Number(month)
  if (m <= 5) return m * 31 + Number(day)
  return 186 + (m - 6) * 30 + Number(day)
}

function jalaliDaysInYear(year) {
  return isJalaliLeapYear(year) ? 366 : 365
}

function jalaliYearProgress(year, month, day) {
  var total = jalaliDaysInYear(year)
  if (total <= 0) return 0
  return Math.max(0, Math.min(1, (jalaliDayOfYear(year, month, day) - 1) / total))
}

function jalaliYearProgressPercent(year, month, day) {
  return Math.round(jalaliYearProgress(year, month, day) * 100)
}

function jalaliDateKey(year, month, day) {
  return "j" + year + "-" + pad2(Number(month) + 1) + "-" + pad2(day)
}

// Iranian week number of the year (1..53): week 1 starts on 1 Farvardin and
// advances on every Saturday.
function jalaliWeek(year, month, day) {
  var first = jalaliToGregorian(year, 0, 1)
  var firstWeekday = new Date(Date.UTC(first.year, first.month, first.day)).getUTCDay()
  var firstOffset = (firstWeekday + 1) % 7
  return Math.floor((jalaliDayOfYear(year, month, day) - 1 + firstOffset) / 7) + 1
}

function stepJalaliMonth(year, month, delta) {
  var total = Number(year) * 12 + Number(month) + Number(delta)
  var nextYear = Math.floor(total / 12)
  var nextMonth = total - nextYear * 12
  return { year: nextYear, month: nextMonth }
}

function sanitizeCalendarSystem(value) {
  var text = String(value === undefined || value === null ? "" : value).replace(/^\s+|\s+$/g, "").toLowerCase()
  return text === "jalali" || text === "shamsi" || text === "persian" ? "jalali" : "gregorian"
}

function toggledCalendarSystem(value) {
  return sanitizeCalendarSystem(value) === "jalali" ? "gregorian" : "jalali"
}

function toggledJalaliWeekStart(index) {
  return normalizedWeekStart(index, 6) === 6 ? 1 : 6
}

function gregorianDaysInMonth(year, month) {
  return new Date(Date.UTC(year, Number(month) + 1, 0)).getUTCDate()
}

// Secondary calendar month span covered by the viewed primary month.
function secondaryMonthRange(system, viewYear, viewMonth) {
  if (sanitizeCalendarSystem(system) === "jalali") {
    var gStart = jalaliToGregorian(viewYear, viewMonth, 1)
    var gEnd = jalaliToGregorian(viewYear, viewMonth, jalaliMonthLength(viewYear, viewMonth))
    return {
      startYear: gStart.year,
      startMonth: gStart.month,
      endYear: gEnd.year,
      endMonth: gEnd.month
    }
  }
  var jStart = gregorianToJalali(viewYear, viewMonth, 1)
  var jEnd = gregorianToJalali(viewYear, viewMonth, gregorianDaysInMonth(viewYear, viewMonth))
  return {
    startYear: jStart.year,
    startMonth: jStart.month,
    endYear: jEnd.year,
    endMonth: jEnd.month
  }
}

// Converts a Qt date-time format string into one whose unquoted date tokens
// are replaced with quoted Finglish Shamsi literals, leaving time tokens
// (HH, mm, ss, h, AP) for Qt to format directly.
function jalaliQtFormat(date, format) {
  var j = gregorianToJalali(date.getFullYear(), date.getMonth(), date.getDate())
  var wd = date.getDay()
  var wk = pad2(jalaliWeek(j.year, j.month, j.day))
  var src = String(format === undefined || format === null ? "" : format)
  var parts = []
  var lastIndex = 0
  var re = /'[^']*'|dddd|ddd|dd|d|MMMM|MMM|MM|M|yyyy|yy|ww/g
  var match
  while ((match = re.exec(src)) !== null) {
    if (match.index > lastIndex)
      parts.push({ q: false, text: src.slice(lastIndex, match.index) })
    var tok = match[0]
    if (tok.charAt(0) === "'") {
      if (tok === "''") parts.push({ q: false, text: "''" })
      else parts.push({ q: true, text: tok.slice(1, -1) })
    } else if (tok === "dddd") parts.push({ q: true, text: SHAMSI_WEEKDAYS_LONG[wd] })
    else if (tok === "ddd") parts.push({ q: true, text: SHAMSI_WEEKDAYS_SHORT[wd] })
    else if (tok === "dd") parts.push({ q: true, text: pad2(j.day) })
    else if (tok === "d") parts.push({ q: true, text: String(j.day) })
    else if (tok === "MMMM") parts.push({ q: true, text: SHAMSI_MONTHS_LONG[j.month] })
    else if (tok === "MMM") parts.push({ q: true, text: SHAMSI_MONTHS_SHORT[j.month] })
    else if (tok === "MM") parts.push({ q: true, text: pad2(j.month + 1) })
    else if (tok === "M") parts.push({ q: true, text: String(j.month + 1) })
    else if (tok === "yyyy") parts.push({ q: true, text: String(j.year) })
    else if (tok === "yy") parts.push({ q: true, text: pad2(j.year % 100) })
    else if (tok === "ww") parts.push({ q: true, text: wk })
    lastIndex = re.lastIndex
  }
  if (lastIndex < src.length)
    parts.push({ q: false, text: src.slice(lastIndex) })

  // Merge adjacent quoted literals (e.g. 'W' + '40' -> 'W40') so Qt never
  // interprets the seam as an escaped literal apostrophe.
  var out = ""
  var buf = null
  for (var i = 0; i < parts.length; i++) {
    if (parts[i].q) {
      buf = (buf === null ? "" : buf) + parts[i].text
    } else {
      if (buf !== null) { out += "'" + buf + "'"; buf = null }
      out += parts[i].text
    }
  }
  if (buf !== null) out += "'" + buf + "'"
  return out
}

function shamsiWeekdayName(weekday) {
  var idx = ((Math.round(Number(weekday)) % 7) + 7) % 7
  return SHAMSI_WEEKDAYS_LONG[idx]
}

// ---- Bar label formats. Right-clicking the clock walks these in order and
//      writes the result back to shell.json, so the label the bar shows and
//      the format the config stores are always the same thing.
//
// The locale-shaped time presets are each followed by their 12-hour twin, so
// the walk from a 24-hour label to the same label in AM/PM is a single right
// click rather than a lap of the ring. The ISO preset is deliberately left
// without one: ISO 8601 writes time on a 24-hour clock, so an AM/PM variant
// would contradict the only thing that format is for.
var CLOCK_FORMATS = [
  "dddd d MMMM HH:mm",
  "dddd d MMMM h:mm AP",
  "dddd HH:mm",
  "dddd h:mm AP",
  "dddd HH:mm:ss",
  "dddd h:mm:ss AP",
  "HH:mm",
  "h:mm AP",
  "ddd d MMM HH:mm",
  "ddd d MMM h:mm AP",
  "d MMMM 'W'ww yyyy",
  "yyyy-MM-dd HH:mm"
]

// Vertical bars have room for a few stacked lines and nothing else, so the
// ring stays short. AM/PM costs a fourth line, which is why only the plain
// time carries it here.
var VERTICAL_CLOCK_FORMATS = [
  "HH\n—\nmm",
  "h\n—\nmm\nAP",
  "dd\nMMM\n'W'ww\n''yy",
  "HH\nmm"
]

// Whether a format prints seconds, so the widget can tick once a second only
// for the formats that show them. Quoted literals go first: the s in a 'Sat'
// is text rather than a token, and an opening quote with no closing one runs
// to the end of the format the way Qt reads it.
function clockNeedsSeconds(format) {
  var text = String(format === undefined || format === null ? "" : format)
  return /s/.test(text.replace(/'[^']*'?/g, ""))
}

function clockFormats(vertical) {
  return vertical ? VERTICAL_CLOCK_FORMATS.slice() : CLOCK_FORMATS.slice()
}

// The presets in a fixed order, plus the configured alternate and current
// format when they are something else. The order must not depend on which
// entry is current: cycling writes the result back to shell.json, and a ring
// that reshuffled itself around the current value would bounce between two
// entries instead of walking.
function clockFormatRing(configured, configuredAlt, presets) {
  var ring = []
  var candidates = (presets || []).concat([configuredAlt, configured])
  for (var i = 0; i < candidates.length; i++) {
    var format = String(candidates[i] === undefined || candidates[i] === null ? "" : candidates[i])
    if (format === "" || ring.indexOf(format) !== -1) continue
    ring.push(format)
  }
  return ring.length > 0 ? ring : ["HH:mm"]
}

// Next entry after `current`. An unknown current format (a hand-written one
// that is not in the ring) starts the walk at the top.
function nextClockFormat(ring, current) {
  if (!ring || ring.length === 0) return ""
  var index = ring.indexOf(String(current === undefined || current === null ? "" : current))
  return ring[(index + 1) % ring.length]
}

// Two-digit ISO week, substituted into a format's 'ww' token before Qt
// formats it -- Qt has no ISO week specifier of its own.
function isoWeekLiteral(year, month, day) {
  return pad2(isoWeek(year, month, day))
}

function pad2(value) {
  var n = Number(value)
  return (n < 10 ? "0" : "") + n
}

// Stable "yyyy-MM-dd" identity for a day, so a grid cell can be compared
// against today without dragging Date objects through bindings.
function dateKey(year, month, day) {
  return year + "-" + pad2(Number(month) + 1) + "-" + pad2(day)
}

function keyForDate(date) {
  return dateKey(date.getFullYear(), date.getMonth(), date.getDate())
}

function coerceWeekStart(value) {
  if (value === undefined || value === null) return null
  if (typeof value === "number")
    return isFinite(value) ? ((Math.round(value) % 7) + 7) % 7 : null

  var text = String(value).replace(/^\s+|\s+$/g, "").toLowerCase()
  if (text === "") return null

  for (var i = 0; i < WEEKDAY_NAMES.length; i++)
    if (WEEKDAY_NAMES[i] === text || WEEKDAY_NAMES[i].substr(0, 3) === text) return i

  var parsed = parseInt(text, 10)
  return isFinite(parsed) ? ((parsed % 7) + 7) % 7 : null
}

// Configured week start, falling back to the locale's own first day when
// the setting is missing or nonsense.
function normalizedWeekStart(value, fallback) {
  var configured = coerceWeekStart(value)
  if (configured !== null) return configured
  var fallbackStart = coerceWeekStart(fallback)
  return fallbackStart === null ? 1 : fallbackStart
}

function weekStartSettingName(index) {
  return WEEKDAY_NAMES[normalizedWeekStart(index, 1)]
}

// The toggle flips between the two conventions people actually switch
// between. A calendar configured to any other start (Saturday, say) is
// shown as-is and lands on Monday the first time it is toggled.
function toggledWeekStart(index) {
  return normalizedWeekStart(index, 1) === 1 ? 0 : 1
}

function weekdayOrder(weekStart) {
  var start = normalizedWeekStart(weekStart, 1)
  var out = []
  for (var i = 0; i < 7; i++) out.push((start + i) % 7)
  return out
}

// ISO-8601 week number: the week owning the Thursday of that date's
// Monday-based week. Mirrors the clock widget's 'ww' format token.
function isoWeek(year, month, day) {
  var date = new Date(Date.UTC(year, month, day))
  var weekday = date.getUTCDay() || 7
  date.setUTCDate(date.getUTCDate() + 4 - weekday)
  var yearStart = new Date(Date.UTC(date.getUTCFullYear(), 0, 1))
  return Math.ceil(((date.getTime() - yearStart.getTime()) / MS_PER_DAY + 1) / 7)
}

function dayOfYear(year, month, day) {
  return Math.round((Date.UTC(year, month, day) - Date.UTC(year, 0, 1)) / MS_PER_DAY) + 1
}

function daysInYear(year) {
  return dayOfYear(year, 11, 31)
}

// Share of the year already behind you: whole days completed over days in
// the year, so January 1 reads 0% and December 31 reads 100%.
function yearProgress(year, month, day) {
  var total = daysInYear(year)
  if (total <= 0) return 0
  return Math.max(0, Math.min(1, (dayOfYear(year, month, day) - 1) / total))
}

function yearProgressPercent(year, month, day) {
  return Math.round(yearProgress(year, month, day) * 100)
}

// Memento mori. The default span is a round number rather than anything from
// an actuarial table: the point of the bar is the reminder, not the
// arithmetic, and whoever wants a different number can say so.
var DEFAULT_LIFE_EXPECTANCY = 90

// A birth year rather than an age, so the bar keeps counting on its own
// instead of going stale the moment it is entered. 0 means "not set", which
// is also what a blank, malformed, future, or implausibly distant year means.
function parseBirthYear(value, currentYear) {
  var now = Math.round(Number(currentYear))
  if (!isFinite(now)) return 0
  var text = String(value === undefined || value === null ? "" : value).replace(/^\s+|\s+$/g, "")
  if (!/^\d{4}$/.test(text)) return 0
  var year = parseInt(text, 10)
  if (!isFinite(year) || year > now || year < now - 120) return 0
  return year
}

// Whole years, the way people say their age: born in 1979 makes you 47 for
// all of 2026, whichever side of your birthday today falls.
function ageFromBirthYear(birthYear, currentYear) {
  var born = parseBirthYear(birthYear, currentYear)
  if (born <= 0) return 0
  return Math.round(Number(currentYear)) - born
}

// 0 means "not set", which is also what a blank, negative, fractional, or
// absurd entry means — the life bar simply stays hidden.
function parseAge(value) {
  var text = String(value === undefined || value === null ? "" : value).replace(/^\s+|\s+$/g, "")
  if (!/^\d+$/.test(text)) return 0
  var years = parseInt(text, 10)
  if (!isFinite(years) || years <= 0 || years > 120) return 0
  return years
}

// Unset or nonsense falls back to the default rather than to zero, so the
// bar always has something to measure against.
function parseLifeExpectancy(value) {
  var text = String(value === undefined || value === null ? "" : value).replace(/^\s+|\s+$/g, "")
  if (!/^\d+$/.test(text)) return DEFAULT_LIFE_EXPECTANCY
  var years = parseInt(text, 10)
  if (!isFinite(years) || years <= 0 || years > 150) return DEFAULT_LIFE_EXPECTANCY
  return years
}

function lifeProgress(age, expectancy) {
  var years = parseAge(age)
  var span = parseLifeExpectancy(expectancy)
  if (years <= 0 || span <= 0) return 0
  return Math.max(0, Math.min(1, years / span))
}

function lifeProgressPercent(age, expectancy) {
  return Math.round(lifeProgress(age, expectancy) * 100)
}

// Always six rows of seven days. A fixed grid keeps the popup exactly the
// same height in every month, so stepping through the year never makes the
// panel jump under the pointer.
//
// Walked in UTC, where every day is 24 hours long. A local-midnight cursor has
// to be resolved by the engine in zones that start DST at 00:00 -- Chile every
// September, Cuba every March -- and V4 resolves the missing midnight backward
// onto the previous day while V8 resolves it forward, so the local walk repeats
// a date in the shell and not under the tests. A grid of civil dates never
// needed a wall clock in the first place.
function monthGrid(year, month, weekStart, todayKey) {
  var start = normalizedWeekStart(weekStart, 1)
  var leading = (new Date(Date.UTC(year, month, 1)).getUTCDay() - start + 7) % 7
  var cursor = new Date(Date.UTC(year, month, 1 - leading))
  var today = String(todayKey || "")
  var weeks = []

  for (var w = 0; w < 6; w++) {
    var days = []
    var thursday = null
    for (var d = 0; d < 7; d++) {
      var cellYear = cursor.getUTCFullYear()
      var cellMonth = cursor.getUTCMonth()
      var cellDay = cursor.getUTCDate()
      var weekday = cursor.getUTCDay()
      var key = dateKey(cellYear, cellMonth, cellDay)
      var jDate = gregorianToJalali(cellYear, cellMonth, cellDay)
      if (weekday === 4) thursday = { year: cellYear, month: cellMonth, day: cellDay }
      days.push({
        key: key,
        year: cellYear,
        month: cellMonth,
        day: cellDay,
        jKey: jalaliDateKey(jDate.year, jDate.month, jDate.day),
        jYear: jDate.year,
        jMonth: jDate.month,
        jDay: jDate.day,
        weekday: weekday,
        inMonth: cellMonth === month && cellYear === year,
        weekend: weekday === 0 || weekday === 6,
        today: key === today
      })
      cursor.setUTCDate(cursor.getUTCDate() + 1)
    }
    // Number every row by the ISO week owning its Thursday. That is the
    // definition itself for Monday-start weeks, and the only answer that
    // stays stable for the other starts, where a row straddles two ISO
    // weeks but shares all of Monday through Thursday with one of them.
    var anchor = thursday || days[0]
    weeks.push({
      week: isoWeek(anchor.year, anchor.month, anchor.day),
      days: days
    })
  }
  return weeks
}

// Always six rows of seven days for a Jalali (Shamsi) month.
// Walked in UTC via the Gregorian equivalent of 1st of the Jalali month, so
// DST transitions never repeat or skip a civil day.
function jalaliMonthGrid(jYear, jMonth, weekStart, todayKey) {
  var start = normalizedWeekStart(weekStart, 6)
  var firstGreg = jalaliToGregorian(jYear, jMonth, 1)
  var leading = (new Date(Date.UTC(firstGreg.year, firstGreg.month, firstGreg.day)).getUTCDay() - start + 7) % 7
  var cursor = new Date(Date.UTC(firstGreg.year, firstGreg.month, firstGreg.day - leading))
  var today = String(todayKey || "")
  var weeks = []

  for (var w = 0; w < 6; w++) {
    var days = []
    var inMonthAnchor = null
    for (var d = 0; d < 7; d++) {
      var cellYear = cursor.getUTCFullYear()
      var cellMonth = cursor.getUTCMonth()
      var cellDay = cursor.getUTCDate()
      var weekday = cursor.getUTCDay()
      var key = dateKey(cellYear, cellMonth, cellDay)
      var jDate = gregorianToJalali(cellYear, cellMonth, cellDay)
      var inMonth = jDate.month === jMonth && jDate.year === jYear
      var dayObj = {
        key: key,
        year: cellYear,
        month: cellMonth,
        day: cellDay,
        jKey: jalaliDateKey(jDate.year, jDate.month, jDate.day),
        jYear: jDate.year,
        jMonth: jDate.month,
        jDay: jDate.day,
        weekday: weekday,
        inMonth: inMonth,
        weekend: weekday === 5,
        today: key === today
      }
      if (inMonth && !inMonthAnchor) inMonthAnchor = dayObj
      days.push(dayObj)
      cursor.setUTCDate(cursor.getUTCDate() + 1)
    }
    var anchor = inMonthAnchor || days[0]
    weeks.push({
      week: jalaliWeek(anchor.jYear, anchor.jMonth, anchor.jDay),
      days: days
    })
  }
  return weeks
}

// Milliseconds from nowMs to the next whole step (1000 or 60000), always in
// (0, step]. Counted on the epoch clock: local wall time repeats an hour when
// daylight saving ends, and a whole local minute starts on a whole epoch one.
function msUntilNextTick(nowMs, step) {
  return step - nowMs % step
}

// UTC for the same reason as the grid: the month is read back off the date, so
// a first of the month that has no local midnight would step into the wrong one.
function stepMonth(year, month, delta) {
  var target = new Date(Date.UTC(year, Number(month) + Number(delta), 1))
  return { year: target.getUTCFullYear(), month: target.getUTCMonth() }
}

if (typeof module !== "undefined") {
  module.exports = {
    msUntilNextTick: msUntilNextTick,
    dateKey: dateKey,
    keyForDate: keyForDate,
    normalizedWeekStart: normalizedWeekStart,
    weekStartSettingName: weekStartSettingName,
    toggledWeekStart: toggledWeekStart,
    toggledJalaliWeekStart: toggledJalaliWeekStart,
    weekdayOrder: weekdayOrder,
    isoWeek: isoWeek,
    dayOfYear: dayOfYear,
    daysInYear: daysInYear,
    yearProgress: yearProgress,
    yearProgressPercent: yearProgressPercent,
    parseAge: parseAge,
    parseBirthYear: parseBirthYear,
    ageFromBirthYear: ageFromBirthYear,
    parseLifeExpectancy: parseLifeExpectancy,
    lifeProgress: lifeProgress,
    lifeProgressPercent: lifeProgressPercent,
    monthGrid: monthGrid,
    jalaliMonthGrid: jalaliMonthGrid,
    stepMonth: stepMonth,
    stepJalaliMonth: stepJalaliMonth,
    gregorianToJalali: gregorianToJalali,
    jalaliToGregorian: jalaliToGregorian,
    isJalaliLeapYear: isJalaliLeapYear,
    jalaliMonthLength: jalaliMonthLength,
    jalaliDayOfYear: jalaliDayOfYear,
    jalaliDaysInYear: jalaliDaysInYear,
    jalaliYearProgress: jalaliYearProgress,
    jalaliYearProgressPercent: jalaliYearProgressPercent,
    jalaliDateKey: jalaliDateKey,
    jalaliWeek: jalaliWeek,
    sanitizeCalendarSystem: sanitizeCalendarSystem,
    toggledCalendarSystem: toggledCalendarSystem,
    gregorianDaysInMonth: gregorianDaysInMonth,
    secondaryMonthRange: secondaryMonthRange,
    jalaliQtFormat: jalaliQtFormat,
    shamsiWeekdayName: shamsiWeekdayName,
    clockFormats: clockFormats,
    clockNeedsSeconds: clockNeedsSeconds,
    clockFormatRing: clockFormatRing,
    nextClockFormat: nextClockFormat,
    isoWeekLiteral: isoWeekLiteral
  }
}
