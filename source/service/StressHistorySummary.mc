import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.Time;
import Toybox.Time.Gregorian;

// The last 24 hours of stress, summed up for HistoryView: hourly averages, average, peak,
// threshold crossings and the time spent in each mood.
// Bars follow clock hours: bar 0 starts 23 hours before the current hour, bar 23 is the current hour.
class StressHistorySummary {

    const HOURS = Constants.HISTORY_HOURS;

    // Readings, sum of their scores and the highest one
    public var readings as Number = 0;
    public var peak as Number = 0;
    // Readings that went from below the threshold to at or above it
    public var crossings as Number = 0;
    // Seconds spent in each mood, indexed by Mood.MoodType. The time between two readings counts for the
    // first one's mood; gaps over MAX_SAMPLE_GAP_SECONDS (watch off, no readings) don't count.
    public var moodSeconds as Array<Number> = [0, 0, 0, 0];
    public var coveredSeconds as Number = 0;
    // Clock hour (0-23) of bar 0
    public var firstHour as Number;

    private var _total as Number = 0;
    private var _hourlySum as Array<Number>;
    private var _hourlyCount as Array<Number>;
    private var _start as Number;
    private var _threshold as Number;
    private var _lastScore as Number = -1;
    private var _lastWhen as Number = 0;

    function initialize(threshold as Number) {
        _threshold = threshold;
        _hourlySum = new Array<Number>[HOURS];
        _hourlyCount = new Array<Number>[HOURS];

        for (var i = 0; i < HOURS; i++) {
            _hourlySum[i] = 0;
            _hourlyCount[i] = 0;
        }

        var now = Time.now();
        var info = Gregorian.info(now, Time.FORMAT_SHORT);
        var currentHourStart = now.value() - (info.min as Number) * 60 - (info.sec as Number);

        _start = currentHourStart - (HOURS - 1) * 3600;
        firstHour = ((info.hour as Number) + 1) % 24;

        if (Constants.USE_MOCK_DATA) {
            addMockReadings(now.value());
        } else {
            addSensorReadings();
        }
    }

    // Average of all readings, rounded
    function getAverage() as Number {
        return readings > 0 ? Math.round(_total.toFloat() / readings).toNumber() : 0;
    }

    // Average of one bar's readings, or null when that hour has none
    function getHourlyAverage(bar as Number) as Number? {
        var count = _hourlyCount[bar];

        return count > 0 ? Math.round(_hourlySum[bar].toFloat() / count).toNumber() : null;
    }

    // Readings must come oldest first.
    private function add(score as Number, when as Number) as Void {
        if (score < 0 || score > 100 || when < _start) {
            return;
        }

        readings++;
        _total += score;

        if (score > peak) {
            peak = score;
        }

        var bar = (when - _start) / 3600;

        if (bar > HOURS - 1) {
            bar = HOURS - 1;
        }

        _hourlySum[bar] += score;
        _hourlyCount[bar]++;

        if (_lastScore >= 0) {
            if (_lastScore < _threshold && score >= _threshold) {
                crossings++;
            }

            var gap = when - _lastWhen;

            if (gap > 0 && gap <= Constants.MAX_SAMPLE_GAP_SECONDS) {
                var mood = Mood.classify(_lastScore) as Number;

                moodSeconds[mood] += gap;
                coveredSeconds += gap;
            }
        }

        _lastScore = score;
        _lastWhen = when;
    }

    private function addSensorReadings() as Void {
        var iterator = SensorHistory.getStressHistory({
            :period => new Time.Duration(HOURS * 3600),
            :order => SensorHistory.ORDER_OLDEST_FIRST
        });

        var sample = iterator.next();

        while (sample != null) {
            var value = sample.data;

            if (value != null) {
                add(value.toNumber(), sample.when.value());
            }

            sample = iterator.next();
        }
    }

    // Mock data: a reading every 5 minutes for a calm night, a busy afternoon with two episodes above 76
    // (bars 13 and 17, peak 88), and bar 9 left empty to show a missing hour.
    private function addMockReadings(now as Number) as Void {
        for (var when = _start; when <= now; when += 300) {
            var offset = when - _start;
            var bar = offset / 3600;

            if (bar == 9) {
                continue;
            }

            add(mockScore(bar, (offset % 3600) / 60, offset / 300), when);
        }
    }

    private function mockScore(bar as Number, minute as Number, step as Number) as Number {
        // -3 to 3, repeating, so the bars aren't flat
        var wiggle = (step * 5) % 7 - 3;

        if (bar == 13 && minute == 15) {
            return 88;
        }

        if (bar == 13 && minute < 30) {
            return 84 + wiggle;
        }

        if (bar == 17) {
            return 80 + wiggle;
        }

        var base =
            bar < 6 ? 20 :
            bar < 9 ? 40 :
            bar < 13 ? 55 :
            bar < 17 ? 64 :
            bar < 20 ? 48 :
            34;

        return base + wiggle;
    }
}
