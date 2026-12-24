{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  config: {
    // Nothing is fetched from another host. For a character that the typeface does not have, the engine would ask Google for a font that has it.
    // Emoji and the scripts that many people in Dubai write are in web/fonts (tool/assets/web_fonts.py); anything else is an empty box.
    fontFallbackBaseUrl: '/fonts/',
  },
});
