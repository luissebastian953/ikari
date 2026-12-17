import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

// Shared by the app and the background service: both read and write the same stored episode and cooldown.
(:background)
module AlertService {

    const LAST_DISMISSED_KEY = "last_alert_dismissed";
    const EPISODE_KEY = "stress_episode_alerted";
    const SNOOZE_UNTIL_KEY = "snooze_until";

    function isCooldownActive() as Boolean {

        var lastDismissed =
            Storage.getValue(LAST_DISMISSED_KEY);

        if (!(lastDismissed instanceof Number)) {
            return false;
        }

        var now = Time.now().value();
        var elapsed = now - lastDismissed;

        return elapsed >= 0 &&
            elapsed < Constants.ALERT_COOLDOWN_SECONDS;
    }

    function hasAlerted() as Boolean {

        var value = Storage.getValue(EPISODE_KEY);

        return value == true;
    }

    // Validity, freshness and the episode reset on recovery are in StressDetectionService.
    function shouldTrigger(
        reading as StressReading
    ) as Boolean {

        // Run first, so every new reading updates the stored detection count.
        var sustained =
            StressDetectionService.evaluate(reading);

        if (!sustained) {
            return false;
        }

        if (isSnoozed()) {
            return false;
        }

        if (isCooldownActive()) {
            return false;
        }

        if (hasAlerted()) {
            return false;
        }

        // Last, as it reads the most data. When it says no, the next reading checks again.
        return bodyConfirms();
    }

    // The stress score alone also rises with exercise and its recovery. This asks for a heart rate well above
    // resting and hardly any steps lately (limits in Constants). A check without data is skipped, so alerts
    // work as before on stress alone. Mock data skips both, so the mock scores still alert.
    function bodyConfirms() as Boolean {

        if (Constants.USE_MOCK_DATA) {
            return true;
        }

        var steps = MovementService.getRecentSteps();

        if (steps != null &&
            steps >= Constants.MAX_RECENT_STEPS) {

            System.println(
                "[IKARI] No alert: " + steps.toString() + " recent steps"
            );

            return false;
        }

        var heartRate = HeartRateService.getRecent();
        var resting = HeartRateService.getResting();

        if (heartRate != null &&
            resting != null &&
            heartRate - resting < Constants.HEART_RATE_ABOVE_RESTING) {

            System.println(
                "[IKARI] No alert: heart rate " + heartRate.toString() +
                ", resting " + resting.toString()
            );

            return false;
        }

        return true;
    }

    function markTriggered() as Void {
        Storage.setValue(EPISODE_KEY, true);
    }

    // Called by StressDetectionService once stress recovers to RECOVERY_THRESHOLD or below.
    function resetEpisode() as Void {

        if (hasAlerted()) {
            Storage.setValue(EPISODE_KEY, false);
        }
    }

    // The background service starts the cooldown when it sends a notification,
    // because nothing tells Ikari when a notification is ignored.
    function startCooldown() as Void {

        Storage.setValue(
            LAST_DISMISSED_KEY,
            Time.now().value()
        );
    }

    function dismiss() as Void {
        startCooldown();
    }

    // Suppresses alerts for SNOOZE_DURATION_SECONDS (the notification's snooze action).
    function snooze() as Void {

        var until = Time.now().value()
            + Constants.SNOOZE_DURATION_SECONDS;

        Storage.setValue(
            SNOOZE_UNTIL_KEY,
            until
        );
    }

    function isSnoozed() as Boolean {

        var until = Storage.getValue(
            SNOOZE_UNTIL_KEY
        );

        if (!(until instanceof Number)) {
            return false;
        }

        return Time.now().value() < until;
    }

    function clearSnooze() as Void {
        Storage.deleteValue(SNOOZE_UNTIL_KEY);
    }

    function reset() as Void {

        Storage.deleteValue(LAST_DISMISSED_KEY);
        Storage.deleteValue(EPISODE_KEY);
        Storage.deleteValue(SNOOZE_UNTIL_KEY);

        StressDetectionService.reset();
    }
}
