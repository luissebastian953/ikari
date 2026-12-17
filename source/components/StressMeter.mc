import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// The arc around the main screen. A new score glides there from the last one instead of jumping.
// MainView keeps redrawing while isGliding() is true.
class StressMeter {

    private const START_ANGLE = 250;
    private const SWEEP_ANGLE = 320;
    private const STROKE_WIDTH = 8;
    private const MARGIN = 20;
    // How long the arc takes to reach a new score (ms)
    private const GLIDE_DURATION = 800;

    // The glide goes from _from to _to, starting at _glideStart (System.getTimer()).
    // _to is null until the first score.
    private var _from as Float = 0.0;
    private var _to as Number? = null;
    private var _glideStart as Number = 0;

    private function drawRoundedCap(
        dc as Graphics.Dc,
        cx as Number,
        cy as Number,
        radius as Number,
        angle as Number
    ) as Void {
        var rad = angle * Math.PI / 180.0;
        var x = (cx + radius * Math.cos(rad)) - 0.015;
        var y = (cy - radius * Math.sin(rad)) - 0.015;

        dc.fillCircle(
            Math.round(x).toNumber(),
            Math.round(y).toNumber(),
            STROKE_WIDTH / 2
        );
    }

    function initialize() {
    }

    // The first score shows at once; a later one starts a glide.
    function setScore(score as Number) as Void {
        var to = _to;

        if (to == null) {
            _from = score.toFloat();
            _to = score;
            return;
        }

        if (score == to) {
            return;
        }

        // From where the arc is now, so a new score in the middle of a glide doesn't jump.
        _from = getShown();
        _to = score;
        _glideStart = System.getTimer();
    }

    function isGliding() as Boolean {
        return _to != null &&
            System.getTimer() - _glideStart < GLIDE_DURATION;
    }

    // The score the arc shows now, partway through a glide
    private function getShown() as Float {
        var to = _to;

        if (to == null) {
            return 0.0;
        }

        var t = (System.getTimer() - _glideStart).toFloat() / GLIDE_DURATION;

        if (t >= 1.0 || t < 0.0) {
            return to.toFloat();
        }

        // Ease out: quick at first, slowing down as it arrives
        var inverse = 1.0 - t;

        return _from + (to - _from) * (1.0 - inverse * inverse * inverse);
    }

    function draw(
        dc as Graphics.Dc,
        color as Number,
        rounded as Boolean
    ) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        var radius = cx - MARGIN;
        var sweep = (SWEEP_ANGLE * getShown() / 100.0).toNumber();

        // A zero sweep would draw a full circle.
        if (sweep <= 0) {
            return;
        }

        var endAngle = (START_ANGLE - sweep + 360) % 360;

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(STROKE_WIDTH);
        dc.drawArc(
            cx,
            cy,
            radius,
            Graphics.ARC_CLOCKWISE,
            START_ANGLE,
            endAngle
        );
        dc.setPenWidth(1);

        if (rounded) {
            drawRoundedCap(dc, cx, cy, radius,START_ANGLE);
            drawRoundedCap(dc, cx, cy, radius, endAngle);
        }
    }

}
