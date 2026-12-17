import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

// Decides whether stress has been high long enough to alert: REQUIRED_HIGH_READINGS elevated
// readings in a row, spanning at least SUSTAINED_DURATION_SECONDS.
// The app and the background service share it. The background process is short-lived, so the
// count is kept in storage between runs.
(:background)
module StressDetectionService {

    // Stored as [consecutive elevated readings, first elevated sample time, last processed sample time].
    const STATE_KEY = "stress_detection_state";

    // Processes one reading. Returns true when stress is sustained.
    function evaluate(
        reading as StressReading
    ) as Boolean {

        var score = reading.score;
        var timestamp = reading.timestamp.value();

        // Validate measurement
        if (score < 0 || score > 100) {
            return false;
        }

        if (reading.isStale() ||
            timestamp > Time.now().value()) {
            return false;
        }

        var count = 0;
        var firstHigh = 0;
        var lastSample = 0;

        // Restore previous state
        var stored = Storage.getValue(STATE_KEY);

        if (stored instanceof Array &&
            stored.size() == 3) {

            count = stored[0] as Number;
            firstHigh = stored[1] as Number;
            lastSample = stored[2] as Number;
        }

        // Ignore duplicate or older readings: the app and the background service see the same samples.
        if (timestamp <= lastSample) {
            return false;
        }

        // Reset interrupted measurement sequences
        if (lastSample > 0 &&
            timestamp - lastSample >
            Constants.MAX_SAMPLE_GAP_SECONDS) {

            count = 0;
            firstHigh = 0;
        }

        // Handle recovery
        if (score <= Constants.RECOVERY_THRESHOLD) {
            AlertService.resetEpisode();
        }

        // Handle elevated measurements
        if (score >= SettingsService.getThreshold()) {

            if (count == 0) {
                firstHigh = timestamp;
            }

            count++;

        } else {

            count = 0;
            firstHigh = 0;
        }

        // Persist the updated detection state
        Storage.setValue(STATE_KEY, [
            count,
            firstHigh,
            timestamp
        ]);

        System.println(
            "[IKARI] Score: " + score.toString()
        );

        System.println(
            "[IKARI] Consecutive: " + count.toString()
        );

        System.println(
            "[IKARI] Duration: " +
            (count > 0
                ? (timestamp - firstHigh).toString()
                : "0") +
            " seconds"
        );

        if (count < Constants.REQUIRED_HIGH_READINGS) {
            return false;
        }

        var duration = timestamp - firstHigh;

        return duration >=
            Constants.SUSTAINED_DURATION_SECONDS;
    }

    function reset() as Void {
        Storage.deleteValue(STATE_KEY);
    }
}
