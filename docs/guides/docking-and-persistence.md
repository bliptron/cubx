# Docking and Persistence

Cubx has two related docking layers:

- **Dock sites** (`TCubxDock`) arrange dockable windows (toolbars, title/status bars, tool windows) in rows around the form.
- **Multi-docks** (`TCubxMultiDock`, a `TCubxDock` descendant) host **dockable panels** (`TCubxDockablePanel`) separated by automatic splitter bars (`TCubxSplitter`).

Both live in `CubxDock`/`CubxDockPanels`; concrete toolbars/tool windows are in `CubxToolbar`/`CubxToolWindow`.

## Creating dock sites

```pascal
uses CubxDock, CubxDockPanels, CubxToolbar, CubxToolWindow;

// Top dock for toolbars and menu bars
TopDock := TCubxDock.Create(Self);
TopDock.Name := 'TopDock';
TopDock.Position := dpTop;
TopDock.LimitToOneRow := False; // allow stacked DockRows
TopDock.Parent := Self;

// Left multi-dock for dockable panels
LeftDock := TCubxMultiDock.Create(Self);
LeftDock.Name := 'LeftDock';
LeftDock.Position := dpxLeft;
LeftDock.Align := alLeft;
LeftDock.Width := 240;
LeftDock.Parent := Self;
```

`TCubxDock.Position` uses the `TCubxDockPosition` values (`dpTop`, `dpLeft`, `dpRight`, `dpBottom`); `TCubxMultiDock.Position` uses `TCubxDockPanelPosition` (`dpxLeft`, `dpxTop`, `dpxRight`, `dpxBottom`, `dpxClient`). Set `Position` while a dock is empty; it also assigns the appropriate `Align`.

Useful `TCubxDock` members: `Align`, `Anchors`, `AllowDrag`, `Background`, `BackgroundOnToolbars`, `BoundLines`, `FixAlign`, `LimitToOneRow`, `Position`, `OnInsertRemoveBar`, `OnRequestDock`, `ArrangeToolbars`, `BeginUpdate`/`EndUpdate`, `CommitPositions`, `ToolbarCount`, `Toolbars[Index]`.

## Toolbars and tool windows in docks

```pascal
StdToolbar := TCubxToolbar.Create(Self);
StdToolbar.Name := 'StdToolbar';
StdToolbar.Parent := TopDock;
StdToolbar.DockPos := 10;
StdToolbar.DockMode := dmCannotFloat; // dock/drag inside window only
```

- `DockPos` controls ordering inside a row; `DockRow` selects the stacked row (`0` = first).
- `DockMode` (`TCubxDockMode`) controls floating/docking permission; `DockableTo` (`TCubxDockableTo`) restricts allowed destinations.
- `DockPos`/`DockRow`/`Floating`/`LastDock` and `OnDockChanged`/`OnDockChanging` apply to all dockable windows.

`TCubxToolWindow` is the concrete tool window (floating or docked):

```pascal
uses CubxToolWindow;

Inspector := TCubxToolWindow.Create(Self);
Inspector.Name := 'InspectorWindow';
Inspector.Caption := 'Inspector';
Inspector.DockMode := dmCanFloat;
Inspector.DockPos := 100;
Inspector.MinClientWidth := 200;
Inspector.MinClientHeight := 120;
Inspector.Parent := TopDock; // or leave Parent nil for floating via Floating := True
```

`TCubxToolWindow` publishes `Caption`, `ClientAreaWidth/Height`, `MinClientWidth/Height`, `MaxClientWidth/Height`, `CloseButton`, `CloseButtonWhenDocked`, `DefaultDock`, `DockableTo`, `DockMode`, `DockPos`, `DockRow`, `DragHandleStyle`, `FloatingMode`, `FullSize`, `HideWhenInactive`, `LastDock`, `Resizable`, `ShowCaption`, `Stretch`, `UseLastDock`, and events such as `OnClose`, `OnCloseQuery`, `OnDockChanged`, `OnMove`, `OnResize`.

Skin variants (`TCubxSkinToolWindow`, `TCubxSkinPopupWindow`, `TCubxSkinChevronPopupWindow`) provide skin-aware backgrounds and are declared in `CubxToolWindow`.

## Dockable panels in a MultiDock

```pascal
uses CubxDockPanels;

SidePanel := TCubxDockablePanel.Create(Self);
SidePanel.Name := 'SidePanel';
SidePanel.Caption := 'Explorer';
SidePanel.DockMode := dmCannotFloat; // can re-dock in-window, never float
SidePanel.Parent := LeftDock;
SidePanel.Width := 240;

// panel-owned toolbar/items are available through SidePanel.Items
SidePanel.Items.Add(TCubxSkinItem.Create(Self));
```

`TCubxDockablePanel` inherits the dockable-window surface and adds:
- `Items` (root item tree shown in the caption toolbar), `Images`, `Toolbar`, `View`, `Options` (`TCubxDockablePanelButtonOptions` with `Maximize`, `Minimize`, `TitleBarMaxSize`).
- Sizing/caption properties: `DefaultDockedSize`, `FixedDockedSize`, `ShowCaption`, `ShowCaptionWhenDocked`, `ShowVerticalCaption`, `FloatingClientWidth/Height`, `EffectiveWidth/Height`.
- State methods: `Maximize`, `Minimize`, `Restore`, `SizeToggle`, `Maximized`, `Minimized`, `IsResizable`, `IsVerticalTitleBar`.
- Events: `OnDrawCaptionPanel`, `OnWindowStateChanged`, plus inherited dock events.

`TCubxMultiDock` adds `LimitToOneRow` (default `True`), `Position`, `AutoSplitterVisibility`, `OnInsertRemoveBar`, `OnRequestDock`, and `UpdateDockablePanelsDockPos`. `TCubxSplitter` handles grip dragging, line resizing and minimize/restore toggling between neighbouring panels.

Typical flow after creating/modifying panels:

```pascal
LeftDock.UpdateDockablePanelsDockPos;
TopDock.ArrangeToolbars;
```

## Position persistence

All persistence routines accept the **owner component** (usually the form) and walk its dockable windows/docks recursively. **Name every dock, dockable window, toolbar and panel** — unnamed windows cannot be persisted and are skipped.

### INI file (recommended, no registry dependency)

For docks, toolbars and tool windows (`CubxDock`):

```pascal
uses CubxDock, IniFiles;

const
  SectionPrefix = 'Main_';

procedure TMainForm.SaveLayout;
begin
  CubxIniSavePositions(Self, 'cubx-layout.ini', SectionPrefix);
end;

procedure TMainForm.LoadLayout;
begin
  CubxIniLoadPositions(Self, 'cubx-layout.ini', SectionPrefix);
end;
```

For **dockable panels and MultiDocks** use the wrappers in `CubxDockPanels` (they also store panel widths/heights, window state and splitter restore positions):

```pascal
uses CubxDockPanels;

CubxDockPanelIniSavePositions(Self, 'cubx-panels.ini', 'Panels_');
CubxDockPanelIniLoadPositions(Self, 'cubx-panels.ini', 'Panels_');
```

Both families also have overloads accepting a `TCustomIniFile` / `TIniFile` instance:

```pascal
var
  Ini: TIniFile;
begin
  Ini := TIniFile.Create('cubx-layout.ini');
  try
    CubxIniSavePositions(Self, Ini, 'Main_');
    CubxIniLoadPositions(Self, Ini, 'Main_');
  finally
    Ini.Free;
  end;
end;
```

### Windows registry (`CubxDock`)

```pascal
uses CubxDock, Windows;

CubxRegSavePositions(Self, HKEY_CURRENT_USER,
  'Software\MyCompany\MyApp\Layout');
CubxRegLoadPositions(Self, HKEY_CURRENT_USER,
  'Software\MyCompany\MyApp\Layout');
```

The root key parameter is `HKEY` (not a 32-bit integer), so 64-bit handles work correctly. Registry persistence is available for dockable windows via `CubxDock`; panel-specific registry wrappers are not provided (use INI, or the base registry routines for window positions).

### Custom persistence

`CubxCustomSavePositions` / `CubxCustomLoadPositions` take read/write callback procedures (`TCubxPositionReadIntProc`, `TCubxPositionReadStringProc`, `TCubxPositionWriteIntProc`, `TCubxPositionWriteStringProc`) plus an extra data pointer, letting you store positions in your own settings layer.

### Practical notes

- Load positions **after** forms/controls are created and have their names assigned; saving should happen after the layout has been arranged (`ArrangeToolbars`/`UpdateDockablePanelsDockPos` if called explicitly).
- The position routines persist the dockable window's `DockPos`, `DockRow`, `Floating`, `LastDock`, client/floating sizes, and DPI value; see the `rv*` value names in the sources (`CubxDock.pas`, `CubxDockPanels.pas`, `CubxToolWindow.pas`).
- Multiple layouts can be handled by using distinct section prefixes/filenames or by the `TCubxCustomizer` layout APIs (see [Skins and customizer](skins-and-customizer.md)).
