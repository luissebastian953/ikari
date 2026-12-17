import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// The mood illustration in the middle of the main screen.
// Enraged and Irritated glitch in short bursts: red and cyan copies split apart, vertical columns jump
// left or right and noise blocks flicker around the icon. Enraged glitches harder and more often.
// MainView redraws 20 times a second for these two moods (the glow animation), which also runs the glitch.
class MoodIndicator {

    // Copies that split apart during a glitch: the icon's red channel, then its green and blue.
    private const SPLIT_LEFT = 0xFF0000;
    private const SPLIT_RIGHT = 0x00FFFF;
    private const NOISE_CYAN = 0x00E5FF;

    private var _icon as WatchUi.BitmapResource?;
    private var _currentMood as Mood.MoodType?;
    private var _size as Number;
    private var _centerY as Number;

    // Glitch strength for the current mood; _maxShift 0 means no glitch.
    // How far a column jumps sideways (px)
    private var _maxShift as Number = 0;
    // How far the red and cyan copies split (px)
    private var _maxSplit as Number = 0;
    // Share of columns that jump (%)
    private var _columnChance as Number = 0;
    // Noise blocks per frame
    private var _blocks as Number = 0;
    // How long a burst lasts, and the calm time between bursts (random in this range), in ms
    private var _burstLength as Number = 0;
    private var _minGap as Number = 0;
    private var _maxGap as Number = 0;
    private var _color as Number = 0;

    private var _burstEnd as Number = 0;
    private var _nextBurst as Number = 0;

    function initialize(size as Number, centerY as Number) {
        _size = size;
        _centerY = centerY;
        _icon = null;
        _currentMood = null;
    }

    private function getIconResource(mood as Mood.MoodType) as ResourceId {
        switch (mood) {

            case Mood.ENRAGED:
                return Rez.Drawables.EnragedIcon;

            case Mood.IRRITATED:
                return Rez.Drawables.IrritatedIcon;

            case Mood.NORMAL:
                return Rez.Drawables.NormalIcon;

            case Mood.RESTING:
                return Rez.Drawables.RestingIcon;
        }

        return Rez.Drawables.NormalIcon;
    }

    function setMood(mood as Mood.MoodType) as Void {
        if (_currentMood == mood) {
            return;
        }

        _icon = WatchUi.loadResource(
            getIconResource(mood)
        ) as WatchUi.BitmapResource;

        _currentMood = mood;
        _color = Mood.getColor(mood);

        if (mood == Mood.ENRAGED) {
            // Big
            _maxShift = 18;
            _maxSplit = 5;
            _columnChance = 45;
            _blocks = 3;
            _burstLength = 320;
            _minGap = 500;
            _maxGap = 1500;

        } else if (mood == Mood.IRRITATED) {
            // Medium
            _maxShift = 8;
            _maxSplit = 3;
            _columnChance = 30;
            _blocks = 1;
            _burstLength = 200;
            _minGap = 1500;
            _maxGap = 3500;

        } else {
            _maxShift = 0;
        }

        // A new mood comes in with a glitch.
        _burstEnd = 0;
        _nextBurst = 0;
    }

    function draw(dc as Graphics.Dc) as Void {
        var icon = _icon;

        if (icon == null) {
            return;
        }

        var width = icon.getWidth();
        var height = icon.getHeight();
        var cx = dc.getWidth() / 2;

        // drawables.xml already sizes the icons to fit the box. One that is still bigger is shrunk here,
        // keeping its proportions (and without the glitch).
        if (width > _size || height > _size) {
            var longest = width > height ? width : height;

            width = width * _size / longest;
            height = height * _size / longest;

            dc.drawScaledBitmap(cx - width / 2, _centerY - height / 2, width, height, icon);
            return;
        }

        var x = cx - width / 2;
        var y = _centerY - height / 2;

        if (_maxShift > 0 && isGlitching()) {
            drawGlitch(dc, icon, x, y, width, height);
        } else {
            dc.drawBitmap(x, y, icon);
        }
    }

    // True during a burst. Schedules the next one when it is due.
    private function isGlitching() as Boolean {
        var now = System.getTimer();

        if (now >= _nextBurst) {
            _burstEnd = now + _burstLength;
            _nextBurst = _burstEnd + random(_minGap, _maxGap);
        }

        return now < _burstEnd;
    }

    // One glitch frame. Every frame of a burst is different.
    private function drawGlitch(
        dc as Graphics.Dc,
        icon as WatchUi.BitmapResource,
        x as Number,
        y as Number,
        width as Number,
        height as Number
    ) as Void {
        // Red and cyan copies split apart behind the icon
        var split = random(1, _maxSplit);

        dc.drawBitmap2(x - split, y, icon, {:tintColor => SPLIT_LEFT});
        dc.drawBitmap2(x + split, y, icon, {:tintColor => SPLIT_RIGHT});

        // The icon in vertical columns, left to right; some of them jump left or right
        var left = 0;

        while (left < width) {
            var columnWidth = random(4, 16);

            if (left + columnWidth > width) {
                columnWidth = width - left;
            }

            var shift = random(0, 99) < _columnChance ? random(-_maxShift, _maxShift) : 0;

            // x is where the whole icon goes; the watch puts the column at its own place within it.
            dc.drawBitmap2(x + shift, y, icon, {
                :bitmapX => left,
                :bitmapWidth => columnWidth
            });

            left += columnWidth;
        }

        // Noise: thin blocks in the mood color, cyan or white around the icon
        var colors = [_color, NOISE_CYAN, Theme.TEXT_PRIMARY];

        for (var i = 0; i < _blocks; i++) {
            var blockWidth = random(8, 36);
            var blockHeight = random(2, 5);

            dc.setColor(colors[random(0, 2)], Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(
                x + random(-_maxShift, width + _maxShift - blockWidth),
                y + random(0, height - blockHeight),
                blockWidth,
                blockHeight
            );
        }
    }

    // A whole number from min to max, both included
    private function random(min as Number, max as Number) as Number {
        return min + Math.rand() % (max - min + 1);
    }
}
