# CubxDock

Dock engine: dock windows, dockable-window base, NC painting, floating windows and position persistence.

**Source:** `source/CubxDock.pas`  
**Uses (interface):** Windows, SysUtils, Classes, Graphics, Controls, Forms, IniFiles, LCLType, LMessages, CubxCommon

**Public types/classes declared:** `ECubxDockError`, `TCubxDockBoundLinesValues`, `TCubxDockBoundLines`, `TCubxDockableTo`, `TCubxCustomDockableWindow`, `TCubxBasicBackground`, `TCubxInsertRemoveEvent`, `TCubxRequestDockEvent`, `TCubxDock`, `TCubxToolWindowNCRedrawWhatElement`, `TCubxToolWindowNCRedrawWhat`, `TCubxFloatingWindowParentClass`, `TCubxFloatingWindowParent`, `TCubxDockChangingEvent`, `TCubxDockMode`, `TCubxSizeHandle`, `TCubxReadPositionData`, `TCubxWritePositionData`, `TCubxDockableWindowStyles`, `TCubxBackground`

**Unit routines:** `CubxRegLoadPositions`, `CubxRegSavePositions`, `CubxIniLoadPositions`, `CubxIniSavePositions`, `CubxCustomLoadPositions`, `CubxCustomSavePositions`, `CubxGetDockTypeOf`, `CubxGetToolWindowParentForm`, `CubxValidToolWindowParentForm`, `CubxSelectNCUpdateRgn`, `CubxRecalcNCArea`

## Interface declarations

```pascal
uses
  Windows, SysUtils, Classes, Graphics, Controls, Forms, IniFiles,
  LCLType, LMessages, CubxCommon;

const

  CUBX_HT_CUBXDOCK_BORDER = 2000;
  CUBX_HT_CUBXDOCK_CLOSE = 2001;
  CUBX_HT_CUBXDOCK_CAPTION = 2002;

type
  ECubxDockError = class(Exception);

  TCubxCustomForm = TCustomForm;

  TCubxDockBoundLinesValues = (blTop, blBottom, blLeft, blRight);
  TCubxDockBoundLines = set of TCubxDockBoundLinesValues;

  TCubxDockableTo = set of TCubxDockPosition;

  TCubxCustomDockableWindow = class;
  TCubxBasicBackground = class;

  TCubxInsertRemoveEvent = procedure(Sender: TObject; Inserting: Boolean;
    Bar: TCubxCustomDockableWindow) of object;
  TCubxRequestDockEvent = procedure(Sender: TObject;
    Bar: TCubxCustomDockableWindow; var Accept: Boolean) of object;

  TCubxDock = class(TCustomControl)
  private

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

    FDisableArrangeToolbars: Integer;
    FArrangeToolbarsNeeded: Boolean;
    FNonClientWidth, FNonClientHeight: Integer;
    DockList: TList;

    DockVisibleList: TList;

    procedure SetAllowDrag(Value: Boolean);
    procedure SetBackground(Value: TCubxBasicBackground);
    procedure SetBackgroundOnToolbars(Value: Boolean);
    procedure SetBoundLines(Value: TCubxDockBoundLines);
    procedure SetFixAlign(Value: Boolean);
    procedure SetPosition(Value: TCubxDockPosition);

    function GetToolbarCount: Integer;
    function GetToolbars(Index: Integer): TCubxCustomDockableWindow;

    procedure BackgroundChanged(Sender: TObject);
    procedure ChangeDockList(const Insert: Boolean;
      const Bar: TCubxCustomDockableWindow);
    procedure ChangeWidthHeight(const NewWidth, NewHeight: Integer);
    function GetDesignModeRowOf(const XY: Integer): Integer;
    procedure RelayMsgToFloatingBars(var Message: TLMessage);
    function ToolbarVisibleOnDock(const AToolbar: TCubxCustomDockableWindow): Boolean;
    procedure ToolbarVisibilityChanged(const Bar: TCubxCustomDockableWindow;
      const ForceRemove: Boolean);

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

  TCubxToolWindowNCRedrawWhatElement = (twrdBorder, twrdCaption,
    twrdCloseButton);
  TCubxToolWindowNCRedrawWhat = set of TCubxToolWindowNCRedrawWhatElement;

  TCubxFloatingWindowParentClass = class of TCubxFloatingWindowParent;
  TCubxFloatingWindowParent = class(TCustomForm)
  private
    FCloseButtonDown: Boolean;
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

    procedure CreateWnd; override;
    procedure DestroyHandle; override;
    procedure DrawNCArea(const DrawToDC: Boolean; const ADC: HDC;
      const Clip: HRGN;
      RedrawWhat: TCubxToolWindowNCRedrawWhat); dynamic;

    procedure WMClose(var Message: TLMessage); message LM_CLOSEQUERY;
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
    property DockableWindow: TCubxCustomDockableWindow read FDockableWindow;
    property CloseButtonDown: Boolean read FCloseButtonDown;
  public
    property ParentForm: TCubxCustomForm read FParentForm;
  end;

  TCubxDockChangingEvent = procedure(Sender: TObject; Floating: Boolean;
    DockingTo: TCubxDock) of object;
  TCubxDockMode = (dmCanFloat, dmCannotFloat, dmCannotFloatOrChangeDocks);
  TCubxSizeHandle = (twshLeft, twshRight, twshTop, twshTopLeft,
    twshTopRight, twshBottom, twshBottomLeft, twshBottomRight);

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

    FUpdatingBounds,

    FDisableArrange,
    FDisableOnMove,

    FHidden: Integer;

    FArrangeNeeded, FMoved: Boolean;
    FInactiveCaption: Boolean;

    FFloatingPosition: TPoint;
    FSavedAtRunTime: Boolean;
    FCaption: String;
    FDragMode, FDragSplitting, FDragCanSplit: Boolean;
    FSmoothDragging: Boolean;

    FCloseButtonDown: Boolean;
    FCloseButtonHover: Boolean;
    FFloatParent: TCubxFloatingWindowParent;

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

    FDockForms: TList;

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

    procedure CreateParams(var Params: TCreateParams); override;

    procedure CreateWnd; override;
    procedure DestroyHandle; override;
    procedure DefineProperties(Filer: TFiler); override;
    procedure Loaded; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
    procedure SetParent(AParent: TWinControl); override;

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

procedure CubxSelectNCUpdateRgn(Wnd: HWND; DC: HDC; Rgn: HRGN);

procedure CubxRecalcNCArea(const Ctl: TWinControl);
```
