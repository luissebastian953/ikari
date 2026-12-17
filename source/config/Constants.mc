// Also read by the background service (see StressBackgroundDelegate).
(:background)
module Constants {

    const STRESS_MIN = 0;
    const STRESS_MAX = 100;

    const RESTING_MAX = 25;
    const NORMAL_MAX = 50;
    const IRRITATED_MAX = 75;

    // Default alert threshold. The one in use is SettingsService.getThreshold(), picked from THRESHOLD_OPTIONS.
    const ALERT_THRESHOLD = 76;
    const THRESHOLD_OPTIONS = [70, 76, 80, 85, 90];
    // A stress episode ends only at or below this, so a score hovering around 76 doesn't alert again and again.
    const RECOVERY_THRESHOLD = 65;
    const ALERT_COOLDOWN_SECONDS = 1800;

    // Sustained detection: alert only after this many elevated readings in a row, spanning at least
    // SUSTAINED_DURATION_SECONDS. A gap longer than MAX_SAMPLE_GAP_SECONDS between readings starts the count over.
    const REQUIRED_HIGH_READINGS = 3;
    const SUSTAINED_DURATION_SECONDS = 600;
    const MAX_SAMPLE_GAP_SECONDS = 360;

    // Sustained stress alerts only when the body agrees (AlertService.bodyConfirms()): heart rate,
    // averaged over HEART_RATE_WINDOW_SECONDS, at least HEART_RATE_ABOVE_RESTING bpm above resting,
    // and fewer than MAX_RECENT_STEPS steps in the last MOVEMENT_WINDOW_SECONDS, so exercise and the
    // recovery after it don't count. A check the watch has no data for is skipped.
    const HEART_RATE_ABOVE_RESTING = 15;
    const HEART_RATE_WINDOW_SECONDS = 300;
    const MAX_RECENT_STEPS = 150;
    const MOVEMENT_WINDOW_SECONDS = 900;

    // History screen: one bar per hour
    const HISTORY_HOURS = 24;

    const BACKGROUND_INTERVAL_SECONDS = 300;
    // How often the open app reads stress again (ms). The live score averages the last 30 seconds.
    const STRESS_REFRESH_INTERVAL = 10000;

    const DEFAULT_VIBRATION = true;
    const DEFAULT_MONITORING = true;
    const USE_MOCK_DATA = false;

    // Temporary, for testing on the watch. Turn both off after testing.
    // The background service sends one test notification instead of checking stress.
    const TEST_BACKGROUND_NOTIFICATION = false;
    // Swiping down on the main screen opens DebugView.
    const SHOW_DEBUG_SCREEN = false;

    const VIBRATION_STRENGTH = 80;
    const VIBRATION_DURATION = 400;
    const VIBRATION_INTERVAL = 200;

    const SNOOZE_DURATION_SECONDS = 3600;
    const NOTIFICATION_STRESS = 1;
    const ACTION_DISMISS = 1;
    const ACTION_SNOOZE = 2;
}
