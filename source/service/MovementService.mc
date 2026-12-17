import Toybox.ActivityMonitor;
import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.Time;

// Steps taken in the last MOVEMENT_WINDOW_SECONDS, so exercise and the raised heart rate after it
// don't count as stress (AlertService.bodyConfirms()).
// The watch only gives today's step total, so Ikari saves that total with the time on each check
// and subtracts an older one. Shared by the app and the background service.
(:background)
module MovementService {

    // [[time, steps since midnight], ...], oldest first
    const SNAPSHOTS_KEY = "step_snapshots";
    // At most one saved total per this many seconds: the open app checks every 10 seconds.
    const MIN_SNAPSHOT_GAP_SECONDS = 240;
    // Without a total from MOVEMENT_WINDOW_SECONDS ago (just after monitoring starts),
    // one at least this old still gives a shorter window.
    const MIN_WINDOW_SECONDS = 300;
    // A total older than the window by more than this is from before a gap in the checks: not used.
    const MAX_EXTRA_SECONDS = 600;

    // Saves today's step total. The background service calls it on every run, before anything that
    // can stop the run, so totals are saved during exercise too, when the watch has no stress score.
    function recordSteps() as Void {
        var steps = ActivityMonitor.getInfo().steps;

        if (steps == null) {
            return;
        }

        var now = Time.now().value();
        var snapshots = load();
        var count = snapshots.size();

        if (count > 0) {
            var lastTime = snapshots[count - 1][0];

            // The clock went back: the saved times no longer compare.
            if (now < lastTime) {
                snapshots = [] as Array<Array<Number>>;

            } else if (now - lastTime < MIN_SNAPSHOT_GAP_SECONDS) {
                return;
            }
        }

        snapshots.add([now, steps]);

        // Keeps just one total older than the window: the one getRecentSteps() counts from.
        while (snapshots.size() >= 2 &&
            now - snapshots[1][0] >= Constants.MOVEMENT_WINDOW_SECONDS) {

            snapshots = snapshots.slice(1, null);
        }

        Storage.setValue(SNAPSHOTS_KEY, snapshots as Array<Storage.ValueType>);
    }

    // Steps since the oldest usable saved total, normally 15 to 20 minutes ago.
    // Null when there is no step data or no saved total old enough.
    function getRecentSteps() as Number? {
        var steps = ActivityMonitor.getInfo().steps;

        if (steps == null) {
            return null;
        }

        var now = Time.now().value();
        var snapshots = load();

        for (var i = 0; i < snapshots.size(); i++) {
            var age = now - snapshots[i][0];

            if (age > Constants.MOVEMENT_WINDOW_SECONDS + MAX_EXTRA_SECONDS) {
                continue;
            }

            if (age < MIN_WINDOW_SECONDS) {
                return null;
            }

            var before = snapshots[i][1];

            // The total starts again at midnight: today's steps are all since then.
            return steps >= before ? steps - before : steps;
        }

        return null;
    }

    function load() as Array<Array<Number>> {
        var stored = Storage.getValue(SNAPSHOTS_KEY);

        if (stored instanceof Array) {
            return stored as Array<Array<Number>>;
        }

        return [] as Array<Array<Number>>;
    }
}
