# Ikari (イカリ)

A Garmin watch app that shows your stress score as a mood, and alerts you when stress stays high while you're not moving.

*Ikari* (怒り) is Japanese for "anger". Written in Monkey C for Connect IQ.

## Features

- **Live mood**: the current stress score as a mood, with a meter, a glow, and a glitch effect when you're Irritated or Enraged.
- **Alerts**: vibrates when Ikari is open and sends a notification when it's closed, with **Dismiss** and **Snooze 1h**.
- **Last 24 hours**: hourly chart, average, peak, threshold crossings, and time spent in each mood.
- **Settings**: background reminders, vibration, and the alert threshold (70, 76, 80, 85 or 90).
- **Languages**: English and Japanese.

| Mood | Stress score |
| --- | --- |
| Resting | 0–25 |
| Normal | 26–50 |
| Irritated | 51–75 |
| Enraged | 76–100 |

## When it alerts

A single high score isn't enough. All of these must be true:

1. **Sustained**: at least 3 readings in a row at or above the threshold (default 76), spanning 10 minutes or more. A gap of over 6 minutes between readings starts the count again.
2. **Heart rate agrees**: the 5-minute average is at least 15 bpm above your resting heart rate.
3. **You're not moving**: fewer than 150 steps in about the last 15 minutes, so exercise and recovery don't count.
4. **Not a repeat**: no snooze, no alert in the last 30 minutes, and stress has dropped to 65 or below since the last alert.

If the watch has no heart rate or step data, that check is skipped. While Ikari is closed, a background service checks every 5 minutes.

All of these limits are in [`source/config/Constants.mc`](source/config/Constants.mc).

## Controls

| Screen | Gesture | Action |
| --- | --- | --- |
| Main | Swipe up | Open the last 24 hours |
| Main, during an alert | Tap or back button | Dismiss the alert |
| Last 24 hours | Tap | Switch between the chart and time in each mood |
| Last 24 hours | Swipe up / down | Open Settings / go back |
| Settings | Tap a card | Flip the switch, or choose the threshold |
| Settings | Swipe up / down | Scroll; swipe down at the top to go back |

## Supported watches

Needs Connect IQ API 5.2.0 or later.

| Watch | Screen | Status |
| --- | --- | --- |
| Venu 3 | 454 × 454 | Supported; the layout is designed for it |
| Venu 3S | 390 × 390 | Builds, but the layout isn't adapted yet, so the bottom of the screen is cut off |

## Build and run

You need:

- The [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/), with `monkeyc`, `monkeydo` and `connectiq` on your `PATH`, and the Venu 3 device files from the SDK Manager.
- A Connect IQ developer key. The Makefile looks for `../developer_key`, outside the repo. Use `KEY=/path/to/key` for another location, and never commit the key.

```bash
make dev        # build, then run in the simulator
make build      # build only, to bin/Ikari.prg
make run        # run the last build in the simulator
make release    # optimized build for the watch, to bin/release/Ikari.prg
make clean      # delete the build output
```

Add `DEVICE=venu3s` to build for the Venu 3S.

To install it on a watch, run `make release`, connect the watch by USB, and copy `bin/release/Ikari.prg` to `GARMIN/APPS`.

### Testing without real stress data

These switches are in `Constants.mc`. Turn them all off again before a release build.

| Switch | What it does |
| --- | --- |
| `USE_MOCK_DATA` | Uses sample scores: tap the main screen for the next one. Turns the background check off. |
| `SHOW_DEBUG_SCREEN` | Swipe down on the main screen to see readings, background runs and alert state. |
| `TEST_BACKGROUND_NOTIFICATION` | The background service sends one test notification instead of checking stress. |

## Project structure

```text
source/
  ikariApp.mc     App entry point and notification actions
  background/     The 5-minute stress check that runs while Ikari is closed
  components/     Drawing: meter, glow, mood icon, text
  config/         Limits, test switches and colors
  delegates/      Taps, swipes and buttons
  domain/         Moods and stress readings
  service/        Sensors, alert rules, notifications, settings, history
  views/          Main, history, settings and debug screens
resources/        Strings, icons and bitmap fonts
resources-jpn/    Japanese strings
tools/            Python scripts that make the fonts and icons
```

### Fonts and icons

Both scripts need Pillow (`pip install pillow`).

```bash
# After replacing an icon in resources/drawables/icons/
python3 tools/icons.py

# Turn a TrueType font into a Connect IQ bitmap font
python3 tools/bmfont.py FONT.ttf SIZE resources/fonts/NAME
```

## Permissions and privacy

| Permission | Why |
| --- | --- |
| `SensorHistory` | Stress and heart rate history |
| `UserProfile` | Resting heart rate |
| `Background` | Checks stress while Ikari is closed |
| `Notifications` | Stress alerts |

Ikari has no network access: your data stays on the watch.

Ikari is not a medical device. Its scores and alerts are estimates, not medical advice.

## Credits

Fonts are under the SIL Open Font License; the license texts are in [`resources/fonts`](resources/fonts): Atkinson Hyperlegible Mono, Barlow Condensed, Inter and Noto Sans JP.
