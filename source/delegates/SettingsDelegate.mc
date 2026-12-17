import Toybox.Lang;
import Toybox.WatchUi;

// Settings: tap a card or Back; swipe up/down scrolls, and swipe down at the top goes back to History.
class SettingsDelegate extends WatchUi.BehaviorDelegate {

    private var _view as SettingsView;

    function initialize(view as SettingsView) {
        BehaviorDelegate.initialize();

        _view = view;
    }

    function onTap(event as WatchUi.ClickEvent) as Boolean {
        var point = event.getCoordinates();
        var item = _view.itemAt(point[0], point[1]);

        if (item == :reminders || item == :vibration) {
            _view.toggle(item as Symbol);

        } else if (item == :threshold) {
            WatchUi.pushView(new ThresholdMenu(), new ThresholdDelegate(), WatchUi.SLIDE_LEFT);

        } else if (item == :back) {
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        }

        return true;
    }

    function onNextPage() as Boolean {
        _view.scroll(1);

        return true;
    }

    function onPreviousPage() as Boolean {
        if (!_view.scroll(-1)) {
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        }

        return true;
    }
}
