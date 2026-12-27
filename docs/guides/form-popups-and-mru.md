# Form Popups and MRU

## Form-linked popup menus (`CubxFormPopupMenu`)

`TCubxFormPopupMenu` descends from `TPopupMenu` and hosts a `TCustomForm` inside a wrapper popup form (roll-down/pop-up style). It is used for rich drop-downs such as the color picker menu or any form-based popup.

Key properties:

- `PopupForm: TCustomForm` — the form displayed in the popup.
- `BorderStyle: TCubxPopupBorderStyleType` (`pbsFrame`, `pbsSizeableBottom`, `pbsSizeableRight`, `pbsSizeableRightBottom` — see API ref).
- `PopupFocus`, `ShowShadows`, `AutoSize`.
- Events: `OnBeforePopup` (`TCubxRollDownEvent`), `OnBeforeClosePopup` (`TCubxRollUpEvent`), `OnClosePopup` (`TCubxRollUpEvent`), `OnGetPopupFormClass` (`TCubxGetFormClassEvent`).

Methods:

- `PopUp(X, Y)`, `PopupEx(X, Y, ForceFocus)`, `PopupEx(PopupControl, ForceFocus)`
- `ClosePopup(Selected: Boolean)`
- `AddCloseNotification(AObject)` / `RemoveCloseNotification(AObject)` — objects notified when the popup closes.
- `PopupForm` property, and the inherited `PopupComponent` component context from `TPopupMenu`.

Example:

```pascal
uses CubxFormPopupMenu, MyPopupFormUnit;

FormPopup := TCubxFormPopupMenu.Create(Self);
FormPopup.PopupForm := TMyPopupForm.Create(Self); // a TCustomForm descendant

FormPopup.OnBeforePopup := @FormPopupBeforePopup;
FormPopup.OnClosePopup := @FormPopupClosed;

FormPopup.PopupEx(SomeControl, True);
```

Related public classes in the same unit: `TCubxPopupSizeGrip`, `TCubxWrapperPopupForm`, `TCubxCustomWrapperPopupForm`, and `TCubxPopupFormState`. The unit also exposes the global `CubxActiveFormPopupMenu` tracking the active form popup and the optional animation hook `CubxAnimateWindowProc` (nil by default; popups appear immediately unless a backend is assigned).

### Notes

- The wrapper popup form is borderless/icon-less and positioned relative to the popup control; it hosts the user form modeless while the popup is tracked.
- `PopupComponent` and `PopupForm` are managed automatically; do not free the popup form while the menu is open.
- Esc and click-outside handling follow LCL message routing; if you need custom close behavior use `OnBeforeClosePopup` / `OnClosePopup` or `ClosePopup`.

## Most-recently-used lists (`CubxMDIMRU`)

`TCubxMRUList` is a `TComponent` managing a string list of recent files/entries and generating MRU menu items; `TCubxMRUListItem` is the item class; `TCubxSkinMRUListItem`/`TCubxSkinMRUItem` are the skin variants.

Properties:

- `Items: TStrings` — the MRU entries; assign a `TStringList` you own/keep.
- `MaxItems` (default `4`), `Prefix`, `AddFullPath` (default `True`), `HidePathExtension` (default `True`).
- `OnClick` (`TCubxMRUListClickEvent`), `OnChange`.

Methods:

- `Add(Filename)`, `Remove(Filename)` — update the list and notify.
- `LoadFromIni(Ini, Section)` / `SaveToIni(Ini, Section)`
- `LoadFromRegIni(Ini, Section)` / `SaveToRegIni(Ini, Section)` (registry-backed `TRegIniFile`)

Example using the engine MRU list and its menu item:

```pascal
uses CubxMDIMRU, CubxItem;

MRUList := TCubxMRUList.Create(Self);
MRUList.Items := FRecentFiles; // TStringList owned by the form
MRUList.MaxItems := 8;
MRUList.OnClick := @MRUItemClick;

MRUItem := TCubxMRUListItem.Create(Self);
MRUItem.MRUList := MRUList;
FileMenu.Add(MRUItem);
```

Or use the self-contained skin MRU item (it creates its own child `TCubxSkinMRUItem`s):

```pascal
var
  SkinMRU: TCubxSkinMRUListItem;
begin
  SkinMRU := TCubxSkinMRUListItem.Create(Self);
  SkinMRU.MaxItems := 8;
  SkinMRU.OnClick := @SkinMRUItemClick; // (Sender; const Filename: string)
  FileMenu.Add(SkinMRU);
  SkinMRU.MRUAdd('document.txt');
end;
```

`TCubxMRUList` raises `OnClick` with the selected filename; `Add` moves an existing entry to the top and trims the list to `MaxItems`. `TCubxSkinMRUListItem` offers `MRUAdd`, `MRURemove`, `MRUClick`, `IndexOfMRU`, `GetMRUFilenames`, `LoadFromIni` and `SaveToIni`; `TCubxSkinMRUItem` is the child item it creates (it is not intended to be added directly).

## Popup menu utility classes

For ordinary non-form popups use `TCubxPopupMenu` (`CubxItem.pas`) described in [Items, toolbars and menus](items-toolbars-menus.md). `CubxFormPopupMenu` is for form-hosted drop-downs; prefer it when the popup content is a full form with custom controls, and `TCubxPopupMenu` for simple item lists.
