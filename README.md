# Shamsi Clock

A clean, dual **Iranian Shamsi (Solar Hijri) + Gregorian** clock widget and calendar popup for the [Omarchy](https://omarchy.org/) shell, styled with Omarchy's own quiet typography and **Finglish (Latin)** labels.

![Shamsi Clock Preview](preview.png)

## Features

- **Dual Top-Bar Clock:** Shows the weekday and date in Finglish Shamsi (`Doshanbe 30 Azar 02:10`) when in Shamsi mode, or standard Gregorian (`Monday 21 December 02:10`) when switched to Gregorian. Right-click cycles formats and persists your choice.
- **Instant Calendar Switching:** Clean segmented **`Gregorian | Shamsi`** switch inside the popup (also bound to `C` / `S`, or click the secondary date under the hero). Your choice is saved in `shell.json`.
- **Dual Corner Dates:** Every day cell displays both the primary date and the quiet equivalent date in the opposite calendar, highlighting the 1st of the secondary month. Toggle corner dates with `D`.
- **Iranian Calendar Conventions:** Saturday-first weeks by default, Friday weekend tinting, Iranian week-of-year numbers (`1–53`), and accurate leap-year progress rail (`365` / `366` days).
- **Accurate Conversion Engine:** Pure JavaScript Borkowski Solar Hijri conversion (no `Intl` or external dependencies), cross-checked against ICU for 46,021+ consecutive days (`1925–2050`) with zero mismatches.
- **Preserves Built-in Omarchy UX:** Theme-aware colors and corners, Memento Mori life progress rail (double-tap the year bar), scroll-wheel and keyboard navigation, independent week-start persistence per calendar, and `PlainText` rendering on all text elements.
- **Pure Finglish Labels:** All month and weekday names use Latin/Finglish (`Shanbe`, `Yekshanbe`, `Doshanbe`, `Seshanbe`, `Chaharshanbe`, `Panjshanbe`, `Jome`; `Farvardin` through `Esfand`), matching monospace bar fonts with crisp alignment and letter spacing.

## Screenshots

| Shamsi Mode | Gregorian Mode |
| --- | --- |
| ![Shamsi Calendar](screenshots/shamsi.png) | ![Gregorian Calendar](screenshots/gregorian.png) |

**Top Bar:**

![Top Bar Clock](screenshots/bar.png)

## Installation

Install directly from GitHub with the Omarchy CLI:

```bash
omarchy plugin add https://github.com/Acid-hastam/omarchy-shamsi-clock --enable
```

If you want it to replace the built-in `omarchy.clock` widget in the center of your bar:

```bash
omarchy plugin disable omarchy.clock
omarchy bar move io.github.acid-hastam.shamsi-clock --section center
```

> **Note:** Installing this plugin does not automatically overwrite your existing `omarchy.clock` configuration or remove built-in widgets.

## Removal

```bash
omarchy plugin remove io.github.acid-hastam.shamsi-clock
```

If you previously disabled the built-in clock, re-enable it with:

```bash
omarchy plugin enable omarchy.clock
```

## Keyboard Shortcuts & Controls

| Action | Input |
| --- | --- |
| Toggle Gregorian / Shamsi | Click switch pill, click secondary hero date, or press `C` / `S` |
| Toggle corner dual dates | Press `D` |
| Previous / next month | `←` / `→`, `[` / `]`, chevrons, or scroll wheel |
| Previous / next year | `↑` / `↓` or `{` / `}` |
| Back to today | `T`, `Enter`, or click the hero date |
| Toggle week start day | Click `W` header or press `W` |
| Cycle bar label format | Right-click the clock widget on the bar |
| Open timezone menu | Middle-click the clock widget on the bar |
| Edit Memento Mori rail | Double-tap the year progress bar |

## Configuration

Settings are persisted inline in `~/.config/omarchy/shell.json` under the `io.github.acid-hastam.shamsi-clock` bar entry:

```json
{
  "id": "io.github.acid-hastam.shamsi-clock",
  "format": "dddd d MMMM HH:mm",
  "formatAlt": "d MMMM 'W'ww yyyy",
  "verticalFormat": "HH\n—\nmm",
  "calendarSystem": "jalali",
  "showSecondaryDates": true,
  "jalaliWeekStartDay": "saturday",
  "weekStartDay": "monday"
}
```

### IPC

```bash
omarchy-shell io.github.acid-hastam.shamsi-clock toggle
omarchy-shell io.github.acid-hastam.shamsi-clock toggleCalendarSystem
omarchy-shell io.github.acid-hastam.shamsi-clock setCalendarSystem jalali
omarchy-shell io.github.acid-hastam.shamsi-clock setCalendarSystem gregorian
omarchy-shell io.github.acid-hastam.shamsi-clock toggleSecondaryDates
omarchy-shell io.github.acid-hastam.shamsi-clock cycleFormat
```

## External Dependencies

None. Pure QML + JavaScript running inside Omarchy's built-in Quickshell host (`omarchy-shell`), with no network calls, no background daemons, and no extra packages required.

## Running Tests

```bash
node test/jalali-test.js
```

## Credits

- Based on Omarchy's built-in `omarchy.clock` plugin architecture and UI tokens.
- Solar Hijri conversion algorithm follows Kazimierz M. Borkowski's method (as popularized by `jalaali-js`).

## License

[MIT](LICENSE)
