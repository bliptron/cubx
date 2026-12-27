# Cubx Documentation

Cubx is a standalone Lazarus/LCL component library for Windows (currently built for Lazarus 4.8 / FPC 3.2.2, `x86_64-win64`, win32 widgetset). It provides:

- dockable tool windows, dock sites, multi-dock containers, dockable panels, splitter bars and floating windows;
- skin-aware toolbar, status bar, title bar and menu-bar controls with a glyph item framework;
- a family of custom-painted controls, editors and list controls;
- tab containers (tab set, tab control, tab sheet, tab item) and glyph-bearing menu items with popup-menu integration;
- a component customizer and layout/item/shortcut persistence;
- HighDPI helpers, position persistence and default skins.

Start with the [getting-started guide](getting-started.md), then read the [architecture overview](architecture.md). The exact declarations of every public interface are in the [API reference](api/index.md).

## Documentation map

| Document | What it covers |
|---|---|
| [Getting started](getting-started.md) | Requirements, package installation, minimal program, initialization order, first working form |
| [Architecture](architecture.md) | Layer model, unit responsibilities, core concepts, ownership and lifetime rules |
| [Docking and persistence](guides/docking-and-persistence.md) | Docks, multi-docks, dockable panels, floating windows, saving/loading positions |
| [Items, toolbars and menus](guides/items-toolbars-menus.md) | Item hierarchy, adding items, toolbars, menu bars, popup menus, selection/click events |
| [Skins and customizer](guides/skins-and-customizer.md) | Default skins, custom skins, skin manager, skin switcher, customizer component and persistence |
| [Controls, editors and tabs](guides/controls-editors-tabs.md) | Standard controls, edit controls, extended editors, tab containers |
| [Form popups and MRU](guides/form-popups-and-mru.md) | Form-linked popup menus, wrapper forms, size grip, MRU lists/items |
| [HighDPI and scaling](guides/high-dpi.md) | Awareness opt-in, DPI queries, scaling helpers, control rescaling |
| [Limitations and platform notes](limitations.md) | Supported target, dropped/reshaped API, known gaps, design-time scope |
| [Legacy migration guide](migration-guide.md) | How to refactor a legacy TB2K/SpTBXLib application onto Cubx using [`naming-map.md`](naming-map.md) |
| [Roadmap / follow-up](roadmap.md) | Remaining checks, accepted gaps and optional polish tasks |
| [API reference](api/index.md) | Exact public interface declarations for all 24 units |

## For AI coding agents

1. Read [`AGENTS.md`](../AGENTS.md) at the repository root first.
2. Use [architecture.md](architecture.md) for the unit dependency order and core concepts.
3. When changing an application that used the legacy libraries, follow [migration-guide.md](migration-guide.md) and use [`naming-map.md`](naming-map.md) as the authoritative identifier map.
4. Use [API reference](api/index.md) for exact declarations; open the linked `source/<Unit>.pas` when a behaviour question is not covered by a guide.
5. Check [limitations.md](limitations.md) before using design-time features, `ImageName`, `Padding`, `AutoDropDownWidth` or VCL styles.

## Source and build

The runtime package is `packages/cubx.lpk` (23 runtime units); the design-time package is `packages/cubxdsgn.lpk` (registration unit `CubxReg.pas`). See the repository [README.md](../README.md) for build commands and the [License](../LICENSE.txt).
