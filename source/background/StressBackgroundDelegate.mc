import Toybox.Application.Storage;
import Toybox.Background;
import Toybox.Lang;
import Toybox.Notifications;
import Toybox.System;
import Toybox.Time;

// What the last background run saw, stored for DebugView: the watch has no console.
(:background)
module BackgroundDiagnostics {
    const LAST_RUN_KEY = "last_background_execution";
    const LAST_SCORE_KEY = "last_background_score";
    const LAST_SAMPLE_KEY = "last_background_sample";
}

(:background)
class StressBackgroundDelegate
    extends System.ServiceDelegate {

    const TEST_NOTIFICATION_SENT_KEY = "test_notification_sent";

    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        System.println("[IKARI] Background started");

        Storage.setValue(BackgroundDiagnostics.LAST_RUN_KEY, Time.now().value());

        // Turning monitoring off also cancels the schedule; this covers a run that was already due.
        if (Constants.USE_MOCK_DATA ||
            !SettingsService.isMonitoringEnabled()) {

            System.println("[IKARI] Mock mode or monitoring off: skipped");

            Background.exit(null);
            return;
        }

        if (Constants.TEST_BACKGROUND_NOTIFICATION) {

            sendTestNotification();

            Background.exit(null);
            return;
        }

        // Before the returns below: during exercise there is often no fresh stress reading.
        MovementService.recordSteps();

        var reading = StressService.getLatest();

        if (reading == null) {

            System.println("[IKARI] No stress data");

            Background.exit(null);
            return;
        }

        Storage.setValue(BackgroundDiagnostics.LAST_SCORE_KEY, reading.score);
        Storage.setValue(BackgroundDiagnostics.LAST_SAMPLE_KEY, reading.timestamp.value());

        System.println(
            "[IKARI] Stress: " +
            reading.score.toString()
        );

        if (reading.isStale()) {

            System.println("[IKARI] Stale reading");

            Background.exit(null);
            return;
        }

        if (AlertService.shouldTrigger(reading)) {

            NotificationService.sendStressAlert(
                reading
            );

            AlertService.markTriggered();
            AlertService.startCooldown();

            System.println(
                "[IKARI] Notification requested"
            );
        }

        Background.exit(reading.score);
    }

    // Shows one notification, once, to check delivery without waiting for real high stress.
    // Developer-only text, so it isn't localized.
    private function sendTestNotification() as Void {
        var sent = Storage.getValue(TEST_NOTIFICATION_SENT_KEY);

        if (sent instanceof Boolean && sent) {
            return;
        }

        Notifications.showNotification(
            Rez.Strings.NotificationTitle,
            "Background test",
            {
                :body => "Background service is working."
            }
        );

        Storage.setValue(TEST_NOTIFICATION_SENT_KEY, true);

        System.println("[IKARI] Test notification requested");
    }
}
