# Skins and Customizer

## Skin engine overview

`CubxSkins.pas` provides the skin model and global manager:

- `CubxSkinManager` — lazy global accessor returning the `TCubxSkinManager` singleton.
- `TCubxSkinManager` — registry of skins, active skin, switch notifications and persistence:
  - `AddSkin(SkinName, SkinClass)` / `AddSkin(SkinOptions: TStrings)` / `AddSkinFromFile(Filename)`
  - `SetSkin(SkinName)`, `SetToDefaultSkin`
  - `CurrentSkin`, `CurrentSkinName`, `SkinsList`, `OnSkinChange`
  - `LoadFromFile(Filename)` / `SaveToFile(Filename)` (skin options persistence)
  - `AddSkinNotification` / `RemoveSkinNotification` / `BroadcastSkinNotification`
  - `GetSkinType(AControl)` (`sknSkin`, `sknWindows`, `sknNone`)
- `TCubxSkinSwitcher` — component with `Skin: string` and `OnSkinChange`; assign `Skin := 'Office 2007 Blue'` to switch and get notified.
- `TCubxSkinOptions` — the option matrix for a skin: `TCubxSkinOptionEntry` entries (colors, fill type, etc.), `TCubxSkinOptionCategory` categories exposing `Body`, `Borders`, `TextColor`, and component/state selection through `Options(...)`.
- Paint helpers: `CubxPaintSkinBackground`, `CubxPaintSkinBorders`, `CubxDrawXPText`, `CubxCalcXPText`, gradient helpers, colour helpers (`CubxGetRGB`, `CubxRGBToColor`, `CubxLighten`, `CubxBlendColors`, `CubxMixColors`, `CubxColorToHTML`).

## Built-in skins

Include `CubxDefaultSkins` in `uses` (or ensure it is linked) so the initialization section registers the fourteen built-in skins:

`Default`, `Aluminum`, `Athen`, `Dream`, `Eos`, `Human`, `Leopard`, `Xito`, `Chrome`, `Pastel`, `Office XP`, `Office 2003`, `Office 2007 Blue`, `Office 2007 Black`, `Office 2007 Silver`.

```pascal
uses CubxSkins, CubxDefaultSkins;

// At program startup or form creation:
CubxSkinManager.SetSkin('Office 2007 Blue');
// or:
CubxSkinManager.SetSkin('Default'); // Windows themed backend
```

`Default` selects the Windows theme backend (`sknWindows`, falling back to `sknNone` when themes are disabled). Any other registered skin switches to the skin backend (`sknSkin`).

### Skin switcher component

```pascal
uses CubxSkins;

SkinSwitcher := TCubxSkinSwitcher.Create(Self);
SkinSwitcher.Skin := 'Office 2007 Blue';
SkinSwitcher.OnSkinChange := @SkinChanged;
```

Changing `Skin` calls the manager; the component receives the skin-change notification and fires `OnSkinChange`.

## Creating a custom skin

1. Derive a class from `TCubxSkinOptions` and override `FillOptions` (see `CubxDefaultSkins.pas` for the built-in pattern).
2. Fill `Options(Component, State)` categories — set `Body`, `Borders`, `TextColor`, and `SkinName`.
3. Register it with `CubxSkinManager.AddSkin('My Skin', TMySkin);` or load an options file with `AddSkinFromFile`.
4. Activate with `CubxSkinManager.SetSkin('My Skin')`.

Inspect the API declarations in [`docs/api/CubxSkins.md`](../api/CubxSkins.md) and [`docs/api/CubxDefaultSkins.md`](../api/CubxDefaultSkins.md) for the exact option fields (`TCubxSkinOptionEntry`: `SkinType`, `Color1`..`Color4`; `Fill(...)`; skin components `sknc*` and states `skns*`).

## Customizer component

`CubxCustomizer.pas` provides the customization engine and `CubxCustomizerForm.pas` the concrete three-tab form (Toolbars / Commands / Shortcuts).

```pascal
uses CubxCustomizer, CubxCustomizerForm;

Customizer := TCubxCustomizer.Create(Self);
Customizer.Images := MyImageList;
Customizer.MenuBar := MenuToolbar; // optional menu-bar toolbar to customize

// show the customize dialog or embed it in a panel
Customizer.Show;
// or: Customizer.ShowEmbedded(HostPanel);
```

Published properties include `Images`, `Items` (root item tree), `MenuBar`, `BlankSeparators`, `SaveFormState`, and events `OnShow`, `OnClose`, `OnCreateCustomizeForm`, `OnGetCustomizeForm`, `OnLoad`, `OnSave`, `OnLayoutLoad`, `OnLayoutSave`, `OnGetShortcutsList`, `OnIconOptionsChange`, `OnSkinChange`.

Methods:
- `Show`, `ShowEmbedded(AParent)`, `Close`
- `Load` / `Save` with `TCustomIniFile`, `OptionsList: TStrings` or filename overloads, optional `LoadLastLayout`/`SaveLastLayout`
- `LoadLayout` / `SaveLayout` / `DeleteLayout` for named layouts (same three overload forms)
- `Reset` restores default item/shortcut state
- `Layouts: TStringList` lists available layouts; `CustomizeForm` exposes the active form

Typical use: assign `Images` and `MenuBar`, call `Load('cubx-customizer.ini')` at startup, call `Save(...)` on shutdown; enable `Customizable` on toolbars you want the user to rearrange.

## Skin + toolbar/dock integration

- Toolbars (`TCubxSkinToolbar`) have `DisplayMode`, `Customizable`, `OnDrawBackground`, `OnItemNotification`, and skin-aware painting automatically via the active skin.
- Docks/panels/tool windows participate in skin painting when their skin classes are used (`TCubxSkinDock`, `TCubxSkinToolbar`, `TCubxSkinToolWindow`, `TCubxDockablePanel`).
- Changing the skin broadcasts `WM_CUBXSKINCHANGE`; Cubx controls invalidate/repaint automatically. If you keep custom-drawn controls, listen for skin changes via `TCubxSkinSwitcher.OnSkinChange` or `TCubxSkinManager.OnSkinChange`.

## Notes and limits

- The Delphi/VCL styles backend is intentionally not part of this LCL-only build; `sknDelphiStyle` is retained only as an enum value and no code path selects it.
- Some skins or skin options can be saved/loaded with `CubxSkinManager.SaveToFile` / `LoadFromFile`; see `CubxSkins` API for the `Skin` section format.
