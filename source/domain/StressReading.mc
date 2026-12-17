import Toybox.Lang;
import Toybox.Time;

(:background)
class StressReading {
    public var score as Number;
    public var timestamp as Time.Moment;

    function initialize(
        score as Number,
        timestamp as Time.Moment
    ) {
        self.score = score;
        self.timestamp = timestamp;
    }

    function getAgeSeconds() as Number {
        return Time.now().value() - timestamp.value();
    }

    function isStale() as Boolean {
        return getAgeSeconds() > 600;
    }
}
