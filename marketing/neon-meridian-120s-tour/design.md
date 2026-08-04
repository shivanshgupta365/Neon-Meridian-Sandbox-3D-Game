# Neon Meridian Tour Design

## Concept

An original 1990s coastal crime-fantasy atlas: elegant dark cartography, warm
sunset geometry, and technical navigation marks reveal a lived-in open world.

## Palette

- `#061522` midnight ground
- `#071833` deep coastal navy
- `#102b43` structural blue
- `#f6f4e7` paper-light text
- `#ff705d` coral sun / high-priority action
- `#0ae0df` cyan water / travel routes
- `#75d8ff` airport / air travel accent
- `#f6c65b` road light / mission accent
- `#c6e1e0` secondary readable text

## Type

- Display: `League Gothic`, 400.
- Operational labels: `Space Mono`, 700.
- Do not use generic UI typography, text gradients, or pure black/white.

## Composition

- Landscape `1920x1080`; text is large, edge anchored, and readable at a
  distance.
- Every frame has a navy background, a ghost map/grid layer, a coral or cyan
  focal accent, and a separate data/wayfinding detail layer.
- Corners are squared or softly rounded at `8px`; shadows are replaced by
  restrained cyan/coral glows.

## Motion

- Title/segment arrivals: `waterfall-entry`.
- Atlas flight: `3d-camera-flight` grammar with one camera-state writer.
- Landmark lines: `svg-path-draw`.
- Hero presence: `ambient-glow-bloom` below the hero, never above it.
- Scene changes: `scale-swap-transition` style shrink/pop handoffs.

## Avoid

- No direct references to GTA, Vice City, proprietary map shapes, copied logos,
  copied story beats, copyrighted music, or fake gameplay capture.
- No default card-grid layout, all-centered composition, or purple-on-black
  treatment.
