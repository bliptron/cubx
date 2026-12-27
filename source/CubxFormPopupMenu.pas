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

unit CubxFormPopupMenu;

{$mode objfpc}{$H+}

{ Form popups, phase 9.

  Scope (the compatibility scope): the legacy design's form-popup-menu
  family ports onto the LCL surface - the wrapper popup form (the
  borderless topmost container that hosts the user's popup form), the
  size grip, the popup-menu class with the close-notification
  registry, the XP-style painters + the popup-position calculator,
  and the system-animation read.

  Drops/shifts (the locked pass-plan decisions + the runtime
  routing verifications):
  - The animation unit is out of scope: the direction field/property
    drop, the enum + the system read port, and the execution degrades
    to immediate - a synthesized hook global (nil by default) keeps
    the animated branch shape for consumers that can supply a
    backend (the FPC Windows unit has no animation API).
  - The accessibility notification before the handle destruction
    drops (out of scope).
  - The LCL has no application-level message hook: the legacy design's
    click-away mouse-button interception degrades. The rollup now
    rides (a) the wrapper form's own deactivation - the LCL sends
    CM_DEACTIVATE to the deactivated form itself, (b) the ESC
    child-key route synthesized through WantChildKey (direct
    children coverage only), and (c) the popup-control window-proc
    hook (chain kept; both case entries drop - the LCL never
    dispatches the focus-change message and the child-key message
    never arrives).
  - NC routing (runtime-verified): WM_NCHITTEST reaches the form
    message map (via the LM_ conversion) - real handler;
    WM_NCCALCSIZE/WM_NCPAINT never do - inert mirrors + notes.
  - The VCL Styles surface drops: the style-name copies, the stock
    hook re-registration, and the PPI rescale block (the LCL forms
    carry no per-monitor scaling surface; the alClient alignment
    drives the wrapper bounds).
  - The DWM non-client toggle drops (no DWM surface in the FPC
    Windows unit); the shadow flag stays as an API mirror.
  - The print handler defers (the common-unit print helper has no
    FPC counterpart and popups are never printed).
  - The close-message broadcast quirk: the LCL Broadcast reaches
    the direct children only (not the receiving control) - paired
    with the PostMessage to the control itself, the pair covers
    "the control and its children" like the legacy design.
  - The grip cursor: the widgetset consumes WM_SETCURSOR itself and
    reads the control's Cursor property, so the port drives the
    property from a mouse-move tracker (one-event lag).
  - The compiler-directive pragmas (boolean evaluation + legacy
    if-end) drop per the phase-8 lock; the unit carries no
    conditional-compilation directives.
}

interface

uses
  { NOTE: FPC matches identifiers case-insensitively, so the Win32
    type aliases shadow the LCL counterparts when Windows comes
    later in the list. The port convention keeps Windows ahead of
    the LCL units and Types at the tail. }
  Windows, Classes, SysUtils, Controls, Graphics, Forms, Menus,
  LCLType, LMessages, Types,
  CubxCommon, CubxDpi, CubxDock, CubxSkins, CubxSkinItems,
  CubxToolWindow;

const
  { The legacy design derived its popup messages from the user-message
    base; the port uses the WM_APP convention instead (cf. the close
    message in the skin-items unit). Collision-checked: the WM_APP
    numbers in use across the library are 1111/1112/2007/2221/2222/
    3333. }
  WM_CUBXPOPUPINVALIDATE = WM_APP + 2008;
  WM_CUBXPOPUPROLLUP = WM_APP + 2009;

type
  TCubxFormPopupMenu = class;
  TCubxCustomWrapperPopupForm = class;

  TCubxPopupAnimationType = (
    patNone,
    patSlide,
    patFade
  );

  TCubxPopupBorderStyleType = (
    pbsFrame,
    pbsSizeable,
    pbsSizeableBottom,
    pbsSizeableRightBottom
  );

  TCubxPopupFormState = record
    PopupForm: TCustomForm;
    BorderStyle: TFormBorderStyle;
    BoundsRect: TRect;
  end;

  TCubxRollDownEvent = procedure(Sender: TObject;
    var FormWidth, FormHeight: Integer) of object;
  TCubxRollUpEvent = procedure(Sender: TObject; Selected: Boolean) of
    object;
  TCubxGetFormClassEvent = procedure(Sender: TObject;
    var AFormClass: TCustomFormClass) of object;

  { Animation backend hook. NOTE: the legacy design imported this from
    its animation unit (out of scope - see the unit header); the port
    synthesizes the hook so consumers can supply a backend. The nil
    default keeps the show/hide path immediate. }
  TCubxAnimateWindowProc = procedure(Wnd: HWND; Duration: Cardinal;
    Flags: Cardinal);

  { TCubxPopupSizeGrip }

  TCubxPopupSizeGrip = class(TWinControl)
  private
    FOnDrawBackground: TCubxDrawEvent;
    procedure WMMouseMove(var Message: TLMMouseMove);
      message LM_MOUSEMOVE;
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
    procedure UpdateGripCursor(const APoint: TPoint);
  protected
    FPopupForm: TCubxCustomWrapperPopupForm;
    procedure DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    function GetGripRect: TRect;
    function GetGripSizerRect: TRect;
    function IsScreenPointInGrip(P: TPoint): Boolean;
  published
    property OnDrawBackground: TCubxDrawEvent
      read FOnDrawBackground write FOnDrawBackground;
  end;

  { TCubxCustomWrapperPopupForm }

  TCubxCustomWrapperPopupForm = class(TCustomForm)
  private
    FHooksInstalled: Boolean;
    FOldPopupControlWndProc: TWndMethod;
    FShowShadows: Boolean;
    FAnimation: TCubxPopupAnimationType;
    FBorderStyle: TCubxPopupBorderStyleType;
    FOnRollDown: TNotifyEvent;
    FOnRollUp: TCubxRollUpEvent;
    { NOTE: the legacy design spelling of this setter hides the LCL base
      method of the same name; the port renames it. }
    procedure SetPopupBorderStyle(const Value: TCubxPopupBorderStyleType);
    procedure InstallHooks;
    procedure UninstallHooks;
    procedure CMDeactivate(var Message: TLMessage); message CM_DEACTIVATE;
    procedure WMCancelMode(var Message: TLMessage);
      message LM_CANCELMODE;
    procedure WMActivate(var Message: TLMActivate); message LM_ACTIVATE;
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
    procedure WMNCCalcSize(var Message: TLMessage);
      message WM_NCCALCSIZE;
    procedure WMNCHitTest(var Message: TLMessage); message LM_NCHITTEST;
    procedure WMNCPaint(var Message: TLMessage); message WM_NCPAINT;
    procedure WMPrint(var Message: TLMessage); message WM_PRINT;
    procedure WMPopupInvalidate(var Message: TLMessage);
      message WM_CUBXPOPUPINVALIDATE;
    procedure WMPopupRollUp(var Message: TLMessage);
      message WM_CUBXPOPUPROLLUP;
  protected
    FPopupControl: TControl;
    FFormPopupMenu: TCubxFormPopupMenu;
    FPaintingClientArea: Boolean;
    FSizeGrip: TCubxPopupSizeGrip;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    procedure PaintBackground(ACanvas: TCanvas; ARect: TRect);
      virtual; abstract;
    function GetSysAnimation: TCubxPopupAnimationType;
    procedure PopupControlWindowProc(var Message: TLMessage); virtual;
    procedure DoRollDown; virtual;
    procedure DoRollUp(Selected: Boolean); virtual;
    property Animation: TCubxPopupAnimationType
      read FAnimation write FAnimation;
    property BorderStyle: TCubxPopupBorderStyleType
      read FBorderStyle write SetPopupBorderStyle default pbsFrame;
    { NOTE: the legacy design consumed the shadow flag through the DWM
      non-client toggle (dropped - see the unit header); the
      property stays as an API mirror. }
    property ShowShadows: Boolean read FShowShadows write FShowShadows
      default True;
    property OnRollDown: TNotifyEvent read FOnRollDown
      write FOnRollDown;
    property OnRollUp: TCubxRollUpEvent read FOnRollUp write FOnRollUp;
  public
    constructor Create(AFormPopupMenu: TCubxFormPopupMenu);
      reintroduce; virtual;
    destructor Destroy; override;
    procedure RollDown(X, Y, AWidth, AHeight: Integer;
      FocusPopup: Boolean = True); overload; virtual;
    procedure RollDown(APopupControl: TControl; AWidth, AHeight: Integer;
      IsVertical: Boolean = False; FocusPopup: Boolean = True); overload;
      virtual;
    procedure RollUp(Selected: Boolean;
      FocusParentControl: Boolean = True); virtual;
    { NOTE: the LCL base method is public; the override matches. }
    function WantChildKey(Child: TControl;
      var Message: TLMessage): Boolean; override;
    property FormPopupMenu: TCubxFormPopupMenu read FFormPopupMenu;
  end;

  TCubxWrapperPopupForm = class(TCubxCustomWrapperPopupForm)
  private
    procedure CMShowingChanged(var Message: TLMessage);
      message CM_SHOWINGCHANGED;
  protected
    procedure PaintBackground(ACanvas: TCanvas; ARect: TRect); override;
  public
    destructor Destroy; override;
  published
    property Height;
    property Width;
    property BorderStyle;
    property ShowShadows;
    property OnRollDown;
    property OnRollUp;
  end;

  { TCubxFormPopupMenu }

  TCubxFormPopupMenu = class(TPopupMenu, ICubxPopupMenu)
  private
    FAutoSize: Boolean;
    FItems: Boolean;
    FNotifies: TList;
    FPopupFocus: Boolean;
    FPopupFormState: TCubxPopupFormState;
    FPopupFormPrevSize: TSize;
    FOnClosePopup: TCubxRollUpEvent;
    FOnBeforeClosePopup: TCubxRollUpEvent;
    FOnBeforePopup: TCubxRollDownEvent;
    FOnGetPopupFormClass: TCubxGetFormClassEvent;
    function GetBorderStyle: TCubxPopupBorderStyleType;
    function GetShowShadows: Boolean;
    procedure SetBorderStyle(const Value: TCubxPopupBorderStyleType);
    procedure SetShowShadows(const Value: Boolean);
    procedure SetPopupForm(const Value: TCustomForm);
  protected
    FPopupForm: TCustomForm;
    { Container of FPopupForm }
    FWrapperForm: TCubxWrapperPopupForm;
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
    procedure BroadcastCloseMessage(Selected: Boolean);
    procedure DoGetPopupFormClass(var AFormClass: TCustomFormClass);
      virtual;
    function InternalPopup(X, Y: Integer; ForceFocus: Boolean;
      PopupControl: TControl = nil): Boolean; virtual;
    procedure InternalClosePopup(Sender: TObject;
      Selected: Boolean); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { NOTE: the legacy design overrode the VCL Popup spelling; the LCL
      method is PopUp. }
    procedure PopUp(X, Y: Integer); override;
    procedure PopupEx(X, Y: Integer; ForceFocus: Boolean); overload;
    procedure PopupEx(PopupControl: TControl; ForceFocus: Boolean);
      overload;
    procedure AddCloseNotification(AObject: TObject);
    procedure RemoveCloseNotification(AObject: TObject);
    procedure ClosePopup(Selected: Boolean);
    property PopupForm: TCustomForm read FPopupForm write SetPopupForm;
  published
    { NOTE: hides the menu-class Items property (the legacy design hid
      it the same way - the popup form carries the items). }
    property Items: Boolean read FItems;
    property AutoSize: Boolean read FAutoSize write FAutoSize
      default False;
    property BorderStyle: TCubxPopupBorderStyleType read GetBorderStyle
      write SetBorderStyle default pbsFrame;
    property PopupFocus: Boolean read FPopupFocus write FPopupFocus
      default False;
    property ShowShadows: Boolean read GetShowShadows write SetShowShadows
      default True;
    property OnClosePopup: TCubxRollUpEvent read FOnClosePopup
      write FOnClosePopup;
    property OnBeforeClosePopup: TCubxRollUpEvent read FOnBeforeClosePopup
      write FOnBeforeClosePopup;
    property OnBeforePopup: TCubxRollDownEvent read FOnBeforePopup
      write FOnBeforePopup;
    property OnGetPopupFormClass: TCubxGetFormClassEvent
      read FOnGetPopupFormClass write FOnGetPopupFormClass;
  end;

var
  CubxActiveFormPopupMenu: TCubxFormPopupMenu = nil;

  { Animation backend hook - nil by default (see the type note). }
  CubxAnimateWindowProc: TCubxAnimateWindowProc = nil;

implementation

const
  { The legacy design kept this border size unscaled (its note says so);
    the port mirrors the value. }
  CUBX_DEFAULT_BORDER_SIZE = 2;

{ Returns whether the system uses flat menus. NOTE: the legacy design's
  common-unit helper wrapped the system-parameter read; the port
  inlines it. The legacy design also gates on the platform check first -
  pre-XP versions can report the flag without it being meaningful. }
function CubxAreFlatMenusEnabled: Boolean;
var
  Flat: Cardinal;
begin
  Result := False;
  if not CubxIsWindowsXP then
    Exit;
  if Windows.SystemParametersInfo(SPI_GETFLATMENU, 0, @Flat, 0) then
    Result := Flat <> 0;
end;

{ Computes the popup position from the anchor control (or the raw
  point), clamped to the monitor that contains it. NOTE: the legacy design
  calls the one-argument VCL ClientToScreen helper on the parent
  control; the FPC counterpart takes the handle, so the port spells it
  out. }
function CubxCalcPopupPosition(const X, Y, Width, Height: Integer;
  PopupControl: TControl = nil; IsVertical: Boolean = False): TPoint;
var
  R, MonitorR: TRect;
begin
  if Assigned(PopupControl) then begin
    Result := Point(0, 0);
    if PopupControl.Parent = nil then
      Exit;

    R := PopupControl.BoundsRect;
    Windows.ClientToScreen(PopupControl.Parent.Handle, R.TopLeft);
    Windows.ClientToScreen(PopupControl.Parent.Handle, R.BottomRight);

    if IsVertical then
      Result := Point(R.Right, R.Top)
    else
      Result := Point(R.Left, R.Bottom);

    MonitorR := CubxGetRectOfMonitorContainingPoint(Result, True);

    if IsVertical then begin
      if Result.X + Width > MonitorR.Right then
        Result.X := R.Left - Width;
      if Result.Y + Height > MonitorR.Bottom then
        if R.Bottom > MonitorR.Bottom then
          Result.Y := MonitorR.Bottom - Height
        else
          Result.Y := R.Bottom - Height;
    end
    else begin
      if Result.X + Width > MonitorR.Right then
        if R.Right > MonitorR.Right then
          Result.X := MonitorR.Right - Width
        else
          Result.X := R.Right - Width;
      if Result.Y + Height > MonitorR.Bottom then
        Result.Y := R.Top - Height;
    end;
  end
  else begin
    Result := Point(X, Y);
    MonitorR := CubxGetRectOfMonitorContainingPoint(Result, True);
    if X + Width > MonitorR.Right then
      Result.X := X - Width;
    if Y + Height > MonitorR.Bottom then
      Result.Y := Y - Height;
  end;
end;

{ Paints the status-bar background + grip family (mirrors the
  legacy design painter; the LCL theme surface replaces the legacy design's
  style-services route). }
procedure CubxDrawXPStatusBar(AControl: TControl; ACanvas: TCanvas;
  ARect, AGripRect: TRect; DPI: Integer);
var
  C1, C2: TColor;
  Opt: TCubxSkinOptionCategory;
begin
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone:
      begin
        if not Windows.IsRectEmpty(ARect) then begin
          CubxFillRect(ACanvas, ARect, clBtnFace);
          CubxDrawRectangle(ACanvas, ARect, 0, clBtnShadow, clWindow,
            clNone, clNone);
        end;
        if not Windows.IsRectEmpty(AGripRect) then begin
          Types.InflateRect(AGripRect, 0, -1);
          Windows.DrawFrameControl(ACanvas.Handle, AGripRect,
            DFC_SCROLL, DFCS_SCROLLSIZEGRIP);
        end;
      end;
    sknWindows:
      begin
        if not Windows.IsRectEmpty(ARect) then
          CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
            AControl, ACanvas, ARect, skncStatusBar, True, False, False,
            False, False, False, False, DPI);
        if not Windows.IsRectEmpty(AGripRect) then
          CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
            AControl, ACanvas, AGripRect, skncStatusBarGrip, True,
            False, False, False, False, False, False, DPI);
      end;
    sknSkin:
      begin
        if not Windows.IsRectEmpty(ARect) then
          CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
            skncStatusBar, sknsNormal, True, True);
        if not Windows.IsRectEmpty(AGripRect) then begin
          Opt := CubxSkinManager.CurrentSkin.Options(skncStatusBarGrip);
          C1 := Opt.Body.Color1;
          C2 := Opt.Body.Color2;
          CubxDrawXPGrip(ACanvas, AGripRect, C1, C2, DPI);
        end;
      end;
  end;
end;

{ Paints the popup-window background (mirrors the legacy design painter).
  NOTE: the legacy design also took the open item-viewer rect, the gutter
  flag and the image size; the call site never activated those
  branches, so the port drops them. The themed variant also drops the
  legacy design's border-details sub-branch (no element-details route on
  the LCL theme surface) and the sknDelphiStyle label is unreachable
  (the engine never returns it). }
procedure CubxDrawXPMenuPopupWindow(AControl: TControl;
  ACanvas: TCanvas; ARect: TRect; DPI: Integer);
var
  SaveIndex: Integer;
  SkinType: TCubxSkinType;
begin
  SkinType := CubxSkinManager.GetSkinType(AControl);
  { If it's Windows theme and we're not on Vista do default painting }
  if (SkinType = sknWindows) and not CubxIsWinVistaOrUp then
    SkinType := sknNone;

  case SkinType of
    sknNone:
      { Windows 9x, 2000 and XP }
      if not CubxAreFlatMenusEnabled then begin
        Windows.DrawEdge(ACanvas.Handle, ARect, EDGE_RAISED,
          BF_RECT or BF_ADJUST);
        CubxFillRect(ACanvas, ARect, clBtnFace);
      end
      else
        CubxFillRect(ACanvas, ARect, clMenu, clBtnShadow);
    sknWindows:
      { Only Windows Vista painting; XP just fills the background }
      begin
        SaveIndex := Windows.SaveDC(ACanvas.Handle);
        try
          CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
            AControl, ACanvas, ARect, skncPopup, sknsNormal, DPI);
        finally
          Windows.RestoreDC(ACanvas.Handle, SaveIndex);
        end;
        { Don't paint the gutter on Windows }
      end;
    sknSkin:
      CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
        skncPopup, sknsNormal, True, True);
  end;
end;

{ Paints the non-client area and the client background, used by the
  non-client paint handler. NOTE: the legacy design also routes this
  through the (dropped) print helper. }
procedure CubxPopupWindowNCPaintProc(Wnd: HWND; DC: HDC;
  AppData: TObject);
var
  ACanvas: TCanvas;
  R: TRect;
  PopupWindow: TCubxCustomWrapperPopupForm;
begin
  ACanvas := TCanvas.Create;
  try
    ACanvas.Handle := DC;
    Windows.GetWindowRect(Wnd, R);
    Types.OffsetRect(R, -R.Left, -R.Top);

    { If it's used by the erase-background handler, offset the rect }
    PopupWindow := TCubxCustomWrapperPopupForm(AppData);
    if PopupWindow.FPaintingClientArea then begin
      PopupWindow.FPaintingClientArea := False;
      Types.OffsetRect(R, -CUBX_DEFAULT_BORDER_SIZE,
        -CUBX_DEFAULT_BORDER_SIZE);
    end;

    PopupWindow.PaintBackground(ACanvas, R);
  finally
    ACanvas.Handle := 0;
    ACanvas.Free;
  end;
end;

//WMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWM
{ TCubxPopupSizeGrip }

constructor TCubxPopupSizeGrip.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  if Assigned(AOwner) and (AOwner is TCubxCustomWrapperPopupForm) then
    FPopupForm := AOwner as TCubxCustomWrapperPopupForm;
  Align := alBottom;
  Height := 10;
end;

procedure TCubxPopupSizeGrip.DoDrawBackground(ACanvas: TCanvas;
  ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawBackground) then
    FOnDrawBackground(Self, ACanvas, ARect, PaintStage, PaintDefault);
end;

function TCubxPopupSizeGrip.GetGripRect: TRect;
begin
  { Return the rect of the area that is sizeable: the bottom-right
    corner for the corner variant, the client rect otherwise. }
  Result := Rect(0, 0, 0, 0);
  if not (csDestroying in ComponentState) and Assigned(FPopupForm) and
    (FPopupForm.FBorderStyle in [pbsSizeableBottom,
      pbsSizeableRightBottom]) then
  begin
    Result := ClientRect;
    if FPopupForm.BorderStyle = pbsSizeableRightBottom then
      Result := GetGripSizerRect
    else
      Result := ClientRect;
  end;
end;

function TCubxPopupSizeGrip.GetGripSizerRect: TRect;
var
  DPI: Integer;
begin
  { Return the rect of the grip sizer - the area that carries the
    dots. }
  Result := Rect(0, 0, 0, 0);
  if not (csDestroying in ComponentState) and Assigned(FPopupForm) then
  begin
    DPI := CubxGetControlDPI(Self);
    case FPopupForm.BorderStyle of
      pbsSizeableBottom:
        begin
          Result := ClientRect;
          Result.Left :=
            (Result.Right + Result.Left - CubxPPIScale(20, DPI)) div 2;
          Result.Right := Result.Left + CubxPPIScale(20, DPI);
        end;
      pbsSizeableRightBottom:
        begin
          Result := ClientRect;
          Result.Left := Result.Right - CubxPPIScale(14, DPI);
        end;
    end;
  end;
end;

function TCubxPopupSizeGrip.IsScreenPointInGrip(P: TPoint): Boolean;
var
  GR: TRect;
begin
  Result := False;
  P := ScreenToClient(P);
  GR := GetGripRect;
  if not Windows.IsRectEmpty(GR) and Windows.PtInRect(GR, P) then
    Result := True;
end;

procedure TCubxPopupSizeGrip.MouseDown(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
const
  SC_SizeDown = $F006;
  SC_SizeDownRight = $F008;
var
  P: TPoint;
begin
  { Start the resize when the press lands in the sizeable area. }
  if not (csDesigning in ComponentState) and (Button = mbLeft) and
     Assigned(FPopupForm) then begin
    P := ClientToScreen(Point(X, Y));
    if IsScreenPointInGrip(P) then begin
      ReleaseCapture;
      case FPopupForm.BorderStyle of
        pbsSizeableBottom:
          Windows.SendMessage(FPopupForm.Handle, WM_SYSCOMMAND,
            SC_SizeDown, 0);
        pbsSizeableRightBottom:
          Windows.SendMessage(FPopupForm.Handle, WM_SYSCOMMAND,
            SC_SizeDownRight, 0);
      end;
      Exit;
    end;
  end;

  inherited;
end;

procedure TCubxPopupSizeGrip.WMEraseBkgnd(var Message: TLMEraseBkgnd);
var
  ACanvas: TCanvas;
  PaintDefault: Boolean;
  R, GR, CellR: TRect;
  C1, C2: TColor;
  Opt: TCubxSkinOptionCategory;
  DPI: Integer;
begin
  Message.Result := 1;
  if csDestroying in ComponentState then
    Exit;

  ACanvas := TCanvas.Create;
  ACanvas.Handle := Message.DC;
  try
    R := ClientRect;
    DPI := CubxGetControlDPI(Self);

    { Draw the background }
    PaintDefault := True;
    DoDrawBackground(ACanvas, R, pstPrePaint, PaintDefault);
    if PaintDefault then begin
      GR := Rect(0, 0, 0, 0);
      CubxDrawXPStatusBar(Self, ACanvas, R, GR, DPI);
    end;

    { Draw the grip }
    PaintDefault := True;
    DoDrawBackground(ACanvas, R, pstPostPaint, PaintDefault);
    if PaintDefault then begin
      Opt := CubxSkinManager.CurrentSkin.Options(skncStatusBarGrip);
      C1 := Opt.Body.Color1;
      if (C1 = clNone) or
         (CubxSkinManager.GetSkinType(Self) <> sknSkin) then
        C1 := clBtnShadow;
      C2 := Opt.Body.Color2;
      if (C2 = clNone) or
         (CubxSkinManager.GetSkinType(Self) <> sknSkin) then
        C2 := clBtnHighlight;
      GR := GetGripSizerRect;
      CellR := GR;
      case FPopupForm.BorderStyle of
        pbsSizeableBottom:
          begin
            CellR.Top := CellR.Bottom - CubxPPIScale(14, DPI);
            CubxDrawXPGrip(ACanvas, CellR, C1, C2, DPI);
          end;
        pbsSizeableRightBottom:
          begin
            CellR := Bounds(GR.Right - CubxPPIScale(16, DPI),
              GR.Bottom - CubxPPIScale(20, DPI),
              CubxPPIScale(16, DPI), CubxPPIScale(20, DPI));
            CubxDrawXPGrip(ACanvas, CellR, C1, C2, DPI);
          end;
      end;
    end;
  finally
    ACanvas.Handle := 0;
    ACanvas.Free;
  end;
end;

{ NOTE: the legacy design handled the set-cursor message directly; the LCL
  widgetset consumes that message itself and reads the control's
  Cursor property, so the port drives the property from the
  mouse-move tracker instead (the cursor updates one event late). }
procedure TCubxPopupSizeGrip.UpdateGripCursor(const APoint: TPoint);
var
  C: TCursor;
begin
  C := crDefault;
  if not (csDesigning in ComponentState) and Assigned(FPopupForm) then
    case FPopupForm.BorderStyle of
      pbsSizeableBottom:
        { The whole grip is the resize area. }
        C := crSizeNS;
      pbsSizeableRightBottom:
        if Windows.PtInRect(GetGripSizerRect, APoint) then
          C := crSizeNWSE;
    end;
  if Cursor <> C then
    Cursor := C;
end;

procedure TCubxPopupSizeGrip.WMMouseMove(var Message: TLMMouseMove);
begin
  inherited WMMouseMove(Message);
  UpdateGripCursor(Point(Message.XPos, Message.YPos));
end;

//WMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWM
{ TCubxCustomWrapperPopupForm }

constructor TCubxCustomWrapperPopupForm.Create(
  AFormPopupMenu: TCubxFormPopupMenu);
begin
  { Form doesn't have DFM info }
  inherited CreateNew(nil);

  { NOTE: the win32 widgetset recomputes the border-related window
    flags from the LCL form properties after the create-params run;
    the borderless form keeps the client geometry honest and lets
    the recompute re-add the popup bit. The typecasts reach the LCL
    properties past the popup-style shadow of this class. }
  TCustomForm(Self).BorderStyle := bsNone;
  TCustomForm(Self).BorderIcons := [];

  Visible := False;
  SetBounds(0, 0, 0, 0);
  FFormPopupMenu := AFormPopupMenu;
  FAnimation := GetSysAnimation;
  FShowShadows := True;
  FSizeGrip := TCubxPopupSizeGrip.Create(Self);
  FSizeGrip.Parent := Self;
end;

procedure TCubxCustomWrapperPopupForm.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if not (csDesigning in ComponentState) then
    with Params do begin
      Style := WS_POPUP or WS_CLIPCHILDREN;

      { Add the thickframe on all the border styles }
      Style := Style or WS_THICKFRAME;

      ExStyle := WS_EX_TOPMOST or WS_EX_TOOLWINDOW;
      WindowClass.Style := WindowClass.Style or CS_SAVEBITS;
      if CubxIsWindowsXP then
        WindowClass.Style := WindowClass.Style or CS_DROPSHADOW;
    end;
end;

procedure TCubxCustomWrapperPopupForm.CreateWnd;
begin
  inherited CreateWnd;
  { NOTE: the widgetset's form-creation path recomputes the
    border-related window flags from the LCL form properties, which
    drops the style bits the create-params mirror sets. The fixup
    restores the legacy design style minus the thickframe: the LCL
    client model is property-driven (borderless here), so a real
    resize frame would inset the client area behind LCL's bounds
    and clip the grip and the hosted content. The tool-window
    extended bit comes back as well. }
  Windows.SetWindowLong(WindowHandle, GWL_STYLE,
    LONG(WS_POPUP or WS_CLIPCHILDREN));
  Windows.SetWindowLong(WindowHandle, GWL_EXSTYLE,
    WS_EX_TOPMOST or WS_EX_TOOLWINDOW);
end;

destructor TCubxCustomWrapperPopupForm.Destroy;
begin
  FreeAndNil(FSizeGrip);
  inherited Destroy;
end;

procedure TCubxCustomWrapperPopupForm.DoRollDown;
begin
  if Assigned(FOnRollDown) then
    FOnRollDown(Self);
end;

procedure TCubxCustomWrapperPopupForm.DoRollUp(Selected: Boolean);
begin
  if Assigned(FOnRollUp) then
    FOnRollUp(Self, Selected);
end;

function TCubxCustomWrapperPopupForm.GetSysAnimation: TCubxPopupAnimationType;
var
  Animate: BOOL;
begin
  Result := patNone;
  if Windows.SystemParametersInfo(SPI_GETMENUANIMATION, 0, @Animate, 0) and
     Animate then
    if Windows.SystemParametersInfo(SPI_GETMENUFADE, 0, @Animate, 0) and
       Animate then
      Result := patFade
    else
      Result := patSlide;
end;

procedure TCubxCustomWrapperPopupForm.RollDown(X, Y, AWidth,
  AHeight: Integer; FocusPopup: Boolean = True);
begin
  if not Visible then begin
    CubxActiveFormPopupMenu := FFormPopupMenu; { Set the global used by
      RollUp }
    { If FPopupControl is nil, use the active form to set focus on
      RollUp }
    if not Assigned(FPopupControl) then
      FPopupControl := Screen.ActiveForm;
    { Increase the size of the form if the size grip is visible }
    if FBorderStyle in [pbsSizeableBottom, pbsSizeableRightBottom] then
    begin
      FSizeGrip.Visible := True;
      AHeight := AHeight + FSizeGrip.Height;
    end
    else
      FSizeGrip.Visible := False;

    InstallHooks;
    { The handle is needed to set the bounds }
    HandleNeeded;
    SetBounds(X, Y, AWidth, AHeight);
    { NOTE: the legacy design toggled the DWM non-client rendering policy
      here; the DWM surface drops (see the unit header). }
    { Make sure it will be showed on top of all the forms/dialogs }
    Windows.SetWindowPos(WindowHandle, HWND_TOPMOST, 0, 0, 0, 0,
      SWP_NOSIZE or SWP_NOMOVE or SWP_NOACTIVATE);
    Visible := True;
    if FocusPopup then
      SetFocus;
    DoRollDown;
  end;
end;

procedure TCubxCustomWrapperPopupForm.RollDown(APopupControl: TControl;
  AWidth, AHeight: Integer; IsVertical: Boolean = False;
  FocusPopup: Boolean = True);
var
  P, Size: TPoint;
begin
  if Assigned(APopupControl) and Assigned(APopupControl.Parent) then
  begin
    FPopupControl := APopupControl;
    { Increase the size of the form if the size grip is visible }
    Size.X := AWidth;
    Size.Y := AHeight;
    if FBorderStyle in [pbsSizeableBottom, pbsSizeableRightBottom] then
      Size.Y := Size.Y + FSizeGrip.Height;

    P := CubxCalcPopupPosition(0, 0, Size.X, Size.Y, APopupControl,
      IsVertical);
    RollDown(P.X, P.Y, AWidth, AHeight, FocusPopup);
  end;
end;

procedure TCubxCustomWrapperPopupForm.RollUp(Selected: Boolean;
  FocusParentControl: Boolean = True);
var
  W: TWinControl;
  Msg: TLMessage;
begin
  { Instead of checking Self.Visible, check if the actual wrapped form
    is visible. }
  UninstallHooks;
  if Assigned(FFormPopupMenu.PopupForm) then begin
    if FFormPopupMenu.PopupForm.Visible then begin
      if Assigned(FPopupControl) and (FPopupControl is TWinControl) then
      begin
        W := FPopupControl as TWinControl;
        if FocusParentControl and W.CanFocus then
          W.SetFocus;
        { Send a message to the popup control and its children controls
          to inform that the popup was closed. NOTE: the LCL broadcast
          reaches the direct children only (not the receiving
          control), so the port keeps the legacy design's post + broadcast
          pair - together they cover the control and its children. }
        Msg.Msg := CM_CUBXPOPUPCLOSE;
        Msg.WParam := WPARAM(Self);
        if Selected then
          Msg.LParam := 1
        else
          Msg.LParam := 0;
        Msg.Result := 0;
        Windows.PostMessage(W.Handle, Msg.Msg, Msg.WParam, Msg.LParam);
        W.Broadcast(Msg);
      end;

      Visible := False;

      { Broadcast the close message to all the notifies }
      if Assigned(CubxActiveFormPopupMenu) then
        CubxActiveFormPopupMenu.BroadcastCloseMessage(Selected);
      CubxActiveFormPopupMenu := nil; { Reset the global }
      FPopupControl := nil;
      DoRollUp(Selected);
    end;
  end;
end;

procedure TCubxCustomWrapperPopupForm.SetPopupBorderStyle(
  const Value: TCubxPopupBorderStyleType);
begin
  if FBorderStyle <> Value then
    FBorderStyle := Value;
end;

procedure TCubxCustomWrapperPopupForm.InstallHooks;
begin
  if not FHooksInstalled then begin
    FHooksInstalled := True;

    { NOTE: the legacy design also swapped the application-level message
      hook here to intercept the mouse-button clicks outside the
      popup; the LCL has no such surface (see the unit header), so the
      click-away interception degrades to the deactivation and
      child-key routes. }
    if Assigned(FPopupControl) then begin
      { Keep the previous window-procedure chain in place. NOTE: the
        legacy design's two reaction cases (focus change, child key) drop -
        the LCL never dispatches them (see the unit header). }
      FOldPopupControlWndProc := FPopupControl.WindowProc;
      FPopupControl.WindowProc := @PopupControlWindowProc;
    end;
  end;
end;

procedure TCubxCustomWrapperPopupForm.UninstallHooks;
begin
  if FHooksInstalled then begin
    FHooksInstalled := False;

    if Assigned(FPopupControl) then begin
      FPopupControl.WindowProc := FOldPopupControlWndProc;
      FOldPopupControlWndProc := nil;
    end;
  end;
end;

procedure TCubxCustomWrapperPopupForm.PopupControlWindowProc(
  var Message: TLMessage);
begin
  { Keep the previous window-procedure chain. }
  if Assigned(FOldPopupControlWndProc) then
    FOldPopupControlWndProc(Message);

  { NOTE: the legacy design posted the roll-up on the focus-change
    message and rolled up on the ESC child-key message; the LCL never
    dispatches either one to the control window procedure, so both
    cases drop - the deactivation route and the WantChildKey override
    cover the same ground. The legacy design also kept a commented-out
    cancel-mode case; it drops with the rest. }
  if Visible then
    begin
    end;
end;

procedure TCubxCustomWrapperPopupForm.WMCancelMode(
  var Message: TLMessage);
begin
  inherited WMCancelMode(Message);
  { NOTE: the LCL sends the cancel-mode message only to the capture
    window; the wrapper rarely captures, so the roll-up here is
    mostly inert. }
  RollUp(False);
end;

function TCubxCustomWrapperPopupForm.WantChildKey(Child: TControl;
  var Message: TLMessage): Boolean;
var
  KeyMsg: TLMKey;
begin
  Result := inherited WantChildKey(Child, Message);
  { NOTE: the LCL asks the direct parent form for child keys only -
    the coverage is narrower than the legacy design's message route. }
  { The legacy design read the key without filtering the message type;
    the key-up double fire is self-guarded by the visibility check
    inside RollUp. }
  Move(Message, KeyMsg, SizeOf(TLMKey));
  if KeyMsg.CharCode = VK_ESCAPE then
    RollUp(False);
end;

procedure TCubxCustomWrapperPopupForm.WMActivate(
  var Message: TLMActivate);
begin
  { Keep the base bookkeeping (the active-form tracking). }
  inherited WMActivate(Message);
  if Message.Active = WA_INACTIVE then begin
    { The legacy design left this branch empty ("not needed"). }
  end
  else begin
    { When the popup is activated, redraw the caption bar of the main
      form and invalidate the client and non-client areas }
    Windows.SendMessage(Message.ActiveWindow, WM_NCACTIVATE, 1, 0);
    { Post the invalidate message on Vista to repaint the form
      borders }
    if CubxIsWinVistaOrUp then
      Windows.PostMessage(WindowHandle, WM_CUBXPOPUPINVALIDATE, 0, 0);
  end;
end;

procedure TCubxCustomWrapperPopupForm.CMDeactivate(
  var Message: TLMessage);
begin
  { The LCL sends the deactivation to the form itself, so the wrapper
    shadows the base handler instead of riding an application-level
    message hook (the legacy design's route). Inherited first: the base
    handler does the active-form bookkeeping. }
  inherited CMDeactivate(Message);
  { Post mirrors the legacy design's "bookkeeping before the popup
    closes" ordering - the posted message is processed after the
    deactivation bookkeeping. }
  Windows.PostMessage(Handle, WM_CUBXPOPUPROLLUP, 0, 0);
end;

procedure TCubxCustomWrapperPopupForm.WMEraseBkgnd(
  var Message: TLMEraseBkgnd);
begin
  { There's no need to call the non-client paint proc here, because
    the client area is filled with the child form }
  Message.Result := 1;
end;

procedure TCubxCustomWrapperPopupForm.WMNCCalcSize(
  var Message: TLMessage);
begin
  { NOTE: the runtime verification showed the LCL widgetset never
    routes this message to the form message map - the handler is an
    inert mirror of the legacy design. }
  Message.Result := 0;
  Types.InflateRect(PNCCalcSizeParams(Message.LParam)^.rgrc[0],
    -CUBX_DEFAULT_BORDER_SIZE, -CUBX_DEFAULT_BORDER_SIZE);
end;

procedure TCubxCustomWrapperPopupForm.WMNCHitTest(
  var Message: TLMessage);
var
  P: TPoint;
  GR: TRect;
  HitOnBorder: Boolean;
begin
  { NOTE: the LCL base implementation ships nothing for this message
    (the dock unit carries the same note), so the port does not chain;
    the default answer comes from the window procedure itself. }
  Message.Result := Windows.DefWindowProc(Handle, WM_NCHITTEST, 0,
    Message.LParam);

  { The raw message carries the screen point packed in the parameter }
  P.X := SmallInt(Message.LParam and $FFFF);
  P.Y := SmallInt((Message.LParam shr 16) and $FFFF);

  HitOnBorder := Integer(Message.Result) in [HTLEFT, HTTOP, HTTOPLEFT,
    HTTOPRIGHT, HTRIGHT, HTBOTTOM, HTBOTTOMLEFT, HTBOTTOMRIGHT];

  if HitOnBorder then
    case FBorderStyle of
      pbsFrame:
        Message.Result := HTNOWHERE;
      pbsSizeableBottom:
        begin
          { Make the NC area resizeable }
          Message.Result := HTNOWHERE;
          P := FSizeGrip.ScreenToClient(P);
          GR := FSizeGrip.GetGripRect;
          if P.Y >= GR.Top then
            Message.Result := HTBOTTOM;
        end;
      pbsSizeableRightBottom:
        begin
          { Make the NC area resizeable }
          Message.Result := HTNOWHERE;
          P := FSizeGrip.ScreenToClient(P);
          GR := FSizeGrip.GetGripRect;
          if P.Y >= GR.Top then
            if P.X >= GR.Left then
              Message.Result := HTBOTTOMRIGHT;
        end;
    end;
end;

procedure TCubxCustomWrapperPopupForm.WMNCPaint(
  var Message: TLMessage);
var
  DC: HDC;
  R: TRect;
begin
  { NOTE: the runtime verification showed the LCL widgetset never
    routes this message to the form message map - the handler is an
    inert mirror of the legacy design. }
  DC := Windows.GetWindowDC(Handle);
  try
    FPaintingClientArea := False;
    CubxSelectNCUpdateRgn(Handle, DC, HRGN(Message.WParam));

    { Make sure we clip the client area }
    Windows.GetWindowRect(Handle, R);
    Types.OffsetRect(R, -R.Left, -R.Top);
    Types.InflateRect(R, -CUBX_DEFAULT_BORDER_SIZE,
      -CUBX_DEFAULT_BORDER_SIZE);
    Windows.ExcludeClipRect(DC, R.Left, R.Top, R.Right, R.Bottom);

    CubxPopupWindowNCPaintProc(Handle, DC, Self);
  finally
    Windows.ReleaseDC(Handle, DC);
  end;
end;

procedure TCubxCustomWrapperPopupForm.WMPrint(
  var Message: TLMessage);
begin
  { NOTE: defers - the legacy design painted through the common-unit print
    helper, which has no FPC counterpart; the LCL never routes the
    print message to the form message map either (see the unit
    header). }
  Message.Result := 0;
end;

procedure TCubxCustomWrapperPopupForm.WMPopupInvalidate(
  var Message: TLMessage);
begin
  if HandleAllocated then
    Windows.RedrawWindow(WindowHandle, nil, 0,
      RDW_FRAME or RDW_INVALIDATE or RDW_ERASE or RDW_ALLCHILDREN);
end;

procedure TCubxCustomWrapperPopupForm.WMPopupRollUp(
  var Message: TLMessage);
var
  Selected, FocusParentControl: Boolean;
begin
  { The posted message carries the selected flag and the focus flag in
    the two parameters. }
  Selected := Message.WParam <> 0;
  FocusParentControl := Message.LParam <> 0;
  RollUp(Selected, FocusParentControl);
end;

//WMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWM
{ TCubxWrapperPopupForm }

destructor TCubxWrapperPopupForm.Destroy;
begin
  { NOTE: the legacy design raised a destruction marker call and
    pre-destroyed the window handle here - the handle destruction fed
    an accessibility notification (out of scope) and the LCL has no
    method of that spelling; the LCL destructor chain destroys the
    handle itself, so both statements drop. }
  inherited;
end;

procedure TCubxWrapperPopupForm.CMShowingChanged(
  var Message: TLMessage);
const
  ShowFlags: array[Boolean] of UINT = (
    SWP_NOSIZE or SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE or
      SWP_HIDEWINDOW,
    SWP_NOSIZE or SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE or
      SWP_SHOWWINDOW);
var
  Blend: Boolean;
begin
  { Must override the form's showing-changed handler so that the form
    doesn't get activated when Visible is set to True. NOTE: the base
    implementation fires the show/hide notification handlers - the
    legacy design replaced that path with the raw window-position call
    below, so the base is bypassed by design. }

  { Handle animation }
  if Showing and not Windows.IsWindowVisible(WindowHandle) and
     (Animation <> patNone) then
  begin
    Blend := Animation = patFade;
    { NOTE: the legacy design also checked the animation direction set;
      the direction field drops (see the unit header). }
    if Assigned(CubxAnimateWindowProc) and Blend then begin
      CubxAnimateWindowProc(WindowHandle, 150, AW_BLEND);
      Windows.RedrawWindow(WindowHandle, nil, 0,
        RDW_ERASE or RDW_INVALIDATE or RDW_ALLCHILDREN);
      Exit;
    end;
  end;

  { No animation... }
  Windows.SetWindowPos(WindowHandle, 0, 0, 0, 0, 0, ShowFlags[Showing]);
  Windows.RedrawWindow(WindowHandle, nil, 0,
    RDW_ERASE or RDW_INVALIDATE or RDW_ALLCHILDREN);
end;

procedure TCubxWrapperPopupForm.PaintBackground(ACanvas: TCanvas;
  ARect: TRect);
begin
  { NOTE: the legacy design passed the open item-viewer rect, the gutter
    flag and the image size; the painter drops them (see above). }
  CubxDrawXPMenuPopupWindow(Self, ACanvas, ARect,
    CubxGetControlDPI(Self));
end;

//WMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWM
{ TCubxFormPopupMenu }

constructor TCubxFormPopupMenu.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FNotifies := TList.Create;
  FWrapperForm := TCubxWrapperPopupForm.Create(Self);
  FWrapperForm.DefaultMonitor := dmDesktop;
  FWrapperForm.OnRollUp := @InternalClosePopup;
end;

destructor TCubxFormPopupMenu.Destroy;
var
  FC: TCustomFormClass;
begin
  if Assigned(FPopupForm) then
    FPopupForm.Parent := nil;
  { Free the popup form if the class event returns a valid form class }
  FC := nil;
  DoGetPopupFormClass(FC);
  if Assigned(FC) then
    FreeAndNil(FPopupForm);

  FreeAndNil(FNotifies);
  FreeAndNil(FWrapperForm);
  inherited Destroy;
end;

procedure TCubxFormPopupMenu.DoGetPopupFormClass(
  var AFormClass: TCustomFormClass);
begin
  if Assigned(FOnGetPopupFormClass) then
    FOnGetPopupFormClass(Self, AFormClass);
end;

procedure TCubxFormPopupMenu.AddCloseNotification(AObject: TObject);
begin
  if Assigned(AObject) then
    if FNotifies.IndexOf(AObject) < 0 then
      FNotifies.Add(AObject);
end;

procedure TCubxFormPopupMenu.RemoveCloseNotification(AObject: TObject);
begin
  FNotifies.Remove(AObject);
end;

procedure TCubxFormPopupMenu.BroadcastCloseMessage(Selected: Boolean);
var
  Msg: TLMessage;
  I: Integer;
begin
  if FNotifies.Count > 0 then begin
    Msg.Msg := CM_CUBXPOPUPCLOSE;
    Msg.WParam := WPARAM(FWrapperForm);
    if Selected then
      Msg.LParam := 1
    else
      Msg.LParam := 0;
    Msg.Result := 0;
    for I := 0 to FNotifies.Count - 1 do
      TObject(FNotifies[I]).Dispatch(Msg);
  end;
end;

procedure TCubxFormPopupMenu.ClosePopup(Selected: Boolean);
begin
  { Instead of calling RollUp directly, post a message so the
    bookkeeping runs before the popup closes. NOTE: the legacy design
    posted so the application-level hook processed first; the LCL has
    no such hook, the post keeps the ordering. }
  Windows.PostMessage(FWrapperForm.Handle, WM_CUBXPOPUPROLLUP,
    WPARAM(Selected), 1);
end;

procedure TCubxFormPopupMenu.InternalClosePopup(Sender: TObject;
  Selected: Boolean);
var
  FC: TCustomFormClass;
begin
  if Assigned(FOnBeforeClosePopup) then
    FOnBeforeClosePopup(Self, Selected);

  if Assigned(FPopupForm) then begin
    if FAutoSize then begin
      FPopupFormPrevSize.cx := FPopupForm.ClientRect.Right;
      FPopupFormPrevSize.cy := FPopupForm.ClientRect.Bottom;
    end;
    FPopupForm.Visible := False;
    FPopupForm.Parent := nil;
    FPopupForm.Align := alNone;
    if FPopupFormState.PopupForm = FPopupForm then begin
      FPopupForm.BorderStyle := FPopupFormState.BorderStyle;
      FPopupForm.BoundsRect := FPopupFormState.BoundsRect;
    end;
  end;

  if Assigned(FOnClosePopup) then
    FOnClosePopup(Self, Selected);

  { Free the popup form if the class event returns a valid form class }
  FC := nil;
  DoGetPopupFormClass(FC);
  if Assigned(FC) then
    FreeAndNil(FPopupForm);
end;

function TCubxFormPopupMenu.InternalPopup(X, Y: Integer;
  ForceFocus: Boolean; PopupControl: TControl = nil): Boolean;
var
  ClientR: TRect;
  FC: TCustomFormClass;
begin
  Result := False;
  SetPopupPoint(Point(X, Y));

  { Create the popup form if the class event returns a valid form
    class; otherwise try to use the assigned PopupForm property. }
  FC := nil;
  DoGetPopupFormClass(FC);
  if Assigned(FC) then
    FPopupForm := FC.Create(nil);

  { Use the wrapper form to show the popup form }
  if Assigned(FPopupForm) then begin
    { NOTE: the legacy design rescaled the popup form for the anchor
      control's PPI here; the LCL forms carry no per-monitor scaling
      surface, and the alClient alignment drives the wrapper bounds. }
    FPopupFormState.PopupForm := FPopupForm;
    FPopupFormState.BorderStyle := FPopupForm.BorderStyle;
    FPopupFormState.BoundsRect := FPopupForm.BoundsRect;

    ClientR := FPopupForm.ClientRect;
    if FAutoSize and (FPopupFormPrevSize.cx > 0) and
       (FPopupFormPrevSize.cy > 0) then begin
      ClientR.Right := FPopupFormPrevSize.cx;
      ClientR.Bottom := FPopupFormPrevSize.cy;
    end;

    { NOTE: the legacy design copied the anchor control's style name to
      the wrapper form; the VCL Styles surface drops (see the unit
      header). }
    FPopupForm.Parent := FWrapperForm;
    FPopupForm.Align := alClient;
    FPopupForm.BorderStyle := bsNone;
    FPopupForm.Visible := True;

    if Assigned(FOnBeforePopup) then
      FOnBeforePopup(Self, ClientR.Right, ClientR.Bottom);

    if Assigned(PopupControl) then
      FWrapperForm.RollDown(PopupControl,
        ClientR.Right + CUBX_DEFAULT_BORDER_SIZE * 2,
        ClientR.Bottom + CUBX_DEFAULT_BORDER_SIZE * 2, False,
        ForceFocus)
    else
      FWrapperForm.RollDown(X, Y,
        ClientR.Right + CUBX_DEFAULT_BORDER_SIZE * 2,
        ClientR.Bottom + CUBX_DEFAULT_BORDER_SIZE * 2, ForceFocus);

    if Assigned(OnPopup) then
      OnPopup(Self);
    Result := True;
  end;
end;

procedure TCubxFormPopupMenu.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation = opRemove then
    if AComponent = PopupForm then begin
      { NOTE: design-time IDE-bug workaround mirrored from the
        legacy design - a form closed at design time fires the free
        notification, and the property is cleared to match. }
      SetPopupForm(nil);
    end;
end;

procedure TCubxFormPopupMenu.PopUp(X, Y: Integer);
begin
  InternalPopup(X, Y, FPopupFocus);
end;

procedure TCubxFormPopupMenu.PopupEx(X, Y: Integer; ForceFocus: Boolean);
begin
  InternalPopup(X, Y, ForceFocus);
end;

procedure TCubxFormPopupMenu.PopupEx(PopupControl: TControl;
  ForceFocus: Boolean);
begin
  InternalPopup(0, 0, ForceFocus, PopupControl);
end;

function TCubxFormPopupMenu.GetBorderStyle: TCubxPopupBorderStyleType;
begin
  Result := FWrapperForm.BorderStyle;
end;

function TCubxFormPopupMenu.GetShowShadows: Boolean;
begin
  Result := FWrapperForm.ShowShadows;
end;

procedure TCubxFormPopupMenu.SetBorderStyle(
  const Value: TCubxPopupBorderStyleType);
begin
  FWrapperForm.BorderStyle := Value;
end;

procedure TCubxFormPopupMenu.SetPopupForm(const Value: TCustomForm);
begin
  if FPopupForm <> Value then begin
    if FWrapperForm.Visible then
      ClosePopup(False);

    if Assigned(FPopupForm) then
      FPopupForm.RemoveFreeNotification(Self);

    FPopupForm := Value;
    if Assigned(FPopupForm) then
      FPopupForm.FreeNotification(Self);
  end;
end;

procedure TCubxFormPopupMenu.SetShowShadows(const Value: Boolean);
begin
  FWrapperForm.ShowShadows := Value;
end;

end.
