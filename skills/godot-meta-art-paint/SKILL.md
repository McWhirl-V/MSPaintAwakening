---
name: godot-meta-art-paint
description: Build zero-asset procedural Godot 4 meta-art performances inside simulated retro OS apps (such as Windows 98 MS Paint) where a ghost cursor draws artwork that awakens and interacts with the UI. Use when the user asks to create Godot meta-art, living canvas animations, Animator-vs-Animation style performances, or simulated desktop software art pieces.
---

# Godot Meta-Art Paint

Create self-contained, zero-external-asset Godot 4.3+ projects that simulate classic desktop software (like Windows 98 MS Paint), choreograph a human-like ghost cursor painting on a real pixel canvas, and seamlessly transition the artwork into a living, fourth-wall-breaking performance.

## When to Use

- The user wants a Godot 4 creative coding or meta-art project inside a simulated OS window or drawing app.
- The user asks for simulated drawing tools (pencil, brush, airbrush, flood fill, eraser, selection box, undo) driven automatically by a ghost cursor.
- The user wants painted subjects to awaken, break out of the canvas, interact with UI buttons/toolbars, or trigger shaders and procedural audio.

## Architecture & Steps

1. Configure `project.godot` for `config_version=5`, `GL Compatibility`, pixel-crisp `default_texture_filter=0`, and a `1280x720` `canvas_items` viewport so it runs reliably across macOS and Windows with zero missing assets.

2. Build procedural OS chrome (`win98_ui.gd`) at `z_index = 0` with beveled 3D borders, dynamic title bar, toolbar icons, color palette, status bar, and helper coordinate getters (`get_tool_center`, `get_color_center`, `get_menu_center`, `get_close_button_center`). Keep dropdown menus on a dedicated `MenuOverlay` node (`z_index = 6`) so menus always render above the canvas and characters while remaining beneath the cursor (`z_index = 8`).

3. Implement a real pixel-level canvas (`canvas_engine.gd`, `z_index = 1`) using `Image.create_empty(..., Image.FORMAT_RGBA8)` and `ImageTexture`:
   - Provide Bresenham/stamp strokes, spray scatter, iterative scanline flood fill, rubber-band shape previews, marching-ants selection, an undo snapshot stack, color inversion, and bitmap pixel text.
   - Layer optional 2D shaders (such as aurora or glow overlays) as children of the canvas node.

4. Build the awakened subject (`awakened_character.gd`, `z_index = 3`) and meta-art FX (`living_fx.gd`, `z_index = 4`) using procedural `_draw()` geometry, eye tracking, blinking, squash-and-stretch, physics trails, paint splashes, and detachable flying UI props.

5. Synthesize 100% procedural audio (`sound_engine.gd`) via `AudioStreamGenerator` (clicks, brush noise, flood-fill pops, error chords, character chirps, and chiptune melodies) so no external `.wav` or `.ogg` files are needed.

6. Choreograph the multi-act performance (`director.gd`) with `async/await` coroutines and a cancellation run ID (`_run_id`) so pressing `R` cleanly replays at any time. Include human-like Bezier cursor curves, subtle hand tremor, and at least one comedic mistake plus `Edit -> Undo` before the awakening beat.

7. Add `export_presets.cfg` and a `record_and_export.sh` helper using Godot Movie Maker (`--write-movie build/demo.avi --fixed-fps 60`) and headless export commands so users can record 60fps videos and export runnable builds locally.

## Gotchas

- Never draw dropdown menus inside the base `z_index = 0` UI node; always route popups to a high-Z overlay above the canvas and FX, and below the cursor.
- Avoid passing untyped array literals `[a, b]` into GDScript parameters typed as `Array[Vector2]`; type helper parameters as `Array` to prevent Godot 4.3/4.4 runtime conversion errors.
- Use `Image.create_empty()` instead of deprecated `Image.create()` in Godot 4.3+.
- Run a static check on all `.gd` and `.tscn` files for balanced brackets and valid `res://` paths before packaging.
