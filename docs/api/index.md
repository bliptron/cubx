# Cubx API Reference

This directory is the generated reference of the public interface surface of every Cubx unit. Each unit page reproduces the **exact interface declarations** from `source/<Unit>.pas` with comments stripped, so it is suitable for searching and for AI-assisted code generation; behavioural explanations, examples and integration recipes live in the [guides](../index.md).

Maintenance rule: update the matching `docs/api/<Unit>.md` interface block whenever a public declaration in `source/` changes. The authoritative source remains the corresponding `.pas` file; declarations here are a convenience index, not a second source of truth.

| Unit | Role | Types | Routines | Lines |
|---|---|---:|---:|---:|
| [`CubxColorPickerForm`](CubxColorPickerForm.md) | Color picker form used by the color-edit drop-down menu. | 3 | 2 | 85 |
| [`CubxCommon`](CubxCommon.md) | Shared types, constants, drawing/format helpers and common Win32/window helpers. | 39 | 18 | 293 |
| [`CubxControls`](CubxControls.md) | Skin-aware standard controls: panel, group box, label/text object, buttons, check/radio controls, progress bar and track bar. | 28 | 13 | 1124 |
| [`CubxCustomizer`](CubxCustomizer.md) | Customization engine: layout/item/shortcut persistence and the customize-form base. | 9 | 14 | 199 |
| [`CubxCustomizerForm`](CubxCustomizerForm.md) | Concrete three-tab customize form (toolbars, commands, shortcuts). | 2 | 0 | 86 |
| [`CubxDefaultSkins`](CubxDefaultSkins.md) | Built-in default skins and the brushed-fill painter helpers. | 16 | 0 | 108 |
| [`CubxDock`](CubxDock.md) | Dock engine: dock windows, dockable-window base, NC painting, floating windows and position persistence. | 20 | 11 | 563 |
| [`CubxDockPanels`](CubxDockPanels.md) | Dockable-panel system: MultiDock containers, dockable panels and splitter bars. | 12 | 2 | 422 |
| [`CubxDpi`](CubxDpi.md) | High-DPI helpers: process awareness opt-in, monitor/control DPI queries, scaling math and control rescaling. | 1 | 9 | 32 |
| [`CubxEditors`](CubxEditors.md) | Standard editors: edit, button edit, spin edit, combo box, list box, check-list box and toolbar edit items. | 23 | 6 | 564 |
| [`CubxExtEditors`](CubxExtEditors.md) | Extended editors: color edit, font combo box, color list box and their supporting controls. | 11 | 3 | 176 |
| [`CubxExtItems`](CubxExtItems.md) | Extended item set: editable text/spin items and the visibility toggle item. | 9 | 0 | 186 |
| [`CubxFormPopupMenu`](CubxFormPopupMenu.md) | Form-linked popup menu: wrapper popup form, size grip, roll-down/roll-up geometry and popup menu integration. | 11 | 0 | 221 |
| [`CubxHook`](CubxHook.md) | Low-level Windows hook helpers used by the dock engine. | 3 | 2 | 16 |
| [`CubxImageList`](CubxImageList.md) | Image-list helper and glyph-scan utility for loading PNG glyph files. | 1 | 1 | 14 |
| [`CubxItem`](CubxItem.md) | Item/viewer engine: base item/view classes, menus, popup views, drag/selection support and Win32 integration. | 38 | 5 | 781 |
| [`CubxMDIMRU`](CubxMDIMRU.md) | Most-recently-used (MRU) items and lists. | 6 | 0 | 101 |
| [`CubxPageScroller`](CubxPageScroller.md) | Page-scroller control with scroll buttons and auto-scroll behaviour. | 5 | 1 | 165 |
| [`CubxReg`](CubxReg.md) | Lazarus design-time registration (palette components, item classes and the image-index property editor). | 1 | 1 | 24 |
| [`CubxSkinItems`](CubxSkinItems.md) | Skin-painted item family: skin root/item/submenu/label/color/palette/chevron/system-menu items and viewers. | 35 | 0 | 925 |
| [`CubxSkins`](CubxSkins.md) | Skin engine: skin manager, skin options model, skin switcher, themed painting and helper routines. | 12 | 39 | 434 |
| [`CubxTabs`](CubxTabs.md) | Tab containers: TabSet, TabControl, TabSheet, TabItem, TabToolbar and tab drag/drop. | 18 | 0 | 604 |
| [`CubxToolbar`](CubxToolbar.md) | Toolbar/status/title bar engine, compound bars, chevron handling and item layout. | 24 | 4 | 694 |
| [`CubxToolWindow`](CubxToolWindow.md) | Dockable tool-window classes, skin tool-window variants and popup/chevron windows. | 9 | 0 | 284 |

## Unit list

- [`CubxColorPickerForm`](CubxColorPickerForm.md) — Color picker form used by the color-edit drop-down menu.
- [`CubxCommon`](CubxCommon.md) — Shared types, constants, drawing/format helpers and common Win32/window helpers.
- [`CubxControls`](CubxControls.md) — Skin-aware standard controls: panel, group box, label/text object, buttons, check/radio controls, progress bar and track bar.
- [`CubxCustomizer`](CubxCustomizer.md) — Customization engine: layout/item/shortcut persistence and the customize-form base.
- [`CubxCustomizerForm`](CubxCustomizerForm.md) — Concrete three-tab customize form (toolbars, commands, shortcuts).
- [`CubxDefaultSkins`](CubxDefaultSkins.md) — Built-in default skins and the brushed-fill painter helpers.
- [`CubxDock`](CubxDock.md) — Dock engine: dock windows, dockable-window base, NC painting, floating windows and position persistence.
- [`CubxDockPanels`](CubxDockPanels.md) — Dockable-panel system: MultiDock containers, dockable panels and splitter bars.
- [`CubxDpi`](CubxDpi.md) — High-DPI helpers: process awareness opt-in, monitor/control DPI queries, scaling math and control rescaling.
- [`CubxEditors`](CubxEditors.md) — Standard editors: edit, button edit, spin edit, combo box, list box, check-list box and toolbar edit items.
- [`CubxExtEditors`](CubxExtEditors.md) — Extended editors: color edit, font combo box, color list box and their supporting controls.
- [`CubxExtItems`](CubxExtItems.md) — Extended item set: editable text/spin items and the visibility toggle item.
- [`CubxFormPopupMenu`](CubxFormPopupMenu.md) — Form-linked popup menu: wrapper popup form, size grip, roll-down/roll-up geometry and popup menu integration.
- [`CubxHook`](CubxHook.md) — Low-level Windows hook helpers used by the dock engine.
- [`CubxImageList`](CubxImageList.md) — Image-list helper and glyph-scan utility for loading PNG glyph files.
- [`CubxItem`](CubxItem.md) — Item/viewer engine: base item/view classes, menus, popup views, drag/selection support and Win32 integration.
- [`CubxMDIMRU`](CubxMDIMRU.md) — Most-recently-used (MRU) items and lists.
- [`CubxPageScroller`](CubxPageScroller.md) — Page-scroller control with scroll buttons and auto-scroll behaviour.
- [`CubxReg`](CubxReg.md) — Lazarus design-time registration (palette components, item classes and the image-index property editor).
- [`CubxSkinItems`](CubxSkinItems.md) — Skin-painted item family: skin root/item/submenu/label/color/palette/chevron/system-menu items and viewers.
- [`CubxSkins`](CubxSkins.md) — Skin engine: skin manager, skin options model, skin switcher, themed painting and helper routines.
- [`CubxTabs`](CubxTabs.md) — Tab containers: TabSet, TabControl, TabSheet, TabItem, TabToolbar and tab drag/drop.
- [`CubxToolbar`](CubxToolbar.md) — Toolbar/status/title bar engine, compound bars, chevron handling and item layout.
- [`CubxToolWindow`](CubxToolWindow.md) — Dockable tool-window classes, skin tool-window variants and popup/chevron windows.
