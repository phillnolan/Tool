# Flutter Infinite Canvas Blueprint

## Goal

Build an **infinite canvas** in Flutter that can handle **hundreds or thousands of nodes/edges** with smooth pan, zoom, selection, and editing behavior, similar to draw.io.

This document is written as an **implementation-first guide** for an agent or engineer. It focuses on the techniques that matter most for performance and on how to apply them in a Flutter project.

---

## The Core Idea

Do **not** render the entire world.

An infinite canvas stays fast because it only:

1. **computes what is visible**, and
2. **renders what is visible**.

Everything else is a supporting optimization.

If you remember only one rule, remember this:

> **Viewport culling is the foundation.**

---

## Performance Principles

### 1. Keep a world model separate from the widget tree

Store the full canvas state in a document/model layer:

- nodes
- edges
- z-order
- selection
- viewport/camera
- bounds
- metadata

Do not make the widget tree the source of truth for the canvas.

The widget tree should be a **projection of the currently visible scene**, not the scene itself.

### 2. Render only what intersects the viewport

At any moment, the user sees only a small part of the full canvas.

For every frame or camera update:

- compute the current visible world rectangle
- query visible nodes/edges from the data model
- paint/build only those items

This is the single biggest optimization.

### 3. Use `CustomPainter` for bulk rendering

If you have many simple visual elements, do not turn each one into a heavy widget.

Use `CustomPainter` for:

- node shells
- edge paths
- background grid
- connectors
- selection rectangles
- alignment guides

Use normal widgets only for elements that truly benefit from being widgets, such as:

- inline text editing
- menus
- drag handles
- overlays
- tooltips
- context panels

### 4. Split rendering into layers

Use separate layers for different repaint behavior.

Recommended layers:

- **background layer**: grid, canvas background
- **static scene layer**: most nodes and edges
- **interactive layer**: hover, selection, drag previews, guides
- **overlay layer**: menus, tooltips, editors, minimap

This makes repaint isolation much easier.

### 5. Reduce detail when zoomed out

At low zoom, users do not need all details.

Use **level of detail (LOD)**:

- far zoom: draw only colored blocks and simple edge lines
- mid zoom: add icons and primary labels
- near zoom: add text, badges, shadows, secondary labels, handles

This cuts paint cost dramatically.

### 6. Avoid expensive effects on large batches

Avoid doing these for every node when the scene is large:

- large shadows
- blur filters
- complex clipping
- opacity groups on entire layers
- repeated saveLayer-like behavior

Use expensive effects only:

- on selected nodes
- on hovered nodes
- when zoom level is high enough

### 7. Keep expensive computation off the UI isolate

Move heavy work to a background isolate when needed:

- import/parsing of large diagrams
- auto-layout
- edge routing
- rebuilding spatial indexes for large datasets
- thumbnail/export generation

Pan/zoom/drag interactions must stay on the main UI isolate and remain lightweight.

### 8. Optimize hit-testing with spatial indexing

Do not scan all nodes for every tap, drag, or hover.

Use a spatial index such as:

- quadtree
- R-tree
- grid bucketing

Use it for:

- viewport culling
- hit-testing
- selection box queries
- nearest-element lookup

---

## Recommended Flutter Building Blocks

### `InteractiveViewer.builder`

Use this as the base interaction surface for:

- pan
- zoom
- transformation tracking
- visible-region-aware building

Why:

- it is designed for large interactive surfaces
- the `builder` variant lets you create content on demand based on the visible region
- it works well with a world/viewport architecture

### `TransformationController`

Use this to manage camera transform:

- current translation
- current scale
- conversion between screen coordinates and scene coordinates

Use it for:

- pointer-to-world coordinate conversion
- selection logic
- centering on nodes
- zoom-to-fit

### `CustomPainter`

Use `CustomPainter` for anything repeated many times.

Good candidates:

- node rectangles/cards
- edge strokes
- arrow heads
- minimap
- grid
- snapping guides

### `RepaintBoundary`

Use it selectively.

Good use cases:

- minimap
- static background grid
- scene layers that repaint independently
- expensive overlays that change rarely

Do **not** blindly wrap every node in `RepaintBoundary`. That usually adds complexity without solving the real bottleneck.

---

## Recommended Architecture in a Flutter Project

```text
lib/features/canvas/
  model/
    canvas_document.dart
    node_model.dart
    edge_model.dart
    viewport_model.dart
    spatial_index.dart
  controller/
    canvas_controller.dart
    camera_controller.dart
    selection_controller.dart
  ui/
    infinite_canvas.dart
    painters/
      grid_painter.dart
      edge_painter.dart
      node_painter.dart
      selection_painter.dart
    overlays/
      node_editor_overlay.dart
      context_menu_overlay.dart
      minimap_overlay.dart
```

### Responsibilities

#### `canvas_document.dart`
Holds the canonical world state:

- all nodes
- all edges
- ids and relationships
- bounds
- z-order

#### `spatial_index.dart`
Supports fast queries:

- visible items in viewport
- hit-testing candidates
- marquee selection candidates

#### `camera_controller.dart`
Handles viewport/camera operations:

- current transform
- zoom-to-fit
- center on node
- screen-to-world coordinate conversion

#### `canvas_controller.dart`
Coordinates actions:

- create node
- move node
- connect nodes
- delete node
- duplicate selection
- update edge routing

#### `infinite_canvas.dart`
Builds the actual canvas UI:

- owns `InteractiveViewer.builder`
- gets visible items
- composes painters and overlays

---

## Rendering Strategy

### Strategy A: Batch paint most of the scene

Recommended for large diagrams.

Use one or a few painters for:

- all visible nodes
- all visible edges
- all background visuals

Then use small widget overlays only for items being actively edited.

This is usually the best balance for a diagram editor.

### Strategy B: Hybrid rendering

Use widgets for rich interactive nodes, but only for visible nodes.

Rules:

- still do viewport culling first
- still batch-paint edges and background
- use widgets only for visible nodes with rich content
- degrade to painter-only shells when zoomed out

This is useful if nodes contain interactive controls or text fields.

---

## Viewport Culling Flow

Every time the camera changes:

1. Read the current transform from `TransformationController`
2. Convert screen corners into world coordinates
3. Build a world-space viewport rectangle
4. Query the spatial index for nodes/edges intersecting that rectangle
5. Paint/build only the result set

Pseudo-flow:

```dart
final Rect visibleWorldRect = cameraController.visibleWorldRect(
  screenSize: size,
  transform: transformationController.value,
);

final visibleNodes = spatialIndex.queryNodes(visibleWorldRect);
final visibleEdges = spatialIndex.queryEdges(visibleWorldRect);
```

This query should be cheap enough to run frequently.

---

## Level of Detail Rules

Define explicit zoom thresholds.

Example:

### Zoom < 0.35
Render:

- node background block
- node border
- simple edge line

Do not render:

- labels
- icons
- shadows
- handles
- secondary badges

### Zoom 0.35 to 0.7
Render:

- node background block
- border
- icon
- main edge line
- optional short title

Do not render:

- long labels
- metadata
- shadows
- detailed badges

### Zoom > 0.7
Render:

- full node title
- icon
- badges
- status indicators
- port labels if needed

### Zoom > 1.2
Render:

- shadows
- gradients
- secondary text
- helper affordances
- fine handles and small controls

Do not leave LOD behavior implicit. Define it as a policy.

---

## Edge Rendering Strategy

Edges often become the first big bottleneck.

### Recommended rules

- batch-paint all visible edges in one painter when possible
- simplify edge paths when zoomed out
- cache routed edge geometry if the nodes are not moving
- reroute only edges affected by a local node move
- avoid recomputing every edge after every tiny interaction

### Good practice

Keep edge geometry separate from edge metadata.

Example split:

- `EdgeModel`: ids, source/target, styling
- `EdgePathCache`: cached polyline/bezier path for current node positions

---

## Hit-Testing Strategy

### Fast path

Use the spatial index first to find candidates near the pointer.

### Exact path

Then do exact shape testing only on those candidates.

For example:

1. pointer moves
2. query nearby items in world space
3. test only 5–20 candidates precisely
4. pick top-most hit by z-order

Do not hit-test thousands of items on every pointer event.

---

## Interaction Design Rules

### Dragging

While dragging:

- update only the affected node and connected edges
- do not rebuild unrelated scene state
- defer expensive recomputation until drag end if possible

### Marquee selection

For selection rectangles:

- convert drag box into world coordinates
- query spatial index for intersecting items
- evaluate exact intersection only for candidates

### Zooming

When zoom changes:

- recompute visible item set
- recompute LOD level
- avoid redoing expensive document-wide layout

### Editing

If a node enters text-edit mode:

- keep the main node rendering cheap
- place the text editor as an overlay widget on top of the canvas

---

## State Management Guidance

If the project uses Riverpod, keep state separated like this:

### Document state
Contains:

- nodes
- edges
- selection
- relationships

This changes less often than pointer hover state.

### Camera state
Contains:

- translation
- zoom
- viewport rect

### Interaction state
Contains:

- drag state
- lasso state
- hover target
- active handle
- guide lines

Do not put all canvas concerns into one giant mutable object if you want predictable rebuild behavior.

---

## Profiling Checklist

Measure these interactions in Flutter DevTools Performance:

- pan on a dense canvas
- zoom in/out repeatedly
- drag a node with many connected edges
- selection box over a dense area
- opening and closing node editor overlays
- importing a large diagram

Watch for:

- frame time spikes
- repeated full-scene repaint
- layout thrashing
- expensive painting at low zoom
- unnecessary rebuilds caused by state changes

Target:

- smooth interaction at 60 FPS or better
- stable frame times during pan/zoom

---

## Practical Rules for an Agent

### Always do

- use viewport culling
- use a world model separate from the widget tree
- batch-paint repeated visuals with `CustomPainter`
- use LOD based on zoom
- separate static, interactive, and overlay layers
- use spatial indexing for visibility and hit-testing
- move heavy compute to isolates when needed
- profile with DevTools before claiming it is optimized

### Never do

- render the entire diagram at once
- make every node a heavy widget by default
- recalculate all edges for every minor interaction
- use arbitrary delays or frame hacks to hide slowness
- assume `RepaintBoundary` alone solves large-scene performance
- add blur/shadow/opacity effects to thousands of items at every zoom level

---

## Minimum Viable Implementation Plan

If starting from scratch, implement in this order:

### Phase 1: Camera and viewport
- create `InteractiveViewer.builder`
- add `TransformationController`
- implement screen-to-world conversion
- compute visible world rectangle

### Phase 2: Visible scene query
- implement a basic spatial index
- query visible nodes by viewport
- render only visible nodes

### Phase 3: Batch rendering
- add `CustomPainter` for nodes
- add `CustomPainter` for edges
- add a grid painter

### Phase 4: Interaction
- selection
- dragging
- box selection
- hover
- basic edge updates

### Phase 5: LOD
- define zoom thresholds
- remove text/icons/details at low zoom
- add details back at higher zoom

### Phase 6: Heavy-scene optimization
- isolate-based import/layout/routing
- path caching
- minimap
- diagnostics and profiling tools

---

## Recommended Default Choices

If you want a solid default stack for a Flutter diagram editor:

- **Interaction surface**: `InteractiveViewer.builder`
- **Camera state**: `TransformationController`
- **Scene rendering**: `CustomPainter`
- **Scene query**: quadtree or grid-based spatial index
- **Interactive editing**: overlay widgets
- **Performance strategy**: viewport culling + LOD + batch paint
- **Heavy computation**: isolate

This is the most practical starting point for a draw.io-like canvas in Flutter.

---

## Short Summary

To build a large, smooth, draw.io-style infinite canvas in Flutter:

1. Keep the full diagram in a world model
2. Track camera transform separately
3. Compute the visible world rectangle
4. Render only visible nodes and edges
5. Paint repeated visuals in batches with `CustomPainter`
6. Use overlays for rich interaction/editing
7. Reduce detail when zoomed out
8. Use a spatial index for visibility and hit-testing
9. Move heavy work off the UI isolate
10. Profile real interactions in DevTools

If those ten rules are followed, the canvas can scale far better than a naive widget-per-node implementation.
