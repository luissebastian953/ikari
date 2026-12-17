import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// The imported bitmap fonts are ASCII only, so Japanese text uses the watch's built-in Kosugi.
module Kosugi {

    function isNeeded() as Boolean {
        return System.getDeviceSettings().systemLanguage == System.LANGUAGE_JPN;
    }

    // Scalable Kosugi (kana and kanji) at a pixel size, or the fallback on watches without scalable fonts.
    function font(size as Number, fallback as Graphics.FontType) as Graphics.FontType {
        var vector = Graphics.getVectorFont({:face => "KosugiRegular", :size => size});

        return vector != null ? vector : fallback;
    }
}
