# Cubx

Cubx is a native **Lazarus / Free Pascal (LCL)** component library for Windows:
dockable tool windows and panels, skin-aware toolbars and menus, a family of
custom-painted controls and editors, tab containers, skins, and a runtime
customizer.

![CubxShow demo](docs/images/cubxshow.png)

*CubxShow — the included showcase demo in [`demo/cubxshow/`](demo/cubxshow/).*

## Highlights

- **Docking** — dock sites, multi-docks, dockable panels and tool windows,
  floating windows, splitter resizing, minimize/maximize, and INI/registry
  position persistence.
- **Toolbars, menus and items** — skin-aware toolbars, status/title/compound
  bars, chevrons, a glyph item framework and `TCubxPopupMenu` /
  `TCubxFormPopupMenu` integration.
- **Controls and editors** — panels, group boxes, labels, buttons, check/radio
  controls, progress and track bars, edits, spin edits, color/font editors,
  combo boxes and list controls.
- **Tabs** — tab sets, tab controls, tab sheets and tab items built on the same
  item/toolbar/skin engine.
- **Skins and customizer** — Windows-themed `Default` plus 14 registered skins
  (`Aluminum`, `Athen`, `Dream`, `Eos`, `Human`, `Leopard`, `Xito`, `Chrome`,
  `Pastel`, `Office XP`, `Office 2003`, `Office 2007 Blue`,
  `Office 2007 Black`, `Office 2007 Silver`), a skin manager/switcher and a
  runtime customizer with layout, item and shortcut persistence.
- **High DPI** — per-monitor DPI awareness helpers and control rescaling for
  multi-monitor setups.

Cubx targets Windows `x86_64-win64` with the LCL `win32` widgetset. It is
LCL-only (no VCL branches or VCL-style backend); see
[Limitations](docs/limitations.md) for the documented scope.

## Requirements

- Lazarus 4.8 / Free Pascal 3.2.2
- Windows 64-bit (`x86_64-win64`), `win32` widgetset
- Lazarus LCL package (no external UI library dependency)

The library itself has no third-party runtime dependency. The bundled CubxShow
demo uses the vendored `resvg.dll` in `demo/cubxshow/vendor/resvg/` to render
its SVG icons.

## Building and installing

Build both packages with `lazbuild`:

```bash
lazbuild --build-mode=Default packages/cubx.lpk
lazbuild --build-mode=Default packages/cubxdsgn.lpk
```

`cubx.lpk` is the runtime package (23 units); `cubxdsgn.lpk` is the design-time
package (registration unit `CubxReg.pas`).

In the Lazarus IDE:

1. Open `packages/cubx.lpk` and compile it. You can add it as a project
   dependency without installing it, or install it to make the components
   available on the palette.
2. Open `packages/cubxdsgn.lpk` and install it to register the **Cubx** palette
   category and the image-index property editor.

For a scripted build from Git Bash:

```bash
bash build/build.sh          # packages
bash build/build.sh --tests  # packages + all test programs
```

`build/build.sh` looks for `lazbuild` on `PATH` and in `%LOCALAPPDATA%\Lazarus`;
set `LAZBUILD=/path/to/lazbuild` if it is elsewhere. The script also runs
`build/scrub_audit.sh` before building.

## Quick start

Add `CubxDefaultSkins` to your `uses` clause to register the built-in skins,
opt into DPI awareness before creating windows, and optionally pick a skin:

```pascal
uses
  ..., CubxDpi, CubxDock, CubxDockPanels, CubxToolbar, CubxToolWindow,
  CubxItem, CubxSkinItems, CubxSkins, CubxDefaultSkins;

begin
  CubxSetProcessDpiAwareness(True);
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  CubxSkinManager.SetSkin('Office 2007 Blue'); // optional; Default is Windows themed
  Application.Run;
end.
```

Dockable windows and docks need a `Name` if you want to save and restore their
positions. See [Getting started](docs/getting-started.md) for a complete
code-built form example and the [guides](docs/guides/) for each subsystem.

## CubxShow demo

`demo/cubxshow/` is a showcase application exercising toolbars, docking, skins,
icon sets, layout locking, the customizer, and the widgets gallery:

```bash
lazbuild --widgetset=win32 demo/cubxshow/cubxshow.lpi
demo/cubxshow/cubxshow.exe
```

## Repository layout

- `source/` — the 24 library units (23 runtime units + the design-time
  registration unit `CubxReg.pas`).
- `packages/` — `cubx.lpk` (runtime package) and `cubxdsgn.lpk` (design-time
  package).
- `demo/cubxshow/` — CubxShow demo sources, `assets/` icon sets, and the
  vendored `vendor/resvg/` renderer.
- `tests/` — headless smoke, DPI-scaling and persistence tests plus the dock
  NC/panels probes.
- `build/` — `build.sh` (packages and optional tests) and `scrub_audit.sh`
  (artifact-tree audit).
- `docs/` — [documentation map](docs/index.md), [getting started](docs/getting-started.md),
  [architecture](docs/architecture.md), [guides](docs/guides/),
  [API reference](docs/api/index.md), [migration guide](docs/migration-guide.md),
  [limitations](docs/limitations.md), [roadmap](docs/roadmap.md), and
  [naming map](docs/naming-map.md).
- `AGENTS.md` / `llms.txt` — concise entry points for AI coding agents.

## Tests

Run `bash build/build.sh --tests` to build and then execute the programs from
`tests/`:

- `SmokeTests` — instantiates the registered component, item and tab classes.
- `DpiScalingTests` — process DPI awareness and scaling math.
- `DockPersistenceTests` — INI and registry position round-trips.
- `DockNCProbe` — dock non-client hit-testing, painting and drag loop.
- `DockPanelsProbe` — multi-dock, dockable panels, splitter and persistence.

All five currently pass. Build outputs, logs and INI files are gitignored.

## License

Cubx is released under the [MIT License](LICENSE.txt). Source, demo and test
files carry the MIT header; the bundled `resvg.dll` and its license files live
under `demo/cubxshow/vendor/resvg/`.
