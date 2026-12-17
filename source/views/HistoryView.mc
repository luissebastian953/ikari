import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// The last 24 hours of stress. Swipe up on the main screen to open it.
// Tap switches between the hourly chart and the time spent in each mood.
class HistoryView extends WatchUi.View {

    // Hourly chart: 24 slots of 12 px; 0-100 stress over 110 px.
    private const CHART_LEFT = 83;
    private const SLOT_WIDTH = 12;
    private const BAR_WIDTH = 8;
    private const CHART_BOTTOM = 330;
    private const CHART_HEIGHT = 110;

    // Mood rows: label and time on one line, a bar under them.
    private const ROW_LEFT = 100;
    private const ROW_WIDTH = 254;
    private const FIRST_ROW_Y = 160;
    private const ROW_HEIGHT = 50;

    private var _summary as StressHistorySummary?;
    private var _showMoods as Boolean = false;

    private var _headerTitle as String;
    private var _historyTitle as String;
    private var _moodsTitle as String;
    private var _averageLabel as String;
    private var _peakLabel as String;
    private var _crossingsLabel as String;
    private var _durationFormat as String;
    private var _measuredFormat as String;
    private var _noData as String;

    private var _headerFont as Graphics.FontType;
    private var _subtitleFont as Graphics.FontType;
    private var _valueFont as Graphics.FontType;
    private var _digitFont as Graphics.FontType;
    // Labels, mood names and durations: kanji in Japanese
    private var _smallFont as Graphics.FontType;

    function initialize() {
        View.initialize();

        _headerTitle = WatchUi.loadResource(Rez.Strings.HeaderTitle) as String;
        _historyTitle = WatchUi.loadResource(Rez.Strings.HistoryTitle) as String;
        _moodsTitle = WatchUi.loadResource(Rez.Strings.MoodsTitle) as String;
        _averageLabel = WatchUi.loadResource(Rez.Strings.Average) as String;
        _peakLabel = WatchUi.loadResource(Rez.Strings.Peak) as String;
        _crossingsLabel = WatchUi.loadResource(Rez.Strings.Crossings) as String;
        _durationFormat = WatchUi.loadResource(Rez.Strings.DurationFormat) as String;
        _measuredFormat = WatchUi.loadResource(Rez.Strings.Measured) as String;
        _noData = WatchUi.loadResource(Rez.Strings.NoData) as String;

        _headerFont = WatchUi.loadResource(Rez.Fonts.NotoSansJPBold12) as WatchUi.FontResource;
        _valueFont = WatchUi.loadResource(Rez.Fonts.BarlowCondensedBold31) as WatchUi.FontResource;
        _digitFont = WatchUi.loadResource(Rez.Fonts.BarlowCondensedMedium15) as WatchUi.FontResource;

        var japanese = Kosugi.isNeeded();
        _subtitleFont = japanese
            ? Kosugi.font(11, Graphics.FONT_XTINY)
            : WatchUi.loadResource(Rez.Fonts.AtkinsonHyperlegibleMono12) as WatchUi.FontResource;
        _smallFont = japanese ? Kosugi.font(13, Graphics.FONT_XTINY) : _digitFont;
    }

    function onShow() as Void {
        // Read again each time: Settings (opened from here) may have changed the threshold.
        _summary = new StressHistorySummary(SettingsService.getThreshold());
    }

    function togglePage() as Void {
        _showMoods = !_showMoods;

        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Theme.TEXT_PRIMARY, Theme.BACKGROUND);
        dc.clear();
        // Smooth edges for bars, dots and lines
        dc.setAntiAlias(true);

        Text.draw(dc, _headerTitle, {
            :y => 73,
            :font => _headerFont,
            :color => Theme.TEXT_PRIMARY
        });

        Text.draw(dc, _showMoods ? _moodsTitle : _historyTitle, {
            :y => 105,
            :font => _subtitleFont,
            :color => Theme.TEXT_SECONDARY
        });

        var summary = _summary;

        if (summary == null || summary.readings == 0) {
            Text.draw(dc, _noData, {
                :y => dc.getHeight() / 2,
                :font => Graphics.FONT_XTINY,
                :color => Theme.TEXT_SECONDARY
            });

            return;
        }

        if (_showMoods) {
            drawMoods(dc, summary);
        } else {
            drawChart(dc, summary);
        }

        Text.draw(dc, Lang.format(_measuredFormat, [formatDuration(summary.coveredSeconds)]), {
            :y => 392,
            :font => _smallFont,
            :color => Theme.TEXT_SECONDARY
        });
    }

    private function drawChart(dc as Graphics.Dc, summary as StressHistorySummary) as Void {
        var average = summary.getAverage();

        drawStat(dc, 137, average.toString(), _averageLabel, moodColor(average));
        drawStat(dc, 227, summary.peak.toString(), _peakLabel, moodColor(summary.peak));
        drawStat(dc, 317, summary.crossings.toString(), _crossingsLabel, Theme.TEXT_PRIMARY);

        // One bar per hour in its mood color; a gray dot for an hour without readings.
        for (var bar = 0; bar < Constants.HISTORY_HOURS; bar++) {
            var x = CHART_LEFT + bar * SLOT_WIDTH + (SLOT_WIDTH - BAR_WIDTH) / 2;
            var hourly = summary.getHourlyAverage(bar);

            if (hourly == null) {
                dc.setColor(Theme.TOGGLE_INACTIVE, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x + BAR_WIDTH / 2, CHART_BOTTOM - 3, 2);
                continue;
            }

            var height = hourly * CHART_HEIGHT / 100;

            if (height < 2) {
                height = 2;
            }

            dc.setColor(moodColor(hourly), Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x, CHART_BOTTOM - height, BAR_WIDTH, height, 2);
        }

        // Dashed line at the alert threshold, with its value at the right end
        var threshold = SettingsService.getThreshold();
        var lineY = CHART_BOTTOM - threshold * CHART_HEIGHT / 100;
        var chartRight = CHART_LEFT + Constants.HISTORY_HOURS * SLOT_WIDTH;

        dc.setColor(Theme.TEXT_SECONDARY, Graphics.COLOR_TRANSPARENT);

        for (var x = CHART_LEFT; x < chartRight; x += 8) {
            dc.drawLine(x, lineY, x + 4, lineY);
        }

        dc.drawText(chartRight + 6, lineY, _digitFont, threshold.toString(),
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        // Clock hour under every sixth bar
        for (var bar = 0; bar < Constants.HISTORY_HOURS; bar += 6) {
            var hour = (summary.firstHour + bar) % 24;

            Text.draw(dc, hour.format("%02d"), {
                :x => CHART_LEFT + bar * SLOT_WIDTH + SLOT_WIDTH / 2,
                :y => 348,
                :font => _digitFont,
                :color => Theme.TEXT_SECONDARY
            });
        }
    }

    // A big value with its label under it, centered on x
    private function drawStat(
        dc as Graphics.Dc,
        x as Number,
        value as String,
        label as String,
        color as Number
    ) as Void {
        Text.draw(dc, value, {:x => x, :y => 155, :font => _valueFont, :color => color});
        Text.draw(dc, label, {:x => x, :y => 185, :font => _smallFont, :color => Theme.TEXT_SECONDARY});
    }

    private function drawMoods(dc as Graphics.Dc, summary as StressHistorySummary) as Void {
        var moods = [Mood.ENRAGED, Mood.IRRITATED, Mood.NORMAL, Mood.RESTING];

        for (var i = 0; i < moods.size(); i++) {
            var mood = moods[i];
            var seconds = summary.moodSeconds[mood as Number];
            var color = Mood.getColor(mood);
            var y = FIRST_ROW_Y + i * ROW_HEIGHT;

            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawText(ROW_LEFT, y, _smallFont, Mood.getLabel(mood),
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

            dc.setColor(Theme.TEXT_PRIMARY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(ROW_LEFT + ROW_WIDTH, y, _smallFont, formatDuration(seconds),
                Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

            // Share of the measured time
            dc.setColor(Theme.SURFACE, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(ROW_LEFT, y + 16, ROW_WIDTH, 6, 3);

            if (seconds > 0 && summary.coveredSeconds > 0) {
                var width = seconds * ROW_WIDTH / summary.coveredSeconds;

                if (width < 6) {
                    width = 6;
                }

                dc.setColor(color, Graphics.COLOR_TRANSPARENT);
                dc.fillRoundedRectangle(ROW_LEFT, y + 16, width, 6, 3);
            }
        }
    }

    private function moodColor(score as Number) as Number {
        var mood = Mood.classify(score);

        return mood != null ? Mood.getColor(mood) : Theme.TEXT_SECONDARY;
    }

    // "22h 50m" (DurationFormat)
    private function formatDuration(seconds as Number) as String {
        return Lang.format(_durationFormat, [seconds / 3600, (seconds % 3600) / 60]);
    }
}
