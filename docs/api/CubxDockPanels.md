# CubxDockPanels

Dockable-panel system: MultiDock containers, dockable panels and splitter bars.

**Source:** `source/CubxDockPanels.pas`  
**Uses (interface):** Windows, Classes, SysUtils, Controls, Graphics, ImgList, Forms, ExtCtrls, ComCtrls, IniFiles, Types, LCLType, LMessages, CubxDpi, CubxCommon, CubxDock, CubxItem, CubxToolbar, CubxSkinItems, CubxToolWindow, CubxSkins

**Public types/classes declared:** `TCubxCustomDockablePanel`, `TCubxCustomSplitter`, `TCubxDockStateRec`, `TCubxDockPanelPosition`, `TCubxDpResizeType`, `TCubxWindowStateChangedEvent`, `TCubxCustomMultiDock`, `TCubxMultiDock`, `TCubxDockablePanelButtonOptions`, `TCubxDockablePanelToolbar`, `TCubxDockablePanel`, `TCubxSplitter`

**Unit routines:** `CubxDockPanelIniLoadPositions`, `CubxDockPanelIniSavePositions`

## Interface declarations

```pascal
uses
  Windows, Classes, SysUtils, Controls, Graphics, ImgList, Forms,
  ExtCtrls, ComCtrls, IniFiles, Types, LCLType, LMessages,
  CubxDpi, CubxCommon, CubxDock, CubxItem, CubxToolbar, CubxSkinItems,
  CubxToolWindow, CubxSkins;

type
  TCubxCustomDockablePanel = class;
  TCubxCustomSplitter = class;

  TCubxDockStateRec = record
    DockedState: TWindowState;
    RestoreSize: Integer;

    MinimizedHeight: Integer;
  end;

  TCubxDockPanelPosition = (
    dpxLeft,
    dpxTop,
    dpxRight,
    dpxBottom,
    dpxClient
  );

  TCubxDpResizeType = (
    dprtManualResize,

    dprtMinimizeOrRestore,

    dprtSplitResize,

    dprtAppendResize

  );

  TCubxWindowStateChangedEvent = procedure(Sender: TObject;
    AWindowState: TWindowState) of object;

  TCubxCustomMultiDock = class(TCubxDock)
  private
    FAutoSplitterVisibility: Boolean;
    FLimitToOneRow: Boolean;
    FLastSplitter: TCubxCustomSplitter;
    FPosition: TCubxDockPanelPosition;
    FReadingPositionData: Boolean;
    FUpdatingLateralSize: Boolean;
    FOnInsertRemoveBar: TCubxInsertRemoveEvent;
    FOnRequestDock: TCubxRequestDockEvent;
    procedure UpdateDPLateralSize(AWidth, AHeight: Integer);
    procedure SetPosition(const Value: TCubxDockPanelPosition);
    procedure SetLimitToOneRow(const Value: Boolean);
  protected
    procedure AlignControls(AControl: TControl; var Rect: TRect); override;
    procedure DoInsertRemoveBar(Sender: TObject; Inserting: Boolean;
      Bar: TCubxCustomDockableWindow); virtual;

    procedure DoRequestDock(Sender: TObject; Bar: TCubxCustomDockableWindow;
      var Accept: Boolean); virtual;

    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;

    procedure InsertingOnEmptyDock(Splitter: TControl);
    function GetAdjacentSplitter(SpacingDelta: Integer = 1): TCubxCustomSplitter;
    property ReadingPositionData: Boolean read FReadingPositionData;
  public
    constructor Create(AOwner: TComponent); override;
    function IsVertical: Boolean;
    procedure GetDockablePanelList(DPList: TList);
    procedure GetDockablePanelDockIndex(DPList: TList;
      DP: TCubxCustomDockablePanel; out DPDockIndex: Integer);
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); override;
    procedure UpdateDockablePanelsDockPos;
    property UpdatingLateralSize: Boolean read FUpdatingLateralSize;
  published

    property LimitToOneRow: Boolean read FLimitToOneRow
      write SetLimitToOneRow default True;
    property Position: TCubxDockPanelPosition read FPosition
      write SetPosition default dpxLeft;
    property AutoSplitterVisibility: Boolean read FAutoSplitterVisibility
      write FAutoSplitterVisibility default True;

    property OnInsertRemoveBar: TCubxInsertRemoveEvent read FOnInsertRemoveBar
      write FOnInsertRemoveBar;

    property OnRequestDock: TCubxRequestDockEvent read FOnRequestDock
      write FOnRequestDock;
  end;

  TCubxMultiDock = class(TCubxCustomMultiDock);

  TCubxDockablePanelButtonOptions = class(TCubxSkinButtonOptions)
  protected
    FDockablePanel: TCubxCustomDockablePanel;
    procedure ButtonsClick(Sender: TObject); override;
    procedure CreateButtons; override;
    function Restoring(B: TCubxSkinCustomItem): Boolean; override;
    procedure SetupButton(B: TCubxSkinCustomItem); override;
  public
    constructor Create(AParent: TWinControl); override;
  published
    property Maximize default False;
    property Minimize default False;
    property TitleBarMaxSize default 19;
  end;

  TCubxDockablePanelToolbar = class(TCubxSkinToolbar)
  protected
    function CanItemClick(Item: TCubxItem; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer): Boolean; override;
    function GetItemsTextColor(State: TCubxSkinStatesType): TColor; override;
    function GetRightAlignMargin: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
    function GetParentDockablePanel: TCubxCustomDockablePanel;
  end;

  TCubxCustomDockablePanel = class(TCubxSkinCustomToolWindow, ICubxItems)
  private
    FDefaultDockedSize: Integer;
    FFixedDockedSize: Boolean;
    FFloatingClientHeight: Integer;
    FFloatingClientWidth: Integer;
    FIsDockedMoving: Boolean;
    FIsManualSizing: Boolean;
    FLoadedBarSize: TSize;
    FLoadedDockPos: Integer;
    FLoadedState: TWindowState;
    FOptions: TCubxDockablePanelButtonOptions;
    FShowCaption: Boolean;
    FShowCaptionWhenDocked: Boolean;
    FShowVerticalCaption: Boolean;
    FOnDrawCaptionPanel: TCubxDrawEvent;
    FOnWindowStateChanged: TCubxWindowStateChangedEvent;
    function CanSplitResize(EdgePosition: TCubxDockPosition): Boolean;
    procedure DockRequestDock(Sender: TObject;
      Bar: TCubxCustomDockableWindow; var Accept: Boolean);
    procedure DockResize(Sender: TObject);
    function InternalMaximize(Restore: Boolean): Boolean;
    procedure UpdateTitleBarRotation;
    function GetCaptionPanelSize: TPoint;
    function GetEffectiveHeight: Integer;
    function GetEffectiveWidth: Integer;
    function GetFloatingClientHeight: Integer;
    function GetFloatingClientWidth: Integer;
    function GetImages: TCustomImageList;
    function GetItems: TCubxItem;
    function GetRootItems: TCubxRootItem;
    function GetToolbar: TCubxSkinToolbar;
    function GetView: TCubxToolbarView;
    procedure SetDefaultDockedSize(Value: Integer);
    procedure SetEffectiveHeight(const Value: Integer);
    procedure SetEffectiveWidth(const Value: Integer);
    procedure SetFloatingClientHeight(const Value: Integer);
    procedure SetFloatingClientWidth(const Value: Integer);
    procedure SetImages(const Value: TCustomImageList);
    procedure SetShowCaption(const Value: Boolean);
    procedure SetShowCaptionWhenDocked(const Value: Boolean);
    procedure SetShowVerticalCaption(const Value: Boolean);
    procedure CMTextChanged(var Message: TLMessage); message CM_TEXTCHANGED;
    procedure WMNCCalcSize(var Message: TLMessage); message WM_NCCALCSIZE;
    procedure WMNCHitTest(var Message: TLMessage); message LM_NCHITTEST;
    procedure WMNCLButtonDown(var Message: TLMessage);
      message WM_NCLBUTTONDOWN;
    procedure WMSetCursor(var Message: TLMessage); message WM_SETCURSOR;
  protected
    FPanel: TPanel;
    FToolbarDock: TCubxSkinDock;
    FToolbar: TCubxDockablePanelToolbar;
    FState: TCubxDockStateRec;

    procedure ChangeScale(M, D: Integer); override;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure Loaded; override;
    procedure SetParent(AParent: TWinControl); override;

    procedure BeginDockedMoving;
    procedure BeginSplitResizing(HitTest: Integer);
    procedure ConstrainedResize(var MinWidth, MinHeight, MaxWidth,
      MaxHeight: TConstraintSize); override;
    procedure DoWindowStateChanged(AWindowState: TWindowState); virtual;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure Resize; override;

    procedure DoDrawCaptionPanel(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;
    procedure DockDrawBackground(Sender: TObject; ACanvas: TCanvas;
      ARect: TRect; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); virtual;
    procedure ToolbarDrawBackground(Sender: TObject; ACanvas: TCanvas;
      ARect: TRect; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); virtual;
    procedure InternalDrawBackground(ACanvas: TCanvas; ARect: TRect;
      PaintOnNCArea: Boolean; PaintBorders: Boolean = True); override;

    property DefaultDockedSize: Integer read FDefaultDockedSize
      write SetDefaultDockedSize default 0;
    property FixedDockedSize: Boolean read FFixedDockedSize
      write FFixedDockedSize default False;
    property Images: TCustomImageList read GetImages write SetImages;
    property Items: TCubxRootItem read GetRootItems;
    property Options: TCubxDockablePanelButtonOptions read FOptions
      write FOptions;
    property ShowCaption: Boolean read FShowCaption write SetShowCaption
      default True;
    property ShowCaptionWhenDocked: Boolean read FShowCaptionWhenDocked
      write SetShowCaptionWhenDocked default True;
    property ShowVerticalCaption: Boolean read FShowVerticalCaption
      write SetShowVerticalCaption default False;
    property OnDrawCaptionPanel: TCubxDrawEvent read FOnDrawCaptionPanel
      write FOnDrawCaptionPanel;
    property OnWindowStateChanged: TCubxWindowStateChangedEvent
      read FOnWindowStateChanged write FOnWindowStateChanged;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    procedure GetChildren(Proc: TGetChildProc; Root: TComponent); override;
    procedure DoneReadingPositionData(
      const Data: TCubxReadPositionData); override;
    procedure ReadPositionData(const Data: TCubxReadPositionData); override;
    procedure WritePositionData(const Data: TCubxWritePositionData); override;
    function IsResizable: Boolean;
    function IsVerticalTitleBar: Boolean;
    function Maximize: Boolean; virtual;
    function Maximized: Boolean;
    function Minimize: Boolean; virtual;
    function Minimized: Boolean;
    function Restore: Boolean; virtual;
    function SizeToggle(ToMaximize: Boolean): Boolean;

    property CaptionPanelSize: TPoint read GetCaptionPanelSize;
    property EffectiveWidth: Integer read GetEffectiveWidth
      write SetEffectiveWidth;
    property EffectiveHeight: Integer read GetEffectiveHeight
      write SetEffectiveHeight;
    property FloatingClientHeight: Integer read GetFloatingClientHeight
      write SetFloatingClientHeight;
    property FloatingClientWidth: Integer read GetFloatingClientWidth
      write SetFloatingClientWidth;
    property Toolbar: TCubxSkinToolbar read GetToolbar;
    property View: TCubxToolbarView read GetView;
  end;

  TCubxDockablePanel = class(TCubxCustomDockablePanel)
  published
    property ActivateParent;
    property Align;
    property Anchors;
    property CurrentDock;
    property DefaultDock;
    property DockableTo;
    property DockMode;
    property DockPos;
    property DockRow;
    property FloatingMode;
    property Font;
    property HideWhenInactive;
    property LastDock;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property Resizable;
    property ShowHint;
    property TabOrder;
    property UseLastDock;
    property Visible;

    property Height stored True;
    property Width stored True;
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

    property DefaultDockedSize;
    property FixedDockedSize;
    property Images;
    property Items;
    property Options;
    property ShowCaption;
    property ShowCaptionWhenDocked;
    property ShowVerticalCaption;
    property OnDrawCaptionPanel;
    property OnWindowStateChanged;
  end;

  TCubxCustomSplitter = class(TCustomControl)
  private
    FAutoCalcMaxSize: Boolean;
    FGripSize: Integer;
    FGripHotTrack: Boolean;
    FMouseSplitControl: TControl;
    FMouseActiveControl: TWinControl;
    FMouseBrush: TBrush;
    FMouseDownPos: TPoint;
    FMousePrevSplitControlSize: Integer;
    FMouseDownOnGrip: Boolean;
    FMouseOverGrip: Boolean;
    FMouseLineDC: HDC;
    FMouseLineVisible: Boolean;
    FMousePrevBrush: HBrush;
    FMoving: Boolean;
    FMinSize: Integer;
    FMaxSize: Integer;
    FNewSize: Integer;
    FOldSize: Integer;
    FOldKeyDown: TKeyEvent;
    FResizeStyle: TResizeStyle;
    FSplitLinePaintingPos: Integer;
    FOnDrawBackground: TCubxDrawEvent;
    FOnMoving: TCubxCanResizeEvent;
    FOnMoved: TNotifyEvent;
    function GetGripRect: TRect;
    function GetMinimized: Boolean;
    procedure SetGripSize(const Value: Integer);
    procedure SetMinSize(const Value: Integer);
    procedure UpdateControlSize(SplitControl: TControl);
    procedure MouseCalcSplitSize(X, Y: Integer; var NewSize, Split: Integer);
    procedure MouseAllocateLineDC;
    procedure MouseReleaseLineDC;
    procedure MouseDrawLine;
    procedure MouseFocusKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    function ValidateSplitControl: TControl;
    procedure CMMouseleave(var Message: TLMessage); message CM_MOUSELEAVE;
    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd); message LM_ERASEBKGND;
  protected
    FRestorePos: Integer;
    procedure ChangeScale(M, D: Integer); override;
    procedure DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;
    procedure DoMoved; virtual;
    function DoMoving(var NewSize: Integer): Boolean; virtual;
    function IsVertical: Boolean;
    procedure MouseStopSizing; dynamic;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure Paint; override;
    procedure RequestAlign; override;
    property AutoCalcMaxSize: Boolean read FAutoCalcMaxSize
      write FAutoCalcMaxSize default True;
    property Color default clNone;
    property GripSize: Integer read FGripSize write SetGripSize default 50;
    property GripHotTrack: Boolean read FGripHotTrack
      write FGripHotTrack default True;
    property MinSize: Integer read FMinSize write SetMinSize default 0;
    property ResizeStyle: TResizeStyle read FResizeStyle
      write FResizeStyle default rsUpdate;
    property OnDrawBackground: TCubxDrawEvent read FOnDrawBackground
      write FOnDrawBackground;
    property OnMoving: TCubxCanResizeEvent read FOnMoving write FOnMoving;
    property OnMoved: TNotifyEvent read FOnMoved write FOnMoved;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure ChangeSplitControlSize(NewControlSize: Integer);
    procedure InvalidateGrip;
    procedure Minimize;
    procedure Restore;
    procedure Toggle;
    property GripRect: TRect read GetGripRect;
    property Minimized: Boolean read GetMinimized;
    property MouseOverGrip: Boolean read FMouseOverGrip;
    property Moving: Boolean read FMoving;
  published
    property Align default alLeft;
    property Width default 5;
  end;

  TCubxSplitter = class(TCubxCustomSplitter)
  published
    property Align;
    property Color;
    property Constraints;
    property ParentColor;
    property PopupMenu;
    property ShowHint;
    property Visible;
    property OnClick;
    property OnContextPopup;
    property OnDblClick;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;

    property AutoCalcMaxSize;
    property GripSize;
    property MinSize;
    property ResizeStyle;
    property OnDrawBackground;
    property OnMoving;
    property OnMoved;
  end;

procedure CubxDockPanelIniLoadPositions(const OwnerComponent: TComponent;
  const Filename, SectionNamePrefix: String); overload;
procedure CubxDockPanelIniLoadPositions(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String); overload;
procedure CubxDockPanelIniSavePositions(const OwnerComponent: TComponent;
  const Filename, SectionNamePrefix: String); overload;
procedure CubxDockPanelIniSavePositions(const OwnerComponent: TComponent;
  const IniFile: TCustomIniFile; const SectionNamePrefix: String); overload;
```
