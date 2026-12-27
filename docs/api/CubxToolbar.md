# CubxToolbar

Toolbar/status/title bar engine, compound bars, chevron handling and item layout.

**Source:** `source/CubxToolbar.pas`  
**Uses (interface):** Windows, SysUtils, Classes, Graphics, Controls, Forms, ImgList, Types, LCLType, LMessages, CubxDpi, CubxCommon, CubxDock, CubxItem, CubxSkins

**Public types/classes declared:** `TCubxCustomToolbar`, `TCubxToolbarView`, `TCubxChevronItem`, `TCubxChevronItemClass`, `TCubxToolbarViewClass`, `TCubxShortCutEvent`, `TCubxChevronPriorityForNewItems`, `TCubxToolbar`, `TCubxChevronItemViewer`, `TCubxCanResizeEvent`, `TCubxCustomDragObject`, `TCubxItemDragObject`, `TCubxSkinDock`, `TCubxSkinDockClass`, `TCubxSkinToolbarView`, `TCubxAnchoredControlSize`, `TCubxSkinToolbar`, `TCubxSkinToolbarClass`, `TCubxSkinCustomContainer`, `TCubxSkinCompoundItemsControl`, `TCubxSkinCompoundBar`, `TCubxSkinStatusToolbar`, `TCubxSkinCustomStatusBar`, `TCubxSkinStatusBar`

**Unit routines:** `CubxGetBoundsRect`, `CubxGetItemViewerFromPoint`, `CubxGetRightAlignedItems`, `CubxGetDropPosItemViewer`

## Interface declarations

```pascal
uses
  Windows, SysUtils, Classes, Graphics, Controls, Forms, ImgList,
  Types, LCLType, LMessages, CubxDpi, CubxCommon, CubxDock, CubxItem,
  CubxSkins;

type
  TCubxCustomToolbar = class;
  TCubxToolbarView = class;
  TCubxChevronItem = class;

  TCubxChevronItemClass = class of TCubxChevronItem;
  TCubxToolbarViewClass = class of TCubxToolbarView;

  TCubxShortCutEvent = procedure(var Message: TWMKey; var Result: Boolean)
    of object;

  TCubxToolbarView = class(TCubxView)
  private
    FToolbar: TCubxCustomToolbar;
  protected
    procedure AutoSize(AWidth, AHeight: Integer); override;
    procedure DoUpdatePositions(var ASize: TPoint); override;
    function GetChevronItem: TCubxItem; override;
    function GetMDIButtonsItem: TCubxItem; override;
    function GetMDISystemMenuItem: TCubxItem; override;
  public
    constructor Create(AOwner: TComponent; AParentView: TCubxView;
      AParentItem: TCubxItem; AWindow: TWinControl;
      AIsToolbar, ACustomizing, AUsePriorityList: Boolean); override;
    function GetFont: TFont; override;
    procedure InvalidatePositions; override;
  end;

  TCubxChevronPriorityForNewItems = (tbcpHighest, tbcpLowest);

  TCubxCustomToolbar = class(TCubxCustomDockableWindow, ICubxItems)
  private
    FBaseSize: TPoint;
    FChevronItem: TCubxChevronItem;
    FChevronMoveItems: Boolean;
    FChevronPriorityForNewItems: TCubxChevronPriorityForNewItems;
    FDisableAlignArrange: Integer;
    FFloatingWidth: Integer;
    FIgnoreMouseLeave: Boolean;
    FItem: TCubxRootItem;
    FLastWrappedLines: Integer;
    FMenuBar: Boolean;
    FOnShortCut: TCubxShortCutEvent;
    FProcessShortCuts: Boolean;
    FShrinkMode: TCubxShrinkMode;
    FSizeData: TObject;
    FSystemFont: Boolean;
    FUpdateActions: Boolean;

    procedure CancelHover;
    function CalcChevronOffset(const ADock: TCubxDock;
      const AOrientation: TCubxViewOrientation): Integer;
    function CalcWrapOffset(const ADock: TCubxDock): Integer;
    function CreateWrapper(Index: Integer; Ctl: TControl): TCubxControlItem;
    function FindWrapper(Ctl: TControl): TCubxControlItem;
    function GetChevronHint: String;
    function GetImages: TCustomImageList;
    function GetItems: TCubxItem;
    function GetLinkSubitems: TCubxItem;
    function GetOptions: TCubxItemOptions;
    function IsChevronHintStored: Boolean;
    procedure SetChevronHint(const Value: String);
    procedure SetChevronMoveItems(Value: Boolean);
    procedure SetChevronPriorityForNewItems(
      Value: TCubxChevronPriorityForNewItems);
    procedure SetFloatingWidth(Value: Integer);
    procedure SetImages(Value: TCustomImageList);
    procedure SetLinkSubitems(Value: TCubxItem);
    procedure SetMenuBar(Value: Boolean);
    procedure SetOptions(Value: TCubxItemOptions);
    procedure SetProcessShortCuts(Value: Boolean);
    procedure SetShrinkMode(Value: TCubxShrinkMode);
    procedure SetSystemFont(Value: Boolean);
    procedure UpdateViewProperties;

    procedure CMColorChanged(var Message: TLMessage); message CM_COLORCHANGED;
    procedure CMControlChange(var Message: TCMControlChange);
      message CM_CONTROLCHANGE;
    procedure CMControlListChange(var Message: TCMControlListChange);
      message CM_CONTROLLISTCHANGE;
    procedure CMFontChanged(var Message: TLMessage); message CM_FONTCHANGED;
    procedure CMHintShow(var Message: TCMHintShow); message CM_HINTSHOW;
    procedure CMMouseLeave(var Message: TLMessage); message CM_MOUSELEAVE;
    procedure CMShowHintChanged(var Message: TLMessage);
      message CM_SHOWHINTCHANGED;
    procedure WMCancelMode(var Message: TLMessage); message LM_CANCELMODE;
    procedure WMMouseLeave(var Message: TLMessage); message LM_MOUSELEAVE;
    procedure WMNCMouseMove(var Message: TLMessage); message WM_NCMOUSEMOVE;
    procedure WMSetCursor(var Message: TLMessage); message WM_SETCURSOR;
    procedure WMSysCommand(var Message: TLMessage); message WM_SYSCOMMAND;
  protected
    FMDIButtonsItem: TCubxItem;
    FMDISystemMenuItem: TCubxItem;
    FView: TCubxToolbarView;
    procedure AlignControls(AControl: TControl; var Rect: TRect); override;
    procedure BuildPotentialSizesList(SizesList: TList); dynamic;
    procedure ControlExistsAtPos(const P: TPoint;
      var ControlExists: Boolean); override;
    function DoArrange(CanMoveControls: Boolean;
      PreviousDockType: TCubxDockType; NewFloating: Boolean;
      NewDock: TCubxDock): TPoint; override;
    procedure DoContextPopup(MousePos: TPoint; var Handled: Boolean); override;
    procedure GetBaseSize(var ASize: TPoint); override;
    procedure GetMinBarSize(var MinimumSize: TPoint);
    procedure GetMinShrinkSize(var AMinimumSize: Integer); override;
    function GetShrinkMode: TCubxShrinkMode; override;
    function GetChevronItemClass: TCubxChevronItemClass; dynamic;
    function GetItemClass: TCubxRootItemClass; dynamic;
    function GetViewClass: TCubxToolbarViewClass; dynamic;
    procedure Loaded; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure Paint; override;
    function PPIScale(const Value: Integer): Integer;
    procedure ResizeBegin(ASizeHandle: TCubxSizeHandle); override;
    procedure ResizeTrack(var Rect: TRect; const OrigRect: TRect); override;
    procedure ResizeTrackAccept; override;
    procedure ResizeEnd; override;
    procedure SetChildOrder(Child: TComponent; Order: Integer); override;

    property SystemFont: Boolean read FSystemFont write SetSystemFont
      default True;
    property OnShortCut: TCubxShortCutEvent read FOnShortCut
      write FOnShortCut;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure BeginUpdate;
    procedure EndUpdate;
    procedure CreateWrappersForAllControls;
    procedure GetChildren(Proc: TGetChildProc; Root: TComponent); override;
    procedure GetTabOrderList(List: TFPList); override;
    procedure InitiateAction; override;
    function IsShortCut(var Message: TWMKey): Boolean;
    function KeyboardOpen(Key: Char; RequirePrimaryAccel: Boolean): Boolean;
    procedure ReadPositionData(const Data: TCubxReadPositionData); override;
    procedure WritePositionData(const Data: TCubxWritePositionData); override;

    property ChevronHint: String read GetChevronHint write SetChevronHint
      stored IsChevronHintStored;
    property ChevronMoveItems: Boolean read FChevronMoveItems
      write SetChevronMoveItems default True;
    property ChevronPriorityForNewItems: TCubxChevronPriorityForNewItems
      read FChevronPriorityForNewItems write SetChevronPriorityForNewItems
      default tbcpHighest;
    property FloatingWidth: Integer read FFloatingWidth write SetFloatingWidth
      default 0;
    property Images: TCustomImageList read GetImages write SetImages;
    property Items: TCubxRootItem read FItem;
    property LinkSubitems: TCubxItem read GetLinkSubitems
      write SetLinkSubitems;
    property Options: TCubxItemOptions read GetOptions write SetOptions
      default [];
    property MenuBar: Boolean read FMenuBar write SetMenuBar default False;
    property ProcessShortCuts: Boolean read FProcessShortCuts
      write SetProcessShortCuts default False;
    property ShrinkMode: TCubxShrinkMode read FShrinkMode
      write SetShrinkMode default tbsmChevron;
    property UpdateActions: Boolean read FUpdateActions write FUpdateActions
      default True;
    property View: TCubxToolbarView read FView;
  published
    property Hint stored False;
  end;

  TCubxToolbar = class(TCubxCustomToolbar)
  published
    property ActivateParent;
    property Align;
    property Anchors;
    property AutoResize;
    property BorderStyle;
    property Caption;
    property ChevronHint;
    property ChevronMoveItems;
    property ChevronPriorityForNewItems;
    property CloseButton;
    property CloseButtonWhenDocked;
    property Color;
    property CurrentDock;
    property DefaultDock;
    property DockableTo;
    property DockMode;
    property DockPos;
    property DockRow;
    property DragHandleStyle;
    property FloatingMode;
    property FloatingWidth;
    property Font;
    property FullSize;
    property HideWhenInactive;
    property Images;
    property Items;
    property LastDock;
    property LinkSubitems;
    property MenuBar;
    property Options;
    property OnClose;
    property OnCloseQuery;
    property OnContextPopup;
    property OnDockChanged;
    property OnDockChanging;
    property OnDockChangingHidden;
    property OnDragDrop;
    property OnDragOver;
    property OnMouseDown;
    property OnMouseMove;
    property OnMove;
    property OnMouseUp;
    property OnRecreated;
    property OnRecreating;
    property OnShortCut;
    property OnVisibleChanged;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ProcessShortCuts;
    property Resizable;
    property ShowCaption;
    property ShowHint;
    property ShrinkMode;
    property SmoothDrag;
    property Stretch;
    property SystemFont;
    property TabOrder;
    property UpdateActions;
    property UseLastDock;
    property Visible;

  end;

  TCubxChevronItem = class(TCubxItem)
  private
    FToolbar: TCubxCustomToolbar;
    function GetDefaultHint: String;
  protected
    function GetChevronParentView: TCubxView; override;
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
      override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TCubxChevronItemViewer = class(TCubxItemViewer)
  protected
    procedure Paint(const Canvas: TCanvas; const ClientAreaRect: TRect;
      IsSelected, IsPushed, UseDisabledShadow: Boolean); override;
  end;

  TCubxCanResizeEvent = procedure(Sender: TObject; var NewSize: Integer;
    var Accept: Boolean) of object;

  TCubxCustomDragObject = class(TDragObjectEx)
  private
    FDragCursorAccept: TCursor;
    FDragCursorCancel: TCursor;
    FSourceControl: TControl;
    FSourceItem: TCubxItem;
  protected

    procedure EndDrag(Target: TObject; X, Y: Integer); override;
    function GetDragCursor(Accepted: Boolean; X, Y: Integer): TCursor;
      override;
  public
    constructor Create(ASourceControl: TControl; AItem: TCubxItem); virtual;
    property DragCursorAccept: TCursor read FDragCursorAccept
      write FDragCursorAccept;
    property DragCursorCancel: TCursor read FDragCursorCancel
      write FDragCursorCancel;

    property SouceItem: TCubxItem read FSourceItem;
    property SourceControl: TControl read FSourceControl;
  end;

  TCubxItemDragObject = class(TCubxCustomDragObject);

  TCubxSkinDock = class(TCubxDock)
  private
    FResizing: Boolean;
    FScaling: Boolean;
    FOnDrawBackground: TCubxDrawEvent;
    FOnCanResize: TCubxCanResizeEvent;
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
    procedure WMSize(var Message: TLMSize); message LM_SIZE;
    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
  protected
    FPrevSize: TSize;
    procedure ChangeScale(M, D: Integer); override;
    procedure DrawBackground(DC: HDC; const DrawRect: TRect); override;
    procedure DrawNCArea(const DrawToDC: Boolean; const ADC: HDC;
      const Clip: HRGN); override;
    procedure DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;
    procedure Resize; override;
    function UsingBackground: Boolean; override;
    function UsingBitmap: Boolean;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Color default clNone;
    property OnCanResize: TCubxCanResizeEvent read FOnCanResize
      write FOnCanResize;
    property OnDrawBackground: TCubxDrawEvent read FOnDrawBackground
      write FOnDrawBackground;
  end;

  TCubxSkinDockClass = class of TCubxSkinDock;

  TCubxSkinToolbarView = class(TCubxToolbarView)
  private
    FMaxSize: Integer;
    procedure SetMaxSize(const Value: Integer);
  protected
    FTallestItemSize: Integer;
    FUpdating: Integer;
    procedure DoUpdatePositions(var ASize: TPoint); override;
  public
    constructor Create(AOwner: TComponent; AParentView: TCubxView;
      AParentItem: TCubxItem; AWindow: TWinControl;
      AIsToolbar, ACustomizing, AUsePriorityList: Boolean); override;
    procedure BeginUpdate; virtual;
    procedure EndUpdate; virtual;
    function IsUpdating: Boolean;
    property MaxSize: Integer read FMaxSize write SetMaxSize;
  end;

  TCubxAnchoredControlSize = record
    Control: TControl;
    PrevSize: Integer;
  end;

  TCubxSkinToolbar = class(TCubxCustomToolbar)
  private
    FChevronVertical: Boolean;
    FCompoundToolbar: Boolean;
    FCustomizable: Boolean;
    FCustomizingCount: Integer;
    FItemMovingCount: Integer;
    FDisplayMode: TCubxToolbarDisplayMode;
    FLastDropMark: TRect;

    FOnDrawBackground: TCubxDrawEvent;
    FOnItemNotification: TCubxItemNotificationEvent;
    FAnchoredSizes: array of TCubxAnchoredControlSize;
    function GetAnchoredPrevSize(Control: TControl): Integer;
    procedure SetAnchoredPrevSize(Control: TControl; PrevSize: Integer);
    procedure SetDisplayMode(const Value: TCubxToolbarDisplayMode);
    function GetMaxSize: Integer;
    procedure SetMaxSize(const Value: Integer);
    procedure SetMenuBar(const Value: Boolean);
    function CreateWrapper(Index: Integer; Ctl: TControl): TCubxControlItem;
    function IsAnchoredControlItem(Item: TCubxItem): TCubxControlItem;
    procedure CMControlChange(var Message: TCMControlChange);
      message CM_CONTROLCHANGE;
    procedure CMMouseleave(var Message: TLMessage); message CM_MOUSELEAVE;
    procedure CMHintShow(var Message: TCMHintShow); message CM_HINTSHOW;
    procedure CMTextChanged(var Message: TLMessage); message CM_TEXTCHANGED;
    procedure SetCustomizable(const Value: Boolean);
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
    procedure WMSize(var Message: TLMSize); message LM_SIZE;
    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
  protected
    FBeginDragIV: TCubxItemViewer;
    FState: TCubxToolbarStates;

    procedure Resize; override;
    procedure AnchorItems(Delta: Integer); virtual;
    procedure RightAlignItems; virtual;

    procedure DrawNCArea(const DrawToDC: Boolean; const ADC: HDC;
      const Clip: HRGN); override;
    function GetItemsTextColor(State: TCubxSkinStatesType): TColor; virtual;
    procedure InternalDrawBackground(ACanvas: TCanvas; ARect: TRect;
      PaintOnNCArea: Boolean; PaintBorders: Boolean = True); virtual;
    procedure DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;

    function GetChevronItemClass: TCubxChevronItemClass; override;
    function GetFloatingWindowParentClass: TCubxFloatingWindowParentClass; override;
    function GetRightAlignMargin: Integer; virtual;
    function GetViewClass: TCubxToolbarViewClass; override;

    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;

    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X: Integer;
      Y: Integer); override;
    function CanDragCustomize(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer): Boolean; virtual;
    procedure DoStartDrag(var DragObject: TDragObject); override;
    procedure DragOver(Source: TObject; X: Integer; Y: Integer;
      State: TDragState; var Accept: Boolean); override;

    function CanItemClick(Item: TCubxItem; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer): Boolean; virtual;
    procedure DoItemClick(Item: TCubxItem; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer); virtual;

    procedure DoItemNotification(Ancestor: TCubxItem; Relayed: Boolean;
      AAction: TCubxItemChangedAction; Index: Integer;
      Item: TCubxItem); virtual;
    procedure ChangeScale(M, D: Integer); override;

    property CompoundToolbar: Boolean read FCompoundToolbar
      write FCompoundToolbar;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DragDrop(Source: TObject; X: Integer; Y: Integer); override;
    procedure ReadPositionData(const Data: TCubxReadPositionData); override;
    procedure WritePositionData(const Data: TCubxWritePositionData); override;
    procedure BeginUpdate;
    procedure EndUpdate;
    function IsUpdating: Boolean;
    procedure BeginCustomize;
    procedure EndCustomize;
    procedure BeginItemMove;
    procedure EndItemMove;
    function GetFloatingBorderSize: TPoint; override;
    function IsCustomizing: Boolean;
    function IsItemMoving: Boolean;
    function IsVertical: Boolean;
    property MaxSize: Integer read GetMaxSize write SetMaxSize default -1;
  published
    property ActivateParent;
    property Align;
    property Anchors;
    property AutoResize;
    property BorderStyle;
    property Caption;
    property ChevronHint;
    property ChevronMoveItems;
    property ChevronPriorityForNewItems;
    property ChevronVertical: Boolean read FChevronVertical
      write FChevronVertical default True;
    property CloseButton;
    property CloseButtonWhenDocked;
    property Color default clNone;
    property CurrentDock;
    property Customizable: Boolean read FCustomizable write SetCustomizable
      default True;
    property DefaultDock;
    property DisplayMode: TCubxToolbarDisplayMode read FDisplayMode
      write SetDisplayMode default tbdmSelectiveCaption;
    property DockableTo;
    property DockMode;
    property DockPos;
    property DockRow;
    property DragHandleStyle;
    property FloatingMode;
    property Font;
    property FullSize;
    property HideWhenInactive;
    property Images;
    property Items;
    property LastDock;
    property LinkSubitems;

    property MenuBar: Boolean read FMenuBar write SetMenuBar default False;
    property OnClose;
    property OnCloseQuery;
    property OnContextPopup;
    property OnDockChanged;
    property OnDockChanging;
    property OnDockChangingHidden;
    property OnDragDrop;
    property OnDrawBackground: TCubxDrawEvent read FOnDrawBackground
      write FOnDrawBackground;
    property OnDragOver;
    property OnItemNotification: TCubxItemNotificationEvent
      read FOnItemNotification write FOnItemNotification;
    property OnMouseDown;
    property OnMouseMove;
    property OnMove;
    property OnMouseUp;
    property OnRecreated;
    property OnRecreating;
    property OnShortCut;
    property OnVisibleChanged;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ProcessShortCuts;
    property Resizable;
    property ShowCaption;
    property ShowHint;
    property ShrinkMode;
    property SmoothDrag;
    property Stretch;
    property SystemFont;
    property TabOrder;
    property UpdateActions;
    property UseLastDock;
    property Visible;
  end;

  TCubxSkinToolbarClass = class of TCubxSkinToolbar;

  TCubxSkinCustomContainer = class(TCustomControl)
  private
    FBorders: Boolean;
    FOnDrawBackground: TCubxDrawEvent;
    procedure SetBorders(const Value: Boolean);
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
  protected
    FIsResizing: Boolean;

    procedure CMColorChanged(var Message: TLMessage);
      message CM_COLORCHANGED;
    procedure CMFontChanged(var Message: TLMessage);
      message CM_FONTCHANGED;
    procedure CMTextChanged(var Message: TLMessage);
      message CM_TEXTCHANGED;
    procedure WMSkinChange(var Message: TLMessage);
      message WM_CUBXSKINCHANGE;
    procedure WMWindowPosChanged(var Message: TLMWindowPosChanged);
      message LM_WINDOWPOSCHANGED;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;
    procedure DrawBackground(ACanvas: TCanvas; ARect: TRect); virtual;
    property Borders: Boolean read FBorders write SetBorders default True;
    property ParentColor default False;
    property OnDrawBackground: TCubxDrawEvent read FOnDrawBackground
      write FOnDrawBackground;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure InvalidateBackground(InvalidateChildren: Boolean = True); virtual;
    property Color default clNone;
  end;

  TCubxSkinCompoundItemsControl = class(TCubxSkinCustomContainer, ICubxItems)
  private
    procedure DockRequestDock(Sender: TObject;
      Bar: TCubxCustomDockableWindow; var Accept: Boolean);
    function GetRootItems: TCubxRootItem;
    function GetView: TCubxSkinToolbarView;
    function GetImages: TCustomImageList;
    procedure SetImages(const Value: TCustomImageList);
  protected
    FDock: TCubxSkinDock;
    FToolbar: TCubxSkinToolbar;
    function GetDockClass: TCubxSkinDockClass; virtual;
    function GetToolbarClass: TCubxSkinToolbarClass; virtual;
    function GetItems: TCubxItem; virtual;
    procedure Loaded; override;
    property Color default clBtnFace;
    property ParentColor default False;
    procedure SetName(const Value: TComponentName); override;
    property Images: TCustomImageList read GetImages write SetImages;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure GetChildren(Proc: TGetChildProc; Root: TComponent); override;
    property View: TCubxSkinToolbarView read GetView;
  published
    property Items: TCubxRootItem read GetRootItems;
  end;

  TCubxSkinCompoundBar = class(TCubxSkinCompoundItemsControl)
  private
    FOnDrawDockBackground: TCubxDrawEvent;
    procedure DrawDockBackground(Sender: TObject; ACanvas: TCanvas;
      ARect: TRect; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean);
    procedure DrawToolbarBackground(Sender: TObject; ACanvas: TCanvas;
      ARect: TRect; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean);
    procedure DockResize(Sender: TObject);
  protected
    procedure DoDrawDockBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;
    property OnDrawDockBackground: TCubxDrawEvent
      read FOnDrawDockBackground write FOnDrawDockBackground;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TCubxSkinStatusToolbar = class(TCubxSkinToolbar)
  private
    FSizeGrip: Boolean;
    procedure SetSizeGrip(const Value: Boolean);

    procedure WMNCLButtonDown(var Message: TLMessage);
      message WM_NCLBUTTONDOWN;

    procedure WMSetCursor(var Message: TLMessage);
      message LM_SETCURSOR;
  protected
    FParentForm: TCustomForm;
    procedure DoItemNotification(Ancestor: TCubxItem; Relayed: Boolean;
      AAction: TCubxItemChangedAction; Index: Integer;
      Item: TCubxItem); override;
    function GetItemsTextColor(State: TCubxSkinStatesType): TColor; override;
    function GetRightAlignMargin: Integer; override;
    function GetParentFormWindowState: TWindowState;
    function IsPointInGrip(P: TPoint): Boolean;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X: Integer; Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function GetGripRect: TRect;
    function NeedsSeparatorRepaint: Boolean;
  published
    property SizeGrip: Boolean read FSizeGrip write SetSizeGrip
      default True;
  end;

  TCubxSkinCustomStatusBar = class(TCubxSkinCompoundBar)
  private
    function GetSizeGrip: Boolean;
    procedure SetSizeGrip(const Value: Boolean);
    function GetStatusToolbar: TCubxSkinStatusToolbar;

    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBkgND;
  protected

    FPrevState: TWindowState;

    procedure DoDrawDockBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); override;
    procedure DrawSeparators(ACanvas: TCanvas; ARect: TRect); virtual;
    function GetToolbarClass: TCubxSkinToolbarClass; override;
    property Align default alBottom;
    property SizeGrip: Boolean read GetSizeGrip write SetSizeGrip
      default True;
  public
    constructor Create(AOwner: TComponent); override;
    property Toolbar: TCubxSkinStatusToolbar read GetStatusToolbar;
  end;

  TCubxSkinStatusBar = class(TCubxSkinCustomStatusBar)
  published
    property Align;
    property Anchors;
    property BiDiMode;
    property DragCursor;
    property DragKind;
    property DragMode;
    property Enabled;
    property Font;
    property ParentColor;
    property ParentBiDiMode;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property Visible;

    property OnContextPopup;
    property OnDragDrop;
    property OnDragOver;
    property OnEndDock;
    property OnEndDrag;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnResize;
    property OnStartDock;
    property OnStartDrag;

    property Images;
    property SizeGrip;
    property OnDrawDockBackground;
  end;

const

  CUBX_TB_CHEVRON_SIZE = 12;

function CubxGetBoundsRect(IV: TCubxItemViewer; Root: TCubxRootItem): TRect;
function CubxGetItemViewerFromPoint(Root: TCubxRootItem; View: TCubxView;
  P: TPoint; ProcessGroupItems: Boolean = True): TCubxItemViewer;
function CubxGetRightAlignedItems(View: TCubxView; RightAlignedList: TList;
  IsRotated: Boolean; out VisibleTotalWidth,
  RightAlignedTotalWidth: Integer): TCubxItemViewer;
procedure CubxGetDropPosItemViewer(Root: TCubxRootItem; View: TCubxView;
  P: TPoint; out DestIV: TCubxItemViewer; out DestItemPos: Integer;
  out DropMark: TRect);
procedure CubxGetDropPosItemViewer(Root: TCubxRootItem; View: TCubxView;
  P: TPoint; SourceItemPos: Integer; out DestIV: TCubxItemViewer;
  out DestItemPos: Integer); overload;
```
