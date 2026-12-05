# Compositional constraint layout engine

Design: borrow CSS layout algebra rather than the browser. A workspace owns a tree of containers, semantic slots and residual automatic regions. Tiled windows participate; floating windows are outside the tree. Workspace depth (primary/secondary) is independent of geometry. Use logical coordinates, explicit gaps, fixed px, percentages and fr units. Percentages in the first implementation refer to track space after gaps; this intentionally differs from full CSS percentage behavior. Flex grow/shrink/basis, minmax, grid spans and intrinsic sizing are future work. Do not implement CSS cascade, typography, inline layout, margin collapse or scrolling document semantics.

## Current vertical slice

Pure Lua geometry supports nested row/column containers, reserved slots, one residual automatic region, fixed logical sizes, percentages and fractional distribution. A slot can hold several windows distributed along a chosen axis. Empty slots reserve space. Infeasible sizes fail validation. The existing weighted grid provider remains available.

Enable experimental provider with programs.strata.engine.enable = true; select it with programs.strata.layout = "lua:strata". Or manually load engine/provider.lua with (hl, path-to-engine). Default tree reserves a left focus slot (50%) and assigns unmatched windows to the right column. Use Hyprland layout messages "assign focus replace", "assign focus share", and "clear". Replace moves displaced occupants into residual allocation; share retains them. Neither closes, floats or transfers a window. The provider is opt-in and not yet verified in a running compositor. The current fallback is equal columns.

## Direct manipulation design

A drag is a transaction: begin (capture window identity, workspace identity, layout revision, geometry), hover (hit-test slots), select mode (replace/share), preview (solve candidate tree without mutating live state), drop (validate revision and commit), cancel (discard candidate). A stale preview must not commit. Preview indicators should outline all available slots, highlight the hovered slot, show projected window rectangles and identify displaced windows. Distinguish unavailable targets and infeasible geometry. Modifier or keyboard action toggles mode without ending drag. Escape cancels. Default mode replace; share splits the target slot according to its axis. Dropping on an empty slot has the same effect in either mode. Divider dragging should edit a track constraint, not merely move a client rectangle.

The pure drag module implements hit testing, replace/share preview and revision-checked commit. It does NOT yet connect to pointer events or draw a compositor overlay. Do not claim live drag/drop support. Hyprland's documented custom layout API provides recalculate/target:place and layout_msg; native drag event interception, preview rendering and safe cancellation need a dedicated verified adapter, potentially a layer-shell UI or compositor extension. Keep display overlays out of layout participation.

## Next steps

Typed DSL parser and serialization; general grid/recursive composition; bounded flex allocation and hard/soft constraints; slot collapse/fill policies; profile persistence; preview UI and pointer lifecycle; reactive topology handling; multi-monitor tests; divider editing and rollback. Use the same pure planner for preview and execution. No arbitrary code evaluation in the eventual user DSL.

References: https://wiki.hypr.land/configuring/layouts/custom-layouts/ and https://www.w3.org/TR/css-flexbox-1/ and https://www.w3.org/TR/css-grid-1/.

## Interaction sessions

The unified provider exposes semantic assign SLOT replace|share, clear and undo layout messages. The pure interaction module supports begin, hover, preview, drop and undo; cancellation simply discards the session. A stale revision or workspace rejects the operation. Undo is one-step and invalidates on window/workarea changes. Live pointer capture and overlay rendering are not yet wired. Enable engine.enable to use semantic presets even without grid.enable; the shared backend is registered as lua:rice.

## External interaction IPC

The experimental provider exposes begin, preview and cancel through strata_interaction_begin(), strata_interaction_preview(token, slot, mode) and strata_interaction_cancel(token). Responses contain JSON rectangles for slots and windows. A single session captures the selected window and revision. The layout message `drop TOKEN` commits only the last successful preview through the existing interaction planner. Applying or resetting a template invalidates sessions. No desktop renderer or input capture is included in this slice. The VM checks that previewing does not move actual windows.

### Preview frontend prototype

`strata-interact` opens a modal scaled workspace diagram with slot outlines, hover previews, Tab mode switching and Escape cancellation. It uses Tk as a temporary ordinary-window frontend, not a layer-shell overlay. Clicking prints the selected preview and cancels the session; it does not commit. This is intentional until real compositor drop dispatch is verified. Opening a normal window may invalidate a session if the compositor tiles it; configure the preview window to float when testing. The VM now prints raw IPC responses on failure and selects a known tiled window explicitly.

### Explicit IPC replies

Run 47522913536 demonstrated that eval returns `ok` rather than the Lua function return value. The frontend now creates a unique mode-0700 directory below XDG_RUNTIME_DIR for each request, sends a bounded hexadecimal request ID and operation, and reads a status-prefixed reply written by the compositor. The directory is removed in a finally block. The same transport is exercised by `strata-interact rpc begin|preview|cancel` in the VM. This is local same-user IPC, not a network service. Drop dispatch remains unverified.

### Drop execution

`strata-interact rpc drop TOKEN` checks the active workspace, session revision and last preview, invokes the compositor's documented hl.dispatch(hl.dsp.layout(...)) dispatcher, and requires explicit acknowledgement from the layout callback. It returns committed geometry rather than treating eval's generic ok as success. Clicking a valid graphical preview now requests this operation. The temporary Tk frontend uses an override-redirect window to avoid ordinary tiled participation; focus and input behavior under XWayland remain unverified. The VM exercises actual replace/share geometry and undo, in addition to non-mutating previews.

### Native preview surface

`strata-overlay` uses GTK3 layer-shell on the output containing the layout workarea, with overlay-layer anchoring, exclusive keyboard focus while active and no reserved workspace area. It draws compositor-provided rectangles in output-local coordinates, supports hover, Tab and Escape, and requests drop on left-button release over a valid slot. Home Manager binds it to SUPER+SHIFT+S by default when engine.enable is true; set engine.interactionBinding = null to opt out. This is a modal selector, not yet an interception of the existing SUPER+mouse drag. The Tk prototype remains available for comparison. Native surface build, input and focus restoration require verification.

### Divider algebra

The geometry planner emits stable tree-path divider identifiers for each adjacent pair of row/column children. `engine/divider.lua` computes a candidate canonical specification from a logical-pixel delta. It preserves the other sibling extents at the current workarea, normalizes the affected sibling group into percentages, retains existing bounds, and solves the whole candidate before exposing projected geometry. This is an explicit conversion from mixed sizing intent to proportional sizing; a later UI should expose that choice. The pure module does not mutate the active specification or runtime occupancy.
