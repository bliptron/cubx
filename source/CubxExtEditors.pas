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

unit CubxExtEditors;

{$mode objfpc}{$H+}

{ Extended editors: port of the legacy design ext-editors unit - the color
  edit family (the edit-button glyph painter and the color edit
  control), the font combo box family (the combo box with its MRU
  handling and the floating preview window) and the color list box
  land in pass 4.6b. The picker form shown by the color edit's
  drop-down menu lives in CubxColorPickerForm (skeleton in pass 4.6b;
  the full form lands in pass 4.6c).

  LCL gaps and legacy design gaps handled in this unit:
  - WM_KILLFOCUS is rewritten to LM_KILLFOCUS before dispatch; the
    color edit's kill-focus handler keys to LM_KILLFOCUS (the key
    LCL's own edit controls use).
  - TFontName: the legacy design types font names with an alias that is
    not declared anywhere in the legacy design tree; the port uses plain
    string at every site.
  - IsWindowsXP: the legacy design imports it from its common unit; the
    port declares the check unit-locally (single consumer: the
    preview window's CreateParams).
  - GetColorValues/StandardColorsCount/ExtendedColorsCount: not
    declared anywhere in the legacy design tree; the port synthesizes the
    equivalents - the counts keep the legacy design names and a 49-entry
    name table mirrors the LCL Colors array layout (16 RGBI colors +
    4 extended colors + clNone + clDefault + 27 system colors).
  - FPC rejects the legacy design's direct pointer casts (TObject to
    TColor/Integer and back); every stash/read site bridges through
    PtrUInt (NOTE at the first site of each family).
  - The font-enumeration callback: FPC's FONTENUMEXPROC passes the
    records by var legacy design (the legacy design receives pointers with
    implicit dereference and a DV wrapper around the LOGFONT); the
    record chains flatten accordingly and the stashed record pointer
    is dereferenced explicitly.
  - TPPIScale (the legacy design's scaling method-pointer type) has no
    port counterpart; CubxDrawColorDropDownButton takes the control
    DPI instead (NOTE at the declaration).
  - The legacy design's SpDrawRectangle overload defaults the internal
    border colors to clNone; the port's overload has no defaults, so
    they are passed explicitly (NOTE at the first call site).
  - DrawTextBiDiModeFlags does not exist in the LCL; the RTL flag is
    applied manually (the idiom used throughout this port).
  - ChangeScale: the port's base chain has no ChangeScale; the font
    combo's glyph-reload override is dropped.
  - AutoDropDownWidth: no LCL counterpart (the base class NOTE); the
    font combo's republish and constructor assignment are dropped.
  - The font glyph bitmaps live in the legacy design's binary resources;
    the port's image list stays empty and the drawing code tolerates
    that (out-of-range indices on an empty list are silent no-ops).
  - The eye-dropper cursor lives in the legacy design's binary resources;
    the stock registration drops it (the picker form uses the stock
    cross cursor).
  - LCL's TCustomControl has no Caption; the preview window declares
    its own.
  - GetSystemColor: no port counterpart (pass 4.5c precedent); the
    preview window uses the stock system colors directly.
  - Deferred to later passes: the picker form itself (pass 4.6c). }

{ NOTE: the legacy design switches full boolean evaluation off here with a
  comment claiming the unit depends on short-circuit evaluation; FPC's
  default already matches, so the directive is mirrored explicitly to
  pin the semantics. }
{$BOOLEVAL OFF}

interface

uses
  Windows, SysUtils, Classes, Graphics, Controls, Forms,
  Menus, LCLType, LMessages,
  CubxCommon, CubxSkins, CubxEditors;

type
  TCubxColorListBoxStyle = (
    clbsStandardColors,   // First 16 RGBI colors + 4 additional extended colors
    clbsSystemColors,     // System colors
    clbsIncludeNone,      // Include clNone color
    clbsIncludeDefault,   // Include clDefault color
    clbsCustomColor,      // First color is customizable
    clbsPrettyNames,      // Draw text with pretty names
    clbsNoneAsTransparent // Draw clNone as transparent color
  );
  TCubxColorListBoxStyles = set of TCubxColorListBoxStyle;

  { TCubxColorEditButton }

  TCubxColorEditButton = class(TCubxEditButton)
  private
    FSelectedColor: TColor;
    procedure SetSelectedColor(const Value: TColor);
  protected
    function DoDrawItem(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage): Boolean; override;
    function GetInternalDropDownMenu: TPopupMenu; override;
  public
    property SelectedColor: TColor read FSelectedColor write SetSelectedColor;
  end;

  { TCubxColorEdit }

  TCubxColorEdit = class(TCubxEdit)
  private
    FColorButton: TCubxColorEditButton;
    FSelectedFormat: TCubxColorTextType;
    FOnSelectedColorChanged: TNotifyEvent;
    function GetSelectedColor: TColor;
    procedure SetSelectedColor(const Value: TColor);
    procedure SetSelectedFormat(const Value: TCubxColorTextType);
    { NOTE: the legacy design keys this handler to WM_KILLFOCUS; the LCL
      widgetset rewrites WM_KILLFOCUS to LM_KILLFOCUS before dispatch,
      so the handler is re-keyed to LM_KILLFOCUS (the key LCL's own
      edit controls use). }
    procedure WMKillFocus(var Message: TWMKillFocus); message LM_KILLFOCUS;
  protected
    procedure KeyPress(var Key: Char); override;
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
    procedure DoSelectedColorChanged; virtual;
    procedure UpdateTextFromValue;
    procedure UpdateValueFromText(RevertWhenInvalid: Boolean = True);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property ColorButton: TCubxColorEditButton read FColorButton;
  published
    property Text stored False;
    property SelectedColor: TColor read GetSelectedColor write SetSelectedColor;
    property SelectedFormat: TCubxColorTextType read FSelectedFormat
      write SetSelectedFormat default cttIdentAndHTML;
    property OnSelectedColorChanged: TNotifyEvent read FOnSelectedColorChanged
      write FOnSelectedColorChanged;
  end;

  { TCubxFontComboBox }

  TCubxFontPitch = (ffScalable, ffMonospaced);
  TCubxFontPitchSet = set of TCubxFontPitch;
  TCubxFontType = (ffRaster, ffTrueType, ffOpenType);
  TCubxFontTypeSet = set of TCubxFontType;

  TCubxFontComboBoxPreview = class(TCustomControl)
  private
    { NOTE: LCL's TCustomControl has no Caption property (the legacy design
      republishes the VCL one); the port declares its own. }
    FCaption: string;
    procedure SetCaption(const Value: string);
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Caption: string read FCaption write SetCaption;
    property Font;
  end;

  TCubxFontComboBox = class(TCubxComboBox)
  private
    FFontPreview: Boolean;
    FFontNamePreview: Boolean;
    FMaxMRUItems: Integer;
    FMRUCount: Integer;
    FFilterFontPitch: TCubxFontPitchSet;
    FFilterFontType: TCubxFontTypeSet;
    FPreviewWindow: TCubxFontComboBoxPreview;
    { NOTE: the legacy design types font names as TFontName; that alias is
      not declared anywhere in the legacy design tree, so the port uses
      plain string at every site. }
    FSelectedFont: string;
    FOnFontPreview: TCubxEditGetTextEvent;
    FScaledFontGlyphImgList: TImageList;
    procedure UpdateSelectedFont(AddMRU: Boolean);
    procedure SetFontNamePreview(const Value: Boolean);
    procedure SetSelectedFont(const Value: string);
    procedure SetMaxMRUItems(Value: Integer);
    procedure SetFontPreview(const Value: Boolean);
    procedure SetFilterFontPitch(const Value: TCubxFontPitchSet);
    procedure SetFilterFontType(const Value: TCubxFontTypeSet);
  protected
    procedure Click; override;
    procedure CloseUp; override;
    procedure DoDrawItem(ACanvas: TCanvas; var ARect: TRect; Index: Integer;
      const State: TOwnerDrawState; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); override;
    procedure DropDown; override;
    { NOTE: the legacy design overrides ChangeScale to reload the glyph
      bitmaps at the scaled size; the port's base chain has no
      ChangeScale and the glyph list is empty (see the constructor
      NOTE), so the override is dropped. }
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure MRUAdd(AFontName: string);
    function MRUDelete(AFontName: string): Boolean;
    property MRUCount: Integer read FMRUCount;
  published
    property Items stored False;
    { NOTE: the legacy design also republishes AutoDropDownWidth (default
      True) here and assigns it in the constructor; the property has
      no LCL counterpart (see the base class NOTE), so both are
      dropped. }
    property AutoItemHeight default False;
    property FontPreview: Boolean read FFontPreview write SetFontPreview
      default True;
    property FontNamePreview: Boolean read FFontNamePreview
      write SetFontNamePreview default True;
    property MaxMRUItems: Integer read FMaxMRUItems write SetMaxMRUItems
      default 5;
    property SelectedFont: string read FSelectedFont write SetSelectedFont;
    property FilterFontPitch: TCubxFontPitchSet read FFilterFontPitch
      write SetFilterFontPitch default [ffScalable, ffMonospaced];
    property FilterFontType: TCubxFontTypeSet read FFilterFontType
      write SetFilterFontType default [ffRaster, ffTrueType, ffOpenType];
    property OnFontPreview: TCubxEditGetTextEvent read FOnFontPreview
      write FOnFontPreview;
  end;

  { TCubxColorListBox }

  TCubxColorListBox = class(TCubxListBox)
  private
    FItems: Boolean;
    FNeedToPopulate: Boolean;
    FSelectedColor: TColor;
    FStyle: TCubxColorListBoxStyles;
    procedure ColorCallBack(const AName: string);
    function GetColorName(Index: Integer): string;
    function GetColor(Index: Integer): TColor;
    function GetSelected: TColor;
    procedure SetSelected(const Value: TColor);
    { NOTE: the legacy design names this setter SetStyle (it hides the
      inherited virtual list-box setter of the same name); FPC rejects
      that method hiding with a warning, so the port renames the
      setter - the published property keeps the legacy design name. }
    procedure SetColorListBoxStyle(const Value: TCubxColorListBoxStyles);
  protected
    procedure CreateWnd; override;
    procedure Loaded; override;
    procedure DblClick; override;
    procedure KeyPress(var Key: Char); override;
    procedure DoDrawItem(ACanvas: TCanvas; var ARect: TRect; Index: Integer;
      const State: TOwnerDrawState; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); override;
    function PickCustomColor: Boolean;
    procedure PopulateList;
  public
    constructor Create(AOwner: TComponent); override;
    procedure AddColor(AColor: TColor; AColorName: string);
    function ColorCount: Integer;
    property Colors[Index: Integer]: TColor read GetColor;
    property ColorNames[Index: Integer]: string read GetColorName;
  published
    property Items: Boolean read FItems; // Hides inherited Items property
    property Selected: TColor read GetSelected write SetSelected default clBlack;
    property Style: TCubxColorListBoxStyles read FStyle write SetColorListBoxStyle
      default [clbsStandardColors, clbsSystemColors,
      clbsNoneAsTransparent]; // Hides inherited Style property
  end;

{ Helpers }
procedure CubxFillFontNames(ADest: TStrings; FilterFontPitch: TCubxFontPitchSet;
  FilterFontType: TCubxFontTypeSet);

{ Painting helpers }
procedure CubxDrawCheckeredBackground(ACanvas: TCanvas; ARect: TRect);
{ NOTE: the legacy design passes a scaling method pointer here (the
  legacy design library's TPPIScale type); the port has no such type, so
  the caller passes the control's DPI and the helper scales through
  CubxPPIScale. }
procedure CubxDrawColorDropDownButton(ACanvas: TCanvas; ARect: TRect;
  Pushed: Boolean; AColor: TColor; ADPI: Integer;
  CheckeredBkgndWhenTransparent: Boolean = True);

implementation

uses
  Dialogs, CubxColorPickerForm, CubxControls, CubxDpi, CubxFormPopupMenu,
  CubxSkinItems;

var
  DefaultColorPickerDropDownMenu: TCubxColorEditPopupMenu = nil;

//WMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWM
{ Helpers }

type
  TCubxFontEnumRecord = record
    Strings: TStringList;
    FilterFontPitch: TCubxFontPitchSet;
    FilterFontType: TCubxFontTypeSet;
  end;
  PCubxFontEnumRecord = ^TCubxFontEnumRecord;

{ NOTE: FPC's FONTENUMEXPROC passes the font/metrics records by var
  legacy design (the legacy design receives pointers with implicit
  dereference); the record chains flatten accordingly. The font-record
  type is unit-qualified: this unit also uses LCLType, whose own
  ENUMLOGFONTEX declaration shadows the Windows one. }
function CubxEnumFontsProc(var EnumLogFontExDV: Windows.ENUMLOGFONTEX;
  var EnumTextMetric: NEWTEXTMETRICEX; FontType: Integer;
  LParam: LPARAM): Integer; stdcall;
var
  S: string;
  GlyphIndex: Integer;
  L: TStringList;
  P: TCubxFontPitch;
  T: TCubxFontType;
  FilterFontPitch: TCubxFontPitchSet;
  FilterFontType: TCubxFontTypeSet;
const
  NTM_PS_OPENTYPE = $00020000;
  NTM_TT_OPENTYPE = $00040000;
begin
  Result := 1;

  L := PCubxFontEnumRecord(LParam)^.Strings;
  FilterFontPitch := PCubxFontEnumRecord(LParam)^.FilterFontPitch;
  FilterFontType := PCubxFontEnumRecord(LParam)^.FilterFontType;

  GlyphIndex := 0;
  if ((EnumTextMetric.ntmentm.ntmFlags and NTM_TT_OPENTYPE) = NTM_TT_OPENTYPE) or
     ((EnumTextMetric.ntmentm.ntmFlags and NTM_PS_OPENTYPE) = NTM_PS_OPENTYPE) then
  begin
    GlyphIndex := 2;
    P := ffScalable;
    T := ffOpenType;
  end
  else begin
    P := ffScalable;
    if FontType = RASTER_FONTTYPE then
      T := ffRaster
    else
      T := ffTrueType;
  end;

  if (EnumLogFontExDV.elfLogFont.lfPitchAndFamily and FIXED_PITCH) = FIXED_PITCH then
    P := ffMonospaced;

  if not (P in FilterFontPitch) or not (T in FilterFontType) then
    exit;

  S := EnumLogFontExDV.elfLogFont.lfFaceName;
  { NOTE: the legacy design indexes the first character without an
    empty-string guard; the port mirrors that as-is. }
  if (S[1] <> '@') then
    if (L.Count = 0) or not SameText(S, L[L.Count - 1]) then
      { NOTE: the legacy design casts the glyph index to Pointer directly;
        FPC rejects that conversion, so the port bridges through
        PtrUInt (the read side in TCubxFontComboBox.DoDrawItem uses
        the same bridge). }
      L.AddObject(S, TObject(PtrUInt(GlyphIndex)));
end;

procedure CubxFillFontNames(ADest: TStrings; FilterFontPitch: TCubxFontPitchSet;
  FilterFontType: TCubxFontTypeSet);
// This will only work on Windows 2000 and above.
var
  DC: HDC;
  LFont: LOGFONT;
  L: TStringList;
  FontEnumRecord: TCubxFontEnumRecord;
begin
  L := TStringList.Create;
  FontEnumRecord.Strings := L;
  FontEnumRecord.FilterFontPitch := FilterFontPitch;
  FontEnumRecord.FilterFontType := FilterFontType;

  DC := GetDC(0);
  try
    FillChar(LFont, SizeOf(LFont), 0);
    LFont.lfCharset := DEFAULT_CHARSET;
    EnumFontFamiliesEx(DC, @LFont, @CubxEnumFontsProc, LPARAM(@FontEnumRecord), 0);
    L.Sort;
    ADest.Assign(L);
  finally
    ReleaseDC(0, DC);
    L.Free;
  end;
end;

//WMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWM
{ Painting helpers }

procedure CubxDrawCheckeredBackground(ACanvas: TCanvas; ARect: TRect);
// Draws a 2x2 white and silver checkered background
var
  R: TRect;
  I, J, HCount, WCount: Integer;
const
  Size = 2;
begin
  WCount := (ARect.Right - ARect.Left) div Size;
  HCount := (ARect.Bottom - ARect.Top) div Size;
  for J := 0 to HCount do
    for I := 0 to WCount do begin
      R := Bounds(ARect.Left + (I * Size), ARect.Top + (J * Size), Size, Size);
      if R.Right > ARect.Right then
        R.Right := ARect.Right;
      if R.Bottom > ARect.Bottom then
        R.Bottom := ARect.Bottom;
      if (I + J) mod 2 = 0 then
        ACanvas.Brush.Color := clWhite
      else
        ACanvas.Brush.Color := clSilver;
      ACanvas.FillRect(R);
    end;
end;

procedure CubxDrawColorDropDownButton(ACanvas: TCanvas; ARect: TRect;
  Pushed: Boolean; AColor: TColor; ADPI: Integer;
  CheckeredBkgndWhenTransparent: Boolean);
// Draws a button used for color editboxes
var
  R: TRect;
begin
  R := ARect;

  ACanvas.Brush.Color := clBtnFace;
  ACanvas.FillRect(R);
  if not Pushed then
    { NOTE: the legacy design's SpDrawRectangle overload defaults the two
      internal border colors to clNone; the port's overload has no
      defaults, so they are passed explicitly (same semantics). }
    CubxDrawRectangle(ACanvas, R, 0, clBtnHighlight, clBtnShadow, clNone, clNone);

  InflateRect(R, -CubxPPIScale(2, ADPI), -CubxPPIScale(2, ADPI));
  if (AColor = clNone) and CheckeredBkgndWhenTransparent then begin
    // Draw a checkered background when clNone is used
    CubxDrawCheckeredBackground(ACanvas, R);
  end
  else begin
    ACanvas.Brush.Color := AColor;
    ACanvas.FillRect(R);
  end;
  CubxDrawRectangle(ACanvas, R, 0, clBtnShadow, clBtnHighlight, clNone, clNone);

  R := ARect;
  R.Left := R.Right - CubxPPIScale(9, ADPI);
  R.Top := R.Bottom - CubxPPIScale(7, ADPI);
  ACanvas.Brush.Color := clBtnFace;
  ACanvas.FillRect(R);
  if Pushed then
    CubxDrawRectangle(ACanvas, R, 0, clBtnHighlight, clBtnFace, clNone, clNone)
  else
    CubxDrawRectangle(ACanvas, R, 0, clBtnHighlight, clBtnShadow, clNone, clNone);
  CubxDrawArrow(ACanvas, R.Left + (R.Right - R.Left) div 2,
    R.Top + (R.Bottom - R.Top) div 2 - CubxPPIScale(1, ADPI), clBlack,
    True, False, CubxPPIScale(2, ADPI));

  R := ARect;
  InflateRect(R, -CubxPPIScale(1, ADPI), -CubxPPIScale(1, ADPI));
  CubxDrawRectangle(ACanvas, R, 0, clBtnFace, clBtnFace, clNone, clNone);
end;

//WMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWM
{ TCubxColorEditButton }

function TCubxColorEditButton.DoDrawItem(ACanvas: TCanvas; ARect: TRect;
  const PaintStage: TCubxPaintStage): Boolean;
begin
  if (PaintStage = pstPrePaint) and not BitmapValid then begin
    Result := True;
    if Assigned(OnDraw) then OnDraw(Self, ACanvas, ARect, PaintStage, Result);
    if Result then
      CubxDrawColorDropDownButton(ACanvas, ARect, Pushed, FSelectedColor,
        CubxGetControlDPI(Self));
  end
  else
    Result := inherited DoDrawItem(ACanvas, ARect, PaintStage);
end;

function TCubxColorEditButton.GetInternalDropDownMenu: TPopupMenu;
begin
  if Assigned(DropDownMenu) then
    Result := DropDownMenu
  else
    Result := DefaultColorPickerDropDownMenu;
end;

procedure TCubxColorEditButton.SetSelectedColor(const Value: TColor);
begin
  if FSelectedColor <> Value then begin
    FSelectedColor := Value;
    Invalidate;
    if Owner is TCubxColorEdit then begin
      TCubxColorEdit(Owner).UpdateTextFromValue;
      TCubxColorEdit(Owner).DoSelectedColorChanged;
    end;
  end;
end;

//WMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWM
{ TCubxColorEdit }

constructor TCubxColorEdit.Create(AOwner: TComponent);
begin
  inherited;

  FSelectedFormat := cttIdentAndHTML;

  FColorButton := TCubxColorEditButton.Create(Self);
  FColorButton.Parent := Self;
  FColorButton.FreeNotification(Self);
  FColorButton.Align := alRight;
  FColorButton.Width := 19;
  UpdateEditRect;

  Text := 'clBlack';
end;

destructor TCubxColorEdit.Destroy;
begin
  FreeAndNil(FColorButton);
  inherited;
end;

procedure TCubxColorEdit.DoSelectedColorChanged;
begin
  if Assigned(FOnSelectedColorChanged) then FOnSelectedColorChanged(Self);
end;

procedure TCubxColorEdit.KeyPress(var Key: Char);
begin
  inherited;
  if Key = #13 then begin
    Key := #0;
    UpdateValueFromText;
    if FColorButton.IsDroppedDown and Assigned(CubxActiveFormPopupMenu) then
      CubxActiveFormPopupMenu.ClosePopup(False);
  end;
end;

procedure TCubxColorEdit.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if (AComponent = FColorButton) and (Operation = opRemove) then
    FColorButton := nil;
end;

function TCubxColorEdit.GetSelectedColor: TColor;
begin
  Result := FColorButton.SelectedColor;
end;

procedure TCubxColorEdit.SetSelectedColor(const Value: TColor);
begin
  FColorButton.SelectedColor := Value;
end;

procedure TCubxColorEdit.SetSelectedFormat(const Value: TCubxColorTextType);
begin
  if FSelectedFormat <> Value then begin
    FSelectedFormat := Value;
    UpdateTextFromValue;
  end;
end;

procedure TCubxColorEdit.UpdateTextFromValue;
begin
  Text := CubxColorToString(SelectedColor, FSelectedFormat);
  SelStart := Length(Text);
end;

procedure TCubxColorEdit.UpdateValueFromText(RevertWhenInvalid: Boolean);
var
  PrevValue, NewValue, C: TColor;
begin
  PrevValue := SelectedColor;
  NewValue := SelectedColor;

  // Try to parse the text to get the value
  if CubxStringToColor(Trim(Text), C) then
    NewValue := C;

  if RevertWhenInvalid or (NewValue <> PrevValue) then begin
    SetSelectedColor(NewValue);
    UpdateTextFromValue;
  end;
end;

procedure TCubxColorEdit.WMKillFocus(var Message: TWMKillFocus);
begin
  inherited;
  UpdateValueFromText;
end;

//WMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWM
{ TCubxFontComboBoxPreview }

constructor TCubxFontComboBoxPreview.Create(AOwner: TComponent);
begin
  inherited;

  Visible := False;
  SetBounds(0, 0, 0, 0);
  { NOTE: the legacy design resolves the two stock colors through the skin
    services (GetSystemColor, on the owner control when there is one);
    the port has no such accessor (pass 4.5c precedent), so the stock
    system colors are used directly. }
  Color := clWindow;
  Font.Color := clWindowText;
end;

procedure TCubxFontComboBoxPreview.SetCaption(const Value: string);
begin
  FCaption := Value;
end;

procedure TCubxFontComboBoxPreview.CreateParams(var Params: TCreateParams);
const
  CS_DROPSHADOW = $00020000;
begin
  inherited CreateParams(Params);
  with Params do begin
    Style := (Style and not (WS_CHILD or WS_GROUP or WS_TABSTOP)) or WS_POPUP;
    ExStyle := ExStyle or WS_EX_TOPMOST or WS_EX_TOOLWINDOW;
    WindowClass.Style := WindowClass.Style or CS_SAVEBITS;
    if CubxIsWindowsXP then
      WindowClass.Style := WindowClass.Style or CS_DROPSHADOW;
  end;
end;

procedure TCubxFontComboBoxPreview.Paint;
var
  R: TRect;
begin
  inherited;
  R := ClientRect;
  Canvas.Font.Assign(Font);
  CubxDrawXPText(Canvas, Caption, R, DT_SINGLELINE or DT_CENTER or DT_VCENTER);
end;

//WMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWM
{ TCubxFontComboBox }

constructor TCubxFontComboBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FFontNamePreview := True;
  FFontPreview := True;
  FMaxMRUItems := 5;
  FMRUCount := 0;
  AutoItemHeight := False;
  FScaledFontGlyphImgList := TImageList.CreateSize(12, 12);
  { NOTE: the legacy design loads two 12x12 glyph bitmaps (TrueType and
    OpenType) from its own binary resources into the list; those
    resources are not part of the port, so the list stays empty. The
    drawing code tolerates that: the TrueType stash maps to image
    index -1 (skipped) and the OpenType stash to index 1, and drawing
    an out-of-range index on an empty list is a silent no-op. }
  FFilterFontPitch := [ffScalable, ffMonospaced];
  FFilterFontType := [ffRaster, ffTrueType, ffOpenType];
  ItemHeight := 23;
end;

destructor TCubxFontComboBox.Destroy;
begin
  FreeAndNil(FScaledFontGlyphImgList);
  FreeAndNil(FPreviewWindow);
  inherited;
end;

procedure TCubxFontComboBox.Click;
begin
  UpdateSelectedFont(False);
  inherited;
end;

procedure TCubxFontComboBox.CloseUp;
begin
  UpdateSelectedFont(True);
  inherited;
  FreeAndNil(FPreviewWindow);
end;

procedure TCubxFontComboBox.DropDown;
var
  W: Integer;
  P: TPoint;
  Sz: TSize;
  S: string;
begin
  if Items.Count <= 0 then
    CubxFillFontNames(Items, FilterFontPitch, FFilterFontType);

  inherited;

  W := SendMessage(Handle, CB_GETDROPPEDWIDTH, 0, 0) +
    CubxPPIScale(80, CubxGetControlDPI(Self)); // Add more margin
  SendMessage(Handle, CB_SETDROPPEDWIDTH, W, 0);

  if FFontPreview then begin
    S := 'AaBbYyZz';
    FPreviewWindow := TCubxFontComboBoxPreview.Create(Self);
    { NOTE: TApplication.Handle is marked platform-specific in the LCL
      (the handle type varies per widgetset), so the compiler emits a
      portability warning for the access; the warning is switched off
      here (the LCL units use the same directive). }
    {$WARN SYMBOL_PLATFORM OFF}
    FPreviewWindow.ParentWindow := Application.Handle;
    {$WARN SYMBOL_PLATFORM ON}
    FPreviewWindow.Font.Size := 14;

    if Assigned(FOnFontPreview) then FOnFontPreview(Self, S);

    FPreviewWindow.Caption := S;
    Sz := CubxGetControlTextSize(FPreviewWindow, FPreviewWindow.Font, S);
    Inc(Sz.cx, CubxPPIScale(100, CubxGetControlDPI(Self)));
    Inc(Sz.cy, CubxPPIScale(20, CubxGetControlDPI(Self)));

    W := SendMessage(Handle, CB_GETDROPPEDWIDTH, 0, 0);
    P := Parent.ClientToScreen(Point(Left, Top));

    if P.X + W + Sz.cx > Screen.Width then
      Dec(P.X, Sz.cx)
    else
      Inc(P.X, W);
    if P.Y + Height + Sz.cy > Screen.Height then
      Dec(P.Y, Sz.cy)
    else
      Inc(P.Y, Height);
    FPreviewWindow.SetBounds(P.X, P.Y, Sz.cx, Sz.cy);
    FPreviewWindow.Visible := True;
    ShowWindow(FPreviewWindow.Handle, SW_SHOWNA);
  end;
end;

procedure TCubxFontComboBox.DoDrawItem(ACanvas: TCanvas; var ARect: TRect;
  Index: Integer; const State: TOwnerDrawState;
  const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
var
  Flags, ImageIndex: Integer;
  R: TRect;
const
  Spacing = 4;
begin
  inherited DoDrawItem(ACanvas, ARect, Index, State, PaintStage, PaintDefault);
  if (PaintStage = pstPrePaint) and PaintDefault then begin
    PaintDefault := False;  // Override the default painting
    // Draw the item glyph if the font is TrueType/OpenType
    R := ARect;
    R.Left := Spacing;
    R.Top := R.Top + ((R.Bottom - R.Top) - FScaledFontGlyphImgList.Height) div 2;
    { NOTE: the legacy design casts the stashed pointer back to Integer
      directly; FPC rejects TObject->LongInt, so the port bridges
      through PtrUInt (the stash side in CubxEnumFontsProc uses the
      same bridge). }
    ImageIndex := Integer(PtrUInt(Items.Objects[Index])) - 1;
    if ImageIndex > -1 then
      FScaledFontGlyphImgList.Draw(ACanvas, R.Left, R.Top, ImageIndex);

    // Draw the item text
    R := ARect;
    R.Left := Spacing + FScaledFontGlyphImgList.Width + Spacing;
    if FFontNamePreview then
      ACanvas.Font.Name := Items[Index];
    { NOTE: the legacy design applies DrawTextBiDiModeFlags here; the LCL
      has no such helper, so the RTL flag is applied manually (the
      idiom used throughout this port). }
    Flags := DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX;
    if UseRightToLeftAlignment then
      Flags := Flags or DT_RTLREADING;
    CubxDrawXPText(ACanvas, Items[Index], R, Flags);

    // Draw the MRU separator line
    if FMaxMRUItems > 0 then begin
      if Index = MRUCount - 1 then
        CubxDrawLine(ACanvas, ARect.Left, ARect.Bottom - 1, ARect.Right,
          ARect.Bottom - 1, $C0C0C0);
      if Index = MRUCount then
        CubxDrawLine(ACanvas, ARect.Left, ARect.Top, ARect.Right, ARect.Top,
          $C0C0C0);
    end;

    // Update the Font of the PreviewWindow
    if Assigned(FPreviewWindow) and (odSelected in State) then begin
      FPreviewWindow.Font.Name := Items[Index];
      FPreviewWindow.Invalidate;
    end;
  end;
end;

procedure TCubxFontComboBox.MRUAdd(AFontName: string);
var
  I, AFontNameIndex: Integer;
begin
  AFontNameIndex := Items.IndexOf(AFontName);
  if (AFontNameIndex > -1) and (FMRUCount < Items.Count) and (FMaxMRUItems > 0) then begin
    // Exit if it's already on the list
    for I := 0 to FMRUCount - 1 do
      if SameText(AFontName, Items[I]) then Exit;

    // Add the font to the top and delete the last MRU item if necessary
    Items.InsertObject(0, Items[AFontNameIndex], Items.Objects[AFontNameIndex]);
    if FMRUCount >= FMaxMRUItems then
      Items.Delete(FMRUCount)
    else
      Inc(FMRUCount);
  end;
end;

function TCubxFontComboBox.MRUDelete(AFontName: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to FMRUCount - 1 do
    if SameText(AFontName, Items[I]) then begin
      Items.Delete(I);
      Result := True;
      Break;
    end;
end;

procedure TCubxFontComboBox.SetMaxMRUItems(Value: Integer);
begin
  if Value < 0 then Value := 0;
  if FMaxMRUItems <> Value then begin
    FMaxMRUItems := Value;
    while FMRUCount > FMaxMRUItems do begin
      Items.Delete(FMRUCount);
      Dec(FMRUCount);
    end;
  end;
end;

procedure TCubxFontComboBox.SetFilterFontPitch(const Value: TCubxFontPitchSet);
begin
  if FFilterFontPitch <> Value then begin
    FFilterFontPitch := Value;
    Items.Clear;
  end;
end;

procedure TCubxFontComboBox.SetFilterFontType(const Value: TCubxFontTypeSet);
begin
  if FFilterFontType <> Value then begin
    FFilterFontType := Value;
    Items.Clear;
  end;
end;

procedure TCubxFontComboBox.SetFontNamePreview(const Value: Boolean);
begin
  if FFontNamePreview <> Value then begin
    FFontNamePreview := Value;
    Invalidate;
  end;
end;

procedure TCubxFontComboBox.SetFontPreview(const Value: Boolean);
begin
  FFontPreview := Value;
end;

procedure TCubxFontComboBox.SetSelectedFont(const Value: string);
var
  I: Integer;
begin
  I := Items.IndexOf(Value);
  if ItemIndex <> I then
    ItemIndex := I;
  UpdateSelectedFont(True);

  // If the Value is not valid clear the text and call the click events
  if I = -1 then begin
    Click;
    Select;
  end;
end;

procedure TCubxFontComboBox.UpdateSelectedFont(AddMRU: Boolean);
var
  I: Integer;
begin
  I := ItemIndex;
  if I > -1 then begin
    FSelectedFont := Items[I];
    if [csDesigning, csLoading] * ComponentState = [] then
      if AddMRU then
        MRUAdd(FSelectedFont);
  end
  else
    FSelectedFont := '';
end;

//WMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWM
{ TCubxColorListBox }

const
  { NOTE: the legacy design's PopulateList walks the library's color list
    through GetColorValues and trims it with StandardColorsCount /
    ExtendedColorsCount; none of those are declared anywhere in the
    legacy design tree. The port synthesizes the equivalents: the counts
    keep the legacy design names and the name table mirrors the LCL Colors
    array layout - 16 RGBI colors, 4 extended colors, clNone,
    clDefault and the 27 system colors (49 entries). Every name is
    resolvable through the LCL IdentToColor machinery. }
  StandardColorsCount = 16;
  ExtendedColorsCount = 4;
  CubxColorNameTable: array[0..48] of string = (
    'clBlack', 'clMaroon', 'clGreen', 'clOlive', 'clNavy', 'clPurple',
    'clTeal', 'clGray', 'clSilver', 'clRed', 'clLime', 'clYellow',
    'clBlue', 'clFuchsia', 'clAqua', 'clWhite',
    'clMoneyGreen', 'clSkyBlue', 'clCream', 'clMedGray',
    'clNone', 'clDefault',
    'clScrollBar', 'clBackground', 'clActiveCaption', 'clInactiveCaption',
    'clMenu', 'clMenuBar', 'clMenuHighlight', 'clMenuText', 'clWindow',
    'clWindowFrame', 'clWindowText', 'clCaptionText', 'clActiveBorder',
    'clInactiveBorder', 'clAppWorkspace', 'clHighlight', 'clHighlightText',
    'clBtnFace', 'clBtnShadow', 'clGrayText', 'clBtnText',
    'clInactiveCaptionText', 'clBtnHighlight', 'cl3DDkShadow', 'cl3DLight',
    'clInfoText', 'clInfoBk');

constructor TCubxColorListBox.Create(AOwner: TComponent);
begin
  inherited;
  FStyle := [clbsStandardColors, clbsSystemColors, clbsNoneAsTransparent];
  FSelectedColor := clBlack;
  PopulateList;
end;

procedure TCubxColorListBox.CreateWnd;
begin
  inherited CreateWnd;
  if FNeedToPopulate then
    PopulateList;
end;

procedure TCubxColorListBox.DblClick;
begin
  inherited;
  if ItemIndex = 0 then
    PickCustomColor;
end;

procedure TCubxColorListBox.Loaded;
begin
  inherited;
  Selected := FSelectedColor;
  if FNeedToPopulate then
    PopulateList;
end;

procedure TCubxColorListBox.AddColor(AColor: TColor; AColorName: string);
begin
  { NOTE: the legacy design casts TColor values to TObject directly; FPC
    rejects that conversion, so the port bridges through PtrUInt (the
    same bridge is used at every TColor <-> TObject site below:
    GetColor, PickCustomColor, PopulateList and SetSelected). }
  (inherited Items).AddObject(AColorName, TObject(PtrUInt(AColor)));
end;

procedure TCubxColorListBox.ColorCallBack(const AName: string);
var
  I, LStart: Integer;
  LColor: TColor;
  LName: string;
begin
  LColor := StringToColor(AName);
  if clbsPrettyNames in Style then begin
    if AName = 'clBtnFace' then LName := 'Button Face'
    else if AName = 'clBtnHighlight' then LName := 'Button Highlight'
    else if AName = 'clBtnShadow' then LName := 'Button Shadow'
    else if AName = 'clBtnText' then LName := 'Button Text'
    else if AName = 'clMedGray' then LName := 'Medium Gray'
    else if AName = 'clInfoBk' then LName := 'Info Background'
    else if AName = 'cl3DDkShadow' then LName := '3D Dark Shadow'
    else if AName = 'cl3DLight' then LName := '3D Light'
    else begin
      // Remove the 'cl' prefix and separate the words with a space
      if Copy(AName, 1, 2) = 'cl' then
        LStart := 3
      else
        LStart := 1;
      LName := '';
      for I := LStart to Length(AName) do begin
        case AName[I] of
          'A'..'Z':
            if LName <> '' then
              LName := LName + ' ';
        end;
        LName := LName + AName[I];
      end;
    end;
  end
  else
    LName := AName;

  AddColor(LColor, LName);
end;

function TCubxColorListBox.ColorCount: Integer;
begin
  Result := (inherited Items).Count;
end;

procedure TCubxColorListBox.DoDrawItem(ACanvas: TCanvas; var ARect: TRect;
  Index: Integer; const State: TOwnerDrawState;
  const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
var
  R: TRect;
  SavedBrushColor: TColor;
begin
  if PaintStage = pstPrePaint then begin
    // Paint the color glyphs
    R := ARect;
    R.Right := R.Left + CubxPPIScale(16 + 5, CubxGetControlDPI(Self));
    ARect.Left := R.Right + CubxPPIScale(1, CubxGetControlDPI(Self));
    inherited DoDrawItem(ACanvas, ARect, Index, State, PaintStage, PaintDefault);
    if PaintDefault then begin
      SavedBrushColor := ACanvas.Brush.Color;
      try
        InflateRect(R, -CubxPPIScale(1, CubxGetControlDPI(Self)),
          -CubxPPIScale(1, CubxGetControlDPI(Self)));

        ACanvas.Brush.Color := Colors[Index];
        if (ACanvas.Brush.Color = clNone) and (clbsNoneAsTransparent in Style) then
          CubxDrawCheckeredBackground(ACanvas, R)
        else
          ACanvas.FillRect(R);

        if odSelected in State then
          ACanvas.Brush.Color := clWhite
        else
          ACanvas.Brush.Color := clBlack;
        ACanvas.FrameRect(R);
      finally
        ACanvas.Brush.Color := SavedBrushColor;
      end;
    end;
  end
  else
    inherited DoDrawItem(ACanvas, ARect, Index, State, PaintStage, PaintDefault);
end;

function TCubxColorListBox.GetColor(Index: Integer): TColor;
begin
  Result := TColor(PtrUInt((inherited Items).Objects[Index]));
end;

function TCubxColorListBox.GetColorName(Index: Integer): string;
begin
  Result := (inherited Items)[Index];
end;

function TCubxColorListBox.GetSelected: TColor;
begin
  if HandleAllocated then
    if ItemIndex <> -1 then
      Result := Colors[ItemIndex]
    else
      Result := clNone
  else
    Result := FSelectedColor;
end;

procedure TCubxColorListBox.KeyPress(var Key: Char);
begin
  inherited KeyPress(Key);
  if (clbsCustomColor in Style) and (Key = #13) and (ItemIndex = 0) then begin
    Key := #0;
    PickCustomColor;
  end;
end;

function TCubxColorListBox.PickCustomColor: Boolean;
var
  LColor: TColor;
  CD: TColorDialog;
begin
  Result := False;
  if not (clbsCustomColor in Style) then Exit;

  CD := TColorDialog.Create(nil);
  try
    LColor := ColorToRGB(Colors[0]);
    CD.Color := LColor;
    CD.CustomColors.Text := Format('ColorA=%.8x', [LColor]);
    CD.Options := CD.Options + [cdFullOpen];
    Result := CD.Execute;
    if Result then begin
      (inherited Items).Objects[0] := TObject(PtrUInt(CD.Color));
      Invalidate;
    end;
  finally
    CD.Free;
  end;
end;

procedure TCubxColorListBox.PopulateList;

  procedure DeleteRange(const AMin, AMax: Integer);
  var
    I: Integer;
  begin
    for I := AMax downto AMin do
      (inherited Items).Delete(I);
  end;

  procedure DeleteColor(const AColor: TColor);
  var
    I: Integer;
  begin
    I := (inherited Items).IndexOfObject(TObject(PtrUInt(AColor)));
    if I <> -1 then
      (inherited Items).Delete(I);
  end;

var
  I: Integer;
  LSelectedColor, LCustomColor: TColor;
begin
  if HandleAllocated and not (csLoading in ComponentState) then begin
    (inherited Items).BeginUpdate;
    try
      // Get the custom color
      LCustomColor := clBlack;
      if (clbsCustomColor in Style) and ((inherited Items).Count > 0) then
        LCustomColor := TColor(PtrUInt((inherited Items).Objects[0]));

      LSelectedColor := FSelectedColor;
      (inherited Items).Clear;

      { NOTE: the legacy design fills the list through the library's
        GetColorValues callback walker; that walker is not declared
        anywhere in the legacy design tree, so the port walks the
        synthesized name table with an indexed loop instead. }
      for I := 0 to High(CubxColorNameTable) do
        ColorCallBack(CubxColorNameTable[I]);

      if not (clbsIncludeNone in Style) then
        DeleteColor(clNone);
      if not (clbsIncludeDefault in Style) then
        DeleteColor(clDefault);
      if not (clbsSystemColors in Style) then
        DeleteRange(StandardColorsCount + ExtendedColorsCount,
          (inherited Items).Count - 1);
      if not (clbsStandardColors in Style) then
        DeleteRange(0, StandardColorsCount + ExtendedColorsCount - 1);

      if clbsCustomColor in Style then
        (inherited Items).InsertObject(0, '...', TObject(PtrUInt(LCustomColor)));

      Selected := LSelectedColor;
    finally
      (inherited Items).EndUpdate;
      FNeedToPopulate := False;
    end;
  end
  else
    FNeedToPopulate := True;
end;

procedure TCubxColorListBox.SetSelected(const Value: TColor);
var
  I, J: Integer;
begin
  if HandleAllocated then begin
    I := (inherited Items).IndexOfObject(TObject(PtrUInt(Value)));
    if (I = -1) and (clbsCustomColor in Style) then begin
      // If the color is not on the list add it and select it
      (inherited Items).Objects[0] := TObject(PtrUInt(Value));
      I := 0;
    end
    else
      if (clbsCustomColor in Style) and (I = 0) then begin
        // Try to find the color on the list before selecting the 1st custom color
        for J := 1 to (inherited Items).Count - 1 do
          if (inherited Items).Objects[J] = TObject(PtrUInt(Value)) then begin
            I := J;
            Break;
          end;
      end;

    if (ItemIndex = 0) and (I = 0) then
      Invalidate
    else
      ItemIndex := I;
  end;

  FSelectedColor := Value;
end;

procedure TCubxColorListBox.SetColorListBoxStyle(
  const Value: TCubxColorListBoxStyles);
begin
  if Style <> Value then begin
    FStyle := Value;
    Enabled := ([clbsStandardColors, clbsSystemColors, clbsCustomColor] * FStyle) <> [];
    PopulateList;
    if (ColorCount > 0) and (ItemIndex = -1) then
      ItemIndex := 0;
  end;
end;

//WMWMWMWMWMWMWMWM
{ Stock Objects }

procedure CubxInitializeStock;
begin
  { NOTE: the legacy design also registers a custom eye-dropper cursor
    loaded from its own binary resources; the resource is not part of
    the port, so the registration is dropped (the picker form uses the
    stock cross cursor). }
  DefaultColorPickerDropDownMenu := TCubxColorEditPopupMenu.Create(nil);
end;

procedure CubxFinalizeStock;
begin
  FreeAndNil(DefaultColorPickerDropDownMenu);
end;

initialization
  CubxInitializeStock;

finalization
  CubxFinalizeStock;

end.