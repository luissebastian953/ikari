import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.Time;
import Toybox.UserProfile;

// Heart rate now and at rest, for the alert check in AlertService.bodyConfirms().
// Shared by the app and the background service.
(:background)
module HeartRateService {

    // The watch's average resting heart rate (worked out from past days), or the one set in the
    // user profile. Null when there is neither.
    function getResting() as Number? {
        var profile = UserProfile.getProfile();
        var resting = profile.averageRestingHeartRate;

        if (resting == null || resting <= 0) {
            resting = profile.restingHeartRate;
        }

        return resting != null && resting > 0 ? resting : null;
    }

    // Average of the saved heart rate samples from the last HEART_RATE_WINDOW_SECONDS.
    // Null when there are none, for example while the watch is off the wrist.
    function getRecent() as Number? {
        var oldest = Time.now().value() - Constants.HEART_RATE_WINDOW_SECONDS;
        var iterator = SensorHistory.getHeartRateHistory({
            :period => new Time.Duration(Constants.HEART_RATE_WINDOW_SECONDS),
            :order => SensorHistory.ORDER_NEWEST_FIRST
        });

        var sum = 0;
        var count = 0;
        var sample = iterator.next();

        while (sample != null && sample.when.value() >= oldest) {
            var value = sample.data;

            if (value != null &&
                value > 0 &&
                value != ActivityMonitor.INVALID_HR_SAMPLE) {

                sum += value.toNumber();
                count++;
            }

            sample = iterator.next();
        }

        return count > 0
            ? Math.round(sum.toFloat() / count).toNumber()
            : null;
    }
}
