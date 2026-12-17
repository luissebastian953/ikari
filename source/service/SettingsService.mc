import Toybox.Application.Storage;
import Toybox.Lang;

// The background service reads the alert threshold too.
(:background)
module SettingsService {
    const VIBRATION_KEY = "vibration_enabled";
    const THRESHOLD_KEY = "alert_threshold";
    const MONITORING_KEY = "monitoring_enabled";

    // Background monitoring: the stress check that runs while Ikari is closed. See MonitoringService.
    function isMonitoringEnabled() as Boolean {
        var stored = Storage.getValue(MONITORING_KEY);

        if (stored instanceof Boolean) {
            return stored;
        }

        return Constants.DEFAULT_MONITORING;
    }

    function setMonitoringEnabled(enabled as Boolean) as Void {
        Storage.setValue(MONITORING_KEY, enabled);
    }

    // The alert threshold chosen in Settings, or Constants.ALERT_THRESHOLD until one is chosen.
    function getThreshold() as Number {
        var stored = Storage.getValue(THRESHOLD_KEY);

        if (stored instanceof Number) {
            return stored;
        }

        return Constants.ALERT_THRESHOLD;
    }

    // A new threshold starts the elevated-reading count over. Cooldown and snooze stay as they are.
    function setThreshold(threshold as Number) as Void {
        if (threshold == getThreshold()) {
            return;
        }

        Storage.setValue(THRESHOLD_KEY, threshold);
        StressDetectionService.reset();
    }

    function isVibrationEnabled() as Boolean {
        var stored = Storage.getValue(VIBRATION_KEY);

        if (stored instanceof Boolean) {
            return stored;
        }

        return Constants.DEFAULT_VIBRATION;
    }

    function setVibrationEnabled(enabled as Boolean) as Void {
        Storage.setValue(VIBRATION_KEY, enabled);
    }

    function toggleVibration() as Boolean {
        var enabled = !isVibrationEnabled();

        setVibrationEnabled(enabled);

        return enabled;
    }
}
