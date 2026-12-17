import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.Time;

(:background)
module StressService {

    // The watch's live stress score, an average of the last 30 seconds: what the main screen shows.
    // Null when the watch has none, for example while you move.
    function getCurrent() as StressReading? {
        var score = ActivityMonitor.getInfo().stressScore;

        if (score == null ||
            score < 0 ||
            score > 100) {
            return null;
        }

        return new StressReading(score, Time.now());
    }

    // The newest sample the watch saved to its stress history, which it does only every few minutes.
    // Alerts use these: each sample has its own time, so the app and the background service count it once.
    function getLatest() as StressReading? {
        var iterator = SensorHistory.getStressHistory({
            :period => 10,
            :order => SensorHistory.ORDER_NEWEST_FIRST
        });

        var sample = iterator.next();

        while (sample != null) {
            var value = sample.data;

            if (value != null &&
                value >= 0 &&
                value <= 100) {

                return new StressReading(
                    value.toNumber(),
                    sample.when
                );
            }

            sample = iterator.next();
        }

        return null;
    }
}
