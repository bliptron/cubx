# Getting Started

## Requirements

- Lazarus 4.8 / FPC 3.2.2.
- Windows target: currently `x86_64-win64` (win32 widgetset).
- LCL package only — no external UI library dependency.

## Installing / building the packages

From this repository root:

```bash
lazbuild --build-mode=Default packages/cubx.lpk
lazbuild --build-mode=Default packages/cubxdsgn.lpk
```

In the Lazarus IDE:

- Open `packages/cubx.lpk` (runtime package). Compile/install it if you want the Cubx palette, or simply add it as a project dependency.
- Open `packages/cubxdsgn.lpk` (design-time package) and install it to register the **Cubx** component palette and the image-index property editor.

For a project using `lazbuild`, list `cubx` in the project's required packages (or add the package as a dependency in the Project Inspector).

## Units you will normally use

| Need | Unit(s) |
|---|---|
| Dock sites and position persistence | `CubxDock`, `CubxDockPanels` |
| Dockable tool windows | `CubxToolWindow` |
| Toolbars, status/title bars | `CubxToolbar` |
| Items / menu items | `CubxItem`, `CubxSkinItems`, `CubxExtItems` |
| Skins | `CubxSkins`, `CubxDefaultSkins` |
| Standard controls | `CubxControls` |
| Editors | `CubxEditors`, `CubxExtEditors` |
| Tabs | `CubxTabs` |
| Popup menus and form popups | `CubxItem` (`TCubxPopupMenu`), `CubxFormPopupMenu` |
| Customizer | `CubxCustomizer`, `CubxCustomizerForm` |
| DPI helpers | `CubxDpi` |
| MRU | `CubxMDIMRU` |
| Page scroller | `CubxPageScroller` |
| Image-list helpers | `CubxImageList` |
| Design-time registration | `CubxReg` (design package only) |

`CubxCommon` is pulled in transitively by most units; `CubxHook` is an internal helper unit used by the dock engine. `CubxDpi` should be in `uses` when you call any DPI helper directly.

## Initialization order

1. **Opt into DPI awareness early**, before any window is created:

   ```pascal
   program MyApp;

   {$mode objfpc}{$H+}

   uses
     Interfaces, Forms, CubxDpi, MainUnit;

   begin
     CubxSetProcessDpiAwareness(True);
     Application.Initialize;
     Application.CreateForm(TMainForm, MainForm);
     Application.Run;
   end.
   ```

   Notes:
   - `CubxSetProcessDpiAwareness(True)` requests per-monitor v2 awareness (falls back to the classic opt-in on older systems).
   - `CubxIsProcessDpiAware` queries the real process awareness (`GetProcessDpiAwareness` on Windows 8.1+, `IsProcessDPIAware` fallback on older Windows). See [HighDPI and scaling](guides/high-dpi.md) and [Limitations](limitations.md).

2. **Link the default skins** if you want the built-in skin names. Add `CubxDefaultSkins` to `uses` of the program or main form unit so its initialization section registers the fourteen built-in skins with the global `CubxSkinManager`:

   ```pascal
   uses ..., CubxSkins, CubxDefaultSkins;
   ```

   Built-in names: `Default`, `Aluminum`, `Athen`, `Dream`, `Eos`, `Human`, `Leopard`, `Xito`, `Chrome`, `Pastel`, `Office XP`, `Office 2003`, `Office 2007 Blue`, `Office 2007 Black`, `Office 2007 Silver`.

3. **Choose a skin** (optional; the default uses Windows theming):

   ```pascal
   CubxSkinManager.SetSkin('Office 2007 Blue');
   ```

   Or at runtime set `Skin` on a `TCubxSkinSwitcher` component.

## Minimal code-built form

This example creates a dock with a toolbar and one dockable panel. All controls are built in code, so there is no `.lfm`/`.dfm` dependency.

```pascal
unit MainUnit;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, ExtCtrls,
  CubxCommon, CubxDock, CubxDockPanels, CubxToolbar, CubxToolWindow,
  CubxItem, CubxSkinItems, CubxSkins, CubxDefaultSkins;

type
  TMainForm = class(TForm)
    procedure FormCreate(Sender: TObject);
  private
    TopDock: TCubxDock;
    LeftDock: TCubxMultiDock;
    StdToolbar: TCubxToolbar;
    SidePanel: TCubxDockablePanel;
  end;

var
  MainForm: TMainForm;

implementation

procedure TMainForm.FormCreate(Sender: TObject);
var
  Btn: TCubxItem;
begin
  Caption := 'Cubx sample';
  Width := 900;
  Height := 600;

  // Top dock for toolbars
  TopDock := TCubxDock.Create(Self);
  TopDock.Name := 'TopDock';
  TopDock.Position := dpTop;
  TopDock.LimitToOneRow := False;
  TopDock.Parent := Self;

  // Toolbar docked in TopDock
  StdToolbar := TCubxToolbar.Create(Self);
  StdToolbar.Name := 'StandardToolbar';
  StdToolbar.Parent := TopDock;
  StdToolbar.DockPos := 10;
  StdToolbar.DockMode := dmCannotFloat;

  Btn := TCubxItem.Create(Self);
  Btn.Caption := 'Hello';
  Btn.Hint := 'A toolbar item';
  // Btn.OnClick := @YourClickHandler;
  StdToolbar.Items.Add(Btn);

  // Left multi-dock hosting a dockable panel
  LeftDock := TCubxMultiDock.Create(Self);
  LeftDock.Name := 'LeftDock';
  LeftDock.Position := dpxLeft;
  LeftDock.Parent := Self;
  LeftDock.Align := alLeft;
  LeftDock.Width := 240;

  SidePanel := TCubxDockablePanel.Create(Self);
  SidePanel.Name := 'SidePanel';
  SidePanel.Caption := 'Explorer';
  SidePanel.Parent := LeftDock;
  SidePanel.Width := 240;
end;

end.
```

Key points in this example:

- A dock is named (`Name` is required for position persistence).
- A `TCubxDock` with `Position := dpTop` arranges horizontal bars; toolbars are parented to it.
- A `TCubxMultiDock` hosts `TCubxDockablePanel` children separated by automatic splitter bars.
- `TCubxItem` is created with an owner (the form keeps it alive); adding it to `Toolbar.Items` places it on the toolbar.

## Next steps

- Add docking/undocking and save/restore positions: [Docking and persistence](guides/docking-and-persistence.md).
- Add menus, submenus, glyphs and separators: [Items, toolbars and menus](guides/items-toolbars-menus.md).
- Apply a skin or create a custom skin: [Skins and customizer](guides/skins-and-customizer.md).
- Use the built-in controls and editors: [Controls, editors and tabs](guides/controls-editors-tabs.md).
- Review [Limitations and platform notes](limitations.md) before relying on design-time editors or dropped legacy members.
