import Toybox.Attention;
import Toybox.Lang;

module VibrationService {

    function alert() as Void {

        if (!SettingsService.isVibrationEnabled()) {
            return;
        }

        if (!(Attention has :vibrate)) {
            return;
        }

        Attention.vibrate([

            new Attention.VibeProfile(
                Constants.VIBRATION_STRENGTH,
                Constants.VIBRATION_DURATION
            ),

            new Attention.VibeProfile(
                0,
                Constants.VIBRATION_INTERVAL
            ),

            new Attention.VibeProfile(
                Constants.VIBRATION_STRENGTH,
                Constants.VIBRATION_DURATION
            )

        ]);
    }
}
