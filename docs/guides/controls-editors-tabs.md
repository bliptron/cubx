# Controls, Editors and Tabs

## Standard controls (`CubxControls`)

All controls descend from LCL controls and add skin-aware painting and Cubx event extensions:

| Class | Description |
|---|---|
| `TCubxPanel` / `TCubxCustomPanel` | Panel with optional custom background painting; properties include `Caption`, `TBXStyleBackground`, `BorderType`, `Borders`, `HotTrack`, `ShowCaption`, `OnDrawBackground` |
| `TCubxGroupBox` / `TCubxCustomGroupBox` | Group box with skin-aware frame/caption |
| `TCubxTextObject` / `TCubxCustomLabel` / `TCubxLabel` | Skin-painted text/label control with glyph, alignment, underline/link support (`LinkText`, `LinkTextParams`, `ExecuteLink`) |
| `TCubxButton` / `TCubxCustomButton`, `TCubxSpeedButton` / `TCubxCustomSpeedButton` | Push/speed buttons with glyph, caption, glow and custom-draw events |
| `TCubxCheckBox`, `TCubxRadioButton`, `TCubxRadioGroup` | Check/radio controls and radio group (`GroupIndex`, `AllowAllUp`, `StateChanged`) |
| `TCubxProgressBar` / `TCubxCustomProgressBar` | Skin-painted progress bar (caption options, progress text) |
| `TCubxTrackBar` | Skin-painted track bar with tick marks and thumb state |

Common painting hooks: `OnDraw`, `OnDrawCaption`, `OnDrawHint`, `OnGetImageIndex` (where published), and `TCubxPaintStage` (`pstPrePaint`, `pstPostPaint`). Use `CubxGetControlDPI(Control)` and `CubxScaleDPI`/`CubxScaleSize` for DPI-aware custom painting.

Example:

```pascal
uses CubxControls;

Btn := TCubxButton.Create(Self);
Btn.Parent := Self;
Btn.Caption := 'Save';
Btn.Images := MyImageList;
Btn.ImageIndex := 0;
Btn.OnClick := @SaveClick;
```

## Editors (`CubxEditors`, `CubxExtEditors`)

`CubxEditors.pas` provides:

- `TCubxUnicodeEdit` — base Unicode edit control.
- `TCubxEdit` — skin-aware edit with optional edit button (`TCubxButtonEdit`, `TCubxEditButton`).
- `TCubxSpinEdit` — spin edit with `TCubxSpinEditOptions` (`MinValue`, `MaxValue`, `Increment`, `Decimal`, `Prefix`, `Postfix`, `MouseWheel`, `Value`, `ValueSnap`, `ValueType` using `TCubxSpinType` values; `Value` and `OnValueChanged` are exposed on `TCubxSpinEdit`).
- `TCubxButtonEdit` — edit with an embedded button.
- `TCubxComboBox` — combo box with skin-aware drop-down button.
- `TCubxListBox` — list box with skin-aware item drawing and custom draw events.
- `TCubxCheckListBox` — check-list box.
- Toolbar edit item classes (e.g. `TCubxSkinEditItem`) are in the same unit; extended edit items are in `CubxExtItems`.

`CubxExtEditors.pas` provides:

- `TCubxColorEdit` and `TCubxColorEditButton` — color edit that opens the color picker popup/dialog; properties on `TCubxColorEdit` are `SelectedColor`, `SelectedFormat`, `ColorButton` and `OnSelectedColorChanged` (the underlying `TCubxColorEditButton` exposes `SelectedColor`).
- `TCubxFontComboBox` / `TCubxFontComboBoxPreview` — font picker combo with preview control.
- `TCubxColorListBox` — color list box with style options (`TCubxColorListBoxStyle`).
- Helper routines `CubxFillFontNames`, `CubxDrawCheckeredBackground`, `CubxDrawColorDropDownButton`, `CubxIsWindowsXP`.

Example:

```pascal
uses CubxExtEditors, CubxColorPickerForm;

ColorEdit := TCubxColorEdit.Create(Self);
ColorEdit.Parent := Self;
ColorEdit.Left := 16;
ColorEdit.Top := 16;
ColorEdit.Width := 140;
```

The color picker form is `TCubxColorPickerForm` in `CubxColorPickerForm.pas`; its palette tab is a code-drawn colour swatch grid (no binary resource).

## Tabs (`CubxTabs`)

Cubx tabs are built on the item/toolbar/skin infrastructure:

- `TCubxTabSet` / `TCubxCustomTabSet` — tab strip with active-tab management:
  - `ActiveTabIndex`, `ActiveTab`, `TabPosition` (`ttpTop`/`ttpBottom`), `TabAutofit`, `TabAutofitMaxSize`, `TabBackgroundBorders`, `TabBackgroundColor`, `TabCloseButton` (`tcbNone`, `tcbActive`, `tcbAll`, `tcbOnHotTrack`), `TabCloseButtonImageIndex`, `TabCloseMiddleClick`, `TabDragReorder`, `TabMaxSize`, `TabVisible`, `ActiveTabVisibleOnResize`, `TabToolbar`.
  - Events: `OnActiveTabChange`, `OnActiveTabChanging`, `OnActiveTabReorder`, `OnActiveTabReordering`.
- `TCubxTabControl` / `TCubxCustomTabControl` — tab control that hosts pages/sheets and Cubx items.
- `TCubxTabSheet` — page container associated with a tab item.
- `TCubxTabItem` — skin item representing a tab (caption, image, close button support).
- `TCubxTabToolbar` / `TCubxTabToolbarView` — internal toolbar/view supporting the tab strip.

Typical code-built usage:

```pascal
uses CubxTabs;

TabControl := TCubxTabControl.Create(Self);
TabControl.Parent := Self;
TabControl.Align := alClient;

// Tab sheets are TCubxTabSheet; each sheet exposes Items/Caption and hosts child controls.
```

See [`docs/api/CubxTabs.md`](../api/CubxTabs.md) for the complete property/event list (the tab classes expose many published properties inherited from the compound items control). For tab item management you can work with the item tree (`Items`) or the `ActiveTab*` helpers.
