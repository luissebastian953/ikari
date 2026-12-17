import Toybox.Lang;
import Toybox.WatchUi;

// The threshold list: saves the chosen value and goes back to Settings, which shows it (SettingsView.onShow).
class ThresholdDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        SettingsService.setThreshold(item.getId() as Number);

        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
