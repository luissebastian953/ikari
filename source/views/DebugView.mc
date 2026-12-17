import Toybox.Application.Storage;
import Toybox.Background;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// Temporary developer screen for testing on the watch, where there is no console.
// Swipe down on the main screen to open it (while Constants.SHOW_DEBUG_SCREEN is true), back to close.
// Developer-only text, so it isn't localized.
class DebugView extends WatchUi.View {

    // 11 lines of about 30 px fit the round screen from here.
    private const FIRST_LINE_Y = 60;
    private const LINE_HEIGHT = 33;

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Theme.TEXT_PRIMARY, Theme.BACKGROUND);
        dc.clear();

        var reading = StressService.getLatest();

        var lines = [
            "Stress: " + (reading != null ? reading.score.toString() : "none"),
            "Reading age: " + (reading != null ? reading.getAgeSeconds().toString() + " s" : "-"),
            // The alert's body check: heart rate (5 min average) / resting, and steps in the last 15 min
            "HR " + number(HeartRateService.getRecent()) +
                " / rest " + number(HeartRateService.getResting()) +
                ", steps " + number(MovementService.getRecentSteps()),
            "Body check: " + yesNo(AlertService.bodyConfirms()),
            "BG registered: " + yesNo(Background.getTemporalEventRegisteredTime() != null),
            "BG last run: " + clock(Storage.getValue(BackgroundDiagnostics.LAST_RUN_KEY)),
            "BG last score: " + number(Storage.getValue(BackgroundDiagnostics.LAST_SCORE_KEY)),
            "BG last sample: " + clock(Storage.getValue(BackgroundDiagnostics.LAST_SAMPLE_KEY)),
            "Vibration: " + yesNo(SettingsService.isVibrationEnabled()),
            "Cooldown: " + yesNo(AlertService.isCooldownActive()),
            "Episode alerted: " + yesNo(AlertService.hasAlerted())
        ];

        for (var i = 0; i < lines.size(); i++) {
            Text.draw(dc, lines[i], {
                :y => FIRST_LINE_Y + i * LINE_HEIGHT,
                :font => Graphics.FONT_XTINY,
                :color => Theme.TEXT_PRIMARY
            });
        }
    }

    private function yesNo(value as Boolean) as String {
        return value ? "yes" : "no";
    }

    // A stored Unix time as HH:MM local time, or "never".
    private function clock(value as Storage.ValueType) as String {
        if (!(value instanceof Number)) {
            return "never";
        }

        var info = Gregorian.info(new Time.Moment(value), Time.FORMAT_SHORT);

        return (info.hour as Number).format("%02d") + ":" + (info.min as Number).format("%02d");
    }

    private function number(value as Storage.ValueType) as String {
        return value instanceof Number ? value.toString() : "-";
    }
}
