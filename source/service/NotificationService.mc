import Toybox.Application;
import Toybox.Lang;
import Toybox.Notifications;

(:background)
module NotificationService {

    // The strings it uses are scope="background" in strings.xml, or the background service can't load them.
    function sendStressAlert(
        reading as StressReading
    ) as Void {

        var body = Lang.format(
            Application.loadResource(Rez.Strings.NotificationBody) as String,
            [reading.score]
        );

        Notifications.showNotification(
            Rez.Strings.NotificationTitle,
            Rez.Strings.NotificationSubtitle,
            {
                :body => body,

                // Marks Ikari's stress alert for ikariApp.onNotificationMessage.
                // Without :data or actions, Garmin sends no message when it is dismissed.
                :data => Constants.NOTIFICATION_STRESS,

                // Only the latest stress alert stays on the watch.
                :dismissPrevious => true,

                :actions => [
                    {
                        :label => Application.loadResource(Rez.Strings.NotificationDismiss) as String,
                        :data => Constants.ACTION_DISMISS
                    },
                    {
                        :label => Application.loadResource(Rez.Strings.NotificationSnooze) as String,
                        :data => Constants.ACTION_SNOOZE
                    }
                ] as Array<Notifications.Action>
            }
        );
    }
}
