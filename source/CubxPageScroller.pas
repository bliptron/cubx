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

unit CubxPageScroller;

{$mode objfpc}{$H+}

{ ---------------------------------------------------------------------------
  CubxPageScroller — the page-scroller component: a scrolling container
  whose prev/next scroll buttons live in the window's non-client strips
  (phase 6, unit 1 — standalone: no internal runtime consumers; the
  design-time registration arrives with the package pass).

  Port notes (details in the architecture notes):
  - Message routing: the win32 widgetset does not forward the full set of
    non-client window messages to plain controls the way VCL does. The
    handlers that have an LCL counterpart key on the LM_ constant the
    widgetset dispatches (erase-background, size, mouse-move, hit-test);
    the remaining non-client handlers mirror the legacy design on raw keys -
    delivery then depends on the host (the dock layer PERFORMs them for
    dock windows). NOTEs at the sites.
  - The scroll-button painter dispatches on the skin type (the themed
    button element + the skin XP-button + the polygon overlay for the
    non-plain types); the legacy design merges the Delphi-style case with
    the themed one - that backend drops (design decision 2).
  - The legacy design routes its tracking-mouse request through a common-unit
    helper that dynamically loads TrackMouseEvent for Win9x compatibility;
    the port targets XP-or-later and calls it directly. FPC's Windows unit
    declares TME_LEAVE but not the non-client flag; the legacy design passes
    the literal $10 for it (the Windows SDK value) - mirrored.
  - The published republish list drops the three members the LCL surface
    does not declare (the 3D-control flags and the can-resize event).
  - ChangeScale overrides the LCL two-parameter signature (the legacy design's
    extra DPI-change flag does not exist in LCL); the button-size rescale
    is mirrored.
  - The scroll loop's message pump follows the dock layer's capture-loop
    idiom (the qualified Windows.MSG record).
}

interface

uses
  Windows, SysUtils, Classes, Graphics, Controls, ExtCtrls, Types, LCLType,
  LMessages, CubxSkins;

const
  { New hit-test constants for page scrollers }
  HTSCROLLPREV = 30;
  HTSCROLLNEXT = 31;

type
  TCubxPageScrollerOrientation = (tpsoVertical, tpsoHorizontal);
  TCubxPageScrollerButtons = set of (tpsbPrev, tpsbNext);
  TCubxPageScrollerButtonType = (tpsbtUp, tpsbtDown, tpsbtLeft, tpsbtRight);

  TCubxCustomPageScroller = class(TWinControl)
  private
    FAutoRangeCount: Integer;
    FAutoRange: Boolean;
    FAutoScroll: Boolean;
    FButtonSize: Integer;
    FMargin: Integer;
    FOrientation: TCubxPageScrollerOrientation;
    FPosition: Integer;
    FPosRange: Integer;
    FRange: Integer;
    FScrollDirection: Integer;
    FScrollCounter: Integer;
    FScrollPending: Boolean;
    FScrollTimer: TTimer;
    FUpdatingButtons: Boolean;
    FVisibleButtons: TCubxPageScrollerButtons;
    procedure CalcAutoRange;
    function IsRangeStored: Boolean;
    procedure ScrollTimerTimer(Sender: TObject);
    procedure SetButtonSize(Value: Integer);
    procedure SetAutoRange(Value: Boolean);
    procedure SetOrientation(Value: TCubxPageScrollerOrientation);
    procedure SetPosition(Value: Integer);
    procedure SetRange(Value: Integer);
    procedure StopScrolling;
    procedure ValidatePosition(var NewPos: Integer);
    { NOTE: keyed on the LM_ constant the widgetset dispatches - see the
      WMSize NOTE. }
    procedure WMMouseMove(var Message: TLMMouseMove);
      message LM_MOUSEMOVE;
    { NOTE: routing - plain controls do not receive the full set of
      non-client window messages the way VCL-routed controls do; the dock
      layer intercepts them at the window-procedure level and PERFORMs
      them for dock windows only (see the CubxDock NOTEs). The raw-keyed
      non-client handlers below mirror the legacy design so the logic stays
      intact when a host forwards the message. The legacy design decodes the
      size parameters through its typed message record; the port uses the
      dock layer's raw lParam decode, and guards the wParam=0 query case
      (there the lParam is a point, not a parameter block) which the
      legacy design leaves unguarded. }
    procedure WMNCCalcSize(var Message: TLMessage);
      message WM_NCCALCSIZE;
    { NOTE: keyed on the LM_ constant the widgetset dispatches - see the
      WMSize NOTE. }
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
    { NOTE: the legacy design keyed this handler on WM_NCHITTEST; the win32
      widgetset rewrites it to LM_NCHITTEST and dispatches that constant
      (the dock layer keys its hit-test handlers the same way), so the
      port keys on LM_NCHITTEST. The legacy design seeds the result through
      the framework's default message handler and overrides only
      non-client points; no shipped default can be relied on here (the
      dock layer's hit-test NOTE records the same finding), so the port
      seeds the result directly and tests the point against the client
      area mapped to screen coordinates instead. }
    procedure WMNCHitTest(var Message: TLMessage);
      message LM_NCHITTEST;
    { NOTE: raw-keyed mirror (see the WMNCCalcSize routing NOTE) - the
      widgetset consumes non-client button messages for plain controls, so
      this handler is inert at run time for a standalone scroller. The
      legacy design routes the tracking-mouse request through a common-unit
      helper that dynamically loads TrackMouseEvent for Win9x
      compatibility; the port targets XP-or-later and calls it directly.
      FPC's Windows unit declares TME_LEAVE but not the non-client flag;
      the legacy design passes the literal $10 for it (the Windows SDK value,
      which the legacy design annotates) - mirrored. No inherited call: no
      LCL ancestor declares this handler (the dock layer's no-inherited
      NOTE records the same finding); the legacy design's inherited fallback
      in the else branch is dropped. }
    procedure WMNCLButtonDown(var Message: TLMessage);
      message WM_NCLBUTTONDOWN;
    { NOTE: raw-keyed mirror (see the WMNCCalcSize routing NOTE); the
      legacy design keys the handler on the literal $2A2, the port on the
      named constant. No inherited call: no LCL ancestor declares this
      handler; the legacy design's inherited fallback is dropped. }
    procedure WMNCMouseLeave(var Message: TLMessage);
      message WM_NCMOUSELEAVE;
    { NOTE: raw-keyed mirror (see the WMNCCalcSize routing NOTE - the
      widgetset rewrites some non-client mouse messages to their raw
      values before dispatch, so delivery depends on the host). The
      tracking-mouse call mirrors the WMNCLButtonDown NOTE (direct call,
      literal non-client flag). No inherited call: no LCL ancestor
      declares this handler; the legacy design's inherited fallback in the
      else branch is dropped. }
    procedure WMNCMouseMove(var Message: TLMessage);
      message WM_NCMOUSEMOVE;
    { NOTE: raw-keyed mirror (see the WMNCCalcSize routing NOTE) - the
      widgetset does not forward non-client paints to plain controls. }
    procedure WMNCPaint(var Message: TLMessage);
      message WM_NCPAINT;
    { NOTE: the legacy design keyed this handler on WM_SIZE; the win32
      widgetset rewrites it to LM_SIZE and dispatches that constant
      (cf. the text-object handlers in CubxControls), so the port keys on
      LM_SIZE. }
    procedure WMSize(var Message: TLMSize);
      message LM_SIZE;
    procedure WMSkinChange(var Message: TLMessage);
      message WM_CUBXSKINCHANGE;
  protected
    procedure AdjustClientRect(var Rect: TRect); override;
    procedure AlignControls(AControl: TControl; var ARect: TRect); override;
    function AutoScrollEnabled: Boolean; virtual;
    procedure BeginScrolling(HitTest: Integer);
    function CalcClientArea: TRect;
    function CanAutoSize(var NewWidth, NewHeight: Integer): Boolean; override;
    procedure ChangeScale(M, D: Integer); override;
    procedure ConstrainedResize(var MinWidth, MinHeight, MaxWidth,
      MaxHeight: Integer); override;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure DoSetRange(Value: Integer); virtual;
    procedure DrawNCArea(const DrawToDC: Boolean; const ADC: HDC;
      const Clip: HRGN); virtual;
    procedure HandleScrollTimer; virtual;
    procedure Loaded; override;
    procedure Resizing; virtual;
    procedure UpdateButtons;
    property AutoRange: Boolean read FAutoRange write SetAutoRange
      default True;
    property AutoScroll: Boolean read FAutoScroll write FAutoScroll
      default True;
    property ButtonSize: Integer read FButtonSize write SetButtonSize
      default 10;
    property Margin: Integer read FMargin write FMargin default 0;
    property Orientation: TCubxPageScrollerOrientation read FOrientation
      write SetOrientation default tpsoVertical;
    property Range: Integer read FRange write SetRange stored IsRangeStored;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DisableAutoRange;
    procedure EnableAutoRange;
    procedure ScrollToCenter(ARect: TRect); overload;
    procedure ScrollToCenter(AControl: TControl); overload;
    property Position: Integer read FPosition write SetPosition default 0;
  end;

  TCubxPageScroller = class(TCubxCustomPageScroller)
  published
    { NOTE: the legacy design additionally republishes three members the LCL
      surface does not declare (the 3D-control flags and the can-resize
      event); those republishes are dropped. }
    property Align;
    property Anchors;
    property AutoRange;
    property AutoScroll;
    property ButtonSize;
    property Color;
    property Constraints;
    property DockSite;
    property DragCursor;
    property DragKind;
    property DragMode;
    property DoubleBuffered;
    property Enabled;
    property Font;
    property Margin;
    property Orientation;
    property ParentBiDiMode;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property Range;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property Visible;
    property OnClick;
    property OnConstrainedResize;
    property OnContextPopup;
    property OnDblClick;
    property OnDockDrop;
    property OnDockOver;
    property OnDragDrop;
    property OnDragOver;
    property OnEndDock;
    property OnEndDrag;
    property OnEnter;
    property OnExit;
    property OnGetSiteInfo;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnMouseWheel;
    property OnMouseWheelDown;
    property OnMouseWheelUp;
    property OnResize;
    property OnStartDock;
    property OnStartDrag;
    property OnUnDock;
  end;

{ Painting helper }
procedure CubxPaintPageScrollButton(AControl: TControl; ACanvas: TCanvas;
  const ARect: TRect; ButtonType: TCubxPageScrollerButtonType; Hot: Boolean;
  DPI: Integer);

implementation

uses
  CubxCommon, CubxControls, CubxDock, CubxDpi;

const
  ScrollDelay = 300;
  ScrollInterval = 75;

{ Helpers }

{ Unit-local helpers take the Cubx prefix per the house naming scheme. }
function CubxGetMinControlHeight(Control: TControl): Integer;
begin
  if Control.Align = alClient then
    Result := Control.Constraints.MinHeight
  else
    Result := Control.Height;
end;

function CubxGetMinControlWidth(Control: TControl): Integer;
begin
  if Control.Align = alClient then
    Result := Control.Constraints.MinWidth
  else
    Result := Control.Width;
end;

procedure CubxPaintPageScrollButton(AControl: TControl; ACanvas: TCanvas;
  const ARect: TRect; ButtonType: TCubxPageScrollerButtonType; Hot: Boolean;
  DPI: Integer);
var
  R: TRect;
  Flags: Integer;
  X, Y, Sz: Integer;
  C: TColor;
  SknState: TCubxSkinStatesType;
begin
  R := ARect;
  { NOTE: the legacy design selects the paint path on the control's skin
    type: the themed branch paints the push-button element through the
    style services and takes the arrow colour from the element, the
    skin branch paints the skin's button through the XP-button helper
    and takes the arrow colour from the skin's text colours; a polygon
    arrow overlays whenever the skin type is not sknNone. The
    legacy design merges the Delphi-style case with the themed one; that
    backend drops (design decision 2). The themed element family is the
    engine's button component surface (the descriptor mapping is 1:1 -
    the same themed push-button family); the arrow colour reads
    through the engine's unified text-colour entry (it folds the
    themed element colour and the skin text colour per skin type).
    DPI is part of the painter API; the sknNone path ignores it. }
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone:
      begin
        if Hot then Flags := DFCS_FLAT
        else Flags := 0;
        case ButtonType of
          tpsbtUp:    Flags := Flags or DFCS_SCROLLUP;
          tpsbtDown:  Flags := Flags or DFCS_SCROLLDOWN;
          tpsbtLeft:  Flags := Flags or DFCS_SCROLLLEFT;
          tpsbtRight: Flags := Flags or DFCS_SCROLLRIGHT;
        end;
        Windows.DrawFrameControl(ACanvas.Handle, R, DFC_SCROLL, Flags);
      end;
    sknWindows:
      begin
        if Hot then SknState := sknsHotTrack
        else SknState := sknsNormal;
        CubxSkinManager.CurrentSkin.PaintThemedElementBackground(AControl,
          ACanvas, ARect, skncButton, SknState, DPI);
        C := CubxSkinManager.CurrentSkin.GetTextColor(AControl,
          skncButton, SknState);
      end;
    sknSkin:
      begin
        CubxDrawXPButton(AControl, ACanvas, R, True, False, Hot,
          False, False, False, DPI);
        if Hot then SknState := sknsHotTrack
        else SknState := sknsNormal;
        C := CubxSkinManager.CurrentSkin.GetTextColor(AControl,
          skncButton, SknState);
      end;
  end;

  { NOTE: the polygon overlay fires for every non-plain skin type; the
    legacy design recomputes the centre with the -1 variant for the down
    and right arrows - mirrored. }
  if CubxSkinManager.GetSkinType(AControl) <> sknNone then begin
    X := (R.Left + R.Right) div 2;
    Y := (R.Top + R.Bottom) div 2;
    Sz := Min(X - R.Left, Y - R.Top) * 3 div 4;
    ACanvas.Brush.Color := C;
    ACanvas.Pen.Color := C;
    case ButtonType of
      tpsbtUp:
        begin
          Inc(Y, Sz div 2);
          ACanvas.Polygon([Point(X + Sz, Y), Point(X, Y - Sz),
            Point(X - Sz, Y)]);
        end;
      tpsbtDown:
        begin
          Y := (R.Top + R.Bottom - 1) div 2;
          Dec(Y, Sz div 2);
          ACanvas.Polygon([Point(X + Sz, Y), Point(X, Y + Sz),
            Point(X - Sz, Y)]);
        end;
      tpsbtLeft:
        begin
          Inc(X, Sz div 2);
          ACanvas.Polygon([Point(X, Y + Sz), Point(X - Sz, Y),
            Point(X, Y - Sz)]);
        end;
      tpsbtRight:
        begin
          X := (R.Left + R.Right - 1) div 2;
          Dec(X, Sz div 2);
          ACanvas.Polygon([Point(X, Y + Sz), Point(X + Sz, Y),
            Point(X, Y - Sz)]);
        end;
    end;
  end;
end;

{ TCubxCustomPageScroller }

procedure TCubxCustomPageScroller.AdjustClientRect(var Rect: TRect);
begin
  if Orientation = tpsoVertical then
  begin
    if tpsbPrev in FVisibleButtons then Dec(Rect.Top, ButtonSize);
    if tpsbNext in FVisibleButtons then Inc(Rect.Bottom, ButtonSize);
    Types.OffsetRect(Rect, 0, -Position);
    if Range > Rect.Bottom - Rect.Top then
      Rect.Bottom := Rect.Top + Range;
  end
  else
  begin
    if tpsbPrev in FVisibleButtons then Dec(Rect.Left, ButtonSize);
    if tpsbNext in FVisibleButtons then Inc(Rect.Right, ButtonSize);
    Types.OffsetRect(Rect, -Position, 0);
    if Range > Rect.Right - Rect.Left then
      Rect.Right := Rect.Left + Range;
  end;
end;

procedure TCubxCustomPageScroller.AlignControls(AControl: TControl;
  var ARect: TRect);
begin
  CalcAutoRange;
  UpdateButtons;
  ARect := ClientRect;
  inherited AlignControls(AControl, ARect);
end;

function TCubxCustomPageScroller.AutoScrollEnabled: Boolean;
begin
  Result := not AutoSize and not (DockSite and UseDockManager);
end;

procedure TCubxCustomPageScroller.BeginScrolling(HitTest: Integer);
var
  { NOTE: the message record follows the dock layer's capture-loop idiom
    (the qualified Windows.MSG record; LCLType re-declares the bare TMsg
    name, and the Win32 message-pump functions expect the Windows record). }
  Msg: Windows.MSG;
begin
  if HitTest = HTSCROLLPREV then FScrollDirection := -1
  else FScrollDirection := 1;
  try
    SetCapture(Handle);
    FScrollCounter := FScrollDirection * 8;
    FScrollPending := True;
    FScrollTimer.Enabled := True;
    DrawNCArea(False, 0, 0);
    HandleScrollTimer;
    FScrollPending := True;
    FScrollTimer.Interval := ScrollDelay;

    while GetCapture = Handle do
    begin
      case Integer(Windows.GetMessage(Msg, 0, 0, 0)) of
        -1: Break; { if GetMessage failed }
        0:
          begin
            { Repost WM_QUIT messages }
            Windows.PostQuitMessage(Integer(Msg.wParam));
            Break;
          end;
      end;

      case Msg.message of
        WM_KEYDOWN, WM_KEYUP:
          if Msg.wParam = VK_ESCAPE then
            Break;
        WM_LBUTTONDOWN, WM_LBUTTONDBLCLK, WM_LBUTTONUP:
          begin
            Break;
          end;
        WM_RBUTTONDOWN..WM_MBUTTONDBLCLK:
          { Ignore all other mouse up/down messages }
          ;
        WM_TIMER:
          begin
            HandleScrollTimer;
          end;
      else
        Windows.TranslateMessage(Msg);
        Windows.DispatchMessage(Msg);
      end;
    end;
  finally
    StopScrolling;
    if GetCapture = Handle then ReleaseCapture;
  end;
end;

procedure TCubxCustomPageScroller.CalcAutoRange;
var
  I: Integer;
  Bias: Integer;
  NewRange, AlignMargin: Integer;
  CW, CH: Integer;
  Control: TControl;
begin
  if (FAutoRangeCount <= 0) and AutoRange then
  begin
    if AutoScrollEnabled then
    begin
      NewRange := 0;
      AlignMargin := 0;
      if Position > 0 then Bias := ButtonSize
      else Bias := 0;
      CW := ClientWidth;
      CH := ClientHeight;
      DisableAlign;
      for I := 0 to ControlCount - 1 do
      begin
        Control := Controls[I];
        if Control.Visible or (csDesigning in Control.ComponentState) and
          not (csNoDesignVisible in Control.ControlStyle) then
        begin
          if Orientation = tpsoVertical then
          begin
            if Control.Align in [alTop, alBottom, alClient] then
              Control.Width := CW;
            case Control.Align of
              alTop, alNone:
                if (Control.Align = alTop) or
                  (Control.Anchors * [akTop, akBottom] = [akTop]) then
                  NewRange := Max(NewRange,
                    Position + Control.Top + Control.Height + Bias);
              alBottom: Inc(AlignMargin, Control.Height);
              alClient: Inc(AlignMargin, CubxGetMinControlHeight(Control));
            end
          end
          else
          begin
            if Control.Align in [alLeft, alRight, alClient] then
              Control.Height := CH;
            case Control.Align of
              alLeft, alNone:
                if (Control.Align = alLeft) or
                  (Control.Anchors * [akLeft, akRight] = [akLeft]) then
                  NewRange := Max(NewRange,
                    Position + Control.Left + Control.Width + Bias);
              alRight: Inc(AlignMargin, Control.Width);
              alClient: Inc(AlignMargin, CubxGetMinControlWidth(Control));
            end;
          end;
        end;
      end;
      EnableAlign;
      DoSetRange(NewRange + AlignMargin + Margin);
    end
    else DoSetRange(0);
  end;
end;

function TCubxCustomPageScroller.CalcClientArea: TRect;
begin
  Result := ClientRect;
  if Orientation = tpsoVertical then
  begin
    if tpsbPrev in FVisibleButtons then Dec(Result.Top, ButtonSize);
    if tpsbNext in FVisibleButtons then Inc(Result.Bottom, ButtonSize);
  end
  else
  begin
    if tpsbPrev in FVisibleButtons then Dec(Result.Left, ButtonSize);
    if tpsbNext in FVisibleButtons then Inc(Result.Right, ButtonSize);
  end;
end;

function TCubxCustomPageScroller.CanAutoSize(
  var NewWidth, NewHeight: Integer): Boolean;
begin
  Result := NewHeight > FButtonSize * 3;
end;

procedure TCubxCustomPageScroller.ChangeScale(M, D: Integer);
begin
  inherited ChangeScale(M, D);
  { NOTE: the legacy design carries the VCL scaling-framework signature (an
    extra DPI-change flag parameter that the LCL method does not have);
    the button-size rescale itself is mirrored. }
  FButtonSize := MulDiv(FButtonSize, M, D);
end;

procedure TCubxCustomPageScroller.ConstrainedResize(var MinWidth, MinHeight,
  MaxWidth, MaxHeight: Integer);
begin
  { The legacy design deliberately does not call the inherited implementation
    here; mirrored. }
end;

constructor TCubxCustomPageScroller.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csAcceptsControls, csClickEvents,
    csDoubleClicks];
  FAutoScroll := True;
  FAutoRange := True;
  FButtonSize := 10;
  FScrollTimer := TTimer.Create(Self);
  FScrollTimer.Enabled := False;
  FScrollTimer.Interval := 60;
  FScrollTimer.OnTimer := @ScrollTimerTimer;
  Width := 64;
  Height := 64;
  CubxSkinManager.AddSkinNotification(Self);
end;

procedure TCubxCustomPageScroller.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  { Disable complete redraws when size changes: CS_H/VREDRAW cause
    flicker and are not necessary for this control at run time }
  with Params.WindowClass do
    Style := Style and not (CS_HREDRAW or CS_VREDRAW);
end;

destructor TCubxCustomPageScroller.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  inherited;
end;

procedure TCubxCustomPageScroller.DisableAutoRange;
begin
  Inc(FAutoRangeCount);
end;

procedure TCubxCustomPageScroller.DoSetRange(Value: Integer);
begin
  FRange := Value;
  if FRange < 0 then FRange := 0;
  UpdateButtons;
end;

procedure TCubxCustomPageScroller.DrawNCArea(const DrawToDC: Boolean;
  const ADC: HDC; const Clip: HRGN);
const
  CBtns: array [TCubxPageScrollerOrientation, Boolean] of
    TCubxPageScrollerButtonType =
    ((tpsbtUp, tpsbtDown), (tpsbtLeft, tpsbtRight));
var
  DC: HDC;
  R, CR, BR: TRect;
  ACanvas: TCanvas;
  PrevBtnSize, NextBtnSize: Integer;
begin
  if FVisibleButtons = [] then Exit;
  if not DrawToDC then DC := GetWindowDC(Handle)
  else DC := ADC;
  try
    GetWindowRect(Handle, R);
    Types.OffsetRect(R, -R.Left, -R.Top);
    if not DrawToDC then
    begin
      CubxSelectNCUpdateRgn(Handle, DC, Clip);
      CR := R;
      PrevBtnSize := 0;
      NextBtnSize := 0;
      if tpsbPrev in FVisibleButtons then PrevBtnSize := ButtonSize;
      if tpsbNext in FVisibleButtons then NextBtnSize := ButtonSize;
      if Orientation = tpsoVertical then
      begin
        Inc(CR.Top, PrevBtnSize);
        Dec(CR.Bottom, NextBtnSize);
      end
      else
      begin
        Inc(CR.Left, PrevBtnSize);
        Dec(CR.Right, NextBtnSize);
      end;
      with CR do ExcludeClipRect(DC, Left, Top, Right, Bottom);
    end;

    ACanvas := TCanvas.Create;
    try
      ACanvas.Handle := DC;
      ACanvas.Brush.Color := Color;
      ACanvas.FillRect(R);

      { NOTE: the legacy design passes its current PPI to the painter; the
        port resolves the control DPI at the call sites. }
      if tpsbPrev in FVisibleButtons then
      begin
        BR := R;
        if Orientation = tpsoVertical then BR.Bottom := BR.Top + ButtonSize
        else BR.Right := BR.Left + ButtonSize;
        CubxPaintPageScrollButton(Self, ACanvas, BR, CBtns[Orientation, False],
          FScrollDirection < 0, CubxGetControlDPI(Self));
      end;
      if tpsbNext in FVisibleButtons then
      begin
        BR := R;
        if Orientation = tpsoVertical then BR.Top := BR.Bottom - ButtonSize
        else BR.Left := BR.Right - ButtonSize;
        CubxPaintPageScrollButton(Self, ACanvas, BR, CBtns[Orientation, True],
          FScrollDirection > 0, CubxGetControlDPI(Self));
      end;
      { NOTE: the legacy design leaves the canvas brush/pen set to clBlue
        after painting the buttons - dead state, the canvas is freed right
        after; mirrored. }
      ACanvas.Brush.Color := clBlue;
      ACanvas.Pen.Color := clBlue;
    finally
      ACanvas.Handle := 0;
      ACanvas.Free;
    end;
  finally
    if not DrawToDC then ReleaseDC(Handle, DC);
  end;
end;

procedure TCubxCustomPageScroller.EnableAutoRange;
begin
  if FAutoRangeCount > 0 then
  begin
    Dec(FAutoRangeCount);
    if FAutoRangeCount = 0 then CalcAutoRange;
  end;
end;

procedure TCubxCustomPageScroller.HandleScrollTimer;
var
  Pt: TPoint;
  R: TRect;
  OldPosition: Integer;
  OldDirection: Integer;
begin
  GetCursorPos(Pt);
  GetWindowRect(Handle, R);
  if not Types.PtInRect(R, Pt) then
  begin
    StopScrolling;
  end
  else if FScrollDirection = 0 then
  begin
    FScrollTimer.Enabled := False;
    FScrollCounter := 0;
  end
  else
  begin
    OldPosition := Position;
    OldDirection := FScrollDirection;
    if ((FScrollDirection > 0) and (FScrollCounter < 0)) or
      ((FScrollDirection < 0) and (FScrollCounter > 0)) then
      FScrollCounter := 0;
    if FScrollDirection > 0 then Inc(FScrollCounter)
    else Dec(FScrollCounter);
    Position := Position + FScrollCounter;
    if Position = OldPosition then
    begin
      ReleaseCapture;
      FScrollTimer.Enabled := False;
      DrawNCArea(False, 0, 0);
    end
    else
    begin
      { NOTE: the legacy design tests the direction-change condition twice -
        the second test is identical to the first (a leftover); mirrored
        verbatim. }
      if FScrollPending or (FScrollDirection * OldDirection <= 0) or
        (FScrollDirection * OldDirection <= 0) then
        DrawNCArea(False, 0, 0);
    end;
  end;
  if FScrollPending then FScrollTimer.Interval := ScrollInterval;
  FScrollPending := False;
end;

function TCubxCustomPageScroller.IsRangeStored: Boolean;
begin
  Result := not AutoRange;
end;

procedure TCubxCustomPageScroller.Loaded;
begin
  inherited Loaded;
  UpdateButtons;
end;

procedure TCubxCustomPageScroller.Resizing;
begin
  { Does nothing by default }
end;

procedure TCubxCustomPageScroller.ScrollTimerTimer(Sender: TObject);
begin
  HandleScrollTimer;
end;

procedure TCubxCustomPageScroller.ScrollToCenter(ARect: TRect);
var
  X, Y: Integer;
begin
  if Orientation = tpsoVertical then
  begin
    if ARect.Bottom - ARect.Top < Range then
      Y := (ARect.Top + ARect.Bottom) div 2
    else
      Y := ARect.Top;
    Position := Position + Y - Height div 2;
  end
  else
  begin
    if ARect.Right - ARect.Left < Range then
      X := (ARect.Left + ARect.Right) div 2
    else
      X := ARect.Left;
    Position := Position + X - Width div 2;
  end;
end;

procedure TCubxCustomPageScroller.ScrollToCenter(AControl: TControl);
var
  R: TRect;
begin
  R := AControl.ClientRect;
  R.TopLeft := ScreenToClient(AControl.ClientToScreen(R.TopLeft));
  R.BottomRight := ScreenToClient(AControl.ClientToScreen(R.BottomRight));
  ScrollToCenter(R);
end;

procedure TCubxCustomPageScroller.SetAutoRange(Value: Boolean);
begin
  if FAutoRange <> Value then
  begin
    FAutoRange := Value;
    if Value then CalcAutoRange
    else Range := 0;
  end;
end;

procedure TCubxCustomPageScroller.SetButtonSize(Value: Integer);
begin
  if FButtonSize <> Value then
  begin
    FButtonSize := Value;
    UpdateButtons;
  end;
end;

procedure TCubxCustomPageScroller.SetOrientation(
  Value: TCubxPageScrollerOrientation);
begin
  if Orientation <> Value then
  begin
    FOrientation := Value;
    Realign;
  end;
end;

procedure TCubxCustomPageScroller.SetPosition(Value: Integer);
var
  OldPos: Integer;
begin
  if csReading in ComponentState then
    FPosition := Value
  else
  begin
    ValidatePosition(Value);
    if FPosition <> Value then
    begin
      OldPos := FPosition;
      FPosition := Value;

      if OldPos > 0 then Inc(OldPos, ButtonSize);
      if Value > 0 then Inc(Value, ButtonSize);

      if Orientation = tpsoHorizontal then ScrollBy(OldPos - Value, 0)
      else ScrollBy(0, OldPos - Value);
      UpdateButtons;
    end;
  end;
end;

procedure TCubxCustomPageScroller.SetRange(Value: Integer);
begin
  FAutoRange := False;
  DoSetRange(Value);
end;

procedure TCubxCustomPageScroller.StopScrolling;
begin
  if (FScrollDirection <> 0) or (FScrollCounter <> 0) or
    (FScrollTimer.Enabled) then
  begin
    FScrollDirection := 0;
    FScrollCounter := 0;
    FScrollTimer.Enabled := False;
    if HandleAllocated and IsWindowVisible(Handle) then
      DrawNCArea(False, 0, 0);
  end;
end;

procedure TCubxCustomPageScroller.UpdateButtons;
var
  Sz: Integer;
  OldVisibleButtons: TCubxPageScrollerButtons;
  RealignNeeded: Boolean;
begin
  RealignNeeded := False;
  if not FUpdatingButtons and HandleAllocated then
  try
    FUpdatingButtons := True;
    if Orientation = tpsoHorizontal then Sz := Width
    else Sz := Height;
    OldVisibleButtons := FVisibleButtons;
    FVisibleButtons := [];

    FPosRange := Range - Sz;
    if FPosRange < 0 then FPosRange := 0;
    if FPosition > FPosRange - 1 then
    begin
      FPosition := FPosRange;
      RealignNeeded := True;
    end;

    if Sz > ButtonSize * 3 then
    begin
      if Position > 0 then Include(FVisibleButtons, tpsbPrev);
      if Range - Position > Sz then Include(FVisibleButtons, tpsbNext);
    end;
    if FVisibleButtons <> OldVisibleButtons then
    begin
      CubxRecalcNCArea(Self);
      RealignNeeded := True;
    end;
  finally
    FUpdatingButtons := False;
    if RealignNeeded then Realign;
  end;
end;

procedure TCubxCustomPageScroller.ValidatePosition(var NewPos: Integer);
begin
  if NewPos < 0 then NewPos := 0;
  if NewPos > FPosRange then NewPos := FPosRange;
end;

procedure TCubxCustomPageScroller.WMEraseBkgnd(var Message: TLMEraseBkgnd);
begin
  if Color = clNone then
  begin
    CubxDrawParentBackground(Self, Message.DC, ClientRect);
    Message.Result := 1;
  end
  else
    inherited WMEraseBkgnd(Message);
end;

procedure TCubxCustomPageScroller.WMMouseMove(var Message: TLMMouseMove);
begin
  if AutoScroll then StopScrolling;
  inherited WMMouseMove(Message);
end;

procedure TCubxCustomPageScroller.WMNCCalcSize(var Message: TLMessage);
var
  P: PNCCalcSizeParams;
begin
  P := PNCCalcSizeParams(Message.LParam);
  if P <> nil then
    with P^ do
    begin
      if Orientation = tpsoVertical then
      begin
        if tpsbPrev in FVisibleButtons then Inc(rgrc[0].Top, ButtonSize);
        if tpsbNext in FVisibleButtons then Dec(rgrc[0].Bottom, ButtonSize);
      end
      else
      begin
        if tpsbPrev in FVisibleButtons then Inc(rgrc[0].Left, ButtonSize);
        if tpsbNext in FVisibleButtons then Dec(rgrc[0].Right, ButtonSize);
      end;
      Message.Result := 0;
    end;
end;

procedure TCubxCustomPageScroller.WMNCHitTest(var Message: TLMessage);
var
  Pt: TPoint;
  R, CR: TRect;
begin
  {$IFDEF CPUX64}
  Pt := SmallPointToPoint(TSmallPoint(Int64Rec(Message.LParam).Lo));
  {$ELSE}
  Pt := SmallPointToPoint(TSmallPoint(Message.LParam));
  {$ENDIF}
  GetWindowRect(Handle, R);
  if Types.PtInRect(R, Pt) then
  begin
    Message.Result := HTCLIENT;
    { The legacy design overrides only non-client points; the port tests the
      point against the client area mapped to screen coordinates - the
      same finding the dock layer's hit-test NOTE records. }
    CR := ClientRect;
    Types.OffsetRect(CR, R.Left, R.Top);
    if not Types.PtInRect(CR, Pt) then
    begin
      if tpsbPrev in FVisibleButtons then
      begin
        if Orientation = tpsoVertical then
        begin
          if Pt.Y < R.Top + ButtonSize then
            Message.Result := HTSCROLLPREV
        end
        else
        begin
          if Pt.X < R.Left + ButtonSize then
            Message.Result := HTSCROLLPREV
        end;
      end;
      if tpsbNext in FVisibleButtons then
      begin
        if Orientation = tpsoVertical then
        begin
          if Pt.Y >= R.Bottom - ButtonSize then
            Message.Result := HTSCROLLNEXT
        end
        else
        begin
          if Pt.X >= R.Right - ButtonSize then
            Message.Result := HTSCROLLNEXT;
        end;
      end;
    end;
  end
  else
    Message.Result := HTNOWHERE;
end;

procedure TCubxCustomPageScroller.WMNCLButtonDown(var Message: TLMessage);
var
  Track: TTrackMouseEvent;
  HitTest: Integer;
begin
  HitTest := Integer(Message.WParam);
  if (Win32MajorVersion >= 5) or
    (Win32MajorVersion = 4) and (Win32MinorVersion >= 10) then
  begin
    Track.cbSize := SizeOf(Track);
    Track.dwFlags := TME_LEAVE or $10;
    Track.hwndTrack := Handle;
    Track.dwHoverTime := 0;
    TrackMouseEvent(Track);
  end;
  if not AutoScroll and (HitTest in [HTSCROLLPREV, HTSCROLLNEXT]) then
    BeginScrolling(HitTest);
end;

procedure TCubxCustomPageScroller.WMNCMouseLeave(var Message: TLMessage);
begin
  if AutoScroll then StopScrolling;
end;

procedure TCubxCustomPageScroller.WMNCMouseMove(var Message: TLMessage);
var
  OldScrollDirection: Integer;
  HitTest: Integer;
  Track: TTrackMouseEvent;
begin
  HitTest := Integer(Message.WParam);
  if (Win32MajorVersion >= 5) or
    (Win32MajorVersion = 4) and (Win32MinorVersion >= 10) then
  begin
    Track.cbSize := SizeOf(Track);
    Track.dwFlags := TME_LEAVE or $10;
    Track.hwndTrack := Handle;
    Track.dwHoverTime := 0;
    TrackMouseEvent(Track);
  end;
  if AutoScroll then
  begin
    OldScrollDirection := FScrollDirection;
    case HitTest of
      HTSCROLLPREV: FScrollDirection := -1;
      HTSCROLLNEXT: FScrollDirection := 1;
    else
      StopScrolling;
      Exit;
    end;
    if OldScrollDirection <> FScrollDirection then
    begin
      FScrollCounter := 0;
      FScrollPending := True;
      FScrollTimer.Interval := ScrollDelay;
      FScrollTimer.Enabled := True;
      DrawNCArea(False, 0, 0);
    end;
  end;
end;

procedure TCubxCustomPageScroller.WMNCPaint(var Message: TLMessage);
begin
  DrawNCArea(False, 0, HRGN(Message.WParam));
end;

procedure TCubxCustomPageScroller.WMSize(var Message: TLMSize);
begin
  FUpdatingButtons := True;
  try
    CalcAutoRange;
  finally
    FUpdatingButtons := False;
  end;
  Inc(FAutoRangeCount);
  inherited WMSize(Message);
  Resizing;
  Dec(FAutoRangeCount);
end;

procedure TCubxCustomPageScroller.WMSkinChange(var Message: TLMessage);
begin
  if HandleAllocated then
    RedrawWindow(Handle, nil, 0, RDW_FRAME or RDW_INVALIDATE or RDW_ERASE);
end;

end.