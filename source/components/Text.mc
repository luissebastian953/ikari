import Toybox.Graphics;
import Toybox.Lang;

module Text {

    function draw(
        dc as Graphics.Dc,
        value as String,
        options as Dictionary
    ) as Void {

        var x = options.get(:x);
        var y = options.get(:y);
        var font = options.get(:font);
        var color = options.get(:color);

        var marginTop = options.get(:marginTop);
        var marginLeft = options.get(:marginLeft);
        var paddingTop = options.get(:paddingTop);
        var paddingLeft = options.get(:paddingLeft);

        if (x == null) { x = dc.getWidth() / 2; }
        if (y == null) { y = 0; }

        if (font == null) { font = Graphics.FONT_SMALL; }
        if (color == null) { color = Graphics.COLOR_WHITE; }

        if (marginTop == null) { marginTop = 0; }
        if (marginLeft == null) { marginLeft = 0; }
        if (paddingTop == null) { paddingTop = 0; }
        if (paddingLeft == null) { paddingLeft = 0; }

        dc.setColor(
            color,
            Graphics.COLOR_TRANSPARENT
        );

        dc.drawText(
            x + marginLeft + paddingLeft,
            y + marginTop + paddingTop,
            font,
            value,
            Graphics.TEXT_JUSTIFY_CENTER |
            Graphics.TEXT_JUSTIFY_VCENTER
        );
    }
}
