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

unit CubxToolWindow;

{$mode objfpc}{$H+}

{ Dockable tool windows: the basic concrete window class plus the
  skin-aware custom tool window and its published mirror. The draw
  chain and the grip painter carry the themed/skin dispatch (pass
  8.5c); the viewer-level item painting remains sknNone-only.

  Pass 2 adds the skin floating-window parent, the skin chevron item
  trio and the skin popup-menu class, plus the class-getter overrides
  that wire them into the skin toolbar / tool window. The legacy design
  floating parent's close-button hover machinery (FCloseButtonHover +
  the WM_NC* handlers) is NOT ported: the port base's NC painter
  consumes the pushed state only, and the dockable window already
  tracks hover for the docked close button. }

interface

uses
  Windows, Classes, Graphics, Controls, LMessages, Menus,
  CubxDpi, CubxCommon, CubxDock, CubxSkins, CubxItem, CubxToolbar,
  CubxSkinItems;

type
  { ---------------------------------------------------------------- }
  { Basic dockable tool window — the concrete first subclass of the }
  { dockable-window base; persists its client size.                 }
  { ---------------------------------------------------------------- }

  TCubxToolWindow = class(TCubxCustomDockableWindow)
  private
    FMinClientWidth, FMinClientHeight, FMaxClientWidth, FMaxClientHeight: Integer;
    FBarWidth, FBarHeight: Integer;
    function CalcSize(ADock: TCubxDock): TPoint;
    function GetClientAreaWidth: Integer;
    procedure SetClientAreaWidth(Value: Integer);
    function GetClientAreaHeight: Integer;
    procedure SetClientAreaHeight(Value: Integer);
    procedure SetClientAreaSize(AWidth, AHeight: Integer);
  protected
    function DoArrange(CanMoveControls: Boolean; PreviousDockType: TCubxDockType;
      NewFloating: Boolean; NewDock: TCubxDock): TPoint; override;
    procedure GetBaseSize(var ASize: TPoint); override;
    procedure GetMinMaxSize(var AMinClientWidth, AMinClientHeight,
      AMaxClientWidth, AMaxClientHeight: Integer); override;
    procedure Paint; override;
    procedure SizeChanging(const AWidth, AHeight: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;

    procedure ReadPositionData(const Data: TCubxReadPositionData); override;
    procedure WritePositionData(const Data: TCubxWritePositionData); override;
  published
    property ActivateParent;
    property Align;
    property Anchors;
    property BorderStyle;
    property Caption;
    property Color;
    property CloseButton;
    property CloseButtonWhenDocked;
    property ClientAreaHeight: Integer read GetClientAreaHeight
      write SetClientAreaHeight;
    property ClientAreaWidth: Integer read GetClientAreaWidth
      write SetClientAreaWidth;
    property CurrentDock;
    property DefaultDock;
    property DockableTo;
    property DockMode;
    property DockPos;
    property DockRow;
    property DragHandleStyle;
    property FloatingMode;
    property Font;
    property FullSize;
    property HideWhenInactive;
    property LastDock;
    property MaxClientHeight: Integer read FMaxClientHeight write FMaxClientHeight
      default 0;
    property MaxClientWidth: Integer read FMaxClientWidth write FMaxClientWidth
      default 0;
    property MinClientHeight: Integer read FMinClientHeight write FMinClientHeight
      default 32;
    property MinClientWidth: Integer read FMinClientWidth write FMinClientWidth
      default 32;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property Resizable;
    property ShowCaption;
    property ShowHint;
    property Stretch;
    property SmoothDrag;
    property TabOrder;
    property UseLastDock;
    property Visible;

    property OnClose;
    property OnCloseQuery;
    property OnContextPopup;
    property OnDragDrop;
    property OnDragOver;
    property OnDockChanged;
    property OnDockChanging;
    property OnDockChangingHidden;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnMove;
    property OnRecreated;
    property OnRecreating;
    property OnResize;
    property OnVisibleChanged;
  end;

  { ---------------------------------------------------------------- }
  { Skin-aware custom tool window.                                  }
  { ---------------------------------------------------------------- }

  TCubxSkinCustomToolWindow = class(TCubxCustomDockableWindow)
  private
    FMinClientWidth, FMinClientHeight, FMaxClientWidth, FMaxClientHeight: Integer;
    FOnDrawBackground: TCubxDrawEvent;
    function GetClientAreaWidth: Integer;
    procedure SetClientAreaWidth(Value: Integer);
    function GetClientAreaHeight: Integer;
    procedure SetClientAreaHeight(Value: Integer);
    { NOTE: the LCL win32 widgetset rewrites WM_ERASEBKGND and
      WM_WINDOWPOSCHANGED into their LM_ equivalents before dispatching
      (win32callback.inc), so these handlers are keyed on the LM_
      constants — raw WM_ keys never fire through the normal window-proc
      path. (The NC handlers in CubxDock use raw WM_ keys deliberately:
      they are fed by TControl.Perform from the NC interception layer.) }
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
    procedure WMWindowPosChanged(var Message: TLMWindowPosChanged);
      message LM_WINDOWPOSCHANGED;
  protected
    FBarSize: TSize;
    { NOTE: promoted from private — the dockable panel (CubxDockPanels, a
      foreign unit) redeclares CM_TEXTCHANGED and needs cross-unit
      inherited (rule 40). }
    procedure CMTextChanged(var Message: TLMessage); message CM_TEXTCHANGED;
    function GetFloatingWindowParentClass: TCubxFloatingWindowParentClass; override;

    // Sizing
    procedure ChangeScale(M, D: Integer); override;
    function CalcSize(ADock: TCubxDock): TPoint; virtual;
    function DoArrange(CanMoveControls: Boolean; PreviousDockType: TCubxDockType;
      NewFloating: Boolean; NewDock: TCubxDock): TPoint; override;
    procedure GetBaseSize(var ASize: TPoint); override;
    procedure GetMinMaxSize(var AMinClientWidth, AMinClientHeight,
      AMaxClientWidth, AMaxClientHeight: Integer); override;
    procedure SetClientAreaSize(AWidth, AHeight: Integer); virtual;
    procedure SizeChanging(const AWidth, AHeight: Integer); override;

    // Painting
    procedure Paint; override;
    procedure DrawNCArea(const DrawToDC: Boolean; const ADC: HDC;
      const Clip: HRGN); override;
    procedure InternalDrawBackground(ACanvas: TCanvas; ARect: TRect;
      PaintOnNCArea: Boolean; PaintBorders: Boolean = True); virtual;
    procedure DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;

    property ClientAreaHeight: Integer read GetClientAreaHeight
      write SetClientAreaHeight;
    property ClientAreaWidth: Integer read GetClientAreaWidth
      write SetClientAreaWidth;
    property MaxClientHeight: Integer read FMaxClientHeight write FMaxClientHeight
      default 0;
    property MaxClientWidth: Integer read FMaxClientWidth write FMaxClientWidth
      default 0;
    property MinClientHeight: Integer read FMinClientHeight write FMinClientHeight
      default 32;
    property MinClientWidth: Integer read FMinClientWidth write FMinClientWidth
      default 32;
    property OnDrawBackground: TCubxDrawEvent read FOnDrawBackground
      write FOnDrawBackground;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { NOTE: no GetFloatingBorderSize override — the base implementation
      returns the SM_CX/CYDLGFRAME system metrics, which is exactly the
      legacy design's sknNone branch; the skin branches (sknSkin/
      sknDelphiStyle) arrive with the skin engine. }
    procedure InvalidateBackground(InvalidateChildren: Boolean = True); virtual;
    function IsVertical: Boolean;
    procedure ReadPositionData(const Data: TCubxReadPositionData); override;
    procedure WritePositionData(const Data: TCubxWritePositionData); override;
  published
    property Caption;
    property Color default clNone;
  end;

  { ---------------------------------------------------------------- }
  { Published mirror of the skin custom tool window (no code).      }
  { ---------------------------------------------------------------- }

  TCubxSkinToolWindow = class(TCubxSkinCustomToolWindow)
  published
    property ActivateParent;
    property Align;
    property Anchors;
    property BorderStyle;
    property Caption;
    property Color;
    property CloseButton;
    property CloseButtonWhenDocked;
    property CurrentDock;
    property DefaultDock;
    property DockableTo;
    property DockMode;
    property DockPos;
    property DockRow;
    property DragHandleStyle;
    property FloatingMode;
    property Font;
    property FullSize;
    property HideWhenInactive;
    property LastDock;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property Resizable;
    property ShowCaption;
    property ShowHint;
    property Stretch;
    property SmoothDrag;
    property TabOrder;
    property UseLastDock;
    property Visible;
    property OnClose;
    property OnCloseQuery;
    property OnContextPopup;
    property OnDblClick;
    property OnDragDrop;
    property OnDragOver;
    property OnDockChanged;
    property OnDockChanging;
    property OnDockChangingHidden;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnMove;
    property OnRecreated;
    property OnRecreating;
    property OnResize;
    property OnVisibleChanged;
    // Custom tool window properties
    property ClientAreaHeight;
    property ClientAreaWidth;
    property MaxClientHeight;
    property MaxClientWidth;
    property MinClientHeight;
    property MinClientWidth;
    property OnDrawBackground;
  end;

  { ---------------------------------------------------------------- }
  { Skin floating-window parent.                                      }
  { ---------------------------------------------------------------- }

  { The legacy design floating parent paints a fully skinned non-client area
    (caption, border and a close button with hover highlighting). This
    port keeps the base sknNone painter - no DrawNCArea override, the
    same pattern as the GetFloatingBorderSize NOTE on the skin tool
    window - and ports only the lifecycle and close-interception pieces.
    The legacy design's close-button hover state (FCloseButtonHover plus the
    WM_NC* handlers) is not ported: the base painter consumes the pushed
    state only, and the dockable window already tracks hover for the
    docked close button. }
  TCubxSkinFloatingWindowParent = class(TCubxFloatingWindowParent)
  private
    FCloseOnAltF4: Boolean;
    procedure UpdateDwmNCSize;
    procedure WMActivateApp(var Message: TWMActivateApp);
      message WM_ACTIVATEAPP;
    procedure WMClose(var Message: TLMessage); message LM_CLOSEQUERY;
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message WM_ERASEBkgND;
    procedure WMSkinChange(var Message: TLMessage);
      message WM_CUBXSKINCHANGE;
  public
    constructor CreateNew(AOwner: TComponent; Dummy: Integer = 0); override;
    destructor Destroy; override;
    { NOTE: public rather than the legacy design's protected - the skin
      toolbar and the tool window call it cross-unit when the caption
      changes (rule 21/34: the legacy design keeps it protected only because
      all its classes share one unit). }
    procedure RedrawCloseButton;
    property CloseOnAltF4: Boolean read FCloseOnAltF4 write FCloseOnAltF4;
  end;

  { ---------------------------------------------------------------- }
  { Skin chevron item trio.                                           }
  { ---------------------------------------------------------------- }

  { The skin chevron reuses the ported chevron item's behaviour and swaps
    in the skin viewer / popup-window classes. The viewer keeps the
    verified sknNone chevron paint; the skinned menu-item paint arrives
    with the skin engine. }
  TCubxSkinChevronItem = class(TCubxChevronItem)
  protected
    function GetPopupWindowClass: TCubxPopupWindowClass; override;
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
      override;
  end;

  TCubxSkinChevronItemViewer = class(TCubxChevronItemViewer)
  public
    function GetTextColor(AState: TCubxSkinStatesType): TColor; virtual;
  end;

  { NOTE: the legacy design adds a CM_COLORCHANGED handler that resets the
    skin view's colour state; the port's minimal skin popup window has no
    view members, so the handler is deferred with the view machinery. }
  TCubxSkinChevronPopupWindow = class(TCubxSkinPopupWindow)
  end;

  { ---------------------------------------------------------------- }
  { Skin popup menu.                                                  }
  { ---------------------------------------------------------------- }

  { Legacy design popup-menu interface: lets the control layer pop up any
    skin popup menu positioned against a control. The consumer side (the
    control-layer popup dispatch) lives in the controls unit. }
  ICubxPopupMenu = interface
    ['{3D7F2A48-9C51-4B6E-A0D3-71E5C82B9F64}']
    function InternalPopup(X, Y: Integer; ForceFocus: Boolean;
      PopupControl: TControl = nil): Boolean;
  end;

  { The legacy design popup menu adds a control-positioned PopupEx plus the
    popup lifecycle events, all ported here: the ToolBoxPopup flag is
    copied onto the skin root item before each popup, the OnInitPopup /
    OnClosePopup events are delegated to it, and the popup-closed
    message is broadcast to the popup control (the control-layer
    consumer arrives with a later phase). }
  TCubxSkinPopupMenu = class(TCubxPopupMenu, ICubxPopupMenu)
  private
    FClickedItem: TCubxItem;
    FReturnClickedItemOnly: Boolean;
    FToolBoxPopup: Boolean;
    function GetOnInitPopup: TCubxSkinPopupEvent;
    procedure SetOnInitPopup(const Value: TCubxSkinPopupEvent);
    function GetOnClosePopup: TNotifyEvent;
    procedure SetOnClosePopup(const Value: TNotifyEvent);
  protected
    function InternalPopup(X, Y: Integer; ForceFocus: Boolean;
      PopupControl: TControl = nil): Boolean; virtual;
    function GetRootItemClass: TCubxRootItemClass; override;
  public
    procedure Popup(X, Y: Integer); override;
    { Overload: adds the PopupControl parameter. A two-argument call is
      ambiguous against the inherited PopupEx(X, Y, ReturnClickedItemOnly)
      (all parameters defaulted) - always pass PopupControl explicitly. }
    function PopupEx(X, Y: Integer; PopupControl: TControl = nil;
      ReturnClickedItemOnly: Boolean = False): TCubxItem; overload; virtual;
  published
    property ToolBoxPopup: Boolean read FToolBoxPopup write FToolBoxPopup
      default False;
    property OnInitPopup: TCubxSkinPopupEvent read GetOnInitPopup
      write SetOnInitPopup;
    property OnClosePopup: TNotifyEvent read GetOnClosePopup
      write SetOnClosePopup;
  end;

implementation

const
  { Registry value names used by Read/WritePositionData. The copies in
    CubxDock's and CubxToolbar's implementation sections are invisible to
    this unit, so the tool window keeps its own. Do not localize! }
  rvClientWidth = 'ClientWidth';
  rvClientHeight = 'ClientHeight';
  rvDPI = 'DPI';
  rvDockPos = 'DockPos';
  rvFloatLeft = 'FloatLeft';
  rvFloatTop = 'FloatTop';

type
  { Access class: exposes the protected dock-background painter of the
    dock class declared in another unit (established pattern). }
  TCubxDockAccess = class(TCubxDock);

  { Access class: exposes the protected HideWhenInactive flag of the
    dockable window declared in another unit (established pattern). }
  TCubxCustomDockableWindowAccess = class(TCubxCustomDockableWindow);

{ TCubxToolWindow }

constructor TCubxToolWindow.Create(AOwner: TComponent);
begin
  inherited;
  FMinClientWidth := 32;
  FMinClientHeight := 32;
  { Initialize the client size to 32x32 }
  // Make sure Width/Height are included in ScalingFlags on
  // TControl.ChangeScale when csLoading
  Width := FMinClientWidth;
  Height := FMinClientHeight;
end;

procedure TCubxToolWindow.Paint;
var
  R: TRect;
begin
  { Draw dotted border in design mode }
  if csDesigning in ComponentState then
    with Canvas do begin
      R := ClientRect;
      Pen.Style := psDot;
      Pen.Color := clBtnShadow;
      Brush.Style := bsClear;
      Rectangle(R.Left, R.Top, R.Right, R.Bottom);
      Pen.Style := psSolid;
    end;
end;

procedure TCubxToolWindow.ReadPositionData(const Data: TCubxReadPositionData);
begin
  inherited;
  { Restore ClientAreaWidth/ClientAreaHeight }
  if Resizable then
    with Data do
      SetClientAreaSize(ReadIntProc(Name, rvClientWidth, FBarWidth, ExtraData),
        ReadIntProc(Name, rvClientHeight, FBarHeight, ExtraData));
end;

procedure TCubxToolWindow.WritePositionData(const Data: TCubxWritePositionData);
begin
  inherited;
  { Write values of FBarWidth/FBarHeight }
  with Data do begin
    WriteIntProc(Name, rvClientWidth, FBarWidth, ExtraData);
    WriteIntProc(Name, rvClientHeight, FBarHeight, ExtraData);
  end;
end;

procedure TCubxToolWindow.GetMinMaxSize(var AMinClientWidth, AMinClientHeight,
  AMaxClientWidth, AMaxClientHeight: Integer);
begin
  AMinClientWidth := CubxScaleDPIForWindow(FMinClientWidth, Handle);
  AMinClientHeight := CubxScaleDPIForWindow(FMinClientHeight, Handle);
  AMaxClientWidth := CubxScaleDPIForWindow(FMaxClientWidth, Handle);
  AMaxClientHeight := CubxScaleDPIForWindow(FMaxClientHeight, Handle);
end;

procedure TCubxToolWindow.SizeChanging(const AWidth, AHeight: Integer);
begin
  FBarWidth := AWidth;
  if Parent <> nil then Dec(FBarWidth, GetSafeNonClientWidth);
  FBarHeight := AHeight;
  if Parent <> nil then Dec(FBarHeight, GetSafeNonClientHeight);
end;

function TCubxToolWindow.CalcSize(ADock: TCubxDock): TPoint;
begin
  Result.X := FBarWidth;
  Result.Y := FBarHeight;
  if Assigned(ADock) and (FullSize or Stretch) then begin
    { If docked and stretching, return the minimum size so that the window
      can shrink below FBarWidth/FBarHeight }
    if not (ADock.Position in [dpLeft, dpRight]) then
      Result.X := FMinClientWidth
    else
      Result.Y := FMinClientHeight;
  end;
end;

procedure TCubxToolWindow.GetBaseSize(var ASize: TPoint);
begin
  ASize := CalcSize(CurrentDock);
end;

function TCubxToolWindow.DoArrange(CanMoveControls: Boolean;
  PreviousDockType: TCubxDockType; NewFloating: Boolean;
  NewDock: TCubxDock): TPoint;
begin
  Result := CalcSize(NewDock);
end;

function TCubxToolWindow.GetClientAreaWidth: Integer;
begin
  if Parent = nil then
    Result := Width
  else
    Result := ClientWidth;
end;

procedure TCubxToolWindow.SetClientAreaWidth(Value: Integer);
begin
  SetClientAreaSize(Value, ClientAreaHeight);
end;

function TCubxToolWindow.GetClientAreaHeight: Integer;
begin
  if Parent = nil then
    Result := Height
  else
    Result := ClientHeight;
end;

procedure TCubxToolWindow.SetClientAreaHeight(Value: Integer);
begin
  SetClientAreaSize(ClientAreaWidth, Value);
end;

procedure TCubxToolWindow.SetClientAreaSize(AWidth, AHeight: Integer);
var
  Client: TRect;
begin
  if Parent = nil then
    SetBounds(Left, Top, AWidth, AHeight)
  else begin
    Windows.GetClientRect(Handle, Client);
    SetBounds(Left, Top, Width - Client.Right + AWidth,
      Height - Client.Bottom + AHeight);
  end;
end;

{ TCubxSkinCustomToolWindow }

constructor TCubxSkinCustomToolWindow.Create(AOwner: TComponent);
begin
  inherited;
  FMinClientWidth := 32;
  FMinClientHeight := 32;
  // Make sure Width/Height are included in ScalingFlags on
  // TControl.ChangeScale when csLoading
  Width := FMinClientWidth;
  Height := FMinClientHeight;

  Color := clNone;
  CubxSkinManager.AddSkinNotification(Self);
end;

destructor TCubxSkinCustomToolWindow.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  inherited;
end;

procedure TCubxSkinCustomToolWindow.ChangeScale(M, D: Integer);
begin
  inherited;
  // Do not scale FBarSize; it's updated with scaled Width/Height values
  // in SizeChanging
  FMaxClientHeight := MulDiv(FMaxClientHeight, M, D);
  FMaxClientWidth := MulDiv(FMaxClientWidth, M, D);
  FMinClientHeight := MulDiv(FMinClientHeight, M, D);
  FMinClientWidth := MulDiv(FMinClientWidth, M, D);
end;

function TCubxSkinCustomToolWindow.CalcSize(ADock: TCubxDock): TPoint;
begin
  Result.X := FBarSize.cx;
  Result.Y := FBarSize.cy;
  if Assigned(ADock) and (FullSize or Stretch) then begin
    // If docked and stretching, return the minimum size so that the
    // window can shrink below FBarSize
    if IsVertical then
      Result.Y := FMinClientHeight
    else
      Result.X := FMinClientWidth;
  end;
end;

function TCubxSkinCustomToolWindow.DoArrange(CanMoveControls: Boolean;
  PreviousDockType: TCubxDockType; NewFloating: Boolean;
  NewDock: TCubxDock): TPoint;
begin
  Result := CalcSize(NewDock);
end;

procedure TCubxSkinCustomToolWindow.GetBaseSize(var ASize: TPoint);
begin
  ASize := CalcSize(CurrentDock);
end;

procedure TCubxSkinCustomToolWindow.GetMinMaxSize(var AMinClientWidth,
  AMinClientHeight, AMaxClientWidth, AMaxClientHeight: Integer);
begin
  // GetMinMaxSize is used only when the window is floating
  AMinClientWidth := FMinClientWidth;
  AMinClientHeight := FMinClientHeight;
  AMaxClientWidth := FMaxClientWidth;
  AMaxClientHeight := FMaxClientHeight;
end;

function TCubxSkinCustomToolWindow.IsVertical: Boolean;
begin
  { The legacy design asks the shared vertical-window helper. The port's
    toolbar unit keeps its copy (CubxIsVerticalToolbar) implementation-
    private, so the same logic is inlined here. }
  if Assigned(CurrentDock) then
    Result := CurrentDock.Position in [dpLeft, dpRight]
  else
    Result := False;
end;

procedure TCubxSkinCustomToolWindow.SizeChanging(const AWidth,
  AHeight: Integer);
begin
  FBarSize.cx := AWidth;
  FBarSize.cy := AHeight;
  if Assigned(Parent) then begin
    { NOTE (engine workaround): GetSafeNonClient* floors the measured NC
      extents at the unconditional docked border; without it the LCL's
      zero-clamped client rect would corrupt FBarSize during zero-width
      transitions (see TCubxCustomDockableWindow). }
    Dec(FBarSize.cx, GetSafeNonClientWidth);
    Dec(FBarSize.cy, GetSafeNonClientHeight);
  end;
end;

procedure TCubxSkinCustomToolWindow.SetClientAreaSize(AWidth, AHeight: Integer);
var
  R: TRect;
begin
  if Assigned(Parent) then begin
    Windows.GetClientRect(Handle, R);
    SetBounds(Left, Top, Width - R.Right + AWidth, Height - R.Bottom + AHeight);
  end
  else
    SetBounds(Left, Top, AWidth, AHeight);
end;

procedure TCubxSkinCustomToolWindow.Paint;
var
  R: TRect;
begin
  // Dotted border in design mode
  if csDesigning in ComponentState then begin
    R := ClientRect;
    Canvas.Pen.Style := psDot;
    Canvas.Pen.Color := clBtnShadow;
    Canvas.Brush.Style := bsClear;
    Canvas.Rectangle(R.Left, R.Top, R.Right, R.Bottom);
    Canvas.Pen.Style := psSolid;
  end;
end;

procedure TCubxSkinCustomToolWindow.InternalDrawBackground(ACanvas: TCanvas;
  ARect: TRect; PaintOnNCArea, PaintBorders: Boolean);
var
  R: TRect;
  PaintDefault, DrawSkinBody: Boolean;
begin
  { The legacy design is a one-liner that delegates to the shared window
    painter, which switches on the skin type; this port gives each class
    its own copy of that body (same body as the toolbar's). }
  DrawSkinBody := True;
  if Docked then begin
    // Draw the dock background
    R := CurrentDock.ClientRect;
    OffsetRect(R, -Left, -Top);
    if not PaintOnNCArea then begin
      // Called by WMEraseBkgnd: map R from the window canvas to the dock
      // canvas by offsetting the docked border size.
      OffsetRect(R, -CurrentDock.DockedBorderSize, -CurrentDock.DockedBorderSize);
    end;
    TCubxDockAccess(CurrentDock).DrawBackground(ACanvas.Handle, R);
    { NOTE: the legacy design derives the flag through an access helper on
      the dock's background object; the port reaches the equivalent
      check through the dock access class. }
    DrawSkinBody := not (CurrentDock.BackgroundOnToolbars and
      TCubxDockAccess(CurrentDock).UsingBackground);
  end
  else if Floating then begin
    // Floating windows paint their own background when no skin is active
    if CubxSkinManager.GetSkinType(Self) <> sknSkin then begin
      if Color = clNone then
        ACanvas.Brush.Color := clBtnFace
      else
        ACanvas.Brush.Color := Color;
      ACanvas.FillRect(ARect);
    end;
  end
  else begin
    // Draw the parent background if the window is neither docked nor
    // floating
    EraseBackground(ACanvas.Handle);
  end;

  // Default painting
  PaintDefault := True;
  DoDrawBackground(ACanvas, ARect, pstPrePaint, PaintDefault);

  if PaintDefault then begin
    R := ARect;
    if Color <> clNone then begin
      ACanvas.Brush.Color := Color;
      ACanvas.FillRect(R);
    end
    else
      { NOTE: the legacy design remaps the component to the toolbar band when
        the active skin's toolbar body is empty; that fallback only
        matters for callers passing a different component (the tab
        toolbar), so this copy passes the toolbar band directly. }
      CubxDrawXPToolbar(Self, ACanvas, R, Docked, Floating, IsVertical,
        DrawSkinBody, PaintBorders and (BorderStyle <> bsNone),
        skncToolbar);
  end;

  PaintDefault := True;
  DoDrawBackground(ACanvas, ARect, pstPostPaint, PaintDefault);
  { NOTE: the legacy design's shared painter also dispatches the post-paint
    pass to the tool-window class when the window is a tool window; this
    port gives each class its own InternalDrawBackground, so the
    tool-window's post-paint dispatch happens right above. }
end;

procedure TCubxSkinCustomToolWindow.InvalidateBackground(InvalidateChildren: Boolean);
begin
  // Force background repaint
  if not (csDestroying in ComponentState) and HandleAllocated then
    if InvalidateChildren then
      RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or RDW_ALLCHILDREN)
    else
      RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE);
end;

procedure TCubxSkinCustomToolWindow.DrawNCArea(const DrawToDC: Boolean;
  const ADC: HDC; const Clip: HRGN);
// Same as TCubxSkinToolbar.DrawNCArea (the legacy design carries the same
// note for its toolbar class's DrawNCArea).
var
  DC: HDC;
  R, ExcludeR: TRect;
  GripSize: Integer;
  ACanvas: TCanvas;
begin
  if (csDestroying in ComponentState) or not Docked or not HandleAllocated then Exit;

  if not DrawToDC then DC := GetWindowDC(Handle)
  else DC := ADC;
  try
    GetWindowRect(Handle, R);
    OffsetRect(R, -R.Left, -R.Top);
    GripSize := DragHandleSize;

    if not DrawToDC then begin
      CubxSelectNCUpdateRgn(Handle, DC, Clip);
      ExcludeR := R;
      InflateRect(ExcludeR, -DockedBorderSize, -DockedBorderSize);
      if IsVertical then
        Inc(ExcludeR.Top, GripSize)
      else
        Inc(ExcludeR.Left, GripSize);
      ExcludeClipRect(DC, ExcludeR.Left, ExcludeR.Top, ExcludeR.Right, ExcludeR.Bottom);
    end;

    ACanvas := TCanvas.Create;
    try
      ACanvas.Handle := DC;

      // Paint the background and borders
      InternalDrawBackground(ACanvas, R, True);

      // Paint the grip and close button
      CubxDrawXPToolbarGrip(Self, ACanvas, R);
    finally
      ACanvas.Handle := 0;
      ACanvas.Free;
    end;
  finally
    if not DrawToDC then ReleaseDC(Handle, DC);
  end;
end;

procedure TCubxSkinCustomToolWindow.DoDrawBackground(ACanvas: TCanvas;
  ARect: TRect; const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawBackground) then
    FOnDrawBackground(Self, ACanvas, ARect, PaintStage, PaintDefault);
end;

procedure TCubxSkinCustomToolWindow.ReadPositionData(
  const Data: TCubxReadPositionData);
var
  DPI, W, H: Integer;
  ScaleDPI: Integer;
  P: TPoint;
begin
  inherited;
  with Data do begin
    // The legacy design scales from the DPI stored with the position data to
    // the window's current DPI; the port uses CubxGetControlDPI.
    ScaleDPI := CubxGetControlDPI(Self);
    // Read the saved DPI and scale the position
    DPI := ReadIntProc(Name, rvDPI, 96, ExtraData);
    DockPos := MulDiv(ReadIntProc(Name, rvDockPos, DockPos, ExtraData),
      ScaleDPI, DPI);
    // Floating position
    P.X := MulDiv(ReadIntProc(Name, rvFloatLeft, 0, ExtraData), ScaleDPI,
      DPI);
    P.Y := MulDiv(ReadIntProc(Name, rvFloatTop, 0, ExtraData), ScaleDPI,
      DPI);
    FloatingPosition := P;
    // Load ClientAreaWidth/ClientAreaHeight
    if Resizable then begin
      W := MulDiv(ReadIntProc(Name, rvClientWidth, FBarSize.cx, ExtraData),
        ScaleDPI, DPI);
      H := MulDiv(ReadIntProc(Name, rvClientHeight, FBarSize.cy, ExtraData),
        ScaleDPI, DPI);
      SetClientAreaSize(W, H);
    end;
  end;
end;

procedure TCubxSkinCustomToolWindow.WritePositionData(
  const Data: TCubxWritePositionData);
begin
  inherited;
  with Data do begin
    // Save ClientAreaWidth/ClientAreaHeight
    WriteIntProc(Name, rvClientWidth, ClientAreaWidth, ExtraData);
    WriteIntProc(Name, rvClientHeight, ClientAreaHeight, ExtraData);
    // Save the current DPI
    WriteIntProc(Name, rvDPI, CubxGetControlDPI(Self), ExtraData);
  end;
end;

function TCubxSkinCustomToolWindow.GetClientAreaWidth: Integer;
begin
  if Assigned(Parent) then Result := ClientWidth
  else Result := Width;
end;

procedure TCubxSkinCustomToolWindow.SetClientAreaWidth(Value: Integer);
begin
  SetClientAreaSize(Value, ClientAreaHeight);
end;

function TCubxSkinCustomToolWindow.GetClientAreaHeight: Integer;
begin
  if Assigned(Parent) then Result := ClientHeight
  else Result := Height;
end;

procedure TCubxSkinCustomToolWindow.SetClientAreaHeight(Value: Integer);
begin
  SetClientAreaSize(ClientAreaWidth, Value);
end;

function TCubxSkinCustomToolWindow.GetFloatingWindowParentClass: TCubxFloatingWindowParentClass;
begin
  Result := TCubxSkinFloatingWindowParent;
end;

procedure TCubxSkinCustomToolWindow.CMTextChanged(var Message: TLMessage);
begin
  inherited;
  { The legacy design also redraws the floating window's close button here;
    the inherited base handler already syncs the parent's caption. }
  if Parent is TCubxSkinFloatingWindowParent then
    TCubxSkinFloatingWindowParent(Parent).RedrawCloseButton;
end;

procedure TCubxSkinCustomToolWindow.WMEraseBkgnd(var Message: TLMEraseBkgnd);
// Same as TCubxSkinToolbar.WMEraseBkgnd (legacy design note)
var
  ACanvas: TCanvas;
  R: TRect;
begin
  Message.Result := 1;
  if csDestroying in ComponentState then Exit;

  // The legacy design discards the erase while the window is double buffered
  // or when painting to a memory bitmap; this port does not double-buffer
  // the background (rule 35), so the background is always erased.
  ACanvas := TCanvas.Create;
  try
    ACanvas.Handle := Message.DC;
    R := ClientRect;
    if Docked then begin
      InflateRect(R, DockedBorderSize, DockedBorderSize);
      if IsVertical then
        Dec(R.Top, DragHandleSize)
      else
        Dec(R.Left, DragHandleSize);
    end;

    InternalDrawBackground(ACanvas, R, False);
  finally
    ACanvas.Handle := 0;
    ACanvas.Free;
  end;
end;

procedure TCubxSkinCustomToolWindow.WMSkinChange(var Message: TLMessage);
begin
  if HandleAllocated and not Floating then
    RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or
      RDW_ALLCHILDREN or RDW_FRAME);
end;

procedure TCubxSkinCustomToolWindow.WMWindowPosChanged(
  var Message: TLMWindowPosChanged);
begin
  { Run the inherited LCL handler first (bounds realization). NOTE: the
    legacy design also relies on the base engine tracking floating positions
    here; the port's base engine does not, so only the LCL realization
    runs. }
  inherited;
  InvalidateBackground;
  // WindowPos is a pointer to the WINDOWPOS structure (valid during the
  // handler call).
  if (Message.WindowPos^.flags and SWP_NOSIZE) = 0 then begin
    Realign;
    Update;
  end;
end;

{ TCubxSkinFloatingWindowParent }

constructor TCubxSkinFloatingWindowParent.CreateNew(AOwner: TComponent;
  Dummy: Integer);
begin
  inherited;
  { NOTE: the legacy design also sets ScreenSnap := True here; the port base
    (LCL TCustomForm) has no ScreenSnap property, so it is dropped. }
  CubxSkinManager.AddSkinNotification(Self);
end;

destructor TCubxSkinFloatingWindowParent.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  inherited;
end;

procedure TCubxSkinFloatingWindowParent.UpdateDwmNCSize;
begin
  { NOTE: the legacy design also toggles WS_THICKFRAME and activates the DWM
    non-client composition below Windows 10 (the Vista-era branches);
    those are dropped with the sknNone-only port. }
  if HandleAllocated then begin
    CubxRecalcNCArea(Self);
    if Assigned(DockableWindow) then
      DockableWindow.Arrange;
    RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or
      RDW_ALLCHILDREN or RDW_FRAME);
  end;
end;

procedure TCubxSkinFloatingWindowParent.RedrawCloseButton;
begin
  { No-op under sknNone: the legacy design guards on the active skin type,
    and the port's base painter draws the close button from the pushed
    state only. }
  if HandleAllocated and IsWindowVisible(Handle) then
    if CubxSkinManager.GetSkinType(Self) <> sknNone then
      DrawNCArea(False, 0, 0, [twrdBorder, twrdCaption, twrdCloseButton]);
end;

procedure TCubxSkinFloatingWindowParent.WMActivateApp(
  var Message: TWMActivateApp);
begin
  { NOTE: no inherited call - the port base declares no handler for
    WM_ACTIVATEAPP, and LCL routes application activation through its own
    plumbing. The floating window is not repainted correctly if
    HideWhenInactive is false and the application is deactivated or
    activated (legacy design). }
  if HandleAllocated then begin
    if not TCubxCustomDockableWindowAccess(DockableWindow).HideWhenInactive
      then
      RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or
        RDW_ALLCHILDREN);
  end;
end;

procedure TCubxSkinFloatingWindowParent.WMClose(var Message: TLMessage);
begin
  { CloseOnAltF4 routes the close query to the dockable window's own close
    path; otherwise the base handler runs. }
  if FCloseOnAltF4 then begin
    if Assigned(DockableWindow) then
      TCubxCustomDockableWindowAccess(DockableWindow).Close;
  end
  else
    inherited;
end;

procedure TCubxSkinFloatingWindowParent.WMEraseBkgnd(
  var Message: TLMEraseBkgnd);
begin
  { The legacy design suppresses the client erase (the skinned painting covers
    the whole window). NOTE: LCL may route a form's erase through its own
    path, in which case this handler is inert. }
  Message.Result := 1;
end;

procedure TCubxSkinFloatingWindowParent.WMSkinChange(
  var Message: TLMessage);
begin
  { NOTE: no inherited call - the port base declares no skin-change
    handler; the skin manager dispatches WM_CUBXSKINCHANGE directly (see
    CubxSkins.pas). }
  UpdateDwmNCSize;
end;

{ TCubxSkinChevronItem }

function TCubxSkinChevronItem.GetPopupWindowClass: TCubxPopupWindowClass;
begin
  Result := TCubxSkinChevronPopupWindow;
end;

function TCubxSkinChevronItem.GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
begin
  Result := TCubxSkinChevronItemViewer;
end;

{ TCubxSkinChevronItemViewer }

function TCubxSkinChevronItemViewer.GetTextColor(AState: TCubxSkinStatesType): TColor;
begin
  { NOTE (skin engine): the legacy design asks the toolbar for its item text
    colour first and falls back to the active skin's toolbar-item /
    menu-item text slot (the port's skin text-colour helper is
    implementation-local to the skin-item unit). The port runs sknNone
    only, so the plain-path colours are inlined here. }
  Result := clGrayText;
  if AState <> sknsDisabled then begin
    Result := clMenuText;
    if not IsToolbarStyle and
      (AState in [sknsHotTrack, sknsPushed, sknsChecked,
        sknsCheckedAndHotTrack]) then
      Result := clHighlightText;
  end;
end;

{ TCubxSkinPopupMenu }

function TCubxSkinPopupMenu.GetOnInitPopup: TCubxSkinPopupEvent;
begin
  Result := TCubxSkinRootItem(Items).OnInitPopup;
end;

function TCubxSkinPopupMenu.GetOnClosePopup: TNotifyEvent;
begin
  Result := TCubxSkinRootItem(Items).OnClosePopup;
end;

function TCubxSkinPopupMenu.GetRootItemClass: TCubxRootItemClass;
begin
  Result := TCubxSkinRootItem;
end;

function TCubxSkinPopupMenu.InternalPopup(X, Y: Integer; ForceFocus: Boolean;
  PopupControl: TControl): Boolean;
var
  P: TPoint;
  PopupControlRect: TRect;
  WinPopupControl: TWinControl;
  Msg: TLMessage;
begin
  Result := True;
  FClickedItem := nil;
  P := Point(X, Y);
  SetPopupPoint(P);
  WinPopupControl := nil;
  if Assigned(PopupControl) and Assigned(PopupControl.Parent) then begin
    PopupControlRect := PopupControl.BoundsRect;
    PopupControlRect.TopLeft :=
      PopupControl.Parent.ClientToScreen(PopupControlRect.TopLeft);
    PopupControlRect.BottomRight :=
      PopupControl.Parent.ClientToScreen(PopupControlRect.BottomRight);
    if PopupControl is TWinControl then
      WinPopupControl := PopupControl as TWinControl;
  end
  else
    PopupControlRect := Rect(X, Y, X, Y);

  { Position the popup at the control's bottom-left corner. }
  P.X := PopupControlRect.Left;
  P.Y := PopupControlRect.Bottom;
  TCubxSkinRootItem(Items).ToolBoxPopup := ToolBoxPopup;
  FClickedItem := Items.Popup(P.X, P.Y, TrackButton = tbRightButton,
    TCubxPopupAlignment(Alignment), FReturnClickedItemOnly);

  if Assigned(WinPopupControl) then begin
    { Inform the popup control (and its children) that the popup has
      closed; the consumer arrives with the control layer. }
    Msg.Msg := CM_CUBXPOPUPCLOSE;
    Msg.WParam := WPARAM(Self);
    Msg.LParam := 0;
    Msg.Result := 0;
    PostMessage(WinPopupControl.Handle, Msg.Msg, Msg.WParam, Msg.LParam);
    WinPopupControl.Broadcast(Msg);
  end;
end;

procedure TCubxSkinPopupMenu.Popup(X, Y: Integer);
begin
  { Explicit arguments: a two-argument call would be ambiguous between the
    inherited PopupEx and the overload below. }
  PopupEx(X, Y, nil, False);
end;

function TCubxSkinPopupMenu.PopupEx(X, Y: Integer; PopupControl: TControl;
  ReturnClickedItemOnly: Boolean): TCubxItem;
begin
  FReturnClickedItemOnly := ReturnClickedItemOnly;
  try
    InternalPopup(X, Y, False, PopupControl);
    Result := FClickedItem;
  finally
    FReturnClickedItemOnly := False;
  end;
end;

procedure TCubxSkinPopupMenu.SetOnClosePopup(const Value: TNotifyEvent);
begin
  TCubxSkinRootItem(Items).OnClosePopup := Value;
end;

procedure TCubxSkinPopupMenu.SetOnInitPopup(const Value: TCubxSkinPopupEvent);
begin
  TCubxSkinRootItem(Items).OnInitPopup := Value;
end;

end.