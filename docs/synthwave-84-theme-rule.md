---
name: synthwave-84-theme
description: Apply the SynthWave 84 visual language to Flutter or editor-inspired UI: deep purple-black surfaces, neon pink/cyan/mint accents, warm orange strings/highlights, and bright white text on layered dark backgrounds.
---

# SynthWave 84 Theme Rule

## Intent

Use a **dark neon retro-futurist** look built from layered purple-black surfaces and selective high-energy accents. Keep most of the screen dark and calm, then use neon colors only for semantic emphasis, active state, syntax signal, or focus.

## Core Palette

### Surfaces
- **Depth 0 / app chrome:** `#171520`
- **Depth 1 / sidebars, status, title areas:** `#241b2f`
- **Depth 2 / main editor or primary canvas:** `#262335`
- **Depth 3 / elevated panels, inputs, badges:** `#2a2139`
- **Depth 4 / menus, debug bars, hover overlays:** `#463465`
- **Structural border / frame glow:** `#495495`

### Text
- **Primary text:** `#ffffff`
- **Muted text:** white with alpha (`#ffffff99`, `#ffffff80`, `#ffffff73`)
- **Soft prose / utility text:** `#b6b1b1` to `#b6b1b1cc`
- **Comment text:** `#848bbd` with italic style

### Accent Roles
- **Primary neon pink / magenta:** `#ff7edb`
- **Warm coral / orange accent:** `#f97e72`
- **Electric cyan:** `#36f9f6` or `#03edf9`
- **Mint green / success:** `#72f1b8`
- **Signal yellow / keywords:** `#fede5d`
- **Error red:** `#fe4450`
- **Lavender secondary highlight:** `#b893ce`

## Visual Hierarchy Rules

1. **Keep 80-90% of the interface dark.** Most surfaces should be built from `#171520`, `#241b2f`, `#262335`, and `#2a2139`.
2. **Reserve neon for meaning.** Use pink, cyan, mint, yellow, coral, and red for only these cases:
   - current focus
   - active item
   - syntax meaning
   - warning / success / error
   - high-value call to action
3. **Prefer layered depth over flat contrast.** When a section must stand out, move it one surface layer up rather than jumping straight to a bright fill.
4. **Use translucent overlays for hover and selection.** Prefer white- or purple-tinted alpha overlays such as `#ffffff20`, `#34294f66`, or `#37294d99` instead of opaque fills.
5. **Bright accents should be small and sharp.** Borders, cursors, highlights, indicators, and short labels should carry the neon energy, not large blocks of background.

## Semantic Color Mapping

### UI states
- **Focus ring / active border:** neon pink `#ff7edb` or structural lavender `#495495`
- **Primary action / progress / prominent button:** warm coral `#f97e72`
- **Hover state:** translucent violet overlay such as `#34294f66` or `#37294d99`
- **Selection state:** translucent white `#ffffff20`
- **Success / added / positive:** mint `#72f1b8`
- **Warning / caution / attention:** signal yellow `#fede5d`
- **Error / destructive / deleted:** red `#fe4450`
- **Modified / secondary change state:** lavender `#b893ce`

### Text emphasis
- **Default headings:** neon pink `#ff7edb`
- **Interactive links / active text cues:** coral `#f97e72` and neon pink `#ff7edb`
- **Code-like functions / interactive technical affordances:** electric cyan `#36f9f6`
- **Type or entity emphasis:** error red `#fe4450`
- **Structured data keys / variables / properties:** neon pink `#ff7edb`

## Syntax / Token Pattern

When applying SynthWave 84 to code, logs, or structured text, follow this semantic rhythm:

- **Comments:** `#848bbd`, italic
- **Strings:** `#ff8b39`
- **Variables / properties:** `#ff7edb`
- **Language variables / special reserved variables:** `#fe4450`, bold
- **Parameters:** italic, and use mint for language-specific parameter emphasis where the source theme does so
- **Keywords / operators / storage:** `#fede5d`
- **Constants / numbers / booleans / regex:** `#f97e72`
- **Functions / call sites / support functions:** `#36f9f6`
- **HTML/XML tags and CSS properties:** `#72f1b8`
- **Class / type / entity names:** `#fe4450`
- **Template delimiters / embedded punctuation:** mint or yellow depending on structural importance
- **Markdown headings and list bullets:** `#ff7edb`
- **Markdown quotes and calm secondary prose:** muted gray-lilac tones

## Component Pattern

### App shell
- Background should start at `#171520` or `#241b2f`.
- Navigation rails, sidebars, title bars, and status bars should sit on `#241b2f`.
- The central content surface should usually be `#262335`.

### Panels and inputs
- Inputs, dropdowns, badges, and compact widgets should use `#2a2139`.
- Menus, debug bars, or temporary tools can step up to `#463465`.
- Borders should be subtle, usually `#495495`, with active/focus transitions moving toward pink.

### Interactive feedback
- Cursor, progress, prominent buttons, and active tab emphasis should lean warm coral `#f97e72`.
- Selection should remain translucent.
- Hover should look like a tinted glow, not a hard fill.

### Diffs, logs, and status
- **Added:** mint green
- **Modified:** lavender
- **Deleted / failures:** red
- **Terminal cursor:** cyan foreground on dark background

## Flutter Mapping Pattern

Use this mapping when translating the theme into `ThemeData` or a custom design system:

- `scaffoldBackgroundColor` -> `#171520` or `#262335`
- `canvasColor` -> `#241b2f`
- `cardColor` / elevated container -> `#2a2139`
- `dividerColor` / outline -> `#495495`
- `primaryColor` -> `#ff7edb` or `#f97e72` depending on whether the action should feel neon or warm
- `colorScheme.secondary` -> `#03edf9`
- `colorScheme.tertiary` -> `#72f1b8`
- `errorColor` -> `#fe4450`
- `textTheme.bodyLarge/bodyMedium` -> white or white with alpha
- `focusColor` -> translucent pink or violet glow
- `hoverColor` -> translucent purple overlay
- `selectionColor` -> `#ffffff20`

## Do
- Use dark layered purples as the foundation.
- Keep neon accents crisp, sparse, and meaningful.
- Use white text for readability, then tint secondary text with alpha.
- Use mint, coral, and red for clear state feedback.
- Let pink and cyan carry the signature SynthWave identity.

## Avoid
- Do not use large full-screen neon backgrounds.
- Do not replace all text with accent colors.
- Do not flatten the palette into one dark color; the theme depends on depth between surfaces.
- Do not use low-contrast purple text on purple backgrounds.
- Do not use too many accent colors at equal visual weight in the same component.

## Reference Swatches

```text
Base 0   #171520
Base 1   #241b2f
Base 2   #262335
Base 3   #2a2139
Border   #495495
Pink     #ff7edb
Coral    #f97e72
Cyan     #03edf9
Mint     #72f1b8
Yellow   #fede5d
Red      #fe4450
Lavender #b893ce
```
