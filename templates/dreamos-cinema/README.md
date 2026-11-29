# DreamOS Cinema

![Sanitized DreamOS Cinema home preview](preview-home.png)

A DreamOS-derived Android TV home screen with a dark cinematic forest wallpaper and a six-slot app dock. It
has no Continue Watching or recommendation cards. The reference-style header shows the clock and date, optional
city weather, and compact Wi-Fi, brightness, Settings, and tune icons. The brightness icon opens the TCL
brightness slider directly on supported RT2851 firmware. That shortcut is vendor-specific;
verify or adapt it before using the template on another TV brand. The template removes the DreamOS wordmark,
dock title, cinematic app-art shelf, startup splash, and full-screen ambient glow. The dock uses cached translucent
blue-gray glass with a soft top reflection. Flat black tiles carry crisp monochrome white app marks above
each app name. A clear gap keeps lower app rows out of the initial dock view; they scroll into view with Down.
Focused movement remains non-bouncy, and a short generated swoosh plays for all four D-pad directions, including
launcher menus.
Opening an app or the PS5/HDMI 1 input uses a restrained 180 ms fade and 1.5% scale transition; reduced-motion
mode disables it. The header clock updates on minute boundaries and immediately after system time changes.

The dock order is Netflix, YouTube, Prime Video, HBO Max, Spotify, and a PlayStation 5 shortcut to HDMI 1. Its
near-black tiles use reference-like proportions; the lighter liquid-glass surface and restrained edge highlight
stay behind the tile row. An existing saved layout is migrated once to this configured dock order while keeping
the saved order of non-dock apps; manual reordering remains available afterward.
The dock has compact 166×90 dp design tiles, rounded 28 dp glass-panel end caps, a subdued glass sheen, and a
thin low-glow focus rim. Tiles remain flat black with white brand marks.
The dock is centered inside a narrowed grid content area to match the supplied 1280×720 design reference (about
70% of screen width); its tile row begins at 411 dp from the top in the 960 dp design coordinate space. A 40 dp
clipped bottom inset prevents the next app row from peeking into view.
Pressing Down switches to a compact, multirow app grid and hides the dock glass; pressing Up returns to the parked
dock. The focus plate follows the selected app after that transition.
The five streaming app package IDs are example defaults; override the dock list for the apps installed on your
TV. The HDMI shortcut selects HDMI 1 only when the TV input manager reports an unambiguous matching port;
otherwise it opens the normal input chooser. TCL Settings is pinned first below the dock with a black Android TV
robot-and-screen icon on a light tile.
The PS5 tile uses a white PlayStation mark. No installed app is hidden, disabled, or uninstalled by this template.
The TCL profile's Live TV package is set to `com.tcl.tv`.

`assets/res/drawable-nodpi/home_wallpaper.jpg` is the generated 1920x1080 moonlit pine-forest-and-lake wallpaper.
The paired `home_wallpaper_blur.jpg` is its static blurred twin, used by the DreamOS design when the app grid is
scrolled into view; no live blur is required. Both images keep low-detail space behind the clock and dock.

Weather is off by default. To enable it, set `show_weather=true` and `weather_city` to a city name when building.
The launcher geocodes that city and reads current conditions from Open-Meteo, at most every 30 minutes; it never
reads the TV's device location. The selected city is sent to Open-Meteo to resolve coordinates.
Netflix, YouTube, PlayStation, Spotify, and HBO Max mark paths come from Simple Icons (CC0; trademarks remain
with their owners). The Prime Video wordmark is shown in white on its black tile; Amazon retains its trademark.
The Android robot path comes from Simple Icons; the surrounding
TV-and-gear treatment combines that path with local vector artwork. The code patch is inherited from DreamOS at cleanyourtv commit
`687b5ee`. The font remains Inter Tight (SIL OFL 1.1), and the top Settings glyph remains Lucide (ISC).
`generate_move_swoosh.py` creates a 260 ms mono PCM source;
FFmpeg encodes the bundled OGG with a 20 ms tail fade. The encoded file measures -17.8 dBFS peak and -32.2 dB
mean. Startup and select sounds are intentionally not played.
