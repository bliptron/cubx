# Architecture

Cubx is a layered Lazarus/LCL component library. The layers are ordered so that lower units depend only on the LCL/RTL and on lower Cubx units; higher units compose them.

## Layer model

```text
Application / design-time layer
  CubxReg (design package)
  CubxCustomizer + CubxCustomizerForm

High-level controls and containers
  CubxDockPanels     dockable panels, MultiDock, splitter
  CubxTabs           TabSet / TabControl / TabSheet / TabItem / TabToolbar
  CubxControls       panel, group box, label, buttons, check/radio,
                     progress bar, track bar
  CubxEditors        edit, button edit, spin edit, combo/list boxes
  CubxExtEditors     color edit, font combo box, color list box
  CubxColorPickerForm  color picker form
  CubxPageScroller   page scroller

Toolbar / dock / item layer
  CubxToolbar        toolbars, status/title/compound bars, chevrons
  CubxToolWindow     tool windows, skin tool windows, popup windows
  CubxSkinItems      skin-painted item family and viewers
  CubxDock           dock engine, dockable-window base, NC painting,
                     floating windows, position persistence
  CubxExtItems       edit/spin items, visibility toggle item
  CubxMDIMRU         MRU list and MRU items
  CubxFormPopupMenu  form-linked popup menus and wrapper popup form
  CubxItem           base item/view engine, popups, menus, drag/select

Foundations
  CubxCommon         shared types/constants/drawing helpers
  CubxDpi            DPI awareness, queries, scaling helpers
  CubxHook           low-level Win32 hook helpers
  CubxSkins          skin manager, skin options model, themed painting
  CubxDefaultSkins   fourteen built-in skins (initialization registration)
  CubxImageList      glyph-list helper and PNG glyph loader
```

The exact dependency order is reflected in `packages/cubx.lpk` (23 runtime units). `CubxReg` lives in the design-time package `cubxdsgn.lpk` and is the only design-time unit.

## Units at a glance

| Unit | Responsibility |
|---|---|
| `CubxDpi` | Process DPI awareness opt-in, monitor/screen/control DPI queries, `CubxScaleDPI`, `CubxScaleSize`, `CubxScaleDPIForWindow`, `CubxApplyDpiToControl` |
| `CubxCommon` | Shared types (`TCubxSkinType`, `TCubxPaintStage`, item options, position callbacks), small drawing/text helpers, `TCubxFontSettings` and common window/monitor/Win32 helpers |
| `CubxHook` | Win32 hook installation helpers used by the dock engine |
| `CubxSkins` | `TCubxSkinManager`, `TCubxSkinSwitcher`, `TCubxSkinOptions` model, themed/skin paint helpers, colour and text helpers |
| `CubxDefaultSkins` | Built-in skin option tables registered at unit initialization |
| `CubxItem` | `TCubxItem` base item, `TCubxRootItem`, `TCubxSubmenuItem`, `TCubxSeparatorItem`, `TCubxPopupMenu`, views/viewers |
| `CubxSkinItems` | Skin-painted items: `TCubxSkinRootItem`, `TCubxSkinItem`, `TCubxSkinSubmenuItem`, `TCubxSkinLabelItem`, `TCubxSkinRightAlignSpacerItem`, `TCubxSkinColorItem`, tool/colour palettes, system menu item, title-bar classes |
| `CubxExtItems` | Extended item set: editable `TCubxEditItem` and the visibility toggle item (skin edit/spin items are declared in `CubxEditors`) |
| `CubxDock` | `TCubxDock`, `TCubxCustomDockableWindow` base, floating window parent, NC painting, INI/registry/custom position persistence |
| `CubxToolWindow` | `TCubxToolWindow`, skin tool windows, chevron/popup windows |
| `CubxToolbar` | `TCubxCustomToolbar`, `TCubxToolbar`, `TCubxSkinToolbar`, status/title/compound bars |
| `CubxDockPanels` | `TCubxCustomMultiDock`/`TCubxMultiDock`, `TCubxCustomDockablePanel`/`TCubxDockablePanel`, `TCubxSplitter`, panel persistence helpers |
| `CubxControls` | `TCubxPanel`, `TCubxGroupBox`, `TCubxLabel`/`TCubxTextObject`, buttons, check/radio controls, `TCubxProgressBar`, `TCubxTrackBar` |
| `CubxEditors` | `TCubxUnicodeEdit`, `TCubxEdit`, `TCubxButtonEdit`, `TCubxSpinEdit`, `TCubxComboBox`, `TCubxListBox`, `TCubxCheckListBox`, edit buttons/spin button |
| `CubxExtEditors` | `TCubxColorEdit` (+ button), `TCubxFontComboBox`, `TCubxColorListBox` |
| `CubxColorPickerForm` | Color picker form and popup menu integration |
| `CubxTabs` | `TCubxTabSet`, `TCubxTabControl`, `TCubxTabSheet`, `TCubxTabItem`, `TCubxTabToolbar`, tab drag object |
| `CubxCustomizer` | `TCubxCustomizer` component, layout/item/shortcut persistence routines, customize form base |
| `CubxCustomizerForm` | Concrete three-tab customize form |
| `CubxFormPopupMenu` | `TCubxFormPopupMenu`, wrapper popup form, size grip, popup animation hook |
| `CubxMDIMRU` | `TCubxMRUList`, `TCubxMRUListItem`, skin MRU item |
| `CubxPageScroller` | `TCubxPageScroller` with scroll buttons |
| `CubxImageList` | `TCubxImageList` helper and glyph-folder scanning/loading |
| `CubxReg` | Lazarus registration of components, item classes and the image-index property editor (design package only) |

## Core concepts

### Items and viewers

`TCubxItem` (`CubxItem.pas`) is the base class for everything a toolbar, menu or tab container displays. Items form a tree: each item has a caption, image index/images, hint, enabled/checked/visible state, shortcut, options, child items and events (`OnClick`, `OnPopup`, `OnSelect`). `TCubxRootItem` is the container root exposed by toolbars and popup menus.

`CubxSkinItems.pas` adds the skin-painted item family used by modern toolbars and menus (`TCubxSkinItem`, `TCubxSkinSubmenuItem`, `TCubxSkinSeparatorItem`, `TCubxSkinLabelItem`, `TCubxSkinColorItem`, `TCubxSkinToolPalette`, `TCubxSkinColorPalette`, `TCubxSkinSystemMenuItem`, `TCubxSkinMRUItem`, `TCubxSkinChevronItem` and title-bar item types). `TCubxExtItems.pas` provides editable items (`TCubxEditItem`, `TCubxSkinEditItem`, `TCubxSkinSpinEditItem`) and `TCubxVisibilityToggleItem`.

`CubxEditors` also declares the skin edit items `TCubxSkinEditItem` and `TCubxSkinSpinEditItem` (with their viewers). Each item is rendered by a viewer (`TCubxItemViewer` and descendants) created by the owning view; consumers normally create and configure items and let the toolbar/dock own their views.

### Dock engine and tool windows

`TCubxDock` is a dock site (a `TCustomControl`) that arranges docked windows in rows/positions and handles non-client painting, docking drag feedback and persistence. `TCubxCustomDockableWindow` is the base for anything that can dock or float; `TCubxToolWindow` is the concrete tool window with client-area size persistence and published properties such as `Caption`, `DockMode`, `DockableTo`, `FloatingMode`, `CloseButton`, `MinClientWidth/Height`, `MaxClientWidth/Height`, `OnClose`, `OnCloseQuery`, `OnDockChanged`.

`CubxToolWindow` also provides skin-aware tool-window and popup/chevron window classes.

### Dockable panels and multi-dock

`TCubxMultiDock` (descending from `TCubxDock`) hosts `TCubxDockablePanel` children separated by splitter bars. `TCubxDockablePanel` derives from the skin tool-window base, hosts its own caption-area toolbar and items, and supports maximize/minimize/restore (`Maximize`, `Minimize`, `Restore`, `Options`, `DefaultDockedSize`, `FixedDockedSize`, `ShowCaption`, `ShowVerticalCaption`, `OnDrawCaptionPanel`, `OnWindowStateChanged`).

### Skins

`TCubxSkinManager` (accessed through the global `CubxSkinManager` function) owns the registry of `TCubxSkinOptions` classes and the active skin. `TCubxSkinOptions` is the option matrix: entries, categories and states select body/border/text paint options. Built-in skins live in `CubxDefaultSkins`; include that unit in `uses` to register them. `TCubxSkinSwitcher` is a small component exposing a `Skin` property and `OnSkinChange`.

The active skin affects toolbar, dock, item, control, editor, tab and panel painting. The default skin name is `Default`, which selects the Windows themed backend (`sknWindows` or `sknNone` depending on LCL themes); any other registered skin selects `sknSkin`.

### Editors, controls and tabs

`CubxControls` contains custom-painted LCL controls (`TCubxPanel`, `TCubxGroupBox`, `TCubxLabel`, `TCubxButton`, `TCubxSpeedButton`, `TCubxCheckBox`, `TCubxRadioButton`, `TCubxRadioGroup`, `TCubxProgressBar`, `TCubxTrackBar`). `CubxEditors` and `CubxExtEditors` extend standard edit/combo/list controls with button edits, spin edits, color edits, font combo boxes and color list boxes. `CubxTabs` provides a tab set/control built on the Cubx item/toolbar/skin infrastructure.

## Ownership and lifetime

- Components and items follow normal LCL ownership: pass an owner to `Create`; the owner frees them. Items added to `Toolbar.Items` are also exposed through the item tree (`Count`, `Items[Index]`, `Parent`, `Add`, `Remove`, `Delete`, `Clear`).
- Docks, multi-docks, toolbars, tool windows and dockable panels are parented with `Parent := ...` and usually aligned (`Align := alTop/alLeft/alClient`). A dockable window's `Name` must be set for position persistence.
- **Dock sites must be named** (`Name := 'TopDock'` etc.) if positions are saved/loaded.
- Docks own floating windows they create; close behavior is governed by `CloseButton`, `CloseButtonWhenDocked`, and the `OnCloseQuery`/`OnClose` events.
- The global `CubxActiveFormPopupMenu` tracks the open form popup menu; you normally do not assign it directly.

## Public API and internal helpers

The [`docs/api/`](api/index.md) pages list the exact public interface of every unit. `docs/naming-map.md` documents the historical identifier map and explicitly lists port-only public identifiers, dropped/reshaped members and legacy migration notes. For new application code, prefer the documented classes, properties, events and unit-level routines; avoid implementation-local helpers and constants marked as unused/cleanup candidates in `docs/naming-map.md`.

## Threading and platform

- Cubx is a Win32/LCL UI library; create and use controls on the main GUI thread.
- The target build is Lazarus 4.8 / FPC 3.2.2 on Windows `x86_64-win64` with the win32 widgetset. The source contains only two `CPUX64` conditionals for pointer extraction; there are no VCL/Delphi branches.
- Some Win32 APIs are resolved dynamically (for example `GetDpiForWindow` and the mouse-leave tracking call) and degrade gracefully if unavailable.
