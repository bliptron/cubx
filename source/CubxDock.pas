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

unit CubxDock;

{$mode objfpc}{$H+}

interface

uses
  Windows, SysUtils, Classes, Graphics, Controls, Forms, IniFiles,
  LCLType, LMessages, CubxCommon;

const
  { Non-client hit-test codes used by the dockable windows. NOTE: promoted
    from the implementation — CubxDockPanels shares the border code (its
    split-resize codes are declared in that unit). }
  CUBX_HT_CUBXDOCK_BORDER = 2000;
  CUBX_HT_CUBXDOCK_CLOSE = 2001;
  CUBX_HT_CUBXDOCK_CAPTION = 2002;

type
  ECubxDockError = class(Exception);

  { Base form type accepted by the dock engine. The legacy design aliased this
    to TForm on modern Delphi; TCustomForm is used here because it also
    covers the floating-window parent class and the Screen.Forms list. }
  TCubxCustomForm = TCustomForm;

  { TCubxDock }

  TCubxDockBoundLinesValues = (blTop, blBottom, blLeft, blRight);
  TCubxDockBoundLines = set of TCubxDockBoundLinesValues;
  { Dock edge positions and dock states (TCubxDockPosition, TCubxDockType,
    TCubxShrinkMode and the position-persistence callback types) are shared
    with CubxCommon; they are not redeclared here. }
  TCubxDockableTo = set of TCubxDockPosition;

  TCubxCustomDockableWindow = class;
  TCubxBasicBackground = class;

  TCubxInsertRemoveEvent = procedure(Sender: TObject; Inserting: Boolean;
    Bar: TCubxCustomDockableWindow) of object;
  TCubxRequestDockEvent = procedure(Sender: TObject;
    Bar: TCubxCustomDockableWindow; var Accept: Boolean) of object;

  TCubxDock = class(TCustomControl)
  private
    { Property values }
    FPosition: TCubxDockPosition;
    FAllowDrag: Boolean;
    FBoundLines: TCubxDockBoundLines;
    FBackground: TCubxBasicBackground;
    FBkgOnToolbars: Boolean;
    FFixAlign: Boolean;
    FCommitNewPositions: Boolean;
    FLimitToOneRow: Boolean;
    FOnInsertRemoveBar: TCubxInsertRemoveEvent;
    FOnRequestDock: TCubxRequestDockEvent;

    { Internal }
    FDisableArrangeToolbars: Integer;  { Increment to disable ArrangeToolbars }
    FArrangeToolbarsNeeded: Boolean;
    FNonClientWidth, FNonClientHeight: Integer;
    DockList: TList;  { List of the toolbars docked, and those floating and
                        have LastDock pointing to the dock. Items are casted
                        in TCubxCustomDockableWindow's. }
    DockVisibleList: TList;  { Similar to DockList, but lists only docked and
                               visible toolbars }

    { Property access methods }
    procedure SetAllowDrag(Value: Boolean);
    procedure SetBackground(Value: TCubxBasicBackground);
    procedure SetBackgroundOnToolbars(Value: Boolean);
    procedure SetBoundLines(Value: TCubxDockBoundLines);
    procedure SetFixAlign(Value: Boolean);
    procedure SetPosition(Value: TCubxDockPosition);

    function GetToolbarCount: Integer;
    function GetToolbars(Index: Integer): TCubxCustomDockableWindow;

    { Internal }
    procedure BackgroundChanged(Sender: TObject);
    procedure ChangeDockList(const Insert: Boolean;
      const Bar: TCubxCustomDockableWindow);
    procedure ChangeWidthHeight(const NewWidth, NewHeight: Integer);
    function GetDesignModeRowOf(const XY: Integer): Integer;
    procedure RelayMsgToFloatingBars(var Message: TLMessage);
    function ToolbarVisibleOnDock(const AToolbar: TCubxCustomDockableWindow): Boolean;
    procedure ToolbarVisibilityChanged(const Bar: TCubxCustomDockableWindow;
      const ForceRemove: Boolean);

    { Messages. Parameter types match the LCL ancestors' handlers so that
      inherited calls compile (LCL uses typed TL* records, not TLMessage). }
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
    procedure WMMove(var Message: TLMMove); message LM_MOVE;
    procedure WMNCCalcSize(var Message: TLMessage); message WM_NCCALCSIZE;
    procedure WMNCPaint(var Message: TLMessage); message WM_NCPAINT;
    procedure WMPrint(var Message: TLMessage); message WM_PRINT;
    procedure WMPrintClient(var Message: TLMessage); message WM_PRINTCLIENT;
    procedure WMSysCommand(var Message: TLMessage); message WM_SYSCOMMAND;
  protected
    procedure AlignControls(AControl: TControl; var Rect: TRect); override;
    procedure CreateParams(var Params: TCreateParams); override;
    { NC-message interception: install/remove the WndProc subclass that
      catches the NC messages the LCL widgetset drops (see the implementation
      notes above CubxNCWndProc). }
    procedure CreateWnd; override;
    procedure DestroyHandle; override;
    procedure DrawBackground(DC: HDC; const DrawRect: TRect); virtual;
    procedure DrawNCArea(const DrawToDC: Boolean; const ADC: HDC;
      const Clip: HRGN); virtual;
    function HasVisibleToolbars: Boolean;
    procedure InvalidateBackgrounds;
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
    procedure SetParent(AParent: TWinControl); override;
    procedure Paint; override;
    function UsingBackground: Boolean; virtual;
    function GetDockedBorderSize: Integer; virtual;
    procedure ChangeScale(M, D: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    procedure ArrangeToolbars;
    procedure BeginUpdate;
    { Public so the dock engine's drag code (and other units in this library)
      can commit pending positions; the legacy design kept it private and relied
      on Delphi's unit-wide private visibility, which FPC does not have. }
    procedure CommitPositions;
    procedure EndUpdate;
    function GetCurrentRowSize(const Row: Integer;
      var AFullSize: Boolean): Integer;
    function GetHighestRow(const HighestEffective: Boolean): Integer;
    function GetMinRowSize(const Row: Integer;
      const ExcludeControl: TCubxCustomDockableWindow): Integer;

    property CommitNewPositions: Boolean
      read FCommitNewPositions write FCommitNewPositions;
    property DockedBorderSize: Integer read GetDockedBorderSize;
    property NonClientWidth: Integer read FNonClientWidth;
    property NonClientHeight: Integer read FNonClientHeight;
    property ToolbarCount: Integer read GetToolbarCount;
    property Toolbars[Index: Integer]: TCubxCustomDockableWindow
      read GetToolbars;
  published
    property AllowDrag: Boolean read FAllowDrag write SetAllowDrag default True;
    property Background: TCubxBasicBackground read FBackground
      write SetBackground;
    property BackgroundOnToolbars: Boolean read FBkgOnToolbars
      write SetBackgroundOnToolbars default True;
    property BoundLines: TCubxDockBoundLines read FBoundLines
      write SetBoundLines default [];
    property Color default clBtnFace;
    property FixAlign: Boolean read FFixAlign write SetFixAlign default False;
    property LimitToOneRow: Boolean read FLimitToOneRow
      write FLimitToOneRow default False;
    property PopupMenu;
    property Position: TCubxDockPosition read FPosition write SetPosition
      default dpTop;
    property Visible;

    property OnContextPopup;
    property OnInsertRemoveBar: TCubxInsertRemoveEvent
      read FOnInsertRemoveBar write FOnInsertRemoveBar;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnRequestDock: TCubxRequestDockEvent read FOnRequestDock
      write FOnRequestDock;
    property OnResize;
  end;

  { TCubxFloatingWindowParent - internal }

  TCubxToolWindowNCRedrawWhatElement = (twrdBorder, twrdCaption,
    twrdCloseButton);
  TCubxToolWindowNCRedrawWhat = set of TCubxToolWindowNCRedrawWhatElement;

  TCubxFloatingWindowParentClass = class of TCubxFloatingWindowParent;
  TCubxFloatingWindowParent = class(TCustomForm)
  private
    FCloseButtonDown: Boolean; { True if Close button is currently depressed }
    FDockableWindow: TCubxCustomDockableWindow;
    FParentForm: TCubxCustomForm;
    FShouldShow: Boolean;

    procedure CallRecreateWnd;
    function GetSmallCaptionHeight: Integer;
    function GetCaptionRect(const AdjustForBorder,
      MinusCloseButton: Boolean): TRect;
    function GetCloseButtonRect(const AdjustForBorder: Boolean): TRect;
    procedure SetCloseButtonState(Pushed: Boolean);
    procedure RedrawNCArea(const RedrawWhat: TCubxToolWindowNCRedrawWhat);

    procedure CMShowingChanged(var Message: TLMessage);
      message CM_SHOWINGCHANGED;
    procedure CMTextChanged(var Message: TLMessage);
      message CM_TEXTCHANGED;
    procedure WMActivate(var Message: TLMessage); message LM_ACTIVATE;
    procedure WMGetMinMaxInfo(var Message: TLMessage);
      message WM_GETMINMAXINFO;
    procedure WMMouseActivate(var Message: TLMessage);
      message WM_MOUSEACTIVATE;
    procedure WMMove(var Message: TLMMove); message LM_MOVE;
    procedure WMNCCalcSize(var Message: TLMessage); message WM_NCCALCSIZE;
    procedure WMNCHitTest(var Message: TLMessage); message LM_NCHITTEST;
    procedure WMNCLButtonDblClk(var Message: TLMessage);
      message WM_NCLBUTTONDBLCLK;
    procedure WMNCLButtonDown(var Message: TLMessage);
      message WM_NCLBUTTONDOWN;
    procedure WMNCPaint(var Message: TLMessage); message WM_NCPAINT;
    procedure WMNCRButtonUp(var Message: TLMessage); message WM_NCRBUTTONUP;
    procedure WMPrint(var Message: TLMessage); message WM_PRINT;
    procedure WMPrintClient(var Message: TLMessage); message WM_PRINTCLIENT;
  protected
    procedure AlignControls(AControl: TControl; var Rect: TRect); override;
    procedure CreateParams(var Params: TCreateParams); override;
    { NC-message interception (see the notes above CubxNCWndProc). }
    procedure CreateWnd; override;
    procedure DestroyHandle; override;
    procedure DrawNCArea(const DrawToDC: Boolean; const ADC: HDC;
      const Clip: HRGN;
      RedrawWhat: TCubxToolWindowNCRedrawWhat); dynamic;
    { NOTE: protected (not private) so the skin floating-parent subclass
      in CubxToolWindow.pas can redeclare LM_CLOSEQUERY and reach this
      handler through inherited (rule 21/34: FPC blocks cross-unit
      private access; the legacy design keeps it private only because all
      its classes share one unit). }
    procedure WMClose(var Message: TLMessage); message LM_CLOSEQUERY;
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
    property DockableWindow: TCubxCustomDockableWindow read FDockableWindow;
    property CloseButtonDown: Boolean read FCloseButtonDown;
  public
    property ParentForm: TCubxCustomForm read FParentForm;
  end;

  { TCubxCustomDockableWindow }

  TCubxDockChangingEvent = procedure(Sender: TObject; Floating: Boolean;
    DockingTo: TCubxDock) of object;
  TCubxDockMode = (dmCanFloat, dmCannotFloat, dmCannotFloatOrChangeDocks);
  TCubxSizeHandle = (twshLeft, twshRight, twshTop, twshTopLeft,
    twshTopRight, twshBottom, twshBottomLeft, twshBottomRight);
    { ^ must be in same order as HTLEFT..HTBOTTOMRIGHT }
  TCubxReadPositionData = record
    ReadIntProc: TCubxPositionReadIntProc;
    ReadStringProc: TCubxPositionReadStringProc;
    ExtraData: TCubxPositionExtraData;
  end;
  TCubxWritePositionData = record
    WriteIntProc: TCubxPositionWriteIntProc;
    WriteStringProc: TCubxPositionWriteStringProc;
    ExtraData: TCubxPositionExtraData;
  end;
  TCubxDockableWindowStyles = set of (tbdsResizeEightCorner,
    tbdsResizeClipCursor);

  TCubxCustomDockableWindow = class(TCustomControl)
  private
    { Property variables }
    FAutoResize: Boolean;
    FDockPos, FDockRow, FEffectiveDockPos, FEffectiveDockRow: Integer;
    FDocked: Boolean;
    FCurrentDock, FDefaultDock, FLastDock: TCubxDock;
    FCurrentSize: Integer;
    FFloating: Boolean;
    FOnClose, FOnDockChanged, FOnMove, FOnRecreated,
      FOnRecreating, FOnVisibleChanged: TNotifyEvent;
    FOnCloseQuery: TCloseQueryEvent;
    FOnDockChanging, FOnDockChangingHidden: TCubxDockChangingEvent;
    FActivateParent, FHideWhenInactive, FCloseButton, FCloseButtonWhenDocked,
      FFullSize, FResizable, FShowCaption, FStretch, FUseLastDock: Boolean;
    FBorderStyle: TBorderStyle;
    FDockMode: TCubxDockMode;
    FDragHandleStyle: TCubxDragHandleStyle;
    FDockableTo: TCubxDockableTo;
    FFloatingMode: TCubxFloatingMode;
    FSmoothDrag: Boolean;
    FDockableWindowStyles: TCubxDockableWindowStyles;
    FLastRowSize: Integer;
    FInsertRowBefore: Boolean;

    { Misc. }
    FUpdatingBounds,           { Incremented while internally changing the
                                  bounds. This allows it to move the toolbar
                                  freely in design mode and prevents the
                                  SizeChanging protected method from being
                                  called }
    FDisableArrange,           { Incremented to disable Arrange }
    FDisableOnMove,            { Incremented to prevent the move handler from
                                  calling the OnMove event handler }
    FHidden: Integer;          { Incremented while the toolbar is temporarily
                                  hidden }
    FArrangeNeeded, FMoved: Boolean;
    FInactiveCaption: Boolean; { True when the caption of the toolbar is
                                  currently the inactive color }
    FFloatingPosition: TPoint;
    FSavedAtRunTime: Boolean;
    FCaption: String;
    FDragMode, FDragSplitting, FDragCanSplit: Boolean;
    FSmoothDragging: Boolean;

    { When floating. These are not used in design mode }
    FCloseButtonDown: Boolean; { True if Close button is currently depressed }
    FCloseButtonHover: Boolean;
    FFloatParent: TCubxFloatingWindowParent; { Run-time only: The actual
                                  Parent of the toolbar when it is floating }

    { Property access methods }
    function GetNonClientWidth: Integer;
    function GetNonClientHeight: Integer;
    function IsLastDockStored: Boolean;
    function IsWidthAndHeightStored: Boolean;
    procedure SetAutoResize(Value: Boolean);
    procedure SetBorderStyle(Value: TBorderStyle);
    procedure SetCloseButton(Value: Boolean);
    procedure SetCloseButtonWhenDocked(Value: Boolean);
    procedure SetCurrentDock(Value: TCubxDock);
    procedure SetDefaultDock(Value: TCubxDock);
    procedure SetDockPos(Value: Integer);
    procedure SetDockRow(Value: Integer);
    procedure SetDragHandleStyle(Value: TCubxDragHandleStyle);
    procedure SetFloating(Value: Boolean);
    procedure SetFloatingMode(Value: TCubxFloatingMode);
    procedure SetFloatingPosition(Value: TPoint);
    procedure SetFullSize(Value: Boolean);
    procedure SetLastDock(Value: TCubxDock);
    procedure SetResizable(Value: Boolean);
    procedure SetShowCaption(Value: Boolean);
    procedure SetStretch(Value: Boolean);
    procedure SetUseLastDock(Value: Boolean);

    { Internal }
    procedure CancelNCHover;
    procedure DrawDraggingOutline(const DC: HDC; const NewRect, OldRect: TRect;
      const NewDocking, OldDocking: Boolean);
    procedure RedrawNCArea;
    procedure SetCloseButtonState(Pushed: Boolean);
    procedure ShowNCContextMenu(const PosX, PosY: Smallint);
    procedure Moved;
    function GetShowingState: Boolean;
    procedure UpdateCaptionState;
    procedure UpdateTopmostFlag;
    procedure UpdateVisibility;
    procedure ReadSavedAtRunTime(Reader: TReader);
    procedure WriteSavedAtRunTime(Writer: TWriter);

  protected
    { NOTE: promoted from private — the CubxDockPanels helpers read the
      docked-forms list through an access class (rule 34). }
    FDockForms: TList;

    { Messages. Parameter types match the LCL ancestors' handlers so that
      inherited calls compile (LCL uses typed TL* records, not TLMessage).
      These are protected (not private) so that descendants declared in
      other units can redeclare them and call inherited. }
    procedure CMColorChanged(var Message: TLMessage); message CM_COLORCHANGED;
    procedure CMMouseLeave(var Message: TLMessage); message CM_MOUSELEAVE;
    procedure CMTextChanged(var Message: TLMessage); message CM_TEXTCHANGED;
    procedure CMShowingChanged(var Message: TLMessage);
      message CM_SHOWINGCHANGED;
    procedure CMVisibleChanged(var Message: TLMessage);
      message CM_VISIBLECHANGED;
    procedure WMContextMenu(var Message: TLMContextMenu);
      message LM_CONTEXTMENU;
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
    procedure WMMove(var Message: TLMMove); message LM_MOVE;
    procedure WMMouseMove(var Message: TLMMouseMove); message LM_MOUSEMOVE;
    procedure WMNCCalcSize(var Message: TLMessage); message WM_NCCALCSIZE;
    procedure WMNCHitTest(var Message: TLMessage); message LM_NCHITTEST;
    procedure WMNCMouseLeave(var Message: TLMessage);
      message WM_NCMOUSELEAVE;
    procedure WMNCMouseMove(var Message: TLMessage); message WM_NCMOUSEMOVE;
    procedure WMNCLButtonDblClk(var Message: TLMessage);
      message WM_NCLBUTTONDBLCLK;
    procedure WMNCLButtonDown(var Message: TLMessage);
      message WM_NCLBUTTONDOWN;
    procedure WMNCPaint(var Message: TLMessage); message WM_NCPAINT;
    procedure WMNCRButtonUp(var Message: TLMessage); message WM_NCRBUTTONUP;
    procedure WMPrint(var Message: TLMessage); message WM_PRINT;
    procedure WMPrintClient(var Message: TLMessage); message WM_PRINTCLIENT;
    procedure WMSetCursor(var Message: TLMessage); message WM_SETCURSOR;
  protected
    property ActivateParent: Boolean read FActivateParent
      write FActivateParent default True;
    property AutoResize: Boolean read FAutoResize write SetAutoResize
      default True;
    property BorderStyle: TBorderStyle read FBorderStyle
      write SetBorderStyle default bsSingle;
    property Color default clBtnFace;
    property CloseButton: Boolean read FCloseButton write SetCloseButton
      default True;
    property CloseButtonDown: Boolean read FCloseButtonDown;
    property CloseButtonHover: Boolean read FCloseButtonHover;
    property CloseButtonWhenDocked: Boolean read FCloseButtonWhenDocked
      write SetCloseButtonWhenDocked default False;
    property DefaultDock: TCubxDock read FDefaultDock write SetDefaultDock;
    property DockableTo: TCubxDockableTo read FDockableTo write FDockableTo
      default [dpTop, dpBottom, dpLeft, dpRight];
    property DockableWindowStyles: TCubxDockableWindowStyles
      read FDockableWindowStyles write FDockableWindowStyles;
    property DockMode: TCubxDockMode read FDockMode write FDockMode
      default dmCanFloat;
    property DragHandleStyle: TCubxDragHandleStyle read FDragHandleStyle
      write SetDragHandleStyle default dhSingle;
    property FloatingMode: TCubxFloatingMode read FFloatingMode
      write SetFloatingMode default fmOnTopOfParentForm;
    property FullSize: Boolean read FFullSize write SetFullSize default False;
    property InactiveCaption: Boolean read FInactiveCaption;
    property HideWhenInactive: Boolean read FHideWhenInactive
      write FHideWhenInactive default True;
    property Resizable: Boolean read FResizable write SetResizable
      default True;
    property ShowCaption: Boolean read FShowCaption write SetShowCaption
      default True;
    property SmoothDrag: Boolean read FSmoothDrag write FSmoothDrag
      default True;
    property Stretch: Boolean read FStretch write SetStretch default False;
    property UseLastDock: Boolean read FUseLastDock write SetUseLastDock
      default True;

    property OnClose: TNotifyEvent read FOnClose write FOnClose;
    property OnCloseQuery: TCloseQueryEvent read FOnCloseQuery
      write FOnCloseQuery;
    property OnDockChanged: TNotifyEvent read FOnDockChanged
      write FOnDockChanged;
    property OnDockChanging: TCubxDockChangingEvent read FOnDockChanging
      write FOnDockChanging;
    property OnDockChangingHidden: TCubxDockChangingEvent
      read FOnDockChangingHidden write FOnDockChangingHidden;
    property OnMove: TNotifyEvent read FOnMove write FOnMove;
    property OnRecreated: TNotifyEvent read FOnRecreated write FOnRecreated;
    property OnRecreating: TNotifyEvent read FOnRecreating
      write FOnRecreating;
    property OnVisibleChanged: TNotifyEvent read FOnVisibleChanged
      write FOnVisibleChanged;

    { Overridden methods }
    procedure CreateParams(var Params: TCreateParams); override;
    { NC-message interception (see the notes above CubxNCWndProc). }
    procedure CreateWnd; override;
    procedure DestroyHandle; override;
    procedure DefineProperties(Filer: TFiler); override;
    procedure Loaded; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
    procedure SetParent(AParent: TWinControl); override;

    { Methods accessible to descendants }
    function CalcNCSizes: TPoint; virtual;
    procedure ChangeSize(AWidth, AHeight: Integer);
    function ChildControlTransparent(Ctl: TControl): Boolean; dynamic;
    procedure Close;
    procedure ControlExistsAtPos(const P: TPoint;
      var ControlExists: Boolean); virtual;
    function DoArrange(CanMoveControls: Boolean;
      PreviousDockType: TCubxDockType; NewFloating: Boolean;
      NewDock: TCubxDock): TPoint; virtual; abstract;
    procedure DoDockChangingHidden(NewFloating: Boolean;
      DockingTo: TCubxDock); dynamic;
    procedure DoubleClick;
    procedure DrawNCArea(const DrawToDC: Boolean; const ADC: HDC;
      const Clip: HRGN); virtual;
    procedure GetBaseSize(var ASize: TPoint); virtual; abstract;
    function GetDockedCloseButtonRect(LeftRight: Boolean): TRect; virtual;
    function GetFloatingWindowParentClass: TCubxFloatingWindowParentClass;
      dynamic;
    procedure GetMinShrinkSize(var AMinimumSize: Integer); virtual;
    procedure GetMinMaxSize(var AMinClientWidth, AMinClientHeight,
      AMaxClientWidth, AMaxClientHeight: Integer); virtual;
    function GetShrinkMode: TCubxShrinkMode; virtual;
    function GetSafeNonClientWidth: Integer;
    function GetSafeNonClientHeight: Integer;
    procedure InitializeOrdering; dynamic;
    function IsAutoResized: Boolean;
    procedure ResizeBegin(SizeHandle: TCubxSizeHandle); dynamic;
    procedure ResizeEnd; dynamic;
    procedure ResizeTrack(var Rect: TRect; const OrigRect: TRect); dynamic;
    procedure ResizeTrackAccept; dynamic;
    procedure SizeChanging(const AWidth, AHeight: Integer); virtual;
    function GetDockedBorderSize: Integer; virtual;
    function GetDragHandleSize: Integer; virtual;
    function GetDragHandleXOffset: Integer; virtual;
  public
    { Public so the position-persistence routines can arrange a window after
      loading; the legacy design kept it protected and relied on Delphi's
      unit-wide protected visibility, which FPC does not have. }
    procedure Arrange;
    property DragHandleSize: Integer read GetDragHandleSize;
    property DragHandleXOffset: Integer read GetDragHandleXOffset;
    property DockedBorderSize: Integer read GetDockedBorderSize;
    property Docked: Boolean read FDocked;
    property Canvas;
    property CurrentDock: TCubxDock read FCurrentDock write SetCurrentDock
      stored False;
    property CurrentSize: Integer read FCurrentSize write FCurrentSize;
    property DockPos: Integer read FDockPos write SetDockPos default -1;
    property DockRow: Integer read FDockRow write SetDockRow default 0;
    property DragMode: Boolean read FDragMode;
    property DragSplitting: Boolean read FDragSplitting;
    property EffectiveDockPos: Integer read FEffectiveDockPos;
    property EffectiveDockRow: Integer read FEffectiveDockRow;
    property Floating: Boolean read FFloating write SetFloating
      default False;
    property FloatingPosition: TPoint read FFloatingPosition
      write SetFloatingPosition;
    property LastDock: TCubxDock read FLastDock write SetLastDock
      stored IsLastDockStored;
    property NonClientWidth: Integer read GetNonClientWidth;
    property NonClientHeight: Integer read GetNonClientHeight;

    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function GetParentComponent: TComponent; override;
    function HasParent: Boolean; override;
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); override;

    procedure AddDockForm(const Form: TCubxCustomForm);
    procedure AddDockedNCAreaToSize(var S: TPoint;
      const LeftRight: Boolean);
    procedure AddFloatingNCAreaToSize(var S: TPoint);
    procedure BeginMoving(const InitX, InitY: Integer);
    procedure BeginSizing(const ASizeHandle: TCubxSizeHandle);
    procedure BeginUpdate;
    procedure DoneReadingPositionData(const Data: TCubxReadPositionData);
      dynamic;
    procedure EndUpdate;
    procedure GetDockedNCArea(var TopLeft, BottomRight: TPoint;
      const LeftRight: Boolean);
    function GetFloatingBorderSize: TPoint; virtual;
    procedure GetFloatingNCArea(var TopLeft, BottomRight: TPoint);
    function IsMovable: Boolean;
    procedure MoveOnScreen(const OnlyIfFullyOffscreen: Boolean);
    procedure ReadPositionData(const Data: TCubxReadPositionData); dynamic;
    procedure RemoveDockForm(const Form: TCubxCustomForm);
    procedure WritePositionData(const Data: TCubxWritePositionData); dynamic;
  published
    property Caption: String read FCaption write FCaption;
    property Height stored IsWidthAndHeightStored;
    property Width stored IsWidthAndHeightStored;
  end;

  TCubxBasicBackground = class(TComponent)
  protected
    procedure Draw(DC: HDC; const DrawRect: TRect); virtual; abstract;
    procedure RegisterChanges(Proc: TNotifyEvent); virtual; abstract;
    procedure SysColorChanged; virtual; abstract;
    procedure UnregisterChanges(Proc: TNotifyEvent); virtual; abstract;
    function UsingBackground: Boolean; virtual; abstract;
  end;

  TCubxBackground = class(TCubxBasicBackground)
  private
    FBitmap, FBitmapCache: TBitmap;
    FBkColor: TColor;
    FNotifyList: TList;
    FTransparent: Boolean;
    procedure BitmapChanged(Sender: TObject);
    procedure SetBitmap(Value: TBitmap);
    procedure SetBkColor(Value: TColor);
    procedure SetTransparent(Value: Boolean);
  protected
    procedure Draw(DC: HDC; const DrawRect: TRect); override;
    procedure RegisterChanges(Proc: TNotifyEvent); override;
    procedure SysColorChanged; override;
    procedure UnregisterChanges(Proc: TNotifyEvent); override;
    function UsingBackground: Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Bitmap: TBitmap read FBitmap write SetBitmap;
    property BkColor: TColor read FBkColor write SetBkColor default clBtnFace;
    property Transparent: Boolean read FTransparent write SetTransparent
      default False;
  end;

{ Position persistence. The Reg routines use the Win32 registry API directly
  (FPC has no TRegIniFile in its IniFiles unit); the Ini routines work with
  any TCustomIniFile descendant; the Custom routines call user callbacks.

  NOTE: the Reg routines carry the root key as HKEY, mirroring the
  legacy design. The port initially carried DWORD here; that truncates the
  sign-extended 64-bit handles on win64 (the platform unit declares
  HKEY_CURRENT_USER as a sign-extended longint), which silently broke
  the registry round-trip - the DockPersistenceTests caught it. }

procedure CubxRegLoadPositions(const OwnerComponent: TComponent;
  const RootKey: HKEY; const BaseRegistryKey: String);
procedure CubxRegSavePositions(const OwnerComponent: TComponent;
  const RootKey: HKEY; const BaseRegistryKey: String);
procedure CubxIniLoadPositions(const OwnerComponent: TComponent;
  const Filename, SectionNamePrefix: String); overload;
procedure CubxIniLoadPositions(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String); overload;
procedure CubxIniSavePositions(const OwnerComponent: TComponent;
  const Filename, SectionNamePrefix: String); overload;
procedure CubxIniSavePositions(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String); overload;

procedure CubxCustomLoadPositions(const OwnerComponent: TComponent;
  const ReadIntProc: TCubxPositionReadIntProc;
  const ReadStringProc: TCubxPositionReadStringProc;
  const ExtraData: TCubxPositionExtraData);
procedure CubxCustomSavePositions(const OwnerComponent: TComponent;
  const WriteIntProc: TCubxPositionWriteIntProc;
  const WriteStringProc: TCubxPositionWriteStringProc;
  const ExtraData: TCubxPositionExtraData);

function CubxGetDockTypeOf(const Control: TCubxDock;
  const Floating: Boolean): TCubxDockType;
function CubxGetToolWindowParentForm(const ToolWindow:
  TCubxCustomDockableWindow): TCubxCustomForm;
function CubxValidToolWindowParentForm(const ToolWindow:
  TCubxCustomDockableWindow): TCubxCustomForm;

{ Selects the non-client update region for Wnd so custom NC painting can
  clip correctly. Exposed so skin toolbars/docks in other units can reuse
  it when overriding DrawNCArea. }
procedure CubxSelectNCUpdateRgn(Wnd: HWND; DC: HDC; Rgn: HRGN);

{ Recalculates the non-client area of the control. Exposed so the skin
  floating parent in another unit can refresh the NC area when the skin
  or the window metrics change (rule 21/34 promotion pattern). }
procedure CubxRecalcNCArea(const Ctl: TWinControl);

implementation

uses
  Menus, Types, CubxDpi, CubxItem, CubxHook;

const
  SParentRequired = 'Parent required';
  SDockParentNotAllowed =
    'A TCubxDock control cannot be placed inside a tool window or another TCubxDock';
  SDockCannotChangePosition =
    'Cannot change Position of a TCubxDock if it already contains controls';

{ ------------------------------------------------------------------ }
{ Constants, thread vars and helper functions                         }
{ ------------------------------------------------------------------ }

const
  _DockedBorderSize = 2;
  _ForceDockAtLeftPos = -8;

const
  ForceDockAtTopRow = 0;

  PositionLeftOrRight = [dpLeft, dpRight];

  twrdAll = [Low(TCubxToolWindowNCRedrawWhatElement)..
    High(TCubxToolWindowNCRedrawWhatElement)];

  { Constants for TCubxCustomDockableWindow registry values/data.
    Don't localize any of these names! }
  rvRev = 'Rev';
  rdCurrentRev = 2000;
  rvVisible = 'Visible';
  rvDockedTo = 'DockedTo';
  rdDockedToFloating = '+';
  rvLastDock = 'LastDock';
  rvDockRow = 'DockRow';
  rvDockPos = 'DockPos';
  rvFloatLeft = 'FloatLeft';
  rvFloatTop = 'FloatTop';

threadvar
  FloatingToolWindows: TList;


{ Misc. functions }

function CubxGetMDIParent(const Form: TCubxCustomForm): TCubxCustomForm;
{ Returns the parent of the specified MDI child form. But, if Form isn't a
  MDI child, it simply returns Form. }
var
  I, J: Integer;
begin
  Result := Form;
  if Form = nil then Exit;
  if Form.FormStyle = fsMDIChild then
    for I := 0 to Screen.FormCount - 1 do
      with Screen.Forms[I] do
      begin
        if FormStyle <> fsMDIForm then Continue;
        for J := 0 to MDIChildCount - 1 do
          if MDIChildren[J] = Form then
          begin
            Result := Screen.Forms[I];
            Exit;
          end;
      end;
end;

function CubxGetDockTypeOf(const Control: TCubxDock;
  const Floating: Boolean): TCubxDockType;
begin
  if Floating then
    Result := dtFloating
  else
  if Control = nil then
    Result := dtNotDocked
  else
    if not (Control.Position in PositionLeftOrRight) then
      Result := dtTopBottom
    else
      Result := dtLeftRight;
end;

function CubxGetToolWindowParentForm(const ToolWindow:
  TCubxCustomDockableWindow): TCubxCustomForm;
var
  Ctl: TWinControl;
begin
  Result := nil;
  Ctl := ToolWindow;
  while Assigned(Ctl.Parent) do
  begin
    if Ctl.Parent is TCubxCustomForm then
      Result := TCubxCustomForm(Ctl.Parent);
    { Always advance - walks up to the topmost parent (the legacy design
      structure; an if/else here would loop forever on a match) }
    Ctl := Ctl.Parent;
  end;
  { ^ for compatibility with ActiveX controls, that code is used instead of
    GetParentForm because it returns nil unless the form is the *topmost*
    parent }
  if Result is TCubxFloatingWindowParent then
    Result := TCubxFloatingWindowParent(Result).ParentForm;
end;

function CubxValidToolWindowParentForm(const ToolWindow:
  TCubxCustomDockableWindow): TCubxCustomForm;
begin
  Result := CubxGetToolWindowParentForm(ToolWindow);
  if Result = nil then
    raise ECubxDockError.Create(SParentRequired);
end;

procedure CubxSetWindowOwner(const Wnd, NewOwnerWnd: HWND);
begin
  SetWindowLongPtr(Wnd, GWLP_HWNDPARENT, PtrInt(NewOwnerWnd));
end;

procedure CubxDockHookProc(Code: TCubxHookProcCode; Wnd: HWND;
  WParam: WPARAM; LParam: LPARAM);
var
  I: Integer;
  ToolWindow: TCubxCustomDockableWindow;
  WindowPos: PWindowPos;
  Form: TCubxCustomForm;
begin
  case Code of
    hpSendActivate,
    hpSendActivateApp:
      if Assigned(FloatingToolWindows) then
        for I := 0 to FloatingToolWindows.Count - 1 do
          { Hide or restore toolbars when a form or the application is
            deactivated or activated, and/or update their caption state
            (active/inactive) }
          TCubxCustomDockableWindow(FloatingToolWindows[I]).UpdateVisibility;
    hpSendWindowPosChanged:
      if Assigned(FloatingToolWindows) then
      begin
        WindowPos := PWindowPos(LParam);
        for I := 0 to FloatingToolWindows.Count - 1 do
        begin
          ToolWindow := TCubxCustomDockableWindow(FloatingToolWindows[I]);
          if (ToolWindow.FFloatingMode = fmOnTopOfParentForm) and
            ToolWindow.HandleAllocated then
          begin
            { Call UpdateVisibility if parent form's visibility has changed,
              or if it has been minimized or restored }
            if ((WindowPos^.flags and (SWP_SHOWWINDOW or SWP_HIDEWINDOW) <> 0)
              or (WindowPos^.flags and SWP_FRAMECHANGED <> 0)) then
            begin
              Form := CubxGetToolWindowParentForm(ToolWindow);
              if Assigned(Form) and Form.HandleAllocated and
                ((Wnd = Form.Handle) or IsChild(Wnd, Form.Handle)) then
                ToolWindow.UpdateVisibility;
            end;
          end;
        end;
      end;
    hpPreDestroy:
      if Assigned(FloatingToolWindows) then
        for I := 0 to FloatingToolWindows.Count - 1 do
          with TCubxCustomDockableWindow(FloatingToolWindows[I]) do
            { It must remove the form window's ownership of the tool window
              *before* the form gets destroyed, otherwise Windows will destroy
              the tool window's handle. }
            if Assigned(Parent) and Parent.HandleAllocated and
              (HWND(GetWindowLongPtr(Parent.Handle, GWLP_HWNDPARENT)) = Wnd) then
              CubxSetWindowOwner(Parent.Handle, Application.Handle);
              { ^ Restore GWLP_HWNDPARENT back to Application.Handle }
  end;
end;

type
  TCubxSetCloseButtonStateProc = procedure(Pushed: Boolean) of object;

  TCubxFindWindowData = record
    TaskActiveWindow, TaskFirstWindow, TaskFirstTopMost: HWND;
  end;
  PTCubxFindWindowData = ^TCubxFindWindowData;

function CubxDoFindWindow(Wnd: HWND; Param: LPARAM): BOOL; stdcall;
begin
  with PTCubxFindWindowData(Param)^ do
    if (Wnd <> TaskActiveWindow) and (Wnd <> Application.Handle) and
      IsWindowVisible(Wnd) and IsWindowEnabled(Wnd) then
      if GetWindowLong(Wnd, GWL_EXSTYLE) and WS_EX_TOPMOST = 0 then
      begin
        if TaskFirstWindow = 0 then TaskFirstWindow := Wnd;
      end
      else
        if TaskFirstTopMost = 0 then TaskFirstTopMost := Wnd;
  Result := True;
end;

function CubxFindTopLevelWindow(ActiveWindow: HWND): HWND;
var
  FindData: TCubxFindWindowData;
begin
  with FindData do
  begin
    TaskActiveWindow := ActiveWindow;
    TaskFirstWindow := 0;
    TaskFirstTopMost := 0;
    EnumThreadWindows(GetCurrentThreadId, @CubxDoFindWindow,
      LPARAM(@FindData));
    if TaskFirstWindow <> 0 then
      Result := TaskFirstWindow
    else
      Result := TaskFirstTopMost;
  end;
end;

function CubxIsAncestorOfWindow(const ParentWnd: HWND; Wnd: HWND): Boolean;
{ Returns True if Wnd is a child of, is owned by, or is the same window as
  ParentWnd }
begin
  while Wnd <> 0 do
    if Wnd = ParentWnd then
    begin
      Result := True;
      Exit;
    end
    else
      Wnd := GetParent(Wnd);
  Result := False;
end;

procedure CubxRecalcNCArea(const Ctl: TWinControl);
begin
  if Ctl.HandleAllocated then
    SetWindowPos(Ctl.Handle, 0, 0, 0, 0, 0, SWP_FRAMECHANGED or
      SWP_NOACTIVATE or SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER);
end;

procedure CubxInvalidateAll(const Ctl: TWinControl);
{ Invalidate both non-client and client area, and erase. }
begin
  if Ctl.HandleAllocated then
    RedrawWindow(Ctl.Handle, nil, 0, RDW_FRAME or RDW_INVALIDATE or
      RDW_ERASE or RDW_NOCHILDREN);
end;

function CubxCloseButtonLoop(const Wnd: HWND; const ButtonRect: TRect;
  const SetCloseButtonStateProc: TCubxSetCloseButtonStateProc): Boolean;
  function MouseInButton: Boolean;
  var
    P: TPoint;
  begin
    GetCursorPos(P);
    Result := Types.PtInRect(ButtonRect, P);
  end;
var
  Msg: Windows.MSG;
begin
  Result := False;

  SetCloseButtonStateProc(MouseInButton);

  SetCapture(Wnd);

  try
    while GetCapture = Wnd do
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
          { Ignore all keystrokes while in a close button loop }
          ;
        WM_MOUSEMOVE:
          { Note: WM_MOUSEMOVE messages should never be dispatched here to
            ensure no hints get shown }
          SetCloseButtonStateProc(MouseInButton);
        WM_LBUTTONDOWN, WM_LBUTTONDBLCLK:
          { Make sure it doesn't begin another loop }
          Break;
        WM_LBUTTONUP:
          begin
            if MouseInButton then
              Result := True;
            Break;
          end;
        WM_RBUTTONDOWN..WM_MBUTTONDBLCLK:
          { Ignore all other mouse up/down messages }
          ;
      else
        Windows.TranslateMessage(Msg);
        Windows.DispatchMessage(Msg);
      end;
    end;
  finally
    if GetCapture = Wnd then
      ReleaseCapture;
    SetCloseButtonStateProc(False);
  end;
end;


{ ------------------------------------------------------------------ }
{ NC message interception                                              }
{ ------------------------------------------------------------------ }
{ LCL's win32 widgetset translates Win32 messages into LM_* before they
  reach a control's message map, but several non-client messages never
  make it there at all (WM_NCLBUTTONDOWN/DblClk, WM_NCRBUTTONUP,
  WM_NCMOUSELEAVE, WM_NCCALCSIZE, WM_GETMINMAXINFO, WM_MOUSEACTIVATE),
  WM_NCHITTEST results are overwritten by DefWindowProc, and for forms
  WM_NCPAINT is never routed (the system frame proc paints instead).
  See the architecture notes for the full dispatch map.

  A small WndProc subclass is therefore installed on every dock-engine
  window (TCubxDock, TCubxCustomDockableWindow, TCubxFloatingWindowParent)
  whenever its handle is created. The subclass intercepts exactly the
  messages listed above and dispatches them to the class's own message
  handlers via TControl.Perform (which goes through the message map);
  every other message chains to the window's original procedure, so LCL
  keeps working untouched. LCL identifies windows through window
  properties (GetProp), not the WndProc slot, so subclassing is safe. }

type
  TCubxNCMode = (ncmDock, ncmToolbar, ncmFloating);
  PCubxNCWndData = ^TCubxNCWndData;
  TCubxNCWndData = record
    Wnd: HWND;
    Ctl: TWinControl;
    OrigWndProc: Pointer;
    Mode: TCubxNCMode;
  end;

function CubxNCWndProc(Wnd: HWND; Msg: UINT; wParam: WPARAM;
  lParam: LPARAM): LRESULT; stdcall; forward;

var
  NCWndList: array of TCubxNCWndData;
  NCWndCount: Integer = 0;

function CubxFindNCWndData(Wnd: HWND): PCubxNCWndData;
var
  I: Integer;
begin
  for I := 0 to NCWndCount - 1 do
    if NCWndList[I].Wnd = Wnd then
      Exit(@NCWndList[I]);
  Result := nil;
end;

procedure CubxNCUninstall(Wnd: HWND);
var
  I: Integer;
  Orig: Pointer;
begin
  for I := 0 to NCWndCount - 1 do
    if NCWndList[I].Wnd = Wnd then
    begin
      { Restore the original window procedure before dropping the entry }
      Orig := NCWndList[I].OrigWndProc;
      if (Orig <> nil) and
        (PtrUInt(GetWindowLongPtr(Wnd, GWLP_WNDPROC)) =
          PtrUInt(@CubxNCWndProc)) then
        SetWindowLongPtr(Wnd, GWLP_WNDPROC, PtrInt(Orig));
      Dec(NCWndCount);
      if I < NCWndCount then
        Move(NCWndList[I + 1], NCWndList[I],
          (NCWndCount - I) * SizeOf(TCubxNCWndData));
      Exit;
    end;
end;

procedure CubxNCInstall(Wnd: HWND; Ctl: TWinControl; Mode: TCubxNCMode);
var
  D: PCubxNCWndData;
  Orig: Pointer;
begin
  { Idempotent: a recreated handle may re-install without an uninstall }
  CubxNCUninstall(Wnd);
  Orig := Pointer(GetWindowLongPtr(Wnd, GWLP_WNDPROC));
  if (Orig = nil) or (Orig = Pointer(@CubxNCWndProc)) then Exit;
  if NCWndCount = Length(NCWndList) then
    SetLength(NCWndList, NCWndCount + 16);
  D := @NCWndList[NCWndCount];
  Inc(NCWndCount);
  D^.Wnd := Wnd;
  D^.Ctl := Ctl;
  D^.OrigWndProc := Orig;
  D^.Mode := Mode;
  SetWindowLongPtr(Wnd, GWLP_WNDPROC, PtrInt(@CubxNCWndProc));
end;

function CubxNCWndProc(Wnd: HWND; Msg: UINT; wParam: WPARAM;
  lParam: LPARAM): LRESULT; stdcall;
var
  D: PCubxNCWndData;
begin
  D := CubxFindNCWndData(Wnd);
  if D = nil then
  begin
    { Should not happen; chain defensively. }
    Result := 0;
    Exit;
  end;

  case Msg of
    WM_NCCALCSIZE:
      { All three classes handle it (dock: BoundLines; toolbar: drag-handle
        border; floating parent: caption+border). }
      Result := D^.Ctl.Perform(Msg, wParam, lParam);

    WM_NCHITTEST:
      if D^.Mode <> ncmDock then
        { The toolbar/floating classes return custom hit codes; the dock
          class has no hit-test handler, so let the system decide. }
        Result := D^.Ctl.Perform(Msg, wParam, lParam)
      else
        Result := CallWindowProc(WNDPROC(D^.OrigWndProc), Wnd, Msg,
          wParam, lParam);

    WM_NCLBUTTONDOWN, WM_NCLBUTTONDBLCLK, WM_NCRBUTTONUP:
      if D^.Mode <> ncmDock then
      begin
        D^.Ctl.Perform(Msg, wParam, lParam);
        Result := 0;
      end
      else
        Result := CallWindowProc(WNDPROC(D^.OrigWndProc), Wnd, Msg,
          wParam, lParam);

    WM_NCMOUSELEAVE:
      if D^.Mode = ncmToolbar then
      begin
        D^.Ctl.Perform(Msg, wParam, 0);
        Result := 0;
      end
      else
        Result := CallWindowProc(WNDPROC(D^.OrigWndProc), Wnd, Msg,
          wParam, lParam);

    WM_GETMINMAXINFO, WM_MOUSEACTIVATE:
      if D^.Mode = ncmFloating then
        Result := D^.Ctl.Perform(Msg, wParam, lParam)
      else
        Result := CallWindowProc(WNDPROC(D^.OrigWndProc), Wnd, Msg,
          wParam, lParam);

    WM_NCPAINT:
      begin
        { The widgetset only delivers messages it translates (and passes
          bytes >= WM_USER through); non-translated messages below WM_USER
          such as WM_NCPAINT never reach the control's message handler.
          Dispatch it directly for every dock-engine window (dock, toolbar,
          floating) so the class's custom NC painting runs, and keep the
          system frame proc out of it. }
        D^.Ctl.Perform(Msg, wParam, lParam);
        Result := 0;
      end;
  else
    Result := CallWindowProc(WNDPROC(D^.OrigWndProc), Wnd, Msg, wParam,
      lParam);
  end;
end;


{ TCubxDock }

constructor TCubxDock.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csAcceptsControls, csMenuEvents] -
    [csClickEvents, csCaptureMouse, csOpaque];
  FAllowDrag := True;
  FBkgOnToolbars := True;
  DockList := TList.Create;
  DockVisibleList := TList.Create;
  Color := clBtnFace;
  Position := dpTop;
end;

procedure TCubxDock.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  { Disable complete redraws when size changes. CS_H/VREDRAW cause flicker
    and are not necessary for this control at run time }
  if not (csDesigning in ComponentState) then
    with Params.WindowClass do
      Style := Style and not (CS_HREDRAW or CS_VREDRAW);
end;

procedure TCubxDock.CreateWnd;
begin
  inherited CreateWnd;
  { Intercept the NC messages the LCL widgetset drops (see CubxNCWndProc),
    then force an NC recalc: the creation-time WM_NCCALCSIZE already ran
    (before the subclass was installed), so the carve must be redone. }
  if HandleAllocated then
  begin
    CubxNCInstall(WindowHandle, Self, ncmDock);
    CubxRecalcNCArea(Self);
  end;
end;

procedure TCubxDock.DestroyHandle;
begin
  CubxNCUninstall(WindowHandle);
  inherited DestroyHandle;
end;

destructor TCubxDock.Destroy;
begin
  if Assigned(FBackground) then
    FBackground.UnregisterChanges(@BackgroundChanged);
  inherited Destroy;
  DockVisibleList.Free;
  DockList.Free;
end;

procedure TCubxDock.SetParent(AParent: TWinControl);
begin
  if (AParent is TCubxCustomDockableWindow) or (AParent is TCubxDock) then
    raise ECubxDockError.Create(SDockParentNotAllowed);
  inherited SetParent(AParent);
end;

procedure TCubxDock.BeginUpdate;
begin
  Inc(FDisableArrangeToolbars);
end;

procedure TCubxDock.EndUpdate;
begin
  Dec(FDisableArrangeToolbars);
  if FArrangeToolbarsNeeded and (FDisableArrangeToolbars = 0) then
    ArrangeToolbars;
end;

function TCubxDock.HasVisibleToolbars: Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to DockList.Count - 1 do
    if ToolbarVisibleOnDock(TCubxCustomDockableWindow(DockList[I])) then
    begin
      Result := True;
      Break;
    end;
end;

function TCubxDock.ToolbarVisibleOnDock(const AToolbar:
  TCubxCustomDockableWindow): Boolean;
begin
  Result := (AToolbar.Parent = Self) and
    (AToolbar.Visible or (csDesigning in AToolbar.ComponentState));
end;

function TCubxDock.GetCurrentRowSize(const Row: Integer;
  var AFullSize: Boolean): Integer;
var
  I, J: Integer;
  T: TCubxCustomDockableWindow;
begin
  Result := 0;
  AFullSize := False;
  if Row < 0 then Exit;
  for I := 0 to DockList.Count - 1 do
  begin
    T := TCubxCustomDockableWindow(DockList[I]);
    if (T.FEffectiveDockRow = Row) and ToolbarVisibleOnDock(T) then
    begin
      AFullSize := T.FullSize;
      if not (Position in PositionLeftOrRight) then
        J := T.Height
      else
        J := T.Width;
      if J > Result then
        Result := J;
    end;
  end;
end;

function TCubxDock.GetMinRowSize(const Row: Integer;
  const ExcludeControl: TCubxCustomDockableWindow): Integer;
var
  I, J: Integer;
  T: TCubxCustomDockableWindow;
begin
  Result := 0;
  if Row < 0 then Exit;
  for I := 0 to DockList.Count - 1 do
  begin
    T := TCubxCustomDockableWindow(DockList[I]);
    if (T <> ExcludeControl) and (T.FEffectiveDockRow = Row) and
      ToolbarVisibleOnDock(T) then
    begin
      J := T.FLastRowSize;
      if J > Result then
        Result := J;
    end;
  end;
end;

function TCubxDock.GetDesignModeRowOf(const XY: Integer): Integer;
{ Similar to GetRowOf, but is a little different to accommodate design mode
  better }
var
  HighestRowPlus1, R, CurY, CurRowSize: Integer;
  FullSize: Boolean;
begin
  Result := 0;
  HighestRowPlus1 := GetHighestRow(True) + 1;
  CurY := 0;
  for R := 0 to HighestRowPlus1 do
  begin
    Result := R;
    if R = HighestRowPlus1 then Break;
    CurRowSize := GetCurrentRowSize(R, FullSize);
    if CurRowSize = 0 then Continue;
    Inc(CurY, CurRowSize);
    if XY < CurY then
      Break;
  end;
end;

function TCubxDock.GetDockedBorderSize: Integer;
begin
  Result := _DockedBorderSize;  { Reverted, do not scale borders! }
end;

function TCubxDock.GetHighestRow(const HighestEffective: Boolean): Integer;
{ Returns highest used row number, or -1 if no rows are used }
var
  I, J: Integer;
begin
  Result := -1;
  for I := 0 to DockList.Count - 1 do
    with TCubxCustomDockableWindow(DockList[I]) do
    begin
      if HighestEffective then
        J := FEffectiveDockRow
      else
        J := FDockRow;
      if J > Result then
        Result := J;
    end;
end;

procedure TCubxDock.ChangeWidthHeight(const NewWidth, NewHeight: Integer);
{ Same as setting Width/Height directly, but does not lose Align position.
  Specifically, it ensures that a bottom-aligned dock stays above a
  bottom-aligned status bar when the only toolbar on the dock is undocked
  and then redocked. }
begin
  case Align of
    alNone, alTop, alLeft:
      SetBounds(Left, Top, NewWidth, NewHeight);
    alBottom:
      SetBounds(Left, Top - NewHeight + Height, NewWidth, NewHeight);
    alRight:
      SetBounds(Left - NewWidth + Width, Top, NewWidth, NewHeight);
  end;
end;

procedure TCubxDock.AlignControls(AControl: TControl; var Rect: TRect);
begin
  ArrangeToolbars;
end;

function CompareDockRowPos(Item1, Item2: Pointer): Integer;
var
  P1, P2: Integer;
begin
  Result := TCubxCustomDockableWindow(Item1).FDockRow -
    TCubxCustomDockableWindow(Item2).FDockRow;
  if Result = 0 then
  begin
    P1 := TCubxCustomDockableWindow(Item1).FDockPos;
    P2 := TCubxCustomDockableWindow(Item2).FDockPos;
    { NOTE: a negative DockPos means "not positioned yet" (the property
      default is -1). The legacy design sorts these BEFORE the positioned
      toolbars, which contradicts its own "append the DP to the bottom if
      it's being docked by code" intent (see TCubxCustomDockablePanel.SetParent)
      and scrambles the dock order whenever a freshly docked toolbar shares
      a dock with one that already had its DockPos committed (the
      UpdateDPLateralSize -> CubxUpdatePanelDockPos chain commits it on the
      first arrange). The port sorts unpositioned items LAST, so a newly
      docked toolbar always lands after the positioned ones. }
    if (P1 < 0) and (P2 >= 0) then
      Result := 1
    else if (P1 >= 0) and (P2 < 0) then
      Result := -1
    else
      Result := P1 - P2;
  end;
end;

{ Stable insertion sort for the dock lists. NOTE: the legacy design uses
  TList.Sort (an unstable quicksort in both VCL and FPC), so items that
  tie on (DockRow, DockPos) — e.g. several freshly docked panels that all
  still have DockPos = -1 — can come out in arbitrary order. Insertion
  sort keeps the DockList insertion order for ties; dock lists hold a
  handful of items at most, so the O(n^2) cost is irrelevant. }
procedure CubxStableSortDockList(List: TList);
var
  I, J: Integer;
  Item: Pointer;
begin
  for I := 1 to List.Count - 1 do
  begin
    Item := List[I];
    J := I - 1;
    while (J >= 0) and (CompareDockRowPos(List[J], Item) > 0) do
    begin
      List[J + 1] := List[J];
      Dec(J);
    end;
    List[J + 1] := Item;
  end;
end;

procedure CubxSelectNCUpdateRgn(Wnd: HWND; DC: HDC; Rgn: HRGN);
var
  R: TRect;
  NewClipRgn: HRGN;
begin
  if (Rgn <> 0) and (Rgn <> 1) then
  begin
    GetWindowRect(Wnd, R);
    if SelectClipRgn(DC, Rgn) = ERROR then
    begin
      NewClipRgn := CreateRectRgnIndirect(R);
      SelectClipRgn(DC, NewClipRgn);
      DeleteObject(NewClipRgn);
    end;
    OffsetClipRgn(DC, -R.Left, -R.Top);
  end;
end;

procedure TCubxDock.ArrangeToolbars;
type
  TCubxPosDataRec = record
    Row, ActualRow, PrecSpace, FullSize, MinimumSize, Size, Overlap, Pos: Integer;
    ShrinkMode: TCubxShrinkMode;
    NeedArrange: Boolean;
  end;
var
  NewDockList: TList;
  PosData: array of TCubxPosDataRec;

  function IndexOfDraggingToolbar(const List: TList): Integer;
  var
    I: Integer;
  begin
    Result := -1;
    for I := 0 to List.Count - 1 do
      if TCubxCustomDockableWindow(List[I]).FDragMode then
      begin
        Result := I;
        Exit;
      end;
  end;

  function ShiftLeft(const Row, StartIndex, MaxSize: Integer): Integer;
  var
    PixelsOffEdge, I, J: Integer;
  begin
    Result := 0;
    PixelsOffEdge := -MaxSize;
    for I := 0 to StartIndex do
      if PosData[I].Row = Row then
      begin
        Inc(PixelsOffEdge, PosData[I].PrecSpace);
        Inc(PixelsOffEdge, PosData[I].Size);
      end;
    if PixelsOffEdge > 0 then
      for I := StartIndex downto 0 do
        if PosData[I].Row = Row then
        begin
          J := PixelsOffEdge;
          if PosData[I].PrecSpace < J then
            J := PosData[I].PrecSpace;
          Dec(PosData[I].PrecSpace, J);
          Dec(PixelsOffEdge, J);
          Inc(Result, J);
          if PixelsOffEdge = 0 then
            Break;
        end;
  end;

  function GetNextToolbar(const GoForward: Boolean; const Row: Integer;
    const StartIndex: Integer): Integer;
  var
    I: Integer;
  begin
    Result := -1;
    I := StartIndex;
    while True do
    begin
      if GoForward then
      begin
        Inc(I);
        if I >= NewDockList.Count then
          Break;
      end
      else
      begin
        Dec(I);
        if I < 0 then
          Break;
      end;
      if PosData[I].Row = Row then
      begin
        Result := I;
        Break;
      end;
    end;
  end;

var
  LeftRight: Boolean;
  EmptySize, HighestRow, R, CurPos, CurRowPixel, I, J, K, L, ClientW,
    ClientH, MaxSize, TotalSize, PixelsPastMaxSize, Offset, CurRealPos,
    DragIndex, MinRealPos, DragIndexPos, ToolbarsOnRow, CurRowSize: Integer;
  T: TCubxCustomDockableWindow;
  S: TPoint;
  RowIsEmpty: Boolean;
label FoundNextToolbar;
begin
  if (FDisableArrangeToolbars > 0) or (csLoading in ComponentState) then
  begin
    FArrangeToolbarsNeeded := True;
    Exit;
  end;

  NewDockList := nil;
  Inc(FDisableArrangeToolbars);
  try
    LeftRight := Position in PositionLeftOrRight;

    if not HasVisibleToolbars then
    begin
      EmptySize := Ord(FFixAlign);
      if csDesigning in ComponentState then
        EmptySize := 9;
      if not LeftRight then
        ChangeWidthHeight(Width, EmptySize)
      else
        ChangeWidthHeight(EmptySize, Height);
      Exit;
    end;

    ClientW := Width - FNonClientWidth;
    if ClientW < 0 then ClientW := 0;
    ClientH := Height - FNonClientHeight;
    if ClientH < 0 then ClientH := 0;

    { Remove toolbars from DockList & DockVisibleList that are destroying }
    for I := DockList.Count - 1 downto 0 do
    begin
      T := TCubxCustomDockableWindow(DockList[I]);
      if csDestroying in T.ComponentState then
      begin
        DockList.Delete(I);
        DockVisibleList.Remove(T);
      end;
    end;

    { If LimitToOneRow is True, only use the first row }
    if FLimitToOneRow then
      for I := 0 to DockList.Count - 1 do
        with TCubxCustomDockableWindow(DockList[I]) do
          FDockRow := 0;

    { Copy DockList to NewDockList, ordered by DockRow/DockPos }
    NewDockList := TList.Create;
    NewDockList.Count := DockList.Count;
    for I := 0 to NewDockList.Count - 1 do
      NewDockList[I] := DockList[I];
    I := IndexOfDraggingToolbar(NewDockList);
    CubxStableSortDockList(NewDockList);
    DragIndex := IndexOfDraggingToolbar(NewDockList);
    if (I <> -1) and
      TCubxCustomDockableWindow(NewDockList[DragIndex]).FDragSplitting then
    begin
      { When splitting, don't let the dragged toolbar change positions }
      NewDockList.Move(DragIndex, I);
      DragIndex := I;
    end;
    CubxStableSortDockList(DockVisibleList);
    HighestRow := GetHighestRow(False);

    SetLength(PosData, NewDockList.Count);
    for I := 0 to NewDockList.Count - 1 do
    begin
      T := TCubxCustomDockableWindow(NewDockList[I]);
      PosData[I].ActualRow := T.FDockRow;
      if ToolbarVisibleOnDock(T) then
        PosData[I].Row := T.FDockRow
      else
        PosData[I].Row := -1;
      PosData[I].Pos := T.FDockPos;
    end;

    { Ensure FInsertRowBefore/FullSize toolbars have their own row }
    for L := 0 to 1 do
    begin
      R := 0;
      while R <= HighestRow do
      begin
        for I := 0 to NewDockList.Count - 1 do
        begin
          T := TCubxCustomDockableWindow(NewDockList[I]);
          if (PosData[I].ActualRow = R) and
            (((L = 0) and T.FInsertRowBefore and not FLimitToOneRow) or
             ((L = 1) and T.FullSize)) then
            for J := 0 to NewDockList.Count - 1 do
              if (J <> I) and (PosData[J].ActualRow = R) then
              begin
                for K := 0 to NewDockList.Count - 1 do
                  if K <> I then
                  begin
                    if PosData[K].ActualRow >= R then
                      Inc(PosData[K].ActualRow);
                    if PosData[K].Row >= R then
                      Inc(PosData[K].Row);
                  end;
                Inc(HighestRow);
                Break;
              end;
        end;
        Inc(R);
      end;
    end;

    { Remove blank rows }
    R := 0;
    while R <= HighestRow do
    begin
      RowIsEmpty := True;
      for I := 0 to NewDockList.Count - 1 do
        if PosData[I].ActualRow = R then
        begin
          RowIsEmpty := False;
          Break;
        end;
      if RowIsEmpty then
      begin
        for I := 0 to NewDockList.Count - 1 do
        begin
          if PosData[I].ActualRow > R then
            Dec(PosData[I].ActualRow);
          if PosData[I].Row > R then
            Dec(PosData[I].Row);
        end;
        Dec(HighestRow);
      end
      else
        Inc(R);
    end;

    { Calculate positions and sizes of each row }
    R := 0;
    while R <= HighestRow do
    begin
      if not LeftRight then
        MaxSize := ClientW
      else
        MaxSize := ClientH;

      TotalSize := 0;
      ToolbarsOnRow := 0;
      MinRealPos := 0;
      for I := 0 to NewDockList.Count - 1 do
        if PosData[I].Row = R then
        begin
          T := TCubxCustomDockableWindow(NewDockList[I]);
          T.GetBaseSize(S);
          if not LeftRight then
            J := S.X + T.NonClientWidth
          else
            J := S.Y + T.NonClientHeight;
          PosData[I].FullSize := J;
          PosData[I].Size := J;
          PosData[I].ShrinkMode := T.GetShrinkMode;
          PosData[I].MinimumSize := 0;
          T.GetMinShrinkSize(PosData[I].MinimumSize);
          if PosData[I].MinimumSize > PosData[I].FullSize then
            PosData[I].MinimumSize := PosData[I].FullSize;
          if PosData[I].ShrinkMode = tbsmChevron then
            Inc(MinRealPos, PosData[I].MinimumSize)
          else
            Inc(MinRealPos, PosData[I].FullSize);
          if (ToolbarsOnRow > 0) and (MinRealPos > MaxSize) and
            not FLimitToOneRow then
          begin
            for K := I to NewDockList.Count - 1 do
            begin
              if PosData[K].ActualRow >= R then
                Inc(PosData[K].ActualRow);
              if PosData[K].Row >= R then
                Inc(PosData[K].Row);
            end;
            Inc(HighestRow);
            Break;
          end;
          Inc(TotalSize, J);
          Inc(ToolbarsOnRow);
        end;
      PixelsPastMaxSize := TotalSize - MaxSize;

      { Set initial arrangement; don't shrink toolbars yet }
      DragIndexPos := 0;
      CurPos := 0;
      CurRealPos := 0;
      MinRealPos := 0;
      for I := 0 to NewDockList.Count - 1 do
        if PosData[I].Row = R then
        begin
          T := TCubxCustomDockableWindow(NewDockList[I]);
          if (CurPos = 0) and (T.FullSize or T.Stretch) then
            J := 0
          else
            J := T.FDockPos;
          if I = DragIndex then
            DragIndexPos := J;
          if J < MinRealPos then
            J := MinRealPos;
          if J > CurPos then
          begin
            if PixelsPastMaxSize <= 0 then
            begin
              PosData[I].PrecSpace := J - CurPos;
              CurPos := J;
            end
            else
              J := CurPos;
          end
          else
            if J < CurRealPos then
              PosData[I].Overlap := CurRealPos - J;

          Inc(CurPos, PosData[I].Size);
          CurRealPos := J + PosData[I].Size;
          Inc(MinRealPos, PosData[I].MinimumSize);
        end;

      { If not exceeding MaxSize, let the dragged toolbar push others left }
      if (PixelsPastMaxSize < 0) and (DragIndex <> -1) and
        (PosData[DragIndex].Row = R) then
      begin
        I := GetNextToolbar(False, R, DragIndex);
        if I <> -1 then
        begin
          J := ShiftLeft(R, I, DragIndexPos);
          if J > 0 then
          begin
            I := GetNextToolbar(True, R, DragIndex);
            if I <> -1 then
              Inc(PosData[I].PrecSpace, J);
          end;
        end;
      end;

      { Make off-edge toolbars partially visible by shifting preceding ones }
      I := GetNextToolbar(False, R, NewDockList.Count);
      if I <> -1 then
        ShiftLeft(R, I, MaxSize);

      { Shrink toolbars that overlap others }
      if PixelsPastMaxSize > 0 then
      begin
        Offset := 0;
        for I := 0 to NewDockList.Count - 1 do
        begin
          if PosData[I].Row <> R then
            Continue;
          T := TCubxCustomDockableWindow(NewDockList[I]);
          if (ToolbarsOnRow > 1) and T.FDragMode then
            T.FDragCanSplit := True;
          Inc(Offset, PosData[I].Overlap);
          if Offset > PixelsPastMaxSize then
            Offset := PixelsPastMaxSize;
          if Offset > 0 then
            for J := I - 1 downto 0 do
            begin
              if PosData[J].Row <> R then
                Continue;
              if PosData[J].ShrinkMode = tbsmChevron then
                L := Offset
              else
                L := 0;
              K := -(PosData[J].Size - L - PosData[J].MinimumSize);
              if K > 0 then
                Dec(L, K);
              Dec(PosData[J].Size, L);
              Dec(PixelsPastMaxSize, L);
              Dec(Offset, L);
              if (Offset = 0) or (J = DragIndex) then
                Break;
            end;
        end;
      end;

      { Still exceeding? Keep rightmost toolbars at least partially visible }
      if PixelsPastMaxSize > 0 then
        for I := NewDockList.Count - 1 downto 0 do
        begin
          if (PosData[I].Row <> R) or (PosData[I].ShrinkMode = tbsmNone) or
            ((PosData[I].ShrinkMode = tbsmWrap) and (ToolbarsOnRow > 1)) then
            Continue;
          J := PosData[I].Size - PosData[I].MinimumSize;
          if J > 0 then
          begin
            if J > PixelsPastMaxSize then
              J := PixelsPastMaxSize;
            Dec(PosData[I].Size, J);
            Dec(PixelsPastMaxSize, J);
          end;
          if PixelsPastMaxSize = 0 then
            Break;
        end;

      { Set Poses, and adjust size of FullSize & Stretch toolbars }
      CurPos := 0;
      for I := 0 to NewDockList.Count - 1 do
        if PosData[I].Row = R then
        begin
          T := TCubxCustomDockableWindow(NewDockList[I]);
          if T.FullSize or T.Stretch then
          begin
            Inc(PosData[I].Size, PosData[I].PrecSpace);
            PosData[I].PrecSpace := 0;
          end;
          Inc(CurPos, PosData[I].PrecSpace);
          if T.FullSize then
          begin
            if PosData[I].Size < MaxSize then
              PosData[I].Size := MaxSize;
          end
          else if T.Stretch then
          begin
            for J := I + 1 to NewDockList.Count - 1 do
              if PosData[J].Row = R then
              begin
                Inc(PosData[I].Size, PosData[J].PrecSpace);
                PosData[J].PrecSpace := 0;
                goto FoundNextToolbar;
              end;
            if PosData[I].Size < MaxSize - CurPos then
              PosData[I].Size := MaxSize - CurPos;
            FoundNextToolbar:
          end;
          PosData[I].Pos := CurPos;
          Inc(CurPos, PosData[I].Size);
        end;

      Inc(R);
    end;

    for I := 0 to NewDockList.Count - 1 do
    begin
      T := TCubxCustomDockableWindow(NewDockList[I]);
      T.FEffectiveDockRow := PosData[I].ActualRow;
      T.FEffectiveDockPos := PosData[I].Pos;
      if FCommitNewPositions then
      begin
        T.FDockRow := T.FEffectiveDockRow;
        T.FDockPos := T.FEffectiveDockPos;
        DockList[I] := NewDockList[I];
      end;
    end;

    { Now actually move the toolbars }
    CurRowPixel := 0;
    for R := 0 to HighestRow do
    begin
      CurRowSize := -1;
      for I := 0 to NewDockList.Count - 1 do
        if PosData[I].Row = R then
        begin
          T := TCubxCustomDockableWindow(NewDockList[I]);
          K := T.FCurrentSize;
          T.FCurrentSize := PosData[I].Size;
          if PosData[I].Size >= PosData[I].FullSize then
            T.FCurrentSize := 0;
          if (PosData[I].ShrinkMode <> tbsmNone) and (T.FCurrentSize <> K) then
          begin
            S := T.DoArrange(False, CubxGetDockTypeOf(Self, False), False, Self);
            PosData[I].NeedArrange := True;
          end
          else
          begin
            if (PosData[I].ShrinkMode = tbsmWrap) and
              (PosData[I].Size < PosData[I].FullSize) then
            begin
              S.X := T.Width - T.NonClientWidth;
              S.Y := T.Height - T.NonClientHeight;
            end
            else
              T.GetBaseSize(S);
          end;
          if not LeftRight then
            K := S.Y
          else
            K := S.X;
          T.FLastRowSize := K;
          if K > CurRowSize then
            CurRowSize := K;
        end;
      if CurRowSize <> -1 then
        Inc(CurRowSize, 2 * DockedBorderSize)
      else
        CurRowSize := 0;
      for I := 0 to NewDockList.Count - 1 do
        if PosData[I].Row = R then
        begin
          T := TCubxCustomDockableWindow(NewDockList[I]);
          Inc(T.FUpdatingBounds);
          try
            K := T.FCurrentSize;
            if PosData[I].NeedArrange then
              T.FArrangeNeeded := True;
            if not LeftRight then
              T.SetBounds(PosData[I].Pos, CurRowPixel, PosData[I].Size,
                CurRowSize)
            else
              T.SetBounds(CurRowPixel, PosData[I].Pos, CurRowSize,
                PosData[I].Size);
            if T.FArrangeNeeded then
              T.Arrange;
            T.FCurrentSize := K;
          finally
            Dec(T.FUpdatingBounds);
          end;
        end;
      Inc(CurRowPixel, CurRowSize);
    end;

    { Set the size of the dock }
    if not LeftRight then
      ChangeWidthHeight(Width, CurRowPixel + FNonClientHeight)
    else
      ChangeWidthHeight(CurRowPixel + FNonClientWidth, Height);
  finally
    Dec(FDisableArrangeToolbars);
    FArrangeToolbarsNeeded := False;
    FCommitNewPositions := False;
    NewDockList.Free;
  end;
end;

procedure TCubxDock.CommitPositions;
{ Copies docked toolbars' EffectiveDockRow/EffectiveDockPos into DockRow/DockPos.
  Note: this does not reorder DockList like ArrangeToolbars does when
  FCommitNewPositions=True. }
var
  I: Integer;
  T: TCubxCustomDockableWindow;
begin
  for I := 0 to DockVisibleList.Count - 1 do
  begin
    T := TCubxCustomDockableWindow(DockVisibleList[I]);
    T.FDockRow := T.FEffectiveDockRow;
    T.FDockPos := T.FEffectiveDockPos;
  end;
end;

procedure TCubxDock.ChangeDockList(const Insert: Boolean;
  const Bar: TCubxCustomDockableWindow);
{ Inserts or removes Bar from DockList }
var
  I: Integer;
begin
  I := DockList.IndexOf(Bar);
  if Insert then
  begin
    if I = -1 then
    begin
      Bar.FreeNotification(Self);
      DockList.Add(Bar);
    end;
  end
  else
    if I <> -1 then
      DockList.Delete(I);
  ToolbarVisibilityChanged(Bar, False);
end;

procedure TCubxDock.ChangeScale(M, D: Integer);
begin
  BeginUpdate;
  try
    inherited ChangeScale(M, D);
  finally
    EndUpdate;
  end;
end;

procedure TCubxDock.ToolbarVisibilityChanged(
  const Bar: TCubxCustomDockableWindow; const ForceRemove: Boolean);
var
  Modified, VisibleOnDock: Boolean;
  I: Integer;
begin
  Modified := False;
  I := DockVisibleList.IndexOf(Bar);
  VisibleOnDock := not ForceRemove and ToolbarVisibleOnDock(Bar);
  if VisibleOnDock then
  begin
    if I = -1 then
    begin
      DockVisibleList.Add(Bar);
      Modified := True;
    end;
  end
  else
    if I <> -1 then
    begin
      DockVisibleList.Remove(Bar);
      Modified := True;
    end;

  if Modified then
  begin
    ArrangeToolbars;
    if Assigned(FOnInsertRemoveBar) then
      FOnInsertRemoveBar(Self, VisibleOnDock, Bar);
  end;
end;

procedure TCubxDock.Loaded;
begin
  inherited Loaded;
  { Rearranging is disabled while loading, so now that it's loaded, rearrange }
  ArrangeToolbars;
end;

procedure TCubxDock.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation = opRemove then
    if AComponent = FBackground then
      Background := nil
    else if AComponent is TCubxCustomDockableWindow then
    begin
      DockList.Remove(AComponent);
      DockVisibleList.Remove(AComponent);
    end;
end;

procedure TCubxDock.WMEraseBkgnd(var Message: TLMEraseBkgnd);
var
  R, R2: TRect;
  P1, P2, P: TPoint;
  SaveIndex: Integer;
  DC: HDC;
begin
  { Draw the Background if there is one, otherwise use default erasing }
  if UsingBackground then
  begin
    DC := Message.DC;
    R := ClientRect;
    R2 := R;
    { Make up for nonclient area }
    P.X := 0;
    P.Y := 0;
    P1 := ClientToScreen(P);
    P.X := BoundsRect.Left;
    P.Y := BoundsRect.Top;
    P2 := Parent.ClientToScreen(P);
    Dec(R2.Left, Left + (P1.X - P2.X));
    Dec(R2.Top, Top + (P1.Y - P2.Y));
    SaveIndex := SaveDC(DC);
    IntersectClipRect(DC, R.Left, R.Top, R.Right, R.Bottom);
    DrawBackground(DC, R2);
    RestoreDC(DC, SaveIndex);
    Message.Result := 1;
  end
  else
    Message.Result := 0;
end;

procedure TCubxDock.Paint;
var
  R: TRect;
begin
  inherited Paint;
  { Draw dotted border in design mode }
  if csDesigning in ComponentState then
  begin
    R := ClientRect;
    with Canvas do
    begin
      Pen.Style := psDot;
      Pen.Color := clBtnShadow;
      Brush.Style := bsClear;
      Rectangle(R.Left, R.Top, R.Right, R.Bottom);
      Pen.Style := psSolid;
    end;
  end;
end;

procedure TCubxDock.WMMove(var Message: TLMMove);
begin
  inherited WMMove(Message);
  if UsingBackground then
    InvalidateBackgrounds;
end;

procedure TCubxDock.WMNCCalcSize(var Message: TLMessage);
  procedure ApplyToRect(var R: TRect);
  begin
    if blTop in BoundLines then Inc(R.Top);
    if blBottom in BoundLines then Dec(R.Bottom);
    if blLeft in BoundLines then Inc(R.Left);
    if blRight in BoundLines then Dec(R.Right);
  end;
var
  P: PNCCalcSizeParams;
begin
  { non-client size is stored in FNonClientWidth & FNonClientHeight.
    This handler is reached through the NC subclass (LCL never routes
    WM_NCCALCSIZE itself). wParam=0 sends are queries whose lParam is a
    POINT* - leave those alone. Run the system's default calculation
    first, then adjust. }
  Message.Result := 0;
  if Message.WParam <> 0 then
  begin
    P := PNCCalcSizeParams(Message.LParam);
    if P <> nil then
    begin
      Windows.DefWindowProc(WindowHandle, WM_NCCALCSIZE, 1,
        Message.LParam);
      ApplyToRect(P^.rgrc[0]);
      Message.Result := 1;
    end;
  end;
end;

procedure TCubxDock.DrawNCArea(const DrawToDC: Boolean; const ADC: HDC;
  const Clip: HRGN);
  procedure DrawLine(const DC: HDC; const X1, Y1, X2, Y2: Integer);
  begin
    MoveToEx(DC, X1, Y1, nil);
    LineTo(DC, X2, Y2);
  end;
var
  RW, R, R2, RC: TRect;
  DC: HDC;
  HighlightPen, ShadowPen, SavePen: HPEN;
  FillBrush: HBRUSH;
begin
  GetWindowRect(Handle, RW);
  R := RW;
  Types.OffsetRect(R, -R.Left, -R.Top);

  if not DrawToDC then
    DC := GetWindowDC(Handle)
  else
    DC := ADC;
  try
    { Use update region }
    if not DrawToDC then
      CubxSelectNCUpdateRgn(Handle, DC, Clip);

    { Draw BoundLines }
    R2 := R;
    if (BoundLines <> []) and
      ((csDesigning in ComponentState) or HasVisibleToolbars) then
    begin
      HighlightPen := CreatePen(PS_SOLID, 1, GetSysColor(COLOR_BTNHIGHLIGHT));
      ShadowPen := CreatePen(PS_SOLID, 1, GetSysColor(COLOR_BTNSHADOW));
      SavePen := SelectObject(DC, ShadowPen);
      if blTop in BoundLines then
      begin
        DrawLine(DC, R.Left, R.Top, R.Right, R.Top);
        Inc(R2.Top);
      end;
      if blLeft in BoundLines then
      begin
        DrawLine(DC, R.Left, R.Top, R.Left, R.Bottom);
        Inc(R2.Left);
      end;
      SelectObject(DC, HighlightPen);
      if blBottom in BoundLines then
      begin
        DrawLine(DC, R.Left, R.Bottom - 1, R.Right, R.Bottom - 1);
        Dec(R2.Bottom);
      end;
      if blRight in BoundLines then
      begin
        DrawLine(DC, R.Right - 1, R.Top, R.Right - 1, R.Bottom);
        Dec(R2.Right);
      end;
      SelectObject(DC, SavePen);
      DeleteObject(ShadowPen);
      DeleteObject(HighlightPen);
    end;
    Windows.GetClientRect(Handle, RC);
    if IsRectEmpty(RC) then
    begin
      FillBrush := CreateSolidBrush(ColorToRGB(Color));
      FillRect(DC, R2, FillBrush);
      DeleteObject(FillBrush);
    end
    else
    begin
      MapWindowPoints(Handle, 0, LPPOINT(@RC), 2);
      Types.OffsetRect(RC, -RW.Left, -RW.Top);
      { Skip FillRect when nothing would be left after ExcludeClipRect }
      if not EqualRect(RC, R2) then
      begin
        ExcludeClipRect(DC, RC.Left, RC.Top, RC.Right, RC.Bottom);
        FillBrush := CreateSolidBrush(ColorToRGB(Color));
        FillRect(DC, R2, FillBrush);
        DeleteObject(FillBrush);
      end;
    end;
  finally
    if not DrawToDC then
      ReleaseDC(Handle, DC);
  end;
end;

procedure TCubxDock.WMNCPaint(var Message: TLMessage);
begin
  DrawNCArea(False, 0, HRGN(Message.WParam));
end;

procedure TCubxDock.WMPrint(var Message: TLMessage);
begin
  { Full WM_PRINT support is deferred: printing a dock surface is a secondary
    feature, and the legacy design's print helper relies on MoveWindowOrg, which
    FPC's Windows unit does not declare. }
  Message.Result := 0;
end;

procedure TCubxDock.WMPrintClient(var Message: TLMessage);
begin
  { See WMPrint - deferred. }
  Message.Result := 0;
end;

procedure TCubxDock.RelayMsgToFloatingBars(var Message: TLMessage);
var
  I: Integer;
  T: TCubxCustomDockableWindow;
begin
  for I := 0 to DockList.Count - 1 do
  begin
    T := TCubxCustomDockableWindow(DockList[I]);
    { Be careful relaying WM_SYSCOMMAND: only to controls with special
      handling (csMenuEvents), else the default handling recurses. }
    if ((Message.Msg <> WM_SYSCOMMAND) or (csMenuEvents in T.ControlStyle)) and
      T.Floating and T.CanFocus then
    begin
      Message.Result := T.Perform(Message.Msg, Message.WParam, Message.LParam);
      if Message.Result <> 0 then
        Exit;
    end;
  end;
end;

procedure TCubxDock.WMSysCommand(var Message: TLMessage);
begin
  { Relay WM_SYSCOMMAND to floating toolbars formerly docked, so items on
    floating menu bars can be accessed with Alt. }
  if (Word(Message.WParam) and $FFF0) = SC_KEYMENU then
    RelayMsgToFloatingBars(Message);
end;

{ TCubxDock - property access methods }

procedure TCubxDock.SetAllowDrag(Value: Boolean);
var
  I: Integer;
begin
  if FAllowDrag <> Value then
  begin
    FAllowDrag := Value;
    for I := 0 to ControlCount - 1 do
      if Controls[I] is TCubxCustomDockableWindow then
        CubxRecalcNCArea(TCubxCustomDockableWindow(Controls[I]));
  end;
end;

function TCubxDock.UsingBackground: Boolean;
begin
  Result := Assigned(FBackground) and FBackground.UsingBackground;
end;

procedure TCubxDock.DrawBackground(DC: HDC; const DrawRect: TRect);
begin
  if Assigned(FBackground) then
    FBackground.Draw(DC, DrawRect);
end;

procedure TCubxDock.InvalidateBackgrounds;
{ Called after background is changed }
var
  I: Integer;
  T: TCubxCustomDockableWindow;
begin
  Invalidate;
  { Synchronize child toolbars also }
  for I := 0 to DockList.Count - 1 do
  begin
    T := TCubxCustomDockableWindow(DockList[I]);
    if ToolbarVisibleOnDock(T) then
      CubxInvalidateAll(T);
  end;
end;

procedure TCubxDock.SetBackground(Value: TCubxBasicBackground);
begin
  if FBackground <> Value then
  begin
    if Assigned(FBackground) then
      FBackground.UnregisterChanges(@BackgroundChanged);
    FBackground := Value;
    if Assigned(Value) then
    begin
      Value.FreeNotification(Self);
      Value.RegisterChanges(@BackgroundChanged);
    end;
    InvalidateBackgrounds;
  end;
end;

procedure TCubxDock.BackgroundChanged(Sender: TObject);
begin
  InvalidateBackgrounds;
end;

procedure TCubxDock.SetBackgroundOnToolbars(Value: Boolean);
begin
  if FBkgOnToolbars <> Value then
  begin
    FBkgOnToolbars := Value;
    InvalidateBackgrounds;
  end;
end;

procedure TCubxDock.SetBoundLines(Value: TCubxDockBoundLines);
var
  X, Y: Integer;
  B: TCubxDockBoundLines;
begin
  if FBoundLines <> Value then
  begin
    FBoundLines := Value;
    X := 0;
    Y := 0;
    B := BoundLines;  { optimization }
    if blTop in B then Inc(Y);
    if blBottom in B then Inc(Y);
    if blLeft in B then Inc(X);
    if blRight in B then Inc(X);
    FNonClientWidth := X;
    FNonClientHeight := Y;
    CubxRecalcNCArea(Self);
  end;
end;

procedure TCubxDock.SetFixAlign(Value: Boolean);
begin
  if FFixAlign <> Value then
  begin
    FFixAlign := Value;
    ArrangeToolbars;
  end;
end;

procedure TCubxDock.SetPosition(Value: TCubxDockPosition);
begin
  if (FPosition <> Value) and (ControlCount <> 0) then
    raise ECubxDockError.Create(SDockCannotChangePosition);
  FPosition := Value;
  case Position of
    dpTop: Align := alTop;
    dpBottom: Align := alBottom;
    dpLeft: Align := alLeft;
    dpRight: Align := alRight;
  end;
end;

function TCubxDock.GetToolbarCount: Integer;
begin
  Result := DockVisibleList.Count;
end;

function TCubxDock.GetToolbars(Index: Integer): TCubxCustomDockableWindow;
begin
  Result := TCubxCustomDockableWindow(DockVisibleList[Index]);
end;


{ TCubxFloatingWindowParent }

procedure TCubxFloatingWindowParent.CreateParams(
  var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  { Note: LCL's win32 widgetset recomputes a form's border styles from
    BorderStyle/BorderIcons during window creation (CalcFormWindowFlags),
    discarding these values - TCubxFloatingWindowParent.CreateWnd restores
    the intended styles with SetWindowLongPtr afterwards. }
  with Params do
  begin
    { WS_THICKFRAME/WS_BORDER ensure sizing grips show for child controls with
      scrollbars; the frame itself is not drawn by Windows - DrawNCArea draws
      the border. }
    if not (csDesigning in ComponentState) then
      Style := WS_POPUP or WS_DLGFRAME
    else
      Style := Style or WS_BORDER or WS_THICKFRAME;
    { WS_EX_TOOLWINDOW: no taskbar button when FloatingMode=fmOnTopOfAllForms }
    ExStyle := WS_EX_TOOLWINDOW;
  end;
end;

procedure TCubxFloatingWindowParent.CreateWnd;
const
  { Border-related styles LCL's widgetset recomputes from BorderStyle/
    BorderIcons (CalcFormWindowFlags in the win32 widgetset's form-creation
    code), discarding whatever CreateParams set. }
  ReplacedStyles = WS_BORDER or WS_CAPTION or WS_THICKFRAME or
    WS_MINIMIZEBOX or WS_MAXIMIZEBOX or WS_SYSMENU;
var
  S, E: DWORD;
begin
  inherited CreateWnd;
  if HandleAllocated then
  begin
    { The legacy design window is a WS_POPUP|WS_DLGFRAME tool window whose frame
      is drawn entirely by DrawNCArea; LCL's form machinery would otherwise
      give it a system caption (bsToolWindow). Restore the intended styles
      after creation and apply them. }
    S := GetWindowLongPtr(Handle, GWL_STYLE);
    S := (S and not ReplacedStyles) or WS_POPUP or WS_DLGFRAME;
    SetWindowLongPtr(Handle, GWL_STYLE, S);
    E := GetWindowLongPtr(Handle, GWL_EXSTYLE);
    E := (E and not WS_EX_CONTEXTHELP) or WS_EX_TOOLWINDOW;
    SetWindowLongPtr(Handle, GWL_EXSTYLE, E);
    SetWindowPos(Handle, 0, 0, 0, 0, 0, SWP_FRAMECHANGED or SWP_NOACTIVATE or
      SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER);
  end;
  { Intercept the NC messages the LCL widgetset drops (see CubxNCWndProc),
    then force an NC recalc: the creation-time WM_NCCALCSIZE already ran
    (before the subclass was installed), so the caption/border carve must
    be redone. }
  if HandleAllocated then
  begin
    CubxNCInstall(WindowHandle, Self, ncmFloating);
    CubxRecalcNCArea(Self);
  end;
end;

procedure TCubxFloatingWindowParent.DestroyHandle;
begin
  CubxNCUninstall(WindowHandle);
  inherited DestroyHandle;
end;

procedure TCubxFloatingWindowParent.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FParentForm) then
    FParentForm := nil;
end;

procedure TCubxFloatingWindowParent.AlignControls(AControl: TControl;
  var Rect: TRect);
begin
  { ignore Align setting of the child toolbar }
end;

procedure TCubxFloatingWindowParent.WMGetMinMaxInfo(
  var Message: TLMessage);
var
  MI: PMINMAXINFO;
begin
  { No inherited call: no LCL ancestor declares a WM_GETMINMAXINFO handler.
    (The win32 widgetset serves forms' WM_GETMINMAXINFO internally; this
    handler is kept for structural fidelity and future hook-based dispatch.) }
  { The window uses WS_THICKFRAME (not for its usual purpose), so it must
    process WM_GETMINMAXINFO to remove the default min/max size limits. }
  MI := PMINMAXINFO(Message.LParam);
  if MI <> nil then
  begin
    MI^.ptMinTrackSize.X := 1;
    MI^.ptMinTrackSize.Y := 1;
    MI^.ptMaxTrackSize.X := High(Smallint);
    MI^.ptMaxTrackSize.Y := High(Smallint);
  end;
end;

procedure TCubxFloatingWindowParent.CMShowingChanged(
  var Message: TLMessage);
const
  ShowFlags: array[Boolean] of UINT = (
    SWP_NOSIZE or SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE or SWP_HIDEWINDOW,
    SWP_NOSIZE or SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE or SWP_SHOWWINDOW);
begin
  { Override the form's CM_SHOWINGCHANGED so the form isn't activated when
    Visible is set to True. }
  SetWindowPos(WindowHandle, 0, 0, 0, 0, 0,
    ShowFlags[Showing and FShouldShow]);
end;

procedure TCubxFloatingWindowParent.CMTextChanged(
  var Message: TLMessage);
begin
  inherited;
  RedrawNCArea([twrdCaption]);
end;

function TCubxFloatingWindowParent.GetCaptionRect(
  const AdjustForBorder, MinusCloseButton: Boolean): TRect;
var
  P: TPoint;
begin
  Result := CubxRect(0, 0, ClientWidth, GetSmallCaptionHeight - 1);
  if MinusCloseButton then
    Dec(Result.Right, Result.Bottom);
  if AdjustForBorder then
  begin
    P := FDockableWindow.GetFloatingBorderSize;
    Types.OffsetRect(Result, P.X, P.Y);
  end;
end;

function TCubxFloatingWindowParent.GetCloseButtonRect(
  const AdjustForBorder: Boolean): TRect;
begin
  Result := GetCaptionRect(AdjustForBorder, False);
  Result.Left := Result.Right - (GetSmallCaptionHeight - 1);
end;

function TCubxFloatingWindowParent.GetSmallCaptionHeight: Integer;
begin
  Result := GetSystemMetrics(SM_CYSMCAPTION);
end;

procedure TCubxFloatingWindowParent.WMNCCalcSize(
  var Message: TLMessage);
  procedure ApplyToRect(var R: TRect);
  var
    TL, BR: TPoint;
  begin
    FDockableWindow.GetFloatingNCArea(TL, BR);
    Inc(R.Left, TL.X);
    Inc(R.Top, TL.Y);
    Dec(R.Right, BR.X);
    Dec(R.Bottom, BR.Y);
  end;
var
  P: PNCCalcSizeParams;
begin
  { Doesn't call inherited since it overrides the normal NC sizes. Reached
    through the NC subclass (LCL never routes WM_NCCALCSIZE itself);
    wParam=0 sends are queries whose lParam is a POINT* - leave them alone.

    Do NOT run DefWindowProc on the incoming params first: for this
    top-level WS_DLGFRAME window the system default would inset rgrc[0]
    by the frame, and the carve below would apply on top of that inset
    (double carve - the window's frame is fully replaced by the custom
    NC painting, not added to). The carve is applied to the full window
    rect as delivered. }
  Message.Result := 0;
  if Message.WParam <> 0 then
  begin
    P := PNCCalcSizeParams(Message.LParam);
    if P <> nil then
    begin
      ApplyToRect(P^.rgrc[0]);
      Message.Result := 1;
    end;
  end;
end;

procedure TCubxFloatingWindowParent.WMNCPaint(var Message: TLMessage);
begin
  { Don't call inherited because it overrides the default NC painting }
  DrawNCArea(False, 0, HRGN(Message.WParam), twrdAll);
end;

procedure TCubxFloatingWindowParent.WMPrint(var Message: TLMessage);
begin
  { Full WM_PRINT support is deferred (see TCubxDock.WMPrint). }
  Message.Result := 0;
end;

procedure TCubxFloatingWindowParent.WMPrintClient(
  var Message: TLMessage);
begin
  { See WMPrint - deferred. }
  Message.Result := 0;
end;

procedure TCubxFloatingWindowParent.WMNCHitTest(
  var Message: TLMessage);
var
  P, Origin: TPoint;
  R: TRect;
  BorderSize: TPoint;
  C: Integer;
  TL, BR: TPoint;
begin
  { No inherited call: LCL's TCustomForm declares WMNCHitTest but its
    implementation is not part of the shipped sources, so the default hit
    code can't be relied on. The legacy design used VCL's inherited default
    ("Result <> HTCLIENT" = non-client point); the client-area test is done
    here instead, against the NC-area carve. }
  P.X := SmallInt(Message.LParam and $FFFF);
  P.Y := SmallInt((Message.LParam shr 16) and $FFFF);
  GetWindowRect(Handle, R);
  Origin.X := R.Left;
  Origin.Y := R.Top;
  Dec(P.X, Origin.X);
  Dec(P.Y, Origin.Y);
  FDockableWindow.GetFloatingNCArea(TL, BR);
  if (P.X >= TL.X) and (P.X < Width - BR.X) and
    (P.Y >= TL.Y) and (P.Y < Height - BR.Y) then
    Message.Result := HTCLIENT
  else
  begin
    Message.Result := HTNOWHERE;
    if FDockableWindow.ShowCaption and
      PtInRect(GetCaptionRect(True, False), P) then
    begin
      if FDockableWindow.FCloseButton and
        PtInRect(GetCloseButtonRect(True), P) then
        Message.Result := CUBX_HT_CUBXDOCK_CLOSE
      else
        Message.Result := CUBX_HT_CUBXDOCK_CAPTION;
    end
    else if FDockableWindow.Resizable then
    begin
      BorderSize := FDockableWindow.GetFloatingBorderSize;
      if not (tbdsResizeEightCorner in FDockableWindow.FDockableWindowStyles) then
      begin
        if (P.Y >= 0) and (P.Y < BorderSize.Y) then Message.Result := HTTOP else
        if (P.Y < Height) and (P.Y >= Height - BorderSize.Y - 1) then
          Message.Result := HTBOTTOM else
        if (P.X >= 0) and (P.X < BorderSize.X) then Message.Result := HTLEFT else
        if (P.X < Width) and (P.X >= Width - BorderSize.X - 1) then
          Message.Result := HTRIGHT;
      end
      else
      begin
        C := BorderSize.X + (GetSmallCaptionHeight - 1);
        if (P.X >= 0) and (P.X < BorderSize.X) then
        begin
          Message.Result := HTLEFT;
          if P.Y < C then Message.Result := HTTOPLEFT else
          if P.Y >= Height - C then Message.Result := HTBOTTOMLEFT;
        end
        else if (P.X < Width) and (P.X >= Width - BorderSize.X - 1) then
        begin
          Message.Result := HTRIGHT;
          if P.Y < C then Message.Result := HTTOPRIGHT else
          if P.Y >= Height - C then Message.Result := HTBOTTOMRIGHT;
        end
        else if (P.Y >= 0) and (P.Y < BorderSize.Y) then
        begin
          Message.Result := HTTOP;
          if P.X < C then Message.Result := HTTOPLEFT else
          if P.X >= Width - C then Message.Result := HTTOPRIGHT;
        end
        else if (P.Y < Height) and (P.Y >= Height - BorderSize.Y - 1) then
        begin
          Message.Result := HTBOTTOM;
          if P.X < C then Message.Result := HTBOTTOMLEFT else
          if P.X >= Width - C then Message.Result := HTBOTTOMRIGHT;
        end;
      end;
    end;
  end;
end;

procedure TCubxFloatingWindowParent.SetCloseButtonState(Pushed: Boolean);
begin
  if FCloseButtonDown <> Pushed then
  begin
    FCloseButtonDown := Pushed;
    RedrawNCArea([twrdCloseButton]);
  end;
end;

procedure TCubxFloatingWindowParent.WMNCLButtonDown(
  var Message: TLMessage);
var
  P: TPoint;
  R, BR: TRect;
  HitTest: Integer;
  XC, YC: Smallint;
begin
  HitTest := Integer(Message.WParam);
  XC := SmallInt(Message.LParam and $FFFF);
  YC := SmallInt((Message.LParam shr 16) and $FFFF);
  case HitTest of
    CUBX_HT_CUBXDOCK_CAPTION:
      begin
        P.X := XC;
        P.Y := YC;
        P := FDockableWindow.ScreenToClient(P);
        FDockableWindow.BeginMoving(P.X, P.Y);
      end;
    HTLEFT..HTBOTTOMRIGHT:
      if FDockableWindow.Resizable then
        FDockableWindow.BeginSizing(TCubxSizeHandle(HitTest - HTLEFT));
    CUBX_HT_CUBXDOCK_CLOSE:
      begin
        GetWindowRect(Handle, R);
        BR := GetCloseButtonRect(True);
        Types.OffsetRect(BR, R.Left, R.Top);
        if CubxCloseButtonLoop(Handle, BR, @SetCloseButtonState) then
          FDockableWindow.Close;
      end;
  end;
  { No inherited call: no LCL ancestor declares a WM_NCLBUTTONDOWN handler
    (and the win32 widgetset deliberately does not route it to controls). }
end;

procedure TCubxFloatingWindowParent.WMNCLButtonDblClk(
  var Message: TLMessage);
begin
  if Integer(Message.WParam) = CUBX_HT_CUBXDOCK_CAPTION then
    FDockableWindow.DoubleClick;
end;

procedure TCubxFloatingWindowParent.WMNCRButtonUp(
  var Message: TLMessage);
begin
  FDockableWindow.ShowNCContextMenu(
    SmallInt(Message.LParam and $FFFF),
    SmallInt((Message.LParam shr 16) and $FFFF));
end;

procedure TCubxFloatingWindowParent.WMClose(var Message: TLMessage);
var
  MDIParentForm: TCubxCustomForm;
begin
  { A floating toolbar does not close when its close button is clicked (that
    goes through WMNCLButtonDown), but a close request such as Alt+F4 should
    be relayed to the parent form rather than destroy the floating window. }
  MDIParentForm := CubxGetMDIParent(
    CubxGetToolWindowParentForm(FDockableWindow));
  if Assigned(MDIParentForm) and MDIParentForm.HandleAllocated then
    SendMessage(MDIParentForm.Handle, WM_CLOSE, 0, 0);
end;

procedure TCubxFloatingWindowParent.WMActivate(var Message: TLMessage);
var
  { Locals avoid the class's ParentForm property and TCustomForm.Active
    (FPC forbids locals shadowing members). }
  ParentFrm: TCubxCustomForm;
  ActiveFlag: Word;
  ActiveWindow: HWND;
begin
  { No inherited call: LCL's TCustomForm.WMActivate takes a TLMActivate,
    which is layout-incompatible with the TLMessage view used here, and this
    override intentionally replaces the form's activation logic (as does the
    legacy design). }
  if csDesigning in ComponentState then
  begin
    Exit;
  end;

  ActiveFlag := Word(Message.WParam);
  ActiveWindow := HWND(Message.LParam);

  ParentFrm := CubxGetMDIParent(
    CubxGetToolWindowParentForm(FDockableWindow));

  if Assigned(ParentFrm) and ParentFrm.HandleAllocated then
    SendMessage(ParentFrm.Handle, WM_NCACTIVATE,
      Ord(ActiveFlag <> WA_INACTIVE), 0);

  if ActiveFlag <> WA_INACTIVE then
  begin
    if not IsWindowVisible(Handle) then
      { Find and activate a window besides this toolbar }
      SetActiveWindow(CubxFindTopLevelWindow(Handle))
    else
      if Assigned(ParentFrm) and ParentFrm.HandleAllocated and
        (ActiveWindow <> ParentFrm.Handle) then
        SetActiveWindow(ParentFrm.Handle);
  end;
end;

procedure TCubxFloatingWindowParent.WMMouseActivate(
  var Message: TLMessage);
var
  { Local avoids the class's ParentForm property (FPC: no member shadowing). }
  ParentFrm, MDIParentForm: TCubxCustomForm;
begin
  { No inherited call: no LCL ancestor declares a WM_MOUSEACTIVATE handler
    (and the win32 widgetset does not route it to controls/forms at all). }
  if csDesigning in ComponentState then
  begin
    Exit;
  end;

  { Prevent the toolbar from activating when clicked, so it doesn't take focus
    away from the window that had it. }
  Message.Result := MA_NOACTIVATE;

  SetWindowPos(Handle, HWND_TOP, 0, 0, 0, 0,
    SWP_NOACTIVATE or SWP_NOMOVE or SWP_NOSIZE);

  { Since MA_NOACTIVATE is returned, activate the form instead. }
  ParentFrm := CubxGetToolWindowParentForm(FDockableWindow);
  MDIParentForm := CubxGetMDIParent(ParentFrm);
  if (FDockableWindow.FFloatingMode = fmOnTopOfParentForm) and
    FDockableWindow.FActivateParent and
    Assigned(MDIParentForm) and (GetActiveWindow <> Handle) then
  begin
    if MDIParentForm.HandleAllocated then
      SetActiveWindow(MDIParentForm.Handle);
    if (MDIParentForm <> ParentFrm) and ParentFrm.HandleAllocated then
      BringWindowToTop(ParentFrm.Handle);
  end;
end;

procedure TCubxFloatingWindowParent.WMMove(var Message: TLMMove);
begin
  inherited WMMove(Message);
  FDockableWindow.Moved;
end;

procedure TCubxFloatingWindowParent.DrawNCArea(const DrawToDC: Boolean;
  const ADC: HDC; const Clip: HRGN; RedrawWhat: TCubxToolWindowNCRedrawWhat);
{ Redraws all the non-client area (border, title bar, close button) of the
  floating toolbar. }
const
  BorderColors: array[Boolean] of Integer =
    (COLOR_ACTIVEBORDER, COLOR_INACTIVEBORDER);
  CaptionBkColors: array[Boolean] of Integer =
    (COLOR_ACTIVECAPTION, COLOR_INACTIVECAPTION);
  CloseButtonState: array[Boolean] of UINT = (0, DFCS_PUSHED);
var
  DC: HDC;
  R, R2: TRect;
  SavePen: HPEN;
  SaveIndex: Integer;
  S: TPoint;
  Flags: UINT;
begin
  if not HandleAllocated then Exit;

  if not DrawToDC then
    DC := GetWindowDC(Handle)
  else
    DC := ADC;
  try
    if not DrawToDC then
      CubxSelectNCUpdateRgn(Handle, DC, Clip);

    { Work around a clipping bug: IntersectClipRect to the window rect first }
    GetWindowRect(Handle, R);
    Types.OffsetRect(R, -R.Left, -R.Top);
    IntersectClipRect(DC, R.Left, R.Top, R.Right, R.Bottom);

    { Border }
    if twrdBorder in RedrawWhat then
    begin
      GetWindowRect(Handle, R);
      Types.OffsetRect(R, -R.Left, -R.Top);
      R2 := R;
      DrawEdge(DC, R, EDGE_RAISED, BF_RECT or BF_ADJUST);
      S := FDockableWindow.GetFloatingBorderSize;
      InflateRect(R2, -(S.X - 1), -(S.Y - 1));
      FrameRect(DC, R2, GetSysColorBrush(COLOR_BTNFACE));
      SaveIndex := SaveDC(DC);
      ExcludeClipRect(DC, R2.Left, R2.Top, R2.Right, R2.Bottom);
      FillRect(DC, R,
        GetSysColorBrush(BorderColors[FDockableWindow.FInactiveCaption]));
      RestoreDC(DC, SaveIndex);
    end;

    if FDockableWindow.ShowCaption then
    begin
      if (twrdCaption in RedrawWhat) and FDockableWindow.FCloseButton and
        (twrdCloseButton in RedrawWhat) then
        SaveIndex := SaveDC(DC)
      else
        SaveIndex := 0;
      try
        if SaveIndex <> 0 then
          with GetCloseButtonRect(True) do
            ExcludeClipRect(DC, Left, Top, Right, Bottom);

        { Caption. The legacy design used a custom routine to work around a
          Vista-era DrawCaption text-positioning bug; the OS DrawCaption is
          used here and can be revisited if that bug surfaces. }
        if twrdCaption in RedrawWhat then
        begin
          R := GetCaptionRect(True, FDockableWindow.FCloseButton);
          Flags := DC_SMALLCAP or DC_TEXT;
          if not FDockableWindow.FInactiveCaption then
            Flags := Flags or DC_ACTIVE;
          DrawCaption(Handle, DC, R, Flags);

          { Line below caption }
          R := GetCaptionRect(True, False);
          SavePen := SelectObject(DC,
            CreatePen(PS_SOLID, 1, GetSysColor(COLOR_BTNFACE)));
          MoveToEx(DC, R.Left, R.Bottom, nil);
          LineTo(DC, R.Right, R.Bottom);
          DeleteObject(SelectObject(DC, SavePen));
        end;
      finally
        if SaveIndex <> 0 then
          RestoreDC(DC, SaveIndex);
      end;

      { Close button }
      if FDockableWindow.FCloseButton then
      begin
        R := GetCloseButtonRect(True);
        R2 := R;
        InflateRect(R2, 0, -2);
        Dec(R2.Right, 2);
        if twrdCaption in RedrawWhat then
        begin
          SaveIndex := SaveDC(DC);
          ExcludeClipRect(DC, R2.Left, R2.Top, R2.Right, R2.Bottom);
          FillRect(DC, R,
            GetSysColorBrush(CaptionBkColors[FDockableWindow.FInactiveCaption]));
          RestoreDC(DC, SaveIndex);
        end;
        if twrdCloseButton in RedrawWhat then
          DrawFrameControl(DC, R2, DFC_CAPTION,
            DFCS_CAPTIONCLOSE or DFCS_FLAT or
            CloseButtonState[FCloseButtonDown]);
      end;
    end;
  finally
    if not DrawToDC then
      ReleaseDC(Handle, DC);
  end;
end;

procedure TCubxFloatingWindowParent.RedrawNCArea(
  const RedrawWhat: TCubxToolWindowNCRedrawWhat);
begin
  { IsWindowVisible is an optimization: no need to draw invisible windows }
  if HandleAllocated and IsWindowVisible(Handle) then
    DrawNCArea(False, 0, 0, RedrawWhat);
end;

procedure TCubxFloatingWindowParent.CallRecreateWnd;
begin
  { LCL moved RecreateWnd from a TWinControl member to a global procedure. }
  RecreateWnd(Self);
end;


{ TCubxCustomDockableWindow }

constructor TCubxCustomDockableWindow.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  ControlStyle := ControlStyle +
    [csAcceptsControls, csClickEvents, csDoubleClicks, csSetCaption] -
    [csCaptureMouse, csOpaque];  { capturing is done manually }
  FAutoResize := True;
  FActivateParent := True;
  FBorderStyle := bsSingle;
  FCloseButton := True;
  FDockableTo := [dpTop, dpBottom, dpLeft, dpRight];
  FDockableWindowStyles := [tbdsResizeEightCorner, tbdsResizeClipCursor];
  FDockPos := -1;
  FDragHandleStyle := dhSingle;
  FEffectiveDockRow := -1;
  FHideWhenInactive := True;
  FResizable := True;
  FShowCaption := True;
  FSmoothDrag := True;
  FUseLastDock := True;

  Color := clBtnFace;

  if not (csDesigning in ComponentState) then
    CubxInstallHookProc(Self, @CubxDockHookProc,
      [hpSendActivate, hpSendActivateApp, hpSendWindowPosChanged,
       hpPreDestroy]);
  { InitTrackMouseEvent is a no-op on this platform: TrackMouseEvent is
    available directly (no dynamic loading needed). }
end;

destructor TCubxCustomDockableWindow.Destroy;
begin
  inherited Destroy;
  { Must be done after 'inherited' because Notification accesses FDockForms }
  FreeAndNil(FDockForms);
  FreeAndNil(FFloatParent);
  CubxUninstallHookProc(Self, @CubxDockHookProc);
end;

function TCubxCustomDockableWindow.HasParent: Boolean;
begin
  if Parent is TCubxFloatingWindowParent then
    Result := False
  else
    Result := inherited HasParent;
end;

function TCubxCustomDockableWindow.GetParentComponent: TComponent;
begin
  if Parent is TCubxFloatingWindowParent then
    Result := nil
  else
    Result := inherited GetParentComponent;
end;

procedure TCubxCustomDockableWindow.Moved;
begin
  if not (csLoading in ComponentState) and Assigned(FOnMove) and
    (FDisableOnMove <= 0) then
    FOnMove(Self);
end;

procedure TCubxCustomDockableWindow.WMMove(var Message: TLMMove);

  procedure Redraw;
  { Redraws the control using an off-screen bitmap to avoid flicker }
  var
    CR, R: TRect;
    W: HWND;
    DC, BmpDC: HDC;
    Bmp: HBITMAP;
  begin
    if not HandleAllocated then Exit;
    CR := ClientRect;
    W := Handle;
    if GetUpdateRect(W, R, False) and EqualRect(R, CR) then
    begin
      { Client area is already completely invalid; don't use an off-screen bitmap }
      CubxInvalidateAll(Self);
      Exit;
    end;
    ValidateRect(W, nil);
    BmpDC := 0;
    Bmp := 0;
    DC := GetDC(W);
    try
      BmpDC := CreateCompatibleDC(DC);
      Bmp := CreateCompatibleBitmap(DC, CR.Right, CR.Bottom);
      SelectObject(BmpDC, Bmp);
      SendMessage(W, WM_NCPAINT, 0, 0);
      SendMessage(W, WM_ERASEBKGND, WPARAM(BmpDC), LPARAM(BmpDC));
      SendMessage(W, WM_PAINT, WPARAM(BmpDC), 0);
      BitBlt(DC, 0, 0, CR.Right, CR.Bottom, BmpDC, 0, 0, SRCCOPY);
    finally
      if BmpDC <> 0 then DeleteDC(BmpDC);
      if Bmp <> 0 then DeleteObject(Bmp);
      ReleaseDC(W, DC);
    end;
  end;

begin
  inherited;
  FMoved := True;
  if Docked and CurrentDock.UsingBackground then
  begin
    { Redraw so the background lines up with the dock at the new position }
    Redraw;
  end;
  Moved;
end;

procedure TCubxCustomDockableWindow.UpdateCaptionState;
{ Updates the caption active/inactive state of a floating tool window. }
  function IsPopupWindowActive: Boolean;
  var
    Ctl: TWinControl;
  begin
    Ctl := FindControl(GetActiveWindow);
    { The legacy design tested for the ITBPopupWindow interface to avoid linking
      the item unit; CubxDock already uses CubxItem, so test the class. }
    Result := Assigned(Ctl) and (Ctl is TCubxPopupWindow);
  end;

  function GetActiveFormWindow: HWND;
  var
    Ctl: TWinControl;
  begin
    Result := GetActiveWindow;
    { If the active window is on a floating toolbar, use the parent form }
    Ctl := FindControl(Result);
    if Assigned(Ctl) and (Ctl is TCubxFloatingWindowParent) then
    begin
      Ctl := TCubxFloatingWindowParent(Ctl).ParentForm;
      if Assigned(Ctl) and Ctl.HandleAllocated then
        Result := Ctl.Handle;
    end;
  end;

var
  Inactive: Boolean;
  ActiveWnd: HWND;
begin
  { Update caption state if floating, but not if a control on a popup window
    is focused (captions would all turn gray). }
  if (Parent is TCubxFloatingWindowParent) and Parent.HandleAllocated and
    not IsPopupWindowActive then
  begin
    Inactive := False;
    if GetActiveWindow = 0 then
      Inactive := True
    else if (FFloatingMode = fmOnTopOfParentForm) and
      (HWND(GetWindowLongPtr(Parent.Handle, GWLP_HWNDPARENT)) <>
       Application.Handle) then
    begin
      ActiveWnd := GetActiveFormWindow;
      if (ActiveWnd = 0) or
        not CubxIsAncestorOfWindow(ActiveWnd, Parent.Handle) then
        Inactive := True;
    end;
    if FInactiveCaption <> Inactive then
    begin
      FInactiveCaption := Inactive;
      TCubxFloatingWindowParent(Parent).RedrawNCArea(twrdAll);
    end;
  end;
end;

function CubxGetRectOfPrimaryMonitor(const WorkArea: Boolean): TRect;
begin
  if not WorkArea or not SystemParametersInfo(SPI_GETWORKAREA, 0,
      @Result, 0) then
    Result := CubxRect(0, 0, Screen.Width, Screen.Height);
end;

function CubxUsingMultipleMonitors: Boolean;
{ Returns True if the system has more than one display monitor configured. }
const
  SM_CMONITORS = 80;
begin
  Result := GetSystemMetrics(SM_CMONITORS) > 1;
end;

procedure CubxProcessPaintMessages;
{ Dispatches all pending WM_PAINT messages. In effect, this is like an
  'UpdateWindow' on all visible windows. }
var
  Msg: Windows.MSG;
begin
  while Windows.PeekMessage(Msg, 0, WM_PAINT, WM_PAINT, PM_NOREMOVE) do
  begin
    case Integer(Windows.GetMessage(Msg, 0, WM_PAINT, WM_PAINT)) of
      -1: Break; { if GetMessage failed }
      0:
        begin
          { Repost WM_QUIT messages }
          Windows.PostQuitMessage(Integer(Msg.wParam));
          Break;
        end;
    end;
    Windows.DispatchMessage(Msg);
  end;
end;

procedure CubxTrackNCMouseEvent(Wnd: HWND);
{ Requests WM_NCMOUSELEAVE tracking for Wnd so the mouse-leave message is
  sent when the cursor leaves the non-client area. Silently does nothing on
  systems without the API (it has existed since Windows 98/2000). }
const
  TME_LEAVE_NC = $00000002 or $00000010; { TME_LEAVE or TME_NONCLIENT }
begin
  CubxCallTrackMouseEvent(Wnd, TME_LEAVE_NC);
end;

function TCubxCustomDockableWindow.GetShowingState: Boolean;
  function IsWindowVisibleAndNotMinimized(Wnd: HWND): Boolean;
  begin
    Result := IsWindowVisible(Wnd);
    if Result then
      repeat
        if IsIconic(Wnd) then
        begin
          Result := False;
          Break;
        end;
        { Stop at a top-level window }
        if GetWindowLong(Wnd, GWL_STYLE) and WS_CHILD = 0 then
          Break;
        Wnd := GetParent(Wnd);
      until Wnd = 0;
  end;
var
  HideFloatingToolbars: Boolean;
  ParentForm: TCubxCustomForm;
begin
  Result := Showing and (FHidden = 0);
  if Floating and not (csDesigning in ComponentState) then
  begin
    HideFloatingToolbars := FFloatingMode = fmOnTopOfParentForm;
    if HideFloatingToolbars then
    begin
      ParentForm := CubxGetToolWindowParentForm(Self);
      if Assigned(ParentForm) and ParentForm.HandleAllocated and
        IsWindowVisibleAndNotMinimized(ParentForm.Handle) then
        HideFloatingToolbars := False;
    end;
    Result := Result and not (HideFloatingToolbars or
      (FHideWhenInactive and (GetActiveWindow = 0)));
  end;
end;

procedure TCubxCustomDockableWindow.UpdateVisibility;
{ Updates the visibility of the tool window, and the caption state if floating
  and showing }
var
  WndVisible: Boolean;
begin
  if HandleAllocated then
  begin
    WndVisible := IsWindowVisible(Handle);
    if WndVisible <> GetShowingState then
      Perform(CM_SHOWINGCHANGED, 0, 0)
    else if WndVisible and Floating then
      UpdateCaptionState;
  end;
end;

function IsTopmost(const Wnd: HWND): Boolean;
begin
  Result := GetWindowLong(Wnd, GWL_EXSTYLE) and WS_EX_TOPMOST <> 0;
end;

procedure TCubxCustomDockableWindow.UpdateTopmostFlag;
const
  Wnds: array[Boolean] of HWND = (HWND_NOTOPMOST, HWND_TOPMOST);
var
  ShouldBeTopmost: Boolean;
begin
  if HandleAllocated then
  begin
    if FFloatingMode = fmOnTopOfAllForms then
      ShouldBeTopmost := True
    else
      ShouldBeTopmost := IsTopmost(
        HWND(GetWindowLongPtr(Parent.Handle, GWLP_HWNDPARENT)));
    if ShouldBeTopmost <> IsTopmost(Parent.Handle) then
      SetWindowPos(Parent.Handle, Wnds[ShouldBeTopmost], 0, 0, 0, 0,
        SWP_NOACTIVATE or SWP_NOMOVE or SWP_NOSIZE);
  end;
end;

procedure TCubxCustomDockableWindow.CMShowingChanged(
  var Message: TLMessage);
  function GetPrevWnd(W: HWND): HWND;
  var
    WasTopmost, Done: Boolean;
    ParentWnd: HWND;
  begin
    WasTopmost := IsTopmost(Parent.Handle);
    Result := W;
    repeat
      Done := True;
      Result := GetWindow(Result, GW_HWNDPREV);
      ParentWnd := Result;
      while ParentWnd <> 0 do
      begin
        if WasTopmost and not IsTopmost(ParentWnd) then
        begin
          Done := False;
          Break;
        end;
        ParentWnd := HWND(GetWindowLongPtr(ParentWnd, GWLP_HWNDPARENT));
        if ParentWnd = W then
        begin
          Done := False;
          Break;
        end;
      end;
    until Done;
  end;
const
  ShowFlags: array[Boolean] of UINT = (
    SWP_NOSIZE or SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE or SWP_HIDEWINDOW,
    SWP_NOSIZE or SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE or SWP_SHOWWINDOW);
var
  ShouldShow: Boolean;
  Form: TCubxCustomForm;
begin
  { This class handles CM_SHOWINGCHANGED itself, so inherited is not called. }
  if HandleAllocated then
  begin
    ShouldShow := GetShowingState;
    if Parent is TCubxFloatingWindowParent then
    begin
      if ShouldShow then
      begin
        { When floating, set the owner window to the parent form so the
          toolbar stays on top of it }
        if FFloatingMode = fmOnTopOfParentForm then
        begin
          Form := CubxGetMDIParent(CubxGetToolWindowParentForm(Self));
          if Assigned(Form) and Form.HandleAllocated and
            (HWND(GetWindowLongPtr(Parent.Handle, GWLP_HWNDPARENT)) <>
             Form.Handle) then
          begin
            CubxSetWindowOwner(Parent.Handle, Form.Handle);
            SetWindowPos(Parent.Handle, GetPrevWnd(Form.Handle), 0, 0, 0, 0,
              SWP_NOACTIVATE or SWP_NOMOVE or SWP_NOSIZE);
          end;
        end
        else
          CubxSetWindowOwner(Parent.Handle, Application.Handle);
        { Initialize caption state after setting owner but before showing }
        UpdateCaptionState;
      end;
      UpdateTopmostFlag;
      TCubxFloatingWindowParent(Parent).FShouldShow := ShouldShow;
      Parent.Perform(CM_SHOWINGCHANGED, 0, 0);
    end;
    SetWindowPos(Handle, 0, 0, 0, 0, 0, ShowFlags[ShouldShow]);
    if not ShouldShow and (GetActiveWindow = Handle) then
      SetActiveWindow(CubxFindTopLevelWindow(Handle));
  end;
end;

procedure TCubxCustomDockableWindow.CreateParams(
  var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  { Disable complete redraws when size changes (flicker) }
  if not (csDesigning in ComponentState) then
    with Params.WindowClass do
      Style := Style and not (CS_HREDRAW or CS_VREDRAW);
end;

procedure TCubxCustomDockableWindow.CreateWnd;
begin
  inherited CreateWnd;
  { Intercept the NC messages the LCL widgetset drops (see CubxNCWndProc),
    then force an NC recalc: the creation-time WM_NCCALCSIZE already ran
    (before the subclass was installed), so the border/drag-handle carve
    must be redone. }
  if HandleAllocated then
  begin
    CubxNCInstall(WindowHandle, Self, ncmToolbar);
    CubxRecalcNCArea(Self);
  end;
end;

procedure TCubxCustomDockableWindow.DestroyHandle;
begin
  CubxNCUninstall(WindowHandle);
  inherited DestroyHandle;
end;

procedure TCubxCustomDockableWindow.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation = opRemove then
    if AComponent = FDefaultDock then
      FDefaultDock := nil
    else if AComponent = FLastDock then
      FLastDock := nil
    else
      CubxRemoveFromList(FDockForms, AComponent);
end;

procedure TCubxCustomDockableWindow.MoveOnScreen(
  const OnlyIfFullyOffscreen: Boolean);
{ Moves the (floating) toolbar so it is fully (or mostly) in view }
var
  R, S, Test: TRect;
begin
  if Floating then
  begin
    R := Parent.BoundsRect;
    S := CubxGetRectOfMonitorContainingRect(R, True);

    if OnlyIfFullyOffscreen and IntersectRect(Test, R, S) then
      Exit;

    if R.Right > S.Right then
      Types.OffsetRect(R, S.Right - R.Right, 0);
    if R.Bottom > S.Bottom then
      Types.OffsetRect(R, 0, S.Bottom - R.Bottom);
    if R.Left < S.Left then
      Types.OffsetRect(R, S.Left - R.Left, 0);
    if R.Top < S.Top then
      Types.OffsetRect(R, 0, S.Top - R.Top);
    Parent.BoundsRect := R;
  end;
end;

procedure TCubxCustomDockableWindow.ReadPositionData(
  const Data: TCubxReadPositionData);
begin
  { Base implementation: subclasses (toolbars, tool windows) persist their
    own position data }
end;

procedure TCubxCustomDockableWindow.DoneReadingPositionData(
  const Data: TCubxReadPositionData);
begin
end;

procedure TCubxCustomDockableWindow.WritePositionData(
  const Data: TCubxWritePositionData);
begin
end;

procedure TCubxCustomDockableWindow.InitializeOrdering;
begin
end;

{ NOTE (engine workaround): SizeChanging measures the non-client extents as
  Width - ClientWidth / Height - ClientHeight, but the LCL clamps the client
  rect when the window is (transiently) sized to zero, so the measured NC
  extents collapse to 0 there. That corrupts the cached bar size that the
  dock's ArrangeToolbars consumes (in the MultiDock minimize/restore flows a
  zero-width transition would land the dock on the W+4 fixed point instead
  of W). CalcNCSizes always yields at least 2 * DockedBorderSize when
  docked, which matches the unconditional border carved out in WMNCCalcSize,
  so it is the correct floor. }
function TCubxCustomDockableWindow.GetSafeNonClientWidth: Integer;
begin
  Result := Width - ClientWidth;
  if Docked then
    if Result < CalcNCSizes.X then
      Result := CalcNCSizes.X;
end;

function TCubxCustomDockableWindow.GetSafeNonClientHeight: Integer;
begin
  Result := Height - ClientHeight;
  if Docked then
    if Result < CalcNCSizes.Y then
      Result := CalcNCSizes.Y;
end;

procedure TCubxCustomDockableWindow.SizeChanging(const AWidth,
  AHeight: Integer);
begin
end;

procedure TCubxCustomDockableWindow.ReadSavedAtRunTime(Reader: TReader);
begin
  FSavedAtRunTime := Reader.ReadBoolean;
end;

procedure TCubxCustomDockableWindow.WriteSavedAtRunTime(Writer: TWriter);
begin
  { WriteSavedAtRunTime is only called when not csDesigning }
  Writer.WriteBoolean(True);
end;

procedure TCubxCustomDockableWindow.DefineProperties(Filer: TFiler);
begin
  inherited DefineProperties(Filer);
  { Method pointers need explicit @ in FPC. }
  Filer.DefineProperty('SavedAtRunTime', @ReadSavedAtRunTime,
    @WriteSavedAtRunTime, not (csDesigning in ComponentState));
end;

procedure TCubxCustomDockableWindow.Loaded;
var
  R: TRect;
begin
  inherited Loaded;
  { Adjust coordinates if it was initially floating }
  if not FSavedAtRunTime and not (csDesigning in ComponentState) and
    (Parent is TCubxFloatingWindowParent) then
  begin
    R := BoundsRect;
    MapWindowPoints(CubxValidToolWindowParentForm(Self).Handle, 0,
      LPPOINT(@R), 2);
    BoundsRect := R;
    MoveOnScreen(False);
  end;
  InitializeOrdering;
  { Arranging is disabled while loading, so arrange now }
  Arrange;
end;

procedure TCubxCustomDockableWindow.BeginUpdate;
begin
  Inc(FDisableArrange);
end;

procedure TCubxCustomDockableWindow.EndUpdate;
begin
  Dec(FDisableArrange);
  if FArrangeNeeded and (FDisableArrange = 0) then
    Arrange;
end;

procedure TCubxCustomDockableWindow.AddDockForm(
  const Form: TCubxCustomForm);
begin
  if Form = nil then Exit;
  if CubxAddToList(FDockForms, Form) then
    Form.FreeNotification(Self);
end;

procedure TCubxCustomDockableWindow.RemoveDockForm(
  const Form: TCubxCustomForm);
begin
  CubxRemoveFromList(FDockForms, Form);
end;

function TCubxCustomDockableWindow.IsAutoResized: Boolean;
begin
  Result := AutoResize or Assigned(CurrentDock) or Floating;
end;

procedure TCubxCustomDockableWindow.ChangeSize(AWidth, AHeight: Integer);
var
  S: TPoint;
begin
  if Docked then
    CurrentDock.ArrangeToolbars
  else
  begin
    S := CalcNCSizes;
    Inc(AWidth, S.X);
    Inc(AHeight, S.Y);
    { Leave width/height alone if the control is anchored (or aligned) on
      both opposing sides }
    if not Floating then
    begin
      if (akLeft in Anchors) and (akRight in Anchors) then
        AWidth := Width;
      if (akTop in Anchors) and (akBottom in Anchors) then
        AHeight := Height;
    end;
    Inc(FUpdatingBounds);
    try
      SetBounds(Left, Top, AWidth, AHeight);
    finally
      Dec(FUpdatingBounds);
    end;
  end;
end;

procedure TCubxCustomDockableWindow.Arrange;
var
  Size: TPoint;
begin
  if (FDisableArrange > 0) or (csLoading in ComponentState) or
    (Parent = nil) then
  begin
    FArrangeNeeded := True;
    Exit;
  end;

  FArrangeNeeded := False;

  Size := DoArrange(True, CubxGetDockTypeOf(CurrentDock, Floating),
    Floating, CurrentDock);
  if IsAutoResized then
    ChangeSize(Size.X, Size.Y);
end;

procedure TCubxCustomDockableWindow.SetBounds(ALeft, ATop, AWidth,
  AHeight: Integer);
begin
  if not (csDesigning in ComponentState) and Floating then
  begin
    { Force Top & Left to 0 if floating }
    ALeft := 0;
    ATop := 0;
    if Parent is TCubxFloatingWindowParent then
      with Parent do
        SetBounds(Left, Top, (Width - ClientWidth) + AWidth,
          (Height - ClientHeight) + AHeight);
  end;
  if (FUpdatingBounds = 0) and ((AWidth <> Width) or (AHeight <> Height)) then
    SizeChanging(AWidth, AHeight);
  { Allows dragging the toolbar around the dock at design time }
  if (csDesigning in ComponentState) and not (csLoading in ComponentState) and
    Docked and (FUpdatingBounds = 0) and ((ALeft <> Left) or (ATop <> Top))
  then
  begin
    if not (CurrentDock.Position in PositionLeftOrRight) then
    begin
      FDockRow := CurrentDock.GetDesignModeRowOf(ATop + (Height div 2));
      FDockPos := ALeft;
    end
    else
    begin
      FDockRow := CurrentDock.GetDesignModeRowOf(ALeft + (Width div 2));
      FDockPos := ATop;
    end;
    inherited SetBounds(Left, Top, AWidth, AHeight);  { only size changes }
    CurrentDock.ArrangeToolbars;  { let ArrangeToolbars handle positions }
  end
  else
    inherited SetBounds(ALeft, ATop, AWidth, AHeight);
end;

procedure TCubxCustomDockableWindow.SetParent(AParent: TWinControl);
  procedure UpdateFloatingToolWindows;
  begin
    if Parent is TCubxFloatingWindowParent then
    begin
      CubxAddToList(FloatingToolWindows, Self);
      Parent.SetBounds(FFloatingPosition.X, FFloatingPosition.Y,
        Parent.Width, Parent.Height);
    end
    else
      CubxRemoveFromList(FloatingToolWindows, Self);
  end;
  function ParentToCurrentDock(const Ctl: TWinControl): TCubxDock;
  begin
    if Ctl is TCubxDock then
      Result := TCubxDock(Ctl)
    else
      Result := nil;
  end;
var
  OldCurrentDock, NewCurrentDock: TCubxDock;
  NewFloating: Boolean;
  SaveHandle: HWND;
begin
  OldCurrentDock := ParentToCurrentDock(Parent);
  NewCurrentDock := ParentToCurrentDock(AParent);
  NewFloating := AParent is TCubxFloatingWindowParent;

  if AParent = Parent then
  begin
    { Even when AParent = Parent, this is needed because the framework can set
      FParent directly (via Remove) when destroying the parent. }
    FCurrentDock := NewCurrentDock;
    FFloating := NewFloating;
    FDocked := Assigned(FCurrentDock);
    UpdateFloatingToolWindows;
  end
  else
  begin
    if not (csDestroying in ComponentState) and Assigned(AParent) then
    begin
      if Assigned(FOnDockChanging) then
        FOnDockChanging(Self, NewFloating, NewCurrentDock);
      if Assigned(FOnRecreating) then
        FOnRecreating(Self);
    end;

    { Before changing docked/floating state or dock, hide the toolbar to
      prevent flashing while it moves }
    Inc(FHidden);
    Inc(FDisableOnMove);
    try
      UpdateVisibility;
      if Assigned(OldCurrentDock) then
        OldCurrentDock.BeginUpdate;
      if Assigned(NewCurrentDock) then
        NewCurrentDock.BeginUpdate;
      Inc(FUpdatingBounds);
      try
        if Assigned(AParent) then
          DoDockChangingHidden(NewFloating, NewCurrentDock);
        BeginUpdate;
        try
          { FCurrentSize may be invalid after changing Parents }
          FCurrentSize := 0;

          if Parent is TCubxDock then
          begin
            if not FUseLastDock or (FLastDock <> Parent) then
              TCubxDock(Parent).ChangeDockList(False, Self);
            TCubxDock(Parent).ToolbarVisibilityChanged(Self, True);
          end;

          { Preserve the window handle across the parent change: capture it,
            detach, then restore it. }
          SaveHandle := 0;
          if Assigned(AParent) then
          begin
            SaveHandle := WindowHandle;
            WindowHandle := 0;
          end;
          inherited SetParent(nil);
          FCurrentDock := NewCurrentDock;
          FFloating := NewFloating;
          FDocked := Assigned(FCurrentDock);
          try
            if SaveHandle <> 0 then
            begin
              WindowHandle := SaveHandle;
              Windows.SetParent(SaveHandle, AParent.Handle);
              SetWindowPos(SaveHandle, 0, 0, 0, 0, 0, SWP_FRAMECHANGED or
                SWP_NOACTIVATE or SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER);
            end;
            inherited SetParent(AParent);
          except
            { Failure is rare, but restore these back just in case }
            FCurrentDock := ParentToCurrentDock(Parent);
            FFloating := Parent is TCubxFloatingWindowParent;
            FDocked := Assigned(FCurrentDock);
            raise;
          end;

          { FEffectiveDockRow may be invalid on the new Parent }
          FEffectiveDockRow := -1;

          { Free FFloatParent if it's no longer the Parent (but not while
            smooth-dragging, to keep receiving mouse-move messages) }
          if not FSmoothDragging and Assigned(FFloatParent) and
            (Parent <> FFloatParent) then
            FreeAndNil(FFloatParent);

          if Parent is TCubxDock then
          begin
            if FUseLastDock and not FSmoothDragging then
            begin
              LastDock := TCubxDock(Parent);  { calls ChangeDockList }
              TCubxDock(Parent).ToolbarVisibilityChanged(Self, False);
            end
            else
              TCubxDock(Parent).ChangeDockList(True, Self);
          end;

          UpdateFloatingToolWindows;

          { Schedule an arrange }
          Arrange;
        finally
          EndUpdate;
        end;
      finally
        Dec(FUpdatingBounds);
        if Assigned(NewCurrentDock) then
          NewCurrentDock.EndUpdate;
        if Assigned(OldCurrentDock) then
          OldCurrentDock.EndUpdate;
      end;
    finally
      Dec(FDisableOnMove);
      Dec(FHidden);
      UpdateVisibility;
      { ^ UpdateVisibility also sets the caption active/inactive state }
    end;
    if Assigned(Parent) then
      Moved;

    if not (csDestroying in ComponentState) and Assigned(AParent) then
    begin
      if Assigned(FOnRecreated) then
        FOnRecreated(Self);
      if Assigned(FOnDockChanged) then
        FOnDockChanged(Self);
    end;
  end;
end;

procedure TCubxCustomDockableWindow.AddDockedNCAreaToSize(var S: TPoint;
  const LeftRight: Boolean);
var
  TopLeft, BottomRight: TPoint;
begin
  GetDockedNCArea(TopLeft, BottomRight, LeftRight);
  Inc(S.X, TopLeft.X + BottomRight.X);
  Inc(S.Y, TopLeft.Y + BottomRight.Y);
end;

procedure TCubxCustomDockableWindow.AddFloatingNCAreaToSize(var S: TPoint);
var
  TopLeft, BottomRight: TPoint;
begin
  GetFloatingNCArea(TopLeft, BottomRight);
  Inc(S.X, TopLeft.X + BottomRight.X);
  Inc(S.Y, TopLeft.Y + BottomRight.Y);
end;

procedure TCubxCustomDockableWindow.GetDockedNCArea(var TopLeft,
  BottomRight: TPoint; const LeftRight: Boolean);
var
  Z: Integer;
begin
  Z := DockedBorderSize;
  TopLeft.X := Z;
  TopLeft.Y := Z;
  BottomRight.X := Z;
  BottomRight.Y := Z;
  if not LeftRight then
    Inc(TopLeft.X, DragHandleSize)
  else
    Inc(TopLeft.Y, DragHandleSize);
end;

function TCubxCustomDockableWindow.GetFloatingBorderSize: TPoint;
{ Size of a thick border. The window draws its own border, so this may not
  match the actual window metrics. }
begin
  Result.X := GetSystemMetrics(SM_CXDLGFRAME);
  Result.Y := GetSystemMetrics(SM_CYDLGFRAME);
end;

procedure TCubxCustomDockableWindow.GetFloatingNCArea(var TopLeft,
  BottomRight: TPoint);
begin
  with GetFloatingBorderSize do
  begin
    TopLeft.X := X;
    TopLeft.Y := Y;
    if ShowCaption then
      Inc(TopLeft.Y, GetSystemMetrics(SM_CYSMCAPTION));
    BottomRight.X := X;
    BottomRight.Y := Y;
  end;
end;

function TCubxCustomDockableWindow.GetDockedBorderSize: Integer;
begin
  Result := _DockedBorderSize;  { do not scale borders }
end;

function TCubxCustomDockableWindow.GetDockedCloseButtonRect(
  LeftRight: Boolean): TRect;
var
  X, Y, Z: Integer;
begin
  Z := DragHandleSize - 3;
  if not LeftRight then
  begin
    X := DockedBorderSize + CubxScaleDPIForWindow(1, Handle);
    Y := DockedBorderSize;
  end
  else
  begin
    X := (ClientWidth + DockedBorderSize) - Z;
    Y := DockedBorderSize + CubxScaleDPIForWindow(1, Handle);
  end;
  Result := Bounds(X, Y, Z, Z);
end;

function TCubxCustomDockableWindow.CalcNCSizes: TPoint;
var
  Z: Integer;
begin
  if not Docked then
  begin
    Result.X := 0;
    Result.Y := 0;
  end
  else
  begin
    Result.X := 2 * DockedBorderSize;
    Result.Y := 2 * DockedBorderSize;
    if CurrentDock.FAllowDrag then
    begin
      Z := DragHandleSize;
      if not (CurrentDock.Position in PositionLeftOrRight) then
        Inc(Result.X, Z)
      else
        Inc(Result.Y, Z);
    end;
  end;
end;

procedure TCubxCustomDockableWindow.WMNCCalcSize(
  var Message: TLMessage);
  procedure ApplyToRect(var R: TRect);
  var
    Z: Integer;
  begin
    InflateRect(R, -DockedBorderSize, -DockedBorderSize);
    if CurrentDock.FAllowDrag then
    begin
      Z := DragHandleSize;
      if not (CurrentDock.Position in PositionLeftOrRight) then
        Inc(R.Left, Z)
      else
        Inc(R.Top, Z);
    end;
  end;
var
  P: PNCCalcSizeParams;
begin
  { Doesn't call inherited since it overrides the normal NC sizes. Reached
    through the NC subclass (LCL never routes WM_NCCALCSIZE itself);
    wParam=0 sends are queries whose lParam is a POINT* - leave them alone.
    When floating, the parent form carves the NC area instead, so the
    system's default calculation (whole window = client) stands. }
  Message.Result := 0;
  if Docked and (Message.WParam <> 0) then
  begin
    P := PNCCalcSizeParams(Message.LParam);
    if P <> nil then
    begin
      Windows.DefWindowProc(WindowHandle, WM_NCCALCSIZE, 1,
        Message.LParam);
      ApplyToRect(P^.rgrc[0]);
      Message.Result := 1;
    end;
  end;
end;

procedure TCubxCustomDockableWindow.WMSetCursor(
  var Message: TLMessage);
var
  P: TPoint;
  R: TRect;
  I: Integer;
begin
  Message.Result := 0;
  if Docked and CurrentDock.FAllowDrag and
    (HWND(Message.WParam) = WindowHandle) and
    (SmallInt(Message.LParam and $FFFF) = CUBX_HT_CUBXDOCK_BORDER) and
    (DragHandleStyle <> dhNone) then
  begin
    GetCursorPos(P);
    GetWindowRect(Handle, R);
    if not (CurrentDock.Position in PositionLeftOrRight) then
      I := P.X - R.Left
    else
      I := P.Y - R.Top;
    if I < DockedBorderSize + DragHandleSize then
    begin
      { NOTE: qualified — an unqualified SetCursor inside a TControl
        descendant resolves to TControl.SetCursor(TCursor) (rule 41). }
      Windows.SetCursor(LoadCursor(0, IDC_SIZEALL));
      Message.Result := 1;
    end;
  end;
end;

function CubxCreateFrameRectRgn(const ARect: TRect; const ASize: TSize): HRGN;
{ Returns a region shaped like the frame of ARect with the given thickness. }
var
  R: TRect;
  InsideRgn: HRGN;
begin
  if IsRectEmpty(ARect) then
  begin
    { The rectangle is empty, so simply return a normalized empty region }
    SetRectEmpty(R);
    Result := CreateRectRgnIndirect(R);
  end
  else
  begin
    Result := CreateRectRgnIndirect(ARect);
    if Result <> 0 then
    begin
      { Now hollow out the resulting region so that only a frame is left }
      R := ARect;
      Types.InflateRect(R, -ASize.cx, -ASize.cy);
      { If ASize is greater than the size of ARect, then InflateRect will
        return a non-normalized rectangle larger than ARect. Test for this
        condition by calling IsRectEmpty. }
      if not IsRectEmpty(R) then
      begin
        InsideRgn := CreateRectRgnIndirect(R);
        if InsideRgn <> 0 then
        begin
          CombineRgn(Result, Result, InsideRgn, RGN_XOR);
          DeleteObject(InsideRgn);
        end;
      end;
    end;
  end;
end;

procedure CubxDrawInvertRect(const DC: HDC; const NewRect, OldRect: TRect;
  const NewSize, OldSize: TSize; const Brush: HBRUSH);
{ Draws a dragging outline, hiding the old one if necessary. NewRect and/or
  OldRect may be empty. }
var
  SaveIndex: Integer;
  UpdateRgn, OldRgn: HRGN;
  R: TRect;
begin
  { Create region containing the new rectangle }
  UpdateRgn := CubxCreateFrameRectRgn(NewRect, NewSize);
  if UpdateRgn <> 0 then
  begin
    { Combine that region with a region containing the old rectangle }
    OldRgn := CubxCreateFrameRectRgn(OldRect, OldSize);
    if OldRgn <> 0 then
    begin
      CombineRgn(UpdateRgn, OldRgn, UpdateRgn, RGN_XOR);
      DeleteObject(OldRgn);
    end;

    { Save the DC state so that the clipping region can be restored }
    SaveIndex := SaveDC(DC);
    try
      { Draw the updated region }
      SelectClipRgn(DC, UpdateRgn);
      Windows.GetClipBox(DC, R);
      SelectObject(DC, Brush);
      PatBlt(DC, R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top,
        PATINVERT);
    finally
      RestoreDC(DC, SaveIndex);
    end;

    DeleteObject(UpdateRgn);
  end;
end;

function CubxCreateHalftoneBrush: HBRUSH;
const
  GrayPattern: array[0..15] of Byte = (
    $55, 0, $AA, 0, $55, 0, $AA, 0, $55, 0, $AA, 0, $55, 0, $AA, 0);
var
  GrayBitmap: HBITMAP;
begin
  GrayBitmap := CubxCreateMonoBitmap(8, 8, GrayPattern);
  Result := CreatePatternBrush(GrayBitmap);
  DeleteObject(GrayBitmap);
end;

procedure CubxDrawHalftoneInvertRect(const DC: HDC; const NewRect,
  OldRect: TRect; const NewSize, OldSize: TSize);
var
  Brush: HBRUSH;
begin
  Brush := CubxCreateHalftoneBrush;
  try
    CubxDrawInvertRect(DC, NewRect, OldRect, NewSize, OldSize, Brush);
  finally
    DeleteObject(Brush);
  end;
end;

procedure TCubxCustomDockableWindow.DrawNCArea(const DrawToDC: Boolean;
  const ADC: HDC; const Clip: HRGN);
{ Redraws all the non-client area of the toolbar when it is docked. }
var
  DC: HDC;
  R: TRect;
  VerticalDock: Boolean;
  X, Y, Y2, Y3, YO, S, SaveIndex: Integer;
  R2, R3, R4: TRect;
  P1, P2, PC: TPoint;
  BorderBrush: HBRUSH;
  Clr: TColorRef;
  UsingBackground, B: Boolean;

  procedure DrawRaisedEdge(R: TRect; const FillInterior: Boolean);
  const
    FillMiddle: array[Boolean] of UINT = (0, BF_MIDDLE);
  begin
    DrawEdge(DC, R, BDR_RAISEDINNER, BF_RECT or FillMiddle[FillInterior]);
  end;

  function CreateCloseButtonBitmap: HBITMAP;
  const
    Pattern: array[0..15] of Byte =
      (0, 0, $CC, 0, $78, 0, $30, 0, $78, 0, $CC, 0, 0, 0, 0, 0);
  begin
    Result := CubxCreateMonoBitmap(8, 8, Pattern);
  end;

  procedure DrawButtonBitmap(const Bmp: HBITMAP);
  var
    MemDC: HDC;
    OldBmp: HBITMAP;
  begin
    MemDC := CreateCompatibleDC(DC);
    OldBmp := SelectObject(MemDC, Bmp);
    try
      SetTextColor(DC, clBlack);
      SetBkColor(DC, clWhite);
      SelectObject(DC, GetSysColorBrush(COLOR_BTNTEXT));
      BitBlt(DC, R2.Left, R2.Top, R2.Right - R2.Left, R2.Bottom - R2.Top,
        MemDC, 0, 0, $00E20746);
    finally
      SelectObject(MemDC, OldBmp);
      DeleteDC(MemDC);
    end;
  end;

begin
  if not Docked or not HandleAllocated then Exit;

  if not DrawToDC then
    DC := GetWindowDC(Handle)
  else
    DC := ADC;
  try
    { Use update region }
    if not DrawToDC then
      CubxSelectNCUpdateRgn(Handle, DC, Clip);

    GetWindowRect(Handle, R);
    Types.OffsetRect(R, -R.Left, -R.Top);

    VerticalDock := CurrentDock.Position in PositionLeftOrRight;

    BorderBrush := CreateSolidBrush(ColorToRGB(Color));

    UsingBackground := CurrentDock.UsingBackground and
      CurrentDock.FBkgOnToolbars;

    { Border }
    if BorderStyle = bsSingle then
      DrawRaisedEdge(R, False)
    else
      FrameRect(DC, R, BorderBrush);
    R2 := R;
    InflateRect(R2, -1, -1);
    if not UsingBackground then
      FrameRect(DC, R2, BorderBrush);

    { Draw the Background }
    if UsingBackground then
    begin
      R2 := R;
      PC.X := 0;
      PC.Y := 0;
      P1 := CurrentDock.ClientToScreen(PC);
      PC.X := CurrentDock.BoundsRect.Left;
      PC.Y := CurrentDock.BoundsRect.Top;
      P2 := CurrentDock.Parent.ClientToScreen(PC);
      Dec(R2.Left, Left + CurrentDock.Left + (P1.X - P2.X));
      Dec(R2.Top, Top + CurrentDock.Top + (P1.Y - P2.Y));
      InflateRect(R, -1, -1);
      GetWindowRect(Handle, R4);
      R3 := ClientRect;
      PC.X := 0;
      PC.Y := 0;
      PC := ClientToScreen(PC);
      Types.OffsetRect(R3, PC.X - R4.Left, PC.Y - R4.Top);
      SaveIndex := SaveDC(DC);
      IntersectClipRect(DC, R.Left, R.Top, R.Right, R.Bottom);
      ExcludeClipRect(DC, R3.Left, R3.Top, R3.Right, R3.Bottom);
      CurrentDock.DrawBackground(DC, R2);
      RestoreDC(DC, SaveIndex);
    end;

    { The drag handle at the left, or top }
    if CurrentDock.FAllowDrag then
    begin
      SaveIndex := SaveDC(DC);
      if not VerticalDock then
        Y2 := ClientHeight
      else
        Y2 := ClientWidth;
      Inc(Y2, DockedBorderSize);
      S := DragHandleSize;
      if FDragHandleStyle <> dhNone then
      begin
        Y3 := Y2;

        X := DockedBorderSize + DragHandleXOffset;
        Y := DockedBorderSize;
        YO := Ord(FDragHandleStyle = dhSingle);
        if FCloseButtonWhenDocked then
        begin
          if not VerticalDock then
            Inc(Y, S - CubxScaleDPIForWindow(2, Handle))
          else
            Dec(Y3, S - CubxScaleDPIForWindow(2, Handle));
        end;
        Clr := GetSysColor(COLOR_BTNHIGHLIGHT);
        for B := False to (FDragHandleStyle = dhDouble) do
        begin
          if not VerticalDock then
            R2 := Rect(X, Y + YO, X + CubxScaleDPIForWindow(3, Handle),
              Y2 - YO)
          else
            R2 := Rect(Y + YO, X, Y3 - YO,
              X + CubxScaleDPIForWindow(3, Handle));
          DrawRaisedEdge(R2, True);
          if not VerticalDock then
            SetPixelV(DC, X, Y2 - CubxScaleDPIForWindow(1, Handle) - YO, Clr)
          else
            SetPixelV(DC, Y3 - 1 - YO, X, Clr);
          ExcludeClipRect(DC, R2.Left, R2.Top, R2.Right, R2.Bottom);
          Inc(X, CubxScaleDPIForWindow(3, Handle));
        end;
      end;
      if not UsingBackground then
      begin
        if not VerticalDock then
          R2 := Rect(DockedBorderSize, DockedBorderSize,
            DockedBorderSize + S, Y2)
        else
          R2 := Rect(DockedBorderSize, DockedBorderSize,
            Y2, DockedBorderSize + S);
        FillRect(DC, R2, BorderBrush);
      end;
      RestoreDC(DC, SaveIndex);
      { Close button }
      if FCloseButtonWhenDocked then
      begin
        R2 := GetDockedCloseButtonRect(VerticalDock);
        if FCloseButtonDown then
          DrawEdge(DC, R2, BDR_SUNKENOUTER, BF_RECT)
        else if FCloseButtonHover then
          DrawRaisedEdge(R2, False);
        InflateRect(R2, -CubxScaleDPIForWindow(2, Handle),
          -CubxScaleDPIForWindow(2, Handle));
        if FCloseButtonDown then
          Types.OffsetRect(R2, CubxScaleDPIForWindow(1, Handle),
            CubxScaleDPIForWindow(1, Handle));
        DrawButtonBitmap(CreateCloseButtonBitmap);
      end;
    end;

    DeleteObject(BorderBrush);
  finally
    if not DrawToDC then
      ReleaseDC(Handle, DC);
  end;
end;

procedure TCubxCustomDockableWindow.RedrawNCArea;
begin
  { IsWindowVisible is an optimization: no need to draw invisible windows }
  if HandleAllocated and IsWindowVisible(Handle) then
    DrawNCArea(False, 0, 0);
end;

procedure TCubxCustomDockableWindow.WMNCPaint(var Message: TLMessage);
begin
  { Don't call inherited because it overrides the default NC painting }
  DrawNCArea(False, 0, HRGN(Message.WParam));
end;

procedure TCubxCustomDockableWindow.WMPrint(var Message: TLMessage);
begin
  { Full WM_PRINT support is deferred (see TCubxDock.WMPrint). }
  Message.Result := 0;
end;

procedure TCubxCustomDockableWindow.WMPrintClient(
  var Message: TLMessage);
begin
  { See WMPrint - deferred. }
  Message.Result := 0;
end;

procedure TCubxCustomDockableWindow.WMEraseBkgnd(
  var Message: TLMEraseBkgnd);
var
  R, R2, R3: TRect;
  P1, P2, PC: TPoint;
  SaveIndex: Integer;
  DC: HDC;
begin
  DC := Message.DC;
  if Docked and CurrentDock.UsingBackground and
    CurrentDock.FBkgOnToolbars then
  begin
    R := ClientRect;
    R2 := R;
    PC.X := 0;
    PC.Y := 0;
    P1 := CurrentDock.ClientToScreen(PC);
    PC.X := CurrentDock.BoundsRect.Left;
    PC.Y := CurrentDock.BoundsRect.Top;
    P2 := CurrentDock.Parent.ClientToScreen(PC);
    Dec(R2.Left, Left + CurrentDock.Left + (P1.X - P2.X));
    Dec(R2.Top, Top + CurrentDock.Top + (P1.Y - P2.Y));
    GetWindowRect(Handle, R3);
    PC.X := 0;
    PC.Y := 0;
    PC := ClientToScreen(PC);
    Inc(R2.Left, R3.Left - PC.X);
    Inc(R2.Top, R3.Top - PC.Y);
    SaveIndex := SaveDC(DC);
    IntersectClipRect(DC, R.Left, R.Top, R.Right, R.Bottom);
    CurrentDock.DrawBackground(DC, R2);
    RestoreDC(DC, SaveIndex);
    Message.Result := 1;
  end
  else
    Message.Result := 0;
end;

function TCubxCustomDockableWindow.GetDragHandleSize: Integer;
const
  { Indexed by TCubxDragHandleStyle (dhNone, dhSingle, dhDouble). The
    handle is wide enough for the modern two-column dot grip. }
  Sizes: array[Boolean, TCubxDragHandleStyle] of Integer =
    ((0, 16, 20), (16, 16, 16));
begin
  Result := 0;
  if Assigned(CurrentDock) and CurrentDock.AllowDrag then
    { NOTE: read the raw WindowHandle field, not the Handle property.
      Reading Handle on a handle-less control forces handle creation (LCL
      eager-handle semantics); when the parent chain has no window yet —
      e.g. the dock engine's arrange pass runs inside SetParent while a
      dockable panel is still being constructed — CreateWnd raises
      "has no parent window". WindowHandle=0 makes CubxScaleDPIForWindow
      fall back to the unscaled size (CubxScaleDPI guards ToDpi<=0); the
      size is re-measured once a handle exists. }
    Result := CubxScaleDPIForWindow(
      Sizes[CloseButtonWhenDocked, DragHandleStyle], WindowHandle);
end;

function TCubxCustomDockableWindow.GetDragHandleXOffset: Integer;
const
  { Indexed by TCubxDragHandleStyle (dhNone, dhSingle, dhDouble); values
    match the legacy design's dhDouble=2/dhNone=0/dhSingle=1 rows. }
  Offsets: array[Boolean, TCubxDragHandleStyle] of Integer =
    ((0, 1, 2), (0, 5, 3));
begin
  Result := CubxScaleDPIForWindow(
    Offsets[CloseButtonWhenDocked, DragHandleStyle], Handle);
end;

procedure TCubxCustomDockableWindow.CMColorChanged(
  var Message: TLMessage);
begin
  { Make sure non-client area is redrawn. No inherited call: no LCL ancestor
    declares a CM_COLORCHANGED handler (the invalidation below replaces what
    the legacy design's inherited handler did). }
  CubxInvalidateAll(Self);
end;

procedure TCubxCustomDockableWindow.CMTextChanged(
  var Message: TLMessage);
begin
  inherited;
  if Parent is TCubxFloatingWindowParent then
    TCubxFloatingWindowParent(Parent).Caption := Caption;
end;

procedure TCubxCustomDockableWindow.CMVisibleChanged(
  var Message: TLMessage);
begin
  if not (csDesigning in ComponentState) and Docked then
    CurrentDock.ToolbarVisibilityChanged(Self, False);
  inherited;
  if Assigned(FOnVisibleChanged) then
    FOnVisibleChanged(Self);
end;

function TCubxCustomDockableWindow.GetNonClientWidth: Integer;
begin
  Result := CalcNCSizes.X;
end;

function TCubxCustomDockableWindow.GetNonClientHeight: Integer;
begin
  Result := CalcNCSizes.Y;
end;

function TCubxCustomDockableWindow.IsLastDockStored: Boolean;
begin
  Result := FCurrentDock = nil;
end;

function TCubxCustomDockableWindow.IsWidthAndHeightStored: Boolean;
begin
  Result := (CurrentDock = nil) and not Floating;
end;

procedure TCubxCustomDockableWindow.SetCloseButton(Value: Boolean);
begin
  if FCloseButton <> Value then
  begin
    FCloseButton := Value;
    { Update the close button's visibility }
    if Parent is TCubxFloatingWindowParent then
      TCubxFloatingWindowParent(Parent).RedrawNCArea(
        [twrdCaption, twrdCloseButton]);
  end;
end;

procedure TCubxCustomDockableWindow.SetCloseButtonWhenDocked(
  Value: Boolean);
begin
  if FCloseButtonWhenDocked <> Value then
  begin
    FCloseButtonWhenDocked := Value;
    if Docked then
      CubxRecalcNCArea(Self);
  end;
end;

procedure TCubxCustomDockableWindow.SetDefaultDock(Value: TCubxDock);
begin
  if FDefaultDock <> Value then
  begin
    FDefaultDock := Value;
    if Assigned(Value) then
      Value.FreeNotification(Self);
  end;
end;

procedure TCubxCustomDockableWindow.SetCurrentDock(Value: TCubxDock);
begin
  if not (csLoading in ComponentState) then
  begin
    if Assigned(Value) then
      Parent := Value
    else
      Parent := CubxValidToolWindowParentForm(Self);
  end;
end;

procedure TCubxCustomDockableWindow.SetDockPos(Value: Integer);
begin
  FDockPos := Value;
  if Docked then
    CurrentDock.ArrangeToolbars;
end;

procedure TCubxCustomDockableWindow.SetDockRow(Value: Integer);
begin
  FDockRow := Value;
  if Docked then
    CurrentDock.ArrangeToolbars;
end;

procedure TCubxCustomDockableWindow.SetAutoResize(Value: Boolean);
begin
  if FAutoResize <> Value then
  begin
    FAutoResize := Value;
    if Value then
      Arrange;
  end;
end;

procedure TCubxCustomDockableWindow.SetBorderStyle(Value: TBorderStyle);
begin
  if FBorderStyle <> Value then
  begin
    FBorderStyle := Value;
    if Docked then
      CubxRecalcNCArea(Self);
  end;
end;

procedure TCubxCustomDockableWindow.SetDragHandleStyle(
  Value: TCubxDragHandleStyle);
begin
  if FDragHandleStyle <> Value then
  begin
    FDragHandleStyle := Value;
    if Docked then
      CubxRecalcNCArea(Self);
  end;
end;

procedure TCubxCustomDockableWindow.SetFloating(Value: Boolean);
var
  ParentFrm: TCubxCustomForm;
  NewFloatParent: TCubxFloatingWindowParent;
begin
  if FFloating <> Value then
  begin
    if Value and not (csDesigning in ComponentState) then
    begin
      ParentFrm := CubxValidToolWindowParentForm(Self);
      if FFloatParent = nil then
      begin
        NewFloatParent := GetFloatingWindowParentClass.CreateNew(nil);
        try
          with NewFloatParent do
          begin
            { The form font is initialized with the main monitor's font size;
              adjust it so child controls with ParentFont=False scale right }
            ParentFont := False;
            Font.Assign(ParentFrm.Font);
            Font.Height := MulDiv(Font.Height, 96,
              CubxGetControlDPI(ParentFrm));
            FDockableWindow := Self;
            BorderStyle := bsToolWindow;
            ShowHint := True;
            Visible := True;
            { Note: FShouldShow is still False, so it is not actually shown
              at this point. }
          end;
        except
          NewFloatParent.Free;
          raise;
        end;
        FFloatParent := NewFloatParent;
      end;
      ParentFrm.FreeNotification(FFloatParent);
      FFloatParent.FParentForm := ParentFrm;
      FFloatParent.Caption := Caption;
      Parent := FFloatParent;
      SetBounds(0, 0, Width, Height);
    end
    else
      Parent := CubxValidToolWindowParentForm(Self);
  end;
end;

procedure TCubxCustomDockableWindow.SetFloatingMode(
  Value: TCubxFloatingMode);
begin
  if FFloatingMode <> Value then
  begin
    FFloatingMode := Value;
    if HandleAllocated then
      Perform(CM_SHOWINGCHANGED, 0, 0);
  end;
end;

procedure TCubxCustomDockableWindow.SetFloatingPosition(
  Value: TPoint);
begin
  FFloatingPosition := Value;
  if Floating and Assigned(Parent) then
    Parent.SetBounds(Value.X, Value.Y, Parent.Width, Parent.Height);
end;

procedure TCubxCustomDockableWindow.SetFullSize(Value: Boolean);
begin
  if FFullSize <> Value then
  begin
    FFullSize := Value;
    if Docked then
      CurrentDock.ArrangeToolbars;
  end;
end;

procedure TCubxCustomDockableWindow.SetLastDock(Value: TCubxDock);
begin
  if FUseLastDock and Assigned(FCurrentDock) then
    { When docked, LastDock must equal DockedTo }
    Value := FCurrentDock;
  if FLastDock <> Value then
  begin
    if Assigned(FLastDock) and (FLastDock <> Parent) then
      FLastDock.ChangeDockList(False, Self);
    FLastDock := Value;
    if Assigned(Value) then
    begin
      FUseLastDock := True;
      Value.FreeNotification(Self);
      Value.ChangeDockList(True, Self);
    end;
  end;
end;

procedure TCubxCustomDockableWindow.SetResizable(Value: Boolean);
begin
  if FResizable <> Value then
  begin
    FResizable := Value;
    if Floating and (Parent is TCubxFloatingWindowParent) then
    begin
      { Resizable affects the WS_THICKFRAME style, so recreate the handle }
      TCubxFloatingWindowParent(Parent).CallRecreateWnd;
    end;
  end;
end;

procedure TCubxCustomDockableWindow.SetShowCaption(Value: Boolean);
begin
  if FShowCaption <> Value then
  begin
    FShowCaption := Value;
    if Floating then
    begin
      { Recalculate FloatingWindowParent's NC area, and resize accordingly }
      CubxRecalcNCArea(Parent);
      Arrange;
    end;
  end;
end;

procedure TCubxCustomDockableWindow.SetStretch(Value: Boolean);
begin
  if FStretch <> Value then
  begin
    FStretch := Value;
    if Docked then
      CurrentDock.ArrangeToolbars;
  end;
end;

procedure TCubxCustomDockableWindow.SetUseLastDock(Value: Boolean);
begin
  if FUseLastDock <> Value then
  begin
    FUseLastDock := Value;
    if not Value then
      LastDock := nil
    else
      LastDock := FCurrentDock;
  end;
end;

{ TCubxCustomDockableWindow - drag/resize support }

type
  { Row size information used while drag-docking (see BeginMoving). }
  TCubxRowSize = record
    Size: Integer;
    FullSizeRow: Boolean;
  end;
  TCubxDockedSize = class
    Dock: TCubxDock;
    BoundsRect: TRect;
    Size: TPoint;
    RowSizes: array of TCubxRowSize;
  end;

procedure TCubxCustomDockableWindow.DrawDraggingOutline(const DC: HDC;
  const NewRect, OldRect: TRect; const NewDocking, OldDocking: Boolean);
var
  NewSize, OldSize: TSize;
  BS: TPoint;
begin
  BS := GetFloatingBorderSize;
  if NewDocking then NewSize.cx := 1 else NewSize.cx := BS.X;
  NewSize.cy := NewSize.cx;
  if OldDocking then OldSize.cx := 1 else OldSize.cx := BS.X;
  OldSize.cy := OldSize.cx;
  CubxDrawHalftoneInvertRect(DC, NewRect, OldRect, NewSize, OldSize);
end;

procedure TCubxCustomDockableWindow.BeginMoving(const InitX, InitY: Integer);
var
  UseSmoothDrag: Boolean;
  DockList: TList;
  NewDockedSizes: TList;
  OriginalDock, MouseOverDock: TCubxDock;
  MoveRect: TRect;
  StartDocking, PreventDocking, PreventFloating, WatchForSplit,
    SplitVertical: Boolean;
  ScreenDC: HDC;
  OldCursor: HCURSOR;
  NPoint, DPoint: TPoint;
  OriginalDockRow, OriginalDockPos: Integer;
  FirstPos, LastPos, CurPos: TPoint;

  function FindDockedSize(const ADock: TCubxDock): TCubxDockedSize;
  var
    I: Integer;
  begin
    for I := 0 to NewDockedSizes.Count - 1 do
    begin
      Result := TCubxDockedSize(NewDockedSizes[I]);
      if Result.Dock = ADock then
        Exit;
    end;
    Result := nil;
  end;

  function GetRowOf(const RowSizes: array of TCubxRowSize;
    const XY: Integer; var Before: Boolean): Integer;
  { Returns the row number of the specified coordinate. Before is set to
    True if it was in the top (or left) quarter of the row. }
  var
    HighestRow, R, CurY, NextY, CurRowSize, EdgeSize: Integer;
    FullSizeRow: Boolean;
  begin
    Before := False;
    HighestRow := High(RowSizes);
    CurY := 0;
    for R := 0 to HighestRow do
    begin
      CurRowSize := RowSizes[R].Size;
      FullSizeRow := FFullSize or RowSizes[R].FullSizeRow;
      if CurRowSize = 0 then
        Continue;
      NextY := CurY + CurRowSize;
      if not FullSizeRow then
        EdgeSize := CurRowSize div 4
      else
        EdgeSize := CurRowSize div 2;
      if XY < CurY + EdgeSize then
      begin
        Result := R;
        Before := True;
        Exit;
      end;
      if not FullSizeRow and (XY < NextY - EdgeSize) then
      begin
        Result := R;
        Exit;
      end;
      CurY := NextY;
    end;
    Result := HighestRow + 1;
  end;

  procedure Dropped;
  var
    NewDockRow: Integer;
    Before: Boolean;
    MoveRectClient: TRect;
    C: Integer;
    DockedSize: TCubxDockedSize;
  begin
    if MouseOverDock <> nil then
    begin
      DockedSize := FindDockedSize(MouseOverDock);
      MoveRectClient := MoveRect;
      Types.OffsetRect(MoveRectClient, -DockedSize.BoundsRect.Left,
        -DockedSize.BoundsRect.Top);
      if not FDragSplitting then
      begin
        if not (MouseOverDock.Position in PositionLeftOrRight) then
          C := (MoveRectClient.Top + MoveRectClient.Bottom) div 2
        else
          C := (MoveRectClient.Left + MoveRectClient.Right) div 2;
        NewDockRow := GetRowOf(DockedSize.RowSizes, C, Before);
        if Before then
          WatchForSplit := False;
      end
      else
      begin
        NewDockRow := FDockRow;
        Before := False;
      end;
      if WatchForSplit then
      begin
        if (MouseOverDock <> OriginalDock) or
          (NewDockRow <> OriginalDockRow) then
          WatchForSplit := False
        else
        begin
          if not SplitVertical then
            C := FirstPos.X - LastPos.X
          else
            C := FirstPos.Y - LastPos.Y;
          if Abs(C) >= CubxScaleDPIForWindow(10, Handle) then
          begin
            WatchForSplit := False;
            FDragSplitting := True;
            if SplitVertical then
              Windows.SetCursor(LoadCursor(0, IDC_SIZENS))
            else
              Windows.SetCursor(LoadCursor(0, IDC_SIZEWE));
          end;
        end;
      end;
      FDockRow := NewDockRow;
      if not (MouseOverDock.Position in PositionLeftOrRight) then
        FDockPos := MoveRectClient.Left
      else
        FDockPos := MoveRectClient.Top;
      Parent := MouseOverDock;
      if not FSmoothDragging then
        CurrentDock.CommitNewPositions := True;
      FInsertRowBefore := Before;
      try
        CurrentDock.ArrangeToolbars;
      finally
        FInsertRowBefore := False;
      end;
    end
    else
    begin
      WatchForSplit := False;
      FloatingPosition := MoveRect.TopLeft;
      Floating := True;
      { Make sure it doesn't go completely off the screen }
      MoveOnScreen(True);
    end;

    { Make sure it's repainted immediately (looks better on really slow
      computers when smooth dragging is enabled) }
    Update;
  end;

  procedure MouseMoved;
  var
    OldMouseOverDock: TCubxDock;
    OldMoveRect: TRect;
    P: TPoint;

    function GetDockRect(Control: TCubxDock): TRect;
    var
      I: Integer;
      DS: TCubxDockedSize;
    begin
      for I := 0 to NewDockedSizes.Count - 1 do
      begin
        DS := TCubxDockedSize(NewDockedSizes[I]);
        if DS.Dock <> Control then Continue;
        Result := Bounds(P.X - MulDiv(DS.Size.X - 1, NPoint.X, DPoint.X),
          P.Y - MulDiv(DS.Size.Y - 1, NPoint.Y, DPoint.Y),
          DS.Size.X, DS.Size.Y);
        Exit;
      end;
      SetRectEmpty(Result);
    end;

    function CheckIfCanDockTo(Control: TCubxDock; R: TRect): Boolean;
    const
      DockSensX = 25;
      DockSensY = 25;
    var
      S, Temp: TRect;
      Sens: Integer;
    begin
      Result := False;

      Types.InflateRect(R, CubxScaleDPIForWindow(3, Handle),
        CubxScaleDPIForWindow(3, Handle));
      S := GetDockRect(Control);

      { Like Office, distribute ~25 pixels of extra dock detection area
        to the left side if the toolbar was grabbed at the left, both sides
        if the toolbar was grabbed at the middle, or the right side if
        toolbar was grabbed at the right. If outside, don't try to dock. }
      Sens := MulDiv(CubxScaleDPIForWindow(DockSensX, Handle),
        NPoint.X, DPoint.X);
      if (P.X < R.Left - (CubxScaleDPIForWindow(DockSensX, Handle) - Sens))
        or (P.X >= R.Right + Sens) then
        Exit;

      { Don't try to dock to the left or right if the pointer is above or
        below the boundaries of the dock }
      if (Control.Position in PositionLeftOrRight) and
        ((P.Y < R.Top) or (P.Y >= R.Bottom)) then
        Exit;

      { And also distribute ~25 pixels of extra dock detection area to
        the top or bottom side }
      Sens := MulDiv(CubxScaleDPIForWindow(DockSensY, Handle),
        NPoint.Y, DPoint.Y);
      if (P.Y < R.Top - (CubxScaleDPIForWindow(DockSensY, Handle) - Sens))
        or (P.Y >= R.Bottom + Sens) then
        Exit;

      Result := Types.IntersectRect(Temp, R, S);
    end;

  var
    R, R2: TRect;
    I: Integer;
    Dock: TCubxDock;
    Accept: Boolean;
    TL, BR, BS: TPoint;
  begin
    OldMouseOverDock := MouseOverDock;
    OldMoveRect := MoveRect;

    P := CubxGetMessagePosAsPoint;

    if FDragSplitting then
      MouseOverDock := CurrentDock
    else
    begin
      { Check if it can dock }
      MouseOverDock := nil;
      if StartDocking and not PreventDocking then
        for I := 0 to DockList.Count - 1 do
        begin
          Dock := TCubxDock(DockList[I]);
          if CheckIfCanDockTo(Dock, FindDockedSize(Dock).BoundsRect) then
          begin
            MouseOverDock := Dock;
            Accept := True;
            if Assigned(MouseOverDock.OnRequestDock) then
              MouseOverDock.OnRequestDock(MouseOverDock, Self, Accept);
            if Accept then
              Break
            else
              MouseOverDock := nil;
          end;
        end;
    end;

    { If not docking, clip the point so it doesn't get dragged under the
      taskbar }
    if MouseOverDock = nil then
    begin
      R := CubxGetRectOfMonitorContainingPoint(P, True);
      if P.X < R.Left then P.X := R.Left;
      if P.X > R.Right then P.X := R.Right;
      if P.Y < R.Top then P.Y := R.Top;
      if P.Y > R.Bottom then P.Y := R.Bottom;
    end;

    MoveRect := GetDockRect(MouseOverDock);

    { Make sure the title bar (or at least part of the toolbar) is still
      accessible if it's dragged almost completely off the screen. This
      prevents the problem seen in Office 97 where you drag it offscreen so
      that only the border is visible, sometimes leaving you no way to move
      it back short of resetting the toolbar. }
    if MouseOverDock = nil then
    begin
      R2 := CubxGetRectOfMonitorContainingPoint(P, True);
      R := R2;
      BS := GetFloatingBorderSize;
      Types.InflateRect(R, -(BS.X + CubxScaleDPIForWindow(4, Handle)),
        -(BS.Y + CubxScaleDPIForWindow(4, Handle)));
      if MoveRect.Bottom < R.Top then
        Types.OffsetRect(MoveRect, 0, R.Top - MoveRect.Bottom);
      if MoveRect.Top > R.Bottom then
        Types.OffsetRect(MoveRect, 0, R.Bottom - MoveRect.Top);
      if MoveRect.Right < R.Left then
        Types.OffsetRect(MoveRect, R.Left - MoveRect.Right, 0);
      if MoveRect.Left > R.Right then
        Types.OffsetRect(MoveRect, R.Right - MoveRect.Left, 0);

      GetFloatingNCArea(TL, BR);
      I := R2.Top + CubxScaleDPIForWindow(4, Handle) - TL.Y;
      if MoveRect.Top < I then
        Types.OffsetRect(MoveRect, 0, I - MoveRect.Top);
    end;

    { Empty MoveRect if it's wanting to float but it's not allowed to, and
      set the mouse cursor accordingly. }
    if PreventFloating and not Assigned(MouseOverDock) then
    begin
      SetRectEmpty(MoveRect);
      Windows.SetCursor(LoadCursor(0, IDC_NO));
    end
    else
    begin
      if FDragSplitting then
      begin
        if SplitVertical then
          Windows.SetCursor(LoadCursor(0, IDC_SIZENS))
        else
          Windows.SetCursor(LoadCursor(0, IDC_SIZEWE));
      end
      else
        Windows.SetCursor(OldCursor);
    end;

    { Update the dragging outline }
    if not UseSmoothDrag then
      DrawDraggingOutline(ScreenDC, MoveRect, OldMoveRect,
        MouseOverDock <> nil, OldMouseOverDock <> nil)
    else
      if not IsRectEmpty(MoveRect) then
        Dropped;
  end;

  procedure BuildDockList;

    function AcceptableDock(const D: TCubxDock): Boolean;
    begin
      Result := D.AllowDrag and (D.Position in DockableTo);
    end;

    procedure Recurse(const ParentCtl: TWinControl);
    var
      D: TCubxDockPosition;
      I: Integer;
    begin
      if ContainsControl(ParentCtl) or not ParentCtl.HandleAllocated or
        not IsWindowVisible(ParentCtl.Handle) then
        Exit;
      for D := Low(TCubxDockPosition) to High(TCubxDockPosition) do
        for I := 0 to ParentCtl.ControlCount - 1 do
          if (ParentCtl.Controls[I] is TCubxDock) and
            (TCubxDock(ParentCtl.Controls[I]).Position = D) then
            Recurse(TWinControl(ParentCtl.Controls[I]));
      for I := 0 to ParentCtl.ControlCount - 1 do
        if (ParentCtl.Controls[I] is TWinControl) and
          not (ParentCtl.Controls[I] is TCubxDock) then
          Recurse(TWinControl(ParentCtl.Controls[I]));
      if (ParentCtl is TCubxDock) and AcceptableDock(TCubxDock(ParentCtl))
        and (DockList.IndexOf(ParentCtl) = -1) then
        DockList.Add(ParentCtl);
    end;

  var
    ParentForm: TCubxCustomForm;
    DockFormsList: TList;
    I, J: Integer;
  begin
    { Manually add CurrentDock to the DockList first so that it gets
      priority over other docks }
    if Assigned(CurrentDock) and AcceptableDock(CurrentDock) then
      DockList.Add(CurrentDock);
    ParentForm := CubxGetToolWindowParentForm(Self);
    DockFormsList := TList.Create;
    try
      if Assigned(FDockForms) then
        for I := 0 to Screen.FormCount - 1 do
        begin
          J := FDockForms.IndexOf(Screen.Forms[I]);
          if (J <> -1) and (FDockForms[J] <> Pointer(ParentForm)) then
            DockFormsList.Add(FDockForms[J]);
        end;
      if Assigned(ParentForm) then
        DockFormsList.Insert(0, ParentForm);
      for I := 0 to DockFormsList.Count - 1 do
        Recurse(TWinControl(DockFormsList[I]));
    finally
      DockFormsList.Free;
    end;
  end;

var
  Accept: Boolean;
  R: TRect;
  Msg: Windows.MSG;
  NewDockedSize: TCubxDockedSize;
  I, J: Integer;
  P0: TPoint;
begin
  Accept := False;
  SplitVertical := False;
  WatchForSplit := False;
  OriginalDock := CurrentDock;
  OriginalDockRow := FDockRow;
  OriginalDockPos := FDockPos;
  try
    FDragMode := True;
    FDragSplitting := False;
    if Docked then
    begin
      FDragCanSplit := False;
      CurrentDock.CommitNewPositions := True;
      CurrentDock.ArrangeToolbars;  { needed for WatchForSplit below }
      SplitVertical := CurrentDock.Position in PositionLeftOrRight;
      WatchForSplit := FDragCanSplit;
    end;
    DockList := nil;
    NewDockedSizes := nil;
    try
      UseSmoothDrag := FSmoothDrag;
      FSmoothDragging := UseSmoothDrag;

      NPoint.X := InitX;
      NPoint.Y := InitY;
      { Adjust for non-client area }
      P0.X := 0;
      P0.Y := 0;
      if not (Parent is TCubxFloatingWindowParent) then
      begin
        GetWindowRect(Handle, R);
        DPoint.X := Width - 1;
        DPoint.Y := Height - 1;
        P0 := ClientToScreen(P0);
        R.BottomRight := P0;
      end
      else
      begin
        GetWindowRect(Parent.Handle, R);
        DPoint.X := Parent.Width - 1;
        DPoint.Y := Parent.Height - 1;
        P0 := Parent.ClientToScreen(P0);
        R.BottomRight := P0;
      end;
      Dec(NPoint.X, R.Left - R.Right);
      Dec(NPoint.Y, R.Top - R.Bottom);

      PreventDocking := GetKeyState(VK_CONTROL) < 0;
      PreventFloating := DockMode <> dmCanFloat;

      { Build the list of all TCubxDock's on the form }
      DockList := TList.Create;
      if DockMode <> dmCannotFloatOrChangeDocks then
        BuildDockList
      else
        if Docked then
          DockList.Add(CurrentDock);

      { Ensure the positions of each possible dock are committed }
      for I := 0 to DockList.Count - 1 do
        TCubxDock(DockList[I]).CommitPositions;

      { Set up the potential sizes for each dock }
      NewDockedSizes := TList.Create;
      for I := -1 to DockList.Count - 1 do
      begin
        NewDockedSizes.Expand;
        NewDockedSize := TCubxDockedSize.Create;
        try
          if I = -1 then
          begin
            { -1 adds the floating size }
            NewDockedSize.Dock := nil;
            SetRectEmpty(NewDockedSize.BoundsRect);
            NewDockedSize.Size := DoArrange(False,
              CubxGetDockTypeOf(CurrentDock, Floating), True, nil);
            AddFloatingNCAreaToSize(NewDockedSize.Size);
          end
          else
          begin
            NewDockedSize.Dock := TCubxDock(DockList[I]);
            NewDockedSize.BoundsRect :=
              TCubxDock(DockList[I]).ClientRect;
            MapWindowPoints(TCubxDock(DockList[I]).Handle, 0,
              LPPOINT(@NewDockedSize.BoundsRect), 2);
            if TCubxDock(DockList[I]) <> CurrentDock then
            begin
              NewDockedSize.Size := DoArrange(False,
                CubxGetDockTypeOf(CurrentDock, Floating), False,
                TCubxDock(DockList[I]));
              AddDockedNCAreaToSize(NewDockedSize.Size,
                TCubxDock(DockList[I]).Position in PositionLeftOrRight);
            end
            else
              NewDockedSize.Size := CubxPoint(Width, Height);
          end;
          if Assigned(NewDockedSize.Dock) then
          begin
            SetLength(NewDockedSize.RowSizes,
              NewDockedSize.Dock.GetHighestRow(True) + 1);
            for J := 0 to High(NewDockedSize.RowSizes) do
              NewDockedSize.RowSizes[J].Size :=
                NewDockedSize.Dock.GetCurrentRowSize(J,
                  NewDockedSize.RowSizes[J].FullSizeRow);
          end;
        except
          NewDockedSize.Free;
          raise;
        end;
        NewDockedSizes.Add(NewDockedSize);
      end;

      { Before locking, make sure all pending paint messages are processed }
      CubxProcessPaintMessages;

      { Save the original mouse cursor }
      OldCursor := Windows.GetCursor;

      SetRectEmpty(MoveRect);
      if not UseSmoothDrag then
      begin
        { This uses LockWindowUpdate to suppress all window updating so the
          dragging outlines don't sometimes get garbled. (This is safe, and
          in fact, is the main purpose of the LockWindowUpdate function) }
        Windows.LockWindowUpdate(GetDesktopWindow);
        { Get a DC of the entire screen. Works around the window update lock
          by specifying DCX_LOCKWINDOWUPDATE. }
        ScreenDC := Windows.GetDCEx(GetDesktopWindow, 0,
          DCX_LOCKWINDOWUPDATE or DCX_CACHE or DCX_WINDOW);
      end
      else
        ScreenDC := 0;
      try
        SetCapture(Handle);

        { Initialize }
        StartDocking := Docked;
        MouseOverDock := nil;
        FirstPos := CubxGetMessagePosAsPoint;
        LastPos := FirstPos;
        MouseMoved;
        StartDocking := True;

        { Stay in the message loop until capture is lost. Capture is removed
          either by this procedure manually doing it, or by an outside
          influence (like a message box or menu popping up) }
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
              { Ignore all keystrokes while dragging. But process Ctrl and
                Escape }
              case Word(Msg.wParam) of
                VK_CONTROL:
                  if PreventDocking <> (Msg.message = WM_KEYDOWN) then
                  begin
                    PreventDocking := Msg.message = WM_KEYDOWN;
                    MouseMoved;
                  end;
                VK_ESCAPE:
                  Break;
              end;
            WM_MOUSEMOVE:
              begin
                { Note: WM_MOUSEMOVE messages should never be dispatched here
                  to ensure no hints get shown during the drag process }
                CurPos := CubxGetMessagePosAsPoint;
                if (LastPos.X <> CurPos.X) or (LastPos.Y <> CurPos.Y) then
                begin
                  MouseMoved;
                  LastPos := CurPos;
                end;
              end;
            WM_LBUTTONDOWN, WM_LBUTTONDBLCLK:
              { Make sure it doesn't begin another loop }
              Break;
            WM_LBUTTONUP:
              begin
                Accept := True;
                Break;
              end;
            WM_RBUTTONDOWN..WM_MBUTTONDBLCLK:
              { Ignore all other mouse up/down messages }
              ;
          else
            Windows.TranslateMessage(Msg);
            Windows.DispatchMessage(Msg);
          end;
        end;
      finally
        { Since it sometimes breaks out of the loop without capture being
          released }
        if GetCapture = Handle then
          ReleaseCapture;

        if not UseSmoothDrag then
        begin
          { Hide the dragging outline. Since NT will release a window update
            lock if another thread comes to the foreground, it has to release
            the DC and get a new one for erasing the dragging outline.
            Otherwise, the outline erase appears to have no effect when this
            happens. }
          Windows.ReleaseDC(GetDesktopWindow, ScreenDC);
          ScreenDC := Windows.GetDCEx(GetDesktopWindow, 0,
            DCX_LOCKWINDOWUPDATE or DCX_CACHE or DCX_WINDOW);
          SetRectEmpty(R);
          DrawDraggingOutline(ScreenDC, R, MoveRect, True,
            MouseOverDock <> nil);
          Windows.ReleaseDC(GetDesktopWindow, ScreenDC);

          { Release the window update lock }
          Windows.LockWindowUpdate(0);
        end;
      end;

      { Move to the new position only if MoveRect isn't empty }
      FSmoothDragging := False;
      if Accept and not IsRectEmpty(MoveRect) then
        { Note: Dropped must be called again after FSmoothDragging is reset
          to False so that TCubxDock.ArrangeToolbars makes the DockPos
          changes permanent }
        Dropped;

      { LastDock isn't automatically updated while FSmoothDragging=True, so
        update it now that it's back to False }
      if FUseLastDock and Assigned(CurrentDock) then
        LastDock := CurrentDock;

      { To conserve resources, free FFloatParent if it's no longer the
        Parent. (SetParent doesn't do this automatically when
        FSmoothDragging=True.) }
      if Assigned(FFloatParent) and (Parent <> FFloatParent) then
        FreeAndNil(FFloatParent);
    finally
      FSmoothDragging := False;
      if not Docked then
      begin
        { If we didn't end up docking, restore the original DockRow & DockPos
          values }
        FDockRow := OriginalDockRow;
        FDockPos := OriginalDockPos;
      end;
      if Assigned(NewDockedSizes) then
      begin
        for I := NewDockedSizes.Count - 1 downto 0 do
          TCubxDockedSize(NewDockedSizes[I]).Free;
        NewDockedSizes.Free;
      end;
      DockList.Free;
    end;
  finally
    FDragMode := False;
    FDragSplitting := False;
  end;
end;

procedure TCubxCustomDockableWindow.BeginSizing(
  const ASizeHandle: TCubxSizeHandle);
var
  UseSmoothDrag, DragX, DragY, ReverseX, ReverseY: Boolean;
  MinWidth, MinHeight, MaxWidth, MaxHeight: Integer;
  DragRect, OrigDragRect: TRect;
  ScreenDC: HDC;
  OrigPos, OldPos: TPoint;

  procedure DoResize;
  begin
    BeginUpdate;
    try
      ResizeTrackAccept;
      Parent.BoundsRect := DragRect;
      SetBounds(Left, Top, Parent.ClientWidth, Parent.ClientHeight);
    finally
      EndUpdate;
    end;

    { Make sure it doesn't go completely off the screen }
    MoveOnScreen(True);
  end;

  procedure MouseMoved;
  var
    P: TPoint;
    OldDragRect: TRect;
  begin
    Windows.GetCursorPos(P);
    { It needs to check if the cursor actually moved since last time. This
      is because a call to LockWindowUpdate (apparently) generates a mouse
      move message even when the mouse hasn't moved. }
    if (P.X = OldPos.X) and (P.Y = OldPos.Y) then Exit;
    OldPos := P;

    OldDragRect := DragRect;
    DragRect := OrigDragRect;
    if DragX then
    begin
      if not ReverseX then Inc(DragRect.Right, P.X - OrigPos.X)
      else Inc(DragRect.Left, P.X - OrigPos.X);
    end;
    if DragY then
    begin
      if not ReverseY then Inc(DragRect.Bottom, P.Y - OrigPos.Y)
      else Inc(DragRect.Top, P.Y - OrigPos.Y);
    end;
    if DragRect.Right - DragRect.Left < MinWidth then
    begin
      if not ReverseX then DragRect.Right := DragRect.Left + MinWidth
      else DragRect.Left := DragRect.Right - MinWidth;
    end;
    if (MaxWidth > 0) and
      (DragRect.Right - DragRect.Left > MaxWidth) then
    begin
      if not ReverseX then DragRect.Right := DragRect.Left + MaxWidth
      else DragRect.Left := DragRect.Right - MaxWidth;
    end;
    if DragRect.Bottom - DragRect.Top < MinHeight then
    begin
      if not ReverseY then DragRect.Bottom := DragRect.Top + MinHeight
      else DragRect.Top := DragRect.Bottom - MinHeight;
    end;
    if (MaxHeight > 0) and
      (DragRect.Bottom - DragRect.Top > MaxHeight) then
    begin
      if not ReverseY then DragRect.Bottom := DragRect.Top + MaxHeight
      else DragRect.Top := DragRect.Bottom - MaxHeight;
    end;

    ResizeTrack(DragRect, OrigDragRect);
    if not UseSmoothDrag then
      DrawDraggingOutline(ScreenDC, DragRect, OldDragRect, False, False)
    else
      DoResize;
  end;

var
  Accept: Boolean;
  Msg: Windows.MSG;
  R: TRect;
begin
  if not Floating then Exit;

  Accept := False;

  UseSmoothDrag := FSmoothDrag;

  MinWidth := 0;
  MinHeight := 0;
  MaxWidth := 0;
  MaxHeight := 0;
  GetMinMaxSize(MinWidth, MinHeight, MaxWidth, MaxHeight);
  Inc(MinWidth, Parent.Width - Width);
  Inc(MinHeight, Parent.Height - Height);
  if MaxWidth > 0 then
    Inc(MaxWidth, Parent.Width - Width);
  if MaxHeight > 0 then
    Inc(MaxHeight, Parent.Height - Height);

  DragX := ASizeHandle in [twshLeft, twshRight, twshTopLeft, twshTopRight,
    twshBottomLeft, twshBottomRight];
  ReverseX := ASizeHandle in [twshLeft, twshTopLeft, twshBottomLeft];
  DragY := ASizeHandle in [twshTop, twshTopLeft, twshTopRight, twshBottom,
    twshBottomLeft, twshBottomRight];
  ReverseY := ASizeHandle in [twshTop, twshTopLeft, twshTopRight];

  ResizeBegin(ASizeHandle);
  try
    { Before locking, make sure all pending paint messages are processed }
    CubxProcessPaintMessages;

    if not UseSmoothDrag then
    begin
      { This uses LockWindowUpdate to suppress all window updating so the
        dragging outlines don't sometimes get garbled. (This is safe, and
        in fact, is the main purpose of the LockWindowUpdate function) }
      Windows.LockWindowUpdate(GetDesktopWindow);
      { Get a DC of the entire screen. Works around the window update lock
        by specifying DCX_LOCKWINDOWUPDATE. }
      ScreenDC := Windows.GetDCEx(GetDesktopWindow, 0,
        DCX_LOCKWINDOWUPDATE or DCX_CACHE or DCX_WINDOW);
    end
    else
      ScreenDC := 0;
    try
      SetCapture(Handle);
      if (tbdsResizeClipCursor in FDockableWindowStyles) and
        not CubxUsingMultipleMonitors then
      begin
        R := CubxGetRectOfPrimaryMonitor(False);
        ClipCursor(@R);
      end;

      { Initialize }
      OrigDragRect := Parent.BoundsRect;
      DragRect := OrigDragRect;
      if not UseSmoothDrag then
      begin
        SetRectEmpty(R);
        DrawDraggingOutline(ScreenDC, DragRect, R, False, False);
      end;
      OrigPos.X := 0;
      OrigPos.Y := 0;
      Windows.GetCursorPos(OrigPos);
      OldPos := OrigPos;

      { Stay in the message loop until capture is lost. Capture is removed
        either by this procedure manually doing it, or by an outside
        influence (like a message box or menu popping up) }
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
            { Ignore all keystrokes while sizing except for Escape }
            if Word(Msg.wParam) = VK_ESCAPE then
              Break;
          WM_MOUSEMOVE:
            { Note: WM_MOUSEMOVE messages should never be dispatched here to
              ensure no hints get shown during the drag process }
            MouseMoved;
          WM_LBUTTONDOWN, WM_LBUTTONDBLCLK:
            { Make sure it doesn't begin another loop }
            Break;
          WM_LBUTTONUP:
            begin
              Accept := True;
              Break;
            end;
          WM_RBUTTONDOWN..WM_MBUTTONDBLCLK:
            { Ignore all other mouse up/down messages }
            ;
        else
          Windows.TranslateMessage(Msg);
          Windows.DispatchMessage(Msg);
        end;
      end;
    finally
      { Since it sometimes breaks out of the loop without capture being
        released }
      if GetCapture = Handle then
        ReleaseCapture;
      ClipCursor(nil);

      if not UseSmoothDrag then
      begin
        { Hide the dragging outline. Since NT will release a window update
          lock if another thread comes to the foreground, it has to release
          the DC and get a new one for erasing the dragging outline.
          Otherwise, the outline erase appears to have no effect when this
          happens. }
        Windows.ReleaseDC(GetDesktopWindow, ScreenDC);
        ScreenDC := Windows.GetDCEx(GetDesktopWindow, 0,
          DCX_LOCKWINDOWUPDATE or DCX_CACHE or DCX_WINDOW);
        SetRectEmpty(R);
        DrawDraggingOutline(ScreenDC, R, DragRect, False, False);
        Windows.ReleaseDC(GetDesktopWindow, ScreenDC);

        { Release the window update lock }
        Windows.LockWindowUpdate(0);
      end;
    end;

    if not UseSmoothDrag and Accept then
      DoResize;
  finally
    ResizeEnd;
  end;
end;

function TCubxCustomDockableWindow.ChildControlTransparent(
  Ctl: TControl): Boolean;
begin
  Result := False;
end;

procedure TCubxCustomDockableWindow.ControlExistsAtPos(const P: TPoint;
  var ControlExists: Boolean);
var
  I: Integer;
begin
  for I := 0 to ControlCount - 1 do
    if not ChildControlTransparent(Controls[I]) and Controls[I].Visible and
      Types.PtInRect(Controls[I].BoundsRect, P) then
    begin
      ControlExists := True;
      Break;
    end;
end;

procedure TCubxCustomDockableWindow.DoubleClick;
begin
  if Docked then
  begin
    if DockMode = dmCanFloat then
    begin
      Floating := True;
      MoveOnScreen(True);
    end;
  end
  else
    if Assigned(LastDock) then
      Parent := LastDock
    else
      if Assigned(DefaultDock) then
      begin
        FDockRow := ForceDockAtTopRow;
        FDockPos := -CubxScaleDPIForWindow(-_ForceDockAtLeftPos, Handle);
        Parent := DefaultDock;
      end;
end;

function TCubxCustomDockableWindow.IsMovable: Boolean;
begin
  Result := (Docked and CurrentDock.AllowDrag) or Floating;
end;

procedure TCubxCustomDockableWindow.MouseDown(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  P: TPoint;
  CtlExists: Boolean;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button <> mbLeft) or not IsMovable then
    Exit;
  { Ignore the message if the user clicked on a child control }
  P.X := X;
  P.Y := Y;
  if Types.PtInRect(ClientRect, P) then
  begin
    CtlExists := False;
    ControlExistsAtPos(P, CtlExists);
    if CtlExists then
      Exit;
  end;

  if not (ssDouble in Shift) then
  begin
    BeginMoving(X, Y);
    MouseUp(mbLeft, [], -1, -1);
  end
  else
    { Handle double click }
    DoubleClick;
end;

{ TCubxCustomDockableWindow - non-client area interaction }

procedure TCubxCustomDockableWindow.WMNCHitTest(var Message: TLMessage);
var
  P: TPoint;
  R: TRect;
  TL, BR: TPoint;
begin
  { No inherited call: no LCL ancestor in this class's chain declares a
    WM_NCHITTEST handler. The legacy design relied on VCL's inherited handler to
    compute the default hit code first ("Result <> HTCLIENT" then meant "the
    point is in the non-client area"); without it, test the client area
    here - using the NC-area carve, not LCL's (un-carved) ClientRect. }
  if not Docked then
    { Floating: the whole window is client area (the parent form owns the
      non-client strips). }
    Message.Result := HTCLIENT
  else
  begin
    P.X := SmallInt(Message.LParam and $FFFF);
    P.Y := SmallInt((Message.LParam shr 16) and $FFFF);
    GetWindowRect(Handle, R);
    Dec(P.X, R.Left);
    Dec(P.Y, R.Top);
    GetDockedNCArea(TL, BR,
      CubxGetDockTypeOf(CurrentDock, Floating) = dtLeftRight);
    if (P.X >= TL.X) and (P.X < Width - BR.X) and
      (P.Y >= TL.Y) and (P.Y < Height - BR.Y) then
      Message.Result := HTCLIENT
    else
    begin
      Message.Result := HTNOWHERE;
      if FCloseButtonWhenDocked and CurrentDock.AllowDrag and
        Types.PtInRect(GetDockedCloseButtonRect(
          CubxGetDockTypeOf(CurrentDock, Floating) = dtLeftRight), P) then
        Message.Result := CUBX_HT_CUBXDOCK_CLOSE
      else
        Message.Result := CUBX_HT_CUBXDOCK_BORDER;
    end;
  end;
end;

procedure TCubxCustomDockableWindow.WMNCMouseMove(var Message: TLMessage);
var
  InArea: Boolean;
begin
  { Request NC mouse-leave tracking so WM_NCMOUSELEAVE is sent when the
    mouse leaves the non-client area. }
  CubxTrackNCMouseEvent(Handle);
  InArea := (Integer(Message.WParam) = CUBX_HT_CUBXDOCK_CLOSE);
  if FCloseButtonHover <> InArea then
  begin
    FCloseButtonHover := InArea;
    RedrawNCArea;
  end;
end;

procedure TCubxCustomDockableWindow.WMNCMouseLeave(var Message: TLMessage);
begin
  if not MouseCapture then
    CancelNCHover;
end;

procedure TCubxCustomDockableWindow.CMMouseLeave(var Message: TLMessage);
begin
  inherited;
  { On Windows versions that can't send a WM_NCMOUSELEAVE message, trap
    CM_MOUSELEAVE to detect when the mouse moves from the non-client area
    to another control. }
  CancelNCHover;
end;

procedure TCubxCustomDockableWindow.WMMouseMove(
  var Message: TLMMouseMove);
begin
  { On Windows versions that can't send a WM_NCMOUSELEAVE message, trap
    WM_MOUSEMOVE to detect when the mouse moves from the non-client area to
    the client area.
    Note: This overrides the WM_MOUSEMOVE message instead of MouseMove so
    that this processing always gets done first. }
  CancelNCHover;
  inherited WMMouseMove(Message);
end;

procedure TCubxCustomDockableWindow.CancelNCHover;
begin
  if FCloseButtonHover then
  begin
    FCloseButtonHover := False;
    RedrawNCArea;
  end;
end;

procedure TCubxCustomDockableWindow.Close;
var
  Accept: Boolean;
begin
  Accept := True;
  if Assigned(FOnCloseQuery) then
    FOnCloseQuery(Self, Accept);
  { Did the CloseQuery event return True? }
  if Accept then
  begin
    Hide;
    if Assigned(FOnClose) then
      FOnClose(Self);
  end;
end;

procedure TCubxCustomDockableWindow.SetCloseButtonState(Pushed: Boolean);
begin
  if FCloseButtonDown <> Pushed then
  begin
    FCloseButtonDown := Pushed;
    RedrawNCArea;
  end;
end;

procedure TCubxCustomDockableWindow.WMNCLButtonDown(var Message: TLMessage);
var
  R, BR: TRect;
  P: TPoint;
begin
  { No inherited call: no LCL ancestor declares a WM_NCLBUTTONDOWN handler
    (and the win32 widgetset deliberately does not route it to controls). }
  case Integer(Message.WParam) of
    CUBX_HT_CUBXDOCK_CLOSE:
      begin
        GetWindowRect(Handle, R);
        BR := GetDockedCloseButtonRect(
          CubxGetDockTypeOf(CurrentDock, Floating) = dtLeftRight);
        Types.OffsetRect(BR, R.Left, R.Top);
        if CubxCloseButtonLoop(Handle, BR, @SetCloseButtonState) then
          Close;
      end;
    CUBX_HT_CUBXDOCK_BORDER:
      begin
        { BeginMoving expects the grab point relative to the client
          origin (MouseDown passes X/Y the same way); convert the screen
          cursor position before handing it over. }
        P := ScreenToClient(CubxGetMessagePosAsPoint);
        if IsMovable then
          BeginMoving(P.X, P.Y);
      end;
  end;
end;

procedure TCubxCustomDockableWindow.WMNCLButtonDblClk(
  var Message: TLMessage);
begin
  if Integer(Message.WParam) = CUBX_HT_CUBXDOCK_BORDER then
  begin
    if IsMovable then
      DoubleClick;
  end;
end;

procedure TCubxCustomDockableWindow.ShowNCContextMenu(
  const PosX, PosY: Smallint);
begin
  { WM_CONTEXTMENU drives popup menus on modern Windows and in LCL; its
    lParam carries the screen coordinates of the click. }
  SendMessage(Handle, WM_CONTEXTMENU, WPARAM(Handle),
    MAKELPARAM(Word(PosX), Word(PosY)));
end;

procedure TCubxCustomDockableWindow.WMNCRButtonUp(var Message: TLMessage);
begin
  ShowNCContextMenu(
    SmallInt(Message.LParam and $FFFF),
    SmallInt((Message.LParam shr 16) and $FFFF));
end;

procedure TCubxCustomDockableWindow.WMContextMenu(
  var Message: TLMContextMenu);
{ The legacy design added non-client handling here because VCL's
  TControl.WMContextMenu ignores clicks in the non-client area. LCL's
  handler does not ignore them (it pops the menu at the position mapped
  back to screen coordinates, i.e. the same point), so the inherited call
  covers both areas. The NC branch below is kept for fidelity, and for the
  case where the inherited handling declines the message. }
var
  Pt, Temp: TPoint;
  Handled: Boolean;
  PM: TPopupMenu;
begin
  inherited WMContextMenu(Message);
  if Message.Result <> 0 then Exit;
  if csDesigning in ComponentState then Exit;

  Pt.X := Message.XPos;
  Pt.Y := Message.YPos;
  if (Pt.X = -1) and (Pt.Y = -1) then
    { Keyboard-invoked menu: keep the invalid point }
    Temp := Pt
  else
  begin
    Temp := ScreenToClient(Pt);
    { We're only interested in the non-client area here }
    if Types.PtInRect(ClientRect, Temp) then
      Exit;
  end;

  Handled := False;
  DoContextPopup(Temp, Handled);
  Message.Result := Ord(Handled);
  if Handled then Exit;

  PM := GetPopupMenu;
  if Assigned(PM) and PM.AutoPopup then
  begin
    Perform(LM_CANCELMODE, 0, 0);  { LCL has no SendCancelMode }
    PM.PopupComponent := Self;
    if (Pt.X = -1) and (Pt.Y = -1) then
    begin
      Pt.X := 0;
      Pt.Y := 0;
      Pt := ClientToScreen(Pt);
    end;
    PM.Popup(Pt.X, Pt.Y);
    Message.Result := 1;
  end;
end;

{ TCubxCustomDockableWindow - sizing hooks (base implementations) }

procedure TCubxCustomDockableWindow.GetMinShrinkSize(
  var AMinimumSize: Integer);
begin
  { Base: no minimum shrink size }
end;

function TCubxCustomDockableWindow.GetFloatingWindowParentClass
  : TCubxFloatingWindowParentClass;
begin
  Result := TCubxFloatingWindowParent;
end;

procedure TCubxCustomDockableWindow.GetMinMaxSize(var AMinClientWidth,
  AMinClientHeight, AMaxClientWidth, AMaxClientHeight: Integer);
begin
  { Base: no limits }
end;

function TCubxCustomDockableWindow.GetShrinkMode: TCubxShrinkMode;
begin
  Result := tbsmNone;
end;

procedure TCubxCustomDockableWindow.ResizeBegin(SizeHandle: TCubxSizeHandle);
begin
  { Base: nothing to do }
end;

procedure TCubxCustomDockableWindow.ResizeTrack(var Rect: TRect;
  const OrigRect: TRect);
begin
  { Base: no constraints }
end;

procedure TCubxCustomDockableWindow.ResizeTrackAccept;
begin
  { Base: nothing to do }
end;

procedure TCubxCustomDockableWindow.ResizeEnd;
begin
  { Base: nothing to do }
end;

procedure TCubxCustomDockableWindow.DoDockChangingHidden(NewFloating: Boolean;
  DockingTo: TCubxDock);
begin
  if not (csDestroying in ComponentState) and
    Assigned(FOnDockChangingHidden) then
    FOnDockChangingHidden(Self, NewFloating, DockingTo);
end;


{ TCubxBackground }

type
  PNotifyEvent = ^TNotifyEvent;

constructor TCubxBackground.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FBkColor := clBtnFace;
  FBitmap := TBitmap.Create;
  FBitmap.OnChange := @BitmapChanged;
end;

destructor TCubxBackground.Destroy;
var
  I: Integer;
begin
  inherited Destroy;
  FBitmapCache.Free;
  FBitmap.Free;
  if Assigned(FNotifyList) then
  begin
    for I := FNotifyList.Count - 1 downto 0 do
      Dispose(PNotifyEvent(FNotifyList[I]));
    FNotifyList.Free;
  end;
end;

procedure TCubxBackground.BitmapChanged(Sender: TObject);
var
  I: Integer;
  E: TNotifyEvent;
begin
  { Erase the cache and notify }
  FreeAndNil(FBitmapCache);
  if Assigned(FNotifyList) then
    for I := 0 to FNotifyList.Count - 1 do
    begin
      E := PNotifyEvent(FNotifyList[I])^;
      E(Self);
    end;
end;

procedure TCubxBackground.Draw(DC: HDC; const DrawRect: TRect);
var
  R2: TRect;
  SaveIndex: Integer;
  DC2: HDC;
  Brush: HBRUSH;
  P: TPoint;
begin
  if FBitmapCache = nil then
  begin
    FBitmapCache := TBitmap.Create;
    FBitmapCache.Width := FBitmap.Width;
    FBitmapCache.Height := FBitmap.Height;
    if (FBitmap.Width > 0) and (FBitmap.Height > 0) then
      FBitmapCache.Canvas.Draw(0, 0, FBitmap);
  end;

  SaveIndex := SaveDC(DC);
  try
    if (FBitmapCache.Width = 8) and (FBitmapCache.Height = 8) then
    begin
      { Use a pattern brush to draw 8x8 bitmaps }
      Brush := CreatePatternBrush(FBitmapCache.Handle);
      Windows.GetWindowOrgEx(DC, P);
      Windows.SetBrushOrgEx(DC, DrawRect.Left - P.X, DrawRect.Top - P.Y, nil);
      FillRect(DC, DrawRect, Brush);
      DeleteObject(Brush);
    end
    else
    begin
      { BitBlt is faster than pattern brushes on large bitmaps; tile it }
      DC2 := CreateCompatibleDC(DC);
      SelectObject(DC2, FBitmapCache.Handle);
      R2 := DrawRect;
      while R2.Left < R2.Right do
      begin
        while R2.Top < R2.Bottom do
        begin
          BitBlt(DC, R2.Left, R2.Top, FBitmapCache.Width,
            FBitmapCache.Height, DC2, 0, 0, SRCCOPY);
          Inc(R2.Top, FBitmapCache.Height);
        end;
        R2.Top := DrawRect.Top;
        Inc(R2.Left, FBitmapCache.Width);
      end;
    end;
  finally
    if DC2 <> 0 then
      DeleteDC(DC2);
    RestoreDC(DC, SaveIndex);
  end;
end;

procedure TCubxBackground.SysColorChanged;
begin
  if FTransparent and (FBkColor < 0) then
    BitmapChanged(nil);
end;

function TCubxBackground.UsingBackground: Boolean;
begin
  Result := (FBitmap.Width <> 0) and (FBitmap.Height <> 0);
end;

procedure TCubxBackground.RegisterChanges(Proc: TNotifyEvent);
var
  I: Integer;
  P: PNotifyEvent;
begin
  if FNotifyList = nil then
    FNotifyList := TList.Create;
  for I := 0 to FNotifyList.Count - 1 do
    if CubxMethodsEqual(TMethod(PNotifyEvent(FNotifyList[I])^),
      TMethod(Proc)) then
      Exit;
  FNotifyList.Expand;
  New(P);
  P^ := Proc;
  FNotifyList.Add(P);
end;

procedure TCubxBackground.UnregisterChanges(Proc: TNotifyEvent);
var
  I: Integer;
  P: PNotifyEvent;
begin
  if FNotifyList = nil then
    Exit;
  for I := 0 to FNotifyList.Count - 1 do
  begin
    P := PNotifyEvent(FNotifyList[I]);
    if CubxMethodsEqual(TMethod(P^), TMethod(Proc)) then
    begin
      FNotifyList.Delete(I);
      Dispose(P);
      Break;
    end;
  end;
end;

procedure TCubxBackground.SetBkColor(Value: TColor);
begin
  if FBkColor <> Value then
  begin
    FBkColor := Value;
    if FTransparent then
      BitmapChanged(nil);
  end;
end;

procedure TCubxBackground.SetBitmap(Value: TBitmap);
begin
  FBitmap.Assign(Value);
end;

procedure TCubxBackground.SetTransparent(Value: Boolean);
begin
  if FTransparent <> Value then
  begin
    FTransparent := Value;
    BitmapChanged(nil);
  end;
end;


{ ------------------------------------------------------------------ }
{ Position persistence                                                  }
{ ------------------------------------------------------------------ }

procedure CubxCustomLoadPositions(const OwnerComponent: TComponent;
  const ReadIntProc: TCubxPositionReadIntProc;
  const ReadStringProc: TCubxPositionReadStringProc;
  const ExtraData: TCubxPositionExtraData);
var
  Rev: Integer;

  function FindDock(const AName: String): TCubxDock;
  var
    I: Integer;
  begin
    Result := nil;
    for I := 0 to OwnerComponent.ComponentCount - 1 do
      if (OwnerComponent.Components[I] is TCubxDock) and
        (CompareText(OwnerComponent.Components[I].Name, AName) = 0) then
      begin
        Result := TCubxDock(OwnerComponent.Components[I]);
        Break;
      end;
  end;

  procedure ReadValues(const ToolWindow: TCubxCustomDockableWindow;
    const NewDock: TCubxDock);
  var
    P: TPoint;
    Data: TCubxReadPositionData;
    LastDockName: String;
    ADock: TCubxDock;
  begin
    with ToolWindow do
    begin
      DockRow := ReadIntProc(Name, rvDockRow, DockRow, ExtraData);
      DockPos := ReadIntProc(Name, rvDockPos, DockPos, ExtraData);
      P.X := ReadIntProc(Name, rvFloatLeft, 0, ExtraData);
      P.Y := ReadIntProc(Name, rvFloatTop, 0, ExtraData);
      Data.ReadIntProc := ReadIntProc;
      Data.ReadStringProc := ReadStringProc;
      Data.ExtraData := ExtraData;
      { Set FloatingPosition before calling ReadPositionData so that
        subclasses can rely on it }
      FloatingPosition := P;
      ReadPositionData(Data);
      if Assigned(NewDock) then
        Parent := NewDock
      else
      begin
        Floating := True;
        MoveOnScreen(True);
        if (Rev >= 3) and UseLastDock then
        begin
          LastDockName := ReadStringProc(Name, rvLastDock, '', ExtraData);
          if LastDockName <> '' then
          begin
            ADock := FindDock(LastDockName);
            if Assigned(ADock) then
              LastDock := ADock;
          end;
        end;
      end;
      Arrange;
      DoneReadingPositionData(Data);
    end;
  end;

var
  DocksDisabled: TList;
  I: Integer;
  ToolWindow: TComponent;
  ADock: TCubxDock;
  DockedToName: String;
begin
  DocksDisabled := TList.Create;
  try
    with OwnerComponent do
      for I := 0 to ComponentCount - 1 do
        if Components[I] is TCubxDock then
        begin
          TCubxDock(Components[I]).BeginUpdate;
          DocksDisabled.Add(Components[I]);
        end;

    for I := 0 to OwnerComponent.ComponentCount - 1 do
    begin
      ToolWindow := OwnerComponent.Components[I];
      if ToolWindow is TCubxCustomDockableWindow then
        with TCubxCustomDockableWindow(ToolWindow) do
        begin
          { Skip tool windows that are neither docked nor floating }
          if Name = '' then
            Continue;
          Rev := ReadIntProc(Name, rvRev, 0, ExtraData);
          if Rev = rdCurrentRev then
          begin
            Visible := ReadIntProc(Name, rvVisible, Ord(Visible),
              ExtraData) <> 0;
            DockedToName := ReadStringProc(Name, rvDockedTo, '', ExtraData);
            if DockedToName <> '' then
            begin
              if DockedToName <> rdDockedToFloating then
              begin
                ADock := FindDock(DockedToName);
                if (ADock <> nil) and ADock.AllowDrag then
                  ReadValues(TCubxCustomDockableWindow(ToolWindow), ADock);
              end
              else
                ReadValues(TCubxCustomDockableWindow(ToolWindow), nil);
            end;
          end;
        end;
    end;
  finally
    for I := DocksDisabled.Count - 1 downto 0 do
      TCubxDock(DocksDisabled[I]).EndUpdate;
    DocksDisabled.Free;
  end;
end;

procedure CubxCustomSavePositions(const OwnerComponent: TComponent;
  const WriteIntProc: TCubxPositionWriteIntProc;
  const WriteStringProc: TCubxPositionWriteStringProc;
  const ExtraData: TCubxPositionExtraData);
var
  I: Integer;
  N, L: String;
  Data: TCubxWritePositionData;
begin
  for I := 0 to OwnerComponent.ComponentCount - 1 do
    if OwnerComponent.Components[I] is TCubxCustomDockableWindow then
      with TCubxCustomDockableWindow(OwnerComponent.Components[I]) do
      begin
        if Name = '' then
          Continue;
        if Floating then
          N := rdDockedToFloating
        else
          if Docked then
          begin
            if CurrentDock.AllowDrag then
            begin
              N := CurrentDock.Name;
              if N = '' then
                raise ECubxDockError.Create(
                  'Cannot save dockable window''s position because the ' +
                  'target dock''s Name property is not set');
            end
            else
              N := '';
          end
          else
            Continue;  { skip if it's neither floating nor docked }
        L := '';
        if Assigned(LastDock) then
          L := LastDock.Name;
        WriteIntProc(Name, rvRev, rdCurrentRev, ExtraData);
        WriteIntProc(Name, rvVisible, Ord(Visible), ExtraData);
        WriteStringProc(Name, rvDockedTo, N, ExtraData);
        WriteStringProc(Name, rvLastDock, L, ExtraData);
        WriteIntProc(Name, rvDockRow, DockRow, ExtraData);
        WriteIntProc(Name, rvDockPos, DockPos, ExtraData);
        WriteIntProc(Name, rvFloatLeft, FloatingPosition.X, ExtraData);
        WriteIntProc(Name, rvFloatTop, FloatingPosition.Y, ExtraData);
        Data.WriteIntProc := WriteIntProc;
        Data.WriteStringProc := WriteStringProc;
        Data.ExtraData := ExtraData;
        WritePositionData(Data);
      end;
end;

{ --- Ini-file persistence ------------------------------------------- }

type
  { Internal carrier passed as the persistence ExtraData pointer. The
    fields are public because FPC has no unit-wide private visibility
    (the legacy design relied on that for its callback helpers). }
  TCubxIniReadWriteData = class
  public
    IniFile: TCustomIniFile;
    SectionNamePrefix: String;
  end;

function CubxIniReadInt(const ToolbarName, Value: String;
  const Default: Longint; const ExtraData: TCubxPositionExtraData): Longint;
begin
  Result := TCubxIniReadWriteData(ExtraData).IniFile.ReadInteger(
    TCubxIniReadWriteData(ExtraData).SectionNamePrefix + ToolbarName,
    Value, Default);
end;

function CubxIniReadString(const ToolbarName, Value, Default: String;
  const ExtraData: TCubxPositionExtraData): String;
begin
  Result := TCubxIniReadWriteData(ExtraData).IniFile.ReadString(
    TCubxIniReadWriteData(ExtraData).SectionNamePrefix + ToolbarName,
    Value, Default);
end;

procedure CubxIniWriteInt(const ToolbarName, Value: String;
  const Data: Longint; const ExtraData: TCubxPositionExtraData);
begin
  TCubxIniReadWriteData(ExtraData).IniFile.WriteInteger(
    TCubxIniReadWriteData(ExtraData).SectionNamePrefix + ToolbarName,
    Value, Data);
end;

procedure CubxIniWriteString(const ToolbarName, Value, Data: String;
  const ExtraData: TCubxPositionExtraData);
begin
  TCubxIniReadWriteData(ExtraData).IniFile.WriteString(
    TCubxIniReadWriteData(ExtraData).SectionNamePrefix + ToolbarName,
    Value, Data);
end;

procedure CubxIniLoadPositions(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String);
var
  Data: TCubxIniReadWriteData;
begin
  Data := TCubxIniReadWriteData.Create;
  try
    Data.IniFile := IniFile;
    Data.SectionNamePrefix := SectionNamePrefix;
    CubxCustomLoadPositions(OwnerComponent, @CubxIniReadInt,
      @CubxIniReadString, Data);
  finally
    Data.Free;
  end;
end;

procedure CubxIniLoadPositions(const OwnerComponent: TComponent;
  const Filename, SectionNamePrefix: String);
var
  IniFile: TIniFile;
begin
  IniFile := TIniFile.Create(Filename);
  try
    CubxIniLoadPositions(OwnerComponent, IniFile, SectionNamePrefix);
  finally
    IniFile.Free;
  end;
end;

procedure CubxIniSavePositions(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String);
var
  Data: TCubxIniReadWriteData;
begin
  Data := TCubxIniReadWriteData.Create;
  try
    Data.IniFile := IniFile;
    Data.SectionNamePrefix := SectionNamePrefix;
    CubxCustomSavePositions(OwnerComponent, @CubxIniWriteInt,
      @CubxIniWriteString, Data);
  finally
    Data.Free;
  end;
end;

procedure CubxIniSavePositions(const OwnerComponent: TComponent;
  const Filename, SectionNamePrefix: String);
var
  IniFile: TIniFile;
begin
  IniFile := TIniFile.Create(Filename);
  try
    CubxIniSavePositions(OwnerComponent, IniFile, SectionNamePrefix);
  finally
    IniFile.Free;
  end;
end;

{ --- Registry persistence -------------------------------------------- }
{ FPC's IniFiles unit has no TRegIniFile (that lives in the fcl-registry
  package), so the registry routines below use the raw Win32 registry API
  directly. Integers are stored as REG_DWORD and strings as REG_SZ; each
  dockable window gets one subkey (named after the window) below
  BaseRegistryKey. }

type
  TCubxRegAccess = record
    RootKey: HKEY;
    BaseKey: String;
  end;
  PTCubxRegAccess = ^TCubxRegAccess;

function CubxRegOpenSection(const Access: PTCubxRegAccess;
  const SectionName: String; const CreateIfMissing: Boolean;
  var Key: HKEY): Boolean;
var
  FullKey: String;
  Res: LongInt;
begin
  FullKey := Access^.BaseKey;
  if (FullKey <> '') and (FullKey[Length(FullKey)] <> '\') then
    FullKey := FullKey + '\';
  FullKey := FullKey + SectionName;
  if CreateIfMissing then
    Res := RegCreateKeyEx(Access^.RootKey, PChar(FullKey), 0, nil, 0,
      KEY_WRITE, nil, Key, nil)
  else
    Res := RegOpenKeyEx(Access^.RootKey, PChar(FullKey), 0,
      KEY_QUERY_VALUE, Key);
  Result := (Res = ERROR_SUCCESS) and (Key <> 0);
end;

function CubxRegReadInt(const ToolbarName, Value: String;
  const Default: Longint; const ExtraData: TCubxPositionExtraData): Longint;
var
  Access: PTCubxRegAccess;
  Key: HKEY;
  Typ: DWORD;
  Data: DWORD;
  DataSize: DWORD;
begin
  Result := Default;
  Access := PTCubxRegAccess(ExtraData);
  if not CubxRegOpenSection(Access, ToolbarName, False, Key) then Exit;
  try
    DataSize := SizeOf(Data);
    if RegQueryValueEx(Key, PChar(Value), nil, @Typ, @Data,
        @DataSize) = ERROR_SUCCESS then
    begin
      if Typ = REG_DWORD then
        Result := Longint(Data);
    end;
  finally
    RegCloseKey(Key);
  end;
end;

function CubxRegReadString(const ToolbarName, Value, Default: String;
  const ExtraData: TCubxPositionExtraData): String;
var
  Access: PTCubxRegAccess;
  Key: HKEY;
  Typ: DWORD;
  DataSize: DWORD;
  Buf: array[0..2047] of Char;
begin
  Result := Default;
  Access := PTCubxRegAccess(ExtraData);
  if not CubxRegOpenSection(Access, ToolbarName, False, Key) then Exit;
  try
    DataSize := SizeOf(Buf) - 1;
    if RegQueryValueEx(Key, PChar(Value), nil, @Typ, @Buf,
        @DataSize) = ERROR_SUCCESS then
    begin
      if Typ = REG_SZ then
        Result := StrPas(PChar(@Buf));
    end;
  finally
    RegCloseKey(Key);
  end;
end;

procedure CubxRegWriteInt(const ToolbarName, Value: String;
  const Data: Longint; const ExtraData: TCubxPositionExtraData);
var
  Access: PTCubxRegAccess;
  Key: HKEY;
  D: DWORD;
begin
  Access := PTCubxRegAccess(ExtraData);
  if not CubxRegOpenSection(Access, ToolbarName, True, Key) then Exit;
  try
    D := DWORD(Data);
    RegSetValueEx(Key, PChar(Value), 0, REG_DWORD, @D, SizeOf(D));
  finally
    RegCloseKey(Key);
  end;
end;

procedure CubxRegWriteString(const ToolbarName, Value, Data: String;
  const ExtraData: TCubxPositionExtraData);
var
  Access: PTCubxRegAccess;
  Key: HKEY;
  S: PChar;
begin
  Access := PTCubxRegAccess(ExtraData);
  if not CubxRegOpenSection(Access, ToolbarName, True, Key) then Exit;
  try
    S := PChar(Data);
    RegSetValueEx(Key, PChar(Value), 0, REG_SZ, S,
      (Length(Data) + 1) * SizeOf(Char));
  finally
    RegCloseKey(Key);
  end;
end;

procedure CubxRegLoadPositions(const OwnerComponent: TComponent;
  const RootKey: HKEY; const BaseRegistryKey: String);
var
  Access: TCubxRegAccess;
begin
  Access.RootKey := RootKey;
  Access.BaseKey := BaseRegistryKey;
  CubxCustomLoadPositions(OwnerComponent, @CubxRegReadInt,
    @CubxRegReadString, @Access);
end;

procedure CubxRegSavePositions(const OwnerComponent: TComponent;
  const RootKey: HKEY; const BaseRegistryKey: String);
var
  Access: TCubxRegAccess;
begin
  Access.RootKey := RootKey;
  Access.BaseKey := BaseRegistryKey;
  CubxCustomSavePositions(OwnerComponent, @CubxRegWriteInt,
    @CubxRegWriteString, @Access);
end;

end.
