# Pelican Neon

A cybernetic pelican rides a neon lightcycle through a rain-soaked city. This is the after-dark fork of Pelican Ride, a Godot remake of ChetasLua's MIT-licensed ASCII original.

## Run locally

Open `project.godot` in Godot 4.7.2 or run the project from this directory:

```sh
~/.local/bin/Godot --path .
```

The desktop build starts the soundtrack automatically. In the web build, click the canvas or press a control key to start playback.

| Input | Action |
| --- | --- |
| Drag | Orbit the camera. It returns to its automatic path after a pause. |
| Scroll or Up / Down | Adjust throttle. |
| Shift + Scroll | Zoom. |
| Space | Lift the front wheel. |
| W | Wave. |
| S or click the pelican | Send a visor scan pulse. |
| H or click the handlebars | Sound the synth horn. |
| C or click the power-cell dock | Launch a cell for the visor to sync. |
| M | Toggle the soundtrack. |
| R | Replay the intro. |

## Scene and sound

- [ride.gd](scripts/ride.gd) drives the camera, throttle, HUD, visor scan, and cell transfer.
- [rider.gd](scripts/rider.gd) builds the lightcycle from cross sections and adds the cyan wheel rings, red sweeping LED bar, sunglasses, and cybernetic parts.
- [countryside.gd](scripts/countryside.gd) generates the skyline, road, signs, palms, and ferns. Roadside chunks are recycled as the rider advances. Palm and fern meshes contain individually shaped leaflets.
- [after_hours.ogg](audio/after_hours.ogg) is an original 112 BPM, 16-bar synthwave loop with drums, bass, chorus pads, an arpeggiator, and a lead melody. The checked-in track plays without additional dependencies. To regenerate it, run [render_soundtrack.py](tools/render_soundtrack.py) with NumPy and libsndfile installed.

## Rendering and web export

The 3D framebuffer tracks the rendered pixel size of the 16:9 canvas. The project opens at 1600 × 900 on desktop and renders at 3840 × 2160 when the window is sized to UHD. The Compatibility renderer also supports the single-threaded WebGL export.

- [paint.gdshader](shaders/paint.gdshader) shades painted, metallic, and emissive surfaces with three colored lights, specular highlights, and distance haze.
- [wet_road.gdshader](shaders/wet_road.gdshader) paints stretched neon reflections over variable roughness and puddles.
- [tower.gdshader](shaders/tower.gdshader) generates illuminated windows from each building's dimensions.
- [dusk.gdshader](shaders/dusk.gdshader) draws the moon, clouds, and stars.
- [neon_lens.gdshader](shaders/neon_lens.gdshader) adds bloom from bright pixels and projects lens streaks from the front scanner and moon before the HUD is drawn.

The [Pages workflow](.github/workflows/pages.yml) builds the Web preset for pull requests and publishes pushes to `main` when GitHub Pages is enabled for Actions in the fork. Assets are named by commit so the landing page loads the matching game build.
