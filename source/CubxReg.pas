{
 This file is part of the Cubx component library.

 MIT License

 Copyright (c) 2026 The Cubx authors

 Permission is hereby granted, free of charge, to any person obtaining a copy
 of this software and associated documentation files (the "Software"), to deal
 in the Software without restriction, including without limitation the rights
 to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 copies of the Software, and to permit persons to whom the Software is
 furnished to do so, subject to the following conditions:

 The above copyright notice and this permission notice shall be included in
 all copies or substantial portions of the Software.

 THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 THE SOFTWARE.
}

unit CubxReg;

{$mode objfpc}{$H+}

{ Design-time registration (phase 10 / item 10 - best-effort; may lag
  runtime per the plan).

  The unit mirrors the legacy design library's registration unit, adapted
  to the LCL/Lazarus surface:

  - The registration procedures (RegisterComponents / RegisterNoIcon /
    RegisterClasses / RegisterPropertyEditor) come from the LCL
    Classes unit - the same API names the legacy design side calls.
  - The legacy design's items editor (built on the legacy design engine's
    Delphi-only item-editor form machinery, with the per-item
    engine-side registration calls) drops: no ported counterpart
    exists in the tree. The item classes still register
    (palette-hidden), so they remain usable at runtime.
  - The component-editor registrations drop with the items editor
    (same reason).
  - The image-name property editor drops: the LCL image lists carry
    no named-image surface (no name-by-index API to bind to).
  - The image-index property editor ports onto the Lazarus property
    editor surface: the integer-property base maps to the Lazarus
    ordinal-integer editor base; the list-drawing virtuals carry
    the Lazarus signatures (the legacy design's custom
    property-list-drawing interface has no LCL counterpart - the
    ported editor draws through the inherited surface).
  - The demand-load-state switch drops (no demand loading under the
    LCL).
  - The MDI window item class drops with the MDI deferral (the accessibility decision).
}

interface

uses
  Classes, Graphics, ImgList, PropEdits,
  CubxControls, CubxDock, CubxDockPanels, CubxCustomizer, CubxEditors,
  CubxExtEditors, CubxExtItems, CubxFormPopupMenu, CubxItem, CubxMDIMRU,
  CubxPageScroller, CubxSkinItems, CubxTabs, CubxToolbar, CubxToolWindow;

type
  { TCubxImageIndexEditor }

  TCubxImageIndexEditor = class(TIntegerPropertyEditor)
  public
    function GetAttributes: TPropertyAttributes; override;
    procedure GetValues(Proc: TGetStrProc); override;
    function GetImageListAt(Index: Integer): TCustomImageList; virtual;

    { The list-drawing virtuals carry the Lazarus signatures; the
      legacy design's custom property-list-drawing interface has no LCL
      counterpart (header NOTE). }
    procedure ListMeasureHeight(const AValue: ansistring; Index: Integer;
      ACanvas: TCanvas; var AHeight: Integer); override;
    procedure ListMeasureWidth(const AValue: ansistring; Index: Integer;
      ACanvas: TCanvas; var AWidth: Integer); override;
    procedure ListDrawValue(const AValue: ansistring; Index: Integer;
      ACanvas: TCanvas; const ARect: TRect;
      AState: TPropEditDrawState); override;
  end;

procedure Register;

implementation

uses
  SysUtils, TypInfo;

{ TCubxImageIndexEditor }

function TCubxImageIndexEditor.GetAttributes: TPropertyAttributes;
begin
  Result := [paMultiSelect, paValueList, paRevertable];
end;

function TCubxImageIndexEditor.GetImageListAt(Index: Integer):
  TCustomImageList;
begin
  { The legacy design reads the Images property through the type info;
    the port mirrors the mechanism. }
  Result := TCustomImageList(TypInfo.GetObjectProp(GetComponent(Index),
    'Images'));
end;

procedure TCubxImageIndexEditor.GetValues(Proc: TGetStrProc);
var
  ImgList: TCustomImageList;
  I: Integer;
begin
  ImgList := GetImageListAt(0);
  if Assigned(ImgList) then
    for I := 0 to ImgList.Count - 1 do
      Proc(IntToStr(I));
end;

procedure TCubxImageIndexEditor.ListDrawValue(const AValue: ansistring;
  Index: Integer; ACanvas: TCanvas; const ARect: TRect;
  AState: TPropEditDrawState);
var
  ImgList: TCustomImageList;
  X: Integer;
begin
  { NOTE: Index and AState are inherited-signature carriers; the
    legacy design's list draw ignores the selection state and paints
    the full rect - the port mirrors that. }
  ImgList := GetImageListAt(0);
  ACanvas.FillRect(ARect);
  X := ARect.Left + 2;
  if Assigned(ImgList) then begin
    ImgList.Draw(ACanvas, X, ARect.Top + 2, StrToInt(AValue));
    Inc(X, ImgList.Width);
  end;
  ACanvas.TextOut(X + 3, ARect.Top + 1, AValue);
end;

procedure TCubxImageIndexEditor.ListMeasureHeight(const AValue: ansistring;
  Index: Integer; ACanvas: TCanvas; var AHeight: Integer);
var
  ImgList: TCustomImageList;
begin
  ImgList := GetImageListAt(0);
  AHeight := ACanvas.TextHeight(AValue) + 2;
  if Assigned(ImgList) and (ImgList.Height + 4 > AHeight) then
    AHeight := ImgList.Height + 4;
end;

procedure TCubxImageIndexEditor.ListMeasureWidth(const AValue: ansistring;
  Index: Integer; ACanvas: TCanvas; var AWidth: Integer);
var
  ImgList: TCustomImageList;
begin
  ImgList := GetImageListAt(0);
  AWidth := ACanvas.TextWidth(AValue) + 4;
  if Assigned(ImgList) then
    Inc(AWidth, ImgList.Width);
end;

{ Register }

procedure Register;
begin
  { The demand-load-state switch drops - no demand loading under the
    LCL (header NOTE). }

  RegisterComponents('Cubx', [TCubxDock, TCubxMultiDock, TCubxToolbar,
    TCubxToolWindow, TCubxDockablePanel, TCubxTabSet, TCubxTabControl,
    TCubxSkinStatusBar, TCubxPopupMenu, TCubxFormPopupMenu,
    TCubxSkinTitleBar, TCubxLabel, TCubxCheckBox, TCubxRadioButton,
    TCubxButton, TCubxSpeedButton, TCubxProgressBar, TCubxTrackBar,
    TCubxSplitter, TCubxPanel, TCubxGroupBox, TCubxRadioGroup, TCubxEdit,
    TCubxButtonEdit, TCubxSpinEdit, TCubxColorEdit, TCubxComboBox,
    TCubxFontComboBox, TCubxListBox, TCubxCheckListBox, TCubxColorListBox,
    TCubxPageScroller, TCubxCustomizer]);

  RegisterClasses([TCubxTabSheet, TCubxCustomTabSet,
    TCubxCustomTabControl]);

  { The item classes register palette-hidden; the legacy design's
    engine-side per-item registration calls drop (header NOTE). }
  // TCubxItem
  RegisterNoIcon([TCubxItem]);
  RegisterClasses([TCubxItem]);
  // TCubxSubmenuItem
  RegisterNoIcon([TCubxSubmenuItem]);
  RegisterClasses([TCubxSubmenuItem]);
  // TCubxSeparatorItem
  RegisterNoIcon([TCubxSeparatorItem]);
  RegisterClasses([TCubxSeparatorItem]);
  // TCubxSkinRightAlignSpacerItem
  RegisterNoIcon([TCubxSkinRightAlignSpacerItem]);
  RegisterClasses([TCubxSkinRightAlignSpacerItem]);
  // TCubxSkinLabelItem
  RegisterNoIcon([TCubxSkinLabelItem]);
  RegisterClasses([TCubxSkinLabelItem]);
  // TCubxSkinGroupItem
  RegisterNoIcon([TCubxSkinGroupItem]);
  RegisterClasses([TCubxSkinGroupItem]);
  // TCubxSkinColorItem
  RegisterNoIcon([TCubxSkinColorItem]);
  RegisterClasses([TCubxSkinColorItem]);
  // TCubxTabItem
  RegisterNoIcon([TCubxTabItem]);
  RegisterClasses([TCubxTabItem]);
  // TCubxEditItem
  RegisterNoIcon([TCubxEditItem]);
  RegisterClasses([TCubxEditItem]);
  // TCubxSkinSpinEditItem
  RegisterNoIcon([TCubxSkinSpinEditItem]);
  RegisterClasses([TCubxSkinSpinEditItem]);
  // TCubxToolPalette
  RegisterNoIcon([TCubxToolPalette]);
  RegisterClasses([TCubxToolPalette]);
  // TCubxSkinColorPalette
  RegisterNoIcon([TCubxSkinColorPalette]);
  RegisterClasses([TCubxSkinColorPalette]);
  // TCubxMRUListItem
  RegisterNoIcon([TCubxMRUListItem]);
  RegisterClasses([TCubxMRUListItem]);
  { The MDI window item class drops with the MDI deferral (the accessibility decision). }

  { The legacy design registers the image property editors on the
    text-object base so the object inspector previews the glyph for
    the text-object family; the image-name editor drops (no
    named-image surface - header NOTE). }
  RegisterPropertyEditor(TypeInfo(TImageIndex), TCubxTextObject, '',
    TCubxImageIndexEditor);
end;

end.
