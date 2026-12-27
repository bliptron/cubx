# Items, Toolbars and Menus

Cubx uses an item tree to populate toolbars, menu bars, popup menus and tab containers. `TCubxItem` is the base class; `CubxSkinItems` supplies the skin-painted item family.

## Item classes

| Unit | Class | Purpose |
|---|---|---|
| `CubxItem` | `TCubxItem` | Base item: caption, hint, images, image index, enabled/checked/visible, shortcut, options, child `Items`, `OnClick`, `OnPopup`, `OnSelect` |
| `CubxItem` | `TCubxRootItem` | Root container exposed by toolbars/menus (`Items` property) |
| `CubxItem` | `TCubxSubmenuItem` | Item that opens a submenu of child items |
| `CubxItem` | `TCubxSeparatorItem` | Separator line |
| `CubxSkinItems` | `TCubxSkinRootItem` | Skin-aware root item |
| `CubxSkinItems` | `TCubxSkinCustomItem`, `TCubxSkinItem` | Skin-painted item base / plain item |
| `CubxSkinItems` | `TCubxSkinSubmenuItem` | Skin submenu item |
| `CubxSkinItems` | `TCubxSkinLabelItem`, `TCubxSkinRightAlignSpacerItem` | Label / spacer items |
| `CubxSkinItems` | `TCubxSkinColorItem`, `TCubxSkinColorPalette`, `TCubxSkinToolPalette` | Color / tool palettes |
| `CubxSkinItems` | `TCubxSkinSystemMenuItem`, `TCubxSkinChevronItem`, `TCubxSkinTitleToolbar`, `TCubxSkinTitleBar` | System menu / chevron / title-bar items |
| `CubxEditors` | `TCubxSkinEditItem`, `TCubxSkinSpinEditItem` | Skin edit and spin edit items embedded in toolbars |
| `CubxExtItems` | `TCubxEditItem` | Base editable text item (`TCubxEditItemViewer` and action link in the same unit) |
| `CubxExtItems` | `TCubxVisibilityToggleItem` | Show/hide toggle item |

## Adding items to a toolbar

```pascal
uses CubxToolbar, CubxItem, CubxSkinItems;

StdToolbar := TCubxToolbar.Create(Self);
StdToolbar.Name := 'StdToolbar';
StdToolbar.Images := MyImageList;
StdToolbar.Parent := TopDock;
StdToolbar.DockPos := 10;

// Plain item
Item := TCubxItem.Create(Self);
Item.Caption := 'Open';
Item.Hint := 'Open file';
Item.ImageIndex := 0;
Item.OnClick := @OpenClick;
StdToolbar.Items.Add(Item);

// Separator
StdToolbar.Items.Add(TCubxSeparatorItem.Create(Self));
```

`TCubxItem` is a `TComponent`; assign an owner so the item is freed with the form. The toolbar owns the view side once the item is added to `Items`.

### Skin-painted items

Use `TCubxSkinItem`, `TCubxSkinSubmenuItem`, `TCubxSeparatorItem` (or `TCubxSkinCustomItem`) when the application uses Cubx skins. `TCubxSkinItem` publishes the same semantic surface as `TCubxItem` plus skin/title-bar-specific options.

### Item properties and events (common surface)

- `Caption`, `Hint`, `HelpContext`, `Enabled`, `Visible`, `Checked`, `AutoCheck`, `RadioItem`, `GroupIndex`
- `Images`, `ImageIndex`, `SubMenuImages`, `DisplayMode` (`nbdmDefault`, `nbdmTextOnly`, `nbdmTextOnlyInMenus`, `nbdmImageAndText`)
- `ShortCut`, `Action`, `LinkSubitems`, `Options`/`MaskOptions`/`InheritOptions` (`TCubxItemOptions`)
- `Items[Index]`, `Count`, `Add`, `Insert`, `Remove`, `Delete`, `Clear`, `IndexOf`, `ContainsItem`
- `OnClick`, `OnPopup`, `OnSelect`; `Click`, `PostClick`, `Popup(...)`, `GetShortCutText`
- `RegisterNotification`/`UnregisterNotification` for item-tree change notifications

### Submenus and menus

```pascal
var
  FileMenu, ExitItem: TCubxItem;
begin
  MenuToolbar := TCubxToolbar.Create(Self);
  MenuToolbar.Name := 'MenuToolbar';
  MenuToolbar.MenuBar := True;
  MenuToolbar.Images := MyImageList;
  MenuToolbar.Parent := TopDock;
  MenuToolbar.DockPos := 10;

  FileMenu := TCubxSkinSubmenuItem.Create(Self);
  FileMenu.Caption := '&File';
  MenuToolbar.Items.Add(FileMenu);

  ExitItem := TCubxSkinItem.Create(Self);
  ExitItem.Caption := 'E&xit';
  ExitItem.OnClick := @ExitClick;
  FileMenu.Add(ExitItem);
end;
```

For a non-menu-bar toolbar set `MenuBar := False` (default). Useful toolbar properties: `Images`, `Items`, `DisplayMode` (`tbdmSelectiveCaption`, `tbdmImageOnly`, `tbdmImageAboveCaption`, `tbdmTextOnly`), `ShrinkMode` (`tbsmChevron`, etc.), `ChevronHint`, `ChevronMoveItems`, `ChevronPriorityForNewItems`, `FloatingWidth`, `MaxSize`, `Customizable`, `ProcessShortCuts`, `UpdateActions`, `MenuBar`, `LinkSubitems`, `OnDrawBackground`, `OnItemNotification`, `OnShortCut`, `OnCanResize`.

Concrete toolbar classes: `TCubxToolbar`, `TCubxSkinToolbar`, `TCubxSkinStatusBar`, `TCubxSkinTitleBar`, `TCubxSkinCompoundBar` (custom bases: `TCubxCustomToolbar`, `TCubxSkinCustomToolbar`, etc.).

## Popup menus

`TCubxPopupMenu` (`CubxItem.pas`) descends from `TPopupMenu` and owns a `TCubxRootItem` as `Items`:

```pascal
uses CubxItem, CubxSkinItems;

Popup := TCubxPopupMenu.Create(Self);
Item := TCubxItem.Create(Self);
Item.Caption := 'Properties...';
Item.OnClick := @PropertiesClick;
Popup.Items.Add(Item);

SomeControl.PopupMenu := Popup;
```

You can also open an item popup programmatically with `Item.Popup(X, Y, TrackRightButton, Alignment, ReturnClickedItemOnly)` (returns the clicked item or `nil`).

For form-hosted popups see [Form popups and MRU](form-popups-and-mru.md).

## Selection and item-to-action wiring

- `OnClick` receives the clicked item via `Sender`; check `Checked`/`RadioItem` for toggle behavior.
- `AutoCheck := True` toggles `Checked` automatically; `GroupIndex` coordinates radio behavior.
- `Action` links a `TBasicAction`; action updates propagate to `Caption`, `Enabled`, `Checked`, `ImageIndex` where linked.
- Shortcut handling: set `ShortCut` on items and enable `ProcessShortCuts` on the toolbar for non-menu toolbars; `TCubxToolbar.IsShortCut(Message)` can be called from the form's shortcut dispatch.
- `Items.BeginUpdate`/`EndUpdate` (or toolbar `BeginUpdate`/`EndUpdate`) avoids repeated relayouts when inserting many items.

## Text, glyphs and options

- `DisplayMode` controls whether captions/glyphs are shown; the toolbar `DisplayMode` can override per item.
- `Images` on items/toolbars is a `TCustomImageList`; `ImageIndex` selects the glyph. `SubMenuImages` is available for submenu arrows/images.
- `Options` is a `TCubxItemOptions` set controlling item behaviour (`tbo...` values); use `MaskOptions` to force option bits and `InheritOptions` to inherit from parent items.
- Hints are painted by the stock hint bitmap and dispatched through `CMHintShow`; set `Hint` on items or toolbars.

## Custom drawing

Use `OnDraw` / `OnDrawBackground` / `OnDrawCaption` events (types `TCubxDrawEvent`, `TCubxDrawPosEvent`, etc. in the API reference) and inspect the `PaintStage` (`pstPrePaint`, `pstPostPaint`) to paint before or after the default rendering. `PaintDefault` can be set to `False` to suppress the built-in paint for that stage/area.
