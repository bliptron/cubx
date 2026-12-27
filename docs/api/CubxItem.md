# CubxItem

Item/viewer engine: base item/view classes, menus, popup views, drag/selection support and Win32 integration.

**Source:** `source/CubxItem.pas`  
**Uses (interface):** Windows, SysUtils, Classes, Graphics, Controls, Forms, Menus, ActnList, ImgList, Types, LCLType, LMessages, LCLIntf, CubxDpi, CubxCommon

**Public types/classes declared:** `TCubxItem`, `TCubxItemClass`, `TCubxItemActionLink`, `TCubxItemActionLinkClass`, `TCubxItemViewer`, `TCubxItemViewerClass`, `TCubxPopupWindow`, `TCubxPopupWindowClass`, `TCubxView`, `TCubxDoneAction`, `TCubxDoneActionData`, `TCubxInsertItemProc`, `TCubxItemChangedProc`, `TCubxItemNotificationEvent`, `TCubxPopupEvent`, `TCubxSelectEvent`, `ECubxItemError`, `TCubxImageChangeLink`, `TCubxViewOrientation`, `TCubxEnterToolbarLoopOptions`, `TCubxViewState`, `TCubxViewStyle`, `TCubxViewTimerID`, `TCubxViewClass`, `TCubxRootItemClass`, `TCubxRootItem`, `TCubxGroupItem`, `TCubxSubmenuItem`, `TCubxSeparatorItem`, `TCubxSeparatorItemViewer`, `TCubxControlItem`, `TCubxPopupView`, `ICubxPopupWindow`, `ICubxItems`, `TCubxItemContainer`, `TCubxPopupMenu`, `TCubxCustomImageList`, `TCubxImageList`

**Unit routines:** `CubxGetItems`, `CubxInitToolbarSystemFont`, `CubxGetDitherBitmap`, `CubxAreKeyboardCuesEnabled`, `CubxGetTextWidth`

## Interface declarations

```pascal
uses
  Windows, SysUtils, Classes, Graphics, Controls, Forms,
  Menus, ActnList, ImgList, Types, LCLType, LMessages, LCLIntf,
  CubxDpi, CubxCommon;

type
  TCubxItem = class;
  TCubxItemClass = class of TCubxItem;
  TCubxItemActionLink = class;
  TCubxItemActionLinkClass = class of TCubxItemActionLink;
  TCubxItemViewer = class;
  TCubxItemViewerClass = class of TCubxItemViewer;
  TCubxPopupWindow = class;
  TCubxPopupWindowClass = class of TCubxPopupWindow;
  TCubxView = class;

  TCubxDoneAction = (
    tbdaNone,
    tbdaCancel,
    tbdaClickItem,
    tbdaOpenSystemMenu,
    tbdaHelpContext
  );

  TCubxDoneActionData = record
    DoneAction: TCubxDoneAction;

    ClickItem: TCubxItem;
    Sound: Boolean;

    Wnd: HWND;
    Key: Word;

    ContextID: Integer;
  end;

  TCubxInsertItemProc = procedure(AParent: TCubxItem; AItem: TCubxItem)
    of object;

  TCubxItemChangedProc = procedure(Sender: TCubxItem; Relayed: Boolean;
    Action: TCubxItemChangedAction; Index: Integer; Item: TCubxItem)
    of object;

  TCubxItemNotificationEvent = procedure(Sender: TObject;
    Ancestor: TCubxItem; Relayed: Boolean;
    Action: TCubxItemChangedAction; Index: Integer;
    Item: TCubxItem) of object;

  TCubxPopupEvent = procedure(Sender: TCubxItem; FromLink: Boolean)
    of object;

  TCubxSelectEvent = procedure(Sender: TCubxItem; Viewer: TCubxItemViewer;
    Selecting: Boolean) of object;

  ECubxItemError = class(Exception);

  TCubxImageChangeLink = class(TChangeLink)
  private
    FLastWidth, FLastHeight: Integer;
  end;

  TCubxItem = class(TComponent)
  private
    FActionLink: TCubxItemActionLink;
    FAutoCheck: Boolean;
    FCaption: String;
    FChecked: Boolean;
    FDisplayMode: TCubxItemDisplayMode;
    FEnabled: Boolean;
    FEffectiveOptions: TCubxItemOptions;
    FGroupIndex: Integer;
    FHelpContext: THelpContext;
    FHint: String;
    FImageIndex: TImageIndex;
    FImages: TCustomImageList;
    FImagesChangeLink: TCubxImageChangeLink;
    FItems: TList;
    FItemStyle: TCubxItemStyle;
    FLinkParents: TList;
    FMaskOptions: TCubxItemOptions;
    FOptions: TCubxItemOptions;
    FInheritOptions: Boolean;
    FNotifyList: TList;
    FOnClick: TNotifyEvent;
    FOnPopup: TCubxPopupEvent;
    FOnSelect: TCubxSelectEvent;
    FParent: TCubxItem;
    FParentComponent: TComponent;
    FRadioItem: Boolean;
    FShortCut: TShortCut;
    FSubMenuImages: TCustomImageList;
    FSubMenuImagesChangeLink: TCubxImageChangeLink;
    FLinkSubitems: TCubxItem;
    FVisible: Boolean;

    procedure DoActionChange(Sender: TObject);
    function ChangeImages(var AImages: TCustomImageList;
      const Value: TCustomImageList; var AChangeLink: TCubxImageChangeLink): Boolean;
    class procedure ClickWndProc(var Message: TMessage);
    function FindItemWithShortCut(AShortCut: TShortCut;
      var ATopmostParent: TCubxItem): TCubxItem;
    function FixOptions(const AOptions: TCubxItemOptions): TCubxItemOptions;
    function GetAction: TBasicAction;
    function GetCount: Integer;
    function GetItem(Index: Integer): TCubxItem;
    procedure ImageListChangeHandler(Sender: TObject);
    procedure InternalNotify(Ancestor: TCubxItem; NestingLevel: Integer;
      Action: TCubxItemChangedAction; Index: Integer; Item: TCubxItem);
    function IsCaptionStored: Boolean;
    function IsCheckedStored: Boolean;
    function IsEnabledStored: Boolean;
    function IsHelpContextStored: Boolean;
    function IsHintStored: Boolean;
    function IsImageIndexStored: Boolean;
    function IsOnClickStored: Boolean;
    function IsShortCutStored: Boolean;
    function IsVisibleStored: Boolean;
    procedure Notify(Action: TCubxItemChangedAction; Index: Integer;
      Item: TCubxItem);
    procedure RefreshOptions;
    procedure SetAction(Value: TBasicAction);
    procedure SetCaption(Value: String);
    procedure SetChecked(Value: Boolean);
    procedure SetDisplayMode(Value: TCubxItemDisplayMode);
    procedure SetEnabled(Value: Boolean);
    procedure SetGroupIndex(Value: Integer);
    procedure SetImageIndex(Value: TImageIndex);
    procedure SetImages(Value: TCustomImageList);
    procedure SetInheritOptions(Value: Boolean);
    procedure SetLinkSubitems(Value: TCubxItem);
    procedure SetMaskOptions(Value: TCubxItemOptions);
    procedure SetOptions(Value: TCubxItemOptions);
    procedure SetRadioItem(Value: Boolean);
    procedure SetSubMenuImages(Value: TCustomImageList);
    procedure SetVisible(Value: Boolean);
    procedure SubMenuImagesChanged;
    procedure TurnSiblingsOff;
  protected
    procedure ActionChange(Sender: TObject; CheckDefaults: Boolean); dynamic;
    procedure Change(NeedResize: Boolean); virtual;
    function CreatePopup(const ParentView: TCubxView;
      const ParentViewer: TCubxItemViewer;
      const PositionAsSubmenu, SelectFirstItem, Customizing: Boolean;
      const APopupPoint: TPoint;
      const Alignment: TCubxPopupAlignment): TCubxPopupWindow; virtual;
    procedure DoPopup(Sender: TCubxItem; FromLink: Boolean); virtual;
    procedure EnabledChanged; virtual;
    function GetActionLinkClass: TCubxItemActionLinkClass; dynamic;
    function GetChevronParentView: TCubxView; virtual;
    procedure GetChildren(Proc: TGetChildProc; Root: TComponent); override;
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass; virtual;
    function GetPopupWindowClass: TCubxPopupWindowClass; virtual;
    class procedure IndexError;
    procedure Loaded; override;
    function NeedToRecreateViewer(AViewer: TCubxItemViewer): Boolean; virtual;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    function OpenPopup(const SelectFirstItem, TrackRightButton: Boolean;
      const PopupPoint: TPoint; const Alignment: TCubxPopupAlignment;
      const ReturnClickedItemOnly: Boolean): TCubxItem;
    procedure RecreateItemViewers;
    procedure SetChildOrder(Child: TComponent; Order: Integer); override;
    procedure SetName(const NewName: TComponentName); override;
    procedure SetParentComponent(Value: TComponent); override;

    property ActionLink: TCubxItemActionLink read FActionLink write FActionLink;
    property ItemStyle: TCubxItemStyle read FItemStyle write FItemStyle;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function HasParent: Boolean; override;
    function GetParentComponent: TComponent; override;

    procedure Add(AItem: TCubxItem);
    procedure Clear;
    procedure Click; virtual;
    function ContainsItem(AItem: TCubxItem): Boolean;
    procedure Delete(Index: Integer);
    function GetItemStyle: TCubxItemStyle;
    function GetShortCutText: String;
    function IndexOf(AItem: TCubxItem): Integer;
    procedure InitiateAction; virtual;
    procedure Insert(NewIndex: Integer; AItem: TCubxItem);
    function IsShortCut(var Message: TWMKey): Boolean;
    procedure Move(CurIndex, NewIndex: Integer);
    function Popup(X, Y: Integer; TrackRightButton: Boolean;
      Alignment: TCubxPopupAlignment = tbpaLeft;
      ReturnClickedItemOnly: Boolean = False): TCubxItem;
    procedure PostClick;
    procedure RegisterNotification(ANotify: TCubxItemChangedProc);
    procedure Remove(Item: TCubxItem);
    procedure UnregisterNotification(ANotify: TCubxItemChangedProc);
    procedure ViewBeginUpdate;
    procedure ViewEndUpdate;

    property Action: TBasicAction read GetAction write SetAction;
    property AutoCheck: Boolean read FAutoCheck write FAutoCheck
      default False;
    property Caption: String read FCaption write SetCaption
      stored IsCaptionStored;
    property Count: Integer read GetCount;
    property Checked: Boolean read FChecked write SetChecked
      stored IsCheckedStored default False;
    property DisplayMode: TCubxItemDisplayMode read FDisplayMode
      write SetDisplayMode default nbdmDefault;
    property EffectiveOptions: TCubxItemOptions read FEffectiveOptions;
    property Enabled: Boolean read FEnabled write SetEnabled
      stored IsEnabledStored default True;
    property GroupIndex: Integer read FGroupIndex write SetGroupIndex
      default 0;
    property HelpContext: THelpContext read FHelpContext write FHelpContext
      stored IsHelpContextStored default 0;
    property Hint: String read FHint write FHint stored IsHintStored;
    property ImageIndex: TImageIndex read FImageIndex write SetImageIndex
      stored IsImageIndexStored default -1;
    property Images: TCustomImageList read FImages write SetImages;
    property InheritOptions: Boolean read FInheritOptions
      write SetInheritOptions default True;
    property Items[Index: Integer]: TCubxItem read GetItem; default;
    property LinkSubitems: TCubxItem read FLinkSubitems write SetLinkSubitems;
    property MaskOptions: TCubxItemOptions read FMaskOptions write SetMaskOptions
      default [];
    property Options: TCubxItemOptions read FOptions write SetOptions
      default [];
    property Parent: TCubxItem read FParent;
    property ParentComponent: TComponent read FParentComponent
      write FParentComponent;
    property RadioItem: Boolean read FRadioItem write SetRadioItem
      default False;
    property ShortCut: TShortCut read FShortCut write FShortCut
      stored IsShortCutStored default 0;
    property SubMenuImages: TCustomImageList read FSubMenuImages
      write SetSubMenuImages;
    property Visible: Boolean read FVisible write SetVisible
      stored IsVisibleStored default True;
    property OnClick: TNotifyEvent read FOnClick write FOnClick
      stored IsOnClickStored;
    property OnPopup: TCubxPopupEvent read FOnPopup write FOnPopup;
    property OnSelect: TCubxSelectEvent read FOnSelect write FOnSelect;
  end;

  TCubxItemActionLink = class(TActionLink)
  protected
    FClient: TCubxItem;
    procedure AssignClient(AClient: TObject); override;
    function IsAutoCheckLinked: Boolean;
    procedure SetAutoCheck(Value: Boolean); override;
    procedure SetCaption(const Value: String); override;
    procedure SetChecked(Value: Boolean); override;
    procedure SetEnabled(Value: Boolean); override;
    procedure SetHelpContext(Value: THelpContext); override;
    procedure SetHint(const Value: String); override;
    procedure SetImageIndex(Value: Integer); override;
    procedure SetShortCut(Value: TShortCut); override;
    procedure SetVisible(Value: Boolean); override;
    procedure SetOnExecute(Value: TNotifyEvent); override;
  public
    function IsCaptionLinked: Boolean; override;
    function IsCheckedLinked: Boolean; override;
    function IsEnabledLinked: Boolean; override;
    function IsHelpContextLinked: Boolean; override;
    function IsHintLinked: Boolean; override;
    function IsImageIndexLinked: Boolean; override;
    function IsShortCutLinked: Boolean; override;
    function IsVisibleLinked: Boolean; override;
    function IsOnExecuteLinked: Boolean; override;
  end;

  TCubxItemViewer = class
  private
    FBoundsRect: TRect;
    FClipped: Boolean;
    FGroupLevel: Integer;
    FItem: TCubxItem;
    FOffEdge: Boolean;
    FShow: Boolean;
    FView: TCubxView;
    procedure AccSelect(const AExecute: Boolean);
    function GetIndex: Integer;
    function GetMenuImageTextSpace: Integer;
    function GetMenuLeftTextMargin: Integer;
    function GetMenuRightTextMargin: Integer;
    function GetMenuVerticalMargin: Integer;
    function GetDropdownArrowMargin: Integer;
    function GetDropdownArrowWidth: Integer;
    function GetDropdownComboArrowWidth: Integer;
    function GetDropdownComboMargin: Integer;
  protected
    procedure CalcSize(const Canvas: TCanvas; var AWidth, AHeight: Integer);
      virtual;
    function CaptionShown: Boolean; dynamic;
    function DoExecute: Boolean; virtual;
    procedure DrawItemCaption(const Canvas: TCanvas; ARect: TRect;
      const ACaption: String; ADrawDisabledShadow: Boolean; AFormat: UINT);
      virtual;
    procedure Entering; virtual;
    function GetCaptionText: String; virtual;
    procedure GetCursor(const Pt: TPoint; var ACursor: HCURSOR); virtual;
    function GetImageList: TCustomImageList;
    function GetImageSize: TSize; virtual;
    function ImageShown: Boolean;
    function IsRotated: Boolean;
    function IsToolbarSize: Boolean;
    function IsPtInButtonPart(X, Y: Integer): Boolean; virtual;
    procedure KeyDown(var Key: Word; Shift: TShiftState); virtual;
    procedure Leaving; virtual;
    procedure LosingCapture; virtual;
    procedure MouseDown(Shift: TShiftState; X, Y: Integer;
      var MouseDownOnMenu: Boolean); virtual;
    procedure MouseMove(X, Y: Integer); virtual;
    procedure MouseUp(X, Y: Integer; MouseWasDownOnMenu: Boolean); virtual;
    procedure MouseWheel(WheelDelta: Integer; X, Y: Integer); virtual;
    procedure Paint(const Canvas: TCanvas; const ClientAreaRect: TRect;
      IsSelected, IsPushed, UseDisabledShadow: Boolean); virtual;
    function UsesSameWidth: Boolean; virtual;
    function PPIScale(Value: Integer): Integer;

    property cubxMenuVerticalMargin: Integer read GetMenuVerticalMargin;
    property cubxMenuImageTextSpace: Integer read GetMenuImageTextSpace;
    property cubxMenuLeftTextMargin: Integer read GetMenuLeftTextMargin;
    property cubxMenuRightTextMargin: Integer read GetMenuRightTextMargin;
    property cubxDropdownArrowWidth: Integer read GetDropdownArrowWidth;
    property cubxDropdownArrowMargin: Integer read GetDropdownArrowMargin;
    property cubxDropdownComboArrowWidth: Integer read GetDropdownComboArrowWidth;
    property cubxDropdownComboMargin: Integer read GetDropdownComboMargin;
  public
    State: set of (tbisInvalidated, tbisLineSep);
    property BoundsRect: TRect read FBoundsRect;
    property Clipped: Boolean read FClipped;
    property Index: Integer read GetIndex;
    property Item: TCubxItem read FItem;
    property OffEdge: Boolean read FOffEdge;
    property Show: Boolean read FShow;
    property View: TCubxView read FView;
    constructor Create(AView: TCubxView; AItem: TCubxItem;
      AGroupLevel: Integer); virtual;
    destructor Destroy; override;
    procedure Execute(AGivePriority: Boolean);
    function GetHintText: String;
    function IsToolbarStyle: Boolean;
    function ScreenToClient(const P: TPoint): TPoint;
  end;

  TCubxViewOrientation = (tbvoHorizontal, tbvoVertical, tbvoFloating);

  TCubxEnterToolbarLoopOptions = set of (
    tbetMouseDown,
    tbetExecuteSelected,
    tbetFromMSAA
  );

  TCubxViewState = set of (
    vsModal,
    vsMouseInWindow,
    vsDrawInOrder,
    vsOppositePopup,
    vsIgnoreFirstMouseUp,
    vsShowAccels,
    vsDropDownMenus,
    vsNoAnimation
  );

  TCubxViewStyle = set of (
    vsMenuBar,
    vsUseHiddenAccels,
    vsAlwaysShowHints
  );

  TCubxViewTimerID = (tiOpen, tiClose, tiScrollUp, tiScrollDown);

  TCubxViewClass = class of TCubxView;

  TCubxView = class(TComponent)
  private
    FViewers: TList;
    FActiveTimers: set of TCubxViewTimerID;
    FBackgroundColor: TColor;
    FBaseSize: TPoint;
    FCapture: Boolean;
    FCaptureWnd: HWND;
    FChevronOffset: Integer;
    FChevronParentView: TCubxView;
    FChevronSize: Integer;
    FCurParentItem: TCubxItem;
    FCustomizing: Boolean;
    FDoneActionData: TCubxDoneActionData;
    FInternalViewersAtEnd: Integer;
    FInternalViewersAtFront: Integer;
    FIsPopup: Boolean;
    FIsToolbar: Boolean;
    FMaxHeight: Integer;
    FMonitorRect: TRect;
    FMouseOverSelected: Boolean;
    FNewViewersGetHighestPriority: Boolean;
    FOpenViewer: TCubxItemViewer;
    FOpenViewerView: TCubxView;
    FOpenViewerWindow: TCubxPopupWindow;
    FParentView: TCubxView;
    FParentItem: TCubxItem;
    FPriorityList: TList;
    FOrientation: TCubxViewOrientation;
    FScrollOffset: Integer;
    FSelected: TCubxItemViewer;
    FSelectedViaMouse: Boolean;
    FShowDownArrow: Boolean;
    FShowUpArrow: Boolean;
    FState: TCubxViewState;
    FStyle: TCubxViewStyle;
    FUpdating: Integer;
    FUsePriorityList: Boolean;
    FValidated: Boolean;
    FWindow: TWinControl;
    FWrapOffset: Integer;

    procedure DeletingViewer(Viewer: TCubxItemViewer);
    procedure DrawItem(Viewer: TCubxItemViewer; DrawTo: TCanvas;
      Offscreen: Boolean);
    procedure FreeViewers;
    function GetViewer(Index: Integer): TCubxItemViewer;
    function GetViewerCount: Integer;
    procedure ImagesChanged;
    function InsertItemViewers(const NewIndex: Integer;
      const AItem: TCubxItem; const AGroupLevel: Integer;
      const AddToPriorityList, TopOfPriorityList: Boolean): Integer;
    procedure ItemNotification(Ancestor: TCubxItem; Relayed: Boolean;
      Action: TCubxItemChangedAction; Index: Integer; Item: TCubxItem);
    procedure LinkNotification(Ancestor: TCubxItem; Relayed: Boolean;
      Action: TCubxItemChangedAction; Index: Integer; Item: TCubxItem);
    procedure RecreateItemViewer(const I: Integer);
    procedure Scroll(ADown: Boolean);
    procedure SetCustomizing(Value: Boolean);
    procedure SetSelected(Value: TCubxItemViewer);
    procedure SetUsePriorityList(Value: Boolean);
    procedure StartTimer(const ATimer: TCubxViewTimerID;
      const Interval: Integer);
    procedure StopAllTimers;
    procedure StopTimer(const ATimer: TCubxViewTimerID);
    procedure UpdateCurParentItem;
    function GetLineSpacing: Integer;
    function GetMenuScrollArrowHeight: Integer;
  protected
    procedure AutoSize(AWidth, AHeight: Integer); virtual;
    function CalculatePositions(const CanMoveControls: Boolean;
      const AOrientation: TCubxViewOrientation;
      AWrapOffset, AChevronOffset, AChevronSize: Integer;
      var ABaseSize, TotalSize: TPoint;
      var AWrappedLines: Integer): Boolean;
    procedure DoUpdatePositions(var ASize: TPoint); virtual;
    function GetChevronItem: TCubxItem; virtual;
    procedure GetMargins(AOrientation: TCubxViewOrientation; var Margins: TRect);
      virtual;
    function GetMDIButtonsItem: TCubxItem; virtual;
    function GetMDISystemMenuItem: TCubxItem; virtual;
    function GetParentToolbarView: TCubxView;
    function GetRootView: TCubxView;
    procedure InitiateActions;
    procedure KeyDown(var Key: Word; Shift: TShiftState); virtual;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure SetAccelsVisibility(AShowAccels: Boolean);
    function PPIScale(Value: Integer): Integer;
    property cubxMenuScrollArrowHeight: Integer read GetMenuScrollArrowHeight;
    property cubxLineSpacing: Integer read GetLineSpacing;
  public
    constructor Create(AOwner: TComponent; AParentView: TCubxView;
      AParentItem: TCubxItem; AWindow: TWinControl;
      AIsToolbar, ACustomizing, AUsePriorityList: Boolean); reintroduce; virtual;
    destructor Destroy; override;
    procedure BeginUpdate;
    procedure CancelCapture;
    procedure CancelChildPopups;
    procedure CancelMode;
    procedure CloseChildPopups;
    function ContainsView(AView: TCubxView): Boolean;
    procedure DrawSubitems(ACanvas: TCanvas);
    procedure EndModal;
    procedure EndModalWithClick(AViewer: TCubxItemViewer);
    procedure EndModalWithHelp(AContextID: Integer);
    procedure EndModalWithSystemMenu(AWnd: HWND; AKey: Word);
    procedure EndUpdate;
    procedure EnterToolbarLoop(Options: TCubxEnterToolbarLoopOptions);
    procedure ExecuteSelected(AGivePriority: Boolean);
    function Find(Item: TCubxItem): TCubxItemViewer;
    function FirstSelectable: TCubxItemViewer;
    function GetCaptureWnd: HWND;
    function GetFont: TFont; virtual;
    procedure GetOffEdgeControlList(const List: TList);
    procedure GivePriority(AViewer: TCubxItemViewer);
    procedure HandleHintShowMessage(var Message: TCMHintShow);
    function HighestPriorityViewer: TCubxItemViewer;
    procedure Invalidate(AViewer: TCubxItemViewer);
    procedure InvalidatePositions; virtual;
    function IndexOf(AViewer: TCubxItemViewer): Integer;
    function IsModalEnding: Boolean;
    function NextSelectable(CurViewer: TCubxItemViewer;
      GoForward: Boolean): TCubxItemViewer;
    function NextSelectableWithAccel(CurViewer: TCubxItemViewer; Key: Char;
      RequirePrimaryAccel: Boolean; var IsOnlyItemWithAccel: Boolean): TCubxItemViewer;
    procedure NotifyFocusEvent;
    function OpenChildPopup(const SelectFirstItem: Boolean): Boolean;
    procedure RecreateAllViewers;
    procedure ScrollSelectedIntoView;
    procedure Select(Value: TCubxItemViewer; ViaMouse: Boolean);
    procedure SetCapture;
    procedure TryValidatePositions;
    procedure UpdateSelection(const P: TPoint; const AllowNewSelection: Boolean);
    function UpdatePositions: TPoint;
    procedure ValidatePositions;
    function ViewerFromPoint(const P: TPoint): TCubxItemViewer;

    property BackgroundColor: TColor read FBackgroundColor write FBackgroundColor;
    property BaseSize: TPoint read FBaseSize;
    property Capture: Boolean read FCapture;
    property ChevronOffset: Integer read FChevronOffset write FChevronOffset;
    property ChevronSize: Integer read FChevronSize write FChevronSize;
    property Customizing: Boolean read FCustomizing write SetCustomizing;
    property IsPopup: Boolean read FIsPopup;
    property IsToolbar: Boolean read FIsToolbar;
    property MouseOverSelected: Boolean read FMouseOverSelected;
    property NewViewersGetHighestPriority: Boolean
      read FNewViewersGetHighestPriority write FNewViewersGetHighestPriority;
    property ParentView: TCubxView read FParentView;
    property ParentItem: TCubxItem read FParentItem;
    property OpenViewer: TCubxItemViewer read FOpenViewer;
    property OpenViewerView: TCubxView read FOpenViewerView;
    property Orientation: TCubxViewOrientation read FOrientation write FOrientation;
    property Selected: TCubxItemViewer read FSelected write SetSelected;
    property SelectedViaMouse: Boolean read FSelectedViaMouse;
    property State: TCubxViewState read FState;
    property Style: TCubxViewStyle read FStyle write FStyle;
    property UsePriorityList: Boolean read FUsePriorityList write SetUsePriorityList;
    property Viewers[Index: Integer]: TCubxItemViewer read GetViewer;
    property ViewerCount: Integer read GetViewerCount;
    property Window: TWinControl read FWindow;
    property WrapOffset: Integer read FWrapOffset write FWrapOffset;
  end;

  TCubxRootItemClass = class of TCubxRootItem;
  TCubxRootItem = class(TCubxItem);

  TCubxGroupItem = class(TCubxItem)
  public
    constructor Create(AOwner: TComponent); override;
  published
    property InheritOptions;
    property LinkSubitems;
    property MaskOptions;
    property Options;
  end;

  TCubxSubmenuItem = class(TCubxItem)
  private
    function GetDropdownCombo: Boolean;
    procedure SetDropdownCombo(Value: Boolean);
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Action;
    property AutoCheck;
    property Caption;
    property Checked;
    property DisplayMode;
    property DropdownCombo: Boolean read GetDropdownCombo write SetDropdownCombo
      default False;
    property Enabled;
    property GroupIndex;
    property HelpContext;
    property Hint;
    property ImageIndex;
    property Images;
    property InheritOptions;
    property LinkSubitems;
    property MaskOptions;
    property Options;
    property RadioItem;
    property ShortCut;
    property SubMenuImages;
    property Visible;

    property OnClick;
    property OnPopup;
    property OnSelect;
  end;

  TCubxSeparatorItem = class(TCubxItem)
  private
    FBlank: Boolean;
    procedure SetBlank(Value: Boolean);
  protected
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Blank: Boolean read FBlank write SetBlank default False;
    property Hint;
    property Visible;
  end;

  TCubxSeparatorItemViewer = class(TCubxItemViewer)
  private
    function GetMenuSeparatorOffset: Integer;
    function GetLineSepOffset: Integer;
    function GetDockedLineSepOffset: Integer;
  protected
    procedure CalcSize(const Canvas: TCanvas;
      var AWidth, AHeight: Integer); override;
    procedure Paint(const Canvas: TCanvas; const ClientAreaRect: TRect;
      IsSelected, IsPushed, UseDisabledShadow: Boolean); override;
    function UsesSameWidth: Boolean; override;
    property cubxMenuSeparatorOffset: Integer read GetMenuSeparatorOffset;
    property cubxLineSepOffset: Integer read GetLineSepOffset;
    property cubxDockedLineSepOffset: Integer read GetDockedLineSepOffset;
  end;

  TCubxControlItem = class(TCubxItem)
  private
    FControl: TControl;
    FDontFreeControl: Boolean;
    procedure SetControl(Value: TControl);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property DontFreeControl: Boolean read FDontFreeControl write FDontFreeControl;
  published
    property Control: TControl read FControl write SetControl;
  end;

  TCubxPopupView = class(TCubxView)
  protected
    procedure AutoSize(AWidth, AHeight: Integer); override;
  public
    function GetFont: TFont; override;

    procedure SetIsToolbar(const Value: Boolean);
  end;

  ICubxPopupWindow = interface
    ['{7C1F0A2E-4B6D-4A31-9C55-1E2D3F4A5B6C}']
  end;

  TCubxPopupWindow = class(TCustomControl, ICubxPopupWindow)
  private
    FAccelsVisibilitySet: Boolean;
    FView: TCubxView;

    procedure CMHintShow(var Message: TCMHintShow); message CM_HINTSHOW;

    procedure WMClose(var Message: TWMClose); message WM_CLOSE;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;

    procedure CMShowingChanged(var Message: TLMessage); message CM_SHOWINGCHANGED;

    procedure DestroyHandle; override;
    function GetViewClass: TCubxViewClass; dynamic;
    procedure Paint; override;
    procedure PaintScrollArrows; virtual;
  public
    constructor CreatePopupWindow(AOwner: TComponent; const AParentView: TCubxView;
      const AItem: TCubxItem; const ACustomizing: Boolean); virtual;
    destructor Destroy; override;

    property View: TCubxView read FView;
  end;

  ICubxItems = interface
    ['{9D2E5B7C-8F13-4E6A-B0C4-5A6B7C8D9E0F}']
    function GetItems: TCubxItem;
  end;

  TCubxItemContainer = class(TComponent, ICubxItems)
  private
    FItem: TCubxRootItem;
    function GetImages: TCustomImageList;
    function GetItems: TCubxItem;
    procedure SetImages(Value: TCustomImageList);
  protected
    procedure GetChildren(Proc: TGetChildProc; Root: TComponent); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    property Items: TCubxRootItem read FItem;
  published
    property Images: TCustomImageList read GetImages write SetImages;
  end;

  TCubxPopupMenu = class(TPopupMenu, ICubxItems)
  private
    FItem: TCubxRootItem;
    function GetImages: TCustomImageList;
    function GetItems: TCubxItem;
    function GetLinkSubitems: TCubxItem;
    function GetOptions: TCubxItemOptions;
    procedure RootItemClick(Sender: TObject);
    procedure SetImages(Value: TCustomImageList);
    procedure SetLinkSubitems(Value: TCubxItem);
    procedure SetOptions(Value: TCubxItemOptions);
  protected
    procedure DoPopup(Sender: TObject); override;
    function GetRootItemClass: TCubxRootItemClass; dynamic;
    procedure SetChildOrder(Child: TComponent; Order: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure GetChildren(Proc: TGetChildProc; Root: TComponent); override;
    function IsShortCut(var Message: TWMKey): Boolean;

    procedure Popup(X, Y: Integer); override;
    function PopupEx(X, Y: Integer; ReturnClickedItemOnly: Boolean = False): TCubxItem;
  published
    property Images: TCustomImageList read GetImages write SetImages;
    property Items: TCubxRootItem read FItem;
    property LinkSubitems: TCubxItem read GetLinkSubitems write SetLinkSubitems;
    property Options: TCubxItemOptions read GetOptions write SetOptions
      default [];
  end;

  TCubxCustomImageList = class(TImageList)
  private
    FCheckedImages: TCustomImageList;
    FCheckedImagesChangeLink: TChangeLink;
    FDisabledImages: TCustomImageList;
    FDisabledImagesChangeLink: TChangeLink;
    FHotImages: TCustomImageList;
    FHotImagesChangeLink: TChangeLink;
    FImagesBitmap: TBitmap;
    FImagesBitmapMaskColor: TColor;
    procedure ChangeImages(var AImageList: TCustomImageList;
      Value: TCustomImageList; AChangeLink: TChangeLink);
    procedure ImageListChanged(Sender: TObject);
    procedure ImagesBitmapChanged(Sender: TObject);
    procedure SetCheckedImages(Value: TCustomImageList);
    procedure SetDisabledImages(Value: TCustomImageList);
    procedure SetHotImages(Value: TCustomImageList);
    procedure SetImagesBitmap(Value: TBitmap);
    procedure SetImagesBitmapMaskColor(Value: TColor);
  protected
    procedure DefineProperties(Filer: TFiler); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    property CheckedImages: TCustomImageList read FCheckedImages write SetCheckedImages;
    property DisabledImages: TCustomImageList read FDisabledImages write SetDisabledImages;
    property HotImages: TCustomImageList read FHotImages write SetHotImages;
    property ImagesBitmap: TBitmap read FImagesBitmap write SetImagesBitmap;
    property ImagesBitmapMaskColor: TColor read FImagesBitmapMaskColor
      write SetImagesBitmapMaskColor default clFuchsia;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DrawState(Canvas: TCanvas; X, Y, Index: Integer;
      Enabled, Selected, Checked: Boolean); virtual;
  end;

  TCubxImageList = class(TCubxCustomImageList)
  published
    property CheckedImages;
    property DisabledImages;
    property HotImages;
    property ImagesBitmap;
    property ImagesBitmapMaskColor;
  end;

const
  CubxMenuBkColor = clMenu;
  CubxMenuTextColor = clMenuText;
  CUBX_WM_CLICKITEM = WM_USER + $100;

function CubxGetItems(const AObject: TObject): TCubxItem;

procedure CubxInitToolbarSystemFont;

function CubxGetDitherBitmap: TBitmap;

function CubxAreKeyboardCuesEnabled: Boolean;

function CubxGetTextWidth(ACanvas: TCanvas; const S: String;
  const Prefix: Boolean): Integer;

var
  CubxToolbarFont: TFont;
```
