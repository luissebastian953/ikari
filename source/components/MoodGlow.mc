import Toybox.Graphics;
import Toybox.Lang;

class MoodGlow {

    private var _radius as Number;
    private var _intensity as Float;
    private var _steps as Number;
    private var _duration as Number;
    private var _startTime as Number;

    function initialize(options as Dictionary) {
        _radius = options.get(:radius) as Number;
        _intensity = options.get(:intensity) as Float;
        _steps = options.get(:steps) as Number;
        _startTime = System.getTimer();
        _duration = options.get(:duration) as Number;
    }

    private function blend(
        background as Number,
        foreground as Number,
        alpha as Float
    ) as Number {
        var br = (background >> 16) & 0xFF;
        var bg = (background >> 8) & 0xFF;
        var bb = background & 0xFF;

        var fr = (foreground >> 16) & 0xFF;
        var fg = (foreground >> 8) & 0xFF;
        var fb = foreground & 0xFF;

        var r = (br + (fr - br) * alpha).toNumber();
        var g = (bg + (fg - bg) * alpha).toNumber();
        var b = (bb + (fb - bb) * alpha).toNumber();

        return (r << 16) | (g << 8) | b;
    }

    function draw(
        dc as Graphics.Dc,
        mood as Mood.MoodType,
        cx as Number,
        cy as Number
    ) as Void {

        if (mood != Mood.ENRAGED &&
            mood != Mood.IRRITATED) {
            return;
        }

        var color = Mood.getColor(mood);
        var elapsed = System.getTimer() - _startTime;

        var progress =
            (elapsed % _duration).toFloat() / _duration;

        // Complete animation at 75%
        var t = progress / 0.75;

        if (t > 1.0) {
            t = 1.0;
        }

        // Approximate Tailwind's ease-out curve
        var inverse = 1.0 - t;
        var eased = 1.0 - inverse * inverse * inverse;

        // Scale from 1x to 2x
        var scale = 1.0 + eased;

        // Fade from visible to transparent
        var opacity = (1.0 - eased) * 0.35;

        // Expand from half radius to full radius
        var rippleRadius = (_radius * 0.5) * scale;

        for (var i = _steps; i > 0; i--) {
            var ratio = i.toFloat() / _steps;
            var radius = (_radius * ratio).toNumber();

            // Static background glow
            var falloff = 1.0 - ratio;

            var baseAlpha =
                falloff * falloff * _intensity;

            // Animated ping glow
            var rippleAlpha = 0.0;

            if (radius <= rippleRadius) {

                var distance = radius.toFloat() / rippleRadius;

                // Soft outer edge
                var softness = 1.0 - distance * distance;

                rippleAlpha = softness * opacity;
            }

            // Blend both layers
            var alpha =
                baseAlpha + rippleAlpha * (1.0 - baseAlpha);

            var blendedColor = blend(
                Theme.BACKGROUND,
                color,
                alpha.toFloat()
            );

            dc.setColor(
                blendedColor,
                Graphics.COLOR_TRANSPARENT
            );

            dc.fillCircle(cx, cy, radius);
        }
    }
}
