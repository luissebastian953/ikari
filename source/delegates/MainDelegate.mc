import Toybox.Lang;
import Toybox.WatchUi;

class MainDelegate extends WatchUi.BehaviorDelegate {

    private var _view as MainView;

    function initialize(view as MainView) {
        BehaviorDelegate.initialize();

        _view = view;
    }

    function onTap(
        event as WatchUi.ClickEvent
    ) as Boolean {

        if (_view.isAlerting()) {

            _view.dismissAlert();

            return true;
        }

        if (Constants.USE_MOCK_DATA) {

            _view.nextMood();

            return true;
        }

        return false;
    }

    // The back button dismisses an alert; otherwise it leaves the app as usual.
    function onBack() as Boolean {

        if (_view.isAlerting()) {

            _view.dismissAlert();

            return true;
        }

        return false;
    }

    // Swiping up opens the stress history (and Settings from there), except during an alert.
    function onNextPage() as Boolean {

        if (_view.isAlerting()) {
            return true;
        }

        var history = new HistoryView();

        WatchUi.pushView(
            history,
            new HistoryDelegate(history),
            WatchUi.SLIDE_UP
        );

        return true;
    }

    // Temporary: swiping down opens the debug screen while testing on the watch.
    function onPreviousPage() as Boolean {

        if (_view.isAlerting()) {
            return true;
        }

        if (!Constants.SHOW_DEBUG_SCREEN) {
            return false;
        }

        WatchUi.pushView(
            new DebugView(),
            new WatchUi.BehaviorDelegate(),
            WatchUi.SLIDE_DOWN
        );

        return true;
    }
}
