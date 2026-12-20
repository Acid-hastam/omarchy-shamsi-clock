"use strict";

const assert = require("assert");
const M = require("../Model.js");

const icuPersian = new Intl.DateTimeFormat("en-US-u-ca-persian", {
  year: "numeric",
  month: "numeric",
  day: "numeric",
  timeZone: "UTC",
});

// Round-trip every day from 1925-01-01 through 2050-12-31, and cross-check
// against ICU's Persian calendar for 2000-2040.
let checked = 0;
const cur = new Date(Date.UTC(1925, 0, 1));
const end = new Date(Date.UTC(2050, 11, 31));
while (cur <= end) {
  const gy = cur.getUTCFullYear();
  const gm = cur.getUTCMonth();
  const gd = cur.getUTCDate();

  const j = M.gregorianToJalali(gy, gm, gd);
  const back = M.jalaliToGregorian(j.year, j.month, j.day);
  assert.deepStrictEqual(back, { year: gy, month: gm, day: gd }, `Round-trip failed for ${gy}-${gm + 1}-${gd}`);

  if (gy >= 2000 && gy <= 2040) {
    const parts = icuPersian.formatToParts(cur);
    const iy = Number(parts.find((p) => p.type === "year").value);
    const im = Number(parts.find((p) => p.type === "month").value) - 1;
    const id = Number(parts.find((p) => p.type === "day").value);
    assert.deepStrictEqual(j, { year: iy, month: im, day: id }, `ICU mismatch on ${gy}-${gm + 1}-${gd}`);
  }

  checked++;
  cur.setUTCDate(cur.getUTCDate() + 1);
}

// Known leap years & year lengths
assert.strictEqual(M.isJalaliLeapYear(1403), true);
assert.strictEqual(M.jalaliDaysInYear(1403), 366);
assert.strictEqual(M.isJalaliLeapYear(1404), false);
assert.strictEqual(M.jalaliDaysInYear(1404), 365);
assert.strictEqual(M.isJalaliLeapYear(1405), false);
assert.strictEqual(M.isJalaliLeapYear(1408), true);

// Known anchor date: 2026-12-21 = Monday (Doshanbe), 30 Azar 1405
assert.deepStrictEqual(M.gregorianToJalali(2026, 11, 21), { year: 1405, month: 8, day: 30 });
assert.strictEqual(M.jalaliWeek(1405, 8, 30), 40);
assert.strictEqual(M.jalaliYearProgressPercent(1405, 8, 30), 75);

// Fixed 6x7 grids and secondary ranges
const jGrid = M.jalaliMonthGrid(1405, 8, 6, "2026-12-21");
assert.strictEqual(jGrid.length, 6);
assert.ok(jGrid.every((w) => w.days.length === 7));
assert.strictEqual(jGrid.flatMap((w) => w.days).filter((d) => d.today).length, 1);
assert.deepStrictEqual(M.secondaryMonthRange("jalali", 1405, 8), {
  startYear: 2026,
  startMonth: 10,
  endYear: 2026,
  endMonth: 11,
});
assert.deepStrictEqual(M.secondaryMonthRange("gregorian", 2026, 11), {
  startYear: 1405,
  startMonth: 8,
  endYear: 1405,
  endMonth: 9,
});

// Finglish bar formatter and adjacent literal merging
const sample = new Date(2026, 11, 21, 2, 10, 0);
assert.strictEqual(M.jalaliQtFormat(sample, "dddd d MMMM HH:mm"), "'Doshanbe' '30' 'Azar' HH:mm");
assert.strictEqual(M.jalaliQtFormat(sample, "d MMMM 'W'ww yyyy"), "'30' 'Azar' 'W40' '1405'");
assert.strictEqual(M.jalaliQtFormat(sample, "yyyy-MM-dd HH:mm"), "'1405'-'09'-'30' HH:mm");

// Weekday names
assert.strictEqual(M.shamsiWeekdayName(6), "Shanbe");
assert.strictEqual(M.shamsiWeekdayName(0), "Yekshanbe");
assert.strictEqual(M.shamsiWeekdayName(1), "Doshanbe");
assert.strictEqual(M.shamsiWeekdayName(5), "Jome");

console.log(`All Jalali tests passed (${checked} consecutive days checked).`);
