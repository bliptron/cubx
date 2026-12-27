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

unit CubxItem;

{$mode objfpc}{$H+}

interface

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

  { Result of a popup/modal interaction. }
  TCubxDoneAction = (
    tbdaNone,
    tbdaCancel,
    tbdaClickItem,
    tbdaOpenSystemMenu,
    tbdaHelpContext
  );

  TCubxDoneActionData = record
    DoneAction: TCubxDoneAction;
    { tbdaClickItem-specific fields: }
    ClickItem: TCubxItem;
    Sound: Boolean;
    { tbdaOpenSystemMenu-specific fields: }
    Wnd: HWND;
    Key: Word;
    { tbdaHelpContext-specific fields: }
    ContextID: Integer;
  end;

  TCubxInsertItemProc = procedure(AParent: TCubxItem; AItem: TCubxItem)
    of object;

  TCubxItemChangedProc = procedure(Sender: TCubxItem; Relayed: Boolean;
    Action: TCubxItemChangedAction; Index: Integer; Item: TCubxItem)
    of object;

  { Item-tree change notification raised by a container (toolbar/window)
    when one of its items is inserted, deleted or otherwise changed. }
  TCubxItemNotificationEvent = procedure(Sender: TObject;
    Ancestor: TCubxItem; Relayed: Boolean;
    Action: TCubxItemChangedAction; Index: Integer;
    Item: TCubxItem) of object;

  TCubxPopupEvent = procedure(Sender: TCubxItem; FromLink: Boolean)
    of object;

  TCubxSelectEvent = procedure(Sender: TCubxItem; Viewer: TCubxItemViewer;
    Selecting: Boolean) of object;

  ECubxItemError = class(Exception);

  { Change link that also tracks image-size changes. }
  TCubxImageChangeLink = class(TChangeLink)
  private
    FLastWidth, FLastHeight: Integer;
  end;

  { ---------------------------------------------------------------- }
  { TCubxItem: base item. Holds the full published property surface. }
  { ---------------------------------------------------------------- }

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

  { ---------------------------------------------------------------- }
  { Action link that pushes action changes into an item.             }
  { ---------------------------------------------------------------- }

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

  { ---------------------------------------------------------------- }
  { TCubxItemViewer: visual representation of an item within a view. }
  { ---------------------------------------------------------------- }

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

  { ---------------------------------------------------------------- }
  { TCubxView: lays out and drives a set of item viewers.            }
  { ---------------------------------------------------------------- }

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

  { Root item: container for a whole item tree (toolbar/popup root). }
  TCubxRootItemClass = class of TCubxRootItem;
  TCubxRootItem = class(TCubxItem);

  { Group item. }
  TCubxGroupItem = class(TCubxItem)
  public
    constructor Create(AOwner: TComponent); override;
  published
    property InheritOptions;
    property LinkSubitems;
    property MaskOptions;
    property Options;
  end;

  { Submenu item. }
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

  { Separator item. }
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

  { Control item: hosts a TControl inside a view. }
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

  { View used inside popup windows. }
  TCubxPopupView = class(TCubxView)
  protected
    procedure AutoSize(AWidth, AHeight: Integer); override;
  public
    function GetFont: TFont; override;
    { Legacy design popup-view helper: writes the read-only IsToolbar flag. }
    procedure SetIsToolbar(const Value: Boolean);
  end;

  ICubxPopupWindow = interface
    ['{7C1F0A2E-4B6D-4A31-9C55-1E2D3F4A5B6C}']
  end;

  { Floating window that hosts a popup view. }
  TCubxPopupWindow = class(TCustomControl, ICubxPopupWindow)
  private
    FAccelsVisibilitySet: Boolean;
    FView: TCubxView;
    { Hint dispatch. TCMHintShow overlays the raw (Msg, WParam, LParam)
      message triple the same way LCL's own hint machinery does. }
    procedure CMHintShow(var Message: TCMHintShow); message CM_HINTSHOW;
    { Kept for API parity; the widgetset suppresses WM_CLOSE for plain
      controls, so Alt+F4 never reaches here. }
    procedure WMClose(var Message: TWMClose); message WM_CLOSE;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    { Protected (was private) so descendant classes in other units (e.g.
      CubxSkinItems' TCubxSkinPopupWindow) can re-message
      CM_SHOWINGCHANGED and chain with inherited. }
    procedure CMShowingChanged(var Message: TLMessage); message CM_SHOWINGCHANGED;
    { VCL calls this DestroyWindowHandle; LCL's equivalent is DestroyHandle. }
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

  { ---------------------------------------------------------------- }
  { Containers that expose a root item.                              }
  { ---------------------------------------------------------------- }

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
    { Note: LCL's TPopupMenu.PopUp is virtual; overriding it (case-insensitive
      name match, as in the legacy design) makes the cubx modal-popup machinery
      take over completely. }
    procedure Popup(X, Y: Integer); override;
    function PopupEx(X, Y: Integer; ReturnClickedItemOnly: Boolean = False): TCubxItem;
  published
    property Images: TCustomImageList read GetImages write SetImages;
    property Items: TCubxRootItem read FItem;
    property LinkSubitems: TCubxItem read GetLinkSubitems write SetLinkSubitems;
    property Options: TCubxItemOptions read GetOptions write SetOptions
      default [];
  end;

  { ---------------------------------------------------------------- }
  { State-aware image list.                                          }
  { ---------------------------------------------------------------- }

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

{ If AObject is an item, returns AObject, otherwise finds the root item
  associated with AObject. Returns nil when no root item is available. }
function CubxGetItems(const AObject: TObject): TCubxItem;

{ Creates the shared toolbar font. Called once at initialization. }
procedure CubxInitToolbarSystemFont;

{ Returns the shared 50% dither pattern bitmap (button face / highlight)
  used to fill checked toolbar items. Cached for the unit's lifetime. }
function CubxGetDitherBitmap: TBitmap;

{ True when the OS shows accelerator underlines (keyboard cues enabled). }
function CubxAreKeyboardCuesEnabled: Boolean;

{ Width of S using the canvas font. If Prefix, accelerator markers are
  removed first. }
function CubxGetTextWidth(ACanvas: TCanvas; const S: String;
  const Prefix: Boolean): Integer;

var
  CubxToolbarFont: TFont;

implementation

uses
  LCLProc;

const
  { Default (unscaled) metric values backing TCubxItemViewer's
    cubxMenuVerticalMargin / cubxMenuImageTextSpace / cubxMenuLeftTextMargin /
    cubxMenuRightTextMargin / cubxDropdownArrowWidth / cubxDropdownArrowMargin /
    cubxDropdownComboArrowWidth / cubxDropdownComboMargin properties. The
    'Default' suffix keeps them from being shadowed by those properties inside
    the viewer's methods (FPC resolves the property first, which would make
    the getters recurse). The legacy design keeps the backing constants
    underscore-prefixed for the same reason. }
  cubxMenuVerticalMarginDefault = 4;
  cubxMenuImageTextSpaceDefault = 1;
  cubxMenuLeftTextMarginDefault = 2;
  cubxMenuRightTextMarginDefault = 3;
  cubxDropdownArrowWidthDefault = 8;
  cubxDropdownArrowMarginDefault = 3;
  cubxDropdownComboArrowWidthDefault = 11;
  cubxDropdownComboMarginDefault = 2;

  { Default (unscaled) separator offsets backing TCubxSeparatorItemViewer's
    cubxMenuSeparatorOffset / cubxLineSepOffset / cubxDockedLineSepOffset
    properties. The 'Default' suffix keeps them from being shadowed by those
    properties inside the viewer's methods (FPC resolves the property first,
    which would make the getters recurse). }
  cubxMenuSeparatorOffsetDefault = 12;
  cubxLineSepOffsetDefault = 1;
  cubxDockedLineSepOffsetDefault = 4;

  { Default (unscaled) values backing the view's cubxMenuScrollArrowHeight /
    cubxLineSpacing properties. The 'Default' suffix keeps them from being
    shadowed by those properties inside TCubxView methods. }
  cubxMenuScrollArrowHeightDefault = 19;
  cubxLineSpacingDefault = 6;

  { Non-client size used when computing monitor-clamped popup geometry. }
  cubxPopupMenuWindowNCSize = 3;

  ViewTimerBaseID = 9000;
  MaxGroupLevel = 10;

  { Sound flags (not in the Windows unit on this platform). }
  SND_ALIAS = $00010000;
  SND_ASYNC = $00000001;
  SND_NODEFAULT = $00000002;
  SND_SYSTEM = $00200000;

  { WinEvent constants (not in the Windows unit on this platform). }
  OBJID_CLIENT = -4;
  CHILDID_SELF = 0;
  EVENT_SYSTEM_MENUSTART = $0002;
  EVENT_SYSTEM_MENUEND = $0004;
  EVENT_SYSTEM_MENUPOPUPSTART = $0006;
  EVENT_SYSTEM_MENUPOPUPEND = $0007;

  SItemIndexOutOfBounds = 'Item index out of bounds.';
  SItemReinserted = 'Item already has a parent; it cannot be reinserted.';
  SItemParentInvalid = 'Invalid parent component for item: %s';
  SCubxViewerNotFound =
    'An item viewer associated with the specified item could not be found';

type
  { Internal: modal popup loop driver. }
  TCubxModalHandler = class
  private
    FCreatedWnd: Boolean;
    FInited: Boolean;
    FWnd: HWND;
    FRootPopup: TCubxPopupWindow;
    FSaveFocusWnd: HWND;
    procedure WndProc(var Msg: TMessage);
  public
    constructor Create(AExistingWnd: HWND);
    destructor Destroy; override;
    procedure Loop(const RootView: TCubxView; const AMouseDown, AExecuteSelected,
      AFromMSAA, TrackRightButton: Boolean);
    property RootPopup: TCubxPopupWindow read FRootPopup write FRootPopup;
    property Wnd: HWND read FWnd;
  end;

  { Internal: refcounted notification entry. }
  TCubxItemChangedNotificationData = class
  public
    Proc: TCubxItemChangedProc;
    RefCount: Integer;
  end;

  { Internal: host object for the click-deferral window procedure.
    AllocateHWnd needs an object method pointer; the handler keeps no
    state, the deferred data lives in the global ClickList. }
  TCubxClickWndHandler = class
  public
    procedure WndProc(var Message: TLMessage);
  end;

var
  ClickWndHandler: TCubxClickWndHandler;
  { Last screen position of the mouse seen by the modal loop. A sentinel
    value (Low(LastPos.X)) means "capture was lost; regenerate". }
  LastPos: TPoint;

threadvar
  ClickWndRefCount: Integer;
  ClickWnd: HWND;
  ClickList: TList;

{ ------------------------------------------------------------------ }
{ Local Win32 helpers                                                 }
{ ------------------------------------------------------------------ }

{ Not declared by the Windows unit on this platform (it lives in winmm). }
procedure PlaySound(pszSound: PChar; hMod: HMODULE; dwFlags: DWORD); stdcall;
  external 'winmm' name 'PlaySound';

{ CubxMethodsEqual lives in CubxCommon (shared with the dock engine). }

{ FPC has no CharToLower; lowercase ASCII letters (used for accelerator
  matching, which is case-insensitive). }
function CubxLowerChar(C: Char): Char;
begin
  if C in ['A'..'Z'] then
    Result := Chr(Ord(C) + 32)
  else
    Result := C;
end;

function CubxNeedToPlaySound(const Alias: String): Boolean;
{ Checks whether the given sound event alias is assigned to a file.
  Avoids the first-call PlaySound delay when possible. }
var
  KeyName: String;
  K: HKEY;
  Data: array[0..3] of WideChar;
  DataSize: DWORD;
  ErrorCode: Longint;
begin
  Result := False;
  KeyName := 'AppEvents\Schemes\Apps\.Default\' + Alias + '\.Current';
  if RegOpenKeyEx(HKEY_CURRENT_USER, PChar(KeyName),
    0, KEY_QUERY_VALUE, K) = ERROR_SUCCESS then
  begin
    try
      DataSize := SizeOf(Data);
      ErrorCode := RegQueryValueExW(K, nil, nil, nil, LPBYTE(@Data), @DataSize);
      if ((ErrorCode = ERROR_SUCCESS) and (Data[0] <> #0)) or
        (ErrorCode = ERROR_MORE_DATA) then
        Result := True;
    finally
      RegCloseKey(K);
    end;
  end;
end;

procedure CubxPlaySystemSound(const Alias: String);
var
  VI: TOSVersionInfo;
begin
  FillChar(VI, SizeOf(VI), 0);
  VI.dwOSVersionInfoSize := SizeOf(VI);
  if (not GetVersionEx(VI)) or (VI.dwMajorVersion >= 6) then
    PlaySound(PChar(Alias), 0, SND_ALIAS or SND_ASYNC or SND_NODEFAULT or
      SND_SYSTEM)
  else
    PlaySound(PChar(Alias), 0, SND_ALIAS or SND_ASYNC or SND_NODEFAULT);
end;

procedure CubxCallNotifyWinEvent(Event: DWORD;Wnd: HWND; Obj: Longint;
  Child: Longint);
type
  TNotifyWinEventFunc = procedure(Event: DWORD; Wnd: HWND; Obj: Longint;
    Child: Longint); stdcall;
var
  Fn: TNotifyWinEventFunc;
begin
  if Wnd = 0 then Exit;
  Fn := TNotifyWinEventFunc(GetProcAddress(GetModuleHandle('user32.dll'),
    'NotifyWinEvent'));
  if Assigned(Fn) then
    Fn(Event, Wnd, Obj, Child);
end;

procedure CubxCallLockSetForegroundWindow(ALock: Boolean);
type
  TLockSetForegroundWindowFunc = function(uLock: UINT): Boolean; stdcall;
var
  Fn: TLockSetForegroundWindowFunc;
begin
  Fn := TLockSetForegroundWindowFunc(GetProcAddress(GetModuleHandle('user32.dll'),
    'LockSetForegroundWindow'));
  if Assigned(Fn) then
    Fn(Ord(ALock));
end;

function CubxAreKeyboardCuesEnabled: Boolean;
var
  Flags: UINT;
begin
  Result := SystemParametersInfo(SPI_GETKEYBOARDCUES, 0, @Flags, 0);
end;

function CubxFindAccelChar(const S: String): Char;
{ Finds the last accelerator key in S. Returns #0 if none found.
  '&&' is ignored. }
var
  P: PChar;
begin
  P := PChar(S);
  Result := #0;
  while True do
  begin
    P := AnsiStrScan(P, '&');
    if P = nil then Break;
    Inc(P);
    if P^ <> '&' then
    begin
      if P^ = #0 then Break;
      Result := P^;
    end;
    Inc(P);
  end;
end;

{ ------------------------------------------------------------------ }
{ Queue / system helpers                                             }
{ ------------------------------------------------------------------ }

procedure RemoveMessages(const AMin, AMax: Integer);
{ Removes any messages with the specified ID from the queue. }
var
  Msg: Windows.MSG;
begin
  while Windows.PeekMessage(Msg, 0, AMin, AMax, PM_REMOVE) do
    if Msg.message = WM_QUIT then
    begin
      { Repost WM_QUIT messages. }
      PostQuitMessage(Integer(Msg.wParam));
      Break;
    end;
end;

const
  DefaultMenuShowDelay = 400;

var
  RegMenuShowDelay: Integer;
  RegMenuShowDelayInited: Boolean = False;

function GetMenuShowDelay: Integer;
{ Returns the system's menu show delay in milliseconds. }
  function ReadMenuShowDelayFromRegistry: Integer;
  var
    K: HKEY;
    Typ, DataSize: DWORD;
    Data: array[0..31] of Char;
    Res: Longint;
    E: Integer;
  begin
    Result := DefaultMenuShowDelay;
    if RegOpenKeyEx(HKEY_CURRENT_USER, 'Control Panel\Desktop', 0,
      KEY_QUERY_VALUE, K) = ERROR_SUCCESS then
    begin
      try
        DataSize := SizeOf(Data);
        Res := RegQueryValueEx(K, 'MenuShowDelay', nil, @Typ, @Data,
          @DataSize);
        if Res <> ERROR_FILE_NOT_FOUND then
        begin
          if (Res <> ERROR_SUCCESS) or (Typ <> REG_SZ) then
            Result := 0
          else
          begin
            Val(Data, Result, E);
            if E <> 0 then
              Result := 0;
          end;
        end;
      finally
        RegCloseKey(K);
      end;
    end;
  end;
begin
  { SPI_GETMENUSHOWDELAY is supported on all modern Windows versions;
    the registry fallback only matters on very old systems. }
  if not SystemParametersInfo(SPI_GETMENUSHOWDELAY, 0, @Result, 0) then
  begin
    if not RegMenuShowDelayInited then
    begin
      RegMenuShowDelay := ReadMenuShowDelayFromRegistry;
      RegMenuShowDelayInited := True;
    end;
    Result := RegMenuShowDelay;
  end;
  if Result < 0 then
    Result := 0;
end;

{ ------------------------------------------------------------------ }
{ Click deferral                                                      }
{ ------------------------------------------------------------------ }

procedure DestroyClickWnd;
begin
  if ClickWnd <> 0 then
  begin
    DeallocateHWnd(ClickWnd);
    ClickWnd := 0;
  end;
  FreeAndNil(ClickList);
end;

procedure ReferenceClickWnd;
begin
  Inc(ClickWndRefCount);
end;

procedure ReleaseClickWnd;
begin
  Dec(ClickWndRefCount);
  if ClickWndRefCount = 0 then
    DestroyClickWnd;
end;

procedure QueueClick(const AItem: TObject; const AArg: Integer);
{ Adds an item to ClickList and posts a message to handle it. AItem must
  be either a TCubxItem or TCubxItemViewer. }
var
  I: Integer;
begin
  if ClickWnd = 0 then
    ClickWnd := AllocateHWnd(@ClickWndHandler.WndProc);
  if ClickList = nil then
    ClickList := TList.Create;

  { Add a new item to ClickList or replace an empty one }
  I := ClickList.IndexOf(nil);
  if I = -1 then
    I := ClickList.Add(AItem)
  else
    ClickList[I] := AItem;

  PostMessage(ClickWnd, CUBX_WM_CLICKITEM, AArg, I);
end;

procedure RemoveFromClickList(const AItem: TObject);
{ Any class that potentially calls QueueClick needs to call
  RemoveFromClickList before an instance is destroyed, so that any
  references to the instance still in ClickList are removed. }
var
  I: Integer;
begin
  if Assigned(ClickList) and Assigned(AItem) then
    for I := 0 to ClickList.Count - 1 do
      if ClickList[I] = Pointer(AItem) then
        { The special value of ClickList is assigned to the item instead
          of nil because the index must stay reserved until the queued
          message for that index is processed; otherwise a later click
          could reuse the index and be processed out of order. }
        ClickList[I] := ClickList;
end;

procedure TCubxClickWndHandler.WndProc(var Message: TLMessage);
var
  Msg: TMessage;
begin
  Msg.Msg := Message.Msg;
  Msg.WParam := Message.WParam;
  Msg.LParam := Message.LParam;
  TCubxItem.ClickWndProc(Msg);
  Message.Result := Msg.Result;
end;

function ProcessDoneAction(const DoneActionData: TCubxDoneActionData;
  const ReturnClickedItemOnly: Boolean): TCubxItem;
begin
  Result := nil;
  case DoneActionData.DoneAction of
    tbdaNone: ;
    tbdaClickItem:
      begin
        if DoneActionData.Sound and CubxNeedToPlaySound('MenuCommand') then
          CubxPlaySystemSound('MenuCommand');
        Result := DoneActionData.ClickItem;
        if not ReturnClickedItemOnly then
          Result.PostClick;
      end;
    tbdaOpenSystemMenu:
      SendMessage(DoneActionData.Wnd, WM_SYSCOMMAND, SC_KEYMENU,
        DoneActionData.Key);
    tbdaHelpContext:
      begin
        { Based on TPopupList.WndProc behaviour: }
        if Assigned(Screen.ActiveForm) and
          (biHelp in Screen.ActiveForm.BorderIcons) then
          Application.HelpCommand(HELP_CONTEXTPOPUP, DoneActionData.ContextID)
        else
          Application.HelpContext(DoneActionData.ContextID);
      end;
  end;
end;

function CubxGetItems(const AObject: TObject): TCubxItem;
{ If AObject is an item, returns AObject, otherwise finds the root item
  associated with AObject. Returns nil when no root item is available. }
var
  Intf: ICubxItems;
begin
  if AObject is TCubxItem then
    Result := TCubxItem(AObject)
  else if Supports(AObject, ICubxItems, Intf) then
    Result := Intf.GetItems
  else
    Result := nil;
end;

{ ------------------------------------------------------------------ }
{ TCubxModalHandler                                                    }
{ ------------------------------------------------------------------ }

constructor TCubxModalHandler.Create(AExistingWnd: HWND);

  procedure RemoveFocusIfOnOtherThread;
  { This ensures that the message loop will receive key messages when a
    control hosted in a separate thread is currently focused. When the
    focus is left on such a control, any keystrokes generate key messages
    in the other thread's queue instead of ours. To avoid that, call
    SetFocus(0) to remove the focus if it's currently on another thread's
    window. When no window has the focus, key messages will be posted to
    the active window, which *should* be a form owned by the same thread
    as us. }
  var
    FocusWnd: HWND;
  begin
    FocusWnd := GetFocus;
    if (FocusWnd <> 0) and
      (GetWindowThreadProcessId(FocusWnd, nil) <> GetCurrentThreadId) then
    begin
      FSaveFocusWnd := FocusWnd;
      SetFocus(0);
    end;
  end;

begin
  inherited Create;
  LastPos := CubxGetMessagePosAsPoint;
  if AExistingWnd <> 0 then
    FWnd := AExistingWnd
  else
  begin
    FWnd := AllocateHWnd(@WndProc);
    FCreatedWnd := True;
  end;
  RemoveFocusIfOnOtherThread;
  { Like standard menus, don't allow other apps to steal the focus during
    our modal loop. This also prevents us from losing activation when
    "active window tracking" is enabled and the user moves the mouse over
    another application's window. }
  CubxCallLockSetForegroundWindow(True);
  SetCapture(FWnd);
  SetCursor(LoadCursor(0, IDC_ARROW));
  CubxCallNotifyWinEvent(EVENT_SYSTEM_MENUSTART, FWnd, OBJID_CLIENT,
    CHILDID_SELF);
  FInited := True;
end;

destructor TCubxModalHandler.Destroy;
begin
  CubxCallLockSetForegroundWindow(False);
  if FWnd <> 0 then
  begin
    if GetCapture = FWnd then
      ReleaseCapture;
    if FInited then
      CubxCallNotifyWinEvent(EVENT_SYSTEM_MENUEND, FWnd, OBJID_CLIENT,
        CHILDID_SELF);
    if FCreatedWnd then
      DeallocateHWnd(FWnd);
  end;
  if (FSaveFocusWnd <> 0) and (GetFocus = 0) then
    SetFocus(FSaveFocusWnd);
  inherited;
end;

procedure TCubxModalHandler.WndProc(var Msg: TMessage);
begin
  Msg.Result := DefWindowProc(FWnd, Msg.Msg, Msg.WParam, Msg.LParam);
  if (Msg.Msg = WM_CANCELMODE) and Assigned(FRootPopup) then
  begin
    try
      { We can receive a WM_CANCELMODE message during a modal loop if a
        dialog pops up. Respond by hiding menus to make it look like the
        modal loop has returned, even though it really hasn't yet. }
      FRootPopup.View.CancelMode;
    except
      Application.HandleException(Self);
    end;
  end;
end;

procedure TCubxModalHandler.Loop(const RootView: TCubxView;
  const AMouseDown, AExecuteSelected, AFromMSAA, TrackRightButton: Boolean);
var
  OriginalActiveWindow: HWND;

  function GetActiveView: TCubxView;
  begin
    Result := RootView;
    while Assigned(Result.FOpenViewerView) do
      Result := Result.FOpenViewerView;
  end;

  function GetCaptureView: TCubxView;
  begin
    Result := RootView;
    while Assigned(Result) and not Result.FCapture do
      Result := Result.FOpenViewerView;
  end;

  procedure UpdateAllSelections(const P: TPoint;
    const AllowNewSelection: Boolean);
  var
    View, CapView: TCubxView;
  begin
    View := GetActiveView;
    CapView := GetCaptureView;
    while Assigned(View) do
    begin
      if (CapView = nil) or (View = CapView) then
        View.UpdateSelection(P, AllowNewSelection);
      View := View.FParentView;
    end;
  end;

  function GetSelectedViewer(var AView: TCubxView;
    var AViewer: TCubxItemViewer): Boolean;
  { Returns True if AViewer <> nil. }
  var
    View: TCubxView;
  begin
    { Look for a capture item first }
    AView := GetCaptureView;
    if Assigned(AView) then
      AViewer := AView.FSelected
    else
    begin
      AView := nil;
      AViewer := nil;
      View := RootView;
      repeat
        if Assigned(View.FSelected) and View.FMouseOverSelected then
        begin
          AView := View;
          AViewer := View.FSelected;
          Break;
        end;
        if vsMouseInWindow in View.FState then
        begin
          { ...there is no current selection, but the mouse is still in the
            window. This can happen if the mouse is over the non-client area
            of the toolbar or popup window, or in an area not containing an
            item. }
          AView := View;
          Break;
        end;
        View := View.FOpenViewerView;
      until View = nil;
    end;
    Result := Assigned(AViewer);
  end;

  function ContinueLoop: Boolean;
  begin
    { Don't continue if the mouse capture is lost, if a (modeless) top-level
      window is shown causing the active window to change, or if EndModal*
      was called. }
    Result := (GetCapture = FWnd) and (GetActiveWindow = OriginalActiveWindow)
      and not RootView.IsModalEnding;
  end;

  function SendKeyEvent(const View: TCubxView; var Key: Word;
    const Shift: TShiftState): Boolean;
  begin
    Result := True;
    if Assigned(View.FSelected) then
    begin
      View.FSelected.KeyDown(Key, Shift);
      if RootView.IsModalEnding then
        Exit;
    end;
    if Key <> 0 then
    begin
      View.KeyDown(Key, Shift);
      if RootView.IsModalEnding then
        Exit;
    end;
    Result := False;
  end;

  procedure DoHintMouseMessage(const Ctl: TControl; const P: TPoint);
  var
    M: TMessage;
  begin
    M.Msg := WM_MOUSEMOVE;
    M.WParam := 0;
    M.LParam := MAKELPARAM(Word(P.X), Word(P.Y));
    M.Result := 0;
    Application.HintMouseMessage(Ctl, TLMessage(M));
  end;

  procedure MouseMoved;
  var
    Cursor: HCURSOR;
    View: TCubxView;
    Viewer: TCubxItemViewer;
    P: TPoint;
  begin
    UpdateAllSelections(LastPos, True);
    Cursor := 0;
    if GetSelectedViewer(View, Viewer) then
    begin
      P := View.FWindow.ScreenToClient(LastPos);
      if ((vsAlwaysShowHints in View.FStyle) or
        (tboShowHint in Viewer.Item.FEffectiveOptions)) and
        not View.FCapture then
      begin
        { Display popup hint for the item. Update is called first to
          minimize flicker caused by the hiding & showing of the hint
          window. }
        View.FWindow.Update;
        DoHintMouseMessage(View.FWindow, P);
      end
      else
        Application.CancelHint;
      Dec(P.X, Viewer.BoundsRect.Left);
      Dec(P.Y, Viewer.BoundsRect.Top);
      Viewer.GetCursor(P, Cursor);
    end
    else
      Application.CancelHint;
    if Cursor = 0 then
      Cursor := LoadCursor(0, IDC_ARROW);
    SetCursor(Cursor);
    if Assigned(Viewer) then
      Viewer.MouseMove(P.X, P.Y);
  end;

  procedure UpdateAppHint;
  var
    View: TCubxView;
  begin
    View := RootView;
    while Assigned(View.FOpenViewerView) and
      Assigned(View.FOpenViewerView.FSelected) do
      View := View.FOpenViewerView;
    if Assigned(View.FSelected) then
      Application.Hint := GetLongHint(View.FSelected.Item.Hint)
    else
      Application.Hint := '';
  end;

  procedure HandleTimer(const View: TCubxView;
    const ID: TCubxViewTimerID);
  begin
    case ID of
      tiOpen:
        begin
          { Similar to standard menus, always close child popups, even if
            Selected = OpenViewer.
            Note: CloseChildPopups and OpenChildPopup will stop the
            tiClose and tiOpen timers respectively. }
          View.CloseChildPopups;
          View.OpenChildPopup(False);
        end;
      tiClose:
        begin
          { Note: CloseChildPopups stops the tiClose timer. }
          View.CloseChildPopups;
        end;
      tiScrollUp:
        if View.FShowUpArrow then
          View.Scroll(False)
        else
          View.StopTimer(tiScrollUp);
      tiScrollDown:
        if View.FShowDownArrow then
          View.Scroll(True)
        else
          View.StopTimer(tiScrollDown);
    end;
  end;

var
  MouseDownOnMenu: Boolean;
  Msg: Windows.MSG;
  P: TPoint;
  Ctl: TControl;
  View: TCubxView;
  ConvertedKey: Char;
  IsOnlyItemWithAccel: Boolean;
  MouseIsDown: Boolean;
  Key: Word;
  Shift: TShiftState;
  Viewer: TCubxItemViewer;
begin
  RootView.FDoneActionData.DoneAction := tbdaNone;
  RootView.ValidatePositions;
  try
    try
      RootView.FCaptureWnd := FWnd;
      MouseDownOnMenu := False;
      if AMouseDown then
      begin
        P := RootView.FSelected.ScreenToClient(CubxGetMessagePosAsPoint);
        RootView.FSelected.MouseDown([], P.X, P.Y, MouseDownOnMenu);
        if RootView.IsModalEnding then
          Exit;
        { Never keep MouseDownOnMenu True on the first click. }
        MouseDownOnMenu := False;
      end
      else if AExecuteSelected then
      begin
        RootView.ExecuteSelected(not AFromMSAA);
        if RootView.IsModalEnding then
          Exit;
      end;
      OriginalActiveWindow := GetActiveWindow;
      while ContinueLoop do
      begin
        { Examine the next message before popping it out of the queue. }
        if not Windows.PeekMessage(Msg, 0, 0, 0, PM_NOREMOVE) then
        begin
          { No message available; wait for one to arrive. }
          WaitMessage;
          Continue;
        end;
        case Msg.message of
          WM_LBUTTONDOWN, WM_RBUTTONDOWN:
            begin
              P := Msg.pt;
              Ctl := FindDragTarget(P, True);
              { Was the mouse not clicked on a popup, or was it clicked on
                a popup that is not a child of RootView? (The latter can
                happen when in customization mode, for example, if the user
                right-clicks a popup menu being customized and the context
                menu is displayed.) }
              if (not(Ctl is TCubxPopupWindow)) or
                (not RootView.ContainsView(TCubxPopupWindow(Ctl).FView)) then
              begin
                { If the root view is a popup, or if the root view is a
                  toolbar and the user clicked outside the toolbar or in its
                  non-client area (e.g. on its drag handle), exit. }
                if RootView.FIsPopup or (Ctl <> RootView.FWindow) or
                  (not PtInRect(RootView.FWindow.ClientRect,
                  RootView.FWindow.ScreenToClient(P))) then
                  Exit
                else if Msg.message = WM_LBUTTONDOWN then
                begin
                  { If the user clicked inside a toolbar on anything but an
                    item, exit. }
                  UpdateAllSelections(P, True);
                  if (RootView.FSelected = nil) or
                    not RootView.FMouseOverSelected or
                    (tbisClicksTransparent in
                    RootView.FSelected.Item.ItemStyle) then
                    Exit;
                end;
              end;
            end;
        end;
        { Now pop the message out of the queue. }
        if not Windows.PeekMessage(Msg, 0, Msg.message, Msg.message,
          PM_REMOVE or PM_NOYIELD) then
          Continue;
        case Msg.message of
          $4D:
            { This undocumented message is sent to the focused window when
              F1 is pressed. Windows handles it by sending a WM_HELP message
              to the same window. We don't want this to happen while a menu
              is up, so swallow the message. }
            ;
          WM_CONTEXTMENU:
            { Windows still sends WM_CONTEXTMENU messages for "context menu"
              keystrokes even if WM_KEYUP messages are never dispatched,
              so it must specifically ignore this message. }
            ;
          WM_KEYFIRST..WM_KEYLAST:
            begin
              Application.CancelHint;
              MouseIsDown := (GetKeyState(VK_LBUTTON) < 0) or
                (TrackRightButton and (GetKeyState(VK_RBUTTON) < 0));
              case Msg.message of
                WM_KEYDOWN, WM_SYSKEYDOWN:
                  begin
                    Key := Word(Msg.wParam);
                    if not MouseIsDown or (Key = VK_F1) then
                    begin
                      if SendKeyEvent(GetActiveView, Key,
                        KeyDataToShiftState(PtrInt(Msg.lParam))) then
                        Exit;
                      { If it's not handled by a KeyDown method, translate
                        it into a WM_*CHAR message. }
                      if Key <> 0 then
                        Windows.TranslateMessage(Msg);
                    end;
                  end;
                WM_CHAR, WM_SYSCHAR:
                  if not MouseIsDown then
                  begin
                    Key := Word(Msg.wParam);
                    View := GetActiveView;
                    ConvertedKey := Chr(Key);
                    Viewer := View.NextSelectableWithAccel(View.FSelected,
                      ConvertedKey, False, IsOnlyItemWithAccel);
                    if Viewer = nil then
                    begin
                      if (Key in [VK_SPACE, Ord('-')]) and
                        not RootView.FIsPopup and (View = RootView) and
                        (GetActiveWindow <> 0) then
                      begin
                        RootView.EndModalWithSystemMenu(GetActiveWindow, Key);
                        Exit;
                      end
                      else
                        MessageBeep(0);
                    end
                    else
                    begin
                      View.Selected := Viewer;
                      View.ScrollSelectedIntoView;
                      if IsOnlyItemWithAccel then
                        View.ExecuteSelected(True);
                    end;
                  end;
              end;
            end;
          WM_TIMER:
            begin
              Ctl := FindControl(Msg.hwnd);
              if Assigned(Ctl) and (Ctl is TCubxPopupWindow) and
                (Msg.wParam >= ViewTimerBaseID +
                Ord(Low(TCubxViewTimerID))) and
                (Msg.wParam <= ViewTimerBaseID +
                Ord(High(TCubxViewTimerID))) then
              begin
                if Assigned(TCubxPopupWindow(Ctl).FView) then
                  HandleTimer(TCubxPopupWindow(Ctl).FView,
                    TCubxViewTimerID(Msg.wParam - ViewTimerBaseID));
              end
              else
                Windows.DispatchMessage(Msg);
            end;
          $118: ;
            { ^ Like standard menus, don't dispatch WM_SYSTIMER messages
              (the internal Windows message used for things like caret
              blink and list box scrolling). }
          WM_MOUSEFIRST..WM_MOUSELAST:
            case Msg.message of
              WM_MOUSEMOVE:
                if (Msg.pt.X <> LastPos.X) or (Msg.pt.Y <> LastPos.Y) then
                begin
                  LastPos := Msg.pt;
                  MouseMoved;
                end;
              WM_MOUSEWHEEL:
                if GetSelectedViewer(View, Viewer) then
                begin
                  P := Viewer.ScreenToClient(Msg.pt);
                  Viewer.MouseWheel(Smallint(Msg.wParam shr 16), P.X, P.Y);
                end;
              WM_LBUTTONDOWN, WM_LBUTTONDBLCLK, WM_RBUTTONDOWN:
                if (Msg.message <> WM_RBUTTONDOWN) or TrackRightButton then
                begin
                  Application.CancelHint;
                  MouseDownOnMenu := False;
                  Exclude(RootView.FState, vsIgnoreFirstMouseUp);
                  UpdateAllSelections(Msg.pt, True);
                  if GetSelectedViewer(View, Viewer) then
                  begin
                    if Msg.message <> WM_LBUTTONDBLCLK then
                      Shift := []
                    else
                      Shift := [ssDouble];
                    P := Viewer.ScreenToClient(Msg.pt);
                    Viewer.MouseDown(Shift, P.X, P.Y, MouseDownOnMenu);
                    LastPos := CubxGetMessagePosAsPoint;
                  end;
                end;
              WM_LBUTTONUP, WM_RBUTTONUP:
                if (Msg.message = WM_LBUTTONUP) or TrackRightButton then
                begin
                  UpdateAllSelections(Msg.pt, False);
                  { ^ False is used so that when a popup menu is displayed
                    with the cursor currently inside it, the item under the
                    cursor won't be accidentally selected when the user
                    releases the button. The user must move the mouse at
                    least one pixel (generating a WM_MOUSEMOVE message),
                    and then release the button. }
                  if not GetSelectedViewer(View, Viewer) then
                  begin
                    { Mouse was not released over any item. Cancel out of
                      the loop if it's outside all views, or is inside
                      unused space on a topmost toolbar. }
                    if (not Assigned(View)) or
                      ((View = RootView) and RootView.FIsToolbar) then
                    begin
                      if not(vsIgnoreFirstMouseUp in RootView.FState) then
                        Exit
                      else
                        Exclude(RootView.FState, vsIgnoreFirstMouseUp);
                    end;
                  end
                  else
                  begin
                    P := Viewer.ScreenToClient(Msg.pt);
                    Viewer.MouseUp(P.X, P.Y, MouseDownOnMenu);
                  end;
                end;
            end;
        else
          Windows.DispatchMessage(Msg);
        end;
        if not ContinueLoop then
          Exit;
        if LastPos.X = Low(LastPos.X) then
        begin
          { The capture was released; generate a fake mouse movement to
            update the selection. }
          LastPos := CubxGetMessagePosAsPoint;
          MouseMoved;
        end;
        UpdateAppHint;
      end;
    finally
      RootView.CancelCapture;
    end;
  finally
    RootView.FCaptureWnd := 0;
    Application.Hint := '';
    { Make sure there are no outstanding WM_*CHAR messages. }
    RemoveMessages(WM_CHAR, WM_DEADCHAR);
    RemoveMessages(WM_SYSCHAR, WM_SYSDEADCHAR);
    { Nor any outstanding 'send WM_HELP' messages caused by an earlier
      press of the F1 key. }
    RemoveMessages($4D, $4D);
  end;
end;

{ ------------------------------------------------------------------ }
{ TCubxItemActionLink                                                 }
{ ------------------------------------------------------------------ }

procedure TCubxItemActionLink.AssignClient(AClient: TObject);
begin
  FClient := AClient as TCubxItem;
end;

function TCubxItemActionLink.IsAutoCheckLinked: Boolean;
begin
  Result := (FClient.AutoCheck = (Action as TCustomAction).AutoCheck);
end;

function TCubxItemActionLink.IsCaptionLinked: Boolean;
begin
  Result := inherited IsCaptionLinked and
    (FClient.Caption = (Action as TCustomAction).Caption);
end;

function TCubxItemActionLink.IsCheckedLinked: Boolean;
begin
  Result := inherited IsCheckedLinked and
    (FClient.Checked = (Action as TCustomAction).Checked);
end;

function TCubxItemActionLink.IsEnabledLinked: Boolean;
begin
  Result := inherited IsEnabledLinked and
    (FClient.Enabled = (Action as TCustomAction).Enabled);
end;

function TCubxItemActionLink.IsHelpContextLinked: Boolean;
begin
  Result := inherited IsHelpContextLinked and
    (FClient.HelpContext = (Action as TCustomAction).HelpContext);
end;

function TCubxItemActionLink.IsHintLinked: Boolean;
begin
  Result := inherited IsHintLinked and
    (FClient.Hint = (Action as TCustomAction).Hint);
end;

function TCubxItemActionLink.IsImageIndexLinked: Boolean;
begin
  Result := inherited IsImageIndexLinked and
    (FClient.ImageIndex = (Action as TCustomAction).ImageIndex);
end;

function TCubxItemActionLink.IsShortCutLinked: Boolean;
begin
  Result := inherited IsShortCutLinked and
    (FClient.ShortCut = (Action as TCustomAction).ShortCut);
end;

function TCubxItemActionLink.IsVisibleLinked: Boolean;
begin
  Result := inherited IsVisibleLinked and
    (FClient.Visible = (Action as TCustomAction).Visible);
end;

function TCubxItemActionLink.IsOnExecuteLinked: Boolean;
begin
  Result := CubxMethodsEqual(TMethod(FClient.OnClick),
    TMethod(TCustomAction(Action).OnExecute));
end;

procedure TCubxItemActionLink.SetAutoCheck(Value: Boolean);
begin
  if IsAutoCheckLinked then
    FClient.AutoCheck := Value;
end;

procedure TCubxItemActionLink.SetCaption(const Value: String);
begin
  if IsCaptionLinked then
    FClient.Caption := Value;
end;

procedure TCubxItemActionLink.SetChecked(Value: Boolean);
begin
  if IsCheckedLinked then
    FClient.Checked := Value;
end;

procedure TCubxItemActionLink.SetEnabled(Value: Boolean);
begin
  if IsEnabledLinked then
    FClient.Enabled := Value;
end;

procedure TCubxItemActionLink.SetHelpContext(Value: THelpContext);
begin
  if IsHelpContextLinked then
    FClient.HelpContext := Value;
end;

procedure TCubxItemActionLink.SetHint(const Value: String);
begin
  if IsHintLinked then
    FClient.Hint := Value;
end;

procedure TCubxItemActionLink.SetImageIndex(Value: Integer);
begin
  if IsImageIndexLinked then
    FClient.ImageIndex := Value;
end;

procedure TCubxItemActionLink.SetShortCut(Value: TShortCut);
begin
  if IsShortCutLinked then
    FClient.ShortCut := Value;
end;

procedure TCubxItemActionLink.SetVisible(Value: Boolean);
begin
  if IsVisibleLinked then
    FClient.Visible := Value;
end;

procedure TCubxItemActionLink.SetOnExecute(Value: TNotifyEvent);
begin
  if IsOnExecuteLinked then
    FClient.OnClick := Value;
end;

{ ------------------------------------------------------------------ }
{ TCubxItem                                                           }
{ ------------------------------------------------------------------ }

function ItemContainingItems(const AItem: TCubxItem): TCubxItem;
begin
  if Assigned(AItem) and Assigned(AItem.FLinkSubitems) then
    Result := AItem.FLinkSubitems
  else
    Result := AItem;
end;

constructor TCubxItem.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FEnabled := True;
  FImageIndex := -1;
  FInheritOptions := True;
  FItemStyle := [tbisSelectable, tbisRedrawOnSelChange,
    tbisRedrawOnMouseOverChange];
  FVisible := True;
  ReferenceClickWnd;
end;

destructor TCubxItem.Destroy;
var
  I: Integer;
begin
  Destroying;
  RemoveFromClickList(Self);
  { Child items are freed before the parent link is dropped, so the
    parent's notification machinery stays valid while they are freed. }
  for I := Count - 1 downto 0 do
    Items[I].Free;
  if Assigned(FParent) then
    FParent.Remove(Self);
  FreeAndNil(FItems);
  FActionLink.Free;
  FActionLink := nil;
  FreeAndNil(FSubMenuImagesChangeLink);
  FreeAndNil(FImagesChangeLink);
  inherited Destroy;
  if Assigned(FNotifyList) then
  begin
    for I := FNotifyList.Count - 1 downto 0 do
      TCubxItemChangedNotificationData(FNotifyList[I]).Free;
    FNotifyList.Free;
  end;
  FLinkParents.Free;
  ReleaseClickWnd;
end;

function TCubxItem.IsCaptionStored: Boolean;
begin
  Result := (ActionLink = nil) or not FActionLink.IsCaptionLinked;
end;

function TCubxItem.IsCheckedStored: Boolean;
begin
  Result := (ActionLink = nil) or not FActionLink.IsCheckedLinked;
end;

function TCubxItem.IsEnabledStored: Boolean;
begin
  Result := (ActionLink = nil) or not FActionLink.IsEnabledLinked;
end;

function TCubxItem.IsHintStored: Boolean;
begin
  Result := (ActionLink = nil) or not FActionLink.IsHintLinked;
end;

function TCubxItem.IsHelpContextStored: Boolean;
begin
  Result := (ActionLink = nil) or not FActionLink.IsHelpContextLinked;
end;

function TCubxItem.IsImageIndexStored: Boolean;
begin
  Result := (ActionLink = nil) or not FActionLink.IsImageIndexLinked;
end;

function TCubxItem.IsShortCutStored: Boolean;
begin
  Result := (ActionLink = nil) or not FActionLink.IsShortCutLinked;
end;

function TCubxItem.IsVisibleStored: Boolean;
begin
  Result := (ActionLink = nil) or not FActionLink.IsVisibleLinked;
end;

function TCubxItem.IsOnClickStored: Boolean;
begin
  Result := (ActionLink = nil) or not FActionLink.IsOnExecuteLinked;
end;

function TCubxItem.GetAction: TBasicAction;
begin
  if FActionLink <> nil then
    Result := FActionLink.Action
  else
    Result := nil;
end;

function TCubxItem.GetActionLinkClass: TCubxItemActionLinkClass;
begin
  Result := TCubxItemActionLink;
end;

procedure TCubxItem.DoActionChange(Sender: TObject);
begin
  if Sender = Action then
    ActionChange(Sender, False);
end;

procedure TCubxItem.ActionChange(Sender: TObject; CheckDefaults: Boolean);
begin
  if Action is TCustomAction then
    with TCustomAction(Sender) do
    begin
      if not CheckDefaults or (Self.AutoCheck = False) then
        Self.AutoCheck := AutoCheck;
      if not CheckDefaults or (Self.Caption = '') then
        Self.Caption := Caption;
      if not CheckDefaults or (Self.Checked = False) then
        Self.Checked := Checked;
      if not CheckDefaults or (Self.Enabled = True) then
        Self.Enabled := Enabled;
      if not CheckDefaults or (Self.HelpContext = 0) then
        Self.HelpContext := HelpContext;
      if not CheckDefaults or (Self.Hint = '') then
        Self.Hint := Hint;
      if not CheckDefaults or (Self.ImageIndex = -1) then
        Self.ImageIndex := ImageIndex;
      if not CheckDefaults or (Self.ShortCut = scNone) then
        Self.ShortCut := ShortCut;
      if not CheckDefaults or (Self.Visible = True) then
        Self.Visible := Visible;
      if not CheckDefaults or not Assigned(Self.OnClick) then
        Self.OnClick := OnExecute;
    end;
end;

procedure TCubxItem.SetAction(Value: TBasicAction);
begin
  if Value = nil then
  begin
    FActionLink.Free;
    FActionLink := nil;
  end
  else
  begin
    if FActionLink = nil then
      FActionLink := GetActionLinkClass.Create(Self);
    FActionLink.Action := Value;
    FActionLink.OnChange := @DoActionChange;
    { Check two csLoading conditions: the action's own component state,
      and the item's. This covers actions that live on forms created
      before or after the item. }
    ActionChange(Value, (csLoading in Value.ComponentState) or
      (csLoading in ComponentState));
    Value.FreeNotification(Self);
  end;
end;

procedure TCubxItem.InitiateAction;
begin
  if FActionLink <> nil then
    FActionLink.Update;
end;

procedure TCubxItem.Loaded;
begin
  inherited Loaded;
  if Action <> nil then
    ActionChange(Action, True);
end;

procedure TCubxItem.GetChildren(Proc: TGetChildProc; Root: TComponent);
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    Proc(Items[I]);
end;

procedure TCubxItem.SetChildOrder(Child: TComponent; Order: Integer);
var
  I: Integer;
begin
  I := IndexOf(Child as TCubxItem);
  if I <> -1 then
    Move(I, Order);
end;

function TCubxItem.HasParent: Boolean;
begin
  Result := True;
end;

function TCubxItem.GetParentComponent: TComponent;
begin
  if (FParent <> nil) and (FParent.FParentComponent <> nil) then
    Result := FParent.FParentComponent
  else
    Result := FParent;
end;

procedure TCubxItem.SetName(const NewName: TComponentName);
begin
  if Name <> NewName then
  begin
    inherited SetName(NewName);
    if Assigned(FParent) then
      FParent.Notify(tbicNameChanged, -1, Self);
  end;
end;

procedure TCubxItem.SetParentComponent(Value: TComponent);
var
  RootItem: TCubxItem;
begin
  if FParent <> nil then
    FParent.Remove(Self);
  if Value <> nil then
  begin
    RootItem := CubxGetItems(Value);
    if Assigned(RootItem) then
      RootItem.Add(Self)
    else
      raise ECubxItemError.CreateFmt(SItemParentInvalid, [Value.ClassName]);
  end;
end;

procedure TCubxItem.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation = opRemove then
  begin
    CubxRemoveFromList(FLinkParents, AComponent);
    if AComponent = Action then Action := nil;
    if AComponent = Images then Images := nil;
    if AComponent = SubMenuImages then SubMenuImages := nil;
    if AComponent = LinkSubitems then LinkSubitems := nil;
  end;
end;

class procedure TCubxItem.IndexError;
begin
  raise ECubxItemError.Create(SItemIndexOutOfBounds);
end;

class procedure TCubxItem.ClickWndProc(var Message: TMessage);
var
  List: TList;
  I: Integer;
  Item: TObject;
begin
  if Message.Msg = CUBX_WM_CLICKITEM then
  begin
    List := ClickList;
    if Assigned(List) then
    begin
      I := Message.LParam;
      if (I >= 0) and (I < List.Count) then
      begin
        Item := TObject(List[I]);
        List[I] := nil;
        { If the value is the ClickList object itself, the entry was
          'removed' by RemoveFromClickList. }
        if Item = List then
          Item := nil;
      end
      else
        Item := nil;

      { Remove trailing nil entries; not strictly necessary, but keeps
        the list small. }
      for I := List.Count - 1 downto 0 do
      begin
        if List[I] = nil then
          List.Delete(I)
        else
          Break;
      end;

      if Assigned(Item) then
      begin
        try
          if Item is TCubxItem then
            TCubxItem(Item).Click
          else if Item is TCubxItemViewer then
            TCubxItemViewer(Item).AccSelect(Message.WParam <> 0);
        except
          Application.HandleException(Item);
        end;
      end;
    end;
  end
  else
    with Message do
      Result := DefWindowProc(ClickWnd, Msg, wParam, lParam);
end;

procedure TCubxItem.PostClick;
{ Posts a message that causes the item's Click handler to run when the
  message loop resumes. Use this instead of Click while a WM_SYSCOMMAND
  may be under processing. }
begin
  QueueClick(Self, 0);
end;

procedure TCubxItem.Click;
begin
  if Enabled then
  begin
    if AutoCheck then
      Checked := not Checked;
    { Call OnClick if assigned and not equal to the action's OnExecute.
      If the action's OnExecute is assigned, call it through the link;
      otherwise call OnClick. }
    if Assigned(FOnClick) and (Action <> nil) and
      not CubxMethodsEqual(TMethod(FOnClick), TMethod(Action.OnExecute)) then
      FOnClick(Self)
    else
      if not (csDesigning in ComponentState) and (ActionLink <> nil) then
        ActionLink.Execute
      else
        if Assigned(FOnClick) then
          FOnClick(Self);
  end;
end;

function TCubxItem.GetCount: Integer;
begin
  if FItems = nil then
    Result := 0
  else
    Result := FItems.Count;
end;

function TCubxItem.GetItem(Index: Integer): TCubxItem;
begin
  if (FItems = nil) or (Index < 0) or (Index >= FItems.Count) then
  begin
    IndexError;
    Result := nil;
    Exit;
  end;
  Result := TCubxItem(FItems[Index]);
end;

procedure TCubxItem.Add(AItem: TCubxItem);
begin
  Insert(Count, AItem);
end;

procedure TCubxItem.InternalNotify(Ancestor: TCubxItem; NestingLevel: Integer;
  Action: TCubxItemChangedAction; Index: Integer; Item: TCubxItem);
{ Ancestor is the item's parent, or — for group items — a group that
  links to the parent of the item the notification concerns. }

  procedure RelayToParentOf(const AItem: TCubxItem);
  begin
    if NestingLevel > MaxGroupLevel then
      Exit;
    if (tbisEmbeddedGroup in AItem.ItemStyle) and Assigned(AItem.Parent) then
    begin
      if Ancestor = Self then
        AItem.Parent.InternalNotify(AItem, NestingLevel + 1, Action, Index, Item)
      else
        { Don't alter Ancestor on subsequent relays; only on the first. }
        AItem.Parent.InternalNotify(Ancestor, NestingLevel + 1, Action, Index, Item);
    end;
  end;

var
  I: Integer;
  P: TCubxItem;
  SaveProc: TCubxItemChangedProc;
begin
  { If Self is a group item, relay the notification to the parent. }
  RelayToParentOf(Self);
  { If any group items are linked to Self, relay to those parents. }
  if Assigned(FLinkParents) then
    for I := 0 to FLinkParents.Count - 1 do
    begin
      P := TCubxItem(FLinkParents[I]);
      if P <> Parent then
        RelayToParentOf(P);
    end;
  if Assigned(FNotifyList) then
  begin
    I := 0;
    while I < FNotifyList.Count do
    begin
      with TCubxItemChangedNotificationData(FNotifyList[I]) do
      begin
        SaveProc := Proc;
        Proc(Ancestor, Ancestor <> Self, Action, Index, Item);
      end;
      { Is I now out of bounds? }
      if I >= FNotifyList.Count then
        Break;
      { Only proceed to the next index if the list didn't change. }
      if CubxMethodsEqual(
        TMethod(TCubxItemChangedNotificationData(FNotifyList[I]).Proc),
        TMethod(SaveProc)) then
        Inc(I);
    end;
  end;
end;

procedure TCubxItem.Notify(Action: TCubxItemChangedAction; Index: Integer;
  Item: TCubxItem);
begin
  InternalNotify(Self, 0, Action, Index, Item);
end;

procedure TCubxItem.ViewBeginUpdate;
begin
  Notify(tbicSubitemsBeginUpdate, -1, nil);
end;

procedure TCubxItem.ViewEndUpdate;
begin
  Notify(tbicSubitemsEndUpdate, -1, nil);
end;

procedure TCubxItem.Insert(NewIndex: Integer; AItem: TCubxItem);
begin
  if Assigned(AItem.FParent) then
    raise ECubxItemError.Create(SItemReinserted);
  if (NewIndex < 0) or (NewIndex > Count) then
    IndexError;
  if FItems = nil then
    FItems := TList.Create;
  FItems.Insert(NewIndex, AItem);
  AItem.FParent := Self;
  ViewBeginUpdate;
  try
    Notify(tbicInserted, NewIndex, AItem);
    AItem.RefreshOptions;
  finally
    ViewEndUpdate;
  end;
end;

procedure TCubxItem.Delete(Index: Integer);
var
  Item: TCubxItem;
begin
  Item := Items[Index]; { raises if out of range }
  Notify(tbicDeleting, Index, Item);
  Item.FParent := nil;
  FItems.Delete(Index);
end;

function TCubxItem.IndexOf(AItem: TCubxItem): Integer;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if FItems[I] = Pointer(AItem) then
      Exit(I);
  Result := -1;
end;

procedure TCubxItem.Remove(Item: TCubxItem);
var
  I: Integer;
begin
  I := IndexOf(Item);
  if I <> -1 then
    Delete(I);
end;

procedure TCubxItem.Clear;
var
  I: Integer;
begin
  for I := Count - 1 downto 0 do
    Items[I].Free;
end;

procedure TCubxItem.Move(CurIndex, NewIndex: Integer);
var
  Item: TCubxItem;
begin
  if CurIndex <> NewIndex then
  begin
    if (NewIndex < 0) or (NewIndex >= Count) then
      IndexError;
    Item := Items[CurIndex];
    ViewBeginUpdate;
    try
      Delete(CurIndex);
      Insert(NewIndex, Item);
    finally
      ViewEndUpdate;
    end;
  end;
end;

function TCubxItem.ContainsItem(AItem: TCubxItem): Boolean;
begin
  while Assigned(AItem) and (AItem <> Self) do
    AItem := AItem.Parent;
  Result := Assigned(AItem);
end;

procedure TCubxItem.RegisterNotification(ANotify: TCubxItemChangedProc);
var
  I: Integer;
  Data: TCubxItemChangedNotificationData;
begin
  if FNotifyList = nil then
    FNotifyList := TList.Create;
  for I := 0 to FNotifyList.Count - 1 do
    with TCubxItemChangedNotificationData(FNotifyList[I]) do
      if CubxMethodsEqual(TMethod(ANotify), TMethod(Proc)) then
      begin
        Inc(RefCount);
        Exit;
      end;
  FNotifyList.Expand;
  Data := TCubxItemChangedNotificationData.Create;
  Data.Proc := ANotify;
  Data.RefCount := 1;
  FNotifyList.Add(Data);
end;

procedure TCubxItem.UnregisterNotification(ANotify: TCubxItemChangedProc);
var
  I: Integer;
  Data: TCubxItemChangedNotificationData;
begin
  if Assigned(FNotifyList) then
    for I := 0 to FNotifyList.Count - 1 do
    begin
      Data := TCubxItemChangedNotificationData(FNotifyList[I]);
      if CubxMethodsEqual(TMethod(Data.Proc), TMethod(ANotify)) then
      begin
        Dec(Data.RefCount);
        if Data.RefCount = 0 then
        begin
          FNotifyList.Delete(I);
          Data.Free;
          if FNotifyList.Count = 0 then
            FreeAndNil(FNotifyList);
        end;
        Break;
      end;
    end;
end;

function TCubxItem.GetPopupWindowClass: TCubxPopupWindowClass;
begin
  Result := TCubxPopupWindow;
end;

procedure TCubxItem.DoPopup(Sender: TCubxItem; FromLink: Boolean);
begin
  if Assigned(FOnPopup) then
    FOnPopup(Sender, FromLink);
  if not (tbisCombo in ItemStyle) then
    Click;
end;

function TCubxItem.CreatePopup(const ParentView: TCubxView;
  const ParentViewer: TCubxItemViewer; const PositionAsSubmenu,
  SelectFirstItem, Customizing: Boolean; const APopupPoint: TPoint;
  const Alignment: TCubxPopupAlignment): TCubxPopupWindow;

  function CountObscured(X, Y, W, H: Integer): Integer;
  var
    I: Integer;
    P: TPoint;
    V: TCubxItemViewer;
  begin
    Result := 0;
    if ParentView = nil then
      Exit;
    P := ParentView.FWindow.ClientToScreen(CubxPoint(0, 0));
    Dec(X, P.X);
    Dec(Y, P.Y);
    Inc(W, X);
    Inc(H, Y);
    for I := 0 to ParentView.FViewers.Count - 1 do
    begin
      V := ParentView.Viewers[I];
      if V.Show and (V.BoundsRect.Left >= X) and (V.BoundsRect.Right <= W) and
        (V.BoundsRect.Top >= Y) and (V.BoundsRect.Bottom <= H) then
        Inc(Result);
    end;
  end;

var
  EventItem, ParentItem: TCubxItem;
  Opposite: Boolean;
  ChevronParentView: TCubxView;
  X, X2, Y, Y2, W, H: Integer;
  P: TPoint;
  RepeatCalcX: Boolean;
  ParentItemRect, MonitorRect: TRect;
begin
  EventItem := ItemContainingItems(Self);
  if EventItem <> Self then
    EventItem.DoPopup(Self, True);
  DoPopup(Self, False);

  ChevronParentView := GetChevronParentView;
  if ChevronParentView = nil then
    ParentItem := Self
  else
    ParentItem := ChevronParentView.FParentItem;

  Opposite := Assigned(ParentView) and (vsOppositePopup in ParentView.FState);
  Result := GetPopupWindowClass.CreatePopupWindow(nil, ParentView, ParentItem,
    Customizing);
  try
    if Assigned(ChevronParentView) then
    begin
      ChevronParentView.FreeNotification(Result.View);
      Result.View.FChevronParentView := ChevronParentView;
      Result.View.FIsToolbar := True;
      Result.View.Style := Result.View.Style +
        (ChevronParentView.Style * [vsAlwaysShowHints]);
      Result.Color := clBtnFace;
    end;

    { Calculate ParentItemRect and MonitorRect (the monitor the popup is
      confined to). }
    if Assigned(ParentView) then
    begin
      ParentView.ValidatePositions;
      ParentItemRect := ParentViewer.BoundsRect;
      P := ParentView.FWindow.ClientToScreen(CubxPoint(0, 0));
      Types.OffsetRect(ParentItemRect, P.X, P.Y);
      if not IsRectEmpty(ParentView.FMonitorRect) then
        MonitorRect := ParentView.FMonitorRect
      else
        MonitorRect := CubxGetRectOfMonitorContainingRect(ParentItemRect, False);
    end
    else
    begin
      ParentItemRect.TopLeft := APopupPoint;
      ParentItemRect.BottomRight := APopupPoint;
      MonitorRect := CubxGetRectOfMonitorContainingPoint(APopupPoint, False);
    end;
    Result.View.FMonitorRect := MonitorRect;

    { Initialize item positions and the size of the popup window. }
    if ChevronParentView = nil then
      Result.View.FMaxHeight := (MonitorRect.Bottom - MonitorRect.Top) -
        (cubxPopupMenuWindowNCSize * 2)
    else
      Result.View.WrapOffset := (MonitorRect.Right - MonitorRect.Left) -
        (cubxPopupMenuWindowNCSize * 2);
    if SelectFirstItem then
      Result.View.Selected := Result.View.FirstSelectable;
    Result.View.UpdatePositions;
    W := Result.Width;
    H := Result.Height;

    { Calculate the initial X,Y position of the popup window. }
    if Assigned(ParentView) then
    begin
      if not PositionAsSubmenu then
      begin
        if ChevronParentView = nil then
        begin
          if (ParentView = nil) or (ParentView.FOrientation <> tbvoVertical) then
          begin
            if GetSystemMetrics(SM_MENUDROPALIGNMENT) = 0 then
              X := ParentItemRect.Left
            else
              X := ParentItemRect.Right - W;
            Y := ParentItemRect.Bottom;
          end
          else
          begin
            X := ParentItemRect.Left - W;
            Y := ParentItemRect.Top;
          end;
        end
        else
        begin
          if ChevronParentView.FOrientation <> tbvoVertical then
          begin
            X := ParentItemRect.Right - W;
            Y := ParentItemRect.Bottom;
          end
          else
          begin
            X := ParentItemRect.Left - W;
            Y := ParentItemRect.Top;
          end;
        end;
      end
      else
      begin
        X := ParentItemRect.Right - cubxPopupMenuWindowNCSize;
        Y := ParentItemRect.Top - cubxPopupMenuWindowNCSize;
      end;
    end
    else
    begin
      X := APopupPoint.X;
      Y := APopupPoint.Y;
      case Alignment of
        tbpaRight: Dec(X, W);
        tbpaCenter: Dec(X, W div 2);
      end;
    end;

    { Adjust Y: if the window would go off the bottom of the monitor,
      try placing it above the parent item. }
    if (Y + H > MonitorRect.Bottom) and
      ((ParentView = nil) or (ParentView.FOrientation <> tbvoVertical)) then
    begin
      if not PositionAsSubmenu then
        Y2 := ParentItemRect.Top
      else
        Y2 := ParentItemRect.Bottom + cubxPopupMenuWindowNCSize;
      Dec(Y2, H);
      if Y2 >= MonitorRect.Top then
        Y := Y2;
    end;
    { Clip to the monitor if it still doesn't fit. }
    if Y + H > MonitorRect.Bottom then
      Y := MonitorRect.Bottom - H;
    if Y < MonitorRect.Top then
      Y := MonitorRect.Top;

    { Other position adjustments. }
    if not PositionAsSubmenu then
    begin
      if (ParentView = nil) and (Alignment = tbpaRight) and
        (X < MonitorRect.Left) then
        Inc(X, W);
      if X + W > MonitorRect.Right then
      begin
        if Assigned(ParentView) or (Alignment <> tbpaLeft) then
          X := MonitorRect.Right;
        Dec(X, W);
      end;
      if X < MonitorRect.Left then
        X := MonitorRect.Left;
      if (ParentView = nil) or (ParentView.FOrientation <> tbvoVertical) then
      begin
        Y2 := ParentItemRect.Top - H;
        if Y2 >= MonitorRect.Top then
        begin
          { Would popping out to the top obscure fewer items? }
          if (CountObscured(X, Y2, W, H) < CountObscured(X, Y, W, H)) or
            ((Y < ParentItemRect.Bottom) and (Y + H > ParentItemRect.Top) and
             (X < ParentItemRect.Right) and (X + W > ParentItemRect.Left)) then
            Y := Y2;
        end;
        { Keep a tall popup from overlapping the parent item. }
        if (Y < ParentItemRect.Bottom) and (Y + H > ParentItemRect.Top) and
          (X < ParentItemRect.Right) and (X + W > ParentItemRect.Left) then
        begin
          if ParentItemRect.Right + W <= MonitorRect.Right then
            X := ParentItemRect.Right
          else
            X := ParentItemRect.Left - W;
          if X < MonitorRect.Left then
            X := MonitorRect.Left;
        end;
      end
      else
      begin
        X2 := ParentItemRect.Right;
        if X2 + W <= MonitorRect.Right then
        begin
          { Would popping out to the right obscure fewer items? }
          if (CountObscured(X2, Y, W, H) < CountObscured(X, Y, W, H)) or
            ((Y < ParentItemRect.Bottom) and (Y + H > ParentItemRect.Top) and
             (X < ParentItemRect.Right) and (X + W > ParentItemRect.Left)) then
            X := X2;
        end;
        { Keep a wide popup from overlapping the parent item. }
        if (Y < ParentItemRect.Bottom) and (Y + H > ParentItemRect.Top) and
          (X < ParentItemRect.Right) and (X + W > ParentItemRect.Left) then
        begin
          if ParentItemRect.Bottom + H <= MonitorRect.Bottom then
            Y := ParentItemRect.Bottom
          else
            Y := ParentItemRect.Top - H;
          if Y < MonitorRect.Top then
            Y := MonitorRect.Top;
        end;
      end;
    end
    else
    begin
      { Nested submenus go left to right; when they run out of room,
        switch directions. }
      repeat
        RepeatCalcX := False;
        X2 := X;
        if Opposite or (X2 + W > MonitorRect.Right) then
        begin
          if Assigned(ParentView) then
            X2 := ParentItemRect.Left + cubxPopupMenuWindowNCSize;
          Dec(X2, W);
          if not Opposite then
            Include(Result.View.FState, vsOppositePopup)
          else
          begin
            if X2 < MonitorRect.Left then
            begin
              Opposite := False;
              RepeatCalcX := True;
            end
            else
              Include(Result.View.FState, vsOppositePopup);
          end;
        end;
      until not RepeatCalcX;
      X := X2;
      if X < MonitorRect.Left then
        X := MonitorRect.Left;
    end;

    Result.SetBounds(X, Y, W, H);
    if Assigned(ParentView) then
    begin
      Result.FreeNotification(ParentView);
      ParentView.FOpenViewerWindow := Result;
      ParentView.FOpenViewerView := Result.View;
      ParentView.FOpenViewer := ParentViewer;
      if ParentView.FIsToolbar then
      begin
        Include(ParentView.FState, vsDropDownMenus);
        ParentView.Invalidate(ParentViewer);
        ParentView.FWindow.Update;
      end;
    end;
    Include(Result.View.FState, vsDrawInOrder);
    { Cubx shows popups immediately (no fade animation), but still
      honours the system sound scheme. }
    Result.Visible := True;
    if CubxNeedToPlaySound('MenuPopup') then
      CubxPlaySystemSound('MenuPopup');
    CubxCallNotifyWinEvent(EVENT_SYSTEM_MENUPOPUPSTART,
      Result.View.FWindow.Handle, OBJID_CLIENT, CHILDID_SELF);
    { Call NotifyFocusEvent now that the window is visible. }
    if Assigned(Result.View.Selected) then
      Result.View.NotifyFocusEvent;
  except
    Result.Free;
    raise;
  end;
end;

function TCubxItem.OpenPopup(const SelectFirstItem, TrackRightButton: Boolean;
  const PopupPoint: TPoint; const Alignment: TCubxPopupAlignment;
  const ReturnClickedItemOnly: Boolean): TCubxItem;
var
  ModalHandler: TCubxModalHandler;
  APopup: TCubxPopupWindow;
  DoneActionData: TCubxDoneActionData;
begin
  ModalHandler := TCubxModalHandler.Create(0);
  try
    APopup := CreatePopup(nil, nil, False, SelectFirstItem, False, PopupPoint,
      Alignment);
    try
      Include(APopup.View.FState, vsIgnoreFirstMouseUp);
      ModalHandler.RootPopup := APopup;
      ModalHandler.Loop(APopup.View, False, False, False, TrackRightButton);
      DoneActionData := APopup.View.FDoneActionData;
    finally
      ModalHandler.RootPopup := nil;
      { Remove vsModal before any view destruction so NotifyFocusEvent
        becomes a no-op. }
      Exclude(APopup.View.FState, vsModal);
      APopup.Free;
    end;
  finally
    ModalHandler.Free;
  end;
  Result := ProcessDoneAction(DoneActionData, ReturnClickedItemOnly);
end;

function TCubxItem.Popup(X, Y: Integer; TrackRightButton: Boolean;
  Alignment: TCubxPopupAlignment = tbpaLeft;
  ReturnClickedItemOnly: Boolean = False): TCubxItem;
var
  P: TPoint;
begin
  P.X := X;
  P.Y := Y;
  Result := OpenPopup(False, TrackRightButton, P, Alignment,
    ReturnClickedItemOnly);
end;

function TCubxItem.FindItemWithShortCut(AShortCut: TShortCut;
  var ATopmostParent: TCubxItem): TCubxItem;

  function DoItem(AParentItem: TCubxItem; LinkDepth: Integer): TCubxItem;
  var
    I: Integer;
    NewParentItem, Item: TCubxItem;
  begin
    Result := nil;
    NewParentItem := AParentItem;
    if Assigned(NewParentItem.LinkSubitems) then
    begin
      NewParentItem := NewParentItem.LinkSubitems;
      Inc(LinkDepth);
      if LinkDepth > 25 then
        Exit; { prevent infinite link recursion }
    end;
    for I := 0 to NewParentItem.Count - 1 do
    begin
      Item := NewParentItem.Items[I];
      if Item.ShortCut = AShortCut then
      begin
        Result := Item;
        Exit;
      end;
      Result := DoItem(Item, LinkDepth);
      if Assigned(Result) then
      begin
        ATopmostParent := Item;
        Exit;
      end;
    end;
  end;

begin
  ATopmostParent := nil;
  Result := DoItem(Self, 0);
end;

function TCubxItem.IsShortCut(var Message: TWMKey): Boolean;
var
  AShortCut: TShortCut;
  ShiftState: TShiftState;
  ShortCutItem, TopmostItem, Item, EventItem: TCubxItem;
  I: Integer;
label StartOver;
begin
  Result := False;
  ShiftState := KeyDataToShiftState(PtrInt(Message.KeyData));
  AShortCut := Menus.ShortCut(Message.CharCode, ShiftState);
StartOver:
  ShortCutItem := FindItemWithShortCut(AShortCut, TopmostItem);
  if Assigned(ShortCutItem) then
  begin
    { Send OnPopup/OnClick events to ShortCutItem's parents so they can
      update the Enabled state if needed. }
    Item := Self;
    repeat
      if not Item.Enabled then
        Exit;
      EventItem := ItemContainingItems(Item);
      if not (csDesigning in ComponentState) then
        for I := 0 to EventItem.Count - 1 do
          EventItem.Items[I].InitiateAction;
      if not (tbisEmbeddedGroup in Item.ItemStyle) then
      begin
        if EventItem <> Item then
        begin
          try
            EventItem.DoPopup(Item, True);
          except
            Application.HandleException(Self);
          end;
        end;
        try
          Item.DoPopup(Item, False);
        except
          Application.HandleException(Self);
        end;
      end;
      ShortCutItem := Item.FindItemWithShortCut(AShortCut, TopmostItem);
      if ShortCutItem = nil then
        { Can no longer find the shortcut inside TopmostItem; start over
          because the shortcut might have moved. }
        goto StartOver;
      Item := TopmostItem;
    until Item = nil;
    if ShortCutItem.Enabled then
    begin
      try
        ShortCutItem.Click;
      except
        Application.HandleException(Self);
      end;
      Result := True;
    end;
  end;
end;

function TCubxItem.GetChevronParentView: TCubxView;
begin
  Result := nil;
end;

function TCubxItem.GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
begin
  Result := TCubxItemViewer;
end;

function TCubxItem.NeedToRecreateViewer(AViewer: TCubxItemViewer): Boolean;
begin
  Result := False;
end;

function TCubxItem.GetItemStyle: TCubxItemStyle;
begin
  Result := FItemStyle;
end;

function TCubxItem.GetShortCutText: String;
var
  P: Integer;
begin
  P := Pos(#9, Caption);
  if P = 0 then
  begin
    if ShortCut <> 0 then
      Result := ShortCutToText(ShortCut)
    else
      Result := '';
  end
  else
    Result := Copy(Caption, P + 1, MaxInt);
end;

procedure TCubxItem.Change(NeedResize: Boolean);
const
  ItemChangedActions: array[Boolean] of TCubxItemChangedAction =
    (tbicInvalidate, tbicInvalidateAndResize);
begin
  if Assigned(FParent) then
    FParent.Notify(ItemChangedActions[NeedResize], -1, Self);
end;

procedure TCubxItem.RecreateItemViewers;
begin
  if Assigned(FParent) then
    FParent.Notify(tbicRecreateItemViewers, -1, Self);
end;

procedure TCubxItem.ImageListChangeHandler(Sender: TObject);
var
  Resize: Boolean;
begin
  if Sender = FSubMenuImages then
  begin
    FSubMenuImagesChangeLink.FLastWidth := FSubMenuImages.Width;
    FSubMenuImagesChangeLink.FLastHeight := FSubMenuImages.Height;
    SubMenuImagesChanged;
  end
  else
  begin
    { Sender is FImages. }
    Resize := False;
    if (FImagesChangeLink.FLastWidth <> FImages.Width) or
      (FImagesChangeLink.FLastHeight <> FImages.Height) then
    begin
      FImagesChangeLink.FLastWidth := FImages.Width;
      FImagesChangeLink.FLastHeight := FImages.Height;
      Resize := True;
    end;
    Change(Resize);
  end;
end;

procedure TCubxItem.SubMenuImagesChanged;
begin
  Notify(tbicSubMenuImagesChanged, -1, nil);
end;

procedure TCubxItem.TurnSiblingsOff;
var
  I: Integer;
  Item: TCubxItem;
begin
  if (GroupIndex <> 0) and Assigned(FParent) then
    for I := 0 to FParent.Count - 1 do
    begin
      Item := FParent[I];
      if (Item <> Self) and (Item.GroupIndex = GroupIndex) then
        Item.Checked := False;
    end;
end;

procedure TCubxItem.SetCaption(Value: String);
begin
  if FCaption <> Value then
  begin
    FCaption := Value;
    Change(True);
  end;
end;

procedure TCubxItem.SetChecked(Value: Boolean);
begin
  if FChecked <> Value then
  begin
    FChecked := Value;
    Change(False);
    if Value then
      TurnSiblingsOff;
  end;
end;

procedure TCubxItem.SetDisplayMode(Value: TCubxItemDisplayMode);
begin
  if FDisplayMode <> Value then
  begin
    FDisplayMode := Value;
    Change(True);
  end;
end;

procedure TCubxItem.EnabledChanged;
begin
  Change(False);
end;

procedure TCubxItem.SetEnabled(Value: Boolean);
begin
  if FEnabled <> Value then
  begin
    FEnabled := Value;
    EnabledChanged;
  end;
end;

procedure TCubxItem.SetGroupIndex(Value: Integer);
begin
  if FGroupIndex <> Value then
  begin
    FGroupIndex := Value;
    if Checked then
      TurnSiblingsOff;
  end;
end;

procedure TCubxItem.SetImageIndex(Value: TImageIndex);
var
  HadNoImage: Boolean;
begin
  if FImageIndex <> Value then
  begin
    HadNoImage := FImageIndex = -1;
    FImageIndex := Value;
    Change(HadNoImage xor (Value = -1));
  end;
end;

function TCubxItem.ChangeImages(var AImages: TCustomImageList;
  const Value: TCustomImageList; var AChangeLink: TCubxImageChangeLink): Boolean;
{ Returns True if the image list was resized. }
var
  LastWidth, LastHeight: Integer;
begin
  Result := False;
  LastWidth := -1;
  LastHeight := -1;
  if Assigned(AImages) then
  begin
    LastWidth := AImages.Width;
    LastHeight := AImages.Height;
    AImages.UnregisterChanges(AChangeLink);
    if Value = nil then
    begin
      AChangeLink.Free;
      AChangeLink := nil;
      Result := True;
    end;
  end;
  AImages := Value;
  if Assigned(Value) then
  begin
    Result := (Value.Width <> LastWidth) or (Value.Height <> LastHeight);
    if AChangeLink = nil then
    begin
      AChangeLink := TCubxImageChangeLink.Create;
      AChangeLink.FLastWidth := Value.Width;
      AChangeLink.FLastHeight := Value.Height;
      AChangeLink.OnChange := @ImageListChangeHandler;
    end;
    Value.RegisterChanges(AChangeLink);
    Value.FreeNotification(Self);
  end;
end;

procedure TCubxItem.SetImages(Value: TCustomImageList);
begin
  if FImages <> Value then
    Change(ChangeImages(FImages, Value, FImagesChangeLink));
end;

procedure TCubxItem.SetSubMenuImages(Value: TCustomImageList);
begin
  if FSubMenuImages <> Value then
  begin
    ChangeImages(FSubMenuImages, Value, FSubMenuImagesChangeLink);
    SubMenuImagesChanged;
  end;
end;

procedure TCubxItem.SetInheritOptions(Value: Boolean);
begin
  if FInheritOptions <> Value then
  begin
    FInheritOptions := Value;
    RefreshOptions;
  end;
end;

procedure TCubxItem.SetLinkSubitems(Value: TCubxItem);
begin
  if Value = Self then
    Value := nil;
  if FLinkSubitems <> Value then
  begin
    if Assigned(FLinkSubitems) then
      CubxRemoveFromList(FLinkSubitems.FLinkParents, Self);
    FLinkSubitems := Value;
    if Assigned(Value) then
    begin
      Value.FreeNotification(Self);
      CubxAddToList(Value.FLinkParents, Self);
    end;
    Notify(tbicSubitemsChanged, -1, nil);
  end;
end;

function TCubxItem.FixOptions(const AOptions: TCubxItemOptions): TCubxItemOptions;
begin
  Result := AOptions;
  if not (tboToolbarStyle in Result) then
    Exclude(Result, tboToolbarSize);
end;

procedure TCubxItem.RefreshOptions;
const
  NonInheritedOptions = [tboDefault];
  ChangeOptions = [tboDefault, tboDropdownArrow, tboImageAboveCaption,
    tboNoRotation, tboSameWidth, tboToolbarStyle, tboToolbarSize];
var
  OldOptions, NewOptions: TCubxItemOptions;
  I: Integer;
  Item: TCubxItem;
begin
  OldOptions := FEffectiveOptions;
  if FInheritOptions and Assigned(FParent) then
    NewOptions := FParent.FEffectiveOptions - NonInheritedOptions
  else
    NewOptions := [];
  NewOptions := FixOptions(NewOptions - FMaskOptions + FOptions);
  if FEffectiveOptions <> NewOptions then
  begin
    FEffectiveOptions := NewOptions;
    if (OldOptions * ChangeOptions) <> (NewOptions * ChangeOptions) then
      Change(True);
    for I := 0 to Count - 1 do
    begin
      Item := Items[I];
      if Item.FInheritOptions then
        Item.RefreshOptions;
    end;
  end;
end;

procedure TCubxItem.SetMaskOptions(Value: TCubxItemOptions);
begin
  if FMaskOptions <> Value then
  begin
    FMaskOptions := Value;
    RefreshOptions;
  end;
end;

procedure TCubxItem.SetOptions(Value: TCubxItemOptions);
begin
  Value := FixOptions(Value);
  if FOptions <> Value then
  begin
    FOptions := Value;
    RefreshOptions;
  end;
end;

procedure TCubxItem.SetRadioItem(Value: Boolean);
begin
  if FRadioItem <> Value then
  begin
    FRadioItem := Value;
    Change(False);
  end;
end;

procedure TCubxItem.SetVisible(Value: Boolean);
begin
  if FVisible <> Value then
  begin
    FVisible := Value;
    Change(True);
  end;
end;

{ TCubxGroupItem }

constructor TCubxGroupItem.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ItemStyle := ItemStyle + [tbisEmbeddedGroup, tbisSubitemsEditable];
end;

{ TCubxSubmenuItem }

constructor TCubxSubmenuItem.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ItemStyle := ItemStyle + [tbisSubmenu, tbisSubitemsEditable];
end;

function TCubxSubmenuItem.GetDropdownCombo: Boolean;
begin
  Result := tbisCombo in ItemStyle;
end;

procedure TCubxSubmenuItem.SetDropdownCombo(Value: Boolean);
begin
  if (tbisCombo in ItemStyle) <> Value then
  begin
    if Value then
      ItemStyle := ItemStyle + [tbisCombo]
    else
      ItemStyle := ItemStyle - [tbisCombo];
    Change(True);
  end;
end;

{ TCubxSeparatorItem }

constructor TCubxSeparatorItem.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ItemStyle := ItemStyle - [tbisSelectable, tbisRedrawOnSelChange,
    tbisRedrawOnMouseOverChange] + [tbisSeparator, tbisClicksTransparent];
end;

function TCubxSeparatorItem.GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
begin
  Result := TCubxSeparatorItemViewer;
end;

procedure TCubxSeparatorItem.SetBlank(Value: Boolean);
begin
  if FBlank <> Value then
  begin
    FBlank := Value;
    Change(False);
  end;
end;

{ ------------------------------------------------------------------ }
{ Local drawing helpers                                                }
{ ------------------------------------------------------------------ }

function CubxStripAccelChars(const S: String): String;
{ Removes every '&' character from S. }
var
  I: Integer;
begin
  Result := S;
  I := 1;
  while I <= Length(Result) do
  begin
    if Result[I] = '&' then
      Delete(Result, I, 1)
    else
      Inc(I);
  end;
end;

function CubxStripTrailingPunctuation(const S: String): String;
{ Removes a trailing ':' or '...' from S. }
var
  L: Integer;
begin
  Result := S;
  L := Length(Result);
  if (L > 1) and (Result[L] = ':') then
    SetLength(Result, L - 1)
  else if (L > 3) and (Result[L - 2] = '.') and (Result[L - 1] = '.') and
    (Result[L] = '.') then
    SetLength(Result, L - 3);
end;

function CubxGetTextWidth(ACanvas: TCanvas; const S: String;
  const Prefix: Boolean): Integer;
{ Width of S using the canvas font. If Prefix, accelerator markers are
  removed first. }
begin
  if Prefix then
    Result := ACanvas.TextWidth(CubxStripAccelChars(S))
  else
    Result := ACanvas.TextWidth(S);
end;

{ Draws a 1px raised (Pressed=False) or sunken (Pressed=True) frame,
  matching the classic toolbar button edge look. }
procedure CubxDrawToolbarEdge(ACanvas: TCanvas; const R: TRect;
  Pressed: Boolean);
var
  DarkColor, LightColor: TColor;
begin
  if Pressed then
  begin
    DarkColor := clBtnShadow;
    LightColor := clBtnHighlight;
  end
  else
  begin
    DarkColor := clBtnHighlight;
    LightColor := clBtnShadow;
  end;
  ACanvas.Pen.Color := DarkColor;
  ACanvas.MoveTo(R.Left, R.Top);
  ACanvas.LineTo(R.Right - 1, R.Top);
  ACanvas.LineTo(R.Right - 1, R.Bottom - 1);
  ACanvas.Pen.Color := LightColor;
  ACanvas.MoveTo(R.Right - 1, R.Bottom - 1);
  ACanvas.LineTo(R.Left, R.Bottom - 1);
  ACanvas.LineTo(R.Left, R.Top);
end;

var
  DitherBitmap: TBitmap;

function CubxGetDitherBitmap: TBitmap;
{ 50% dither pattern (button face / highlight) used to fill checked
  toolbar items. Cached for the lifetime of the unit. }
begin
  if DitherBitmap = nil then
  begin
    DitherBitmap := TBitmap.Create;
    DitherBitmap.PixelFormat := pf24bit;
    DitherBitmap.SetSize(2, 2);
    DitherBitmap.Canvas.Brush.Color := clBtnFace;
    DitherBitmap.Canvas.FillRect(0, 0, 2, 2);
    DitherBitmap.Canvas.Brush.Color := clBtnHighlight;
    DitherBitmap.Canvas.FillRect(0, 0, 1, 1);
    DitherBitmap.Canvas.FillRect(1, 1, 2, 2);
  end;
  Result := DitherBitmap;
end;

{ Creates a copy of the DC's current font rotated 270 degrees
  (counter-clockwise), for vertical toolbar captions. }
function CubxCreateRotatedFont(DC: HDC): HFONT;
var
  LF: LOGFONTW;
  TM: TTextMetric;
begin
  Result := 0;
  if GetObjectW(GetCurrentObject(DC, OBJ_FONT), SizeOf(LF), @LF) = 0 then
    Exit;
  LF.lfEscapement := 2700;
  LF.lfOrientation := 2700;
  LF.lfOutPrecision := OUT_TT_ONLY_PRECIS;
  { Don't let a raster font be substituted for a TrueType look. }
  if SameText(LF.lfFaceName, 'MS Sans Serif') or
    SameText(LF.lfFaceName, 'Microsoft Sans Serif') then
    StrPLCopy(LF.lfFaceName, 'Tahoma', 31);
  { Use the actual pixel height of the current font. }
  if GetTextMetrics(DC, TM) then
  begin
    if LF.lfHeight <= 0 then
      LF.lfHeight := -(TM.tmHeight - TM.tmInternalLeading)
    else
      LF.lfHeight := TM.tmHeight;
  end;
  Result := CreateFontIndirectW(LF);
end;

{ Like DrawText, but draws text at a 270 degree angle. Accelerator
  markers are stripped; '&&' becomes a literal ampersand. }
procedure CubxDrawRotatedText(DC: HDC; const AText: String;
  const ARect: TRect);
var
  RotatedFont, SaveFont: HFONT;
  Text: String;
  WText: UnicodeString;
  P: Integer;
  Rect: TRect;
begin
  RotatedFont := CubxCreateRotatedFont(DC);
  if RotatedFont = 0 then
    Exit;
  try
    SaveFont := SelectObject(DC, RotatedFont);
    try
      SetBkMode(DC, TRANSPARENT);
      { Process the prefix: single '&' marks an accelerator, '&&' is a
        literal ampersand. }
      Text := '';
      P := 1;
      while P <= Length(AText) do
      begin
        if AText[P] = '&' then
        begin
          if (P < Length(AText)) and (AText[P + 1] = '&') then
          begin
            Text := Text + '&';
            Inc(P, 2);
          end
          else
            Inc(P);
        end
        else
        begin
          Text := Text + AText[P];
          Inc(P);
        end;
      end;
      Rect := ARect;
      { Text is UTF-8; the wide API takes UTF-16. }
      WText := UTF8Decode(Text);
      DrawTextW(DC, PWideChar(WText), Length(WText), Rect,
        DT_SINGLELINE or DT_NOPREFIX or DT_VCENTER);
    finally
      SelectObject(DC, SaveFont);
    end;
  finally
    DeleteObject(RotatedFont);
  end;
end;

{ ------------------------------------------------------------------ }
{ TCubxSeparatorItemViewer                                             }
{ ------------------------------------------------------------------ }

procedure TCubxSeparatorItemViewer.CalcSize(const Canvas: TCanvas;
  var AWidth, AHeight: Integer);
begin
  if not IsToolbarStyle then
    { Menu separators have a fixed height. }
    AHeight := PPIScale(10)
  else
  begin
    AWidth := PPIScale(6);
    AHeight := PPIScale(6);
  end;
end;

function TCubxSeparatorItemViewer.GetLineSepOffset: Integer;
begin
  Result := PPIScale(cubxLineSepOffsetDefault);
end;

function TCubxSeparatorItemViewer.GetDockedLineSepOffset: Integer;
begin
  Result := PPIScale(cubxDockedLineSepOffsetDefault);
end;

function TCubxSeparatorItemViewer.GetMenuSeparatorOffset: Integer;
begin
  Result := PPIScale(cubxMenuSeparatorOffsetDefault);
end;

procedure TCubxSeparatorItemViewer.Paint(const Canvas: TCanvas;
  const ClientAreaRect: TRect; IsSelected, IsPushed, UseDisabledShadow: Boolean);
var
  R: TRect;
  ToolbarStyle, Horiz, LineSep: Boolean;
begin
  if TCubxSeparatorItem(Item).FBlank then
    Exit;

  R := ClientAreaRect;
  ToolbarStyle := IsToolbarStyle;
  { In a horizontal popup, separators run horizontally; in a vertical
    toolbar they run vertically. Line separators invert this. }
  Horiz := not ToolbarStyle or (View.FOrientation = tbvoVertical);
  LineSep := tbisLineSep in State;
  if LineSep then
    Horiz := not Horiz;
  if Horiz then
  begin
    R.Top := R.Bottom div 2 - PPIScale(1);
    if not ToolbarStyle then
      InflateRect(R, -cubxMenuSeparatorOffset, 0)
    else if LineSep then
      if View.FOrientation = tbvoFloating then
        InflateRect(R, -cubxLineSepOffset, 0)
      else
        InflateRect(R, -cubxDockedLineSepOffset, 0);
    CubxDrawSeparatorLine(Canvas, R, False);
  end
  else
  begin
    R.Left := R.Right div 2 - PPIScale(1);
    if LineSep then
      InflateRect(R, 0, -cubxDockedLineSepOffset);
    CubxDrawSeparatorLine(Canvas, R, True);
  end;
end;

function TCubxSeparatorItemViewer.UsesSameWidth: Boolean;
begin
  Result := False;
end;

{ ------------------------------------------------------------------ }
{ TCubxControlItem                                                     }
{ ------------------------------------------------------------------ }

constructor TCubxControlItem.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ItemStyle := ItemStyle - [tbisSelectable] + [tbisClicksTransparent];
end;

destructor TCubxControlItem.Destroy;
begin
  inherited Destroy;
  { Free the associated control after the item is completely destroyed. }
  if not FDontFreeControl and Assigned(FControl) and
    not (csAncestor in FControl.ComponentState) then
    FControl.Free;
end;

procedure TCubxControlItem.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FControl) then
    Control := nil;
end;

procedure TCubxControlItem.SetControl(Value: TControl);
begin
  if FControl <> Value then
  begin
    FControl := Value;
    if Assigned(Value) then
      Value.FreeNotification(Self);
    Change(True);
  end;
end;

{ ------------------------------------------------------------------ }
{ TCubxItemViewer                                                      }
{ ------------------------------------------------------------------ }

constructor TCubxItemViewer.Create(AView: TCubxView; AItem: TCubxItem;
  AGroupLevel: Integer);
begin
  inherited Create;
  FItem := AItem;
  FView := AView;
  FGroupLevel := AGroupLevel;
  ReferenceClickWnd;
end;

destructor TCubxItemViewer.Destroy;
begin
  RemoveFromClickList(Self);
  inherited Destroy;
  ReleaseClickWnd;
end;

procedure TCubxItemViewer.AccSelect(const AExecute: Boolean);
{ Called by ClickWndProc when a viewer is in ClickList. Accessibility
  support is not part of Cubx; this simply executes the item. }
begin
  if AExecute then
    DoExecute;
end;

function TCubxItemViewer.PPIScale(Value: Integer): Integer;
begin
  Result := FView.PPIScale(Value);
end;

function TCubxItemViewer.GetCaptionText: String;
var
  P: Integer;
begin
  Result := Item.Caption;
  P := Pos(#9, Result);
  if P <> 0 then
    SetLength(Result, P - 1);
end;

function TCubxItemViewer.GetHintText: String;
begin
  Result := GetShortHint(Item.Hint);
  { If there is no short hint, use the caption for the hint. Like
    Office, strip any trailing colon or ellipsis. }
  if (Result = '') and not (tboNoAutoHint in Item.EffectiveOptions) and
    ((not (tbisSubmenu in Item.ItemStyle)) or (tbisCombo in Item.ItemStyle) or
      not CaptionShown) then
    Result := CubxStripAccelChars(
      CubxStripTrailingPunctuation(GetCaptionText));
  { Call the associated action's OnHint handler to post-process. }
  if Assigned(Item.ActionLink) and
    (Item.ActionLink.Action is TCustomAction) then
  begin
    if not TCustomAction(Item.ActionLink.Action).DoHint(Result) then
      Result := '';
  end;
  { Add shortcut text. }
  if (Result <> '') and Application.HintShortCuts and
    (Item.ShortCut <> scNone) then
    Result := Format('%s (%s)', [Result, ShortCutToText(Item.ShortCut)]);
end;

function TCubxItemViewer.CaptionShown: Boolean;
begin
  Result := (GetCaptionText <> '') and
    ((not IsToolbarSize) or (Item.ImageIndex < 0) or
     (Item.DisplayMode in [nbdmTextOnly, nbdmImageAndText])) or
    (tboImageAboveCaption in Item.EffectiveOptions);
end;

function TCubxItemViewer.ImageShown: Boolean;
begin
  Result := (Item.ImageIndex >= 0) and
    ((Item.DisplayMode in [nbdmDefault, nbdmImageAndText]) or
     (IsToolbarStyle and (Item.DisplayMode = nbdmTextOnlyInMenus)));
end;

function TCubxItemViewer.GetImageList: TCustomImageList;
var
  V: TCubxView;
begin
  Result := Item.Images;
  if not Assigned(Result) then
  begin
    V := View;
    repeat
      if Assigned(V.FCurParentItem) then
      begin
        Result := V.FCurParentItem.SubMenuImages;
        if Assigned(Result) then
          Break;
      end;
      if Assigned(V.FParentItem) then
      begin
        Result := V.FParentItem.SubMenuImages;
        if Assigned(Result) then
          Break;
      end;
      V := V.FParentView;
    until not Assigned(V);
  end;
end;

function TCubxItemViewer.GetImageSize: TSize;
var
  IL: TCustomImageList;
begin
  IL := GetImageList;
  if Assigned(IL) then
  begin
    Result.cx := IL.Width;
    Result.cy := IL.Height;
  end
  else
  begin
    Result.cx := 0;
    Result.cy := 0;
  end;
end;

function TCubxItemViewer.IsRotated: Boolean;
{ True when the caption should be drawn rotated (vertical text)
  underneath the image. }
begin
  Result := (View.FOrientation = tbvoVertical) and
    not (tboNoRotation in Item.EffectiveOptions) and
    not (tboImageAboveCaption in Item.EffectiveOptions);
end;

procedure TCubxItemViewer.CalcSize(const Canvas: TCanvas;
  var AWidth, AHeight: Integer);
var
  ToolbarStyle: Boolean;
  ImgList: TCustomImageList;
  ImgListSize: TSize;
  S: String;
  H, LeftMargin: Integer;
begin
  ToolbarStyle := IsToolbarStyle;
  ImgList := GetImageList;
  ImgListSize := GetImageSize;
  if ToolbarStyle then
  begin
    AWidth := PPIScale(6);
    AHeight := PPIScale(6);
  end
  else
  begin
    AWidth := 0;
    AHeight := 0;
  end;
  if (not ToolbarStyle) or CaptionShown then
  begin
    if not IsRotated then
    begin
      Inc(AHeight, Canvas.TextHeight(GetCaptionText));
      Inc(AWidth, CubxGetTextWidth(Canvas, GetCaptionText, True));
      if ToolbarStyle then
        Inc(AWidth, PPIScale(6));
    end
    else
    begin
      { Rotated text: width and height are swapped. }
      Inc(AWidth, Canvas.TextHeight(GetCaptionText));
      Inc(AHeight, CubxGetTextWidth(Canvas, GetCaptionText, True));
      if ToolbarStyle then
        Inc(AHeight, PPIScale(6));
    end;
  end;
  if ToolbarStyle and ImageShown and Assigned(ImgList) then
  begin
    if (not IsRotated) and not (tboImageAboveCaption in Item.EffectiveOptions) then
    begin
      Inc(AWidth, ImgListSize.cx + PPIScale(1));
      if AHeight < ImgListSize.cy + PPIScale(6) then
        AHeight := ImgListSize.cy + PPIScale(6);
    end
    else
    begin
      Inc(AHeight, ImgListSize.cy);
      if AWidth < ImgListSize.cx + PPIScale(7) then
        AWidth := ImgListSize.cx + PPIScale(7);
    end;
  end;
  if ToolbarStyle and (tbisSubmenu in Item.ItemStyle) then
  begin
    if tbisCombo in Item.ItemStyle then
      Inc(AWidth, cubxDropdownComboArrowWidth)
    else if tboDropdownArrow in Item.EffectiveOptions then
    begin
      if View.FOrientation <> tbvoVertical then
        Inc(AWidth, cubxDropdownArrowWidth)
      else
        Inc(AHeight, cubxDropdownArrowWidth);
    end;
  end;
  if not ToolbarStyle then
  begin
    Inc(AHeight, Canvas.TextHeight('Xg') div 4 + cubxMenuVerticalMargin);
    if Assigned(ImgList) then
    begin
      H := ImgListSize.cy + PPIScale(3);
      if H > AHeight then
        AHeight := H;
      LeftMargin := MulDiv(ImgListSize.cx + PPIScale(3), AHeight, H);
    end
    else
      LeftMargin := AHeight;
    Inc(AWidth, LeftMargin + cubxMenuImageTextSpace +
      cubxMenuLeftTextMargin + cubxMenuRightTextMargin);
    S := Item.GetShortCutText;
    if S <> '' then
      Inc(AWidth, (AHeight - PPIScale(6)) + CubxGetTextWidth(Canvas, S, True));
    Inc(AWidth, AHeight);
  end;
end;

procedure TCubxItemViewer.DrawItemCaption(const Canvas: TCanvas; ARect: TRect;
  const ACaption: String; ADrawDisabledShadow: Boolean; AFormat: UINT);
var
  Text: String;
  AccelIndex, X, Y, TW, TH, I: Integer;
  SaveColor: TColor;
  R: TRect;

  procedure DrawOne(const AColor: TColor; OffX, OffY: Integer);
  var
    UX: Integer;
  begin
    if IsRotated then
    begin
      { The GDI rotated-font path handles its own prefix processing. }
      R := ARect;
      Types.OffsetRect(R, OffX, OffY);
      SetTextColor(Canvas.Handle, ColorToRGB(AColor));
      CubxDrawRotatedText(Canvas.Handle, ACaption, R);
    end
    else
    begin
      TW := Canvas.TextWidth(Text);
      TH := Canvas.TextHeight(Text);
      if (AFormat and DT_CENTER) <> 0 then
        X := ARect.Left + ((ARect.Right - ARect.Left) - TW) div 2 + OffX
      else
        X := ARect.Left + OffX;
      if (AFormat and DT_VCENTER) <> 0 then
        Y := ARect.Top + ((ARect.Bottom - ARect.Top) - TH) div 2 + OffY
      else
        Y := ARect.Top + OffY;
      Canvas.Font.Color := AColor;
      Canvas.TextOut(X, Y, Text);
      { Underline the accelerator character, like DrawText does. }
      if (AccelIndex > 0) and ((AFormat and DT_HIDEPREFIX) = 0) then
      begin
        UX := X + Canvas.TextWidth(Copy(Text, 1, AccelIndex - 1));
        Canvas.Pen.Color := AColor;
        Canvas.MoveTo(UX, Y + TH);
        Canvas.LineTo(UX + Canvas.TextWidth(Text[AccelIndex]), Y + TH);
      end;
    end;
  end;

begin
  { Process the prefix: single '&' marks an accelerator, '&&' is a
    literal ampersand. }
  if (AFormat and DT_NOPREFIX) <> 0 then
  begin
    Text := ACaption;
    AccelIndex := -1;
  end
  else
  begin
    Text := '';
    AccelIndex := -1;
    I := 1;
    while I <= Length(ACaption) do
    begin
      if ACaption[I] = '&' then
      begin
        if (I < Length(ACaption)) and (ACaption[I + 1] = '&') then
        begin
          Text := Text + '&';
          Inc(I, 2);
        end
        else
        begin
          if AccelIndex = -1 then
            AccelIndex := Length(Text) + 1;
          Inc(I);
        end;
      end
      else
      begin
        Text := Text + ACaption[I];
        Inc(I);
      end;
    end;
  end;

  if not ADrawDisabledShadow then
    DrawOne(Canvas.Font.Color, 0, 0)
  else
  begin
    { Embossed disabled text: highlight copy offset by one pixel,
      then the shadow copy on top. }
    SaveColor := Canvas.Font.Color;
    DrawOne(clBtnHighlight, PPIScale(1), PPIScale(1));
    DrawOne(clBtnShadow, 0, 0);
    Canvas.Font.Color := SaveColor;
  end;
end;

procedure TCubxItemViewer.Paint(const Canvas: TCanvas;
  const ClientAreaRect: TRect; IsSelected, IsPushed, UseDisabledShadow: Boolean);
const
  BlackCheckMarkPoints: array[0..6] of TPoint = (
    (X: -2; Y: -2), (X: 0; Y: 0), (X: 4; Y: -4),
    (X: 4; Y: -3), (X: 0; Y: 1), (X: -2; Y: -1),
    (X: -2; Y: -2));
  WhiteCheckMarkPoints: array[0..4] of TPoint = (
    (X: -3; Y: -2), (X: -3; Y: -1), (X: 0; Y: 2),
    (X: 5; Y: -3), (X: 5; Y: -5));
var
  ToolbarStyle, ShowEnabled, ImageIsShown: Boolean;
  HasArrow: Boolean;
  MenuCheckWidth, MenuCheckHeight: Integer;
  R, RC, RD, BR: TRect;
  S: String;
  ImgList: TCustomImageList;
  ImgListSize: TSize;
  I, X, Y, LeftMargin: Integer;
  BlackPoints: array[0..6] of TPoint;
  WhitePoints: array[0..4] of TPoint;

  function GetDrawTextFlags: UINT;
  begin
    Result := 0;
    if not CubxAreKeyboardCuesEnabled and (vsUseHiddenAccels in View.FStyle) and
      not (vsShowAccels in View.FState) then
      Result := DT_HIDEPREFIX;
  end;

  procedure DrawSubmenuArrow;
  var
    P: array[0..2] of TPoint;

    procedure DrawWithColor(AColor: TColor; OffX, OffY: Integer);
    begin
      Canvas.Brush.Color := AColor;
      Canvas.Pen.Color := AColor;
      P[0] := CubxPoint(BR.Left + PPIScale(2) + OffX, BR.Top + OffY);
      P[1] := CubxPoint(BR.Right - PPIScale(2) + OffX,
        (BR.Top + BR.Bottom) div 2 + OffY);
      P[2] := CubxPoint(BR.Left + PPIScale(2) + OffX, BR.Bottom - 1 + OffY);
      Canvas.Polygon(P);
    end;

  begin
    if not UseDisabledShadow then
      DrawWithColor(Canvas.Font.Color, 0, 0)
    else
    begin
      DrawWithColor(clBtnHighlight, PPIScale(1), PPIScale(1));
      DrawWithColor(clBtnShadow, 0, 0);
    end;
  end;

  procedure DrawDropdownArrow(const ArrowRect: TRect; Rotated: Boolean);
    procedure DrawWithColor(AColor: TColor; OffX, OffY: Integer);
    var
      CX, CY: Integer;
      P: array[0..2] of TPoint;
    begin
      CX := (ArrowRect.Left + ArrowRect.Right) div 2;
      CY := (ArrowRect.Top + ArrowRect.Bottom) div 2;
      if not Rotated then
      begin
        Dec(CY, PPIScale(1));
        P[0] := CubxPoint(CX - PPIScale(2) + OffX, CY + OffY);
        P[1] := CubxPoint(CX + PPIScale(2) + OffX, CY + OffY);
        P[2] := CubxPoint(CX + OffX, CY + PPIScale(2) + OffY);
      end
      else
      begin
        Dec(CX, PPIScale(1));
        P[0] := CubxPoint(CX + OffX, CY + PPIScale(2) + OffY);
        P[1] := CubxPoint(CX + OffX, CY - PPIScale(2) + OffY);
        P[2] := CubxPoint(CX - PPIScale(2) + OffX, CY + OffY);
      end;
      Canvas.Pen.Color := AColor;
      Canvas.Brush.Color := AColor;
      Canvas.Polygon(P);
    end;
  begin
    if not UseDisabledShadow then
      DrawWithColor(Canvas.Font.Color, 0, 0)
    else
    begin
      DrawWithColor(clBtnHighlight, PPIScale(1), PPIScale(1));
      DrawWithColor(clBtnShadow, 0, 0);
    end;
  end;

begin
  ToolbarStyle := IsToolbarStyle;
  ShowEnabled := Item.Enabled or View.FCustomizing;
  HasArrow := (tbisSubmenu in Item.ItemStyle) and
    ((tbisCombo in Item.ItemStyle) or (tboDropdownArrow in Item.EffectiveOptions));
  MenuCheckWidth := GetSystemMetrics(SM_CXMENUCHECK);
  MenuCheckHeight := GetSystemMetrics(SM_CYMENUCHECK);
  ImgList := GetImageList;
  ImgListSize := GetImageSize;
  ImageIsShown := ImageShown and Assigned(ImgList);
  LeftMargin := 0;
  if not ToolbarStyle then
  begin
    if Assigned(ImgList) then
      LeftMargin := MulDiv(ImgListSize.cx + PPIScale(3), ClientAreaRect.Bottom,
        ImgListSize.cy + PPIScale(3))
    else
      LeftMargin := ClientAreaRect.Bottom;
  end;

  { Border }
  RC := ClientAreaRect;
  RD := CubxRect(0, 0, 0, 0);
  if ToolbarStyle then
  begin
    if HasArrow then
    begin
      if tbisCombo in Item.ItemStyle then
      begin
        Dec(RC.Right, cubxDropdownComboMargin);
        RD := RC;
        Dec(RC.Right, cubxDropdownComboArrowWidth - cubxDropdownComboMargin);
        RD.Left := RC.Right;
      end
      else
      begin
        if View.FOrientation <> tbvoVertical then
          RD := CubxRect(RC.Right - cubxDropdownArrowWidth - cubxDropdownArrowMargin,
            0, RC.Right - cubxDropdownArrowMargin, RC.Bottom)
        else
          RD := CubxRect(0, RC.Bottom - cubxDropdownArrowWidth - cubxDropdownArrowMargin,
            RC.Right, RC.Bottom - cubxDropdownArrowMargin);
      end;
    end;
    if (IsSelected and ShowEnabled) or Item.Checked or
      (csDesigning in Item.ComponentState) then
    begin
      if not (tbisCombo in Item.ItemStyle) then
        CubxDrawToolbarEdge(Canvas, RC, IsPushed or Item.Checked)
      else
      begin
        CubxDrawToolbarEdge(Canvas, RC, (IsPushed and View.FCapture) or Item.Checked);
        if (IsSelected and ShowEnabled) or
          (csDesigning in Item.ComponentState) then
          CubxDrawToolbarEdge(Canvas, RD, IsPushed and not View.FCapture);
      end;
    end;
    if HasArrow then
    begin
      if (not (tbisCombo in Item.ItemStyle)) and IsPushed then
        Types.OffsetRect(RD, PPIScale(1), PPIScale(1));
      DrawDropdownArrow(RD, (not (tbisCombo in Item.ItemStyle)) and
        (View.FOrientation = tbvoVertical));
    end;
    InflateRect(RC, -PPIScale(1), -PPIScale(1));
    if Item.Checked and not (IsSelected and ShowEnabled) then
    begin
      Canvas.Brush.Bitmap := CubxGetDitherBitmap;
      Canvas.FillRect(RC);
      Canvas.Brush.Style := bsClear;
    end;
    InflateRect(RC, -PPIScale(1), -PPIScale(1));
    if Item.Checked or
      ((IsSelected and IsPushed) and
       ((not (tbisCombo in Item.ItemStyle)) or View.FCapture)) then
      Types.OffsetRect(RC, PPIScale(1), PPIScale(1));
    if HasArrow and not (tbisCombo in Item.ItemStyle) then
    begin
      if View.FOrientation <> tbvoVertical then
        Dec(RC.Right, cubxDropdownArrowWidth)
      else
        Dec(RC.Bottom, cubxDropdownArrowWidth);
    end;
  end
  else
  begin
    { On selected menu items, fill the background with the selected
      color. }
    if IsSelected then
    begin
      R := RC;
      if ImageIsShown or Item.Checked then
        Inc(R.Left, LeftMargin + cubxMenuImageTextSpace);
      if (tbisCombo in Item.ItemStyle) and IsSelected and ShowEnabled then
        Dec(R.Right, MenuCheckWidth);
      Canvas.FillRect(R);
    end;
  end;

  { Adjust brush & font }
  Canvas.Brush.Style := bsClear;
  if tboDefault in Item.EffectiveOptions then
    with Canvas.Font do
      Style := Style + [fsBold];

  { Caption }
  if CaptionShown then
  begin
    S := GetCaptionText;
    R := RC;
    if ToolbarStyle then
    begin
      if ImageIsShown then
      begin
        if (not IsRotated) and not (tboImageAboveCaption in Item.EffectiveOptions) then
          Inc(R.Left, ImgListSize.cx + PPIScale(1))
        else
          Inc(R.Top, ImgListSize.cy + PPIScale(1));
      end;
      DrawItemCaption(Canvas, R, S, UseDisabledShadow,
        DT_SINGLELINE or DT_CENTER or DT_VCENTER or GetDrawTextFlags);
    end
    else
    begin
      Inc(R.Left, LeftMargin + cubxMenuImageTextSpace + cubxMenuLeftTextMargin);
      DrawItemCaption(Canvas, R, S, UseDisabledShadow,
        DT_SINGLELINE or DT_VCENTER or GetDrawTextFlags);
    end;
  end;

  { Shortcut and/or submenu arrow (menus only) }
  if not ToolbarStyle then
  begin
    S := Item.GetShortCutText;
    if S <> '' then
    begin
      R := RC;
      R.Left := R.Right - (R.Bottom - R.Top) - CubxGetTextWidth(Canvas, S, True);
      DrawItemCaption(Canvas, R, S, UseDisabledShadow,
        DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX);
    end;
    if tbisSubmenu in Item.ItemStyle then
    begin
      if tbisCombo in Item.ItemStyle then
      begin
        R := RC;
        R.Left := R.Right - MenuCheckWidth;
        if IsSelected and ShowEnabled then
          CubxDrawToolbarEdge(Canvas, R, True)
        else
        begin
          Dec(R.Left, PPIScale(1));
          Canvas.Pen.Color := clBtnShadow;
          if not IsSelected then
          begin
            Canvas.MoveTo(R.Left, R.Top);
            Canvas.LineTo(R.Left, R.Bottom);
          end
          else
            CubxDrawToolbarEdge(Canvas, R, True);
        end;
      end;
      BR := CubxRect(ClientAreaRect.Right - MenuCheckWidth,
        ClientAreaRect.Top + ((ClientAreaRect.Bottom - ClientAreaRect.Top) -
        MenuCheckHeight) div 2, ClientAreaRect.Right,
        ClientAreaRect.Top + ((ClientAreaRect.Bottom - ClientAreaRect.Top) +
        MenuCheckHeight) div 2);
      DrawSubmenuArrow;
    end;
  end;

  { Image, or check box }
  if ImageIsShown or (not ToolbarStyle and Item.Checked) then
  begin
    R := RC;
    if ToolbarStyle then
    begin
      if (not IsRotated) and not (tboImageAboveCaption in Item.EffectiveOptions) then
        R.Right := R.Left + ImgListSize.cx + PPIScale(2)
      else
        R.Bottom := R.Top + ImgListSize.cy + PPIScale(2);
    end
    else
    begin
      R.Right := R.Left + LeftMargin;
      if (IsSelected and ShowEnabled) or Item.Checked then
        CubxDrawToolbarEdge(Canvas, R, Item.Checked);
      if Item.Checked and not IsSelected then
      begin
        InflateRect(R, -PPIScale(1), -PPIScale(1));
        Canvas.Brush.Bitmap := CubxGetDitherBitmap;
        Canvas.FillRect(R);
        Canvas.Brush.Style := bsClear;
        InflateRect(R, PPIScale(1), PPIScale(1));
      end;
      if Item.Checked then
        Types.OffsetRect(R, PPIScale(1), PPIScale(1));
    end;
    if ImageIsShown then
    begin
      X := R.Left + ((R.Right - R.Left) - ImgListSize.cx) div 2;
      Y := R.Top + ((R.Bottom - R.Top) - ImgListSize.cy) div 2;
      if ImgList is TCubxCustomImageList then
        TCubxCustomImageList(ImgList).DrawState(Canvas, X, Y, Item.ImageIndex,
          ShowEnabled, IsSelected, Item.Checked)
      else if ShowEnabled then
        ImgList.Draw(Canvas, X, Y, Item.ImageIndex)
      else
        ImgList.Draw(Canvas, X, Y, Item.ImageIndex);
    end
    else if (not ToolbarStyle) and Item.Checked then
    begin
      { Draw a default check mark or radio button when the user hasn't
        supplied their own image. }
      X := (R.Left + R.Right) div 2;
      Y := (R.Top + R.Bottom) div 2;
      if Item.RadioItem then
      begin
        Canvas.Pen.Color := clBtnText;
        Canvas.Brush.Color := clBtnText;
        Canvas.Ellipse(X - PPIScale(3), Y - PPIScale(3),
          X + PPIScale(2), Y + PPIScale(2));
        Canvas.Pen.Color := clBtnHighlight;
        Canvas.Brush.Style := bsClear;
        Canvas.Ellipse(X - PPIScale(4), Y - PPIScale(4),
          X + PPIScale(3), Y + PPIScale(3));
      end
      else
      begin
        Dec(X, PPIScale(2));
        Inc(Y, PPIScale(1));
        for I := Low(BlackPoints) to High(BlackPoints) do
        begin
          BlackPoints[I].X := X + PPIScale(BlackCheckMarkPoints[I].X);
          BlackPoints[I].Y := Y + PPIScale(BlackCheckMarkPoints[I].Y);
        end;
        for I := Low(WhitePoints) to High(WhitePoints) do
        begin
          WhitePoints[I].X := X + PPIScale(WhiteCheckMarkPoints[I].X);
          WhitePoints[I].Y := Y + PPIScale(WhiteCheckMarkPoints[I].Y);
        end;
        Canvas.Pen.Color := clBtnText;
        Canvas.Polyline(BlackPoints);
        Canvas.Pen.Color := clBtnHighlight;
        Canvas.Polyline(WhitePoints);
      end;
    end;
  end;
end;

procedure TCubxItemViewer.GetCursor(const Pt: TPoint; var ACursor: HCURSOR);
begin
end;

function TCubxItemViewer.GetDropdownArrowMargin: Integer;
begin
  Result := PPIScale(cubxDropdownArrowMarginDefault);
end;

function TCubxItemViewer.GetDropdownArrowWidth: Integer;
begin
  Result := PPIScale(cubxDropdownArrowWidthDefault);
end;

function TCubxItemViewer.GetDropdownComboArrowWidth: Integer;
begin
  Result := PPIScale(cubxDropdownComboArrowWidthDefault);
end;

function TCubxItemViewer.GetDropdownComboMargin: Integer;
begin
  Result := PPIScale(cubxDropdownComboMarginDefault);
end;

function TCubxItemViewer.GetIndex: Integer;
begin
  Result := View.IndexOf(Self);
end;

function TCubxItemViewer.GetMenuImageTextSpace: Integer;
begin
  Result := PPIScale(cubxMenuImageTextSpaceDefault);
end;

function TCubxItemViewer.GetMenuLeftTextMargin: Integer;
begin
  Result := PPIScale(cubxMenuLeftTextMarginDefault);
end;

function TCubxItemViewer.GetMenuRightTextMargin: Integer;
begin
  Result := PPIScale(cubxMenuRightTextMarginDefault);
end;

function TCubxItemViewer.GetMenuVerticalMargin: Integer;
begin
  Result := PPIScale(cubxMenuVerticalMarginDefault);
end;

function TCubxItemViewer.IsToolbarSize: Boolean;
begin
  Result := View.FIsToolbar or (tboToolbarSize in Item.FEffectiveOptions);
end;

function TCubxItemViewer.IsToolbarStyle: Boolean;
begin
  Result := View.FIsToolbar or (tboToolbarStyle in Item.FEffectiveOptions);
end;

function TCubxItemViewer.IsPtInButtonPart(X, Y: Integer): Boolean;
var
  W: Integer;
begin
  Result := not (tbisSubmenu in Item.ItemStyle);
  if tbisCombo in Item.ItemStyle then
  begin
    if IsToolbarStyle then
      W := cubxDropdownComboArrowWidth
    else
      W := GetSystemMetrics(SM_CXMENUCHECK);
    Result := X < (BoundsRect.Right - BoundsRect.Left) - W;
  end;
end;

procedure TCubxItemViewer.MouseDown(Shift: TShiftState; X, Y: Integer;
  var MouseDownOnMenu: Boolean);

  procedure HandleDefaultDoubleClick(const AView: TCubxView);
  { Looks for a tboDefault item in AView and executes it. }
  var
    I: Integer;
    Viewer: TCubxItemViewer;
    Item: TCubxItem;
  begin
    for I := 0 to AView.FViewers.Count - 1 do
    begin
      Viewer := AView.Viewers[I];
      Item := Viewer.Item;
      if (Viewer.Show or Viewer.Clipped) and
        (tboDefault in Item.EffectiveOptions) and
        (tbisSelectable in Item.ItemStyle) and Item.Enabled and Item.Visible then
      begin
        Viewer.Execute(True);
        Break;
      end;
    end;
  end;

var
  WasAlreadyOpen: Boolean;
begin
  if not Item.Enabled then
  begin
    if (View.FParentView = nil) and not View.FIsPopup then
      View.EndModal;
    Exit;
  end;
  if IsPtInButtonPart(X, Y) then
  begin
    if IsToolbarStyle then
    begin
      View.CancelChildPopups;
      View.SetCapture;
      View.Invalidate(Self);
    end;
  end
  else
  begin
    WasAlreadyOpen := (View.FOpenViewer = Self);
    if View.OpenChildPopup(False) then
    begin
      if WasAlreadyOpen and ((View.FParentView = nil) and not View.FIsPopup) then
        MouseDownOnMenu := True;
      if (ssDouble in Shift) and not (tbisCombo in Item.ItemStyle) then
        HandleDefaultDoubleClick(View.FOpenViewerView);
    end;
  end;
end;

procedure TCubxItemViewer.MouseMove(X, Y: Integer);
begin
end;

procedure TCubxItemViewer.MouseUp(X, Y: Integer; MouseWasDownOnMenu: Boolean);
var
  HadCapture, IsToolbarItem: Boolean;
begin
  HadCapture := View.FCapture;
  View.CancelCapture;
  IsToolbarItem := (View.FParentView = nil) and not View.FIsPopup;
  if (not View.FMouseOverSelected) or (not Item.Enabled) or
    (tbisClicksTransparent in Item.ItemStyle) then
  begin
    if IsToolbarItem then
      View.EndModal;
    Exit;
  end;
  if (tbisSubmenu in Item.ItemStyle) and not IsPtInButtonPart(X, Y) then
  begin
    if IsToolbarItem and MouseWasDownOnMenu then
      View.EndModal;
  end
  else
  begin
    { It's a 'normal' item. }
    if (not IsToolbarStyle) or HadCapture then
      Execute(True);
  end;
end;

procedure TCubxItemViewer.MouseWheel(WheelDelta: Integer; X, Y: Integer);
begin
end;

procedure TCubxItemViewer.LosingCapture;
begin
  View.Invalidate(Self);
end;

procedure TCubxItemViewer.Entering;
begin
  if Assigned(Item.FOnSelect) then
    Item.FOnSelect(Item, Self, True);
end;

procedure TCubxItemViewer.Leaving;
begin
  if Assigned(Item.FOnSelect) then
    Item.FOnSelect(Item, Self, False);
end;

procedure TCubxItemViewer.KeyDown(var Key: Word; Shift: TShiftState);
begin
end;

function TCubxItemViewer.ScreenToClient(const P: TPoint): TPoint;
begin
  Result := View.FWindow.ScreenToClient(P);
  Dec(Result.X, BoundsRect.Left);
  Dec(Result.Y, BoundsRect.Top);
end;

function TCubxItemViewer.UsesSameWidth: Boolean;
{ When True, the viewer's width is expanded to match the widest viewer
  in the same view that also returns True. }
begin
  Result := (tboImageAboveCaption in Item.FEffectiveOptions) and
    (tboSameWidth in Item.FEffectiveOptions) and IsToolbarSize;
end;

function TCubxItemViewer.DoExecute: Boolean;
{ Low-level 'execute' handler. Returns True if the caller should give
  priority to the viewer. }
begin
  View.EndModalWithClick(Self);
  Result := True;
end;

procedure TCubxItemViewer.Execute(AGivePriority: Boolean);
begin
  if DoExecute and AGivePriority then
    View.GivePriority(Self);
end;

{ TCubxView }

constructor TCubxView.Create(AOwner: TComponent; AParentView: TCubxView;
  AParentItem: TCubxItem; AWindow: TWinControl;
  AIsToolbar, ACustomizing, AUsePriorityList: Boolean);
begin
  inherited Create(AOwner);
  FViewers := TList.Create;
  FBackgroundColor := clDefault;
  FCustomizing := ACustomizing;
  FIsPopup := not AIsToolbar;
  FIsToolbar := AIsToolbar;
  FNewViewersGetHighestPriority := True;
  FParentView := AParentView;
  FParentItem := AParentItem;
  if Assigned(FParentItem) then begin
    FParentItem.RegisterNotification(@LinkNotification);
    FParentItem.FreeNotification(Self);
  end;
  FUsePriorityList := AUsePriorityList;
  FWindow := AWindow;
  UpdateCurParentItem;
end;

destructor TCubxView.Destroy;
begin
  CloseChildPopups;
  { If parent view is a toolbar, invalidate the open item so that it's
    redrawn back in the "up" position }
  if Assigned(ParentView) and ParentView.FIsToolbar then begin
    Include(ParentView.FState, vsNoAnimation);
    if Assigned(ParentView.FOpenViewer) then
      ParentView.Invalidate(ParentView.FOpenViewer);
  end;
  if Assigned(FCurParentItem) then
    FCurParentItem.UnregisterNotification(@ItemNotification);
  if Assigned(FParentItem) then
    FParentItem.UnregisterNotification(@LinkNotification);
  inherited;
  FPriorityList.Free;
  FreeViewers;
  FreeAndNil(FViewers);
  { Now that we're destroyed, "focus" the parent view }
  if Assigned(FParentView) then
    FParentView.NotifyFocusEvent;
end;

procedure TCubxView.UpdateCurParentItem;
var
  Value: TCubxItem;
begin
  Value := ItemContainingItems(FParentItem);
  if FCurParentItem <> Value then begin
    CloseChildPopups;
    if Assigned(FCurParentItem) then
      FCurParentItem.UnregisterNotification(@ItemNotification);
    FCurParentItem := Value;
    if Assigned(Value) then
      Value.RegisterNotification(@ItemNotification);
    RecreateAllViewers;
    if Assigned(Value) and not(csLoading in Value.ComponentState) then
      InitiateActions;
  end;
end;

procedure TCubxView.InitiateActions;
var
  I: Integer;
begin
  { Use a 'while' instead of a 'for' since an InitiateAction implementation
    may add/delete items }
  I := 0;
  while I < FViewers.Count do begin
    Viewers[I].Item.InitiateAction;
    Inc(I);
  end;
end;

procedure TCubxView.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if Operation = opRemove then begin
    if AComponent = FParentItem then begin
      FParentItem := nil;
      UpdateCurParentItem;
      if Assigned(FParentView) then
        FParentView.CloseChildPopups;
    end
    else if AComponent = FOpenViewerWindow then begin
      FOpenViewerWindow := nil;
      FOpenViewerView := nil;
      FOpenViewer := nil;
    end
    else if AComponent = FChevronParentView then
      FChevronParentView := nil;
  end
end;

function TCubxView.ContainsView(AView: TCubxView): Boolean;
begin
  while Assigned(AView) and (AView <> Self) do
    AView := AView.FParentView;
  Result := Assigned(AView);
end;

function TCubxView.GetRootView: TCubxView;
begin
  Result := Self;
  while Assigned(Result.FParentView) do
    Result := Result.FParentView;
end;

function TCubxView.GetParentToolbarView: TCubxView;
begin
  Result := Self;
  while Assigned(Result) and not Result.FIsToolbar do
    Result := Result.FParentView;
end;

function TCubxView.GetViewer(Index: Integer): TCubxItemViewer;
begin
  if (Index < 0) or (Index >= FViewers.Count) then begin
    TCubxItem.IndexError;
    Result := nil;
    Exit;
  end;
  Result := TCubxItemViewer(FViewers[Index]);
end;

function TCubxView.GetViewerCount: Integer;
begin
  Result := FViewers.Count;
end;

procedure TCubxView.FreeViewers;
var
  I: Integer;
  Viewer: TCubxItemViewer;
begin
  if Assigned(FViewers) then begin
    for I := FViewers.Count-1 downto 0 do begin
      Viewer := Viewers[I];
      FViewers.Delete(I);
      Viewer.Free;
    end;
  end;
end;

procedure TCubxView.InvalidatePositions;
begin
  if FValidated then begin
    FValidated := False;
    if Assigned(FWindow) and FWindow.HandleAllocated then
      InvalidateRect(FWindow.Handle, nil, True);
  end;
end;

procedure TCubxView.ValidatePositions;
begin
  if not FValidated then
    UpdatePositions;
end;

procedure TCubxView.TryValidatePositions;
begin
  if (FUpdating = 0) and
     (not Assigned(FParentItem) or not(csLoading in FParentItem.ComponentState)) and
     (not Assigned(FParentItem.Owner) or not(csLoading in FParentItem.Owner.ComponentState)) then
    ValidatePositions;
end;

function TCubxView.Find(Item: TCubxItem): TCubxItemViewer;
var
  I: Integer;
begin
  for I := 0 to FViewers.Count-1 do
    if Viewers[I].Item = Item then begin
      Result := Viewers[I];
      Exit;
    end;
  raise ECubxItemError.Create(SCubxViewerNotFound);
end;

function TCubxView.IndexOf(AViewer: TCubxItemViewer): Integer;
var
  I: Integer;
begin
  if Assigned(AViewer) then
    for I := 0 to FViewers.Count-1 do
      if FViewers[I] = Pointer(AViewer) then begin
        Result := I;
        Exit;
      end;
  Result := -1;
end;

procedure TCubxView.DeletingViewer(Viewer: TCubxItemViewer);
begin
  if FSelected = Viewer then
    FSelected := nil;
  if FOpenViewer = Viewer then
    CloseChildPopups;
end;

procedure TCubxView.RecreateItemViewer(const I: Integer);
var
  OldViewer, NewViewer: TCubxItemViewer;
  J: Integer;
begin
  OldViewer := Viewers[I];
  DeletingViewer(OldViewer);
  NewViewer := OldViewer.Item.GetItemViewerClass(Self).Create(Self,
    OldViewer.Item, OldViewer.FGroupLevel);
  FViewers[I] := NewViewer;
  if Assigned(FPriorityList) then begin
    J := FPriorityList.IndexOf(OldViewer);
    if J <> -1 then
      FPriorityList[J] := NewViewer;
  end;
  OldViewer.Free;
end;

function TCubxView.InsertItemViewers(const NewIndex: Integer;
  const AItem: TCubxItem; const AGroupLevel: Integer;
  const AddToPriorityList, TopOfPriorityList: Boolean): Integer;
var
  NewViewer: TCubxItemViewer;
  LinkItem: TCubxItem;
  I: Integer;
begin
  if AGroupLevel > MaxGroupLevel then begin
    Result := 0;
    Exit;
  end;

  FViewers.Expand;
  NewViewer := AItem.GetItemViewerClass(Self).Create(Self, AItem,
    AGroupLevel);
  FViewers.Insert(NewIndex, NewViewer);
  if AddToPriorityList and FUsePriorityList then begin
    if not TopOfPriorityList then
      CubxAddToList(FPriorityList, NewViewer)
    else begin
      { When new items are inserted programmatically at run-time, place
        them at the top of FPriorityList. NOTE: the legacy design does this
        through AddToFrontOfList, which lazily creates the list; FPriorityList
        starts nil (TCubxView.Create doesn't create it, like the legacy design),
        so the lazy-create is kept inline here or the first insert AVs. }
      if not Assigned(FPriorityList) then
        FPriorityList := TList.Create;
      FPriorityList.Insert(0, NewViewer);
    end;
  end;
  Result := 1;

  { If a new group item is being inserted, insert all its child items too }
  if not FCustomizing and (tbisEmbeddedGroup in AItem.ItemStyle) then begin
    LinkItem := ItemContainingItems(AItem);
    for I := 0 to LinkItem.Count-1 do begin
      Inc(Result, InsertItemViewers(NewIndex + Result, LinkItem.Items[I],
        AGroupLevel + 1, AddToPriorityList, TopOfPriorityList));
    end;
  end;
end;

procedure TCubxView.ItemNotification(Ancestor: TCubxItem; Relayed: Boolean;
  Action: TCubxItemChangedAction; Index: Integer; Item: TCubxItem);

  procedure ItemInserted;
  var
    NewLevel, Start, InsertPoint, Last: Integer;
    GroupItem, NextItem: TCubxItem;
    Found, SearchAgain: Boolean;
  begin
    InvalidatePositions;
    NewLevel := 0;
    Start := 0;
    if Ancestor = FCurParentItem then
      InsertPoint := FViewers.Count
    else begin
      { Ancestor <> FCurParentItem, so apparently an item has been inserted
        inside a group item }
      repeat
        Found := False;
        while Start < FViewers.Count do begin
          GroupItem := Viewers[Start].Item;
          if (tbisEmbeddedGroup in GroupItem.ItemStyle) and
             (GroupItem = Ancestor) then begin
            NewLevel := Viewers[Start].FGroupLevel + 1;
            Inc(Start);
            Found := True;
            Break;
          end;
          Inc(Start);
        end;
        if not Found then begin
          { Couldn't find Ancestor; it shouldn't get here }
          Exit;
        end;
        InsertPoint := Start;
        SearchAgain := False;
        while (InsertPoint < FViewers.Count) and
           (Viewers[InsertPoint].FGroupLevel >= NewLevel) do begin
          if (Viewers[InsertPoint].Item = Item) and
             (Viewers[InsertPoint].FGroupLevel = NewLevel) then begin
            { If the item we were going to insert already exists, then there
              must be multiple instances of the same group item. This can
              happen when are two group items on the same toolbar each
              linking to the same submenu item, with the submenu item
              containing a group item of its own, and an item is inserted
              inside that. }
            SearchAgain := True;
            Break;
          end;
          Inc(InsertPoint);
        end;
      until not SearchAgain;
    end;
    if InsertPoint = FViewers.Count then begin
      { Don't add items after the chevron or MDI buttons item }
      Dec(InsertPoint, FInternalViewersAtEnd);
      if InsertPoint < 0 then
        InsertPoint := 0;  { just in case? }
    end;
    { If the new item wasn't placed at the end, adjust InsertPoint accordingly }
    if Index < Item.Parent.Count-1 then begin
      Last := InsertPoint;
      InsertPoint := Start;
      NextItem := Item.Parent.Items[Index+1];
      while (InsertPoint < Last) and
         ((Viewers[InsertPoint].Item <> NextItem) or
          (Viewers[InsertPoint].FGroupLevel <> NewLevel)) do
        Inc(InsertPoint);
    end;
    InsertItemViewers(InsertPoint, Item, NewLevel, True,
      not(csLoading in Item.ComponentState) and FNewViewersGetHighestPriority);
  end;

  procedure ItemDeleting;

    procedure DeleteItem(DeleteIndex: Integer);
    var
      Viewer: TCubxItemViewer;
    begin
      Viewer := Viewers[DeleteIndex];
      DeletingViewer(Viewer);
      CubxRemoveFromList(FPriorityList, Viewer);
      FreeAndNil(Viewer);
      FViewers.Delete(DeleteIndex);
    end;

  var
    I: Integer;
    DeleteLevel: Integer;
  begin
    InvalidatePositions;
    I := 0;
    DeleteLevel := 0;
    while I < FViewers.Count do begin
      if DeleteLevel > 0 then begin
        if Viewers[I].FGroupLevel >= DeleteLevel then begin
          DeleteItem(I);
          Continue;
        end
        else
          DeleteLevel := 0;
      end;
      if Viewers[I].Item = Item then begin
        { Delete the item, and any group item children afterward }
        DeleteLevel := Viewers[I].FGroupLevel + 1;
        DeleteItem(I);
        Continue;
      end;
      Inc(I);
    end;
  end;

var
  I: Integer;
begin
  case Action of
    tbicInserted: ItemInserted;
    tbicDeleting: ItemDeleting;
    tbicSubitemsChanged: begin
        { If Relayed=True, LinkSubitems must have changed on a child group
          item. Currently there isn't any optimized way of handling this
          situation; just recreate all viewers. }
        if Relayed then
          RecreateAllViewers;
      end;
    tbicSubitemsBeginUpdate: BeginUpdate;
    tbicSubitemsEndUpdate: EndUpdate;
    tbicInvalidate: begin
        for I := 0 to FViewers.Count-1 do
          if Viewers[I].Item = Item then
            Invalidate(Viewers[I]);
      end;
    tbicInvalidateAndResize: InvalidatePositions;
    tbicRecreateItemViewers: begin
        InvalidatePositions;
        for I := 0 to FViewers.Count-1 do
          if Viewers[I].Item = Item then
            RecreateItemViewer(I);
      end;
    tbicSubMenuImagesChanged: ImagesChanged;
  else
    { Prevent TryValidatePositions from being called below on Actions other than
      those listed above. Currently there are no other Actions, but for forward
      compatibility, we should ignore unknown Actions completely. }
    Exit;
  end;
  TryValidatePositions;
end;

procedure TCubxView.LinkNotification(Ancestor: TCubxItem; Relayed: Boolean;
  Action: TCubxItemChangedAction; Index: Integer; Item: TCubxItem);
{ This notification procedure watches for tbicSubitemsChanged notifications
  from FParentItem }
begin
  case Action of
    tbicSubitemsChanged: begin
        { LinkSubitems may have changed on FParentItem, e.g. on the root item
          of a toolbar, so see if FCurParentItem needs updating }
        UpdateCurParentItem;
      end;
    tbicSubMenuImagesChanged: begin
        { In case the images were inherited from the actual parent instead of
          the linked parent... }
        if FParentItem <> FCurParentItem then
          ImagesChanged;
      end;
  end;
end;

procedure TCubxView.ImagesChanged;
begin
  InvalidatePositions;
  TryValidatePositions;
  if Assigned(FOpenViewerView) then
    FOpenViewerView.ImagesChanged;
end;

procedure TCubxView.GivePriority(AViewer: TCubxItemViewer);
{ Move item to top of priority list. Rearranges items if necessary. }
var
  I: Integer;
begin
  if Assigned(FChevronParentView) then begin
    I := AViewer.Index + FChevronParentView.FInternalViewersAtFront;
    if I < FChevronParentView.FViewers.Count then  { range check just in case }
      FChevronParentView.GivePriority(FChevronParentView.Viewers[I]);
    Exit;
  end;
  if Assigned(FPriorityList) then begin
    I := FPriorityList.IndexOf(AViewer);
    if I <> -1 then begin
      FPriorityList.Move(I, 0);
      if not FValidated or AViewer.OffEdge then
        UpdatePositions;
    end;
  end;
  { Call GivePriority on parent view, so that if an item on a submenu is
    clicked, the parent item of the submenu gets priority. }
  if Assigned(FParentView) and Assigned(FParentView.FOpenViewer) then
    FParentView.GivePriority(FParentView.FOpenViewer);
end;

function TCubxView.HighestPriorityViewer: TCubxItemViewer;
{ Returns index of first visible, non-separator item at top of priority list,
  or -1 if there are no items found }
var
  I: Integer;
  J: TCubxItemViewer;
begin
  ValidatePositions;
  Result := nil;
  if Assigned(FPriorityList) then begin
    for I := 0 to FPriorityList.Count-1 do begin
      J := TCubxItemViewer(FPriorityList[I]);
      if J.Show and not(tbisSeparator in J.Item.ItemStyle) then begin
        Result := J;
        Break;
      end;
    end;
  end
  else begin
    for I := 0 to FViewers.Count-1 do begin
      J := Viewers[I];
      if J.Show and not(tbisSeparator in J.Item.ItemStyle) then begin
        Result := J;
        Break;
      end;
    end;
  end;
end;

procedure TCubxView.StartTimer(const ATimer: TCubxViewTimerID;
  const Interval: Integer);
{ Starts a timer. Stops any previously set timer of the same ID first.
  Note: WM_TIMER messages generated by timers set by the method are handled
  in the modal loop. }
begin
  StopTimer(ATimer);
  if (FWindow is TCubxPopupWindow) and FWindow.HandleAllocated then begin
    SetTimer(FWindow.Handle, ViewTimerBaseID + Ord(ATimer), Interval, nil);
    Include(FActiveTimers, ATimer);
  end;
end;

procedure TCubxView.StopAllTimers;
var
  I: TCubxViewTimerID;
begin
  for I := Low(I) to High(I) do
    StopTimer(I);
end;

procedure TCubxView.StopTimer(const ATimer: TCubxViewTimerID);
begin
  if ATimer in FActiveTimers then begin
    if (FWindow is TCubxPopupWindow) and FWindow.HandleAllocated then
      KillTimer(FWindow.Handle, ViewTimerBaseID + Ord(ATimer));
    Exclude(FActiveTimers, ATimer);
  end;
end;

function TCubxView.OpenChildPopup(const SelectFirstItem: Boolean): Boolean;
var
  Item: TCubxItem;
begin
  StopTimer(tiClose);
  StopTimer(tiOpen);
  if FSelected <> FOpenViewer then begin
    CloseChildPopups;
    if Assigned(FSelected) then begin
      Item := FSelected.Item;
      if Item.Enabled and (tbisSubmenu in Item.ItemStyle) then
        Item.CreatePopup(Self, FSelected, not FIsToolbar, SelectFirstItem,
          False, Point(0, 0), tbpaLeft);
    end;
  end;
  Result := Assigned(FOpenViewer);
end;

function TCubxView.PPIScale(Value: Integer): Integer;
begin
  if FWindow.HandleAllocated then
    Result := CubxScaleDPIForWindow(Value, FWindow.Handle)
  else
    Result := Value;
end;

procedure TCubxView.CloseChildPopups;
begin
  if Assigned(FOpenViewerView) then
    FOpenViewerView.CloseChildPopups;
  StopTimer(tiClose);
  FOpenViewerWindow.Free;
  FOpenViewerWindow := nil;
  FOpenViewerView := nil;
  FOpenViewer := nil;
end;

procedure TCubxView.CancelChildPopups;
begin
  if FIsToolbar then
    Exclude(FState, vsDropDownMenus);
  CloseChildPopups;
end;

function TCubxView.ViewerFromPoint(const P: TPoint): TCubxItemViewer;
var
  I: Integer;
begin
  ValidatePositions;
  for I := 0 to FViewers.Count-1 do begin
    if Viewers[I].Show and
       PtInRect(Viewers[I].BoundsRect, P) then begin
      Result := Viewers[I];
      Exit;
    end;
  end;
  Result := nil;
end;

procedure TCubxView.NotifyFocusEvent;
{ Accessibility support is not part of this build (the architecture notes, decision the accessibility decision);
  the legacy design implementation used this method to report "focus" changes
  to MSAA. Kept as a no-op so call sites remain intact. }
begin
end;

procedure TCubxView.SetSelected(Value: TCubxItemViewer);
begin
  Select(Value, False);
end;

procedure TCubxView.Select(Value: TCubxItemViewer; ViaMouse: Boolean);
{ Sets the current selection.
  When the selection is changing it will also, if necessary, open/close child
  popups. How exactly this works depends on the setting of ViaMouse. If
  ViaMouse is True it will delay the opening/closing of popups using timers. }
var
  OldSelected: TCubxItemViewer;
  NewMouseOverSelected: Boolean;
  P: TPoint;
begin
  OldSelected := FSelected;
  if Value <> OldSelected then begin
    { If there's a new selection and the parent item on the parent view
      isn't currently selected, select it. Also stop any timer running on
      the parent view. }
    if Assigned(Value) and Assigned(FParentView) and
       Assigned(FParentView.FOpenViewer) and
       (FParentView.FSelected <> FParentView.FOpenViewer) then begin
      FParentView.Selected := FParentView.FOpenViewer;
      FParentView.StopTimer(tiClose);
      FParentView.StopTimer(tiOpen);
    end;

    { Handle automatic closing of child popups }
    if vsModal in FState then begin
      { If the view is a toolbar, or if the new selection didn't come from
        the mouse, close child popups immediately }
      if FIsToolbar or not ViaMouse then begin
        { Always stop any close timer because CloseChildPopups may not be
          called below }
        StopTimer(tiClose);
        if Value <> FOpenViewer then
          { ^ But don't close if selection is returning to the open item.
            Needed for the "FParentView.Selected := FParentView.FOpenViewer"
            line above to work. }
          CloseChildPopups;
      end
      else begin
        { Otherwise, delay-close any child popup }
        if Assigned(FOpenViewerView) and not(tiClose in FActiveTimers) then
          StartTimer(tiClose, GetMenuShowDelay);
      end;
    end;

    CancelCapture;
    if Assigned(OldSelected) then
      OldSelected.Leaving;
    FSelected := Value;
    FSelectedViaMouse := ViaMouse;
  end;

  NewMouseOverSelected := False;
  if Assigned(Value) and Assigned(FWindow) then begin
    P := CubxGetMessagePosAsPoint;
    if FindDragTarget(P, True) = FWindow then begin
      P := FWindow.ScreenToClient(P);
      NewMouseOverSelected := (ViewerFromPoint(P) = Value);
      if NewMouseOverSelected and FCapture and
         not Value.IsPtInButtonPart(P.X - Value.BoundsRect.Left,
         P.Y - Value.BoundsRect.Top) then
        NewMouseOverSelected := False;
    end;
  end;

  if Value <> OldSelected then begin
    FMouseOverSelected := NewMouseOverSelected;
    if Assigned(OldSelected) and
       (tbisRedrawOnSelChange in OldSelected.Item.ItemStyle) then
      Invalidate(OldSelected);
    if Assigned(Value) then begin
      if tbisRedrawOnSelChange in Value.Item.ItemStyle then
        Invalidate(Value);
      Value.Entering;
    end;
    NotifyFocusEvent;

    { Handle automatic opening of a child popup }
    if vsModal in FState then begin
      { If the view is a toolbar, immediately open any child popup }
      if FIsToolbar then begin
        if Assigned(Value) then begin
          if ViaMouse and Assigned(FParentView) then begin
            { On chevron popups, always drop down menus when mouse passes
              over them, like Office 2000 }
            Include(FState, vsDropDownMenus);
          end;
          if (vsDropDownMenus in FState) and
             (ViaMouse or not(tbisNoAutoOpen in Value.Item.ItemStyle)) then
            OpenChildPopup(not ViaMouse);
        end;
      end
      else begin
        { Otherwise, delay-open any child popup if the selection came from
          the mouse }
        StopTimer(tiOpen);
        if ViaMouse and Assigned(Value) and
           (tbisSubmenu in Value.Item.ItemStyle) then
          StartTimer(tiOpen, GetMenuShowDelay);
      end;
    end;
  end
  else if FMouseOverSelected <> NewMouseOverSelected then begin
    FMouseOverSelected := NewMouseOverSelected;
    if Assigned(Value) and FCapture and
       (tbisRedrawOnMouseOverChange in Value.Item.ItemStyle) then
      Invalidate(Value);
  end;
end;

procedure TCubxView.UpdateSelection(const P: TPoint;
  const AllowNewSelection: Boolean);
{ Called in response to a mouse movement, this method updates the current
  selection, updates the vsMouseInWindow view state, and enables/disables
  scroll timers. }

  function IsPtInScrollArrow(ADownArrow: Boolean): Boolean;
  var
    P2: TPoint;
    R: TRect;
  begin
    Result := False;
    if (vsModal in FState) and (vsMouseInWindow in FState) and not FCapture and
       (P.X <> Low(Integer)) then begin
      P2 := FWindow.ScreenToClient(P);
      R := FWindow.ClientRect;
      if PtInRect(R, P2) then begin
        if ADownArrow then
          Result := FShowDownArrow and (P2.Y >= R.Bottom - cubxMenuScrollArrowHeight)
        else
          Result := FShowUpArrow and (P2.Y < cubxMenuScrollArrowHeight);
      end;
    end;
  end;

var
  NewSelected, ViewerAtPoint: TCubxItemViewer;
  P2: TPoint;
  MouseWasInWindow: Boolean;
begin
  ValidatePositions;

  if FCapture then begin
    { If we have the capture, don't allow the selection to change. And always
      set vsMouseInWindow so that if the mouse is released outside the window,
      the "remove the selection" code below will be reached the next time
      UpdateSelection is called. }
    NewSelected := FSelected;
    Include(FState, vsMouseInWindow);
  end
  else begin
    { If modal, default to keeping the existing selection }
    if vsModal in FState then
      NewSelected := FSelected
    else
      NewSelected := nil;

    { Is the mouse inside the window? }
    MouseWasInWindow := vsMouseInWindow in FState;
    if (P.X <> Low(Integer)) and Assigned(FWindow) and
       (FindDragTarget(P, True) = FWindow) then begin
      { If we're a popup window and the mouse is inside, default to no selection }
      if FIsPopup then
        NewSelected := nil;
      Include(FState, vsMouseInWindow);
      if AllowNewSelection or Assigned(FSelected) then begin
        P2 := FWindow.ScreenToClient(P);
        ViewerAtPoint := ViewerFromPoint(P2);
        if Assigned(ViewerAtPoint) then
          NewSelected := ViewerAtPoint;
      end;
    end
    else begin
      Exclude(FState, vsMouseInWindow);
      { If we're a popup window and the mouse just moved outside the window
        while no submenu was open or a non-submenu-displaying item was
        selected, remove the selection }
      if FIsPopup and Assigned(NewSelected) and MouseWasInWindow and
         (not Assigned(FOpenViewerView) or
          not(tbisSubmenu in NewSelected.Item.ItemStyle)) then
        NewSelected := nil;
    end;
  end;

  { Now we set the new Selected value }
  Select(NewSelected, True);

  { Update scroll arrow timers }
  if IsPtInScrollArrow(False) then begin
    StopTimer(tiScrollDown);
    if not(tiScrollUp in FActiveTimers) then
      StartTimer(tiScrollUp, 100);
  end
  else if IsPtInScrollArrow(True) then begin
    StopTimer(tiScrollUp);
    if not(tiScrollDown in FActiveTimers) then
      StartTimer(tiScrollDown, 100);
  end
  else begin
    StopTimer(tiScrollUp);
    StopTimer(tiScrollDown);
  end;
end;

procedure TCubxView.RecreateAllViewers;
var
  Item: TCubxItem;
  I: Integer;
begin
  { Since the FViewers list is being rebuilt, FOpenViewer and FSelected
    will no longer be valid, so ensure they're set to nil. }
  CloseChildPopups;
  Selected := nil;

  InvalidatePositions;

  FreeAndNil(FPriorityList);
  FreeViewers;
  FInternalViewersAtFront := 0;
  FInternalViewersAtEnd := 0;

  { MDI system menu item (MDI support is not part of this build; the
    legacy design implementation returned nil here as well when no MDI system
    was in use). }
  Item := GetMDISystemMenuItem;
  if Assigned(Item) then
    Inc(FInternalViewersAtFront, InsertItemViewers(FViewers.Count, Item, 0,
      False, False));

  { Items }
  if Assigned(FCurParentItem) then begin
    for I := 0 to FCurParentItem.Count-1 do
      InsertItemViewers(FViewers.Count, FCurParentItem.Items[I], 0,
        True, False);
  end;

  { MDI buttons item }
  Item := GetMDIButtonsItem;
  if Assigned(Item) then begin
    for I := 0 to Item.Count-1 do
      Inc(FInternalViewersAtEnd, InsertItemViewers(FViewers.Count,
        Item.Items[I], 0, False, False));
  end;

  { Chevron item }
  Item := GetChevronItem;
  if Assigned(Item) then
    Inc(FInternalViewersAtEnd, InsertItemViewers(FViewers.Count, Item, 0,
      False, False));
end;

function TCubxView.CalculatePositions(const CanMoveControls: Boolean;
  const AOrientation: TCubxViewOrientation;
  AWrapOffset, AChevronOffset, AChevronSize: Integer;
  var ABaseSize, TotalSize: TPoint;
  var AWrappedLines: Integer): Boolean;
{ Returns True if the positions have changed }
type
  TTempPosition = record
    BoundsRect: TRect;
    Show, OffEdge, LineSep, Clipped, SameWidth: Boolean;
  end;
  TTempPositionArrayItem = record
    Pos: TTempPosition;
  end;
var
  DC: HDC;
  LeftX, TopY, CurX, CurY: Integer;
  NewPositions: array of TTempPositionArrayItem;
  GroupSplit, DidWrap: Boolean;
  LineStart, HighestHeightOnLine, HighestWidthOnLine: Integer;
  SaveOrientation: TCubxViewOrientation;
  ChevronItem: TCubxItem;
  CalcCanvas: TCanvas;
  CalcDPI: Integer;
  LastWasSep, LastWasButton, IsButton, IsControl: Boolean;
  Item: TCubxItem;
  Ctl: TControl;
  ChangedBold: Boolean;
  I, HighestSameWidthViewerWidth, Total, J, TotalVisibleItems: Integer;
  Viewer: TCubxItemViewer;
  UseChevron, NonControlsOffEdge, TempViewerCreated: Boolean;
  Margins: TRect;
label FoundItemToHide;

  function GetSizeOfGroup(const StartingIndex: Integer): Integer;
  var
    I: Integer;
  begin
    Result := 0;
    for I := StartingIndex to FViewers.Count-1 do begin
      with NewPositions[I] do begin
        if not Pos.Show then
          Continue;
        if tbisSeparator in Viewers[I].Item.ItemStyle then
          Break;
        if AOrientation <> tbvoVertical then
          Inc(Result, Pos.BoundsRect.Right)
        else
          Inc(Result, Pos.BoundsRect.Bottom);
      end;
    end;
  end;

  procedure Mirror;
  { Reverses the horizontal ordering (i.e. first item becomes last) }
  var
    I, NewRight: Integer;
  begin
    for I := 0 to FViewers.Count-1 do
      with NewPositions[I] do
        if Pos.Show then begin
          NewRight := TotalSize.X - Pos.BoundsRect.Left;
          Pos.BoundsRect.Left := TotalSize.X - Pos.BoundsRect.Right;
          Pos.BoundsRect.Right := NewRight;
        end;
  end;

  procedure HandleMaxHeight;
  { Decreases, if necessary, the height of the view to FMaxHeight, and adjusts
    the visibility of the scroll arrows }
  var
    MaxOffset, I, MaxTop, MaxBottom: Integer;
  begin
    FShowUpArrow := False;
    FShowDownArrow := False;
    if (FMaxHeight > 0) and (TotalSize.Y > FMaxHeight) then begin
      MaxOffset := TotalSize.Y - FMaxHeight;
      if FScrollOffset > MaxOffset then
        FScrollOffset := MaxOffset;
      if FScrollOffset < 0 then
        FScrollOffset := 0;
      FShowUpArrow := (FScrollOffset > 0);
      FShowDownArrow := (FScrollOffset < MaxOffset);
      MaxTop := 0;
      if FShowUpArrow then
        MaxTop := cubxMenuScrollArrowHeight;
      MaxBottom := FMaxHeight;
      if FShowDownArrow then
        Dec(MaxBottom, cubxMenuScrollArrowHeight);
      for I := 0 to FViewers.Count-1 do begin
        with NewPositions[I] do begin
          if not IsRectEmpty(Pos.BoundsRect) then begin
            Types.OffsetRect(Pos.BoundsRect, 0, -FScrollOffset);
            if Pos.Show and
               ((Pos.BoundsRect.Top < MaxTop) or
                (Pos.BoundsRect.Bottom > MaxBottom)) then begin
              Pos.Show := False;
              Pos.Clipped := True;
            end;
          end;
        end;
      end;
      TotalSize.Y := FMaxHeight;
    end
    else
      FScrollOffset := 0;
  end;

  procedure FinalizeLine(const LineEnd: Integer; const LastLine: Boolean);
  var
    I, RightAlignStart, Z: Integer;
    Item: TCubxItem;
    IsButton: Boolean;
  begin
    if LineStart <> -1 then begin
      if DidWrap and (FChevronParentView = nil) then begin
        { When wrapping on a docked toolbar, extend TotalSize.X/Y to
          AWrapOffset so that the toolbar always fills the whole row }
        if (AOrientation = tbvoHorizontal) and (TotalSize.X < AWrapOffset) then
          TotalSize.X := AWrapOffset
        else if (AOrientation = tbvoVertical) and (TotalSize.Y < AWrapOffset) then
          TotalSize.Y := AWrapOffset;
      end;
      RightAlignStart := -1;
      for I := LineStart to LineEnd do begin
        with NewPositions[I] do begin
          if not Pos.Show then
            Continue;
          Item := Viewers[I].Item;
          if (RightAlignStart < 0) and (tbisRightAlign in Item.ItemStyle) then
            RightAlignStart := I;
          IsButton := FIsToolbar or (tboToolbarSize in Item.FEffectiveOptions);
          if FIsToolbar then begin
            if LastLine and not DidWrap and (AOrientation <> tbvoFloating) then begin
              { In case the toolbar is docked next to a taller/wider toolbar... }
              HighestWidthOnLine := TotalSize.X;
              HighestHeightOnLine := TotalSize.Y;
            end;
            { Make separators on toolbars as tall/wide as the tallest/widest item }
            if tbisSeparator in Item.ItemStyle then begin
              if AOrientation <> tbvoVertical then
                Pos.BoundsRect.Bottom := Pos.BoundsRect.Top + HighestHeightOnLine
              else
                Pos.BoundsRect.Right := Pos.BoundsRect.Left + HighestWidthOnLine;
            end
            else begin
              { Center the item }
              if AOrientation <> tbvoVertical then begin
                Z := (HighestHeightOnLine -
                  (Pos.BoundsRect.Bottom - Pos.BoundsRect.Top)) div 2;
                Inc(Pos.BoundsRect.Top, Z);
                Inc(Pos.BoundsRect.Bottom, Z);
              end
              else begin
                Z := (HighestWidthOnLine -
                  (Pos.BoundsRect.Right - Pos.BoundsRect.Left)) div 2;
                Inc(Pos.BoundsRect.Left, Z);
                Inc(Pos.BoundsRect.Right, Z);
              end;
            end;
          end
          else begin
            { Make items in a menu as wide as the widest item }
            if not IsButton then
              Pos.BoundsRect.Right := Pos.BoundsRect.Left + HighestWidthOnLine;
          end;
        end;
      end;
      if RightAlignStart >= 0 then begin
        Z := 0;
        for I := LineEnd downto RightAlignStart do begin
          with NewPositions[I] do begin
            if not Pos.Show then
              Continue;
            if AOrientation <> tbvoVertical then
              Z := Min(AWrapOffset, TotalSize.X) - Pos.BoundsRect.Right
            else
              Z := Min(AWrapOffset, TotalSize.Y) - Pos.BoundsRect.Bottom;
          end;
          Break;
        end;
        if Z > 0 then begin
          for I := RightAlignStart to LineEnd do begin
            with NewPositions[I] do begin
              if not Pos.Show then
                Continue;
              if AOrientation <> tbvoVertical then begin
                Inc(Pos.BoundsRect.Left, Z);
                Inc(Pos.BoundsRect.Right, Z);
              end
              else begin
                Inc(Pos.BoundsRect.Top, Z);
                Inc(Pos.BoundsRect.Bottom, Z);
              end;
            end;
          end;
        end;
      end;
    end;
    LineStart := -1;
    HighestHeightOnLine := 0;
    HighestWidthOnLine := 0;
  end;

  procedure PositionItem(const CurIndex: Integer; var Pos: TTempPosition);
  var
    O, X, Y: Integer;
    IsLineSep, Vert: Boolean;
  begin
    if LineStart = -1 then begin
      LineStart := CurIndex;
      HighestHeightOnLine := 0;
      HighestWidthOnLine := 0;
    end;
    IsLineSep := False;
    Vert := (AOrientation = tbvoVertical);
    if not Vert then
      O := CurX
    else
      O := CurY;
    if (AWrapOffset > 0) and (O > 0) then begin
      if not Vert then
        Inc(O, Pos.BoundsRect.Right)
      else
        Inc(O, Pos.BoundsRect.Bottom);
      if (tbisSeparator in Viewers[CurIndex].Item.ItemStyle) and
         ((GroupSplit and not(tbisNoLineBreak in Viewers[CurIndex].Item.ItemStyle))
          or (O + GetSizeOfGroup(CurIndex+1) > AWrapOffset)) then begin
        DidWrap := True;
        Inc(AWrappedLines);
        if not Vert then begin
          CurX := 0;
          Inc(CurY, HighestHeightOnLine);
        end
        else begin
          CurY := 0;
          Inc(CurX, HighestWidthOnLine);
        end;
        FinalizeLine(CurIndex-1, False);
        LineStart := CurIndex+1;
        if not Vert then begin
          Pos.BoundsRect.Right := 0;
          Pos.BoundsRect.Bottom := cubxLineSpacing;
        end
        else begin
          Pos.BoundsRect.Right := cubxLineSpacing;
          Pos.BoundsRect.Bottom := 0;
        end;
        Pos.LineSep := True;
        IsLineSep := True;
      end
      else if O > AWrapOffset then begin
        { proceed to next row }
        DidWrap := True;
        Inc(AWrappedLines);
        if not Vert then begin
          CurX := LeftX;
          Inc(CurY, HighestHeightOnLine);
        end
        else begin
          CurY := TopY;
          Inc(CurX, HighestWidthOnLine);
        end;
        GroupSplit := True;
        FinalizeLine(CurIndex-1, False);
        LineStart := CurIndex;
      end;
    end;
    if Pos.BoundsRect.Bottom > HighestHeightOnLine then
      HighestHeightOnLine := Pos.BoundsRect.Bottom;
    if Pos.BoundsRect.Right > HighestWidthOnLine then
      HighestWidthOnLine := Pos.BoundsRect.Right;
    X := CurX;
    Y := CurY;
    if X < 0 then X := 0;
    if Y < 0 then Y := 0;
    Types.OffsetRect(Pos.BoundsRect, X, Y);
    if IsLineSep then begin
      if not Vert then begin
        CurX := LeftX;
        Inc(CurY, cubxLineSpacing);
      end
      else begin
        CurY := TopY;
        Inc(CurX, cubxLineSpacing);
      end;
      GroupSplit := False;
    end;
  end;

begin
  SaveOrientation := FOrientation;
  AWrappedLines := 1;
  ChevronItem := GetChevronItem;
  DC := 0;
  CalcCanvas := nil;
  try
    FOrientation := AOrientation;

    CalcCanvas := TCanvas.Create;
    DC := GetDC(0);
    CalcCanvas.Handle := DC;
    CalcCanvas.Font.Assign(GetFont);
    if Assigned(FWindow) and FWindow.HandleAllocated then
      CalcDPI := CubxGetMonitorDPI(FWindow.Handle)
    else
      CalcDPI := CubxGetScreenDPI;
    CalcCanvas.Font.Height :=
      MulDiv(CalcCanvas.Font.Height, CalcDPI, CalcCanvas.Font.PixelsPerInch);

    SetLength(NewPositions, FViewers.Count);

    { Figure out which items should be shown }
    LastWasSep := True;  { set to True initially so it won't show leading seps }
    for I := 0 to FViewers.Count-1 do begin
      Item := Viewers[I].Item;
      IsControl := Item is TCubxControlItem;
      with NewPositions[I] do begin
        { Pos.Show is initially False since SetLength initializes to zero }
        if Item = ChevronItem then
          Continue;
        if Assigned(FChevronParentView) then begin
          if IsControl then
            Continue;
          FChevronParentView.ValidatePositions;
          J := I + FChevronParentView.FInternalViewersAtFront;
          if J < FChevronParentView.FViewers.Count then
            { range check just in case }
            Viewer := FChevronParentView.Viewers[J]
          else
            Viewer := nil;
          if (Viewer = nil) or (not Viewer.OffEdge and
             not(tbisSeparator in Item.ItemStyle)) then
            Continue;
        end;
        if not IsControl then begin
          if not(tbisEmbeddedGroup in Item.ItemStyle) or FCustomizing then begin
            Pos.Show := Item.Visible;
            { Don't display two consecutive separators }
            if Pos.Show then begin
              if (tbisSeparator in Item.ItemStyle) and LastWasSep then
                Pos.Show := False;
              LastWasSep := tbisSeparator in Item.ItemStyle;
            end;
          end;
        end
        else begin
          { Controls can only be rendered on a single Parent, so only
            include the control if its parent is currently equal to
            FWindow }
          Ctl := TCubxControlItem(Item).FControl;
          if Assigned(Ctl) and Assigned(FWindow) and (Ctl.Parent = FWindow) and
             (Ctl.Visible or (csDesigning in Ctl.ComponentState)) then begin
            Pos.Show := True;
            LastWasSep := False;
          end;
        end;
      end;
    end;

    { Hide any trailing separators, so that they aren't included in the
      base size }
    for I := FViewers.Count-1 downto 0 do begin
      with NewPositions[I] do
        if Pos.Show then begin
          if not(tbisSeparator in Viewers[I].Item.ItemStyle) then
            Break;
          Pos.Show := False;
        end;
    end;

    { Calculate sizes of all the items }
    HighestSameWidthViewerWidth := 0;
    for I := 0 to FViewers.Count-1 do begin
      Item := Viewers[I].Item;
      IsControl := Item is TCubxControlItem;
      with NewPositions[I] do begin
        { Pos.BoundsRect is currently empty since SetLength initializes to zero }
        if not Pos.Show then
          Continue;
        if not IsControl then begin
          ChangedBold := False;
          if tboDefault in Item.EffectiveOptions then
            if not(fsBold in CalcCanvas.Font.Style) then begin
              ChangedBold := True;
              CalcCanvas.Font.Style := CalcCanvas.Font.Style + [fsBold];
            end;
          Viewer := Viewers[I];
          TempViewerCreated := False;
          if Item.NeedToRecreateViewer(Viewer) then begin
            if CanMoveControls then begin
              RecreateItemViewer(I);
              Viewer := Viewers[I];
            end
            else begin
              Viewer := Item.GetItemViewerClass(Self).Create(Self, Item, 0);
              TempViewerCreated := True;
            end;
          end;
          try
            Viewer.CalcSize(CalcCanvas, Pos.BoundsRect.Right, Pos.BoundsRect.Bottom);
            if Viewer.UsesSameWidth then begin
              Pos.SameWidth := True;
              if (Pos.BoundsRect.Right > HighestSameWidthViewerWidth) then
                HighestSameWidthViewerWidth := Pos.BoundsRect.Right;
            end;
          finally
            if TempViewerCreated then
              Viewer.Free;
          end;
          if ChangedBold then
            CalcCanvas.Font.Style := CalcCanvas.Font.Style - [fsBold];
        end
        else begin
          Ctl := TCubxControlItem(Item).FControl;
          Pos.BoundsRect.Right := Ctl.Width;
          Pos.BoundsRect.Bottom := Ctl.Height;
        end;
      end;
    end;

    { Increase widths of SameWidth items if necessary. Also calculate
      ABaseSize.X (or Y). }
    ABaseSize.X := 0;
    ABaseSize.Y := 0;
    for I := 0 to FViewers.Count-1 do begin
      with NewPositions[I] do begin
        if Pos.SameWidth and (Pos.BoundsRect.Right < HighestSameWidthViewerWidth) then
          Pos.BoundsRect.Right := HighestSameWidthViewerWidth;
        if AOrientation <> tbvoVertical then
          Inc(ABaseSize.X, Pos.BoundsRect.Right)
        else
          Inc(ABaseSize.Y, Pos.BoundsRect.Bottom);
      end;
    end;

    { Hide partially visible items, mark them as 'OffEdge' }
    if AOrientation <> tbvoVertical then
      Total := ABaseSize.X
    else
      Total := ABaseSize.Y;
    NonControlsOffEdge := False;
    UseChevron := Assigned(ChevronItem) and (AChevronOffset > 0) and
      (Total > AChevronOffset);
    if UseChevron then begin
      Dec(AChevronOffset, AChevronSize);
      while Total > AChevronOffset do begin
        { Count number of items. Stop loop if <= 1 }
        TotalVisibleItems := 0;
        for I := FViewers.Count-1 downto 0 do begin
          if NewPositions[I].Pos.Show and
             not(tbisSeparator in Viewers[I].Item.ItemStyle) then
            Inc(TotalVisibleItems);
        end;
        if TotalVisibleItems <= 1 then
          Break;
        { Hide any trailing separators }
        for I := FViewers.Count-1 downto 0 do begin
          if NewPositions[I].Pos.Show then begin
            if not(tbisSeparator in Viewers[I].Item.ItemStyle) then
              Break;
            NewPositions[I].Pos.Show := False;
            if AOrientation <> tbvoVertical then
              Dec(Total, NewPositions[I].Pos.BoundsRect.Right)
            else
              Dec(Total, NewPositions[I].Pos.BoundsRect.Bottom);
            goto FoundItemToHide;
          end;
        end;
        { Find an item to hide }
        if Assigned(FPriorityList) then
          I := FPriorityList.Count-1
        else
          I := FViewers.Count-1;
        while I >= 0 do begin
          if Assigned(FPriorityList) then begin
            Viewer := TCubxItemViewer(FPriorityList[I]);
            J := Viewer.Index;
          end
          else begin
            Viewer := Viewers[I];
            J := I;
          end;
          if NewPositions[J].Pos.Show and
             not(tbisSeparator in Viewer.Item.ItemStyle) then begin
            NewPositions[J].Pos.Show := False;
            NewPositions[J].Pos.OffEdge := True;
            if AOrientation <> tbvoVertical then
              Dec(Total, NewPositions[J].Pos.BoundsRect.Right)
            else
              Dec(Total, NewPositions[J].Pos.BoundsRect.Bottom);
            if not NonControlsOffEdge and not(Viewer.Item is TCubxControlItem) then
              NonControlsOffEdge := True;
            goto FoundItemToHide;
          end;
          Dec(I);
        end;
        Break;  { prevent endless loop }
      FoundItemToHide:
        { Don't show two consecutive separators }
        LastWasSep := True;
        for J := 0 to FViewers.Count-1 do begin
          Item := Viewers[J].Item;
          with NewPositions[J] do begin
            if Pos.Show then begin
              if (tbisSeparator in Item.ItemStyle) and LastWasSep then begin
                Pos.Show := False;
                if AOrientation <> tbvoVertical then
                  Dec(Total, Pos.BoundsRect.Right)
                else
                  Dec(Total, Pos.BoundsRect.Bottom);
              end;
              LastWasSep := tbisSeparator in Item.ItemStyle;
            end;
          end;
        end;
      end;
    end;

    { Hide any trailing separators after items were hidden }
    for I := FViewers.Count-1 downto 0 do begin
      with NewPositions[I] do
        if Pos.Show then begin
          if not(tbisSeparator in Viewers[I].Item.ItemStyle) then
            Break;
          Pos.Show := False;
        end;
    end;

    { Set the ABaseSize.Y (or X) *after* items were hidden }
    for I := 0 to FViewers.Count-1 do begin
      with NewPositions[I] do
        if Pos.Show then begin
          if AOrientation <> tbvoVertical then begin
            if Pos.BoundsRect.Bottom > ABaseSize.Y then
              ABaseSize.Y := Pos.BoundsRect.Bottom;
          end
          else begin
            if Pos.BoundsRect.Right > ABaseSize.X then
              ABaseSize.X := Pos.BoundsRect.Right;
          end;
        end;
    end;

    { Calculate the position of the items }
    GetMargins(AOrientation, Margins);
    LeftX := Margins.Left;
    TopY := Margins.Top;
    if AWrapOffset > 0 then begin
      Dec(AWrapOffset, Margins.Right);
      if AWrapOffset < PPIScale(1) then AWrapOffset := PPIScale(1);
    end;
    CurX := LeftX;
    CurY := TopY;
    GroupSplit := False;
    DidWrap := False;
    LastWasButton := FIsToolbar;
    LineStart := -1;
    for I := 0 to FViewers.Count-1 do begin
      Item := Viewers[I].Item;
      with NewPositions[I] do begin
        if not Pos.Show then
          Continue;
        IsButton := FIsToolbar or (tboToolbarSize in Item.FEffectiveOptions);
        if LastWasButton and not IsButton then begin
          { On a menu, if last item was a button and the current item isn't,
            proceed to next row }
          CurX := LeftX;
          CurY := TotalSize.Y;
        end;
        LastWasButton := IsButton;
        PositionItem(I, NewPositions[I].Pos);
        if IsButton and (AOrientation <> tbvoVertical) then
          Inc(CurX, Pos.BoundsRect.Right - Pos.BoundsRect.Left)
        else
          Inc(CurY, Pos.BoundsRect.Bottom - Pos.BoundsRect.Top);
        if Pos.BoundsRect.Right > TotalSize.X then
          TotalSize.X := Pos.BoundsRect.Right;
        if Pos.BoundsRect.Bottom > TotalSize.Y then
          TotalSize.Y := Pos.BoundsRect.Bottom;
      end;
    end;
    if FViewers.Count <> 0 then
      FinalizeLine(FViewers.Count-1, True);
    Inc(TotalSize.X, Margins.Right);
    Inc(TotalSize.Y, Margins.Bottom);
    if AOrientation = tbvoVertical then
      Mirror;
    HandleMaxHeight;
    if CanMoveControls then begin
      for I := 0 to FViewers.Count-1 do begin
        Item := Viewers[I].Item;
        if Item is TCubxControlItem then begin
          if NewPositions[I].Pos.Show then begin
            Ctl := TCubxControlItem(Item).FControl;
            if not EqualRect(NewPositions[I].Pos.BoundsRect, Ctl.BoundsRect) then
              Ctl.BoundsRect := NewPositions[I].Pos.BoundsRect;
          end
          else if NewPositions[I].Pos.OffEdge or NewPositions[I].Pos.Clipped then begin
            { Simulate hiding of OffEdge controls by literally moving them
              off the edge. Do the same for Clipped controls. }
            Ctl := TCubxControlItem(Item).FControl;
            Ctl.SetBounds(FWindow.ClientWidth, FWindow.ClientHeight,
              Ctl.Width, Ctl.Height);
          end;
        end;
      end;
    end;
    { Set size of line separators }
    if FIsToolbar then
      for I := 0 to FViewers.Count-1 do begin
        Item := Viewers[I].Item;
        with NewPositions[I] do
          if Pos.Show and (tbisSeparator in Item.ItemStyle) and
             Pos.LineSep then begin
            if AOrientation <> tbvoVertical then
              Pos.BoundsRect.Right := TotalSize.X
            else
              Pos.BoundsRect.Bottom := TotalSize.Y;
          end;
      end;

    { Position the chevron item }
    if UseChevron then begin
      if CanMoveControls then
        ChevronItem.Enabled := NonControlsOffEdge;
      NewPositions[FViewers.Count-1].Pos.Show := True;
      I := AChevronOffset;
      if AOrientation <> tbvoVertical then begin
        if I < TotalSize.X then
          I := TotalSize.X;
        NewPositions[FViewers.Count-1].Pos.BoundsRect := Bounds(I, 0,
          AChevronSize, TotalSize.Y);
      end
      else begin
        if I < TotalSize.Y then
          I := TotalSize.Y;
        NewPositions[FViewers.Count-1].Pos.BoundsRect := Bounds(0, I,
          TotalSize.X, AChevronSize);
      end;
    end;

    { Commit changes }
    Result := False;
    if CanMoveControls then begin
      for I := 0 to FViewers.Count-1 do begin
        Viewer := Viewers[I];
        with NewPositions[I] do begin
          if not Result and
             (not EqualRect(Viewer.BoundsRect, Pos.BoundsRect) or
              (Viewer.Show <> Pos.Show) or
              ((tbisLineSep in Viewer.State) <> Pos.LineSep)) then
            Result := True;
          Viewer.FBoundsRect := Pos.BoundsRect;
          Viewer.FShow := Pos.Show;
          Viewer.FOffEdge := Pos.OffEdge;
          Viewer.FClipped := Pos.Clipped;
          if Pos.LineSep then
            Include(Viewer.State, tbisLineSep)
          else
            Exclude(Viewer.State, tbisLineSep);
        end;
      end;
    end;
  finally
    FOrientation := SaveOrientation;
    if Assigned(CalcCanvas) then
      CalcCanvas.Handle := 0;
    if DC <> 0 then ReleaseDC(0, DC);
    CalcCanvas.Free;
  end;
  if (ABaseSize.X = 0) or (ABaseSize.Y = 0) then begin
    { If there are no visible items... }
    ABaseSize.X := PPIScale(23);
    ABaseSize.Y := PPIScale(22);
    if TotalSize.X < PPIScale(23) then TotalSize.X := PPIScale(23);
    if TotalSize.Y < PPIScale(22) then TotalSize.Y := PPIScale(22);
  end;
end;

procedure TCubxView.DoUpdatePositions(var ASize: TPoint);
{ This is called by UpdatePositions }
var
  WrappedLines: Integer;
begin
  { Don't call InvalidatePositions before CalculatePositions so that
    endless recursion doesn't happen if an item's CalcSize uses a method that
    calls ValidatePositions }
  CalculatePositions(True, FOrientation, FWrapOffset, FChevronOffset,
    FChevronSize, FBaseSize, ASize, WrappedLines);
  FValidated := True;
  { Need to call ValidateRect before AutoSize, otherwise Windows will
    erase the client area during a resize }
  if FWindow.HandleAllocated then
    ValidateRect(FWindow.Handle, nil);
  AutoSize(ASize.X, ASize.Y);
  { The legacy design implementation double-buffered an immediate repaint here;
    scheduling a plain repaint is the LCL equivalent. }
  if FWindow.HandleAllocated then
    InvalidateRect(FWindow.Handle, nil, False);
end;

function TCubxView.UpdatePositions: TPoint;
{ Called whenever the size or orientation of a view changes. When items are
  added or removed from the view, InvalidatePositions must be called instead,
  otherwise the view may not be redrawn properly. }
begin
  Result.X := 0;
  Result.Y := 0;
  DoUpdatePositions(Result);
end;

procedure TCubxView.AutoSize(AWidth, AHeight: Integer);
begin
end;

function TCubxView.GetChevronItem: TCubxItem;
begin
  Result := nil;
end;

procedure TCubxView.GetMargins(AOrientation: TCubxViewOrientation;
  var Margins: TRect);
begin
  if AOrientation = tbvoFloating then begin
    Margins.Left := PPIScale(4);
    Margins.Top := PPIScale(2);
    Margins.Right := PPIScale(4);
    Margins.Bottom := PPIScale(1);
  end
  else begin
    Margins.Left := 0;
    Margins.Top := 0;
    Margins.Right := 0;
    Margins.Bottom := 0;
  end;
end;

function TCubxView.GetMDIButtonsItem: TCubxItem;
begin
  Result := nil;
end;

function TCubxView.GetMDISystemMenuItem: TCubxItem;
begin
  Result := nil;
end;

function TCubxView.GetLineSpacing: Integer;
begin
  Result := PPIScale(cubxLineSpacingDefault);
end;

function TCubxView.GetMenuScrollArrowHeight: Integer;
begin
  Result := PPIScale(cubxMenuScrollArrowHeightDefault);
end;

function TCubxView.GetFont: TFont;
begin
  if Assigned(CubxToolbarFont) then
    Result := CubxToolbarFont
  else begin
    { CubxToolbarFont is destroyed during unit finalization, but in rare cases
      this method may end up being called from ValidatePositions *after*
      unit finalization if Application.Run is never called. We can't return
      nil because that would cause an exception in the calling function, so
      just return the window font. It's not the *right* font, but it
      shouldn't matter since the app is exiting anyway. }
    Result := FWindow.Font;
  end;
end;

procedure TCubxView.DrawItem(Viewer: TCubxItemViewer; DrawTo: TCanvas;
  Offscreen: Boolean);
var
  Bmp: TBitmap;
  DrawToDC: HDC;
  DrawCanvas: TCanvas;
  R1, R2, R3: TRect;
  IsOpen, IsSelected, IsPushed: Boolean;
  ToolbarStyle: Boolean;
  UseDisabledShadow: Boolean;
  SaveIndex: Integer;
  WindowOrg: TPoint;
  BkColor: TColor;
begin
  ValidatePositions;

  if tbisInvalidated in Viewer.State then begin
    Offscreen := True;
    Exclude(Viewer.State, tbisInvalidated);
  end;

  R1 := Viewer.BoundsRect;
  if not Viewer.Show or IsRectEmpty(R1) or (Viewer.Item is TCubxControlItem) then
    Exit;
  R2 := R1;
  Types.OffsetRect(R2, -R2.Left, -R2.Top);

  IsOpen := FOpenViewer = Viewer;
  IsSelected := (FSelected = Viewer);
  IsPushed := IsSelected and (IsOpen or (FMouseOverSelected and FCapture));
  ToolbarStyle := Viewer.IsToolbarStyle;

  DrawToDC := DrawTo.Handle;
  Bmp := nil;
  { Must deselect any currently selected handles before calling SaveDC,
    because if they are left selected and DeleteObject gets called on them
    after the SaveDC call, it will fail on Win9x/Me, and thus leak GDI
    resources. }
  SaveIndex := SaveDC(DrawToDC);
  try
    IntersectClipRect(DrawToDC, R1.Left, R1.Top, R1.Right, R1.Bottom);
    Windows.GetClipBox(DrawToDC, R3);
    if IsRectEmpty(R3) then
      Exit;

    if not Offscreen then begin
      { Shift the DC origin to the item's top-left corner so that item
        painters can draw with 0-based coordinates. }
      SetWindowOrgEx(DrawToDC, -R1.Left, -R1.Top, nil);
      { Tweak the brush origin so that the checked background drawn behind
        checked items always looks the same regardless of whether the item
        is positioned on an even or odd Left or Top coordinate. }
      if Windows.GetWindowOrgEx(DrawToDC, WindowOrg) then
        SetBrushOrgEx(DrawToDC, -WindowOrg.X, -WindowOrg.Y, nil);
      DrawCanvas := DrawTo;
    end
    else begin
      Bmp := TBitmap.Create;
      Bmp.Width := R2.Right;
      Bmp.Height := R2.Bottom;
      DrawCanvas := Bmp.Canvas;
      { Fill the item area with the window's background color (the
        legacy design relied on the window's WM_ERASEBKGND for this; the LCL
        control doesn't handle that message, so fill directly). }
      DrawCanvas.Brush.Style := bsSolid;
      DrawCanvas.Brush.Color := FWindow.Color;
      DrawCanvas.FillRect(DrawCanvas.ClipRect);
    end;

    { Initialize brush }
    if not ToolbarStyle and IsSelected then
      DrawCanvas.Brush.Color := clHighlight
    else
      DrawCanvas.Brush.Style := bsClear;

    { Initialize font }
    DrawCanvas.Font.Assign(GetFont);
    if Assigned(FWindow) and FWindow.HandleAllocated then
      DrawCanvas.Font.Height := MulDiv(DrawCanvas.Font.Height,
        CubxGetMonitorDPI(FWindow.Handle), GetFont.PixelsPerInch)
    else
      DrawCanvas.Font.Height := MulDiv(DrawCanvas.Font.Height,
        CubxGetScreenDPI, GetFont.PixelsPerInch);

    if Viewer.Item.Enabled then begin
      if not ToolbarStyle and IsSelected then
        DrawCanvas.Font.Color := clHighlightText
      else begin
        if ToolbarStyle then
          DrawCanvas.Font.Color := clBtnText
        else
          DrawCanvas.Font.Color := CubxMenuTextColor;
      end;
      UseDisabledShadow := False;
    end
    else begin
      DrawCanvas.Font.Color := clGrayText;
      { Use the disabled shadow if either:
        1. The item is a toolbar-style item.
        2. The item is not selected, and the background color equals the
           button-face color.
        3. The gray-text color is the same as the background color.
           Note: Windows actually uses dithered text in this case. }
      BkColor := ColorToRGB(FWindow.Color);
      UseDisabledShadow := ToolbarStyle or
        (not IsSelected and (BkColor = ColorToRGB(clBtnFace))) or
        (ColorToRGB(clGrayText) = BkColor);
    end;

    Viewer.Paint(DrawCanvas, R2, IsSelected, IsPushed, UseDisabledShadow);

    if Offscreen then
      BitBlt(DrawToDC, R1.Left, R1.Top, Bmp.Width, Bmp.Height,
        DrawCanvas.Handle, 0, 0, SRCCOPY);
  finally
    RestoreDC(DrawToDC, SaveIndex);
    Bmp.Free;
  end;
end;

procedure TCubxView.DrawSubitems(ACanvas: TCanvas);
var
  ClipRect: TRect;

  procedure DoDraw(const AViewer: TCubxItemViewer);
  var
    Temp: TRect;
  begin
    { Speed optimization: Only call DrawItem on viewers that intersect the
      canvas's clipping rectangle. Without this check, moving the mouse across
      a toolbar with thousands of visible items uses 100% of the CPU. }
    if AViewer.Show and IntersectRect(Temp, ClipRect, AViewer.BoundsRect) then
      DrawItem(AViewer, ACanvas, False)
    else begin
      { Not going to draw the item. Go ahead and clear the tbisInvalidated
        flag if it's set so it won't needlessly double-buffer next time. }
      Exclude(AViewer.State, tbisInvalidated);
    end;
  end;

var
  I: Integer;
begin
  ValidatePositions;
  ClipRect := ACanvas.ClipRect;

  { Draw non-selected items before drawing the selected item, so that when the
    selection is changing there's no brief window in which two items appear
    to be selected }
  for I := 0 to FViewers.Count-1 do begin
    if (vsDrawInOrder in FState) or (Viewers[I] <> FSelected) then
      DoDraw(Viewers[I]);
  end;
  if not(vsDrawInOrder in FState) and Assigned(FSelected) then
    DoDraw(FSelected);

  Exclude(FState, vsDrawInOrder);
end;

procedure TCubxView.Invalidate(AViewer: TCubxItemViewer);
begin
  if not FValidated or not Assigned(FWindow) or not FWindow.HandleAllocated then
    Exit;
  if AViewer.Show and not IsRectEmpty(AViewer.BoundsRect) and
     not(AViewer.Item is TCubxControlItem) then begin
    Include(AViewer.State, tbisInvalidated);
    InvalidateRect(FWindow.Handle, @AViewer.BoundsRect, False);
  end;
end;

procedure TCubxView.SetAccelsVisibility(AShowAccels: Boolean);
var
  I: Integer;
  Viewer: TCubxItemViewer;
begin
  { Always show accels when keyboard cues are enabled }
  AShowAccels := AShowAccels or not(vsUseHiddenAccels in FStyle) or
    CubxAreKeyboardCuesEnabled;
  if AShowAccels <> (vsShowAccels in FState) then begin
    if AShowAccels then
      Include(FState, vsShowAccels)
    else
      Exclude(FState, vsShowAccels);
    if Assigned(FWindow) and FWindow.HandleAllocated and
       IsWindowVisible(FWindow.Handle) then
      { ^ the visibility check is just an optimization }
      for I := 0 to FViewers.Count-1 do begin
        Viewer := Viewers[I];
        if Viewer.CaptionShown and
           (CubxFindAccelChar(Viewer.GetCaptionText) <> #0) then
          Invalidate(Viewer);
      end;
  end;
end;

function TCubxView.FirstSelectable: TCubxItemViewer;
var
  FirstViewer: TCubxItemViewer;
begin
  Result := NextSelectable(nil, True);
  if Assigned(Result) then begin
    FirstViewer := Result;
    while tbisDontSelectFirst in Result.Item.ItemStyle do begin
      Result := NextSelectable(Result, True);
      if Result = FirstViewer then
        { don't loop endlessly if all items have the tbisDontSelectFirst style }
        Break;
    end;
  end;
end;

function TCubxView.NextSelectable(CurViewer: TCubxItemViewer;
  GoForward: Boolean): TCubxItemViewer;
var
  I, J: Integer;
begin
  ValidatePositions;
  Result := nil;
  if FViewers.Count = 0 then Exit;
  J := -1;
  I := IndexOf(CurViewer);
  while True do begin
    if GoForward then begin
      Inc(I);
      if I >= FViewers.Count then I := 0;
    end
    else begin
      Dec(I);
      if I < 0 then I := FViewers.Count-1;
    end;
    if J = -1 then
      J := I
    else
      if I = J then
        Exit;
    if (Viewers[I].Show or Viewers[I].Clipped) and Viewers[I].Item.Visible and
       (tbisSelectable in Viewers[I].Item.ItemStyle) then
      Break;
  end;
  Result := Viewers[I];
end;

function TCubxView.NextSelectableWithAccel(CurViewer: TCubxItemViewer;
  Key: Char; RequirePrimaryAccel: Boolean; var IsOnlyItemWithAccel: Boolean): TCubxItemViewer;

  function IsAccelItem(const Index: Integer;
    const Primary, EnabledItems: Boolean): Boolean;
  var
    S: String;
    LastAccel: Char;
    Viewer: TCubxItemViewer;
    Item: TCubxItem;
  begin
    Result := False;
    Viewer := Viewers[Index];
    Item := Viewer.Item;
    if (Viewer.Show or Viewer.Clipped) and (tbisSelectable in Item.ItemStyle) and
       (Item.Enabled = EnabledItems) and
       Item.Visible and Viewer.CaptionShown then begin
      S := Viewer.GetCaptionText;
      if S <> '' then begin
        LastAccel := CubxFindAccelChar(S);
        if Primary then begin
          if LastAccel <> #0 then
            Result := (CubxLowerChar(LastAccel) = CubxLowerChar(Key));
        end
        else
          if (LastAccel = #0) and (Key <> ' ') then
            Result := (CubxLowerChar(S[1]) = CubxLowerChar(Key));
      end;
    end;
  end;

  function FindAccel(I: Integer;
    const Primary, EnabledItems: Boolean): Integer;
  var
    J: Integer;
  begin
    Result := -1;
    J := -1;
    while True do begin
      Inc(I);
      if I >= FViewers.Count then I := 0;
      if J = -1 then
        J := I
      else
        if I = J then
          Break;
      if IsAccelItem(I, Primary, EnabledItems) then begin
        Result := I;
        Break;
      end;
    end;
  end;

var
  Start, I: Integer;
  Primary, EnabledItems: Boolean;
begin
  ValidatePositions;
  Result := nil;
  IsOnlyItemWithAccel := False;
  if FViewers.Count = 0 then Exit;

  Start := IndexOf(CurViewer);
  for Primary := True downto False do
    if not RequirePrimaryAccel or Primary then
      for EnabledItems := True downto False do begin
        I := FindAccel(Start, Primary, EnabledItems);
        if I <> -1 then begin
          Result := Viewers[I];
          IsOnlyItemWithAccel := not EnabledItems or
            (FindAccel(I, Primary, EnabledItems) = I);
          Exit;
        end;
      end;
end;

procedure TCubxView.EnterToolbarLoop(Options: TCubxEnterToolbarLoopOptions);
var
  ModalHandler: TCubxModalHandler;
begin
  if vsModal in FState then Exit;
  ModalHandler := TCubxModalHandler.Create(FWindow.Handle);
  try
    { remove all states except... }
    FState := FState * [vsShowAccels];
    try
      Include(FState, vsModal);
      { Must ensure that DoneAction is reset to tbdaNone *before* calling
        NotifyFocusEvent so that the IsModalEnding call it makes won't return
        True }
      FDoneActionData.DoneAction := tbdaNone;
      { Now that the vsModal state has been added, send a focus event }
      if Assigned(Selected) then
        NotifyFocusEvent;
      ModalHandler.Loop(Self, tbetMouseDown in Options,
        tbetExecuteSelected in Options, tbetFromMSAA in Options, False);
    finally
      { Remove vsModal state from the root view before any TCubxView.Destroy
        methods get called (as a result of the CloseChildPopups call below),
        so that NotifyFocusEvent becomes a no-op }
      Exclude(FState, vsModal);
      StopAllTimers;
      CloseChildPopups;
      UpdateSelection(Point(Low(Integer), Low(Integer)), True);
    end;
  finally
    ModalHandler.Free;
  end;
  SetAccelsVisibility(False);
  ProcessDoneAction(FDoneActionData, False);
end;

procedure TCubxView.SetCustomizing(Value: Boolean);
begin
  if FCustomizing <> Value then begin
    FCustomizing := Value;
    RecreateAllViewers;
  end;
end;

procedure TCubxView.BeginUpdate;
begin
  Inc(FUpdating);
end;

procedure TCubxView.EndUpdate;
begin
  Dec(FUpdating);
  if FUpdating = 0 then
    TryValidatePositions;
end;

procedure TCubxView.GetOffEdgeControlList(const List: TList);
var
  I: Integer;
  Item: TCubxItem;
begin
  for I := 0 to FViewers.Count-1 do begin
    Item := Viewers[I].Item;
    if (Item is TCubxControlItem) and Viewers[I].OffEdge and
       (TCubxControlItem(Item).FControl is TWinControl) then
      List.Add(TCubxControlItem(Item).FControl);
  end;
end;

procedure TCubxView.SetCapture;
begin
  FCapture := True;
end;

procedure TCubxView.CancelCapture;
begin
  if FCapture then begin
    FCapture := False;
    LastPos.X := Low(LastPos.X);
    if Assigned(FSelected) then
      FSelected.LosingCapture;
  end;
end;

procedure TCubxView.KeyDown(var Key: Word; Shift: TShiftState);

  procedure SelNextItem(const ParentView: TCubxView; const GoForward: Boolean);
  begin
    ParentView.Selected := ParentView.NextSelectable(ParentView.FSelected,
      GoForward);
    ParentView.ScrollSelectedIntoView;
  end;

  procedure HelpKey;
  var
    V: TCubxView;
    ContextID: Integer;
  begin
    ContextID := 0;
    V := Self;
    while Assigned(V) do begin
      if Assigned(V.FSelected) then begin
        ContextID := V.FSelected.Item.HelpContext;
        if ContextID <> 0 then Break;
      end;
      V := V.FParentView;
    end;
    if ContextID <> 0 then
      EndModalWithHelp(ContextID);
  end;

var
  ParentCubxView: TCubxView;
begin
  ParentCubxView := GetParentToolbarView;
  case Key of
    VK_TAB: begin
        { Note: the legacy design implementation uses GetKeyState(VK_SHIFT) >= 0
          here (rather than checking the Shift parameter); preserved as-is. }
        SelNextItem(Self, GetKeyState(VK_SHIFT) >= 0);
      end;
    VK_RETURN: begin
        ExecuteSelected(True);
      end;
    VK_MENU, VK_F10: begin
        EndModal;
      end;
    VK_ESCAPE: begin
        Key := 0;
        if FParentView = nil then
          EndModal
        else
          FParentView.CancelChildPopups;
      end;
    VK_LEFT, VK_RIGHT: begin
        if (Self = ParentCubxView) and (Orientation = tbvoVertical) then
          OpenChildPopup(True)
        else if Key = VK_LEFT then begin
          if Assigned(ParentCubxView) and
             (ParentCubxView.Orientation <> tbvoVertical) then begin
            if (Self = ParentCubxView) or
               (FParentView = ParentCubxView) then
              SelNextItem(ParentCubxView, False)
            else
              FParentView.CloseChildPopups;
          end
          else begin
            if Assigned(FParentView) then
              FParentView.CancelChildPopups;
          end;
        end
        else begin
          if ((Self = ParentCubxView) or not OpenChildPopup(True)) and
             (Assigned(ParentCubxView) and
              (ParentCubxView.Orientation <> tbvoVertical)) then begin
            { If we're on ParentCubxView, or if the selected item can't display
              a submenu, proceed to next item on ParentCubxView }
            SelNextItem(ParentCubxView, True);
          end;
        end;
      end;
    VK_UP, VK_DOWN: begin
        if (Self = ParentCubxView) and (Orientation <> tbvoVertical) then
          OpenChildPopup(True)
        else
          SelNextItem(Self, Key = VK_DOWN);
      end;
    VK_HOME, VK_END: begin
        Selected := NextSelectable(nil, Key = VK_HOME);
        ScrollSelectedIntoView;
      end;
    VK_F1: HelpKey;
  else
    Exit;  { don't set Key to 0 for unprocessed keys }
  end;
  Key := 0;
end;

function TCubxView.IsModalEnding: Boolean;
begin
  Result := (GetRootView.FDoneActionData.DoneAction <> tbdaNone);
end;

procedure TCubxView.EndModal;
var
  RootView: TCubxView;
begin
  RootView := GetRootView;
  RootView.FDoneActionData.DoneAction := tbdaCancel;
end;

procedure TCubxView.EndModalWithClick(AViewer: TCubxItemViewer);
var
  RootView: TCubxView;
begin
  RootView := GetRootView;
  RootView.FDoneActionData.ClickItem := AViewer.Item;
  RootView.FDoneActionData.Sound := AViewer.FView.FIsPopup;
  RootView.FDoneActionData.DoneAction := tbdaClickItem;
end;

procedure TCubxView.EndModalWithHelp(AContextID: Integer);
var
  RootView: TCubxView;
begin
  RootView := GetRootView;
  RootView.FDoneActionData.ContextID := AContextID;
  RootView.FDoneActionData.DoneAction := tbdaHelpContext;
end;

procedure TCubxView.EndModalWithSystemMenu(AWnd: HWND; AKey: Word);
var
  RootView: TCubxView;
begin
  RootView := GetRootView;
  RootView.FDoneActionData.Wnd := AWnd;
  RootView.FDoneActionData.Key := AKey;
  RootView.FDoneActionData.DoneAction := tbdaOpenSystemMenu;
end;

procedure TCubxView.ExecuteSelected(AGivePriority: Boolean);
{ Normally called after an Enter or accelerator key press on the view, this
  method 'executes' or opens the selected item. It ends the modal loop, except
  when a submenu is opened. }
var
  Item: TCubxItem;
begin
  if Assigned(FSelected) and FSelected.Item.Enabled then begin
    Item := FSelected.Item;
    if (tbisCombo in Item.ItemStyle) or not OpenChildPopup(True) then begin
      if tbisSelectable in Item.ItemStyle then
        FSelected.Execute(AGivePriority)
      else
        EndModal;
    end
  end
  else
    EndModal;
end;

procedure TCubxView.Scroll(ADown: Boolean);
var
  CurPos, NewPos, I: Integer;
begin
  ValidatePositions;
  if ADown then begin
    NewPos := High(NewPos);
    CurPos := FMaxHeight - cubxMenuScrollArrowHeight;
    for I := 0 to FViewers.Count-1 do begin
      with Viewers[I] do
        if Clipped and not(tbisSeparator in Item.ItemStyle) and
          (BoundsRect.Bottom < NewPos) and (BoundsRect.Bottom > CurPos) then
          NewPos := BoundsRect.Bottom;
    end;
    if NewPos = High(NewPos) then
      Exit;
    Dec(NewPos, FMaxHeight - cubxMenuScrollArrowHeight);
  end
  else begin
    NewPos := Low(NewPos);
    CurPos := cubxMenuScrollArrowHeight;
    for I := 0 to FViewers.Count-1 do begin
      with Viewers[I] do
        if Clipped and not(tbisSeparator in Item.ItemStyle) and
          (BoundsRect.Top > NewPos) and (BoundsRect.Top < CurPos) then
          NewPos := BoundsRect.Top;
    end;
    if NewPos = Low(NewPos) then
      Exit;
    Dec(NewPos, cubxMenuScrollArrowHeight);
  end;
  Inc(FScrollOffset, NewPos);
  UpdatePositions;
end;

procedure TCubxView.ScrollSelectedIntoView;
begin
  ValidatePositions;
  if (FSelected = nil) or not FSelected.Clipped then
    Exit;

  if FSelected.BoundsRect.Top < cubxMenuScrollArrowHeight then begin
    Dec(FScrollOffset, cubxMenuScrollArrowHeight - FSelected.BoundsRect.Top);
    UpdatePositions;
  end
  else if FSelected.BoundsRect.Bottom > FMaxHeight - cubxMenuScrollArrowHeight then begin
    Dec(FScrollOffset, (FMaxHeight - cubxMenuScrollArrowHeight) -
      FSelected.BoundsRect.Bottom);
    UpdatePositions;
  end;
end;

procedure TCubxView.SetUsePriorityList(Value: Boolean);
begin
  if FUsePriorityList <> Value then begin
    FUsePriorityList := Value;
    RecreateAllViewers;
  end;
end;

function TCubxView.GetCaptureWnd: HWND;
begin
  Result := GetRootView.FCaptureWnd;
end;

procedure TCubxView.CancelMode;
var
  View: TCubxView;
begin
  EndModal;

  { Hide all parent/child popup windows. Can't actually destroy them using
    CloseChildPopups because this method may be called while inside an
    edit-item viewer's message loop, and it could result in the active
    edit-item viewer instance being destroyed (leading to an AV). }
  View := Self;
  while Assigned(View.FOpenViewerView) do
    View := View.FOpenViewerView;
  repeat
    View.StopAllTimers;
    if View.FWindow is TCubxPopupWindow then
      View.FWindow.Visible := False;
    View := View.FParentView;
  until View = nil;

  { Note: This doesn't remove the selection from a top-level toolbar item.
    Unfortunately, we can't do 'Selected := nil' because it would destroy
    child popups and that mustn't happen for the reason stated above. }
end;

procedure TCubxView.HandleHintShowMessage(var Message: TCMHintShow);

  procedure UpdateInfo(var Info: THintInfo);
  var
    V: TCubxItemViewer;
  begin
    Info.HintStr := '';
    V := ViewerFromPoint(Info.CursorPos);
    if Assigned(V) then begin
      Info.CursorRect := V.BoundsRect;
      Info.HintStr := V.GetHintText;
      Info.HintData := V;
    end;
  end;

begin
  UpdateInfo(Message.HintInfo^);
end;

{ ------------------------------------------------------------------ }
{ TCubxPopupView                                                      }
{ ------------------------------------------------------------------ }

procedure TCubxPopupView.AutoSize(AWidth, AHeight: Integer);
begin
  with FWindow do
    SetBounds(Left, Top, AWidth + (cubxPopupMenuWindowNCSize * 2),
      AHeight + (cubxPopupMenuWindowNCSize * 2));
end;

function TCubxPopupView.GetFont: TFont;
begin
  Result := (Owner as TCubxPopupWindow).Font;
end;

procedure TCubxPopupView.SetIsToolbar(const Value: Boolean);
begin
  { NOTE: the legacy design writes the read-only IsToolbar property through a
    pointer cast (a VCL write-access trick); FPC cannot take the address
    of a property, so the port assigns the flag directly (same-unit
    private access is allowed, cf. rule 34). }
  FIsToolbar := Value;
end;

{ ------------------------------------------------------------------ }
{ TCubxPopupWindow                                                    }
{ ------------------------------------------------------------------ }

constructor TCubxPopupWindow.CreatePopupWindow(AOwner: TComponent;
  const AParentView: TCubxView; const AItem: TCubxItem;
  const ACustomizing: Boolean);
begin
  inherited Create(AOwner);
  Visible := False;
  { Initial placeholder size; AutoSize overwrites it as soon as the view has
    calculated the item positions. The window handle does not exist yet at
    this point, so scale with the screen DPI (the legacy design used the
    TControl.PPIScale helper, which at this pass resolved to the same
    thing). }
  SetBounds(0, 0, MulDiv(320, CubxGetScreenDPI, CUBX_BASE_DPI),
    MulDiv(240, CubxGetScreenDPI, CUBX_BASE_DPI));
  ControlStyle := ControlStyle - [csCaptureMouse];
  ShowHint := True;
  Color := CubxMenuBkColor;
  FView := GetViewClass.Create(Self, AParentView, AItem, Self, False,
    ACustomizing, False);
  Include(FView.FState, vsModal);

  { Inherit the font from the parent view, or use the system menu font if
    there is no parent view }
  if Assigned(AParentView) then
    Font.Assign(AParentView.GetFont)
  else
    Font.Assign(CubxToolbarFont);

  { Inherit the accelerator visibility state from the parent view. If there
    is no parent view (i.e. it's a standalone popup menu), then default to
    hiding accelerator keys, but change this in CreateWnd if the last input
    came from the keyboard. }
  if Assigned(AParentView) then begin
    if vsUseHiddenAccels in AParentView.FStyle then
      Include(FView.FStyle, vsUseHiddenAccels);
    if vsShowAccels in AParentView.FState then
      Include(FView.FState, vsShowAccels);
  end
  else
    Include(FView.FStyle, vsUseHiddenAccels);

  { LCL sets the parent handle directly: using Application.Handle (the
    hidden application window) as ParentWindow makes the popup a child of
    a hidden window and it never shows. Parent it to the desktop instead;
    WS_EX_TOOLWINDOW keeps it out of the taskbar. }
  ParentWindow := GetDesktopWindow;
end;

destructor TCubxPopupWindow.Destroy;
begin
  { Before destroying the window handle we need to close any child popups so
    that pixels behind the popups are properly restored without generating
    a WM_PAINT message. }
  if Assigned(FView) then
    FView.CloseChildPopups;
  { Ensure window handle is destroyed *before* FView is freed. }
  if HandleAllocated then
    DestroyHandle;
  FreeAndNil(FView);
  inherited;
end;

function TCubxPopupWindow.GetViewClass: TCubxViewClass;
begin
  Result := TCubxPopupView;
end;

procedure TCubxPopupWindow.CreateParams(var Params: TCreateParams);
begin
  inherited;
  with Params do begin
    Style := (Style and not (WS_CHILD or WS_GROUP or WS_TABSTOP)) or WS_POPUP;
    ExStyle := ExStyle or WS_EX_TOPMOST or WS_EX_TOOLWINDOW;
    WindowClass.Style := WindowClass.Style or CS_SAVEBITS;
    { Enable the drop shadow effect (Windows XP and later; this library
      targets Win64 only, so no version check is needed). }
    WindowClass.Style := WindowClass.Style or CS_DROPSHADOW;
  end;
end;

procedure TCubxPopupWindow.CreateWnd;
const
  WM_CHANGEUISTATE = $0127;
  WM_QUERYUISTATE  = $0129;
  UIS_INITIALIZE = 3;
  UISF_HIDEACCEL = $2;
var
  B: Boolean;
begin
  inherited;
  { On a top-level popup window, send WM_CHANGEUISTATE & WM_QUERYUISTATE
    messages to the window to see if the last input came from the keyboard
    and if the accelerator keys should be shown }
  if (FView.ParentView = nil) and not FAccelsVisibilitySet then begin
    FAccelsVisibilitySet := True;
    SendMessage(Handle, WM_CHANGEUISTATE, UIS_INITIALIZE, 0);
    B := (SendMessage(Handle, WM_QUERYUISTATE, 0, 0) and UISF_HIDEACCEL = 0);
    FView.SetAccelsVisibility(B);
  end;
end;

procedure TCubxPopupWindow.DestroyHandle;
begin
  { Cleanly destroy any timers before the window handle is destroyed }
  if Assigned(FView) then
    FView.StopAllTimers;
  CubxCallNotifyWinEvent(EVENT_SYSTEM_MENUPOPUPEND, WindowHandle,
    OBJID_CLIENT, CHILDID_SELF);
  inherited;
end;

procedure TCubxPopupWindow.CMShowingChanged(var Message: TLMessage);
begin
  { LCL shows/hides the window directly when Visible changes, so the
    legacy design implementation's SetWindowPos dance (which existed to keep
    TCustomForm from being activated and to drive the fade animation) is
    not needed here. }
  inherited;
end;

procedure TCubxPopupWindow.WMClose(var Message: TWMClose);
begin
  { do nothing -- ignore Alt+F4 keypresses }
end;

procedure TCubxPopupWindow.Paint;
begin
  FView.DrawSubitems(Canvas);
  PaintScrollArrows;
end;

procedure TCubxPopupWindow.PaintScrollArrows;

  procedure DrawArrow(const R: TRect; ADown: Boolean);
  var
    X, Y: Integer;
    P: array[0..2] of TPoint;
  begin
    X := (R.Left + R.Right) div 2;
    Y := (R.Top + R.Bottom) div 2;
    Dec(Y, CubxScaleDPIForWindow(1, Handle));
    P[0].X := X-CubxScaleDPIForWindow(3, Handle);
    P[0].Y := Y;
    P[1].X := X+CubxScaleDPIForWindow(3, Handle);
    P[1].Y := Y;
    P[2].X := X;
    P[2].Y := Y;
    if ADown then
      Inc(P[2].Y, CubxScaleDPIForWindow(3, Handle))
    else begin
      Inc(P[0].Y, CubxScaleDPIForWindow(3, Handle));
      Inc(P[1].Y, CubxScaleDPIForWindow(3, Handle));
    end;
    Canvas.Pen.Color := CubxMenuTextColor;
    Canvas.Brush.Color := CubxMenuTextColor;
    Canvas.Polygon(P);
  end;

begin
  if FView.FShowUpArrow then
    DrawArrow(Rect(0, 0, ClientWidth, FView.cubxMenuScrollArrowHeight), False);
  if FView.FShowDownArrow then
    DrawArrow(Bounds(0, ClientHeight - FView.cubxMenuScrollArrowHeight,
      ClientWidth, FView.cubxMenuScrollArrowHeight), True);
end;

procedure TCubxPopupWindow.CMHintShow(var Message: TCMHintShow);
begin
  FView.HandleHintShowMessage(Message);
end;

{ ------------------------------------------------------------------ }
{ TCubxItemContainer                                                  }
{ ------------------------------------------------------------------ }

constructor TCubxItemContainer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItem := TCubxRootItem.Create(Self);
  FItem.ParentComponent := Self;
end;

destructor TCubxItemContainer.Destroy;
begin
  FItem.Free;
  inherited;
end;

function TCubxItemContainer.GetItems: TCubxItem;
begin
  Result := FItem;
end;

procedure TCubxItemContainer.GetChildren(Proc: TGetChildProc;
  Root: TComponent);
begin
  FItem.GetChildren(Proc, Root);
end;

function TCubxItemContainer.GetImages: TCustomImageList;
begin
  Result := FItem.SubMenuImages;
end;

procedure TCubxItemContainer.SetImages(Value: TCustomImageList);
begin
  FItem.SubMenuImages := Value;
end;

{ ------------------------------------------------------------------ }
{ TCubxPopupMenu                                                      }
{ ------------------------------------------------------------------ }

constructor TCubxPopupMenu.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItem := GetRootItemClass.Create(Self);
  FItem.ParentComponent := Self;
  FItem.OnClick := @RootItemClick;
end;

destructor TCubxPopupMenu.Destroy;
begin
  FItem.Free;
  inherited;
end;

function TCubxPopupMenu.GetItems: TCubxItem;
begin
  Result := FItem;
end;

procedure TCubxPopupMenu.GetChildren(Proc: TGetChildProc; Root: TComponent);
begin
  FItem.GetChildren(Proc, Root);
end;

procedure TCubxPopupMenu.SetChildOrder(Child: TComponent; Order: Integer);
begin
  FItem.SetChildOrder(Child, Order);
end;

function TCubxPopupMenu.GetRootItemClass: TCubxRootItemClass;
begin
  Result := TCubxRootItem;
end;

function TCubxPopupMenu.GetImages: TCustomImageList;
begin
  Result := FItem.SubMenuImages;
end;

function TCubxPopupMenu.GetLinkSubitems: TCubxItem;
begin
  Result := FItem.LinkSubitems;
end;

function TCubxPopupMenu.GetOptions: TCubxItemOptions;
begin
  Result := FItem.Options;
end;

procedure TCubxPopupMenu.SetImages(Value: TCustomImageList);
begin
  FItem.SubMenuImages := Value;
end;

procedure TCubxPopupMenu.SetLinkSubitems(Value: TCubxItem);
begin
  FItem.LinkSubitems := Value;
end;

procedure TCubxPopupMenu.SetOptions(Value: TCubxItemOptions);
begin
  FItem.Options := Value;
end;

procedure TCubxPopupMenu.RootItemClick(Sender: TObject);
begin
  if Sender = FItem then
    Sender := Self;
  DoPopup(Sender);
end;

procedure TCubxPopupMenu.DoPopup(Sender: TObject);
begin
  { The LCL base implementation fires the OnPopup event. (The legacy design
    implementation fired OnPopup directly here because VCL's TPopupMenu had
    no DoPopup method to override.) }
  inherited;
end;

procedure TCubxPopupMenu.Popup(X, Y: Integer);
begin
  PopupEx(X, Y, False);
end;

function TCubxPopupMenu.PopupEx(X, Y: Integer;
  ReturnClickedItemOnly: Boolean = False): TCubxItem;
begin
  SetPopupPoint(Point(X, Y));
  Result := FItem.Popup(X, Y, TrackButton = tbRightButton,
    TCubxPopupAlignment(Alignment), ReturnClickedItemOnly);
end;

function TCubxPopupMenu.IsShortCut(var Message: TWMKey): Boolean;
begin
  Result := FItem.IsShortCut(Message);
end;

{ ------------------------------------------------------------------ }
{ TCubxCustomImageList / TCubxImageList                               }
{ ------------------------------------------------------------------ }

constructor TCubxCustomImageList.Create(AOwner: TComponent);
begin
  inherited;
  FCheckedImagesChangeLink := TChangeLink.Create;
  FCheckedImagesChangeLink.OnChange := @ImageListChanged;
  FDisabledImagesChangeLink := TChangeLink.Create;
  FDisabledImagesChangeLink.OnChange := @ImageListChanged;
  FHotImagesChangeLink := TChangeLink.Create;
  FHotImagesChangeLink.OnChange := @ImageListChanged;
  FImagesBitmap := TBitmap.Create;
  { VCL's TBitmap has an OnChange event that the legacy design implementation
    used to rebuild the list whenever the bitmap was replaced; LCL's TBitmap
    has no such event, so SetImagesBitmap rebuilds the contents explicitly.
    Direct in-place edits of ImagesBitmap.Canvas therefore go unnoticed --
    assign a new bitmap (or change the mask color) to force a rebuild. }
  FImagesBitmapMaskColor := clFuchsia;
end;

destructor TCubxCustomImageList.Destroy;
begin
  { Freeing a TChangeLink unregisters it from its source image list
    automatically (LCL's TChangeLink.Destroy does this), so no explicit
    UnRegisterChanges calls are needed here. }
  FreeAndNil(FImagesBitmap);
  FreeAndNil(FHotImagesChangeLink);
  FreeAndNil(FDisabledImagesChangeLink);
  FreeAndNil(FCheckedImagesChangeLink);
  inherited;
end;

procedure TCubxCustomImageList.ImagesBitmapChanged(Sender: TObject);
begin
  if not ImagesBitmap.Empty then begin
    Clear;
    AddMasked(ImagesBitmap, FImagesBitmapMaskColor);
  end;
end;

procedure TCubxCustomImageList.ImageListChanged(Sender: TObject);
begin
  Change;
end;

procedure TCubxCustomImageList.DefineProperties(Filer: TFiler);
begin
  { The legacy design implementation bypassed TCustomImageList.DefineProperties
    when an ImagesBitmap was assigned (a Delphi IDE streaming hack); the
    LCL base implementation is fine as-is. }
  inherited;
end;

procedure TCubxCustomImageList.DrawState(Canvas: TCanvas; X, Y, Index: Integer;
  Enabled, Selected, Checked: Boolean);
begin
  if not Enabled and Assigned(DisabledImages) then
    DisabledImages.Draw(Canvas, X, Y, Index)
  else if Checked and Assigned(CheckedImages) then
    CheckedImages.Draw(Canvas, X, Y, Index, Enabled)
  else if Selected and Assigned(HotImages) then
    HotImages.Draw(Canvas, X, Y, Index, Enabled)
  else
    Draw(Canvas, X, Y, Index, Enabled);
end;

procedure TCubxCustomImageList.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if Operation = opRemove then begin
    if AComponent = CheckedImages then CheckedImages := nil;
    if AComponent = DisabledImages then DisabledImages := nil;
    if AComponent = HotImages then HotImages := nil;
  end;
end;

procedure TCubxCustomImageList.ChangeImages(var AImageList: TCustomImageList;
  Value: TCustomImageList; AChangeLink: TChangeLink);
begin
  if Value = Self then
    Value := nil;
  if AImageList <> Value then begin
    if Assigned(AImageList) then
      AImageList.UnRegisterChanges(AChangeLink);
    AImageList := Value;
    if Assigned(Value) then begin
      Value.RegisterChanges(AChangeLink);
      Value.FreeNotification(Self);
    end;
    { Don't call Change while loading because it causes the IDE to think the
      form has been modified. Also, don't call Change while destroying since
      there's no reason to. }
    if not(csLoading in ComponentState) and
       not(csDestroying in ComponentState) then
      Change;
  end;
end;

procedure TCubxCustomImageList.SetCheckedImages(Value: TCustomImageList);
begin
  ChangeImages(FCheckedImages, Value, FCheckedImagesChangeLink);
end;

procedure TCubxCustomImageList.SetDisabledImages(Value: TCustomImageList);
begin
  ChangeImages(FDisabledImages, Value, FDisabledImagesChangeLink);
end;

procedure TCubxCustomImageList.SetHotImages(Value: TCustomImageList);
begin
  ChangeImages(FHotImages, Value, FHotImagesChangeLink);
end;

procedure TCubxCustomImageList.SetImagesBitmap(Value: TBitmap);
begin
  FImagesBitmap.Assign(Value);
  { See the constructor note: LCL's TBitmap has no OnChange event, so the
    rebuild that the legacy design got for free must be done explicitly. }
  ImagesBitmapChanged(nil);
end;

procedure TCubxCustomImageList.SetImagesBitmapMaskColor(Value: TColor);
begin
  if FImagesBitmapMaskColor <> Value then begin
    FImagesBitmapMaskColor := Value;
    ImagesBitmapChanged(nil);
  end;
end;

{ ------------------------------------------------------------------ }
{ System toolbar font                                                 }
{ ------------------------------------------------------------------ }

type
  { Local copy of the Win32 NONCLIENTMETRICS structure (WINVER >= $0600
    layout). FPC's own definition in the Windows unit omits the trailing
    iPaddedBorderWidth field, so passing it to SystemParametersInfo with a
    cbSize that accounts for the field would make the API write four bytes
    past the end of the record; this record matches the API layout exactly. }
  TCubxNonClientMetrics = record
    cbSize: UINT;
    iBorderWidth: LongInt;
    iScrollWidth: LongInt;
    iScrollHeight: LongInt;
    iCaptionWidth: LongInt;
    iCaptionHeight: LongInt;
    lfCaptionFont: LOGFONT;
    iSmCaptionWidth: LongInt;
    iSmCaptionHeight: LongInt;
    lfSmCaptionFont: LOGFONT;
    iMenuWidth: LongInt;
    iMenuHeight: LongInt;
    lfMenuFont: LOGFONT;
    lfStatusFont: LOGFONT;
    lfMessageFont: LOGFONT;
    iPaddedBorderWidth: LongInt;
  end;

procedure CubxInitToolbarSystemFont;
var
  NonClientMetrics: TCubxNonClientMetrics;
  ScreenDPI: Integer;
begin
  FillChar(NonClientMetrics, SizeOf(NonClientMetrics), 0);
  NonClientMetrics.cbSize := SizeOf(NonClientMetrics);
  if SystemParametersInfo(SPI_GETNONCLIENTMETRICS,
      SizeOf(NonClientMetrics), @NonClientMetrics, 0) then
  begin
    { LCL's TFont.Handle setter copies the font's attributes and takes
      ownership of the HFONT (freed when the font is destroyed or
      reassigned). It reads lfHeight - a character height in pixels at
      the screen DPI - as points at the font's default 72 PPI, which
      inflates the size on high-DPI screens (a 30px menu font became
      30pt, and menu rows grew to three times their proper height).
      Re-express the height in points at the real screen DPI so the
      font's Size/Height stay consistent wherever it is used. }
    CubxToolbarFont.Handle := CreateFontIndirect(NonClientMetrics.lfMenuFont);
    if NonClientMetrics.lfMenuFont.lfHeight <> 0 then
    begin
      ScreenDPI := CubxGetScreenDPI;
      CubxToolbarFont.PixelsPerInch := ScreenDPI;
      CubxToolbarFont.Size :=
        MulDiv(Abs(NonClientMetrics.lfMenuFont.lfHeight), 72, ScreenDPI);
    end;
  end;
end;

initialization
  CubxToolbarFont := TFont.Create;
  CubxInitToolbarSystemFont;

finalization
  DestroyClickWnd;
  FreeAndNil(CubxToolbarFont);

end.
