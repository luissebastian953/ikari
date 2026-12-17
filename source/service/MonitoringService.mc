import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

// Keeps the 5-minute background stress check scheduled only while monitoring is on and real data is used.
(:background)
module MonitoringService {

    // Called when Ikari starts and when the Settings toggle changes.
    function syncSchedule() as Void {
        var scheduled = Background.getTemporalEventRegisteredTime() != null;
        var wanted = !Constants.USE_MOCK_DATA && SettingsService.isMonitoringEnabled();

        if (wanted && !scheduled) {
            Background.registerForTemporalEvent(
                new Time.Duration(Constants.BACKGROUND_INTERVAL_SECONDS)
            );

            System.println("[IKARI] Background service registered");

        } else if (!wanted && scheduled) {
            Background.deleteTemporalEvent();

            System.println("[IKARI] Background service stopped");
        }
    }
}
