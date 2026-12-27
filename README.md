Cubx
====

Cubx is a component library for Lazarus (Free Pascal) applications on
Windows. It provides:

- Dockable tool windows and dockable panels (dock sites, multi-dock
  containers, floating windows, minimize/maximize, splitter resize).
- Toolbar and status-bar controls with a skin-aware paint model
  (glyph buttons, labels, group items, right-align spacers, color
  wells, spin/edit items, tool palettes).
- A skin-compatible control family: buttons, speed buttons, labels,
  check/radio controls, radio groups, progress bars, track bars,
  panels, group boxes, splitters, page scroller.
- Edit controls: text edits, button edits, spin edits, color edits,
  combo boxes (text + font), list boxes (text + check + color).
- Tab containers (tab set / tab control / tab sheet) and an item
  framework for glyph-bearing menu-like items, with popup-menu
  integration (component + form menus).
- A component customizer (items, palettes, tool windows) and the
  supporting units: DPI scaling helpers, position persistence (INI
  file + Win32 registry), default skins, image lists and color
  picking.

Layout
------

- `source/` - the 24 library units (23 runtime units + the design-time
  registration unit `CubxReg.pas`).
- `packages/` - `cubx.lpk` (runtime package) and `cubxdsgn.lpk`
  (design-time package: palette registration + property editors).
- `demo/cubxshow/` - the CubxShow demo application (Lazarus project) and
  its icon sets/assets under `demo/cubxshow/assets/` and the SVG renderer
  runtime under `demo/cubxshow/vendor/resvg/`.
- `tests/` - headless smoke, DPI-scaling and persistence tests plus the
  dock NC/panels probes.
- `build/` - `build.sh` (packages, optional `--tests`) and
  `scrub_audit.sh` (artifact-tree audit).
- `docs/` - integration documentation:
  - `docs/index.md` - documentation map and quick links;
  - `docs/getting-started.md` - installation, initialization and minimal form;
  - `docs/architecture.md` - unit layers and core concepts;
  - `docs/guides/` - docking/persistence, items/toolbars/menus, skins/customizer,
    controls/editors/tabs, form popups/MRU, HighDPI;
  - `docs/api/` - exact public interface reference for all units;
  - `docs/migration-guide.md` - legacy application migration workflow;
  - `docs/limitations.md` - known gaps, dropped/reshaped API, design-time scope;
  - `docs/roadmap.md` - follow-up tasks and accepted gaps;
  - `docs/naming-map.md` - identifier map and port-only/dropped/reshaped inventory.
- `AGENTS.md` / `llms.txt` - concise entry points for AI coding agents.

Requirements
------------

- Lazarus 4.8 / FPC 3.2.2.
- Windows 64-bit (`x86_64-win64`), win32 widgetset.

Building
--------

Build the packages directly with lazbuild:

    lazbuild --build-mode=Default packages/cubx.lpk
    lazbuild --build-mode=Default packages/cubxdsgn.lpk

Or open the packages in the Lazarus IDE and compile/install them.
`cubx.lpk` is the runtime package (23 units); `cubxdsgn.lpk` is the
design-time package (registration unit `CubxReg.pas`).

For a scripted build from Git Bash use `bash build/build.sh`; add
`--tests` to also build the test programs under `tests/`. The demo can be
built with `lazbuild --widgetset=win32 demo/cubxshow/cubxshow.lpi`
after the packages have been built/installed.

Using the library
-----------------

- Runtime: add `packages/cubx.lpk` as a project dependency (IDE: Package >
  Open Project Files; or list it in the project's required packages for
  lazbuild).
- Design-time: add `cubxdsgn.lpk` to register the **Cubx** palette
  category and the image-index property editor in the IDE.
- Drop components from the Cubx palette category. Tool windows dock
  into a `TCubxMultiDock` or `TCubxDock` (give the dock a Name -
  persistence needs named docks) or float; dockable panels dock the same
  way.
- Position persistence: `CubxIniSavePositions` /
  `CubxIniLoadPositions` (file-based) or `CubxRegSavePositions` /
  `CubxRegLoadPositions` (registry; pass an `HKEY` root such as
  `HKEY_CURRENT_USER`). For dockable panels use
  `CubxDockPanelIniSavePositions` / `CubxDockPanelIniLoadPositions`.
- DPI: call `CubxSetProcessDpiAwareness` early in startup; use
  `CubxApplyDpiToControl` to rescale a control across a DPI
  transition (e.g. a monitor move), and the `CubxScaleDPI` /
  `CubxScaleSize` helpers for raw values.
- Items and menus: tool windows and toolbars host the glyph-bearing
  item family; `TCubxPopupMenu` / `TCubxFormPopupMenu` wire items
  into popup menus.
- Skins: include `CubxDefaultSkins` in `uses` to register the built-in
  skins, then call `CubxSkinManager.SetSkin('Office 2007 Blue')` (or
  use a `TCubxSkinSwitcher` component).

Documentation
-------------

Start at `docs/index.md`; AI coding agents should start at `AGENTS.md`
and use `docs/naming-map.md` plus `docs/migration-guide.md` when refactoring
legacy applications.

License
-------

See `LICENSE.txt` at the repository root (MIT License). Every source file carries
the MIT license header.
