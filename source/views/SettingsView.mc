import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

// Settings as stacked cards (design: "Mood reminders" mockup). Swipe up on History to open it.
// Swipe up/down scrolls one card; at the top, swipe down goes back to History.
// Tapping a card flips its switch or opens the threshold list; Back closes Settings. See SettingsDelegate.
class SettingsView extends WatchUi.View {

    // Positions on the page, sized to the mockup. The screen shows them moved up by the scroll.
    private const HEADER_Y = 46;
    private const TITLE_Y = 105;
    private const SUBTITLE_Y = 138;

    private const CARD_COUNT = 3;
    private const CARD_WIDTH = 382;
    private const CARD_HEIGHT = 102;
    private const CARD_RADIUS = 20;
    private const CARD_GAP = 12;
    private const FIRST_CARD_Y = 183;
    // Inside a card: text from the left edge, title and hint lines from the top
    private const CARD_PADDING = 24;
    private const CARD_TITLE_DY = 35;
    private const CARD_HINT_DY = 62;

    // Switch, at the right of a card and centered on it
    private const TOGGLE_WIDTH = 76;
    private const TOGGLE_HEIGHT = 48;
    private const TOGGLE_RIGHT_INSET = 27;
    private const KNOB_RADIUS = 16;
    // Between the knob and the end of the track
    private const KNOB_INSET = 7;

    // Under the cards
    private const STATUS_DY = 26;
    private const BACK_DY = 60;
    private const BACK_WIDTH = 218;
    private const BACK_HEIGHT = 60;
    private const BACK_RADIUS = 20;
    private const BACK_TEXT_DY = 29;
    // Scrolled to the end, Back sits here on the screen (as in the mockup).
    private const BACK_SCREEN_Y = 345;

    // One swipe scrolls one card: CARD_HEIGHT + CARD_GAP.
    private const SCROLL_STEP = 114;

    private var _scroll as Number = 0;
    private var _targetScroll as Number = 0;
    private var _scrollTimer as Timer.Timer;
    private var _scrolling as Boolean = false;

    private var _monitoring as Boolean = true;
    private var _vibration as Boolean = true;
    private var _threshold as Number = Constants.ALERT_THRESHOLD;

    private var _headerTitle as String;
    private var _title as String;
    private var _subtitle as String;
    private var _remindersTitle as String;
    private var _remindersHint as String;
    private var _vibrationTitle as String;
    private var _vibrationHint as String;
    private var _thresholdTitle as String;
    private var _thresholdHint as String;
    private var _remindersOn as String;
    private var _remindersOff as String;
    private var _back as String;

    private var _headerFont as Graphics.FontType;
    private var _titleFont as Graphics.FontType;
    // Card titles, the threshold value and Back
    private var _labelFont as Graphics.FontType;
    // Subtitle, card hints and the status line
    private var _smallFont as Graphics.FontType;

    function initialize() {
        View.initialize();

        _scrollTimer = new Timer.Timer();

        _headerTitle = WatchUi.loadResource(Rez.Strings.HeaderTitle) as String;
        _title = WatchUi.loadResource(Rez.Strings.Settings) as String;
        _subtitle = WatchUi.loadResource(Rez.Strings.SettingsSubtitle) as String;
        _remindersTitle = WatchUi.loadResource(Rez.Strings.Reminders) as String;
        _remindersHint = WatchUi.loadResource(Rez.Strings.RemindersHint) as String;
        _vibrationTitle = WatchUi.loadResource(Rez.Strings.Vibration) as String;
        _vibrationHint = WatchUi.loadResource(Rez.Strings.VibrationHint) as String;
        _thresholdTitle = WatchUi.loadResource(Rez.Strings.AlertThreshold) as String;
        _thresholdHint = WatchUi.loadResource(Rez.Strings.ThresholdHint) as String;
        _remindersOn = WatchUi.loadResource(Rez.Strings.RemindersOn) as String;
        _remindersOff = WatchUi.loadResource(Rez.Strings.RemindersOff) as String;
        _back = WatchUi.loadResource(Rez.Strings.Back) as String;

        // The header font carries kana; the Inter fonts are ASCII only, so Japanese uses Kosugi.
        _headerFont = WatchUi.loadResource(Rez.Fonts.NotoSansJPBold12) as WatchUi.FontResource;

        var japanese = Kosugi.isNeeded();
        _titleFont = japanese
            ? Kosugi.font(28, Graphics.FONT_MEDIUM)
            : WatchUi.loadResource(Rez.Fonts.InterBold32) as WatchUi.FontResource;
        _labelFont = japanese
            ? Kosugi.font(18, Graphics.FONT_SMALL)
            : WatchUi.loadResource(Rez.Fonts.InterSemiBold20) as WatchUi.FontResource;
        _smallFont = japanese
            ? Kosugi.font(14, Graphics.FONT_XTINY)
            : WatchUi.loadResource(Rez.Fonts.InterRegular15) as WatchUi.FontResource;
    }

    function onShow() as Void {
        // Read again after the threshold list closes.
        _monitoring = SettingsService.isMonitoringEnabled();
        _vibration = SettingsService.isVibrationEnabled();
        _threshold = SettingsService.getThreshold();
    }

    function onHide() as Void {
        _scrollTimer.stop();
        _scrolling = false;
        _scroll = _targetScroll;
    }

    // What is at a tapped point: :reminders, :vibration, :threshold, :back, or null.
    function itemAt(x as Number, y as Number) as Symbol? {
        var pageY = y + _scroll;
        var items = [:reminders, :vibration, :threshold];

        for (var i = 0; i < CARD_COUNT; i++) {
            var top = cardTop(i);

            if (pageY >= top && pageY < top + CARD_HEIGHT) {
                return items[i];
            }
        }

        var backTop = getBackTop();

        if (pageY >= backTop && pageY < backTop + BACK_HEIGHT) {
            return :back;
        }

        return null;
    }

    // Flips the Reminders or Vibration switch and saves it.
    function toggle(item as Symbol) as Void {
        if (item == :reminders) {
            _monitoring = !_monitoring;
            SettingsService.setMonitoringEnabled(_monitoring);
            // Takes effect at once: schedules or cancels the background check.
            MonitoringService.syncSchedule();

        } else if (item == :vibration) {
            _vibration = !_vibration;
            SettingsService.setVibrationEnabled(_vibration);
        }

        WatchUi.requestUpdate();
    }

    // Scrolls one card down the page (1) or up (-1). False when already at the top and asked to go up.
    function scroll(direction as Number) as Boolean {
        if (direction < 0 && _targetScroll == 0) {
            return false;
        }

        var target = _targetScroll + direction * SCROLL_STEP;
        var maxScroll = getBackTop() - BACK_SCREEN_Y;

        _targetScroll = target < 0 ? 0 : (target > maxScroll ? maxScroll : target);

        if (!_scrolling) {
            _scrollTimer.start(method(:onScrollTick), 50, true);
            _scrolling = true;
        }

        return true;
    }

    // Half the remaining distance each frame: a quick ease-out.
    function onScrollTick() as Void {
        var distance = _targetScroll - _scroll;

        if (distance > -2 && distance < 2) {
            _scroll = _targetScroll;
            _scrollTimer.stop();
            _scrolling = false;
        } else {
            _scroll += distance / 2;
        }

        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Theme.TEXT_PRIMARY, Theme.BACKGROUND);
        dc.clear();
        // Smooth edges for cards, switches and the Back button
        dc.setAntiAlias(true);

        Text.draw(dc, _headerTitle, {:y => HEADER_Y - _scroll, :font => _headerFont, :color => Theme.TEXT_PRIMARY});
        Text.draw(dc, _title, {:y => TITLE_Y - _scroll, :font => _titleFont, :color => Theme.TEXT_PRIMARY});
        Text.draw(dc, _subtitle, {:y => SUBTITLE_Y - _scroll, :font => _smallFont, :color => Theme.TEXT_SECONDARY});

        drawCard(dc, 0, _remindersTitle, _remindersHint);
        drawToggle(dc, 0, _monitoring);

        drawCard(dc, 1, _vibrationTitle, _vibrationHint);
        drawToggle(dc, 1, _vibration);

        drawCard(dc, 2, _thresholdTitle, _thresholdHint);
        drawThresholdValue(dc);

        Text.draw(dc, _monitoring ? _remindersOn : _remindersOff, {
            :y => getCardsBottom() + STATUS_DY - _scroll,
            :font => _smallFont,
            :color => Theme.TEXT_SECONDARY
        });

        var backTop = getBackTop() - _scroll;

        dc.setColor(Theme.SURFACE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle((dc.getWidth() - BACK_WIDTH) / 2, backTop, BACK_WIDTH, BACK_HEIGHT, BACK_RADIUS);

        Text.draw(dc, _back, {:y => backTop + BACK_TEXT_DY, :font => _labelFont, :color => Theme.TEXT_PRIMARY});
    }

    private function drawCard(dc as Graphics.Dc, index as Number, title as String, hint as String) as Void {
        var x = getCardX(dc);
        var top = cardTop(index) - _scroll;
        var justify = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(Theme.SURFACE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, top, CARD_WIDTH, CARD_HEIGHT, CARD_RADIUS);

        dc.setColor(Theme.TEXT_PRIMARY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + CARD_PADDING, top + CARD_TITLE_DY, _labelFont, title, justify);

        dc.setColor(Theme.TEXT_SECONDARY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + CARD_PADDING, top + CARD_HINT_DY, _smallFont, hint, justify);
    }

    // On: green track, dark knob at the right. Off: gray track, white knob at the left.
    private function drawToggle(dc as Graphics.Dc, index as Number, enabled as Boolean) as Void {
        var right = getCardX(dc) + CARD_WIDTH - TOGGLE_RIGHT_INSET;
        var left = right - TOGGLE_WIDTH;
        var top = cardTop(index) - _scroll + (CARD_HEIGHT - TOGGLE_HEIGHT) / 2;
        var centerY = top + TOGGLE_HEIGHT / 2;
        var knobOffset = KNOB_INSET + KNOB_RADIUS;

        dc.setColor(enabled ? Theme.TOGGLE_ACTIVE : Theme.TOGGLE_INACTIVE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(left, top, TOGGLE_WIDTH, TOGGLE_HEIGHT, TOGGLE_HEIGHT / 2);

        dc.setColor(enabled ? Theme.BACKGROUND : Theme.TEXT_PRIMARY, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(enabled ? right - knobOffset : left + knobOffset, centerY, KNOB_RADIUS);
    }

    // The current threshold and a ">" where the switches are, since tapping opens the list.
    private function drawThresholdValue(dc as Graphics.Dc) as Void {
        var right = getCardX(dc) + CARD_WIDTH - TOGGLE_RIGHT_INSET;
        var centerY = cardTop(2) - _scroll + CARD_HEIGHT / 2;

        dc.setColor(Theme.TEXT_PRIMARY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(right - 18, centerY, _labelFont, _threshold.toString(),
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Theme.TEXT_SECONDARY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(right - 8, centerY - 6, right - 2, centerY);
        dc.drawLine(right - 2, centerY, right - 8, centerY + 6);
        dc.setPenWidth(1);
    }

    private function getCardX(dc as Graphics.Dc) as Number {
        return (dc.getWidth() - CARD_WIDTH) / 2;
    }

    private function cardTop(index as Number) as Number {
        return FIRST_CARD_Y + index * (CARD_HEIGHT + CARD_GAP);
    }

    private function getCardsBottom() as Number {
        return cardTop(CARD_COUNT) - CARD_GAP;
    }

    private function getBackTop() as Number {
        return getCardsBottom() + BACK_DY;
    }
}
