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

unit CubxColorPickerForm;

{$mode objfpc}{$H+}

{ The color picker form: the picker window that the color edit's
  drop-down menu shows, plus the menu class that hosts it.

  Pass 4.6c completes the form (pass 4.6b landed the skeleton): the
  layout is built in code, the palette swatches are generated in code,
  and every handler mirrors the legacy design.

  The menu descends from the CubxFormPopupMenu base (the port of the
  legacy design's form-popup-menu base): its constructor sets the popup
  border style and its class-event override (DoGetPopupFormClass)
  names the picker form; the base hosts the form modeless in the
  wrapper popup (the application loop keeps the drag object and the
  eyedropper timer running), the library-wide global tracks the open
  menu, and the handlers and the editors unit read/close that
  global, mirroring the legacy design.

  LCL gaps handled in this unit:
  - The legacy design streams its layout from a dfm; the port builds the
    layout in code (the form constructor). Design-time-only dfm
    artifacts (the panel's and the label's name-based captions) are
    not mirrored, and the legacy design's create-handler body is folded
    into the constructor (the widgetset fires the create hook inside
    the base constructor, before the code-built children exist).
  - Members carrying the legacy design's library prefix are renamed (the
    prefix forms forbidden identifier junctions): the tab control,
    the tab sheets, the color list box and the panel keep their
    remaining names; the list-box click handler is renamed to match.
  - The legacy design embeds a fixed palette bitmap in the dfm's picture
    blob. The port generates the swatch grid in code from a colour
    table (no binary resource), at the control's current DPI.
  - The legacy design's tab control carries three glyph image lists and
    separate tab-item objects (the tabs are icon-only). The
    widgetset page control has neither, so the tab headers stay
    blank and the dialog buttons keep no glyph. The tab control's
    background invalidation and active-tab-change event have no
    widgetset counterpart (its changing event is a pre-change cancel
    event that the page-control unit never fires), so tab-change
    recentering is not ported; the centering still runs from the
    show and resize handlers.
  - The legacy design's eye-dropper cursor is a custom cursor loaded
    from the library's binary cursor resource; the port has no
    cursor resource, so the closest standard cursor is used.
  - The legacy design's themed/skin paint branches (the dialog-button
    backgrounds, the panel's XP dock/toolbar background) are ported
    (the stale engine notes refreshed): the dialog-button handler
    dispatches on the skin type through the engine surface and the
    panel wires the draw-background handler (the dock painter is
    synthesized in the skin-items unit - the legacy design exports the
    equivalent from its item unit).
}

interface

uses
  Windows, Classes, SysUtils, Controls, Graphics, Forms,
  ExtCtrls, Dialogs, ComCtrls,
  CubxCommon, CubxDpi, CubxControls, CubxSkinItems, CubxSkins,
  CubxExtEditors, CubxFormPopupMenu;

type
  { TCubxColorPickerDragObject }

  TCubxColorPickerDragObject = class(TDragControlObject)
  protected
    function GetDragCursor(Accepted: Boolean; X, Y: Integer): TCursor; override;
  end;

  { TCubxColorEditPopupMenu }

  TCubxColorEditPopupMenu = class(TCubxFormPopupMenu)
  protected
    procedure DoGetPopupFormClass(var AFormClass: TCustomFormClass); override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  { TCubxColorPickerForm }

  TCubxColorPickerForm = class(TForm)
    { NOTE: the members that carried the legacy design's library prefix
      are renamed (see the unit header); the legacy design's separate
      tab-item objects and glyph image lists are not ported. }
    Timer1: TTimer;
    imgColorPicker: TImage;
    TabControl: TPageControl;
    TabSheet1: TTabSheet;
    TabSheet2: TTabSheet;
    imgPalette: TImage;
    btnColorPicker: TCubxSpeedButton;
    TabSheet3: TTabSheet;
    ColorListBox: TCubxColorListBox;
    ColorDialog1: TColorDialog;
    Panel1: TCubxPanel;
    btnColorNone: TCubxSpeedButton;
    btnColorDialog: TCubxSpeedButton;
    btnColor: TCubxSpeedButton;
    btnLabel: TCubxLabel;
    procedure Timer1Timer(Sender: TObject);
    procedure imgPaletteMouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure btnColorPickerStartDrag(Sender: TObject;
      var DragObject: TDragObject);
    procedure btnColorPickerEndDrag(Sender, Target: TObject; X, Y: Integer);
    procedure FormResize(Sender: TObject);
    procedure ColorListBoxClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure btnColorDraw(Sender: TObject; ACanvas: TCanvas;
      ARect: TRect; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean);
    procedure btnColorNoneClick(Sender: TObject);
    procedure btnColorNoneMouseEnter(Sender: TObject);
    procedure btnColorDialogClick(Sender: TObject);
    procedure btnColorDialogMouseEnter(Sender: TObject);
    procedure btnColorDialogDraw(Sender: TObject; ACanvas: TCanvas;
      ARect: TRect; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean);
    procedure Panel1DrawBackground(Sender: TObject; ACanvas: TCanvas;
      ARect: TRect; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean);
    procedure btnColorDialogMouseLeave(Sender: TObject);
    procedure btnColorNoneMouseLeave(Sender: TObject);
    procedure imgPaletteMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
  protected
    FSelectedColor: TColor;
    FPrevLabelColor: TColor;
    FColorPickerDragObject: TCubxColorPickerDragObject;
    procedure CenterImages;
  public
    constructor Create(AOwner: TComponent); override;
    function GetSelectedColor: TColor;
    procedure SetSelectedColor(AColor: TColor);
    procedure UpdateColorLabel(AColor: TColor; AButtonType: Integer = -1);
    property SelectedColor: TColor read FSelectedColor write FSelectedColor;
  end;

{ Helpers }
procedure CubxScreenShot(SourceR: TRect; DestCanvas: TCanvas; DestR: TRect);
procedure CubxScreenShotMagnify(DestCanvas: TCanvas; DestR: TRect;
  Crosshair: TColor; out CenterColor: TColor; ZoomFactor: Double = 200);

const
  { NOTE: the legacy design exposed these two strings as resourcestrings;
    the port has no resourcestring precedent, so they are plain
    consts. }
  CubxColorPicker = 'Color Picker';
  CubxClickAndDrag = 'Drag && Drop';

implementation

const
  CubxPaletteCols = 16;
  CubxPaletteRows = 11;
  CubxPaletteSeparator = TColor($00010101);
  CubxPaletteColors: array[0..175] of TColor = (
    $000000, $111111, $222222, $333333, $444444, $555555, $666666, $777777,
    $888888, $999999, $AAAAAA, $BBBBBB, $CCCCCC, $DDDDDD, $EEEEEE, $FFFFFF,
    $0000FF, $0060FF, $00BFFF, $00FFDF, $00FF80, $00FF20, $40FF00, $9FFF00,
    $FFFF00, $FF9F00, $FF4000, $FF0020, $FF0080, $FF00DF, $BF00FF, $6000FF,
    $2626FF, $2678FF, $26C9FF, $26FFE4, $26FF93, $26FF41, $5CFF26, $AEFF26,
    $FFFF26, $FFAE26, $FF5C26, $FF2641, $FF2693, $FF26E4, $C926FF, $7826FF,
    $6666FF, $669FFF, $66D9FF, $66FFEC, $66FFB2, $66FF79, $8CFF66, $C6FF66,
    $FFFF66, $FFC666, $FF8C66, $FF6679, $FF66B2, $FF66EC, $D966FF, $9F66FF,
    $A6A6FF, $A6C7FF, $A6E9FF, $A6FFF4, $A6FFD2, $A6FFB1, $BCFFA6, $DEFFA6,
    $FFFFA6, $FFDEA6, $FFBCA6, $FFA6B1, $FFA6D2, $FFA6F4, $E9A6FF, $C7A6FF,
    $0000BF, $0048BF, $008FBF, $00BFA7, $00BF60, $00BF18, $30BF00, $78BF00,
    $BFBF00, $BF7800, $BF3000, $BF0018, $BF0060, $BF00A7, $8F00BF, $4800BF,
    $00008C, $00358C, $00698C, $008C7B, $008C46, $008C12, $238C00, $588C00,
    $8C8C00, $8C5800, $8C2300, $8C0012, $8C0046, $8C007B, $69008C, $35008C,
    $0F0F66, $0F3066, $0F5066, $0F665B, $0F663B, $0F661A, $25660F, $45660F,
    $66660F, $66450F, $66250F, $660F1A, $660F3B, $660F5B, $500F66, $300F66,
    $38388C, $38588C, $38778C, $388C82, $388C62, $388C43, $4D8C38, $6D8C38,
    $8C8C38, $8C6D38, $8C4D38, $8C3843, $8C3862, $8C3882, $77388C, $58388C,
    $363659, $364359, $365059, $365955, $365947, $36593A, $3E5936, $4C5936,
    $595936, $594C36, $593E36, $59363A, $593647, $593655, $503659, $433659,
    $060640, $061C40, $063140, $064039, $064023, $06400E, $154006, $2A4006,
    $404006, $402A06, $401506, $40060E, $400623, $400639, $310640, $1C0640
  );

procedure BuildCubxPaletteBitmap(ABitmap: TBitmap; AWidth,
  AHeight: Integer);
var
  C, R, X, Y, CW, CH: Integer;
begin
  if AWidth < 1 then AWidth := 1;
  if AHeight < 1 then AHeight := 1;
  ABitmap.SetSize(AWidth, AHeight);
  ABitmap.Canvas.Brush.Style := bsSolid;
  ABitmap.Canvas.Brush.Color := CubxPaletteSeparator;
  ABitmap.Canvas.FillRect(Rect(0, 0, AWidth, AHeight));
  for R := 0 to CubxPaletteRows - 1 do
    for C := 0 to CubxPaletteCols - 1 do
    begin
      X := C * AWidth div CubxPaletteCols;
      Y := R * AHeight div CubxPaletteRows;
      CW := (C + 1) * AWidth div CubxPaletteCols - X;
      CH := (R + 1) * AHeight div CubxPaletteRows - Y;
      ABitmap.Canvas.Brush.Color := CubxPaletteColors[R * CubxPaletteCols + C];
      ABitmap.Canvas.FillRect(Rect(X, Y, X + Max(1, CW - 1),
        Y + Max(1, CH - 1)));
    end;
end;


{ Helpers }

procedure CubxScreenShot(SourceR: TRect; DestCanvas: TCanvas; DestR: TRect);
var
  DesktopDC: HDC;
begin
  DesktopDC := GetDC(0);
  try
    Windows.StretchBlt(
      DestCanvas.Handle, DestR.Left, DestR.Top,
      DestR.Right - DestR.Left, DestR.Bottom - DestR.Top,
      DesktopDC, SourceR.Left, SourceR.Top,
      SourceR.Right - SourceR.Left, SourceR.Bottom - SourceR.Top,
      SRCCOPY);
  finally
    ReleaseDC(0, DesktopDC);
  end;
end;

procedure CubxScreenShotMagnify(DestCanvas: TCanvas; DestR: TRect;
  Crosshair: TColor; out CenterColor: TColor; ZoomFactor: Double);
var
  W, H, zoomW, zoomH: Integer;
  CursorP, CenterP: TPoint;
  SourceR: TRect;
  Multiplier: Double;
begin
  GetCursorPos(CursorP);

  W := DestR.Right - DestR.Left;
  H := DestR.Bottom - DestR.Top;

  { Get the zoom width and height }
  if ZoomFactor < 0 then ZoomFactor := 100;
  Multiplier := ZoomFactor / 100;
  zoomW := Round(W * Multiplier);
  zoomH := Round(H * Multiplier);

  { Get the zoomed Rect }
  SourceR.Left := CursorP.X - (zoomW div 2);
  SourceR.Top := CursorP.Y - (zoomH div 2);
  SourceR.Right := SourceR.Left + zoomW;
  SourceR.Bottom := SourceR.Top + zoomH;

  DestCanvas.Lock;
  try
    { Draw the screenshot }
    DestCanvas.FillRect(DestR);
    CubxScreenShot(SourceR, DestCanvas, DestR);
    CenterP := Point(W div 2, H div 2);
    CenterColor := DestCanvas.Pixels[CenterP.X, CenterP.Y];

    { Draw the crosshair }
    if Crosshair <> clNone then begin
      DestCanvas.Pen.Color := Crosshair;
      DestCanvas.MoveTo(CenterP.X - (CenterP.X div 2), CenterP.Y);
      DestCanvas.LineTo(CenterP.X + (CenterP.X div 2), CenterP.Y);
      DestCanvas.MoveTo(CenterP.X, CenterP.Y - (CenterP.Y div 2));
      DestCanvas.LineTo(CenterP.X, CenterP.Y + (CenterP.Y div 2));
    end;
  finally
    DestCanvas.Unlock;
  end;
end;

{ TCubxColorPickerDragObject }

function TCubxColorPickerDragObject.GetDragCursor(Accepted: Boolean; X,
  Y: Integer): TCursor;
begin
  { NOTE: the legacy design always returns its custom eye-dropper cursor
    (a cursor resource the port does not carry); the closest standard
    cursor is used. }
  Result := crCross;
end;

{ TCubxColorEditPopupMenu }

constructor TCubxColorEditPopupMenu.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  BorderStyle := pbsSizeableRightBottom;
end;

procedure TCubxColorEditPopupMenu.DoGetPopupFormClass(
  var AFormClass: TCustomFormClass);
begin
  AFormClass := TCubxColorPickerForm;
  inherited DoGetPopupFormClass(AFormClass);
end;

{ TCubxColorPickerForm }

constructor TCubxColorPickerForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  { NOTE: the legacy design streams its layout from a dfm; the port builds
    the layout in code here. The legacy design's create-handler body is
    folded in at the end (see above). }

  { Form properties (dfm geometry) }
  ClientWidth := 209;
  ClientHeight := 192;
  Color := clBtnFace;
  Constraints.MinWidth := 217;
  Constraints.MinHeight := 211;

  { Events (the legacy design wires them in the dfm; the create hook is
    folded into this constructor - see the unit header) }
  OnShow := @FormShow;
  OnResize := @FormResize;
  OnDestroy := @FormDestroy;

  { Tab control (fills the client area; the alignment pass docks the
    top panel first regardless of the creation order) }
  TabControl := TPageControl.Create(Self);
  TabControl.Parent := Self;
  TabControl.Align := alClient;
  { NOTE: the legacy design's tab control carries glyph image lists and
    separate tab-item objects; the widgetset page control has neither
    (see the unit header), so the tab headers stay blank. }

  { Palette tab (created first: the display order is Palette, Colors,
    Dropper - the legacy design's tab items define the display order, not
    the dfm object order) }
  TabSheet1 := TTabSheet.Create(Self);
  TabSheet1.PageControl := TabControl;

  imgPalette := TImage.Create(Self);
  imgPalette.Parent := TabSheet1;
  imgPalette.Left := 5;
  imgPalette.Top := 4;
  imgPalette.Width := 200;
  imgPalette.Height := 137;
  imgPalette.OnMouseDown := @imgPaletteMouseDown;
  imgPalette.OnMouseMove := @imgPaletteMouseMove;

  { Code-drawn swatch grid (replaces the legacy design's embedded
    palette bitmap; regenerated at the current DPI in FormShow). }
  BuildCubxPaletteBitmap(imgPalette.Picture.Bitmap,
    imgPalette.Width, imgPalette.Height);

  { Colors tab }
  TabSheet2 := TTabSheet.Create(Self);
  TabSheet2.PageControl := TabControl;

  ColorListBox := TCubxColorListBox.Create(Self);
  ColorListBox.Parent := TabSheet2;
  ColorListBox.Left := 5;
  ColorListBox.Top := 5;
  ColorListBox.Width := 192;
  ColorListBox.Height := 126;
  ColorListBox.Style := [clbsSystemColors, clbsIncludeNone,
    clbsIncludeDefault, clbsPrettyNames, clbsNoneAsTransparent];
  ColorListBox.Anchors := [akLeft, akTop, akRight, akBottom];
  ColorListBox.TabOrder := 0;
  ColorListBox.OnClick := @ColorListBoxClick;
  ColorListBox.Selected := clActiveBorder;

  { Dropper tab }
  TabSheet3 := TTabSheet.Create(Self);
  TabSheet3.PageControl := TabControl;

  imgColorPicker := TImage.Create(Self);
  imgColorPicker.Parent := TabSheet3;
  imgColorPicker.Left := 2;
  imgColorPicker.Top := 0;
  imgColorPicker.Width := 203;
  imgColorPicker.Height := 136;
  imgColorPicker.Align := alClient;
  imgColorPicker.Visible := False;

  btnColorPicker := TCubxSpeedButton.Create(Self);
  btnColorPicker.Parent := TabSheet3;
  btnColorPicker.Left := 44;
  btnColorPicker.Top := 58;
  btnColorPicker.Width := 113;
  btnColorPicker.Height := 22;
  btnColorPicker.DragMode := dmAutomatic;
  btnColorPicker.OnStartDrag := @btnColorPickerStartDrag;
  btnColorPicker.OnEndDrag := @btnColorPickerEndDrag;

  { Top panel (docked above the tab control) }
  Panel1 := TCubxPanel.Create(Self);
  Panel1.Parent := Self;
  Panel1.Align := alTop;
  Panel1.Height := 26;
  Panel1.TabOrder := 1;
  { NOTE: the legacy design wires the draw-background handler from its
    dfm; the port builds the layout in code, so the wiring sits
    here. }
  Panel1.OnDrawBackground := @Panel1DrawBackground;

  btnColorNone := TCubxSpeedButton.Create(Self);
  btnColorNone.Parent := Panel1;
  btnColorNone.Left := 162;
  btnColorNone.Top := 3;
  btnColorNone.Width := 20;
  btnColorNone.Height := 20;
  btnColorNone.Anchors := [akTop, akRight];
  btnColorNone.OnClick := @btnColorNoneClick;
  btnColorNone.OnMouseEnter := @btnColorNoneMouseEnter;
  btnColorNone.OnMouseLeave := @btnColorNoneMouseLeave;
  btnColorNone.OnDraw := @btnColorDialogDraw;
  { NOTE: the legacy design gives the two dialog buttons a glyph from one
    of the image lists; the lists are not part of the port (see the
    unit header), so the buttons keep no glyph. }

  btnColorDialog := TCubxSpeedButton.Create(Self);
  btnColorDialog.Parent := Panel1;
  btnColorDialog.Left := 182;
  btnColorDialog.Top := 3;
  btnColorDialog.Width := 20;
  btnColorDialog.Height := 20;
  btnColorDialog.Anchors := [akTop, akRight];
  btnColorDialog.OnClick := @btnColorDialogClick;
  btnColorDialog.OnMouseEnter := @btnColorDialogMouseEnter;
  btnColorDialog.OnMouseLeave := @btnColorDialogMouseLeave;
  btnColorDialog.OnDraw := @btnColorDialogDraw;

  btnColor := TCubxSpeedButton.Create(Self);
  btnColor.Parent := Panel1;
  btnColor.Left := 2;
  btnColor.Top := 2;
  btnColor.Width := 50;
  btnColor.Height := 22;
  btnColor.OnDraw := @btnColorDraw;

  btnLabel := TCubxLabel.Create(Self);
  btnLabel.Parent := Panel1;
  btnLabel.Left := 58;
  btnLabel.Top := 3;
  btnLabel.Width := 47;
  btnLabel.Height := 19;

  { Eye-dropper timer (disabled until a drag starts) }
  Timer1 := TTimer.Create(Self);
  Timer1.Enabled := False;
  Timer1.Interval := 25;
  Timer1.OnTimer := @Timer1Timer;

  { Standard color dialog }
  ColorDialog1 := TColorDialog.Create(Self);
  ColorDialog1.Options := [cdFullOpen];

  { Folded create-handler body (see the unit header): the legacy design's
    dfm caption of the drag button is a design-time artifact; the
    runtime caption is set here. The legacy design sets its custom
    eye-dropper cursor here; the port uses the closest standard
    cursor. }
  btnColorPicker.Caption := CubxClickAndDrag;
  imgPalette.Cursor := crCross;
end;

procedure TCubxColorPickerForm.FormDestroy(Sender: TObject);
begin
  FreeAndNil(FColorPickerDragObject);
end;

procedure TCubxColorPickerForm.FormResize(Sender: TObject);
begin
  CenterImages;
end;

procedure TCubxColorPickerForm.FormShow(Sender: TObject);
var
  DPI: Integer;
begin
  { NOTE: the legacy design also scales and picks one of three glyph image
    lists for the tab headers and the dialog buttons; the lists are
    not part of the port (see the unit header), so only the palette
    scaling is mirrored. }
  DPI := CubxGetControlDPI(Self);
  BuildCubxPaletteBitmap(imgPalette.Picture.Bitmap,
    CubxPPIScale(imgPalette.Width, DPI),
    CubxPPIScale(imgPalette.Height, DPI));

  UpdateColorLabel(GetSelectedColor);
  CenterImages;
end;

procedure TCubxColorPickerForm.CenterImages;
begin
  { Center the images }
  { NOTE: the widgetset page control exposes the active tab index as
    ActivePageIndex. }
  case TabControl.ActivePageIndex of
    0: begin
         imgPalette.Left :=
           (imgPalette.Parent.Width - imgPalette.Width) div 2;
         imgPalette.Top :=
           (imgPalette.Parent.Height - imgPalette.Height) div 2;
       end;
    2: begin
         imgColorPicker.Picture := nil;
       end;
  end;
end;

procedure TCubxColorPickerForm.btnColorDraw(Sender: TObject;
  ACanvas: TCanvas; ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  if PaintStage = pstPrePaint then begin
    PaintDefault := False;
    InflateRect(ARect, -CubxPPIScale(3, CubxGetControlDPI(Self)),
      -CubxPPIScale(3, CubxGetControlDPI(Self)));
    if btnColor.CaptionGlowColor = clNone then
      CubxDrawCheckeredBackground(ACanvas, ARect)
    else begin
      ACanvas.Brush.Color := btnColor.CaptionGlowColor;
      ACanvas.FillRect(ARect);
    end;
    { NOTE: the legacy design's rectangle painter defaults the internal
      border colors to clNone; the port's overload has no defaults,
      so they are passed explicitly (same semantics). }
    CubxDrawRectangle(ACanvas, ARect, 0, clBtnShadow, clBtnHighlight,
      clNone, clNone);
  end;
end;

procedure TCubxColorPickerForm.btnColorNoneClick(Sender: TObject);
begin
  SetSelectedColor(clNone);
end;

procedure TCubxColorPickerForm.btnColorNoneMouseEnter(Sender: TObject);
begin
  FPrevLabelColor := btnColor.CaptionGlowColor;
  UpdateColorLabel(clNone);
end;

procedure TCubxColorPickerForm.btnColorNoneMouseLeave(Sender: TObject);
begin
  UpdateColorLabel(FPrevLabelColor);
end;

procedure TCubxColorPickerForm.btnColorDialogClick(Sender: TObject);
var
  EditButton: TCubxColorEditButton;
  P: TCubxFormPopupMenu;
begin
  P := CubxActiveFormPopupMenu;
  if Assigned(P) and Assigned(P.PopupComponent) and
    (P.PopupComponent is TCubxColorEditButton) then begin
    EditButton := TCubxColorEditButton(P.PopupComponent);
    Parent.Visible := False;
    ColorDialog1.Color := btnColor.CaptionGlowColor;
    if ColorDialog1.Execute then
      EditButton.SelectedColor := ColorDialog1.Color;
    P.ClosePopup(False);
  end;
end;

procedure TCubxColorPickerForm.btnColorDialogMouseEnter(Sender: TObject);
begin
  FPrevLabelColor := btnColor.CaptionGlowColor;
  btnLabel.Caption := CubxColorPicker;
end;

procedure TCubxColorPickerForm.btnColorDialogDraw(Sender: TObject;
  ACanvas: TCanvas; ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
{ Used by btnColorDialog and btnColorNone }
var
  B: TCubxSpeedButton;
  SknState: TCubxSkinStatesType;
begin
  if (PaintStage = pstPrePaint) and (Sender is TCubxSpeedButton) then begin
    PaintDefault := False;
    B := Sender as TCubxSpeedButton;
    if B.MouseInControl then begin
      { NOTE: the legacy design selects the paint path on the control's
        skin type: the themed branch draws the toolbar button through
        the style services, the skin branch paints the skin's toolbar
        background. The legacy design merges the Delphi-style case with
        the themed one; that backend drops (design decision 2). The
        themed descriptor folds through the engine surface (the same
        toolbar-button family the legacy design passes raw); the DPI
        argument is engine-surface fidelity - LCL draws without it. }
      case CubxSkinManager.GetSkinType(Self) of
        sknNone:
          PaintDefault := True;
        sknWindows:
          begin
            if B.Pushed then SknState := sknsPushed
            else SknState := sknsHotTrack;
            CubxSkinManager.CurrentSkin.PaintThemedElementBackground(Self,
              ACanvas, ARect, skncToolbarItem, SknState,
              CubxGetControlDPI(Self));
          end;
        sknSkin:
          begin
            if B.Pushed then SknState := sknsPushed
            else SknState := sknsHotTrack;
            CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
              skncToolbarItem, SknState, True, True);
          end;
      end;
    end;
  end;
end;

procedure TCubxColorPickerForm.Panel1DrawBackground(Sender: TObject;
  ACanvas: TCanvas; ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  if PaintStage = pstPrePaint then begin
    PaintDefault := False;
    { NOTE: the legacy design reads the current PPI through its control
      property; the port reads the control DPI helper. }
    CubxDrawXPDock(Self, ACanvas, ARect, False, CubxGetControlDPI(Self));
    CubxDrawXPToolbar(Self, ACanvas, ARect, True, False, False, True,
      False);
  end;
end;

procedure TCubxColorPickerForm.btnColorDialogMouseLeave(Sender: TObject);
begin
  UpdateColorLabel(FPrevLabelColor);
end;

procedure TCubxColorPickerForm.btnColorPickerStartDrag(Sender: TObject;
  var DragObject: TDragObject);
begin
  FPrevLabelColor := btnColor.CaptionGlowColor;
  Timer1.Enabled := True;
  FColorPickerDragObject := TCubxColorPickerDragObject.Create(btnColorPicker);
  DragObject := FColorPickerDragObject;
end;

procedure TCubxColorPickerForm.btnColorPickerEndDrag(Sender, Target: TObject; X,
  Y: Integer);
var
  CursorP: TPoint;
begin
  Timer1.Enabled := False;
  if imgColorPicker.Visible then begin
    imgColorPicker.Visible := False;
    btnColorPicker.Visible := True;
  end;

  if Assigned(FColorPickerDragObject) then begin
    GetCursorPos(CursorP);
    CursorP := ScreenToClient(CursorP);
    if FColorPickerDragObject.Dropped and not PtInRect(ClientRect, CursorP) then
      SetSelectedColor(btnColor.CaptionGlowColor)
    else
      UpdateColorLabel(FPrevLabelColor);
    FreeAndNil(FColorPickerDragObject);
  end;
end;

procedure TCubxColorPickerForm.imgPaletteMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  SetSelectedColor(btnColor.CaptionGlowColor);
end;

procedure TCubxColorPickerForm.imgPaletteMouseMove(Sender: TObject;
  Shift: TShiftState; X, Y: Integer);
var
  C: TColor;
begin
  C := imgPalette.Picture.Bitmap.Canvas.Pixels[X, Y];
  { NOTE: the legacy design skips the $00010101 color here; the skip is
    mirrored as-is. }
  if C <> $00010101 then
    UpdateColorLabel(C);
end;

procedure TCubxColorPickerForm.ColorListBoxClick(Sender: TObject);
begin
  SetSelectedColor(ColorListBox.Selected);
end;

procedure TCubxColorPickerForm.Timer1Timer(Sender: TObject);
var
  CursorP: TPoint;
  Zoom: Double;
  C: TColor;
begin
  { NOTE: TApplication.Handle is marked platform-specific in the LCL
    (the handle type varies per widgetset), so the compiler emits a
    portability warning for the access; the warning is switched off
    here (the LCL units use the same directive). }
  {$WARN SYMBOL_PLATFORM OFF}
  if not IsIconic(Application.Handle) then begin
    GetCursorPos(CursorP);
    CursorP := ScreenToClient(CursorP);
    if btnColorPicker.Dragging and not PtInRect(ClientRect, CursorP) then begin
      if not imgColorPicker.Visible then begin
        imgColorPicker.Visible := True;
        btnColorPicker.Visible := False;
      end;
      Zoom := 100 / 5; { x5 factor }
      { NOTE: the legacy design reads the highlight color through the
        style services; the port synthesizes it through the engine
        themed system-color helper (design decision 4). }
      CubxScreenShotMagnify(imgColorPicker.Canvas,
        Rect(0, 0, imgColorPicker.Width, imgColorPicker.Height),
        CubxThemedGetSystemColor(clHighlight), C, Zoom);
      UpdateColorLabel(C);
    end
    else
      if imgColorPicker.Visible then begin
        imgColorPicker.Visible := False;
        btnColorPicker.Visible := True;
      end;
  end;
  {$WARN SYMBOL_PLATFORM ON}
end;

function TCubxColorPickerForm.GetSelectedColor: TColor;
var
  B: TCubxColorEditButton;
begin
  Result := clNone;
  if Assigned(CubxActiveFormPopupMenu) then
    if Assigned(CubxActiveFormPopupMenu.PopupComponent) and
      (CubxActiveFormPopupMenu.PopupComponent is TCubxColorEditButton) then begin
      B := TCubxColorEditButton(CubxActiveFormPopupMenu.PopupComponent);
      Result := B.SelectedColor;
    end;
end;

procedure TCubxColorPickerForm.SetSelectedColor(AColor: TColor);
var
  B: TCubxColorEditButton;
begin
  { Inform the library-wide open-popup menu that a selection was made. }
  UpdateColorLabel(AColor);
  FSelectedColor := AColor;
  if Assigned(CubxActiveFormPopupMenu) then begin
    if Assigned(CubxActiveFormPopupMenu.PopupComponent) and
      (CubxActiveFormPopupMenu.PopupComponent is TCubxColorEditButton) then begin
      B := TCubxColorEditButton(CubxActiveFormPopupMenu.PopupComponent);
      B.SelectedColor := AColor;
    end;
    CubxActiveFormPopupMenu.ClosePopup(True);
  end;
end;

procedure TCubxColorPickerForm.UpdateColorLabel(AColor: TColor;
  AButtonType: Integer);
begin
  { NOTE: the legacy design's AButtonType parameter is unused in the
    legacy design's body; it is mirrored for API parity. }
  btnColor.CaptionGlowColor := AColor;
  if AColor = clNone then btnLabel.Caption := CubxColorNone
  else
    if AColor = clDefault then btnLabel.Caption := CubxColorDefault
    else
      btnLabel.Caption := CubxColorToHTML(AColor);
end;

end.