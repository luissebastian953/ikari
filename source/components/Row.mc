import Toybox.Graphics;
import Toybox.Lang;

// Draws texts in different fonts side by side on one line.
// The row is centered on :x, and every item is centered vertically on :y.
// Items: {:text, :font, :color}. Options: :x (default screen center), :y, :gap (pixels between items).
module Row {

    function draw(
        dc as Graphics.Dc,
        items as Array<Dictionary>,
        options as Dictionary
    ) as Void {

        var x = options.get(:x) as Number?;
        var y = options.get(:y) as Number?;
        var gap = options.get(:gap) as Number?;

        if (x == null) { x = dc.getWidth() / 2; }
        if (y == null) { y = 0; }
        if (gap == null) { gap = 0; }

        var widths = [] as Array<Number>;
        var total = gap * (items.size() - 1);

        for (var i = 0; i < items.size(); i++) {
            var item = items[i];
            var width = dc.getTextWidthInPixels(
                item.get(:text) as String,
                item.get(:font) as Graphics.FontType
            );

            widths.add(width);
            total += width;
        }

        var left = x - total / 2;

        for (var i = 0; i < items.size(); i++) {
            var item = items[i];

            Text.draw(dc, item.get(:text) as String, {
                :x => left + widths[i] / 2,
                :y => y,
                :font => item.get(:font),
                :color => item.get(:color)
            });

            left += widths[i] + gap;
        }
    }
}
