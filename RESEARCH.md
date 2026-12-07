# UI Research — TSun Controller v1.1.0-beta.1 redesign

Studied 2026-12-07 (web) before rebuilding. Sources consulted:

- **Material 3 Expressive** (Google, 2025) — appmama.app breakdown of the Compose
  1.5.0 release + the M3E design-skill repo (github.com/dinoy-raj/material-3-expressive-skill):
  emphasis through size/shape/colour, pill-shaped pressables, XL corner scale
  (cards/sheets = shape-xl 28dp), selected segments morph to full pills,
  floating toolbars/docks replace flat bars, springy overshoot motion,
  wavy/emphasised progress, haptics follow the interaction.
- **Bento-grid fintech dashboards** — Aether Finance Flutter UI kit
  (getly.store) and the bento-ui style reference (skillleaderboard.com):
  strict modular grid, consistent gaps, one focus per compartment, varied card
  spans, big bold numbers, off-white page so compartments pop.
- **Glassmorphism done in layers** — open-source Flutter glass kits
  (FitLife Pro / ShopWave, bluetouch.dev; liquid_morph_ui on pub.dev):
  gradient-mesh page background + translucent cards + 1px light border +
  soft tinted shadow, frosted bottom navigation, shimmer placeholders,
  fl_chart charts, bundled Google Font (Plus Jakarta Sans).
- **Floating glass dock** pattern (M3E floating toolbar + iOS-style liquid
  glass tab bars in the kits above): blurred translucent bar floating above
  the page edge, sliding/expanding selected pill, specular top border.

## Patterns adopted (5)

1. **M3 Expressive shapes & emphasis** — 28dp card radius, full-pill buttons /
   chips / search, selected chip morphs to a filled pill, one hero number per
   screen (huge display type for "Likes today").
2. **Bento stats grid** — Overview is a bento layout: one wide hero tile
   (Likes today, animated count-up, delta vs yesterday-style sub), paired
   half tiles, consistent 12dp gaps, single focus per tile.
3. **Floating glass pill dock** — bottom navigation is a floating,
   backdrop-blurred pill dock with an expanding gradient selected pill
   (Pastel) / hard ink pill (Mono); page content scrolls under it.
4. **Layered glass, two brand modes** — Pastel: mesh gradient + translucent
   white cards + white hairline + tinted soft shadow. Mono: paper background,
   white cards, 1.5px ink borders, square-ish corners, hard offset shadows —
   same layout, same components, token-driven.
5. **Motion & state craft** — animated count-up numbers, fl_chart gradient
   bars with touch tooltips, skeleton shimmer loading everywhere, staggered
   list entrances, Hero avatar transitions, press-scale + haptic feedback on
   key actions, AnimatedSwitcher on tab/theme changes, bottom-sheet results
   and forms instead of raw pushed pages where it fits.

Fonts: Plus Jakarta Sans (400/500/600/700/800) bundled in assets/fonts —
no runtime network fetch, works fully offline.
