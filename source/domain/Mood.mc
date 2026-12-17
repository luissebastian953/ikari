import Toybox.Lang;
import Toybox.WatchUi;

module Mood {

    enum MoodType {
        RESTING,
        NORMAL,
        IRRITATED,
        ENRAGED
    }

    function classify(score as Number) as MoodType? {

        if (score < Constants.STRESS_MIN ||
            score > Constants.STRESS_MAX) {
            return null;
        }

        if (score <= Constants.RESTING_MAX) {
            return RESTING;
        }

        if (score <= Constants.NORMAL_MAX) {
            return NORMAL;
        }

        if (score <= Constants.IRRITATED_MAX) {
            return IRRITATED;
        }

        return ENRAGED;
    }

    function getLabel(mood as MoodType) as String {

        var id = Rez.Strings.Unknown;

        switch (mood) {
            case RESTING:
                id = Rez.Strings.Resting;
                break;

            case NORMAL:
                id = Rez.Strings.Normal;
                break;

            case IRRITATED:
                id = Rez.Strings.Irritated;
                break;

            case ENRAGED:
                id = Rez.Strings.Enraged;
                break;
        }

        return WatchUi.loadResource(id) as String;
    }

    function getColor(mood as MoodType) as Number {

        switch (mood) {

            case RESTING:
                return Theme.RESTING;

            case NORMAL:
                return Theme.NORMAL;

            case IRRITATED:
                return Theme.IRRITATED;

            case ENRAGED:
                return Theme.ENRAGED;
        }

        return Theme.TEXT_SECONDARY;
    }

}
