import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Background;
import Toybox.Notifications;
import Toybox.System;
import Toybox.Time;

// The background service starts from this class too, so it is in the background scope.
(:background)
class ikariApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    // onStart() is called on application start up, in the app and in the background service
    function onStart(state as Dictionary?) as Void {
        // Schedules the background stress check, or stops it when monitoring is off.
        MonitoringService.syncSchedule();
    }

    // onStop() is called when your application is exiting
    function onStop(state as Dictionary?) as Void {
    }

    function getServiceDelegate() as [System.ServiceDelegate] {
        return [new StressBackgroundDelegate()];
    }

    // Return the initial view of your application here.
    // Only the app calls this, never the background service, so it may use the views.
    (:typecheck(disableBackgroundCheck))
    function getInitialView() as [Views] or [Views, InputDelegates] {
        // Registered here, not in onStart, because onStart also runs in the background service (as in
        // Garmin's Notifications sample). Messages wait in a queue until this runs, and choosing an
        // action on the notification opens Ikari, so they are handled straight away.
        Notifications.registerForNotificationMessages(
            method(:onNotificationMessage)
        );

        var view = new MainView();
        var delegate = new MainDelegate(view);

        return [view, delegate];
    }

    function onNotificationMessage(
        message as Notifications.NotificationMessage
    ) as Void {

        if (message.data != Constants.NOTIFICATION_STRESS) {
            return;
        }

        switch (message.type) {

            // The cooldown already started when the notification was sent.
            case Notifications.NOTIFICATION_MESSAGE_TYPE_DISMISSED:

                System.println(
                    "[IKARI] Notification dismissed"
                );

                break;

            case Notifications.NOTIFICATION_MESSAGE_TYPE_SELECTED:

                handleNotificationAction(message);

                break;
        }
    }

    private function handleNotificationAction(
        message as Notifications.NotificationMessage
    ) as Void {

        // Not a switch: action is null when the notification itself is opened instead of an action,
        // and a switch on null crashes.
        var action = message.action;

        if (action == Constants.ACTION_SNOOZE) {

            AlertService.snooze();

            System.println("[IKARI] Snoozed for 1 hour");

        } else if (action == Constants.ACTION_DISMISS) {

            System.println("[IKARI] Alert acknowledged");
        }
    }

}

function getApp() as ikariApp {
    return Application.getApp() as ikariApp;
}