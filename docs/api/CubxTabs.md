# CubxTabs

Tab containers: TabSet, TabControl, TabSheet, TabItem, TabToolbar and tab drag/drop.

**Source:** `source/CubxTabs.pas`  
**Uses (interface):** Windows, SysUtils, Classes, Graphics, Controls, ImgList, LMessages, CubxCommon, CubxItem, CubxToolbar, CubxSkinItems, CubxDock, CubxControls, CubxSkins

**Public types/classes declared:** `TCubxTabPosition`, `TCubxTabCloseButton`, `TCubxTabChangeEvent`, `TCubxTabChangingEvent`, `TCubxTabClosingEvent`, `TCubxItemCache`, `TCubxItemCacheCollection`, `TCubxTabToolbar`, `TCubxCustomTabSet`, `TCubxCustomTabControl`, `TCubxTabSheet`, `TCubxTabItem`, `TCubxTabItemDragObject`, `TCubxTabSet`, `TCubxTabControl`, `TCubxTabItemViewer`, `TCubxTabToolbarDock`, `TCubxTabToolbarView`

## Interface declarations

```pascal
uses
  Windows, SysUtils, Classes, Graphics, Controls, ImgList,
  LMessages, CubxCommon, CubxItem, CubxToolbar, CubxSkinItems, CubxDock,
  CubxControls, CubxSkins;

const

  CubxTabGroupIndex = 7777;

  WM_CUBXINVALIDATETABBACKGROUND = WM_USER + 7777;

type
  TCubxTabPosition = (
    ttpTop,
    ttpBottom
  );

  TCubxTabCloseButton = (
    tcbNone,
    tcbActive,
    tcbAll,
    tcbOnHotTrack
  );

  TCubxTabChangeEvent = procedure(Sender: TObject;
    TabIndex: Integer) of object;
  TCubxTabChangingEvent = procedure(Sender: TObject;
    TabIndex, NewTabIndex: Integer; var Allow: Boolean) of object;
  TCubxTabClosingEvent = procedure(Sender: TObject;
    var Allow, CloseAndFree: Boolean) of object;

  TCubxItemCache = class(TCollectionItem)
  private
    FDock: TCubxDock;
    FName: TComponentName;
    FItem: TCubxItem;
    FWidth, FHeight: Integer;
    FParentWidth, FParentHeight: Integer;
    function GetName: TComponentName;
  public
    procedure Assign(Source: TPersistent); override;
    property Item: TCubxItem read FItem write FItem;
  published
    property Dock: TCubxDock read FDock write FDock;
    property Name: TComponentName read GetName write FName;
    property Width: Integer read FWidth write FWidth default 0;
    property Height: Integer read FHeight write FHeight default 0;
    property ParentWidth: Integer read FParentWidth
      write FParentWidth default 0;
    property ParentHeight: Integer read FParentHeight
      write FParentHeight default 0;
  end;

  TCubxItemCacheCollection = class(TCollection)
  private
    function GetItem(Index: Integer): TCubxItemCache;
    procedure SetItem(Index: Integer; const Value: TCubxItemCache);
  public
    function Add(AItem: TCubxItem): Integer; virtual;
    function IndexOf(AItem: TCubxItem): Integer;
    property Items[Index: Integer]: TCubxItemCache read GetItem
      write SetItem; default;
  end;

  TCubxTabToolbar = class;
  TCubxCustomTabSet = class;
  TCubxCustomTabControl = class;
  TCubxTabSheet = class;
  TCubxTabItem = class;

  TCubxTabItemDragObject = class(TCubxCustomDragObject)
  public
    constructor Create(ASourceControl: TControl; AItem: TCubxItem); override;
  end;

  TCubxCustomTabSet = class(TCubxSkinCompoundItemsControl)
  private
    FItemMoveCount: Integer;
    FItemMoved: TCubxTabItem;
    FTabVisible: Boolean;
    FLoadingActiveIndex: Integer;
    FUpdatingIndex: Boolean;
    FOnActiveTabChange: TCubxTabChangeEvent;
    FOnActiveTabChanging: TCubxTabChangingEvent;
    FOnActiveTabReorder: TCubxTabChangeEvent;
    FOnActiveTabReordering: TCubxTabChangingEvent;
    procedure ReadHiddenItems(Reader: TReader);
    procedure WriteHiddenItems(Writer: TWriter);
    function GetActiveTab: TCubxTabItem;
    function GetActiveTabIndex: Integer;
    procedure SetActiveTabIndex(Value: Integer);
    function GetTabAutofit: Boolean;
    procedure SetTabAutofit(const Value: Boolean);
    function GetTabAutofitMaxSize: Integer;
    procedure SetTabAutofitMaxSize(const Value: Integer);
    function GetTabBackgroundBorders: Boolean;
    procedure SetTabBackgroundBorders(const Value: Boolean);
    function GetTabBackgroundColor: TColor;
    procedure SetTabBackgroundColor(const Value: TColor);
    function GetTabCloseButton: TCubxTabCloseButton;
    procedure SetTabCloseButton(const Value: TCubxTabCloseButton);
    function GetTabCloseButtonImageIndex: Integer;
    procedure SetTabCloseButtonImageIndex(const Value: Integer);
    function GetTabCloseMiddleClick: Boolean;
    procedure SetTabCloseMiddleClick(const Value: Boolean);
    function GetTabDragReorder: Boolean;
    procedure SetTabDragReorder(const Value: Boolean);
    function GetTabMaxSize: Integer;
    procedure SetTabMaxSize(const Value: Integer);
    function GetTabPosition: TCubxTabPosition;
    procedure SetTabPosition(const Value: TCubxTabPosition);
    procedure SetTabVisible(const Value: Boolean);
    function GetTabToolbar: TCubxTabToolbar;
    procedure CMColorchanged(var Message: TLMessage);
      message CM_COLORCHANGED;
    procedure WMInvalidateTabBackground(var Message: TLMessage);
      message WM_CUBXINVALIDATETABBACKGROUND;
    function GetActiveTabVisibleOnResize: Boolean;
    procedure SetActiveTabVisibleOnResize(const Value: Boolean);
  protected

    procedure DrawBackground(ACanvas: TCanvas; ARect: TRect); override;

    function CanActiveTabChange(const TabIndex,
      NewTabIndex: Integer): Boolean; virtual;
    procedure DoActiveTabChange(const TabIndex: Integer); virtual;
    function CanActiveTabReorder(const TabIndex,
      NewTabIndex: Integer): Boolean; virtual;
    procedure DoActiveTabReorder(const TabIndex: Integer); virtual;
    procedure ItemNotification(Ancestor: TCubxItem; Relayed: Boolean;
      AAction: TCubxItemChangedAction; Index: Integer;
      Item: TCubxItem); virtual;
    procedure TabInserted(Item: TCubxTabItem); virtual;
    procedure TabDeleting(Item: TCubxTabItem;
      FreeTabSheet: Boolean = True); virtual;

    procedure DefineProperties(Filer: TFiler); override;
    function GetDockClass: TCubxSkinDockClass; override;
    function GetToolbarClass: TCubxSkinToolbarClass; override;
    procedure Loaded; override;
    procedure Resize; override;
    property Color default clBtnFace;
    property ParentColor default False;
    property ActiveTabIndex: Integer read GetActiveTabIndex
      write SetActiveTabIndex;
    property ActiveTabVisibleOnResize: Boolean
      read GetActiveTabVisibleOnResize write SetActiveTabVisibleOnResize
      default True;
    property TabAutofit: Boolean read GetTabAutofit write SetTabAutofit
      default False;
    property TabAutofitMaxSize: Integer read GetTabAutofitMaxSize
      write SetTabAutofitMaxSize default 200;
    property TabBackgroundColor: TColor read GetTabBackgroundColor
      write SetTabBackgroundColor default clNone;
    property TabBackgroundBorders: Boolean read GetTabBackgroundBorders
      write SetTabBackgroundBorders default False;
    property TabCloseButton: TCubxTabCloseButton read GetTabCloseButton
      write SetTabCloseButton default tcbNone;
    property TabCloseButtonImageIndex: Integer
      read GetTabCloseButtonImageIndex write SetTabCloseButtonImageIndex
      default -1;
    property TabCloseMiddleClick: Boolean read GetTabCloseMiddleClick
      write SetTabCloseMiddleClick default False;
    property TabDragReorder: Boolean read GetTabDragReorder
      write SetTabDragReorder default False;
    property TabMaxSize: Integer read GetTabMaxSize write SetTabMaxSize
      default -1;
    property TabPosition: TCubxTabPosition read GetTabPosition
      write SetTabPosition default ttpTop;
    property TabVisible: Boolean read FTabVisible write SetTabVisible
      default True;
    property OnActiveTabChange: TCubxTabChangeEvent read FOnActiveTabChange
      write FOnActiveTabChange;
    property OnActiveTabChanging: TCubxTabChangingEvent
      read FOnActiveTabChanging write FOnActiveTabChanging;
    property OnActiveTabReorder: TCubxTabChangeEvent read FOnActiveTabReorder
      write FOnActiveTabReorder;
    property OnActiveTabReordering: TCubxTabChangingEvent
      read FOnActiveTabReordering write FOnActiveTabReordering;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function Add(ACaption: string): TCubxTabItem;
    function Insert(NewIndex: Integer; ACaption: string): TCubxTabItem;
    function GetTabSetHeight: Integer;
    procedure MakeVisible(ATab: TCubxTabItem);
    procedure ScrollLeft;
    procedure ScrollRight;
    procedure ScrollState(out ALeft, Right: Boolean);
    procedure TabClick(ATab: TCubxTabItem); virtual;
    property ActiveTab: TCubxTabItem read GetActiveTab;

    property Toolbar: TCubxTabToolbar read GetTabToolbar;
  end;

  TCubxTabSet = class(TCubxCustomTabSet)
  published
    property Align;
    property Anchors;
    property BiDiMode;
    property Color;
    property Constraints;
    property DockSite;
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
    property OnAlignInsertBefore;
    property OnAlignPosition;
    property OnContextPopup;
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
    property OnResize;
    property OnStartDock;
    property OnStartDrag;
    property OnUnDock;

    property ActiveTabIndex;
    property Images;
    property TabAutofit;
    property TabAutofitMaxSize;
    property TabBackgroundColor;
    property TabBackgroundBorders;
    property TabCloseButton;
    property TabCloseButtonImageIndex;
    property TabCloseMiddleClick;
    property TabDragReorder;
    property TabMaxSize;
    property TabPosition;
    property TabVisible;
    property OnActiveTabChange;
    property OnActiveTabChanging;
    property OnActiveTabReorder;
    property OnActiveTabReordering;
    property OnDrawBackground;
  end;

  TCubxTabSheet = class(TCubxSkinCustomContainer)
  private
    FTabControl: TCubxCustomTabControl;
    FItem: TCubxTabItem;
    FItemName: string;
    FPrevFocused: TWinControl;
    procedure ReadItemName(Reader: TReader);
    procedure WriteItemName(Writer: TWriter);
    function GetCaption: string;
    function GetTabVisible: Boolean;
    procedure SetCaption(const Value: string);
    procedure SetTabVisible(const Value: Boolean);
    function GetImageIndex: Integer;
    procedure SetImageIndex(const Value: Integer);
    procedure CMVisiblechanged(var Message: TLMessage);
      message CM_VISIBLECHANGED;
  protected
    procedure AdjustClientRect(var Rect: TRect); override;
    procedure DefineProperties(Filer: TFiler); override;
    procedure DrawBackground(ACanvas: TCanvas; ARect: TRect); override;
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
    procedure ReadState(Reader: TReader); override;
    procedure VisibleChanging; override;
    property Align default alClient;
    property PrevFocused: TWinControl read FPrevFocused;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Item: TCubxTabItem read FItem write FItem;
    property TabControl: TCubxCustomTabControl read FTabControl
      write FTabControl;
  published
    property OnAlignInsertBefore;
    property OnAlignPosition;
    property PopupMenu;
    property Caption: string read GetCaption write SetCaption;
    property ImageIndex: Integer read GetImageIndex
      write SetImageIndex;
    property TabVisible: Boolean read GetTabVisible
      write SetTabVisible default True;
  end;

  TCubxCustomTabControl = class(TCubxCustomTabSet)
  private
    FEmptyTabSheet: TCubxTabSheet;
    procedure RealignTabSheets;
    function GetActivePage: TCubxTabSheet;
    function GetPages(Index: Integer): TCubxTabSheet;
    function GetPagesCount: Integer;
    procedure SetActivePage(const Value: TCubxTabSheet);
    procedure WMSkinChange(var Message: TLMessage);
      message WM_CUBXSKINCHANGE;
  protected
    FPages: TList;
    procedure DoActiveTabChange(const ItemIndex: Integer); override;
    procedure TabInserted(Item: TCubxTabItem); override;
    procedure TabDeleting(Item: TCubxTabItem;
      FreeTabSheet: Boolean = True); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function GetPage(Item: TCubxTabItem): TCubxTabSheet;
    property ActivePage: TCubxTabSheet read GetActivePage
      write SetActivePage;
    property Pages[Index: Integer]: TCubxTabSheet read GetPages;
    property PagesCount: Integer read GetPagesCount;
  end;

  TCubxTabControl = class(TCubxCustomTabControl)
  published
    property Align;
    property Anchors;
    property BiDiMode;
    property Color;
    property Constraints;
    property DockSite;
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
    property OnResize;
    property OnStartDock;
    property OnStartDrag;
    property OnUnDock;

    property ActiveTabIndex;
    property Images;
    property TabAutofit;
    property TabAutofitMaxSize;
    property TabBackgroundColor;
    property TabBackgroundBorders;
    property TabCloseButton;
    property TabCloseButtonImageIndex;
    property TabCloseMiddleClick;
    property TabDragReorder;
    property TabMaxSize;
    property TabPosition;
    property TabVisible;
    property OnActiveTabChange;
    property OnActiveTabChanging;
    property OnActiveTabReorder;
    property OnActiveTabReordering;
    property OnDrawBackground;
  end;

  TCubxTabItem = class(TCubxSkinCustomItem)
  private
    FOnDrawTabCloseButton: TCubxDrawImageEvent;
    FOnTabClose: TNotifyEvent;
    FOnTabClosing: TCubxTabClosingEvent;
    function GetTabColor: TColor;
  protected
    function DialogChar(CharCode: Word): Boolean; override;
    procedure DoDrawTabCloseButton(ACanvas: TCanvas;
      State: TCubxSkinStatesType; const PaintStage: TCubxPaintStage;
      var AImageList: TCustomImageList; var AImageIndex: Integer;
      var ARect: TRect; var PaintDefault: Boolean); virtual;
    procedure DoTabClose; virtual;
    procedure DoTabClosing(var Allow, CloseAndFree: Boolean); virtual;
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
      override;
    function GetTabToolbar(out TabToolbar: TCubxTabToolbar): Boolean;
    procedure ToggleControl; override;
    property Control;
    property TabColor: TColor read GetTabColor;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
    procedure TabClose;
    function GetNextTab(GoForward: Boolean;
      SearchType: TCubxSearchItemViewerType): TCubxTabItem;
    function IsFirstVisible: Boolean;
    function IsFirstVisibleTab: Boolean;
    function IsLastVisibleTab: Boolean;
  published
    property Action;
    property Checked;

    property Enabled;

    property HelpContext;

    property Images;
    property InheritOptions;
    property MaskOptions;
    property Options;
    property ShortCut;
    property Visible;
    property OnClick;
    property OnSelect;

    property Alignment;
    property CustomWidth;
    property CustomHeight;
    property Margins default 4;
    property MinHeight;
    property MinWidth;
    property FontSettings;
    property Wrapping default twEndEllipsis;
    property OnDrawImage;
    property OnDrawItem;
    property OnDrawHint;
    property OnDrawCaption;

    property OnDrawTabCloseButton: TCubxDrawImageEvent
      read FOnDrawTabCloseButton write FOnDrawTabCloseButton;
    property OnTabClose: TNotifyEvent read FOnTabClose write FOnTabClose;
    property OnTabClosing: TCubxTabClosingEvent read FOnTabClosing
      write FOnTabClosing;
  end;

  TCubxTabItemViewer = class(TCubxSkinItemViewer)
  private
    FTabCloseButtonState: TCubxSkinStatesType;
    function CorrectTabRect(ARect: TRect): TRect;
    function GetItem: TCubxTabItem;
    procedure GetTabCloseButtonImgList(var AImageList: TCustomImageList;
      var AImageIndex: Integer);
    function IsTabCloseButtonVisible: Boolean;
    function GetTabPosition: TCubxTabPosition;
    procedure UpdateTabCloseButtonState(MousePosition: TPoint);
  protected
    procedure CalcSize(const Canvas: TCanvas; var AWidth,
      AHeight: Integer); override;
    procedure DoDrawButton(ACanvas: TCanvas; ARect: TRect;
      ItemInfo: TCubxMenuItemInfo; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); override;
    procedure DoDrawCaption(ACanvas: TCanvas; ClientAreaRect: TRect;
      AState: TCubxSkinStatesType; var ACaption: string;
      var CaptionRect: TRect; var CaptionFormat: Cardinal;
      IsTextRotated: Boolean; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); override;
    procedure DoDrawImage(ACanvas: TCanvas; AState: TCubxSkinStatesType;
      const PaintStage: TCubxPaintStage; var AImageList: TCustomImageList;
      var AImageIndex: Integer; var ARect: TRect;
      var PaintDefault: Boolean); override;

    procedure DoDrawTabCloseButton(ACanvas: TCanvas;
      AState: TCubxSkinStatesType; const PaintStage: TCubxPaintStage;
      var AImageList: TCustomImageList; var AImageIndex: Integer;
      var ARect: TRect; var PaintDefault: Boolean); virtual;
    procedure DrawBottomBorder(ACanvas: TCanvas; ARect: TRect);
    procedure DrawTab(ACanvas: TCanvas; ARect: TRect;
      AEnabled, AChecked, AHoverItem: Boolean; Position: TCubxTabPosition;
      ASeparator: Boolean = False); virtual;
    procedure DrawItemRightImage(ACanvas: TCanvas; ARect: TRect;
      ItemInfo: TCubxMenuItemInfo); override;
    function GetRightImageSize: TSize; override;
    function GetRightImageRect: TRect;
    function GetTextColor(AState: TCubxSkinStatesType): TColor; override;

    procedure InternalMouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(X, Y: Integer; MouseWasDownOnMenu: Boolean); override;
    procedure MouseMove(X, Y: Integer); override;
    procedure Leaving; override;
  public
    function IsOnTabToolbar: Boolean;

    property Item: TCubxTabItem read GetItem;
    property TabCloseButtonState: TCubxSkinStatesType read FTabCloseButtonState;
    property TabPosition: TCubxTabPosition read GetTabPosition;
  end;

  TCubxTabToolbarDock = class(TCubxSkinDock)
  protected
    procedure DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); override;
  end;

  TCubxTabToolbarView = class(TCubxSkinToolbarView)
  public
    procedure BeginUpdate; override;
    procedure EndUpdate; override;
  end;

  TCubxTabToolbar = class(TCubxSkinToolbar)
  private
    FActiveTabRect: TRect;
    FActiveTabVisibleOnResize: Boolean;
    FTabAutofit: Boolean;
    FTabAutofitMaxSize: Integer;
    FTabCloseButtonImageIndex: Integer;
    FTabCloseButton: TCubxTabCloseButton;
    FTabCloseMiddleClick: Boolean;
    FTabDragReorder: Boolean;
    FTabBackgroundBorders: Boolean;
    FTabColor: TColor;
    FTabMaxSize: Integer;
    FTabPosition: TCubxTabPosition;
    procedure Scroll(ToRight: Boolean);
    function GetActiveTab: TCubxTabItem;
    procedure SetActiveTabIndex(Value: Integer);
    procedure SetTabCloseButton(const Value: TCubxTabCloseButton);
    procedure SetTabCloseButtonImageIndex(const Value: Integer);
    procedure SetTabAutofit(const Value: Boolean);
    procedure SetTabAutofitMaxSize(const Value: Integer);
    procedure SetTabBackgroundBorders(const Value: Boolean);
    procedure SetTabColor(const Value: TColor);
    procedure SetTabMaxSize(const Value: Integer);
    procedure SetTabPosition(const Value: TCubxTabPosition);
    procedure CMDesignHitTest(var Message: TCMDesignHitTest);
      message CM_DESIGNHITTEST;
  protected
    FHiddenTabs: TCubxItemCacheCollection;
    FActiveTabIndex: Integer;
    FOwnerTabControl: TCubxCustomTabSet;
    procedure Autofit;

    function GetViewClass: TCubxToolbarViewClass; override;
    procedure InternalDrawBackground(ACanvas: TCanvas; ARect: TRect;
      PaintOnNCArea: Boolean; PaintBorders: Boolean = True); override;
    procedure DoItemNotification(Ancestor: TCubxItem; Relayed: Boolean;
      AAction: TCubxItemChangedAction; Index: Integer;
      Item: TCubxItem); override;
    procedure RightAlignItems; override;

    function CanDragCustomize(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer): Boolean; override;
    procedure DoStartDrag(var DragObject: TDragObject); override;
    procedure DragOver(Source: TObject; X: Integer; Y: Integer;
      State: TDragState; var Accept: Boolean); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X: Integer;
      Y: Integer); override;
    function DoMouseWheelDown(Shift: TShiftState;
      MousePos: TPoint): Boolean; override;
    function DoMouseWheelUp(Shift: TShiftState;
      MousePos: TPoint): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function GetTabsCount(VisibleOnly: Boolean): Integer;
    procedure InvalidateActiveTab;
    procedure InvalidateNC;
    procedure MakeVisible(ATab: TCubxTabItem);
    procedure ScrollLeft;
    procedure ScrollRight;
    procedure ScrollState(out CanScrollToLeft, CanScrollToRight: Boolean);
    procedure TabClose(ATab: TCubxTabItem);
  published
    property ActiveTab: TCubxTabItem read GetActiveTab;
    property ActiveTabIndex: Integer read FActiveTabIndex
      write SetActiveTabIndex;
    property ActiveTabVisibleOnResize: Boolean
      read FActiveTabVisibleOnResize write FActiveTabVisibleOnResize
      default True;
    property TabCloseButton: TCubxTabCloseButton read FTabCloseButton
      write SetTabCloseButton default tcbNone;
    property TabCloseButtonImageIndex: Integer
      read FTabCloseButtonImageIndex write SetTabCloseButtonImageIndex
      default -1;
    property TabCloseMiddleClick: Boolean read FTabCloseMiddleClick
      write FTabCloseMiddleClick default False;
    property TabBackgroundBorders: Boolean read FTabBackgroundBorders
      write SetTabBackgroundBorders;
    property TabAutofit: Boolean read FTabAutofit write SetTabAutofit
      default False;
    property TabAutofitMaxSize: Integer read FTabAutofitMaxSize
      write SetTabAutofitMaxSize default 200;
    property TabColor: TColor read FTabColor write SetTabColor
      default clBtnFace;
    property TabMaxSize: Integer read FTabMaxSize write SetTabMaxSize
      default -1;
    property TabPosition: TCubxTabPosition read FTabPosition
      write SetTabPosition default ttpTop;
    property TabDragReorder: Boolean read FTabDragReorder
      write FTabDragReorder default False;
  end;
```
