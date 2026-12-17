import Toybox.Lang;
import Toybox.WatchUi;

class ikariDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onMenu() as Boolean {
        WatchUi.pushView(new Rez.Menus.MainMenu(), new ikariMenuDelegate(), WatchUi.SLIDE_UP);
        return true;
    }

}