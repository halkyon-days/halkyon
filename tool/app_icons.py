#!/usr/bin/env python3
"""Makes the apps' icons, one family (ADR 0031): each app's Lucide glyph on a white
square (TILE; D10, back from D8's dark one), fading from cobalt through the colours
APPS names, top left to bottom right across Lucide's 24-unit box, the stops evenly
spaced, at Lucide's stroke width (2), or, for Halkyon (Learn), the kingfisher in its
own colours on the same square (ADR 0045, D14; ADR 0031, D12), for Enhydra the sea
otter in its own (ADR 0031, D14), for Myrmex the ant in its own, as its designer cropped
it for an icon (ADR 0031, D16),
1024 x 1024 pixels (<app>/<flutter package>/assets/icon/<icon>); the launchers and
the launch screens round its corners themselves. Then, for each app:

- the snap's icon where the app has a snap (Halkyon's apps/halkyon/snap/gui/halkyon.png,
  Myrmex's apps/myrmex/snap/gui/myrmex.png, Enhydra's apps/enhydra/snap/gui/enhydra.png;
  512 x 512 pixels, the Snap Store's size), the icon with rounded corners, as other apps' tiles
  have (radius 142.222 of 512, about 28 %);
- through flutter_launcher_icons, configured in the app's pubspec: Android's adaptive
  icon with its monochrome layer, which themed icons tint (D9; for the kingfisher
  and the otter their own image, build/icons/adaptive.png, as large as Android's shapes
  keep, D13; the ant's is its icon, D16), and its
  older square one, iOS's with its dark and tinted variants (D9), macOS's (the rounded tile on
  Apple's grid, 824 of 1024 pixels) and Windows' (the rounded tile), from the images
  derived in the app's build/icons/, which git ignores;
- Windows' .ico once more, with every size Windows shows (16 to 256 pixels): the tool
  writes only the 256 one and leaves Windows to scale it down for its small views;
- the kingfisher for the app's launch screen (assets/icon/<app>_kingfisher.png,
  Taygete's the same; ADR 0031, D11; Enhydra's is the otter, enhydra_otter.png, the
  purchased drawing, tool/otter.svg, unchanged, without its wordmark, D14; Myrmex's the
  ant with its seeds, myrmex_ant.png, the purchased tool/ant.svg as drawn, D16): the
  commissioned drawing (tool/kingfisher.svg, unchanged), on transparency, cut to
  the bird; Halkyon's in its own colours (D12), the others' with its warm parts, orange and rust, in the
  last two of the app's colours and its accents in the second last, lifted, its
  cobalt every app's;
- the iOS project file as it was: the tool sets every build setting with
  ASSETCATALOG in its name to the icon set's name, Xcode's yes-or-no
  ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS too, which breaks the
  project (flutter_launcher_icons issue 634); the project names its icon set already.

The glyphs come from lucide-static at a pinned release (LUCIDE below), fetched from
jsDelivr, and are drawn by librsvg, as they have arcs and curves (bike's wheels).

Run from the repository's root with Python 3, Pillow, PyGObject with librsvg and
pycairo (Ubuntu's python3-pil, python3-gi, gir1.2-rsvg-2.0, python3-cairo), the apps'
dependencies fetched, naming the apps to draw, or none for all of them:

    python3 -I tool/app_icons.py taygete
"""

import hashlib
import math
import re
import subprocess
import sys
import urllib.request
from dataclasses import dataclass
from io import BytesIO
from pathlib import Path

import cairo
import gi

gi.require_version("Rsvg", "2.0")
from gi.repository import GLib, Rsvg  # noqa: E402 (after the version is required)
from PIL import Image, ImageDraw  # noqa: E402

LUCIDE = "1.50.0"
CDN = f"https://cdn.jsdelivr.net/npm/lucide-static@{LUCIDE}"

COBALT = "#3C57E5"
VIOLET = "#8E4FD6"
STRAWBERRY = "#EC3E7C"
CARROT = "#F78400"
PACIFIC = "#179FD9"
FERN = "#3CBB3A"
REEF = "#1DA583"
ENZIAN = "#5252CC"
PURPLE = "#8080FF"

# ADR 0031, D10: the tile is white again (D1), the gradient as APPS gives it. iOS's
# dark icon (D9) sits on iOS's own dark background, so there every stop is mixed this
# share towards white (D8's lift), keeping cobalt above 4.5 : 1 against it.
TILE = "#FFFFFF"
DARK_LIFT = 0.3


@dataclass(frozen=True)
class AppIcon:
    """An app's icon: where it goes, its glyph and its gradient's colours."""

    folder: str
    package: str
    icon: str
    glyph: str
    stops: tuple[str, ...]
    snap: str | None = None
    # Its icon is the kingfisher in its own colours, not the glyph (ADR 0045, D14).
    bird: bool = False
    # Its icon and its launch screen are the sea otter in its own colours, neither the
    # glyph nor the kingfisher (ADR 0031, D14).
    otter: bool = False
    # Its icon and its launch screen are the ant in its own colours (ADR 0031, D16).
    ant: bool = False


# ADR 0031, D5: each from cobalt into its app's backdrop.
APPS = {
    "halkyon": AppIcon(
        "apps/halkyon",
        "halkyone_halkyon_flutter",
        "halkyon_icon.png",
        "graduation-cap",
        (COBALT, ENZIAN, PURPLE),
        snap="apps/halkyon/snap/gui/halkyon.png",
        bird=True,
    ),
    "myrmex": AppIcon(
        "apps/myrmex",
        "halkyone_myrmex_flutter",
        "myrmex_icon.png",
        "list-todo",
        (COBALT, VIOLET, STRAWBERRY),
        snap="apps/myrmex/snap/gui/myrmex.png",
        ant=True,
    ),
    "taygete": AppIcon(
        "apps/taygete",
        "halkyone_taygete_flutter",
        "taygete_icon.png",
        "dumbbell",
        (COBALT, VIOLET, STRAWBERRY, CARROT),
        snap="apps/taygete/snap/gui/taygete.png",
    ),
    "enhydra": AppIcon(
        "apps/enhydra",
        "halkyone_enhydra_flutter",
        "enhydra_icon.png",
        "sprout",
        (COBALT, PACIFIC, FERN),
        snap="apps/enhydra/snap/gui/enhydra.png",
        otter=True,
    ),
}

SIZE = 1024
# The 24-unit box Lucide draws in takes this share of the square, centred: well
# inside the circle Android's adaptive icons keep (66 %).
GLYPH = 0.6
# The corners the launch screen and launchers round to.
RADIUS = 142.222 / 512
SUPERSAMPLING = 4
SNAP_SIZE = 512
# Apple's grid: the tile is 824 of the icon's 1024 pixels, centred.
MACOS_CANVAS = 1024
MACOS_TILE = 824
WINDOWS_SIZES = [16, 20, 24, 32, 40, 48, 64, 128, 256]
KINGFISHER = Path("tool/kingfisher.svg")
# The launch screen shows it at 160 logical pixels: three times that.
KINGFISHER_SIZE = 480
# The square around the bird in the drawing's 512-unit box.
KINGFISHER_BOX = "86 89 340 340"
# On the tile the square around the bird takes this share of it, centred (ADR 0031,
# D13): the tile shows its whole square, and the beak stays clear of its rounded
# corner. 0.47 until 15 Nov 2026, as Android's adaptive icon still needed then.
BIRD = 0.62
# Android's adaptive icon (D13, amended 18 Nov 2026): a launcher may cut its layer to
# any shape keeping the middle 66 of its 108 dp, a circle of radius 33/108 (0.306).
# flutter_launcher_icons insets the foreground by 16 % on each side (its default), so
# the image takes 68 % of the layer, and that circle's radius is 0.449 of the image.
ANDROID_INSET = 0.16
ANDROID_SAFE_RADIUS = 33 / 108 / (1 - 2 * ANDROID_INSET)
# The bird, centred on its square, whose middle is its outline's (measured: 0.5005,
# 0.5022), reaches 0.652 of the square's width from there, with the beak; so a square
# of 0.689 of the image keeps it within that circle. 0.67 leaves the beak at 97 % of
# the radius, a hair for antialiasing and the tightest shapes (the developer's choice,
# 18 Nov 2026, of 0.54 centred lower until then).
ANDROID_BIRD = 0.67
OTTER = Path("tool/otter.svg")
# The square around the smallest circle holding the otter and its waves, in the
# drawing's units (D14): centred on their outline's box, 27 to 221 by 31 to 219
# (measured), from where they reach 100.28.
OTTER_BOX = "23.72 24.72 200.56 200.56"
# The wordmark beside it, and what is light on the otter (eye, ear, muzzle with the
# throat), cut out of its single-colour variants, by the classes of their paths.
OTTER_WORDMARK = range(14, 21)
OTTER_LIGHT = range(4, 7)
OTTER_PATHS = 23
# That square's share of the tile, and of Android's adaptive image: its circle at 97 %
# of the one every launcher keeps, as the kingfisher's beak (D13).
OTTER_SHARE = 0.78
ANDROID_OTTER = 0.87
ANT = Path("tool/ant.svg")
# The purchased drawing, unchanged (D16): its paths repeat their classes, so its hash
# says it is the one these boxes were measured on.
ANT_SHA256 = "6ea07560fb430b7ade9dc2cf3facdf02619d608a0789b0032eee8cdd56e2edc1"
# The square its designer cut the ant to for an icon (their PNG, matched to the
# drawing within a pixel of 200): head and thorax large, the abdomen running off the
# right edge, two of the three seeds. Android's adaptive icon shows it too, a round
# launcher trimming the left antenna's tip and the lower seed's edge: drawn out further,
# the third seed comes in cut by the edge. That seed, the drawing's 34th to 36th shapes,
# is left out of it, as the designer left it out of theirs.
ANT_CROP = "11.5 -107.8 837 837"
ANT_CROPPED_SEED = range(33, 36)
# The square around the whole drawing, ant and seeds, centred on its outline's box
# (51 to 949 by 44 to 956, measured), for the launch screen.
ANT_WHOLE = "44 44 912 912"
# The eye, cut out of the single-colour variants, or the face would be lost.
ANT_EYE = "5"
# Those variants are drawn this many times larger without antialiasing, then scaled
# down: antialiased, the seams between the drawing's shapes show through as hairlines.
ANT_MASK_SUPERSAMPLING = 4


def fetch(name: str) -> str:
    with urllib.request.urlopen(f"{CDN}/{name}", timeout=30) as response:
        return response.read().decode("utf-8")


def rgb(colour: str) -> tuple[float, float, float]:
    return tuple(int(colour[i : i + 2], 16) / 255 for i in (1, 3, 5))


def lifted(colour: str, lift: float) -> tuple[float, float, float]:
    """[colour] mixed [lift] towards white."""
    return tuple(c + (1 - c) * lift for c in rgb(colour))


def glyph_mask(glyph: str, svg: str) -> cairo.ImageSurface:
    """[glyph]'s strokes alone, SIZE pixels square, where every icon draws it."""
    if f"lucide-static v{LUCIDE}" not in svg:
        raise SystemExit(f"Not lucide-static {LUCIDE}'s {glyph}.")
    if 'viewBox="0 0 24 24"' not in svg or 'stroke-width="2"' not in svg:
        raise SystemExit(f"{glyph} isn't drawn in Lucide's 24 units at width 2.")
    handle = Rsvg.Handle.new_from_data(svg.replace("currentColor", "#000").encode())
    box = SIZE * GLYPH
    offset = (SIZE - box) / 2
    mask = cairo.ImageSurface(cairo.FORMAT_ARGB32, SIZE, SIZE)
    viewport = Rsvg.Rectangle()
    viewport.x, viewport.y, viewport.width, viewport.height = offset, offset, box, box
    try:
        handle.render_document(cairo.Context(mask), viewport)
    except GLib.Error as error:
        raise SystemExit(f"librsvg couldn't draw {glyph}: {error.message}")
    return mask


def gradient_of(stops: tuple[str, ...], lift: float = 0) -> cairo.LinearGradient:
    """The gradient of [stops], each mixed [lift] towards white, across the glyph's
    box, top left to bottom right."""
    box = SIZE * GLYPH
    offset = (SIZE - box) / 2
    gradient = cairo.LinearGradient(offset, offset, offset + box, offset + box)
    for i, colour in enumerate(stops):
        gradient.add_color_stop_rgb(i / (len(stops) - 1), *lifted(colour, lift))
    return gradient


def drawn(
    mask: cairo.ImageSurface,
    source: cairo.Pattern,
    background: tuple[float, float, float] | None,
) -> Image.Image:
    """The glyph's [mask] filled with [source], on [background] or, without one,
    on transparency."""
    surface = cairo.ImageSurface(
        cairo.FORMAT_ARGB32 if background is None else cairo.FORMAT_RGB24, SIZE, SIZE
    )
    context = cairo.Context(surface)
    if background is not None:
        context.set_source_rgb(*background)
        context.paint()
    context.set_source(source)
    context.mask_surface(mask)
    png = BytesIO()
    surface.write_to_png(png)
    png.seek(0)
    return Image.open(png).convert("RGB" if background is not None else "RGBA")


def icon(mask: cairo.ImageSurface, stops: tuple[str, ...]) -> Image.Image:
    """The glyph's [mask] on TILE in the gradient of [stops]."""
    return drawn(mask, gradient_of(stops), rgb(TILE))


def themed(
    mask: cairo.ImageSurface,
    stops: tuple[str, ...],
    own: cairo.ImageSurface | None = None,
    adaptive: cairo.ImageSurface | None = None,
) -> dict[str, Image.Image]:
    """The variants the systems colour themselves (ADR 0031, D9), by their file
    names in build/icons/: Android's monochrome layer (the glyph in white on
    transparency, which the launcher tints from the wallpaper), iOS's dark icon
    (the glyph in its gradient, lifted by DARK_LIFT, on transparency, which iOS sets
    on its own dark background) and iOS's tinted one (the glyph in white on black, a grayscale
    image iOS tints). For an animal, its shape in white, and on iOS's dark
    background the animal itself, in its [own] colours (ADR 0045, D14; ADR 0031, D14).
    Android's layer takes the [adaptive] icon's mask where it has one of its own (ADR
    0031, D13)."""
    white = cairo.SolidPattern(1, 1, 1)
    return {
        "monochrome.png": drawn(adaptive or mask, white, None),
        "ios_dark.png": image_of(own)
        if own is not None
        else drawn(mask, gradient_of(stops, DARK_LIFT), None),
        "ios_tinted.png": drawn(mask, white, (0, 0, 0)),
    }


def hex_of(colour: tuple[float, float, float]) -> str:
    return "#" + "".join(f"{round(c * 255):02x}" for c in colour)


def bird_surface(
    stops: tuple[str, ...] | None,
    size: int,
    offset: float,
    box: float,
    top: float | None = None,
) -> cairo.ImageSurface:
    """The kingfisher on transparency, [size] pixels square, the square around the
    bird drawn [box] pixels wide at [offset] from the left and [top] from the top
    ([offset] too without); in the colours of [stops] (D11), or in its own without."""
    svg = KINGFISHER.read_text(encoding="utf-8")
    tile = '<rect class="cls-1" x="19" y="19" width="474" height="474" rx="65.47"/>'
    if tile not in svg:
        raise SystemExit(f"{KINGFISHER} isn't the commissioned drawing.")
    # Its own white tile goes: the bird stands on the launch screen, or on TILE.
    svg = svg.replace(tile, "")
    svg = svg.replace('viewBox="0 0 512 512"', f'viewBox="{KINGFISHER_BOX}"')
    if stops is not None:
        end, between = stops[-1], stops[-2]
        for drawn_as, becomes in {
            "#f78400": end,
            "#c44800": between,
            "#5252cc": between,
            "#179fd9": hex_of(lifted(between, DARK_LIFT)),
        }.items():
            svg = svg.replace(drawn_as, becomes.lower())
    handle = Rsvg.Handle.new_from_data(svg.encode())
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    viewport = Rsvg.Rectangle()
    viewport.x, viewport.y = offset, offset if top is None else top
    viewport.width = viewport.height = box
    try:
        handle.render_document(cairo.Context(surface), viewport)
    except GLib.Error as error:
        raise SystemExit(f"librsvg couldn't draw the kingfisher: {error.message}")
    return surface


def otter_surface(
    size: int, share: float, classes: range | None = None
) -> cairo.ImageSurface:
    """The sea otter and its waves in their own colours on transparency, without the
    wordmark, [size] pixels square, their circle taking [share] of it, centred (D14);
    with [classes], the paths of those alone."""
    svg = OTTER.read_text(encoding="utf-8")
    paths = re.findall(r'<path class="cls-(\d+)" d="[^"]*"/>', svg)
    if paths != [str(i) for i in range(1, OTTER_PATHS + 1)]:
        raise SystemExit(f"{OTTER} isn't the purchased drawing.")
    svg = re.sub(
        r'<path class="cls-(\d+)" d="[^"]*"/>',
        lambda path: path.group()
        if int(path.group(1)) not in OTTER_WORDMARK
        and (classes is None or int(path.group(1)) in classes)
        else "",
        svg,
    ).replace('viewBox="0 0 800 250"', f'viewBox="{OTTER_BOX}"')
    handle = Rsvg.Handle.new_from_data(svg.encode())
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    viewport = Rsvg.Rectangle()
    viewport.x = viewport.y = size * (1 - share) / 2
    viewport.width = viewport.height = size * share
    try:
        handle.render_document(cairo.Context(surface), viewport)
    except GLib.Error as error:
        raise SystemExit(f"librsvg couldn't draw the otter: {error.message}")
    return surface


def otter_mask(share: float) -> cairo.ImageSurface:
    """The otter's shape for the variants of one colour (D9), what is light on it cut
    out, or its face would be lost (D14); its whiskers and the kelp over that again."""
    mask = otter_surface(SIZE, share, range(1, OTTER_LIGHT.start))
    context = cairo.Context(mask)
    context.set_operator(cairo.OPERATOR_DEST_OUT)
    context.set_source_surface(otter_surface(SIZE, share, OTTER_LIGHT))
    context.paint()
    context.set_operator(cairo.OPERATOR_OVER)
    context.set_source_surface(
        otter_surface(SIZE, share, range(OTTER_LIGHT.stop, OTTER_PATHS + 1))
    )
    context.paint()
    return mask


def ant_surface(
    size: int,
    box: str,
    classes: set[str] | None = None,
    left_out: range = range(0),
    crisp: bool = False,
) -> cairo.ImageSurface:
    """The ant and its seeds in their own colours on transparency, [size] pixels
    square, showing the drawing's square [box] (D16), but for the shapes [left_out]
    (by their place in it); with [classes], the shapes of those alone; [crisp],
    without antialiasing."""
    data = ANT.read_bytes()
    if hashlib.sha256(data).hexdigest() != ANT_SHA256:
        raise SystemExit(f"{ANT} isn't the purchased drawing.")
    shapes = iter(range(10_000))
    svg = re.sub(
        r'<(?:path|polygon) class="cls-(\d+)"[^>]*/>',
        lambda shape: shape.group()
        if next(shapes) not in left_out
        and (classes is None or shape.group(1) in classes)
        else "",
        data.decode("utf-8"),
    ).replace('viewBox="0 0 1000 1000"', f'viewBox="{box}"')
    if crisp:
        svg = svg.replace("</style>", "*{shape-rendering:crispEdges;}</style>", 1)
    handle = Rsvg.Handle.new_from_data(svg.encode())
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    viewport = Rsvg.Rectangle()
    viewport.x = viewport.y = 0
    viewport.width = viewport.height = size
    try:
        handle.render_document(cairo.Context(surface), viewport)
    except GLib.Error as error:
        raise SystemExit(f"librsvg couldn't draw the ant: {error.message}")
    return surface


def ant_icon() -> cairo.ImageSurface:
    """The ant as its designer cropped it for an icon, SIZE pixels square (D16)."""
    return ant_surface(SIZE, ANT_CROP, left_out=ANT_CROPPED_SEED)


def ant_mask() -> cairo.ImageSurface:
    """[ant_icon]'s shape for the variants of one colour (D9), its eye cut out
    (D16), without seams between its shapes."""
    large = SIZE * ANT_MASK_SUPERSAMPLING
    shape = ant_surface(large, ANT_CROP, left_out=ANT_CROPPED_SEED, crisp=True)
    context = cairo.Context(shape)
    context.set_operator(cairo.OPERATOR_DEST_OUT)
    context.set_source_surface(
        ant_surface(large, ANT_CROP, {ANT_EYE}, ANT_CROPPED_SEED, crisp=True)
    )
    context.paint()
    mask = cairo.ImageSurface(cairo.FORMAT_ARGB32, SIZE, SIZE)
    context = cairo.Context(mask)
    context.scale(1 / ANT_MASK_SUPERSAMPLING, 1 / ANT_MASK_SUPERSAMPLING)
    context.set_source_surface(shape)
    context.get_source().set_filter(cairo.FILTER_GOOD)
    context.paint()
    return mask


def kept_by_android(surface: cairo.ImageSurface, what: str) -> cairo.ImageSurface:
    """[surface], refused should any of it reach beyond the circle every launcher's
    shape keeps (ANDROID_SAFE_RADIUS)."""
    reach = farthest_reach(surface) / SIZE
    if reach > ANDROID_SAFE_RADIUS:
        raise SystemExit(
            f"Android's {what} reaches {reach:.3f} of its image from the middle, "
            f"beyond the {ANDROID_SAFE_RADIUS:.3f} every launcher keeps."
        )
    return surface


def image_of(surface: cairo.ImageSurface) -> Image.Image:
    out = BytesIO()
    surface.write_to_png(out)
    return Image.open(BytesIO(out.getvalue())).convert("RGBA")


def kingfisher(stops: tuple[str, ...] | None) -> Image.Image:
    """The kingfisher for a launch screen, KINGFISHER_SIZE square, in the colours of
    [stops] (D11), or in its own without (D12)."""
    return image_of(bird_surface(stops, KINGFISHER_SIZE, 0, KINGFISHER_SIZE))


def bird_mask() -> cairo.ImageSurface:
    """The kingfisher in its own colours, SIZE pixels square, where a glyph stands
    on an icon (ADR 0045, D14): its shape is the themed variants' mask."""
    box = SIZE * BIRD
    return bird_surface(None, SIZE, (SIZE - box) / 2, box)


def android_bird_mask() -> cairo.ImageSurface:
    """The kingfisher as [bird_mask] draws it, but for Android's adaptive icon:
    ANDROID_BIRD wide and centred (ADR 0031, D13), refused should any of it reach
    beyond the circle every launcher's shape keeps (ANDROID_SAFE_RADIUS)."""
    box = SIZE * ANDROID_BIRD
    return kept_by_android(
        bird_surface(None, SIZE, (SIZE - box) / 2, box), "kingfisher"
    )


# Cairo's ARGB32 keeps each pixel as a native 32-bit word, alpha its highest byte.
ALPHA_BYTE = 3 if sys.byteorder == "little" else 0


def farthest_reach(surface: cairo.ImageSurface) -> float:
    """How far from [surface]'s middle, in pixels, anything of it is drawn."""
    surface.flush()
    size, stride, data = surface.get_width(), surface.get_stride(), surface.get_data()
    middle = size / 2
    reach = 0.0
    for y in range(size):
        row = y * stride
        for x in range(size):
            if data[row + x * 4 + ALPHA_BYTE]:
                reach = max(reach, math.hypot(x + 0.5 - middle, y + 0.5 - middle))
    return reach


def rounded(source: Image.Image, size: int) -> Image.Image:
    """[source] at [size] pixels, its corners rounded off to transparency."""
    picture = source.convert("RGBA").resize((size, size), Image.LANCZOS)
    large = size * SUPERSAMPLING
    mask = Image.new("L", (large, large), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, large - 1, large - 1), radius=RADIUS * large, fill=255
    )
    picture.putalpha(mask.resize((size, size), Image.LANCZOS))
    return picture


def make(app: AppIcon) -> None:
    package = Path(app.folder) / app.package
    own = None
    if app.bird:
        mask = own = bird_mask()
        adaptive = adaptive_mask = android_bird_mask()
    elif app.otter:
        own, mask = otter_surface(SIZE, OTTER_SHARE), otter_mask(OTTER_SHARE)
        adaptive = kept_by_android(otter_surface(SIZE, ANDROID_OTTER), "otter")
        adaptive_mask = otter_mask(ANDROID_OTTER)
    elif app.ant:
        own, mask = ant_icon(), ant_mask()
        adaptive, adaptive_mask = own, mask
    else:
        adaptive = adaptive_mask = None
        mask = glyph_mask(app.glyph, fetch(f"icons/{app.glyph}.svg"))
        source = icon(mask, app.stops)
    if own is not None:
        source = drawn(own, cairo.SurfacePattern(own), rgb(TILE))
    path = package / "assets/icon" / app.icon
    path.parent.mkdir(parents=True, exist_ok=True)
    source.save(path, optimize=True)
    print(f"Wrote {path}.")
    if app.otter:
        emblem = package / "assets/icon" / app.icon.replace("_icon.png", "_otter.png")
        image_of(otter_surface(KINGFISHER_SIZE, 1)).save(emblem, optimize=True)
    elif app.ant:
        emblem = package / "assets/icon" / app.icon.replace("_icon.png", "_ant.png")
        image_of(ant_surface(KINGFISHER_SIZE, ANT_WHOLE)).save(emblem, optimize=True)
    else:
        emblem = (
            package / "assets/icon" / app.icon.replace("_icon.png", "_kingfisher.png")
        )
        kingfisher(None if app.bird else app.stops).save(emblem, optimize=True)
    print(f"Wrote {emblem}.")
    if app.snap:
        rounded(source, SNAP_SIZE).save(app.snap, optimize=True)
        print(f"Wrote {app.snap}.")

    derived = package / "build/icons"
    derived.mkdir(parents=True, exist_ok=True)
    rounded(source, 1024).save(derived / "rounded.png")
    macos = Image.new("RGBA", (MACOS_CANVAS, MACOS_CANVAS), (0, 0, 0, 0))
    margin = (MACOS_CANVAS - MACOS_TILE) // 2
    macos.alpha_composite(rounded(source, MACOS_TILE), (margin, margin))
    macos.save(derived / "macos.png")
    if adaptive is not None:
        # Android's adaptive icon, the animal on white as on the tile (D13, D14, D16).
        drawn(adaptive, cairo.SurfacePattern(adaptive), rgb(TILE)).save(
            derived / "adaptive.png"
        )
    for name, picture in themed(mask, app.stops, own, adaptive_mask).items():
        picture.save(derived / name)

    ios_project = package / "ios/Runner.xcodeproj/project.pbxproj"
    kept = ios_project.read_bytes()
    subprocess.run(["dart", "run", "flutter_launcher_icons"], cwd=package, check=True)
    ios_project.write_bytes(kept)

    windows_icon = package / "windows/runner/resources/app_icon.ico"
    rounded(source, 256).save(
        windows_icon, format="ICO", sizes=[(size, size) for size in WINDOWS_SIZES]
    )
    print(f"Wrote {windows_icon} with {len(WINDOWS_SIZES)} sizes.")


def main() -> None:
    names = sys.argv[1:] or list(APPS)
    unknown = [name for name in names if name not in APPS]
    if unknown:
        raise SystemExit(f"No icon for {', '.join(unknown)}: {', '.join(APPS)}.")
    if not Path("tool/app_icons.py").is_file():
        raise SystemExit("Run this from the repository's root.")
    for name in names:
        make(APPS[name])


if __name__ == "__main__":
    main()
