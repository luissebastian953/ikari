import Toybox.Lang;
import Toybox.WatchUi;

// Lists Constants.THRESHOLD_OPTIONS, opened on the current threshold.
class ThresholdMenu extends WatchUi.Menu2 {

    function initialize() {
        Menu2.initialize({:title => Rez.Strings.AlertThreshold});

        var options = Constants.THRESHOLD_OPTIONS;
        var current = SettingsService.getThreshold();

        for (var i = 0; i < options.size(); i++) {
            var threshold = options[i];

            addItem(new WatchUi.MenuItem(threshold.toString(), null, threshold, {}));

            if (threshold == current) {
                setFocus(i);
            }
        }
    }
}
