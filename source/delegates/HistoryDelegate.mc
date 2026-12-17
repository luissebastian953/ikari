import Toybox.Lang;
import Toybox.WatchUi;

// History: tap switches chart and moods, swipe up opens Settings, swipe down goes back to the main screen.
class HistoryDelegate extends WatchUi.BehaviorDelegate {

    private var _view as HistoryView;

    function initialize(view as HistoryView) {
        BehaviorDelegate.initialize();

        _view = view;
    }

    function onTap(event as WatchUi.ClickEvent) as Boolean {
        _view.togglePage();

        return true;
    }

    function onNextPage() as Boolean {
        var settings = new SettingsView();

        WatchUi.pushView(settings, new SettingsDelegate(settings), WatchUi.SLIDE_UP);

        return true;
    }

    function onPreviousPage() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_DOWN);

        return true;
    }
}
