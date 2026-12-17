import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.Time;
import Toybox.WatchUi;
import Toybox.System;

class MainView extends WatchUi.View {
    // Space between the score and the "/ 76" limit beside it.
    private const SCORE_LIMIT_GAP = 10;
    // Above the alert threshold the score is the mood color, lightened by this much.
    private const SCORE_TINT = 0.25;

    private var _meter as StressMeter;
    // Mock readings, one step per tap: they cross the alert threshold in both directions.
    private var _scores as Array<Number> = [
        24, 48, 64, 78, 82, 88, 90, 74, 80, 60, 85, 89, 92
    ];

    private var _index as Number = 0;
    private var _isAlerting as Boolean = false;

    private var _headerTitle as String;
    private var _yourMood as String;
    // The alert threshold from Settings, and "/ 76" made from it. Read again in onShow, after Settings closes.
    private var _threshold as Number;
    private var _limitFormat as String;
    private var _limit as String;
    private var _stressLimit as String;
    private var _noData as String;
    private var _tapToDismiss as String;
    private var _indicator as MoodIndicator;
    private var _glow as MoodGlow;
    // Redraws the screen so the glow ripple animates.
    private var _animationTimer as Timer.Timer;
    private var _animating as Boolean = false;

    // Font sizes follow the mockup.
    private var _headerFont as Graphics.FontType;
    private var _yourMoodFont as Graphics.FontType;
    private var _labelFont as Graphics.FontType;
    private var _scoreFont as Graphics.FontType;
    private var _limitFont as Graphics.FontType;
    private var _stressLimitFont as Graphics.FontType;

    private var _reading as StressReading?;
    private var _refreshTimer as Timer.Timer;

    function initialize() {
        View.initialize();

        _meter = new StressMeter();
        // 150 px box, centered between "YOUR MOOD" (bottom 109) and the mood name (top 300)
        _indicator = new MoodIndicator(150, 204);
        _headerTitle = WatchUi.loadResource(Rez.Strings.HeaderTitle) as String;
        _yourMood = WatchUi.loadResource(Rez.Strings.YourMood) as String;
        _threshold = SettingsService.getThreshold();
        _limitFormat = WatchUi.loadResource(Rez.Strings.Limit) as String;
        _limit = Lang.format(_limitFormat, [_threshold]);
        _stressLimit = WatchUi.loadResource(Rez.Strings.StressLimit) as String;
        _noData = WatchUi.loadResource(Rez.Strings.NoData) as String;
        _tapToDismiss = WatchUi.loadResource(Rez.Strings.TapToDismiss) as String;
        _glow = new MoodGlow({
            :radius => 250,
            :intensity => 0.40,
            :steps => 48,
            :duration => 2000,
        });
        _animationTimer = new Timer.Timer();

        // The header font carries kana, and the score and limit are digits, so these work in every language.
        _headerFont = WatchUi.loadResource(Rez.Fonts.NotoSansJPBold12) as WatchUi.FontResource;
        _scoreFont = WatchUi.loadResource(Rez.Fonts.BarlowCondensedBlackItalic49) as WatchUi.FontResource;
        _limitFont = WatchUi.loadResource(Rez.Fonts.BarlowCondensedMedium15) as WatchUi.FontResource;

        // The other imported fonts are ASCII only, so Japanese uses the built-in Kosugi at about the same size.
        var japanese = Kosugi.isNeeded();
        _yourMoodFont = japanese
            ? Kosugi.font(11, Graphics.FONT_XTINY)
            : WatchUi.loadResource(Rez.Fonts.AtkinsonHyperlegibleMono12) as WatchUi.FontResource;
        _labelFont = japanese
            ? Kosugi.font(30, Graphics.FONT_SMALL)
            : WatchUi.loadResource(Rez.Fonts.BarlowCondensedBold36) as WatchUi.FontResource;
        _stressLimitFont = japanese ? Kosugi.font(13, Graphics.FONT_XTINY) : _limitFont;

        _reading = null;
        _refreshTimer = new Timer.Timer();
    }

    function isAlerting() as Boolean {
        return _isAlerting;
    }

    function dismissAlert() as Void {

        if (!_isAlerting) {
            return;
        }

        _isAlerting = false;

        AlertService.dismiss();

        WatchUi.requestUpdate();

        System.println("Alert dismissed");
    }

    function onShow() as Void {
        _threshold = SettingsService.getThreshold();
        _limit = Lang.format(_limitFormat, [_threshold]);

        refreshStress();

        // Mock data refreshes too, so a mock score is checked again once the cooldown is over.
        _refreshTimer.start(
            method(:refreshStress),
            Constants.STRESS_REFRESH_INTERVAL,
            true
        );
    }

    function onHide() as Void {
        stopAnimation();
        _refreshTimer.stop();
    }

    function onAnimationTick() as Void {
        // Stops the redraws once the meter has arrived, unless the glow still moves.
        updateAnimationState();

        WatchUi.requestUpdate();
    }

    function nextMood() as Void {
        if (!Constants.USE_MOCK_DATA) {
            return;
        }

        _index = (_index + 1) % _scores.size();

        refreshStress();

        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(
            Theme.TEXT_PRIMARY,
            Theme.BACKGROUND
        );

        dc.clear();

        var reading = _reading;

        if (reading == null || reading.isStale()) {

            drawNoData(dc);

            return;
        }

        var score = reading.score;
        var mood = Mood.classify(score);
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        if (mood == null) {
            return;
        }

        var color = Mood.getColor(mood);
        var label = Mood.getLabel(mood);

        // Ambient glow. Its 48 circles blend into each other, so it skips anti-aliasing and stays cheap at 20 fps.
        dc.setAntiAlias(false);
        _glow.draw(dc, mood, cx, cy);

        // Smooth edges for the meter arc and everything after it
        dc.setAntiAlias(true);

        // Circular meter
        _meter.draw(dc, color, false);

        // Header
        drawHeader(dc);

        // Central illustration
        _indicator.setMood(mood);
        _indicator.draw(dc);

        // Labels
        drawMood(dc, label, color);
        drawScore(dc, score, color);
    }

    // A new stress reading: run it through the alert flow, then show it.
    // Kept out of onUpdate, which the animation timer calls many times a second.
    function refreshStress() as Void {
        var alertReading;

        if (Constants.USE_MOCK_DATA) {

            _reading = new StressReading(
                _scores[_index],
                Time.now()
            );
            alertReading = _reading;

        } else {

            // For the step check on alerts, as the background service does (at most one total per 4 minutes).
            MovementService.recordSteps();

            // Alerts count the saved history samples, as the background service does (StressDetectionService).
            alertReading = StressService.getLatest();

            // The screen follows the live score, which changes within seconds; the saved history only
            // gets a new sample every few minutes. Without a live score (while you move), the newest sample.
            var current = StressService.getCurrent();
            _reading = current != null ? current : alertReading;
        }

        var reading = _reading;

        if (reading != null && !reading.isStale()) {
            _meter.setScore(reading.score);
        }

        if (reading != null) {

            System.println(
                "Stress: " + reading.score.toString()
            );

            System.println(
                "Age: " +
                reading.getAgeSeconds().toString() +
                " seconds"
            );

        } else {
            System.println("No stress data available");
        }

        evaluateAlert(alertReading);

        updateAnimationState();

        WatchUi.requestUpdate();
    }

    // The screen redraws only while something moves: the meter gliding to a new score,
    // or the Enraged and Irritated glow and glitch.
    private function updateAnimationState() as Void {

        var moving = _meter.isGliding();
        var reading = _reading;

        if (reading != null && !reading.isStale()) {
            var mood = Mood.classify(reading.score);

            if (mood == Mood.ENRAGED ||
                mood == Mood.IRRITATED) {
                moving = true;
            }
        }

        if (moving) {
            startAnimation();
        } else {
            stopAnimation();
        }
    }

    private function startAnimation() as Void {
        if (_animating) {
            return;
        }

        // 50 ms (about 20 fps) is the shortest timer period watches allow.
        _animationTimer.start(method(:onAnimationTick), 50, true);
        _animating = true;
    }

    private function stopAnimation() as Void {
        if (!_animating) {
            return;
        }

        _animationTimer.stop();
        _animating = false;
    }

    private function drawHeader(dc as Graphics.Dc) as Void {
        Text.draw(dc, _headerTitle, {
            :y => 73,
            :font => _headerFont,
            :color => Theme.TEXT_PRIMARY
        });

        // During an alert the subtitle tells how to dismiss it.
        var subtitle = _isAlerting
            ? _tapToDismiss
            : _yourMood;

        var subtitleColor = _isAlerting
            ? Theme.ENRAGED
            : Theme.TEXT_SECONDARY;

        Text.draw(dc, subtitle, {
            :y => 105,
            :font => _yourMoodFont,
            :color => subtitleColor
        });
    }

    private function drawMood(
        dc as Graphics.Dc,
        label as String,
        color as Number
    ) as Void {
        Text.draw(dc, label, {
            :y => 313,
            :font => _labelFont,
            :color => color
        });
    }

    private function drawScore(
        dc as Graphics.Dc,
        score as Number,
        color as Number
    ) as Void {
        var scoreText = score.toString();
        var scoreColor =
            score >= _threshold
                ? lighten(color, SCORE_TINT)
                : Theme.TEXT_PRIMARY;

        Row.draw(dc, [
            {:text => scoreText, :font => _scoreFont, :color => scoreColor},
            {:text => _limit, :font => _limitFont, :color => Theme.TEXT_SECONDARY}
        ], {
            :y => 385,
            :gap => SCORE_LIMIT_GAP
        });

        Text.draw(dc, _stressLimit, {
            :y => 423,
            :font => _stressLimitFont,
            :color => Theme.TEXT_SECONDARY
        });
    }

    private function drawNoData(
        dc as Graphics.Dc
    ) as Void {
        drawHeader(dc);

        Text.draw(dc, _noData, {
            :y => dc.getHeight() / 2,
            :font => Graphics.FONT_XTINY,
            :color => Theme.TEXT_SECONDARY
        });
    }

    private function evaluateAlert(reading as StressReading?) as Void {

        if (reading == null || reading.isStale()) {
            _isAlerting = false;
            return;
        }

        if (reading.score < _threshold) {
            _isAlerting = false;
        }

        if (!AlertService.shouldTrigger(reading)) {
            return;
        }

        AlertService.markTriggered();

        _isAlerting = true;

        VibrationService.alert();

        System.println(
            "Alert triggered: " +
            reading.score.toString()
        );
    }

    // Mixes a color with white: 0.0 keeps it, 1.0 is white.
    private function lighten(color as Number, amount as Float) as Number {
        var r = (color >> 16) & 0xFF;
        var g = (color >> 8) & 0xFF;
        var b = color & 0xFF;

        r = (r + (255 - r) * amount).toNumber();
        g = (g + (255 - g) * amount).toNumber();
        b = (b + (255 - b) * amount).toNumber();

        return (r << 16) | (g << 8) | b;
    }
}
