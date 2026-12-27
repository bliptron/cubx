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

unit CubxCommon;

{$mode objfpc}{$H+}

interface

uses
  Windows, Classes, SysUtils, Types, Graphics, Controls, Forms, ImgList;

type
  { Painting pass passed to custom draw events. }
  TCubxPaintStage = (
    pstPrePaint,
    pstPostPaint
  );

  { Rendering backend a control should use. This lives here (and not in
    CubxSkins) because TCubxMenuItemInfo carries the skin type and
    CubxCommon cannot depend on CubxSkins. CubxSkins re-exposes it via its
    uses clause. }
  TCubxSkinType = (
    sknNone,         { No themes - plain drawing }
    sknWindows,      { Use Windows themes }
    sknSkin,         { Use Skins (the engine, ported) }
    sknDelphiStyle   { Delphi custom styles - dropped in this port
                        (no style backend; design decision 2) }
  );

  { Visual state of a skinned element. }
  TCubxSkinStatesType = (
    sknsNormal,
    sknsDisabled,
    sknsHotTrack,
    sknsPushed,
    sknsChecked,
    sknsCheckedAndHotTrack
  );
  TCubxSkinStatesSet = set of TCubxSkinStatesType;

  { Which part of a combo/edit item a hit point belongs to. }
  TCubxComboPart = (cpNone, cpCombo, cpSplitLeft, cpSplitRight);

  { Text rotation angles used by the rotated-caption painters. }
  TCubxTextRotationAngle = (
    tra0,                      { No rotation }
    tra90,                     { 90 degree rotation }
    tra270                     { 270 degree rotation }
  );

  { Caption metrics computed by the skin viewer's GetTextInfo. }
  TCubxTextInfo = record
    Text: string;
    TextAngle: TCubxTextRotationAngle;
    TextFlags: Cardinal;
    TextSize: TSize;
    IsCaptionShown: Boolean;
    IsTextRotated: Boolean;
  end;

  { Where the glyph icon sits relative to the caption. }
  TCubxGlyphLayout = (
    ghlGlyphLeft,                 { Glyph icon on the left of the caption }
    ghlGlyphTop                   { Glyph icon on the top of the caption }
  );

  { Caption glow directions. }
  TCubxGlowDirection = (
    gldNone,                      { No glow }
    gldAll,                       { Glow on Left, Top, Right and Bottom }
    gldTopLeft,                   { Glow on Top-Left of the text }
    gldBottomRight                { Glow on Bottom-Right of the text }
  );

  { Caption wrapping behaviour of items. }
  TCubxTextWrapping = (
    twNone,
    twEndEllipsis,
    twPathEllipsis,
    twWrap
  );

  { Item display modes (image/text combination). }
  TCubxItemDisplayMode = (
    nbdmDefault,
    nbdmTextOnly,
    nbdmTextOnlyInMenus,
    nbdmImageAndText
  );

  { Toolbar-level display mode: how captions and images combine on a
    toolbar (overrides the per-item display mode for the whole bar). }
  TCubxToolbarDisplayMode = (
    tbdmSelectiveCaption,
    tbdmImageOnly,
    tbdmImageAboveCaption,
    tbdmTextOnly
  );

  { Transient toolbar interaction states. }
  TCubxToolbarState = (
    tstResizing,
    tstRightAligning,
    tstAnchoring
  );
  TCubxToolbarStates = set of TCubxToolbarState;

  { Individual item option flags. }
  TCubxItemOption = (
    tboDefault,
    tboDropdownArrow,
    tboImageAboveCaption,
    tboLongHintInMenuOnly,
    tboNoAutoHint,
    tboNoRotation,
    tboSameWidth,
    tboShowHint,
    tboToolbarStyle,
    tboToolbarSize
  );
  TCubxItemOptions = set of TCubxItemOption;

  { Item style flags used by the engine to decide behaviour. }
  TCubxItemStyle = set of (
    tbisSubmenu,
    tbisSelectable,
    tbisSeparator,
    tbisEmbeddedGroup,
    tbisClicksTransparent,
    tbisCombo,
    tbisNoAutoOpen,
    tbisSubitemsEditable,
    tbisNoLineBreak,
    tbisRightAlign,
    tbisDontSelectFirst,
    tbisRedrawOnSelChange,
    tbisRedrawOnMouseOverChange
  );

  { Overflow handling of a toolbar view. }
  TCubxShrinkMode = (
    tbsmNone,
    tbsmWrap,
    tbsmChevron
  );

  { Dock edge positions. }
  TCubxDockPosition = (dpTop, dpBottom, dpLeft, dpRight);

  { Dock state of a dockable window. }
  TCubxDockType = (dtNotDocked, dtFloating, dtTopBottom, dtLeftRight);

  { Caption drag-handle style of a dockable window. }
  TCubxDragHandleStyle = (dhNone, dhSingle, dhDouble);

  { Floating window stacking mode. }
  TCubxFloatingMode = (fmOnTopOfParentForm, fmOnTopOfAllForms);

  { Item tree change notifications. }
  TCubxItemChangedAction = (
    tbicInserted,
    tbicDeleting,
    tbicSubitemsChanged,
    tbicSubitemsBeginUpdate,
    tbicSubitemsEndUpdate,
    tbicInvalidate,
    tbicInvalidateAndResize,
    tbicRecreateItemViewers,
    tbicNameChanged,
    tbicSubMenuImagesChanged
  );

  { Where a child popup opens relative to its parent item. }
  TCubxPopupAlignment = (
    tbpaLeft,
    tbpaRight,
    tbpaCenter
  );

  { Viewer search mode when navigating an item tree. }
  TCubxSearchItemViewerType = (
    sivtNormal,
    sivtInmediate,
    sivtInmediateSkipNonVisible
  );
  { Per-item menu margins used by the popup menu painters. }
  TCubxMenuItemMarginsInfo = record
    Margins: TRect;               { MenuItem margins }
    GutterSize: Integer;          { Size of the gutter }
    LeftCaptionMargin: Integer;   { Left margin of the caption }
    RightCaptionMargin: Integer;  { Right margin of the caption }
    ImageTextSpace: Integer;      { Space between the Icon and the caption }
  end;

  { Item information record handed to custom draw events. }
  TCubxMenuItemInfo = record
    CurrentPPI: Integer;
    Enabled: Boolean;
    HotTrack: Boolean;
    Pushed: Boolean;
    Checked: Boolean;
    HasArrow: Boolean;
    ImageShown: Boolean;
    ImageOrCheckShown: Boolean;
    ImageSize: TSize;
    RightImageSize: TSize;
    IsDesigning: Boolean;
    IsOnMenuBar: Boolean;
    IsOnToolbox: Boolean;
    IsOpen: Boolean;
    IsSplit: Boolean;
    IsSunkenCaption: Boolean;
    IsVertical: Boolean;
    MenuMargins: TCubxMenuItemMarginsInfo; // Used only on menu items
    ComboPart: TCubxComboPart;
    ComboRect: TRect;
    ComboState: TCubxSkinStatesType;
    ToolbarStyle: Boolean;
    State: TCubxSkinStatesType;
    SkinType: TCubxSkinType;
  end;

  { Custom draw events. }
  TCubxDrawEvent = procedure(Sender: TObject; ACanvas: TCanvas;
    ARect: TRect; const PaintStage: TCubxPaintStage;
    var PaintDefault: Boolean) of object;

  TCubxDrawImageEvent = procedure(Sender: TObject; ACanvas: TCanvas;
    State: TCubxSkinStatesType; const PaintStage: TCubxPaintStage;
    var AImageList: TCustomImageList; var AImageIndex: Integer;
    var ARect: TRect; var PaintDefault: Boolean) of object;

  TCubxDrawItemEvent = procedure(Sender: TObject; ACanvas: TCanvas;
    ARect: TRect; ItemInfo: TCubxMenuItemInfo;
    const PaintStage: TCubxPaintStage;
    var PaintDefault: Boolean) of object;

  TCubxDrawPosEvent = procedure(Sender: TObject; ACanvas: TCanvas;
    X, Y: Integer; var PaintDefault: Boolean) of object;

  TCubxDrawTextEvent = procedure(Sender: TObject; ACanvas: TCanvas;
    ClientAreaRect: TRect; State: TCubxSkinStatesType; var ACaption: string;
    var CaptionRect: TRect; var CaptionFormat: Cardinal;
    IsTextRotated: Boolean; const PaintStage: TCubxPaintStage;
    var PaintDefault: Boolean) of object;

  { NOTE: Graphics-qualified - in this unit's scope the Windows unit
    exports a TBitmap (the Win32 BITMAP record) that shadows the LCL
    Graphics class, so a bare TBitmap here compiles to the wrong type. }
  TCubxDrawHintEvent = procedure(Sender: TObject;
    AHintBitmap: Graphics.TBitmap;
    var AHint: string; var PaintDefault: Boolean) of object;

  { Image-list image index override event (the legacy design's own event
    type; carried by the text-object family). }
  TCubxGetImageIndexEvent = procedure(Sender: TObject;
    var AImageList: TCustomImageList; var AItemIndex: Integer) of object;

  { Position persistence callback types (generic storage). }
  TCubxPositionExtraData = Pointer;

  TCubxPositionReadIntProc = function(const ToolbarName, Value: String;
    const Default: Longint; const ExtraData: TCubxPositionExtraData): Longint;

  TCubxPositionReadStringProc = function(const ToolbarName, Value,
    Default: String; const ExtraData: TCubxPositionExtraData): String;

  TCubxPositionWriteIntProc = procedure(const ToolbarName, Value: String;
    const Data: Longint; const ExtraData: TCubxPositionExtraData);

  TCubxPositionWriteStringProc = procedure(const ToolbarName, Value,
    Data: String; const ExtraData: TCubxPositionExtraData);

  { Per-item font overrides. }
  TCubxFontSize = 25..1000;

  TCubxFontSettings = class(TPersistent)
  private
    FColor: TColor;
    FName: string;
    FSize: TCubxFontSize;
    FStyle: TFontStyles;
    FOnChange: TNotifyEvent;
    procedure SetColor(Value: TColor);
    procedure SetName(const Value: string);
    procedure SetSize(Value: TCubxFontSize);
    procedure SetStyle(const Value: TFontStyles);
  protected
    procedure Modified; virtual;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  public
    constructor Create;
    procedure Apply(AFont: TFont);
    procedure Assign(Src: TPersistent); override;
  published
    property Color: TColor read FColor write SetColor default clNone;
    property Name: string read FName write SetName;
    property Size: TCubxFontSize read FSize write SetSize default 100;
    property Style: TFontStyles read FStyle write SetStyle default [];
  end;

{ ------------------------------------------------------------------ }
{ Small drawing/format helpers shared by the engine.                 }
{ ------------------------------------------------------------------ }

{ Measures the text extent of S with the canvas font, optionally
  constraining the width (used for wrapping decisions). }
function CubxMeasureText(ACanvas: TCanvas; const S: string;
  MaxWidth: Integer = 0): TPoint;

{ Draws a subtle horizontal/vertical separator line. }
procedure CubxDrawSeparatorLine(ACanvas: TCanvas; const R: TRect;
  Vertical: Boolean);

{ Fills R with a vertical gradient from AColor1 to AColor2. }
procedure CubxFillGradient(ACanvas: TCanvas; const R: TRect;
  AColor1, AColor2: TColor; Horizontal: Boolean = False);

{ Builds a TPoint.

  Note: the RTL global Point() function is deliberately not used here:
  with the FPC 3.2.2 parser, unqualified Point() calls mis-resolve in
  some uses-clause arrangements involving the Windows unit. This helper
  keeps all Cubx units immune to that quirk. The same applies to the
  global Rect() helper, see CubxRect. }
function CubxPoint(X, Y: Integer): TPoint;

{ Builds a TRect (see the note on CubxPoint for why Rect() is avoided). }
function CubxRect(ALeft, ATop, ARight, ABottom: Integer): TRect;

{ Delphi's MethodsEqual is not available in FPC: compares the code and data
  parts of two method pointers. }
function CubxMethodsEqual(const M1, M2: TMethod): Boolean;

{ Replaces any '&' characters with '&&' (menu-caption escaping). The
  legacy design keeps the equivalent in its common-helpers unit; it lives
  here so every engine unit shares one copy. }
function CubxEscapeAmpersands(const S: String): String;

{ Shared window-state, monitor, list and Win32 helpers. }
function CubxGetFormWindowState(F: TCustomForm;
  out RestoreBoundsRect: TRect): TWindowState;
procedure CubxSetFormWindowState(F: TCustomForm;
  WindowState: TWindowState; RestoreBoundsRect: TRect);
function CubxGetRectOfMonitorContainingRect(const R: TRect;
  const WorkArea: Boolean): TRect;
function CubxGetRectOfMonitorContainingPoint(const P: TPoint;
  const WorkArea: Boolean): TRect;
function CubxGetMessagePosAsPoint: TPoint;
function CubxAddToList(var List: TList; Item: TObject): Boolean;
function CubxRemoveFromList(List: TList; Item: TObject): Boolean;
function CubxCreateMonoBitmap(const AWidth, AHeight: Integer;
  const ABits: array of Byte): HBITMAP;
function CubxIsWindowsXP: Boolean;
function CubxCallTrackMouseEvent(Wnd: HWND; Flags: DWORD): Boolean;
function CubxFindControl(Parent: TWinControl; Child: TControl): Integer;

implementation

{ TCubxFontSettings }

constructor TCubxFontSettings.Create;
begin
  inherited Create;
  FColor := clNone;
  FName := '';
  FSize := 100;
  FStyle := [];
end;

procedure TCubxFontSettings.Modified;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCubxFontSettings.SetColor(Value: TColor);
begin
  if FColor <> Value then
  begin
    FColor := Value;
    Modified;
  end;
end;

procedure TCubxFontSettings.SetName(const Value: string);
begin
  if FName <> Value then
  begin
    FName := Value;
    Modified;
  end;
end;

procedure TCubxFontSettings.SetSize(Value: TCubxFontSize);
begin
  if FSize <> Value then
  begin
    FSize := Value;
    Modified;
  end;
end;

procedure TCubxFontSettings.SetStyle(const Value: TFontStyles);
begin
  if FStyle <> Value then
  begin
    FStyle := Value;
    Modified;
  end;
end;

procedure TCubxFontSettings.Apply(AFont: TFont);
begin
  if AFont = nil then
    Exit;
  if FName <> '' then
    AFont.Name := FName;
  if FColor <> clNone then
    AFont.Color := FColor;
  AFont.Style := FStyle;
  { Size is a percentage applied by the caller on top of the base size. }
end;

procedure TCubxFontSettings.Assign(Src: TPersistent);
var
  Other: TCubxFontSettings;
begin
  if Src is TCubxFontSettings then
  begin
    Other := TCubxFontSettings(Src);
    FColor := Other.FColor;
    FName := Other.FName;
    FSize := Other.FSize;
    FStyle := Other.FStyle;
  end
  else
    inherited Assign(Src);
end;

{ Helpers }

function CubxMeasureText(ACanvas: TCanvas; const S: string;
  MaxWidth: Integer): TPoint;
var
  Size: TSize;
begin
  if S = '' then
    Exit(CubxPoint(0, 0));
  Size := ACanvas.TextExtent('Ay');
  Result.X := ACanvas.TextWidth(S);
  Result.Y := Size.cy;
end;

procedure CubxDrawSeparatorLine(ACanvas: TCanvas; const R: TRect;
  Vertical: Boolean);
begin
  ACanvas.Pen.Color := clGray;
  ACanvas.Pen.Style := psSolid;
  if Vertical then
  begin
    ACanvas.MoveTo(R.Left + (R.Right - R.Left) div 2, R.Top + 2);
    ACanvas.LineTo(R.Left + (R.Right - R.Left) div 2, R.Bottom - 2);
  end
  else
  begin
    ACanvas.MoveTo(R.Left + 2, R.Top + (R.Bottom - R.Top) div 2);
    ACanvas.LineTo(R.Right - 2, R.Top + (R.Bottom - R.Top) div 2);
  end;
end;

procedure CubxFillGradient(ACanvas: TCanvas; const R: TRect;
  AColor1, AColor2: TColor; Horizontal: Boolean);
var
  I: Integer;
  Steps: Integer;
  R1, G1, B1, R2, G2, B2: Byte;
  C: TColor;
  LineRect: TRect;

  function ComponentOf(Color: TColor; Shift: Byte): Byte;
  begin
    Result := (Color shr Shift) and $FF;
  end;

begin
  if R.Right <= R.Left then Exit;
  if R.Bottom <= R.Top then Exit;
  R1 := ComponentOf(AColor1, 16); G1 := ComponentOf(AColor1, 8); B1 := ComponentOf(AColor1, 0);
  R2 := ComponentOf(AColor2, 16); G2 := ComponentOf(AColor2, 8); B2 := ComponentOf(AColor2, 0);
  if Horizontal then
    Steps := R.Right - R.Left
  else
    Steps := R.Bottom - R.Top;
  if Steps <= 1 then
  begin
    ACanvas.Brush.Color := AColor1;
    ACanvas.FillRect(R);
    Exit;
  end;
  ACanvas.Pen.Style := psClear;
  for I := 0 to Steps - 1 do
  begin
    C := RGBToColor(
      R1 + Round((R2 - R1) * I / (Steps - 1)),
      G1 + Round((G2 - G1) * I / (Steps - 1)),
      B1 + Round((B2 - B1) * I / (Steps - 1)));
    ACanvas.Brush.Color := C;
    if Horizontal then
    begin
      LineRect := CubxRect(R.Left + I, R.Top, R.Left + I + 1, R.Bottom);
      ACanvas.FillRect(LineRect);
    end
    else
    begin
      LineRect := CubxRect(R.Left, R.Top + I, R.Right, R.Top + I + 1);
      ACanvas.FillRect(LineRect);
    end;
  end;
  ACanvas.Pen.Style := psSolid;
end;

function CubxPoint(X, Y: Integer): TPoint;
begin
  Result.X := X;
  Result.Y := Y;
end;

function CubxRect(ALeft, ATop, ARight, ABottom: Integer): TRect;
begin
  Result.Left := ALeft;
  Result.Top := ATop;
  Result.Right := ARight;
  Result.Bottom := ABottom;
end;

function CubxMethodsEqual(const M1, M2: TMethod): Boolean;
begin
  Result := (M1.Code = M2.Code) and (M1.Data = M2.Data);
end;

function CubxEscapeAmpersands(const S: String): String;
var
  I: Integer;
begin
  Result := S;
  I := 1;
  while I <= Length(Result) do begin
    if Result[I] = '&' then begin
      Inc(I);
      Insert('&', Result, I);
    end;
    Inc(I);
  end;
end;

function CubxGetFormWindowState(F: TCustomForm;
  out RestoreBoundsRect: TRect): TWindowState;
var
  P: TWindowPlacement;
begin
  Result := wsNormal;
  RestoreBoundsRect := Rect(0, 0, 0, 0);
  if Assigned(F) and F.HandleAllocated then begin
    P.Length := SizeOf(TWindowPlacement);
    if GetWindowPlacement(F.Handle, P) then begin
      case P.showCmd of
        SW_SHOWMINIMIZED: Result := wsMinimized;
        SW_SHOWMAXIMIZED: Result := wsMaximized;
      end;
      with P.rcNormalPosition do
        RestoreBoundsRect := Rect(Left, Top, Right - Left, Bottom - Top);
    end;
  end;
end;

procedure CubxSetFormWindowState(F: TCustomForm; WindowState: TWindowState;
  RestoreBoundsRect: TRect);
var
  P: TWindowPlacement;
  R: TRect;
begin
  if Assigned(F) and F.HandleAllocated then begin
    P.Length := SizeOf(TWindowPlacement);
    case WindowState of
      wsMinimized: P.showCmd := SW_SHOWMINIMIZED;
      wsMaximized: P.showCmd := SW_SHOWMAXIMIZED;
    else
      P.showCmd := SW_SHOWNORMAL;
    end;
    with RestoreBoundsRect do
      R := Bounds(Left, Top, Right, Bottom);
    if not IsRectEmpty(R) then
      P.rcNormalPosition := R;
    SetWindowPlacement(F.Handle, P);
  end;
end;

function CubxGetRectOfMonitorContainingRect(const R: TRect;
  const WorkArea: Boolean): TRect;
var
  Mon: TMonitor;
begin
  Mon := Screen.MonitorFromRect(R);
  if WorkArea then
    Result := Mon.WorkareaRect
  else
    Result := Mon.BoundsRect;
end;

function CubxGetRectOfMonitorContainingPoint(const P: TPoint;
  const WorkArea: Boolean): TRect;
var
  Mon: TMonitor;
begin
  Mon := Screen.MonitorFromPoint(P);
  if WorkArea then
    Result := Mon.WorkareaRect
  else
    Result := Mon.BoundsRect;
end;

function CubxGetMessagePosAsPoint: TPoint;
var
  L: DWORD;
begin
  L := GetMessagePos;
  Result.X := Smallint(L and $FFFF);
  Result.Y := Smallint((L shr 16) and $FFFF);
end;

function CubxAddToList(var List: TList; Item: TObject): Boolean;
begin
  if List = nil then
    List := TList.Create;
  Result := List.IndexOf(Item) = -1;
  if Result then
    List.Add(Item);
end;

function CubxRemoveFromList(List: TList; Item: TObject): Boolean;
var
  I: Integer;
begin
  Result := False;
  if List = nil then Exit;
  I := List.IndexOf(Item);
  if I <> -1 then begin
    List.Delete(I);
    Result := True;
  end;
end;

function CubxCreateMonoBitmap(const AWidth, AHeight: Integer;
  const ABits: array of Byte): HBITMAP;
begin
  Result := CreateBitmap(AWidth, AHeight, 1, 1, @ABits[0]);
end;

function CubxIsWindowsXP: Boolean;
begin
  Result := (Win32Platform = VER_PLATFORM_WIN32_NT) and
    ((Win32MajorVersion > 5) or
     ((Win32MajorVersion = 5) and (Win32MinorVersion >= 1)));
end;

function CubxCallTrackMouseEvent(Wnd: HWND; Flags: DWORD): Boolean;
type
  TCubxTrackMouseEventInfo = record
    cbSize: DWORD;
    dwFlags: DWORD;
    hwndTrack: HWND;
    dwHoverTime: DWORD;
  end;
  TCubxTrackMouseEventFunc = function(var Info: TCubxTrackMouseEventInfo)
    : BOOL; stdcall;
var
  Fn: TCubxTrackMouseEventFunc;
  Info: TCubxTrackMouseEventInfo;
  Lib: HMODULE;
begin
  Result := False;
  Lib := GetModuleHandle('user32.dll');
  if Lib = 0 then Exit;
  Fn := TCubxTrackMouseEventFunc(GetProcAddress(Lib,
    'CallTrackMouseEvent'));
  if not Assigned(Fn) then Exit;
  FillChar(Info, SizeOf(Info), 0);
  Info.cbSize := SizeOf(Info);
  Info.hwndTrack := Wnd;
  Info.dwFlags := Flags;
  Result := Fn(Info);
end;

function CubxFindControl(Parent: TWinControl; Child: TControl): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to Parent.ControlCount - 1 do
    if Parent.Controls[I] = Child then begin
      Result := I;
      Break;
    end;
end;

end.