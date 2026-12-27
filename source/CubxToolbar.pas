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

unit CubxToolbar;

{$mode objfpc}{$H+}

interface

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

  { Shortcut event type. Deliberately not the LCL's TShortCutEvent, which
    has a different shape. }
  TCubxShortCutEvent = procedure(var Message: TWMKey; var Result: Boolean)
    of object;

  { Toolbar view: the view subclass that renders a toolbar's items. }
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

  { Priority given to item viewers created after the toolbar has been
    shown. }
  TCubxChevronPriorityForNewItems = (tbcpHighest, tbcpLowest);

  { Toolbar: a dockable window that hosts an item tree. }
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
    property Hint stored False;  { Hint is set dynamically; don't save it }
  end;

  { Concrete toolbar class for the component palette. }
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
    { Note: the legacy design also re-publishes OnResize; the Cubx dock base
      has no such event, so it is omitted here. }
  end;

  { Chevron item: the "more buttons" item shown at the end of a toolbar
    that is too small to display all of its items. }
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

  { Chevron item viewer: paints the chevron pattern. }
  TCubxChevronItemViewer = class(TCubxItemViewer)
  protected
    procedure Paint(const Canvas: TCanvas; const ClientAreaRect: TRect;
      IsSelected, IsPushed, UseDisabledShadow: Boolean); override;
  end;

  { Resize-acceptance event fired by the skin dock. }
  TCubxCanResizeEvent = procedure(Sender: TObject; var NewSize: Integer;
    var Accept: Boolean) of object;

  { Custom drag object: carries the source control/item plus the cursors
    used while customizing a toolbar. }
  TCubxCustomDragObject = class(TDragObjectEx)
  private
    FDragCursorAccept: TCursor;
    FDragCursorCancel: TCursor;
    FSourceControl: TControl;
    FSourceItem: TCubxItem;
  protected
    { The legacy design cancels the drag itself when the drop target rejects
      it. LCL's drag manager already calls DragCanceled on the source and
      clears the target before EndDrag, so only the relay is kept here. }
    procedure EndDrag(Target: TObject; X, Y: Integer); override;
    function GetDragCursor(Accepted: Boolean; X, Y: Integer): TCursor;
      override;
  public
    constructor Create(ASourceControl: TControl; AItem: TCubxItem); virtual;
    property DragCursorAccept: TCursor read FDragCursorAccept
      write FDragCursorAccept;
    property DragCursorCancel: TCursor read FDragCursorCancel
      write FDragCursorCancel;
    { Property name keeps the legacy design spelling. }
    property SouceItem: TCubxItem read FSourceItem;
    property SourceControl: TControl read FSourceControl;
  end;

  { Drag object used when moving toolbar items while customizing. }
  TCubxItemDragObject = class(TCubxCustomDragObject);

  { Skin dock: the dock that hosts skin toolbars. Adds custom background
    painting, anchored-item bookkeeping on resize and skin-change
    invalidation. }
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

  { Skin toolbar view: adds an update counter and the tallest-item
    measurement used for vertical stretching. }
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
    procedure BeginUpdate; virtual;  { Hides inherited BeginUpdate }
    procedure EndUpdate; virtual;  { Hides inherited EndUpdate }
    function IsUpdating: Boolean;
    property MaxSize: Integer read FMaxSize write SetMaxSize;
  end;

  { Previous size bookkeeping for anchored control items. The legacy design
    stores the previous size in Control.Tag, but LCL's TControl has no Tag
    field (only TCustomControl does), so the skin toolbar keeps its own
    table (rule 35). }
  TCubxAnchoredControlSize = record
    Control: TControl;
    PrevSize: Integer;
  end;

  { Skin toolbar: the toolbar that supports customizing (drag-to-reorder),
    display modes, anchored/right-aligned items and the skin background
    painting. }
  TCubxSkinToolbar = class(TCubxCustomToolbar)
  private
    FChevronVertical: Boolean;
    FCompoundToolbar: Boolean;
    FCustomizable: Boolean;
    FCustomizingCount: Integer;
    FItemMovingCount: Integer;
    FDisplayMode: TCubxToolbarDisplayMode;
    FLastDropMark: TRect;
    { No FMenuBar redeclaration: FPC forbids hiding an inherited field
      (Duplicate identifier), so the skin toolbar reuses the FMenuBar
      declared by TCubxCustomToolbar. }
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

    { Component }
    procedure Resize; override;
    procedure AnchorItems(Delta: Integer); virtual;
    procedure RightAlignItems; virtual;

    { Painting }
    procedure DrawNCArea(const DrawToDC: Boolean; const ADC: HDC;
      const Clip: HRGN); override;
    function GetItemsTextColor(State: TCubxSkinStatesType): TColor; virtual;
    procedure InternalDrawBackground(ACanvas: TCanvas; ARect: TRect;
      PaintOnNCArea: Boolean; PaintBorders: Boolean = True); virtual;
    procedure DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;

    { Get class }
    function GetChevronItemClass: TCubxChevronItemClass; override;
    function GetFloatingWindowParentClass: TCubxFloatingWindowParentClass; override;
    function GetRightAlignMargin: Integer; virtual;
    function GetViewClass: TCubxToolbarViewClass; override;

    { Hints }
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;

    { Customizer }
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X: Integer;
      Y: Integer); override;
    function CanDragCustomize(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer): Boolean; virtual;
    procedure DoStartDrag(var DragObject: TDragObject); override;
    procedure DragOver(Source: TObject; X: Integer; Y: Integer;
      State: TDragState; var Accept: Boolean); override;

    { Misc }
    function CanItemClick(Item: TCubxItem; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer): Boolean; virtual;
    procedure DoItemClick(Item: TCubxItem; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer); virtual;
    { AAction avoids clashing with the inherited TControl.Action property,
      which FPC would report as a duplicate identifier. }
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
    procedure BeginUpdate;  { Hides inherited BeginUpdate }
    procedure EndUpdate;  { Hides inherited EndUpdate }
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
    { Hides the inherited MenuBar so the skin toolbar can track its own
      value and derive Customizable from it. }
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

  { Skin container base: a double-buffered control that owns its background
    painting and repaints on skin changes. }
  { NOTE: the legacy design derives this family from an empty marker class
    declared as class(TCustomControl); the port derives from TCustomControl
    directly. }
  TCubxSkinCustomContainer = class(TCustomControl)
  private
    FBorders: Boolean;
    FOnDrawBackground: TCubxDrawEvent;
    procedure SetBorders(const Value: Boolean);
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
  protected
    FIsResizing: Boolean;
    { NOTE: the five handlers below are promoted from private — FPC
      rejects bare inherited chains to private ancestor members across
      units, and the redeclaring families live in other units (the
      title-bar family in CubxSkinItems, the radio group in
      CubxControls, the tab set in CubxTabs). The legacy design keeps them
      private. }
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

  { Compound items control: hosts a dock + a compound toolbar and exposes
    the toolbar's items as its own. }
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
    function GetItems: TCubxItem; virtual;  { For the ICubxItems interface }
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

  { Compound bar: a compound items control that syncs its height with the
    dock and lets the dock paint the shared background. }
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

  { Status toolbar: the toolbar hosted by a custom status bar. Adds a
    size grip and a grip-aware right-align margin. }
  TCubxSkinStatusToolbar = class(TCubxSkinToolbar)
  private
    FSizeGrip: Boolean;
    procedure SetSizeGrip(const Value: Boolean);
    { NOTE: kept on the legacy design's raw WM_ key: the dock's NC
      interception layer dispatches WM_NCLBUTTONDOWN via TControl.Perform
      (the win32 widgetset does not route it through the normal message
      path), so the handler fires like the dock's own NC handlers. }
    procedure WMNCLButtonDown(var Message: TLMessage);
      message WM_NCLBUTTONDOWN;
    { NOTE: the LCL win32 widgetset rewrites WM_SETCURSOR to LM_SETCURSOR
      before dispatching (it only keeps the WM_ key when it already set a
      non-default cursor), so the handler is keyed on LM_SETCURSOR. }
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

  { Custom status bar: a compound bar locked to the bottom edge that
    hosts the status toolbar and paints the bar background/separators. }
  TCubxSkinCustomStatusBar = class(TCubxSkinCompoundBar)
  private
    function GetSizeGrip: Boolean;
    procedure SetSizeGrip(const Value: Boolean);
    function GetStatusToolbar: TCubxSkinStatusToolbar;
    { NOTE: the LCL win32 widgetset rewrites WM_ERASEBKGND to its LM_
      equivalent before dispatching, so the erase handler is keyed on the
      LM_ constant (raw WM_ keys never fire through the normal window-proc
      path). }
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBkgND;
  protected
    { NOTE: the legacy design declares this field but never uses it; kept for
      parity. }
    FPrevState: TWindowState;
    { NOTE: the legacy design overrides the VCL resize-validation hook
      CanResize here (rejecting heights that differ from the dock's); the
      ported ancestor chain has no such hook and nothing calls it, so it
      is dropped. }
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

  { Status bar: the published republish mirror of the custom status bar. }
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
    { NOTE: the legacy design also republishes OnCanResize — the property is
      not present in the ported ancestor chain (dropped). }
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
    { TCubxSkinCustomStatusBar properties }
    property Images;
    property SizeGrip;
    property OnDrawDockBackground;
  end;

const
  { Size of the chevron item, in pixels (unscaled). }
  CUBX_TB_CHEVRON_SIZE = 12;

{ Item geometry helpers.
  NOTE (pass 6.3): promoted from the implementation section - the tab
  toolbar family (CubxTabs) consumes them; the legacy design exports the
  same helpers from its item unit. }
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

implementation

uses
  { Rule 34: CubxSkinItems' interface uses this unit, so the skin item
    types may only be referenced here, from the implementation section.
    CubxToolWindow's interface likewise uses this unit (the skin chevron
    bases), so the skin tool-window classes are referenced only here. }
  CubxSkinItems, CubxToolWindow;

const
  { Default hint text for the overflow chevron item. Do not localize! }
  CUBX_TB_CHEVRON_MORE_HINT = 'More Buttons|';

  { Registry value names used by Read/WritePositionData. The copies in
    CubxDock's implementation section are invisible to this unit, so the
    skin toolbar keeps its own. Do not localize! }
  rvFloatRightX = 'FloatRightX';
  rvDisplayMode = 'DisplayMode';
  rvDPI = 'DPI';
  rvDockPos = 'DockPos';
  rvFloatLeft = 'FloatLeft';
  rvFloatTop = 'FloatTop';

type
  { Used internally by the toolbar's Resize* methods. }
  TCubxToolbarSizeData = class
  public
    SizeHandle: TCubxSizeHandle;
    NewSizes: TList;  { List of valid new sizes; items are ^TPoint }
    OrigWidth, OrigHeight, NCXDiff: Integer;
    CurRightX: Integer;
    DisableSensCheck, OpSide: Boolean;
    DistanceToSmallerSize, DistanceToLargerSize: Integer;
  end;

  { Access classes: these expose protected members of classes declared in
    other units so the toolbar code can reach them. }
  TCubxItemAccess = class(TCubxItem);
  TCubxItemViewerAccess = class(TCubxItemViewer);
  TCubxBasicBackgroundAccess = class(TCubxBasicBackground);
  TCubxDockAccess = class(TCubxDock);
  TCubxSkinTitleBarAccess = class(TCubxSkinTitleBar);

function DockTypeToOrientation(ADockType: TCubxDockType): TCubxViewOrientation;
begin
  case ADockType of
    dtFloating:
      Result := tbvoFloating;
    dtLeftRight:
      Result := tbvoVertical;
    dtNotDocked, dtTopBottom:
      Result := tbvoHorizontal;
  end;
end;

procedure CubxTrackClientMouseEvent(Wnd: HWND);
{ Requests WM_MOUSELEAVE tracking for Wnd so the mouse-leave message is
  sent when the cursor leaves the client area. Silently does nothing on
  systems without the API. }
const
  TME_LEAVE_CLIENT = $00000002; { TME_LEAVE }
begin
  CubxCallTrackMouseEvent(Wnd, TME_LEAVE_CLIENT);
end;

function CubxGetBoundsRect(IV: TCubxItemViewer; Root: TCubxRootItem): TRect;
{ Returns the BoundsRect of an ItemViewer. If the ItemViewer belongs to a
  GroupItem, returns the union of the BoundsRects of all the ItemViewers
  inside it. }
var
  G: TCubxItemViewer;
  V: TCubxView;
  I, J: Integer;
  R: TRect;
  FirstItemFound: Boolean;
begin
  Result := CubxRect(0, 0, 0, 0);
  if Assigned(IV) then
    if IV.Item is TCubxGroupItem then begin
      { Sum the ItemViewers of the GroupItem }
      V := IV.View;
      J := IV.Index + 1;
      FirstItemFound := False;
      for I := J to V.ViewerCount - 1 do begin
        G := V.Viewers[I];
        if G.Item.Parent = Root then
          Break
        else
          if G.Item.Visible and not (G.Item is TCubxGroupItem) then
            if not FirstItemFound then begin
              FirstItemFound := True;
              Result := G.BoundsRect;
            end
            else begin
              R := G.BoundsRect;
              Result.Left := Min(Result.Left, R.Left);
              Result.Top := Min(Result.Top, R.Top);
              Result.Right := Max(Result.Right, R.Right);
              Result.Bottom := Max(Result.Bottom, R.Bottom);
            end;
      end;
    end
    else
      Result := IV.BoundsRect;
end;

function CubxGetItemViewerFromPoint(Root: TCubxRootItem; View: TCubxView;
  P: TPoint; ProcessGroupItems: Boolean = True): TCubxItemViewer;
{ Returns the ItemViewer at the given position. If ProcessGroupItems is
  True and the ItemViewer belongs to a GroupItem, returns the GroupItem's
  ItemViewer instead. }
var
  IV: TCubxItemViewer;
  I, X: Integer;
  G: TCubxItemViewer;
begin
  Result := nil;
  if Assigned(Root) and Assigned(View) then begin
    IV := View.ViewerFromPoint(P);

    { If the item is not on the Root it must be part of a GroupItem }
    if ProcessGroupItems and Assigned(IV) and
      not (IV.Item is TCubxChevronItem) and (IV.Item.Parent <> Root) then begin
      { Get the parent GroupItem ItemViewer }
      X := IV.Index;
      for I := X downto 0 do begin
        G := IV.View.Viewers[I];
        if G.Item is TCubxGroupItem then begin
          Result := G;
          Break;
        end;
      end;
    end
    else
      Result := IV;
  end;
end;

function CubxGetRightAlignedItems(View: TCubxView; RightAlignedList: TList;
  IsRotated: Boolean; out VisibleTotalWidth,
  RightAlignedTotalWidth: Integer): TCubxItemViewer;

  function GetWidth(R: TRect): Integer;
  begin
    if IsRotated then
      Result := R.Bottom - R.Top
    else
      Result := R.Right - R.Left;
  end;

var
  I: Integer;
  IV: TCubxItemViewer;
begin
  Result := nil;

  if Assigned(RightAlignedList) then
    RightAlignedList.Clear;
  VisibleTotalWidth := 0;
  RightAlignedTotalWidth := 0;

  for I := 0 to View.ViewerCount - 1 do begin
    IV := View.Viewers[I];
    if IV.Item.Visible then
      VisibleTotalWidth := VisibleTotalWidth + GetWidth(IV.BoundsRect);
    { The legacy design tests the item against its right-align spacer class
      and starts collecting from it. (Style-based detection would be
      wrong — MDI items carry tbisRightAlign too.) }
    if not Assigned(Result) and IV.Item.Visible and
      (IV.Item is TCubxSkinRightAlignSpacerItem) then
      Result := IV;
    if Assigned(Result) then begin
      if Assigned(RightAlignedList) then
        RightAlignedList.Add(IV);
      RightAlignedTotalWidth :=
        RightAlignedTotalWidth + GetWidth(IV.BoundsRect);
    end;
  end;
end;

function CubxFindControlItem(Item: TCubxItem; Ctl: TControl;
  Recurse: Boolean): TCubxControlItem;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Item.Count - 1 do begin
    if Recurse and (Item[I] is TCubxGroupItem) then begin
      Result := CubxFindControlItem(Item[I], Ctl, True);
      if Assigned(Result) then
        Break;
    end;
    if (Item[I] is TCubxControlItem) and
      (TCubxControlItem(Item[I]).Control = Ctl) then begin
      Result := TCubxControlItem(Item[I]);
      Break;
    end;
  end;
end;

procedure CubxGetDropPosItemViewer(Root: TCubxRootItem; View: TCubxView;
  P: TPoint; out DestIV: TCubxItemViewer; out DestItemPos: Integer;
  out DropMark: TRect);
{ Returns the ItemViewer and item index at the given position for drag &
  drop operations that need a DropMark rect. Use this when the items are
  dropped at the end of the drag operation. }
const
  DropMarkSize = 4;
var
  DestR: TRect;
begin
  DestItemPos := -1;
  DestIV := CubxGetItemViewerFromPoint(Root, View, P);
  DropMark := CubxRect(0, 0, 0, 0);
  if Assigned(DestIV) then begin
    { Get the destination item position }
    DestItemPos := Root.IndexOf(DestIV.Item);
    DestR := CubxGetBoundsRect(DestIV, Root);
    if View.Orientation = tbvoVertical then begin
      if P.Y > ((DestR.Bottom - DestR.Top) div 2) + DestR.Top then begin
        Inc(DestItemPos);
        DropMark := CubxRect(0, DestR.Bottom, View.BaseSize.X,
          DestR.Bottom + DropMarkSize);
      end
      else
        DropMark := CubxRect(0, DestR.Top, View.BaseSize.X,
          DestR.Top + DropMarkSize);
    end
    else
      if P.X > ((DestR.Right - DestR.Left) div 2) + DestR.Left then begin
        Inc(DestItemPos);
        DropMark := CubxRect(DestR.Right, 0, DestR.Right + DropMarkSize,
          View.BaseSize.Y);
      end
      else
        DropMark := CubxRect(DestR.Left, 0, DestR.Left + DropMarkSize,
          View.BaseSize.Y);
  end;
end;

procedure CubxGetDropPosItemViewer(Root: TCubxRootItem; View: TCubxView;
  P: TPoint; SourceItemPos: Integer; out DestIV: TCubxItemViewer;
  out DestItemPos: Integer); overload;
{ Returns the ItemViewer and item index at the given position for
  immediate drag & drop operations without a DropMark. Use this while the
  items are moved during the drag. }
var
  DestR: TRect;
begin
  DestItemPos := -1;
  DestIV := CubxGetItemViewerFromPoint(Root, View, P);
  if Assigned(DestIV) then begin
    { Get the destination item position }
    DestItemPos := Root.IndexOf(DestIV.Item);
    DestR := CubxGetBoundsRect(DestIV, Root);

    if View.Orientation = tbvoVertical then begin
      if P.Y > ((DestR.Bottom - DestR.Top) div 2) + DestR.Top then begin
        if DestItemPos - 1 <> SourceItemPos then Inc(DestItemPos);
      end
      else begin
        if DestItemPos - 1 = SourceItemPos then Dec(DestItemPos);
      end;
    end
    else
      if P.X > ((DestR.Right - DestR.Left) div 2) + DestR.Left then begin
        if DestItemPos - 1 <> SourceItemPos then Inc(DestItemPos);
      end
      else begin
        if DestItemPos - 1 = SourceItemPos then Dec(DestItemPos);
      end;
  end;
end;

function CubxIsVerticalToolbar(Toolbar: TCubxCustomDockableWindow): Boolean;
begin
  if Assigned(Toolbar.CurrentDock) then
    Result := Toolbar.CurrentDock.Position in [dpLeft, dpRight]
  else
    Result := False;
end;

function CubxIsDockUsingBitmap(Dock: TCubxDock): Boolean;
var
  Background: TCubxBasicBackgroundAccess;
begin
  Background := TCubxBasicBackgroundAccess(Dock.Background);
  Result := Assigned(Background) and Background.UsingBackground;
end;

procedure CubxDrawDropMark(ACanvas: TCanvas; DropMark: TRect);
{ Paints the drop mark: 2px bars above and below the drop position plus
  3px side bars and a middle bar. (The legacy design's brush save/restore is a
  no-op here because the active code never changes the brush colour.) }
var
  R: TRect;
begin
  if IsRectEmpty(DropMark) then Exit;

  R := CubxRect(DropMark.Left + 1, DropMark.Top, DropMark.Right - 1,
    DropMark.Top + 2);
  ACanvas.Rectangle(R);
  R := CubxRect(DropMark.Left + 1, DropMark.Bottom - 2, DropMark.Right - 1,
    DropMark.Bottom);
  ACanvas.Rectangle(R);

  R := CubxRect(DropMark.Left, DropMark.Top + 1, DropMark.Right,
    DropMark.Top + 3);
  ACanvas.Rectangle(R);
  R := CubxRect(DropMark.Left, DropMark.Bottom - 3, DropMark.Right,
    DropMark.Bottom - 1);
  ACanvas.Rectangle(R);

  R := CubxRect(DropMark.Left + 1, DropMark.Top + 4, DropMark.Right - 1,
    DropMark.Bottom - 4);
  ACanvas.Rectangle(R);
end;

{ TCubxChevronItem }

constructor TCubxChevronItem.Create(AOwner: TComponent);
begin
  inherited;
  FToolbar := AOwner as TCubxCustomToolbar;
  ItemStyle := ItemStyle + [tbisSubmenu, tbisNoAutoOpen];
  Hint := GetDefaultHint;
  Caption := CubxEscapeAmpersands(GetShortHint(Hint));
end;

function TCubxChevronItem.GetChevronParentView: TCubxView;
begin
  Result := FToolbar.FView;
end;

function TCubxChevronItem.GetDefaultHint: String;
begin
  Result := CUBX_TB_CHEVRON_MORE_HINT;
end;

function TCubxChevronItem.GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
begin
  Result := TCubxChevronItemViewer;
end;

{ TCubxChevronItemViewer }

procedure TCubxChevronItemViewer.Paint(const Canvas: TCanvas;
  const ClientAreaRect: TRect; IsSelected, IsPushed, UseDisabledShadow: Boolean);
const
  HorzPattern: array[0..15] of Byte =
    ($CC, 0, $66, 0, $33, 0, $66, 0, $CC, 0, 0, 0, 0, 0, 0, 0);
  VertPattern: array[0..15] of Byte =
    ($88, 0, $D8, 0, $70, 0, $20, 0, $88, 0, $D8, 0, $70, 0, $20, 0);
var
  DC: HDC;
  R2: TRect;
  TempBmp: HBITMAP;
  MemDC: HDC;
  OldBmp: HGDIOBJ;

  procedure DrawPattern(const Color, Offset: Integer);
  begin
    SelectObject(DC, GetSysColorBrush(Color));
    BitBlt(DC, R2.Left, R2.Top + Offset, R2.Right - R2.Left,
      R2.Bottom - R2.Top, MemDC, 0, 0, $00E20746 { ROP_DSPDxax });
  end;

begin
  DC := Canvas.Handle;
  R2 := ClientAreaRect;
  if Item.Enabled then begin
    if IsPushed then
      DrawEdge(DC, R2, BDR_SUNKENOUTER, BF_RECT)
    else if IsSelected and not(csDesigning in Item.ComponentState) then
      DrawEdge(DC, R2, BDR_RAISEDINNER, BF_RECT);
  end;

  { Compute the rectangle of the chevron pattern, which depends on the
    view orientation. }
  if View.Orientation <> tbvoVertical then begin
    R2.Top := 4;
    R2.Bottom := R2.Top + 5;
    Inc(R2.Left, 2);
    R2.Right := R2.Left + 8;
  end
  else begin
    R2.Left := R2.Right - 9;
    R2.Right := R2.Left + 5;
    Inc(R2.Top, 2);
    R2.Bottom := R2.Top + 8;
  end;
  if IsPushed then
    Types.OffsetRect(R2, 1, 1);
  if View.Orientation = tbvoVertical then
    TempBmp := CubxCreateMonoBitmap(8, 8, VertPattern)
  else
    TempBmp := CubxCreateMonoBitmap(8, 8, HorzPattern);
  MemDC := CreateCompatibleDC(DC);
  try
    OldBmp := SelectObject(MemDC, TempBmp);
    try
      SetTextColor(DC, clBlack);
      SetBkColor(DC, clWhite);
      if Item.Enabled then
        DrawPattern(COLOR_BTNTEXT, 0)
      else begin
        DrawPattern(COLOR_BTNHIGHLIGHT, 1);
        DrawPattern(COLOR_BTNSHADOW, 0);
      end;
    finally
      SelectObject(MemDC, OldBmp);
    end;
  finally
    DeleteDC(MemDC);
    DeleteObject(TempBmp);
  end;
end;

{ TCubxToolbarView }

constructor TCubxToolbarView.Create(AOwner: TComponent; AParentView: TCubxView;
  AParentItem: TCubxItem; AWindow: TWinControl;
  AIsToolbar, ACustomizing, AUsePriorityList: Boolean);
begin
  FToolbar := AOwner as TCubxCustomToolbar;
  inherited;
end;

procedure TCubxToolbarView.AutoSize(AWidth, AHeight: Integer);
begin
  FToolbar.FBaseSize := BaseSize;
  if FToolbar.IsAutoResized then
    FToolbar.ChangeSize(AWidth, AHeight);
end;

procedure TCubxToolbarView.DoUpdatePositions(var ASize: TPoint);
begin
  { Reset CurrentSize because it probably won't be valid after positions
    are recalculated. }
  FToolbar.CurrentSize := 0;
  FToolbar.GetMinBarSize(ASize);
  { On FullSize toolbars, increase ASize.X/Y to WrapOffset so that
    right-aligned items always appear at the right edge even when the
    toolbar isn't wrapping. }
  if FToolbar.FullSize then begin
    if (Orientation = tbvoHorizontal) and (ASize.X < WrapOffset) then
      ASize.X := WrapOffset
    else if (Orientation = tbvoVertical) and (ASize.Y < WrapOffset) then
      ASize.Y := WrapOffset;
  end;
  { Increment FDisableAlignArrange so that we don't recursively arrange
    when CalculatePositions moves controls. }
  Inc(FToolbar.FDisableAlignArrange);
  try
    inherited;
  finally
    Dec(FToolbar.FDisableAlignArrange);
  end;
end;

procedure TCubxToolbarView.InvalidatePositions;
begin
  { Reset CurrentSize because it probably won't be valid after positions
    are recalculated. }
  FToolbar.CurrentSize := 0;
  inherited;
end;

function TCubxToolbarView.GetFont: TFont;
begin
  if not FToolbar.SystemFont then
    Result := FToolbar.Font
  else
    Result := inherited GetFont;
end;

function TCubxToolbarView.GetChevronItem: TCubxItem;
begin
  Result := FToolbar.FChevronItem;
end;

function TCubxToolbarView.GetMDIButtonsItem: TCubxItem;
begin
  Result := FToolbar.FMDIButtonsItem;
end;

function TCubxToolbarView.GetMDISystemMenuItem: TCubxItem;
begin
  Result := FToolbar.FMDISystemMenuItem;
end;

{ TCubxCustomToolbar }

constructor TCubxCustomToolbar.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csAcceptsControls, csActionClient] -
    [csCaptureMouse];
  DockableWindowStyles := DockableWindowStyles - [tbdsResizeEightCorner,
    tbdsResizeClipCursor];
  FItem := GetItemClass.Create(Self);
  FItem.ParentComponent := Self;
  FChevronItem := GetChevronItemClass.Create(Self);
  FChevronItem.LinkSubitems := FItem;
  FChevronMoveItems := True;
  FView := GetViewClass.Create(Self, nil, FItem, Self, True, False,
    not(csDesigning in ComponentState));
  FView.BackgroundColor := clBtnFace;
  FUpdateActions := True;
  FShrinkMode := tbsmChevron;
  FSystemFont := True;
  Color := clBtnFace;
  SetBounds(Left, Top, PPIScale(23), PPIScale(22));
end;

destructor TCubxCustomToolbar.Destroy;
begin
  { Call Destroying to ensure csDestroying is in ComponentState now. }
  Destroying;
  FreeAndNil(FView);
  FreeAndNil(FChevronItem);
  FreeAndNil(FItem);
  inherited;
end;

function TCubxCustomToolbar.GetItems: TCubxItem;
begin
  Result := FItem;
end;

function TCubxCustomToolbar.GetItemClass: TCubxRootItemClass;
begin
  Result := TCubxRootItem;
end;

function TCubxCustomToolbar.GetViewClass: TCubxToolbarViewClass;
begin
  Result := TCubxToolbarView;
end;

function TCubxCustomToolbar.GetChevronItemClass: TCubxChevronItemClass;
begin
  Result := TCubxChevronItem;
end;

procedure TCubxCustomToolbar.CreateWrappersForAllControls;
{ Create wrappers for any controls that don't already have them. }
var
  L: TList;
  I, J, C: Integer;
begin
  if ControlCount = 0 then
    Exit;
  L := TList.Create;
  try
    L.Capacity := ControlCount;
    for I := 0 to ControlCount-1 do
      L.Add(Controls[I]);
    C := FItem.Count-1;
    for I := 0 to C do
      if FItem[I] is TCubxControlItem then begin
        J := L.IndexOf(TCubxControlItem(FItem[I]).Control);
        if J <> -1 then
          L[J] := nil;
      end;
    for I := 0 to L.Count-1 do
      if Assigned(L[I]) then
        CreateWrapper(FItem.Count, TControl(L[I]));
  finally
    L.Free;
  end;
end;

procedure TCubxCustomToolbar.Loaded;
begin
  CreateWrappersForAllControls;
  inherited;
end;

procedure TCubxCustomToolbar.GetChildren(Proc: TGetChildProc; Root: TComponent);
begin
  TCubxItemAccess(FItem).GetChildren(Proc, Root);
  inherited;
end;

procedure TCubxCustomToolbar.SetChildOrder(Child: TComponent; Order: Integer);
begin
  if Child is TCubxItem then
    TCubxItemAccess(FItem).SetChildOrder(Child, Order);
end;

procedure TCubxCustomToolbar.AlignControls(AControl: TControl; var Rect: TRect);
{ The framework calls this whenever any child controls in the toolbar are
  moved, sized, inserted, etc., and also when the toolbar is resized. }
begin
  if FDisableAlignArrange = 0 then
    Arrange;
end;

procedure TCubxCustomToolbar.InitiateAction;
begin
  inherited;
  { Update visible top-level items. }
  if FUpdateActions then
    FView.InitiateActions;
end;

procedure TCubxCustomToolbar.CMColorChanged(var Message: TLMessage);
begin
  { Synchronize FView.BackgroundColor with the new color. }
  if Assigned(FView) then
    FView.BackgroundColor := Color;
end;

function TCubxCustomToolbar.CreateWrapper(Index: Integer;
  Ctl: TControl): TCubxControlItem;
var
  I: Integer;
  S: String;
begin
  Result := TCubxControlItem.Create(Owner);
  Result.Control := Ctl;
  if (csDesigning in ComponentState) and Assigned(Owner) then begin
    { Needs a name for compatibility with form inheritance. }
    I := 1;
    while True do begin
      S := Format('CubxControlItem%d', [I]);
      if Owner.FindComponent(S) = nil then
        Break;
      Inc(I);
    end;
    Result.Name := S;
  end;
  FItem.Insert(Index, Result);
end;

function TCubxCustomToolbar.FindWrapper(Ctl: TControl): TCubxControlItem;
var
  I: Integer;
  Item: TCubxItem;
begin
  Result := nil;
  for I := 0 to FItem.Count-1 do begin
    Item := FItem[I];
    if (Item is TCubxControlItem) and
       (TCubxControlItem(Item).Control = Ctl) then begin
      Result := TCubxControlItem(Item);
      Break;
    end;
  end;
end;

procedure TCubxCustomToolbar.CMControlChange(var Message: TCMControlChange);
{ A CM_CONTROLCHANGE handler must be used instead of a CM_CONTROLLISTCHANGE
  handler because when a CM_CONTROLLISTCHANGE message is sent it is relayed
  to *all* parents. CM_CONTROLCHANGE messages are only sent to the
  immediate parent. }

  procedure HandleControlChange(Inserting: Boolean; Child: TControl);
  begin
    { Don't automatically create wrapper items if the component is loading
      or being updated to reflect changes in an ancestor form, because
      wrappers will be streamed in. }
    if Inserting and not(csLoading in ComponentState) and
       not(csUpdating in ComponentState) and
       (FindWrapper(Child) = nil) then
      CreateWrapper(FItem.Count, Child);
  end;

begin
  HandleControlChange(Message.Inserting, Message.Control);
end;

procedure TCubxCustomToolbar.CMControlListChange(var Message: TCMControlListChange);
{ Don't handle deletions inside CM_CONTROLCHANGE because CM_CONTROLCHANGE is
  sent *before* a control begins removing itself from its parent. (It used
  to handle both insertions and deletions inside CM_CONTROLCHANGE but this
  caused access violations.) }

  procedure HandleControlListChange(Inserting: Boolean; Child: TControl);
  var
    Item: TCubxControlItem;
  begin
    if not Inserting and Assigned(FItem) then begin
      while True do begin
        Item := FindWrapper(Child);
        if Item = nil then Break;
        { The control is being removed from the parent, not necessarily
          destroyed, so set DontFreeControl to True. }
        Item.DontFreeControl := True;
        Item.Free;
      end;
    end;
  end;

begin
  HandleControlListChange(Message.Inserting, Message.Control);
end;

procedure TCubxCustomToolbar.CMHintShow(var Message: TCMHintShow);
{ Since the items on a toolbar aren't "real" controls, it needs a
  CM_HINTSHOW handler for their hints to be displayed. }
begin
  FView.HandleHintShowMessage(Message);
end;

procedure TCubxCustomToolbar.CMShowHintChanged(var Message: TLMessage);
begin
  inherited;
  if ShowHint then
    FView.Style := FView.Style + [vsAlwaysShowHints]
  else
    FView.Style := FView.Style - [vsAlwaysShowHints];
end;

procedure TCubxCustomToolbar.WMSetCursor(var Message: TLMessage);
var
  P: TPoint;
  Viewer: TCubxItemViewer;
  { Note: not named "Cursor" because FPC rejects a local variable that
    shadows the inherited Cursor property. }
  ItemCursor: HCURSOR;
begin
  if not(csDesigning in ComponentState) and
     (HWND(Message.WParam) = WindowHandle) and
     (SmallInt(Message.LParam and $FFFF) = HTCLIENT) then begin
    { Note: This should not change the selection, because we can receive
      this message during a modal loop if the user sets the cursor to the
      default cursor inside a submenu's OnClick handler (which really
      isn't recommended, as it won't necessarily restore the cursor we set
      originally). }
    GetCursorPos(P);
    P := ScreenToClient(P);
    Viewer := FView.ViewerFromPoint(P);
    if Assigned(Viewer) then begin
      ItemCursor := 0;
      Dec(P.X, Viewer.BoundsRect.Left);
      Dec(P.Y, Viewer.BoundsRect.Top);
      TCubxItemViewerAccess(Viewer).GetCursor(P, ItemCursor);
      if ItemCursor <> 0 then begin
        Windows.SetCursor(ItemCursor);
        Message.Result := 1;
        Exit;
      end;
    end;
  end;
end;

procedure TCubxCustomToolbar.WMSysCommand(var Message: TLMessage);
var
  ConvertedKey: Char;
begin
  if FMenuBar and CanFocus then begin
    if (Word(Message.WParam) and $FFF0 = SC_KEYMENU) and
       (Word(Message.LParam) <> VK_SPACE) and (GetCapture = 0) then begin
      { Under Unicode Windows the key code is already a character, so no
        conversion is required. }
      ConvertedKey := Chr(Word(Message.LParam));
      if not KeyboardOpen(ConvertedKey, False) then begin
        if Word(Message.LParam) = Ord('-') then Exit;
        MessageBeep(0);
      end;
      Message.Result := 1;
    end;
  end;
end;

procedure TCubxCustomToolbar.Paint;
var
  R: TRect;
begin
  { Draw dotted border in design mode on undocked toolbars. }
  if not Docked and (csDesigning in ComponentState) then
    with Canvas do begin
      R := ClientRect;
      Pen.Style := psDot;
      Pen.Color := clBtnShadow;
      Brush.Style := bsClear;
      Rectangle(R.Left, R.Top, R.Right, R.Bottom);
      Pen.Style := psSolid;
    end;
  FView.DrawSubitems(Canvas);
end;

procedure TCubxCustomToolbar.CancelHover;
begin
  if not MouseCapture then
    FView.UpdateSelection(Point(Low(Integer), Low(Integer)), True);
end;

procedure TCubxCustomToolbar.CMMouseLeave(var Message: TLMessage);
begin
  CancelHover;
  inherited;
end;

procedure TCubxCustomToolbar.DoContextPopup(MousePos: TPoint;
  var Handled: Boolean);
begin
  CancelHover;
  inherited;
end;

procedure TCubxCustomToolbar.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  P: TPoint;
  Item: TCubxItem;
begin
  if not(csDesigning in ComponentState) then begin
    P := ClientToScreen(Point(X, Y));
    FView.UpdateSelection(P, True);
    if Assigned(FView.Selected) then begin
      Item := FView.Selected.Item;
      if not(tboLongHintInMenuOnly in Item.EffectiveOptions) then
        Hint := Item.Hint
      else
        Hint := '';
    end
    else
      Hint := '';
  end;
  { Request mouse-leave tracking to be sure that we are notified when the
    mouse leaves the window. We won't get a CM_MOUSELEAVE message if the
    mouse moves directly from the toolbar to another application's window. }
  CubxTrackClientMouseEvent(Handle);
  inherited;
end;

procedure TCubxCustomToolbar.WMCancelMode(var Message: TLMessage);
begin
  inherited;
  { We can receive a cancel-mode message during a modal loop if a dialog
    pops up. Respond by hiding menus to make it look like the modal loop
    has returned, even though it really hasn't yet. }
  if vsModal in FView.State then
    FView.CancelMode;
end;

procedure TCubxCustomToolbar.WMMouseLeave(var Message: TLMessage);
begin
  { A mouse-leave handler is necessary because the control won't get a
    CM_MOUSELEAVE message if the user presses Alt+Space. Also, mouse-leave
    messages are not sent if the application is inside a message-processing
    loop. }
  if not FIgnoreMouseLeave then
    CancelHover;
end;

procedure TCubxCustomToolbar.WMNCMouseMove(var Message: TLMessage);
begin
  Hint := '';
  CancelHover;
end;

function TCubxCustomToolbar.KeyboardOpen(Key: Char;
  RequirePrimaryAccel: Boolean): Boolean;
var
  I: TCubxItemViewer;
  IsOnlyItemWithAccel: Boolean;
begin
  Result := False;
  { Sanity check: Bail out early if re-entered. }
  if vsModal in FView.State then
    Exit;
  I := nil;
  FView.SetAccelsVisibility(True);
  try
    if Key = #0 then begin
      I := FView.FirstSelectable;
      if I = nil then Exit;
      FView.Selected := I;
      FView.EnterToolbarLoop([]);
    end
    else begin
      I := FView.NextSelectableWithAccel(nil, Key, RequirePrimaryAccel,
        IsOnlyItemWithAccel);
      if (I = nil) or not I.Item.Enabled then
        Exit;
      if IsOnlyItemWithAccel then begin
        FView.Selected := I;
        FView.EnterToolbarLoop([tbetExecuteSelected]);
      end
      else if FMenuBar then begin
        FView.Selected := I;
        FView.EnterToolbarLoop([]);
      end
      else
        Exit;
    end;
    Result := True;
  finally
    if Assigned(I) then
      FView.SetAccelsVisibility(False);
  end;
end;

procedure TCubxCustomToolbar.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
var
  OldParent: TWinControl;
  P: TPoint;
  Item: TCubxItem;
begin
  OldParent := Parent;
  inherited;
  if Parent <> OldParent then
    { If the inherited handler changed the Parent (due to the toolbar moving
      between docks), nothing else should be done. }
    Exit;
  if not(csDesigning in ComponentState) and (Button = mbLeft) then begin
    P := ClientToScreen(Point(X, Y));
    FView.UpdateSelection(P, True);
    if Assigned(FView.Selected) then begin
      Item := FView.Selected.Item;
      if not(tbisClicksTransparent in TCubxItemAccess(Item).ItemStyle) then begin
        FIgnoreMouseLeave := True;
        try
          FView.EnterToolbarLoop([tbetMouseDown]);
        finally
          FIgnoreMouseLeave := False;
        end;
      end;
    end;
  end;
end;

procedure TCubxCustomToolbar.CMFontChanged(var Message: TLMessage);
begin
  if not FSystemFont then
    Arrange;
end;

function TCubxCustomToolbar.GetChevronHint: String;
begin
  Result := FChevronItem.Hint;
end;

procedure TCubxCustomToolbar.SetChevronHint(const Value: String);
begin
  FChevronItem.Hint := Value;
  FChevronItem.Caption := CubxEscapeAmpersands(GetShortHint(Value));
end;

procedure TCubxCustomToolbar.SetChevronMoveItems(Value: Boolean);
begin
  if FChevronMoveItems <> Value then begin
    FChevronMoveItems := Value;
    FView.UsePriorityList := Value and not(csDesigning in ComponentState);
  end;
end;

procedure TCubxCustomToolbar.SetChevronPriorityForNewItems(
  Value: TCubxChevronPriorityForNewItems);
begin
  FChevronPriorityForNewItems := Value;
  FView.NewViewersGetHighestPriority := (Value = tbcpHighest);
end;

function TCubxCustomToolbar.IsChevronHintStored: Boolean;
begin
  Result := (FChevronItem.Hint <> FChevronItem.GetDefaultHint);
end;

function TCubxCustomToolbar.GetImages: TCustomImageList;
begin
  Result := FItem.SubMenuImages;
end;

procedure TCubxCustomToolbar.SetImages(Value: TCustomImageList);
begin
  FItem.SubMenuImages := Value;
end;

function TCubxCustomToolbar.GetLinkSubitems: TCubxItem;
begin
  Result := FItem.LinkSubitems;
end;

procedure TCubxCustomToolbar.SetLinkSubitems(Value: TCubxItem);
begin
  FItem.LinkSubitems := Value;
end;

procedure TCubxCustomToolbar.SetMenuBar(Value: Boolean);
begin
  if FMenuBar <> Value then begin
    FMenuBar := Value;
    if Value then begin
      ControlStyle := ControlStyle + [csMenuEvents];
      FView.Style := FView.Style + [vsMenuBar, vsUseHiddenAccels];
    end
    else begin
      ControlStyle := ControlStyle - [csMenuEvents];
      FView.Style := FView.Style - [vsMenuBar, vsUseHiddenAccels];
    end;
    if not(csLoading in ComponentState) then begin
      FullSize := Value;
      if Value then
        ShrinkMode := tbsmWrap
      else
        ShrinkMode := tbsmChevron;
      CloseButton := not Value;
      ProcessShortCuts := Value;
    end;
  end;
end;

function TCubxCustomToolbar.GetOptions: TCubxItemOptions;
begin
  Result := FItem.Options;
end;

procedure TCubxCustomToolbar.SetOptions(Value: TCubxItemOptions);
begin
  FItem.Options := Value;
end;

procedure TCubxCustomToolbar.SetProcessShortCuts(Value: Boolean);
begin
  FProcessShortCuts := Value;
end;

procedure TCubxCustomToolbar.SetSystemFont(Value: Boolean);
begin
  if FSystemFont <> Value then begin
    FSystemFont := Value;
    Arrange;
  end;
end;

procedure TCubxCustomToolbar.SetShrinkMode(Value: TCubxShrinkMode);
begin
  if FShrinkMode <> Value then begin
    FShrinkMode := Value;
    if Docked then
      CurrentDock.ArrangeToolbars
    else if not Floating then
      Arrange;
  end;
end;

procedure TCubxCustomToolbar.SetFloatingWidth(Value: Integer);
begin
  if FFloatingWidth <> Value then begin
    FFloatingWidth := Value;
    if Floating then begin
      UpdateViewProperties;
      Arrange;
    end;
  end;
end;

function TCubxCustomToolbar.CalcWrapOffset(const ADock: TCubxDock): Integer;
begin
  if ADock = nil then
    Result := FFloatingWidth
  else begin
    if FShrinkMode = tbsmWrap then begin
      if not(ADock.Position in [dpLeft, dpRight]) then
        Result := ADock.Width - ADock.NonClientWidth - NonClientWidth
      else
        Result := ADock.Height - ADock.NonClientHeight - NonClientHeight;
    end
    else
      Result := 0;
  end;
end;

function TCubxCustomToolbar.CalcChevronOffset(const ADock: TCubxDock;
  const AOrientation: TCubxViewOrientation): Integer;
begin
  if (FShrinkMode = tbsmChevron) and Docked and (ADock = CurrentDock) then begin
    Result := CurrentSize;
    { Subtract non-client size. }
    if AOrientation <> tbvoVertical then
      Dec(Result, NonClientWidth)
    else
      Dec(Result, NonClientHeight);
    if Result < 0 then
      Result := 0;  { in case CurrentSize wasn't properly initialized yet }
  end
  else
    Result := 0;
end;

procedure TCubxCustomToolbar.UpdateViewProperties;
var
  DT: TCubxDockType;
begin
  DT := CubxGetDockTypeOf(CurrentDock, Floating);
  FView.Orientation := DockTypeToOrientation(DT);
  FView.ChevronSize := PPIScale(CUBX_TB_CHEVRON_SIZE);
  if Assigned(CurrentDock) or Floating then begin
    FView.ChevronOffset := CalcChevronOffset(CurrentDock, FView.Orientation);
    FView.WrapOffset := CalcWrapOffset(CurrentDock);
  end
  else begin
    FView.ChevronOffset := 0;
    FView.WrapOffset := 0;
    { Only enable chevron/wrapping when the width of the toolbar is fixed. }
    if not AutoResize or ((akLeft in Anchors) and (akRight in Anchors)) then begin
      if FShrinkMode = tbsmChevron then
        FView.ChevronOffset := Width - NonClientWidth
      else if FShrinkMode = tbsmWrap then
        FView.WrapOffset := Width - NonClientWidth;
    end;
  end;
end;

{ Docking support. }

procedure TCubxCustomToolbar.ReadPositionData(const Data: TCubxReadPositionData);
begin
  inherited;
  with Data do
    FloatingWidth := ReadIntProc(Name, rvFloatRightX, 0, ExtraData);
end;

procedure TCubxCustomToolbar.WritePositionData(const Data: TCubxWritePositionData);
begin
  inherited;
  with Data do
    WriteIntProc(Name, rvFloatRightX, FFloatingWidth, ExtraData);
end;

procedure TCubxCustomToolbar.GetMinBarSize(var MinimumSize: TPoint);
var
  WH: Integer;
begin
  MinimumSize.X := 0;
  MinimumSize.Y := 0;
  if Docked then begin
    WH := CurrentDock.GetMinRowSize(EffectiveDockRow, Self);
    if not(CurrentDock.Position in [dpLeft, dpRight]) then
      MinimumSize.Y := WH
    else
      MinimumSize.X := WH;
  end;
end;

procedure TCubxCustomToolbar.GetBaseSize(var ASize: TPoint);
begin
  FView.ValidatePositions;
  ASize := FBaseSize;
end;

function TCubxCustomToolbar.DoArrange(CanMoveControls: Boolean;
  PreviousDockType: TCubxDockType; NewFloating: Boolean;
  NewDock: TCubxDock): TPoint;
var
  DT: TCubxDockType;
  O: TCubxViewOrientation;
  TempBaseSize: TPoint;
begin
  if CanMoveControls then begin
    UpdateViewProperties;
    Result := FView.UpdatePositions;
  end
  else begin
    DT := CubxGetDockTypeOf(NewDock, NewFloating);
    O := DockTypeToOrientation(DT);
    Result.X := 0;
    Result.Y := 0;
    FView.CalculatePositions(False, O, CalcWrapOffset(NewDock),
      CalcChevronOffset(NewDock, O), PPIScale(CUBX_TB_CHEVRON_SIZE),
      TempBaseSize, Result, FLastWrappedLines);
  end;
end;

procedure TCubxCustomToolbar.ControlExistsAtPos(const P: TPoint;
  var ControlExists: Boolean);
var
  P2: TPoint;
begin
  inherited;
  if not ControlExists and not(csDesigning in ComponentState) then begin
    P2 := ClientToScreen(P);
    FView.UpdateSelection(P2, True);
    if Assigned(FView.Selected) and
       not(tbisClicksTransparent in
         TCubxItemAccess(FView.Selected.Item).ItemStyle) then
      ControlExists := True;
  end;
end;

procedure TCubxCustomToolbar.BuildPotentialSizesList(SizesList: TList);
var
  Margins: TRect;
  MinX, SaveWrapX: Integer;
  X, PrevWrappedLines: Integer;
  S: TPoint;
  P: ^TPoint;
begin
  FView.GetMargins(tbvoFloating, Margins);
  MinX := Margins.Left + Margins.Right;
  SaveWrapX := FFloatingWidth;
  try
    { Add the widest size to the list. }
    FFloatingWidth := 0;
    S := DoArrange(False, dtNotDocked, True, nil);
    New(P);
    P^ := S;
    SizesList.Add(P);
    { Calculate and add the rest of the sizes to the list. }
    PrevWrappedLines := 1;
    X := S.X-1;
    while X >= MinX do begin
      FFloatingWidth := X;
      S := DoArrange(False, dtNotDocked, True, nil);
      if S.X > X then  { if it refuses to go any smaller }
        Break
      else
      if X = S.X then begin
        if FLastWrappedLines <> PrevWrappedLines then begin
          New(P);
          P^ := S;
          SizesList.Add(P);
        end
        else
          PPoint(SizesList[SizesList.Count-1])^ := S;
        PrevWrappedLines := FLastWrappedLines;
        Dec(X);
      end
      else
        X := S.X;
    end;
  finally
    FFloatingWidth := SaveWrapX;
  end;
end;

function CompareSizesX(Item1, Item2: Pointer): Integer;
begin
  { Sorts in descending order. }
  Result := PPoint(Item2)^.X - PPoint(Item1)^.X;
end;

function CompareSizesY(Item1, Item2: Pointer): Integer;
begin
  { Sorts in descending order. }
  Result := PPoint(Item2)^.Y - PPoint(Item1)^.Y;
end;

procedure TCubxCustomToolbar.ResizeBegin(ASizeHandle: TCubxSizeHandle);
const
  MaxDistance = 12;
var
  I, NewSize: Integer;
  S, N: ^TPoint;
  P: TPoint;
begin
  inherited;

  FSizeData := TCubxToolbarSizeData.Create;

  with TCubxToolbarSizeData(FSizeData) do begin
    SizeHandle := ASizeHandle;
    OrigWidth := Parent.Width;
    OrigHeight := Parent.Height;
    NCXDiff := ClientToScreen(Point(0, 0)).X - Parent.Left;
    CurRightX := FFloatingWidth;
    DisableSensCheck := False;
    OpSide := False;

    NewSizes := TList.Create;
    BuildPotentialSizesList(NewSizes);
    for I := 0 to NewSizes.Count-1 do begin
      P := PPoint(NewSizes[I])^;
      AddFloatingNCAreaToSize(P);
      PPoint(NewSizes[I])^ := P;
    end;
    if ASizeHandle in [twshTop, twshBottom] then
      NewSizes.Sort(@CompareSizesY)
    else
      NewSizes.Sort(@CompareSizesX);

    { Calculate the distance in pixels to the nearest potential sizes
      smaller and larger than the current size, up to a maximum of
      MaxDistance pixels. }
    DistanceToSmallerSize := 0;
    DistanceToLargerSize := 0;
    for I := 0 to NewSizes.Count-1 do begin
      S := PPoint(NewSizes[I]);
      if (S^.X = OrigWidth) and (S^.Y = OrigHeight) then begin
        if I > 0 then begin
          N := PPoint(NewSizes[I-1]);
          if ASizeHandle in [twshLeft, twshRight] then
            NewSize := N^.X - S^.X
          else
            NewSize := N^.Y - S^.Y;
          if NewSize > PPIScale(MaxDistance) then
            NewSize := PPIScale(MaxDistance);
          DistanceToLargerSize := NewSize;
        end;
        if I < NewSizes.Count-1 then begin
          N := PPoint(NewSizes[I+1]);
          if ASizeHandle in [twshLeft, twshRight] then
            NewSize := S^.X - N^.X
          else
            NewSize := S^.Y - N^.Y;
          if NewSize > PPIScale(MaxDistance) then
            NewSize := PPIScale(MaxDistance);
          DistanceToSmallerSize := NewSize;
        end;
        Break;
      end;
    end;
  end;
end;

procedure TCubxCustomToolbar.ResizeTrack(var Rect: TRect; const OrigRect: TRect);
var
  Pos: TPoint;
  NewOpSide: Boolean;
  Reverse: Boolean;
  I: Integer;
  P: ^TPoint;
begin
  inherited;

  with TCubxToolbarSizeData(FSizeData) do begin
    Pos.X := Rect.Right - Rect.Left;
    Pos.Y := Rect.Bottom - Rect.Top;

    { Like Office, don't change from the original size until the mouse is
      moved a reasonable distance to the left/up or right/down. Without
      this, dragging the mouse by just one pixel in either direction would
      cause the toolbar to change size. }
    if SizeHandle in [twshLeft, twshRight] then
      NewOpSide := Pos.X < OrigWidth
    else
      NewOpSide := Pos.Y < OrigHeight;
    if (not DisableSensCheck) or (OpSide <> NewOpSide) then begin
      DisableSensCheck := False;
      OpSide := NewOpSide;
      if SizeHandle in [twshLeft, twshRight] then begin
        if (Pos.X > OrigWidth-DistanceToSmallerSize) and
           (Pos.X < OrigWidth+DistanceToLargerSize) then
          Pos.X := OrigWidth;
      end
      else begin
        if (Pos.Y > OrigHeight-DistanceToSmallerSize) and
           (Pos.Y < OrigHeight+DistanceToLargerSize) then
          Pos.Y := OrigHeight;
      end;
    end;

    Rect := OrigRect;

    if SizeHandle in [twshLeft, twshRight] then
      Reverse := Pos.X > OrigWidth
    else
      Reverse := Pos.Y > OrigHeight;
    if not Reverse then
      I := 0
    else
      I := NewSizes.Count-1;
    while True do begin
      P := PPoint(NewSizes[I]);
      if SizeHandle in [twshLeft, twshRight] then begin
        if (not Reverse and ((I = NewSizes.Count-1) or (Pos.X >= P^.X))) or
           (Reverse and ((I = 0) or (Pos.X <= P^.X))) then begin
          if I = 0 then
            CurRightX := 0
          else
            CurRightX := P^.X - NCXDiff*2;
          if SizeHandle = twshRight then
            Rect.Right := Rect.Left + P^.X
          else
            Rect.Left := Rect.Right - P^.X;
          Rect.Bottom := Rect.Top + P^.Y;
          DisableSensCheck := not EqualRect(Rect, OrigRect);
          Break;
        end;
      end
      else begin
        if (not Reverse and ((I = NewSizes.Count-1) or (Pos.Y >= P^.Y))) or
           (Reverse and ((I = 0) or (Pos.Y <= P^.Y))) then begin
          if I = NewSizes.Count-1 then
            CurRightX := 0
          else
            CurRightX := P^.X - NCXDiff*2;
          if SizeHandle = twshBottom then
            Rect.Bottom := Rect.Top + P^.Y
          else
            Rect.Top := Rect.Bottom - P^.Y;
          Rect.Right := Rect.Left + P^.X;
          DisableSensCheck := not EqualRect(Rect, OrigRect);
          Break;
        end;
      end;
      if not Reverse then
        Inc(I)
      else
        Dec(I);
    end;
  end;
end;

procedure TCubxCustomToolbar.ResizeTrackAccept;
begin
  inherited;
  FloatingWidth := TCubxToolbarSizeData(FSizeData).CurRightX;
end;

procedure TCubxCustomToolbar.ResizeEnd;
var
  I: Integer;
begin
  inherited;
  if Assigned(FSizeData) then begin
    with TCubxToolbarSizeData(FSizeData) do begin
      { Free each allocated size entry before freeing the list itself. }
      for I := 0 to NewSizes.Count-1 do
        Dispose(PPoint(NewSizes[I]));
      FreeAndNil(NewSizes);
    end;
    FreeAndNil(FSizeData);
  end;
end;

function TCubxCustomToolbar.PPIScale(const Value: Integer): Integer;
begin
  if HandleAllocated then
    Result := CubxScaleDPIForWindow(Value, Handle)
  else
    Result := Value;
end;

function TCubxCustomToolbar.GetShrinkMode: TCubxShrinkMode;
begin
  Result := FShrinkMode;
end;

procedure TCubxCustomToolbar.GetMinShrinkSize(var AMinimumSize: Integer);
var
  I: TCubxItemViewer;
begin
  I := FView.HighestPriorityViewer;
  if Assigned(I) then begin
    if not(CurrentDock.Position in [dpLeft, dpRight]) then
      AMinimumSize := I.BoundsRect.Right - I.BoundsRect.Left
    else
      AMinimumSize := I.BoundsRect.Bottom - I.BoundsRect.Top;
  end;
  if not(CurrentDock.Position in [dpLeft, dpRight]) then
    Inc(AMinimumSize, NonClientWidth)
  else
    Inc(AMinimumSize, NonClientHeight);
  Inc(AMinimumSize, PPIScale(CUBX_TB_CHEVRON_SIZE));
end;

procedure TCubxCustomToolbar.BeginUpdate;
begin
  FView.BeginUpdate;
end;

procedure TCubxCustomToolbar.EndUpdate;
begin
  FView.EndUpdate;
end;

procedure TCubxCustomToolbar.GetTabOrderList(List: TFPList);
var
  CtlList: TList;
  I, J: Integer;
  CtlI, CtlJ: TWinControl;
begin
  inherited;
  { Remove off-edge items and their children from List. }
  CtlList := TList.Create;
  try
    FView.GetOffEdgeControlList(CtlList);
    for I := 0 to CtlList.Count-1 do begin
      CtlI := TWinControl(CtlList[I]);
      J := 0;
      while J < List.Count do begin
        CtlJ := TWinControl(List[J]);
        if (CtlJ = CtlI) or CtlI.ContainsControl(CtlJ) then
          List.Delete(J)
        else
          Inc(J);
      end;
    end;
  finally
    CtlList.Free;
  end;
end;

function TCubxCustomToolbar.IsShortCut(var Message: TWMKey): Boolean;
begin
  Result := False;
  if Assigned(FOnShortCut) then
    FOnShortCut(Message, Result);
  Result := Result or FItem.IsShortCut(Message);
end;

{ TCubxCustomDragObject }

constructor TCubxCustomDragObject.Create(ASourceControl: TControl;
  AItem: TCubxItem);
begin
  inherited Create(ASourceControl);
  FSourceControl := ASourceControl;
  FSourceItem := AItem;
  { NOTE (deferred): the legacy design uses a dedicated customization cursor
    here; the port maps it to the generic drag cursor until it provides
    its own. }
  FDragCursorAccept := crDrag;
  FDragCursorCancel := crNo;
end;

procedure TCubxCustomDragObject.EndDrag(Target: TObject; X, Y: Integer);
begin
  { The legacy design cancels the drag itself when the drop target rejects it.
    LCL's drag manager already clears the drag target and calls
    DragCanceled on the source control when the drop is not accepted, so
    only the relay to the inherited implementation is kept here. }
  inherited;
end;

function TCubxCustomDragObject.GetDragCursor(Accepted: Boolean; X,
  Y: Integer): TCursor;
begin
  if Accepted then
    Result := FDragCursorAccept
  else
    Result := FDragCursorCancel;
end;

{ TCubxSkinDock }

procedure TCubxSkinDock.ChangeScale(M, D: Integer);
begin
  { The legacy design also carries an isDpiChange flag; the port's 2-arg
    ChangeScale keeps the rescaling guard and the anchor prev-size reset. }
  FScaling := True;
  { Reset anchor prev size }
  FPrevSize.cx := 0;
  FPrevSize.cy := 0;
  inherited;
  FScaling := False;
end;

constructor TCubxSkinDock.Create(AOwner: TComponent);
begin
  inherited;
  Color := clNone;
  CubxSkinManager.AddSkinNotification(Self);
  FPrevSize.cx := 0;
  FPrevSize.cy := 0;
end;

destructor TCubxSkinDock.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  inherited;
end;

procedure TCubxSkinDock.DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
  const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawBackground) then
    FOnDrawBackground(Self, ACanvas, ARect, PaintStage, PaintDefault);
end;

procedure TCubxSkinDock.DrawBackground(DC: HDC; const DrawRect: TRect);
var
  ACanvas: TCanvas;
  PaintDefault: Boolean;
begin
  { OnDrawBackground should be used to paint all the toolbars + dock; it is
    used by the status bar and the dockable panel to paint the whole client
    area with custom painting. OnDrawBackground is triggered by the dock
    and by the docked toolbar. }
  if csDestroying in ComponentState then Exit;

  ACanvas := TCanvas.Create;
  try
    ACanvas.Handle := DC;
    { NOTE: the legacy design locks the canvas through a control canvas; LCL
      has no canvas locking, so the port paints directly. }

    PaintDefault := True;
    DoDrawBackground(ACanvas, DrawRect, pstPrePaint, PaintDefault);
    if PaintDefault then begin
      { Paint the bitmap if one is assigned, else the plain dock colour. }
      if UsingBitmap then
        inherited
      else
        if Color = clNone then
          { sknNone path of the legacy design's themed dock painter: fill with
            the button-face colour. }
          CubxFillRect(ACanvas, DrawRect, clBtnFace)
        else begin
          ACanvas.Brush.Color := Color;
          ACanvas.FillRect(DrawRect);
        end;
    end;

    PaintDefault := True;
    DoDrawBackground(ACanvas, DrawRect, pstPostPaint, PaintDefault);
  finally
    ACanvas.Handle := 0;
    ACanvas.Free;
  end;
end;

procedure TCubxSkinDock.DrawNCArea(const DrawToDC: Boolean; const ADC: HDC;
  const Clip: HRGN);
var
  DC: HDC;
  R: TRect;
  ACanvas: TCanvas;
  HighlightC, ShadowC: TColor;
begin
  { Handle bound-lines painting }
  if (BoundLines <> []) and ((csDesigning in ComponentState) or
    HasVisibleToolbars) and not (csDestroying in ComponentState) and
    HandleAllocated then
  begin
    if not DrawToDC then DC := GetWindowDC(Handle)
    else DC := ADC;
    try
      GetWindowRect(Handle, R);
      Types.OffsetRect(R, -R.Left, -R.Top);
      if not DrawToDC then
        CubxSelectNCUpdateRgn(Handle, DC, Clip);

      ACanvas := TCanvas.Create;
      try
        ACanvas.Handle := DC;
        { Paint the bound lines. The legacy design reads the colours through
          the VCL style services; without them the plain system colours
          are used. }
        HighlightC := clBtnHighlight;
        ShadowC := clBtnShadow;
        if blTop in BoundLines then
          CubxDrawLine(ACanvas, R.Left, R.Top, R.Right, R.Top, ShadowC);
        if blLeft in BoundLines then
          CubxDrawLine(ACanvas, R.Left, R.Top, R.Left, R.Bottom, ShadowC);
        if blBottom in BoundLines then
          CubxDrawLine(ACanvas, R.Left, R.Bottom - 1, R.Right, R.Bottom - 1,
            HighlightC);
        if blRight in BoundLines then
          CubxDrawLine(ACanvas, R.Right - 1, R.Top, R.Right - 1, R.Bottom,
            HighlightC);
        { Don't fill the background; it's handled by DrawBackground }
      finally
        ACanvas.Handle := 0;
        ACanvas.Free;
      end;
    finally
      if not DrawToDC then ReleaseDC(Handle, DC);
    end;
  end
  else
    inherited;
end;

procedure TCubxSkinDock.Resize;
var
  I, J: Integer;
  V: TCubxItemViewer;
  R: TRect;
begin
  inherited;

  if FScaling then
    Exit;

  { For anchored and right-aligned items }
  for I := 0 to ToolbarCount - 1 do
    if Toolbars[I] is TCubxSkinToolbar then begin

      TCubxSkinToolbar(Toolbars[I]).RightAlignItems;

      if (ComponentState * [csReading, csLoading, csDestroying] = []) and
        (FPrevSize.cx > 0) and (FPrevSize.cy > 0) then
      begin
        if TCubxSkinToolbar(Toolbars[I]).IsVertical then
          TCubxSkinToolbar(Toolbars[I]).AnchorItems(ClientHeight - FPrevSize.cy)
        else
          TCubxSkinToolbar(Toolbars[I]).AnchorItems(ClientWidth - FPrevSize.cx);
      end;
    end;
  if ComponentState * [csReading, csLoading, csDestroying] = [] then begin
    { Set anchor prev size }
    FPrevSize.cx := ClientWidth;
    FPrevSize.cy := ClientHeight;
  end;

  { Invalidate the dock and the toolbars }
  for J := 0 to ToolbarCount - 1 do begin
    Invalidate;
    if Toolbars[J] is TCubxSkinToolbar then begin
      with TCubxSkinToolbar(Toolbars[J]) do begin
        { Invalidate control items }
        for I := 0 to View.ViewerCount - 1 do begin
          V := View.Viewers[I];
          if V.Show and not IsRectEmpty(V.BoundsRect) and
            not (V.Item is TCubxControlItem) then
            View.Invalidate(V);
        end;
        { Invalidate toolbar }
        Update;
        if HandleAllocated then
          RedrawWindow(Handle, nil, 0, RDW_FRAME or RDW_INVALIDATE or
            RDW_ERASE);
        { Invalidate items }
        for I := 0 to View.ViewerCount - 1 do begin
          V := View.Viewers[I];
          if V.Show and not IsRectEmpty(V.BoundsRect) and
            not (V.Item is TCubxControlItem) then begin
            R := V.BoundsRect;
            { NOTE: the Handle access is guarded. During construction the
              toolbar has no handle yet, and reading .Handle forces
              CreateWnd along the whole parent chain; the topmost dockable
              panel may not have its Parent assigned yet, and LCL's
              CreateWnd raises EInvalidOperation "has no parent window"
              when WndParent=0 for a WS_CHILD control (VCL tolerates it). }
            if HandleAllocated then
              ValidateRect(Handle, @R);
          end;
        end;
      end;
    end;
    { NOTE: the legacy design also redraws tool-window instances here; the
      tool-window class arrives in a later phase. }
  end;
end;

function TCubxSkinDock.UsingBackground: Boolean;
begin
  { UsingBackground is used by the dock and the toolbars to repaint
    themselves. To check whether the dock is using a bitmap, use
    CubxIsDockUsingBitmap instead. }
  Result := True;
end;

function TCubxSkinDock.UsingBitmap: Boolean;
begin
  Result := CubxIsDockUsingBitmap(Self);
end;

procedure TCubxSkinDock.WMEraseBkgnd(var Message: TLMEraseBkgnd);
begin
  DrawBackground(Message.DC, ClientRect);
  Message.Result := 1;
end;

procedure TCubxSkinDock.WMSize(var Message: TLMSize);
begin
  FResizing := True;
  inherited;
  FResizing := False;
end;

procedure TCubxSkinDock.WMSkinChange(var Message: TLMessage);
begin
  Invalidate;
end;

{ TCubxSkinToolbarView }

constructor TCubxSkinToolbarView.Create(AOwner: TComponent;
  AParentView: TCubxView; AParentItem: TCubxItem; AWindow: TWinControl;
  AIsToolbar, ACustomizing, AUsePriorityList: Boolean);
begin
  inherited;
  FMaxSize := -1;
end;

procedure TCubxSkinToolbarView.DoUpdatePositions(var ASize: TPoint);
var
  I, W, H: Integer;
  CalcCanvas: TCanvas;
  DC: HDC;
  CalcDPI: Integer;
begin
  { Find the tallest item size so we can stretch the items vertically
    (if Toolbar.Stretch is true) }
  FTallestItemSize := 0;

  if Assigned(Window) and Window.HandleAllocated and
    (Window.ClientWidth > 0) and (Window.ClientHeight > 0) and
    (ViewerCount > 2) and not IsUpdating then
  begin
    { NOTE: the legacy design measures on a TControlCanvas attached to the
      window; LCL has no control canvas, so the port measures on a
      standalone canvas using the same DPI font-scaling pattern as the
      base view. }
    CalcCanvas := TCanvas.Create;
    try
      DC := GetDC(0);
      CalcCanvas.Handle := DC;
      CalcCanvas.Font.Assign(GetFont);
      CalcDPI := CubxGetMonitorDPI(Window.Handle);
      CalcCanvas.Font.Height :=
        MulDiv(CalcCanvas.Font.Height, CalcDPI, CalcCanvas.Font.PixelsPerInch);
      try
        for I := 0 to ViewerCount - 1 do begin
          W := 0;
          H := 0;
          if Viewers[I].Item.Visible then
            { NOTE: the legacy design measures skin viewers through their
              dedicated InternalCalcSize routine; the skin-item engine is
              not ported yet, so every viewer is measured through the base
              CalcSize. }
            TCubxItemViewerAccess(Viewers[I]).CalcSize(CalcCanvas, W, H);
          if Orientation = tbvoVertical then begin
            if W > FTallestItemSize then FTallestItemSize := W;
          end
          else
            if H > FTallestItemSize then FTallestItemSize := H;
        end;
      finally
        if DC <> 0 then ReleaseDC(0, DC);
      end;
    finally
      CalcCanvas.Free;
    end;
  end;

  inherited DoUpdatePositions(ASize);
end;

procedure TCubxSkinToolbarView.BeginUpdate;
begin
  Inc(FUpdating);
  inherited BeginUpdate;
end;

procedure TCubxSkinToolbarView.EndUpdate;
begin
  Dec(FUpdating);
  inherited EndUpdate;
  if FUpdating = 0 then
    if Assigned(Owner) and (Owner is TCubxSkinToolbar) then
      TCubxSkinToolbar(Owner).RightAlignItems;
end;

function TCubxSkinToolbarView.IsUpdating: Boolean;
begin
  Result := FUpdating > 0;
end;

procedure TCubxSkinToolbarView.SetMaxSize(const Value: Integer);
begin
  if FMaxSize <> Value then begin
    FMaxSize := Value;
    UpdatePositions;
  end;
end;

{ TCubxSkinToolbar }

constructor TCubxSkinToolbar.Create(AOwner: TComponent);
begin
  inherited;
  Color := clNone;

  Items.RegisterNotification(@DoItemNotification);
  FChevronVertical := True;
  FCustomizable := True;
  FDisplayMode := tbdmSelectiveCaption;
  CubxSkinManager.AddSkinNotification(Self);
end;

destructor TCubxSkinToolbar.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  Items.UnregisterNotification(@DoItemNotification);
  inherited;
end;

procedure TCubxSkinToolbar.DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
  const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawBackground) then
    FOnDrawBackground(Self, ACanvas, ARect, PaintStage, PaintDefault);
end;

procedure TCubxSkinToolbar.DoItemClick(Item: TCubxItem; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  // Force the OnClick event: by default it is not executed for items whose
  // style includes tbisClicksTransparent.
  if (Button = mbLeft) and Item.Enabled then
    if tbisClicksTransparent in TCubxItemAccess(Item).ItemStyle then
      if Assigned(Item.OnClick) then
        Item.OnClick(Item);
end;

procedure TCubxSkinToolbar.DoItemNotification(Ancestor: TCubxItem;
  Relayed: Boolean; AAction: TCubxItemChangedAction; Index: Integer;
  Item: TCubxItem);
begin
  if (csDestroying in ComponentState) or (csReading in ComponentState) then Exit;

  if not (tstResizing in FState) and not (tstRightAligning in FState) and
    not IsItemMoving then
  begin
    if Assigned(FOnItemNotification) then
      FOnItemNotification(Self, Ancestor, Relayed, AAction, Index, Item);
    if AAction in [tbicInserted, tbicDeleting, tbicInvalidateAndResize] then
      RightAlignItems;
  end;
end;

procedure TCubxSkinToolbar.Resize;
begin
  FState := FState + [tstResizing];
  inherited;
  RightAlignItems;
  FState := FState - [tstResizing];
end;

procedure TCubxSkinToolbar.AnchorItems(Delta: Integer);
var
  I: Integer;
  SpIV: TCubxSkinItemViewer;
  CI: TCubxControlItem;
  PrevSize: Integer;
begin
  if (Delta = 0) or (tstAnchoring in FState) or not Assigned(CurrentDock) or
    (CurrentDock.Width = 0) or (CurrentDock.Height = 0) or
    not Stretch or (ShrinkMode <> tbsmNone) or IsUpdating then
      Exit;

  FState := FState + [tstAnchoring];
  View.ValidatePositions;
  TCubxSkinToolbarView(View).BeginUpdate;
  try
    // Resize anchored items, do not scale
    for I := 0 to View.ViewerCount - 1 do
      if View.Viewers[I] is TCubxSkinItemViewer then begin
        SpIV := View.Viewers[I] as TCubxSkinItemViewer;
        if SpIV.Item.Anchored then
          if IsVertical then
            SpIV.Item.CustomHeight := SpIV.Item.CustomHeight + Delta
          else
            SpIV.Item.CustomWidth := SpIV.Item.CustomWidth + Delta;
      end
      else begin
        CI := IsAnchoredControlItem(View.Viewers[I].Item);
        if Assigned(CI) then begin
          PrevSize := GetAnchoredPrevSize(CI.Control);
          if PrevSize = 0 then
            { Use the control's current width as the previous size; the
              legacy design keeps this value in Control.Tag. }
            PrevSize := CI.Control.Width;
          PrevSize := PrevSize + Delta;
          SetAnchoredPrevSize(CI.Control, PrevSize);
          CI.Control.Width := PrevSize;
        end;
      end;
    View.UpdatePositions;
  finally
    TCubxSkinToolbarView(View).EndUpdate;
    FState := FState - [tstAnchoring];
  end;
end;

function TCubxSkinToolbar.IsAnchoredControlItem(
  Item: TCubxItem): TCubxControlItem;
var
  CI: TCubxControlItem;
begin
  Result := nil;
  if Assigned(CurrentDock) and (Item is TCubxControlItem) then begin
    CI := Item as TCubxControlItem;
    if Assigned(CI.Control) and
      ((CI.Control.Align = alClient) or (akRight in CI.Control.Anchors)) then
      Result := CI
    else
      Result := nil;
  end;
end;

procedure TCubxSkinToolbar.RightAlignItems;
var
  I, VisibleWidth, RightAlignedWidth: Integer;
  Spacer: TCubxItemViewer;
begin
  if (csDestroying in ComponentState) or (tstRightAligning in FState) or
    not Assigned(CurrentDock) or (Items.Count <= 0) or
    not Stretch or (ShrinkMode <> tbsmNone) or
    ((CurrentDock.Width <= 0) and (CurrentDock.Height <= 0)) or IsUpdating then
      Exit;

  FState := FState + [tstRightAligning];
  View.ValidatePositions;
  TCubxSkinToolbarView(View).BeginUpdate;
  try
    // Find the spacer and the right aligned items
    Spacer := CubxGetRightAlignedItems(View, nil, IsVertical,
      VisibleWidth, RightAlignedWidth);
    if Assigned(Spacer) then begin
      // Resize the spacer. The helper only ever returns a skin viewer
      // (spacer detection tests the skin spacer class), but the cast is
      // needed because CustomWidth/CustomHeight are TCubxSkinCustomItem
      // members while the helper returns the base viewer type.
      if Spacer is TCubxSkinItemViewer then begin
        if IsVertical then begin
          I := CurrentDock.Height - GetRightAlignMargin -
            (VisibleWidth - (Spacer.BoundsRect.Bottom -
            Spacer.BoundsRect.Top));
          if I < 0 then
            I := 0;
          TCubxSkinItemViewer(Spacer).Item.CustomHeight := I;
        end
        else begin
          I := CurrentDock.Width - GetRightAlignMargin -
            (VisibleWidth - (Spacer.BoundsRect.Right -
            Spacer.BoundsRect.Left));
          if I < 0 then
            I := 0;
          TCubxSkinItemViewer(Spacer).Item.CustomWidth := I;
        end;
      end;
    end;
//    View.UpdatePositions; // not needed
  finally
    TCubxSkinToolbarView(View).EndUpdate;
    FState := FState - [tstRightAligning];
  end;
end;

function TCubxSkinToolbar.GetAnchoredPrevSize(Control: TControl): Integer;
{ LCL's TControl has no Tag field, so the previous size of the anchored
  controls is kept in the FAnchoredSizes table instead (rule 35). }
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(FAnchoredSizes) do
    if FAnchoredSizes[I].Control = Control then begin
      Result := FAnchoredSizes[I].PrevSize;
      Break;
    end;
end;

procedure TCubxSkinToolbar.SetAnchoredPrevSize(Control: TControl;
  PrevSize: Integer);
var
  I: Integer;
begin
  for I := 0 to High(FAnchoredSizes) do
    if FAnchoredSizes[I].Control = Control then begin
      FAnchoredSizes[I].PrevSize := PrevSize;
      Exit;
    end;
  SetLength(FAnchoredSizes, Length(FAnchoredSizes) + 1);
  I := High(FAnchoredSizes);
  FAnchoredSizes[I].Control := Control;
  FAnchoredSizes[I].PrevSize := PrevSize;
end;

function TCubxSkinToolbar.GetFloatingBorderSize: TPoint;
begin
  // Same for the legacy design's toolbar and toolwindow classes (legacy design note)
  Result := inherited GetFloatingBorderSize;
  { NOTE (skin engine): the legacy design adds the skin's
    FloatingWindowBorderSize for sknSkin and the themed small-frame sizes
    for sknDelphiStyle; the base implementation already returns the
    SM_CX/CYDLGFRAME system metrics, which is exactly the legacy design's
    sknNone branch, so the inherited result is correct for now. }
end;

function TCubxSkinToolbar.GetRightAlignMargin: Integer;
begin
  if IsVertical then
    Result := NonClientHeight
  else
    Result := NonClientWidth;
end;

function TCubxSkinToolbar.GetViewClass: TCubxToolbarViewClass;
begin
  Result := TCubxSkinToolbarView;
end;

function TCubxSkinToolbar.GetItemsTextColor(State: TCubxSkinStatesType): TColor;
begin
  { The legacy design asks the skin manager for the menu-bar/toolbar item text
    colour (CurrentSkin.GetTextColor). Until the skin engine is ported, use
    the plain disabled/normal system colours. }
  if State = sknsDisabled then
    Result := clGrayText
  else
    Result := clBtnText;
end;

{ Pass 2: the skin chevron / floating-parent classes live in
  CubxToolWindow.pas (its interface uses this unit; rule 34 - the bodies
  below are the only cross-references, kept in the implementation). }

function TCubxSkinToolbar.GetChevronItemClass: TCubxChevronItemClass;
begin
  Result := TCubxSkinChevronItem;
end;

function TCubxSkinToolbar.GetFloatingWindowParentClass: TCubxFloatingWindowParentClass;
begin
  Result := TCubxSkinFloatingWindowParent;
end;

procedure TCubxSkinToolbar.CMTextChanged(var Message: TLMessage);
begin
  inherited;
  { The legacy design also redraws the floating window's close button here;
    the inherited base handler already syncs the parent's caption. }
  if Parent is TCubxSkinFloatingWindowParent then
    TCubxSkinFloatingWindowParent(Parent).RedrawCloseButton;
end;

procedure TCubxSkinToolbar.CMHintShow(var Message: TCMHintShow);
{ Dispatches the message to the item viewer; the viewer refills the
  hint info and paints the stock hint bitmap. }
begin
  with Message.HintInfo^ do begin
    HintStr := '';
    if Assigned(View.Selected) then begin
      CursorRect := View.Selected.BoundsRect;
      HintStr := View.Selected.GetHintText;
      View.Selected.Dispatch(Message);
    end;
  end;
end;

function TCubxSkinToolbar.IsVertical: Boolean;
begin
  Result := CubxIsVerticalToolbar(Self);
end;

procedure TCubxSkinToolbar.InternalDrawBackground(ACanvas: TCanvas; ARect: TRect;
  PaintOnNCArea: Boolean; PaintBorders: Boolean);
var
  R: TRect;
  PaintDefault, DrawSkinBody: Boolean;
begin
  { The legacy design is a one-liner that delegates to the shared window
    painter, which switches on the skin type; this port gives each class
    its own copy of that body. }
  DrawSkinBody := True;
  if Docked then begin
    // Draw the dock background
    R := CurrentDock.ClientRect;
    OffsetRect(R, -Left, -Top);
    if not PaintOnNCArea then begin
      // Called by WMEraseBkgnd: map R from the toolbar canvas to the dock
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
    // Floating toolbars paint their own background when no skin is active
    if CubxSkinManager.GetSkinType(Self) <> sknSkin then begin
      if Color = clNone then
        ACanvas.Brush.Color := clBtnFace
      else
        ACanvas.Brush.Color := Color;
      ACanvas.FillRect(ARect);
    end;
  end
  else begin
    // Draw the parent background if the toolbar is neither docked nor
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
    port gives each class its own InternalDrawBackground, and the
    tool-window's post-paint dispatch lives in its own copy (see
    CubxToolWindow.pas), so no cross-class dispatch is needed here. }
end;

procedure TCubxSkinToolbar.DrawNCArea(const DrawToDC: Boolean;
  const ADC: HDC; const Clip: HRGN);
// Same as TCubxSkinCustomToolWindow.DrawNCArea (the legacy design carries the same
// note for its toolwindow class's DrawNCArea).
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
      InflateRect(ExcludeR, -CurrentDock.DockedBorderSize, -CurrentDock.DockedBorderSize);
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

{ TCubxSkinToolbar message handlers, item wrappers and background erase }

procedure TCubxSkinToolbar.CMControlChange(var Message: TCMControlChange);
begin
  // When a control is dropped onto the toolbar a TCubxControlItem is
  // created by TCubxSkinToolbar.CreateWrapper; unfortunately it is created
  // with Self.Owner instead of the Form (Owner.Owner for CompoundToolbars
  // like the tab toolbar or status toolbar).
  if CompoundToolbar and Message.Inserting and
    not (csLoading in ComponentState) and
    not (csUpdating in ComponentState) then
    CreateWrapper(Items.Count, Message.Control)
  else
    inherited;
end;

function TCubxSkinToolbar.CreateWrapper(Index: Integer; Ctl: TControl): TCubxControlItem;
// CreateWrapper is used only when CompoundToolbar is true; otherwise the
// wrapper is created by the standard item notification path.
var
  I: Integer;
  S: String;
  C: TComponent;
  OwnerItems: TCubxItem;
begin
  Result := nil;
  if CubxFindControlItem(Items, Ctl, True) <> nil then Exit;

  C := Owner.Owner;  // The Form
  Result := TCubxControlItem.Create(C);
  Result.Control := Ctl;
  if (csDesigning in ComponentState) and Assigned(C) then begin
    { Needs a name for compatibility with form inheritance }
    I := 1;
    while True do begin
      S := Format('CubxControlItem%d', [I]);
      if C.FindComponent(S) = nil then
        Break;
      Inc(I);
    end;
    Result.Name := S;
  end;

  if CompoundToolbar then begin
    { The legacy design asks the owner component for its ITBItems interface;
      the port equivalent is CubxGetItems, which returns nil when the owner
      does not host an item collection. }
    OwnerItems := CubxGetItems(Owner);
    if Assigned(OwnerItems) then begin
      if Index > OwnerItems.Count then
        Index := 0;
      OwnerItems.Insert(Index, Result);
    end;
  end
  else
    Items.Insert(Index, Result);
end;

procedure TCubxSkinToolbar.CMMouseleave(var Message: TLMessage);
begin
  inherited;
  if IsCustomizing and FCustomizable then begin
    // Clear the last DropMark
    InvalidateRect(Handle, @FLastDropMark, True);
  end;
end;

procedure TCubxSkinToolbar.WMSkinChange(var Message: TLMessage);
begin
  if HandleAllocated and not Floating then
    RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or
      RDW_ALLCHILDREN or RDW_FRAME);
end;

procedure TCubxSkinToolbar.WMEraseBkgnd(var Message: TLMEraseBkgnd);
// Same as TCubxSkinCustomToolWindow.WMEraseBkgnd (legacy design note)
var
  ACanvas: TCanvas;
  R: TRect;
begin
  Message.Result := 1;
  if csDestroying in ComponentState then Exit;

  // The legacy design discards the erase while the toolbar is double buffered
  // or when painting to a memory bitmap; this port does not double-buffer
  // the toolbar background (rule 35), so the background is always erased.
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

procedure TCubxSkinToolbar.WMSize(var Message: TLMSize);
var
  I: Integer;
  V: TCubxItemViewer;
  R: TRect;
begin
  inherited;
  // Assume a background is in use: invalidate the viewers while resizing
  // (ported from TBX)
  if not (csLoading in ComponentState) and Docked and
    (CurrentDock is TCubxSkinDock) and
    not TCubxSkinDock(CurrentDock).FResizing then
  begin
    for I := 0 to View.ViewerCount - 1 do begin
      V := View.Viewers[I];
      if V.Show and not IsRectEmpty(V.BoundsRect) and
        not (V.Item is TCubxControlItem) then
        View.Invalidate(V);
    end;
    Update;
    InvalidateRect(Handle, nil, True);
    for I := 0 to View.ViewerCount - 1 do begin
      V := View.Viewers[I];
      if V.Show and not IsRectEmpty(V.BoundsRect) and
        not (V.Item is TCubxControlItem) then begin
        R := V.BoundsRect;
        ValidateRect(Handle, @R);
      end;
    end;
  end;
end;

{ TCubxSkinToolbar customizing, display mode and update counters }

procedure TCubxSkinToolbar.SetCustomizable(const Value: Boolean);
begin
  if FCustomizable <> Value then begin
    if FMenuBar then
      FCustomizable := False
    else
      FCustomizable := Value;
  end;
end;

procedure TCubxSkinToolbar.SetDisplayMode(const Value: TCubxToolbarDisplayMode);
begin
  if FDisplayMode <> Value then begin
    FDisplayMode := Value;
    if Value = tbdmImageAboveCaption then
      Options := Options + [tboImageAboveCaption, tboSameWidth]
    else
      Options := Options - [tboImageAboveCaption, tboSameWidth];
    View.UpdatePositions;
  end;
end;

function TCubxSkinToolbar.GetMaxSize: Integer;
begin
  if Assigned(View) then
    Result := TCubxSkinToolbarView(View).MaxSize
  else
    Result := -1;
end;

procedure TCubxSkinToolbar.SetMaxSize(const Value: Integer);
begin
  if Assigned(View) then
    TCubxSkinToolbarView(View).MaxSize := Value;
end;

procedure TCubxSkinToolbar.SetMenuBar(const Value: Boolean);
begin
  inherited SetMenuBar(Value);
  // A menu bar cannot be customized (legacy design behavior)
  FCustomizable := not FMenuBar;
end;

procedure TCubxSkinToolbar.BeginUpdate;
begin
  TCubxSkinToolbarView(View).BeginUpdate;
end;

procedure TCubxSkinToolbar.EndUpdate;
begin
  TCubxSkinToolbarView(View).EndUpdate;
end;

function TCubxSkinToolbar.IsUpdating: Boolean;
begin
  Result := TCubxSkinToolbarView(View).IsUpdating;
end;

procedure TCubxSkinToolbar.BeginCustomize;
begin
  Inc(FCustomizingCount);
end;

procedure TCubxSkinToolbar.EndCustomize;
begin
  Dec(FCustomizingCount);
  if FCustomizingCount < 0 then FCustomizingCount := 0;
end;

function TCubxSkinToolbar.IsCustomizing: Boolean;
begin
  Result := FCustomizingCount > 0;
end;

procedure TCubxSkinToolbar.BeginItemMove;
begin
  Inc(FItemMovingCount);
end;

procedure TCubxSkinToolbar.EndItemMove;
begin
  Dec(FItemMovingCount);
  if FItemMovingCount < 0 then FItemMovingCount := 0;
end;

function TCubxSkinToolbar.IsItemMoving: Boolean;
begin
  Result := FItemMovingCount > 0;
end;

{ TCubxSkinToolbar mouse handling and customize dragging }

function TCubxSkinToolbar.CanDragCustomize(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer): Boolean;
var
  IV: TCubxItemViewer;
begin
  Result := False;
  FBeginDragIV := nil;

  if not (csDesigning in ComponentState) and IsCustomizing then begin
    Result := True;
    if FCustomizable then begin
      IV := CubxGetItemViewerFromPoint(Items, View, CubxPoint(X, Y));
      if Assigned(IV) and Assigned(IV.Item) and
        not (IV.Item is TCubxChevronItem) then begin
        FBeginDragIV := IV;
        BeginDrag(True);
      end;
    end;
  end;
end;

function TCubxSkinToolbar.CanItemClick(Item: TCubxItem; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer): Boolean;
begin
  Result := True;
end;

procedure TCubxSkinToolbar.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  // Send MouseMove to the selected skin item viewer (the legacy design notes
  // its base engine only calls MouseMove when the modal handler is
  // active; the tab close button needs this on the toolbar). Selection
  // and hint handling are already covered by the inherited
  // TCubxCustomToolbar.MouseMove.
  if View.Selected is TCubxSkinItemViewer then
    TCubxSkinItemViewer(View.Selected).InternalMouseMove(Shift, X, Y);
end;

procedure TCubxSkinToolbar.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
var
  OldParent: TWinControl;
  CurrentPos, OldPos: TPoint;
  Item: TCubxItem;
begin
  if not (csDesigning in ComponentState) and
    not CanDragCustomize(Button, Shift, X, Y) then begin
    OldParent := Parent;
    OldPos := ClientToScreen(CubxPoint(Left, Top));
    if Assigned(View.Selected) then
      Item := View.Selected.Item
    else
      Item := nil;

    { A menu bar has a wide empty client area; clicking that empty area
      must not start a move (the grip handle remains the drag target). }
    if CanItemClick(Item, Button, Shift, X, Y) and
      not (FMenuBar and (Item = nil)) then
      inherited;

    // Check if the Parent was changed due to the toolbar moving between
    // docks
    if (Parent = OldParent) and Assigned(View.Selected) then begin
      // Check if the toolbar was moved across the screen
      CurrentPos := ClientToScreen(CubxPoint(Left, Top));
      if (CurrentPos.X = OldPos.X) and (CurrentPos.Y = OldPos.Y) then
        // Extra click processing
        DoItemClick(View.Selected.Item, Button, Shift, X, Y);
    end;
  end;
end;

procedure TCubxSkinToolbar.DoStartDrag(var DragObject: TDragObject);
begin
  if IsCustomizing and FCustomizable and Assigned(FBeginDragIV) and
    Assigned(FBeginDragIV.Item) then begin
    // TCubxItemDragObject descends from TCubxCustomDragObject (a
    // TDragObjectEx descendant), so the LCL drag manager destroys it when
    // the drag operation completes.
    DragObject := TCubxItemDragObject.Create(Self, FBeginDragIV.Item);
    inherited DoStartDrag(DragObject);
  end;
end;

procedure TCubxSkinToolbar.DragOver(Source: TObject; X: Integer; Y: Integer;
  State: TDragState; var Accept: Boolean);
var
  DestIV: TCubxItemViewer;
  DestPos: Integer;
  DropMark: TRect;
begin
  inherited DragOver(Source, X, Y, State, Accept);

  if IsCustomizing and FCustomizable then begin
    Accept := True;
    CubxGetDropPosItemViewer(Items, View, CubxPoint(X, Y), DestIV, DestPos,
      DropMark);
    if not EqualRect(DropMark, FLastDropMark) then begin
      // Clear the last DropMark
      InvalidateRect(Handle, @FLastDropMark, True);
      // Draw the new DropMark
      CubxDrawDropMark(Canvas, DropMark);
      FLastDropMark := DropMark;
    end;
  end;
end;

procedure TCubxSkinToolbar.DragDrop(Source: TObject; X: Integer; Y: Integer);
var
  D: TCubxItemDragObject;
  DestIV: TCubxItemViewer;
  OrigItem: TCubxItem;
  OrigParent: TCubxItem;
  OrigPos, DestPos: Integer;
  DropMark: TRect;
begin
  if Assigned(Source) and (Source is TCubxItemDragObject) then begin
    D := Source as TCubxItemDragObject;
    OrigItem := D.SouceItem;  // Property spelling keeps the legacy design typo
    // The port's Remove nils the item's Parent, so capture the original
    // parent before removing (the legacy design relies on Parent after Remove).
    OrigParent := OrigItem.Parent;
    OrigPos := OrigParent.IndexOf(OrigItem);

    // Get the destination item position
    if X < 0 then X := 0;
    if Y < 0 then Y := 0;
    CubxGetDropPosItemViewer(Items, View, CubxPoint(X, Y), DestIV, DestPos,
      DropMark);
    if OrigParent = Items then begin
      if DestPos > OrigPos then
        Dec(DestPos);
      if OrigPos = DestPos then begin
        // Clear the last DropMark
        InvalidateRect(Handle, @FLastDropMark, True);
        Exit;
      end;
    end;

    if Assigned(DestIV) and (DestPos < 0) then Exit;

    // Insert the dragging item into the destination toolbar
    OrigParent.Remove(OrigItem);
    try
      if Assigned(DestIV) then
        Items.Insert(DestPos, OrigItem)
      else
        Items.Add(OrigItem);

      if OrigItem is TCubxControlItem then
        if D.SourceControl <> Self then
          TCubxControlItem(OrigItem).Control.Parent := Self;

      OrigItem.Visible := True;
      FLastDropMark := CubxRect(0, 0, 0, 0);
    except
      OrigParent.Insert(OrigPos, OrigItem);
    end;
  end;

  inherited;
end;

{ TCubxSkinToolbar scaling and position persistence }

procedure TCubxSkinToolbar.ChangeScale(M, D: Integer);
var
  I, W, H: Integer;
  T: TCubxSkinCustomItem;
  CI: TCubxControlItem;
  PrevSize: Integer;
begin
  BeginUpdate;
  try
    inherited;
  finally
    EndUpdate;
  end;

  // Scale CustomWidth/CustomHeight
  for I := 0 to Items.Count - 1 do
    if Items[I] is TCubxSkinCustomItem then begin
      T := TCubxSkinCustomItem(Items[I]);
      if T.CustomWidth > -1 then
        W := MulDiv(T.CustomWidth, M, D)
      else
        W := -1;
      if T.CustomHeight > -1 then
        H := MulDiv(T.CustomHeight, M, D)
      else
        H := -1;
      if IsVertical then begin
        if (T is TCubxSkinRightAlignSpacerItem) and (H < 0) then
          H := 0;
        if (T is TCubxSkinRightAlignSpacerItem) or (T.Anchored) or
          (T.CustomHeight > -1) then
          T.CustomHeight := H;
        T.CustomWidth := W;
      end
      else begin
        if (T is TCubxSkinRightAlignSpacerItem) and (W < 0) then
          W := 0;
        if (T is TCubxSkinRightAlignSpacerItem) or (T.Anchored) or
          (T.CustomWidth > -1) then
          T.CustomWidth := W;
        T.CustomHeight := H;
      end;
    end;

  // Scale the previous size of anchored control items (the legacy design keeps
  // it in Control.Tag; this port uses the FAnchoredSizes table)
  for I := 0 to Items.Count - 1 do begin
    CI := IsAnchoredControlItem(Items[I]);
    if Assigned(CI) then begin
      PrevSize := GetAnchoredPrevSize(CI.Control);
      if PrevSize <> 0 then
        SetAnchoredPrevSize(CI.Control, MulDiv(PrevSize, M, D));
    end;
  end;

  // Scale DockPos; when changing to a lower DPI, reposition counting the
  // toolbars docked on the left side. Note: the legacy design leaves I
  // uninitialized when the dock holds no toolbars; kept faithful here.
  if D > M then begin
    if Assigned(CurrentDock) then begin
      for I := 0 to CurrentDock.ToolbarCount - 1 do
        if CurrentDock.Toolbars[I] = Self then
          Break;
      DockPos := MulDiv(DockPos, M, D) - MulDiv(I * 14, M, D);
    end;
  end
  else
    DockPos := MulDiv(DockPos, M, D);

  // Scale MaxSize
  if MaxSize > -1 then begin
    HandleNeeded;  // The legacy design notes this is needed when starting on a
                   // high-DPI monitor
    MaxSize := MulDiv(MaxSize, M, D);
  end;

  // Needed for vertical stretched items
  View.InvalidatePositions;
end;

procedure TCubxSkinToolbar.ReadPositionData(const Data: TCubxReadPositionData);
var
  DPI: Integer;
  ScaleDPI: Integer;
  P: TPoint;
begin
  inherited;
  with Data do begin
    // The legacy design scales from the DPI stored with the position data to
    // the window's current DPI (CurrentPPI); the port uses
    // CubxGetControlDPI.
    ScaleDPI := CubxGetControlDPI(Self);
    // Read DisplayMode
    DisplayMode := TCubxToolbarDisplayMode(ReadIntProc(Name, rvDisplayMode,
      0, ExtraData));
    // Read the saved DPI and scale the position
    DPI := ReadIntProc(Name, rvDPI, 96, ExtraData);
    DockPos := MulDiv(ReadIntProc(Name, rvDockPos, DockPos, ExtraData),
      ScaleDPI, DPI);
    // Floating position (the legacy design note about the base engine
    // resetting FloatingPosition after ReadPositionData is not ported)
    P.X := MulDiv(ReadIntProc(Name, rvFloatLeft, 0, ExtraData), ScaleDPI,
      DPI);
    P.Y := MulDiv(ReadIntProc(Name, rvFloatTop, 0, ExtraData), ScaleDPI,
      DPI);
    FloatingPosition := P;
    FloatingWidth := MulDiv(ReadIntProc(Name, rvFloatRightX, 0, ExtraData),
      ScaleDPI, DPI);
  end;
end;

procedure TCubxSkinToolbar.WritePositionData(const Data: TCubxWritePositionData);
begin
  inherited;
  with Data do begin
    // Save DisplayMode
    WriteIntProc(Name, rvDisplayMode, Integer(DisplayMode), ExtraData);
    // Save the current DPI
    WriteIntProc(Name, rvDPI, CubxGetControlDPI(Self), ExtraData);
  end;
end;

{ TCubxSkinCustomContainer }

{ Forces a background repaint of a control, optionally invalidating its
  children (anchored children reposition themselves on resize, and the
  dock/toolbar families paint themselves). }
procedure CubxInvalidateSkinControl(AControl: TWinControl;
  InvalidateChildren: Boolean);
var
  I: Integer;
  ChildW: TWinControl;
begin
  { Invalidate will not fire WM_ERASEBKGND, because csOpaque is setted }
  if Assigned(AControl) and not (csDestroying in AControl.ComponentState)
    and AControl.HandleAllocated then
  begin
    if InvalidateChildren then begin
      RedrawWindow(AControl.Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE);
      { Only invalidate skin controls }
      for I := 0 to AControl.ControlCount - 1 do
        if AControl.Controls[I] is TWinControl then begin
          ChildW := TWinControl(AControl.Controls[I]);
          if not (csDestroying in ChildW.ComponentState)
            and ChildW.HandleAllocated then
          begin
            if (ChildW.Anchors = [akLeft, akTop, akRight, akBottom])
              or (ChildW.Anchors = [akLeft, akTop, akRight])
              or (ChildW.Anchors = [akLeft, akTop, akBottom])
              or (ChildW.Anchors = [akLeft, akRight, akBottom])
              or (ChildW.Anchors = [akTop, akRight, akBottom]) then
              Continue;
            if (ChildW is TCubxSkinCustomContainer)
              and (csParentBackground in ChildW.ControlStyle) then
              RedrawWindow(ChildW.Handle, nil, 0,
                RDW_ERASE or RDW_INVALIDATE or RDW_ALLCHILDREN)
            else
              if not (ChildW is TCubxSkinDock)
                and not (ChildW is TCubxSkinToolbar) then
                RedrawWindow(ChildW.Handle, nil, 0,
                  RDW_ERASE or RDW_INVALIDATE);
          end;
        end;
    end
    else
      RedrawWindow(AControl.Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE);
  end;
end;

constructor TCubxSkinCustomContainer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csAcceptsControls, csOpaque]
    - [csParentBackground];
  Color := clNone;
  ParentColor := False;
  CubxSkinManager.AddSkinNotification(Self);
  FBorders := True;
  DoubleBuffered := True;
end;

procedure TCubxSkinCustomContainer.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if not (csDesigning in ComponentState) then begin
    { Disable complete redraws when size changes. CS_HREDRAW and CS_VREDRAW
      cause flicker and are not necessary for this control at run time;
      invalidate in WMWindowPosChanged instead. }
    Params.Style := Params.Style or WS_CLIPCHILDREN;
    with Params.WindowClass do
      Style := Style and not (CS_HREDRAW or CS_VREDRAW);
    { NOTE: the legacy design carries a commented-out WS_EX_COMPOSITED block
      (extended-style double buffering); it was never enabled because VCL
      Style scroll hooks mispaint child controls. }
  end;
end;

destructor TCubxSkinCustomContainer.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  inherited;
end;

procedure TCubxSkinCustomContainer.CMColorChanged(var Message: TLMessage);
begin
  { NOTE: LCL has no inherited CMColorChanged handler, so there is nothing
    to inherit (the legacy design calls inherited). }
  InvalidateBackground(False);
end;

procedure TCubxSkinCustomContainer.CMFontChanged(var Message: TLMessage);
begin
  { NOTE: as above, LCL has no inherited CMFontChanged handler. }
  InvalidateBackground(False);
end;

procedure TCubxSkinCustomContainer.CMTextChanged(var Message: TLMessage);
begin
  inherited;
  InvalidateBackground(False);
  Realign;
end;

procedure TCubxSkinCustomContainer.DoDrawBackground(ACanvas: TCanvas;
  ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawBackground) then
    FOnDrawBackground(Self, ACanvas, ARect, PaintStage, PaintDefault);
end;

procedure TCubxSkinCustomContainer.DrawBackground(ACanvas: TCanvas;
  ARect: TRect);
begin
  { The legacy design leaves this empty: descendants paint via OnDrawBackground. }
end;

procedure TCubxSkinCustomContainer.SetBorders(const Value: Boolean);
begin
  if FBorders <> Value then begin
    FBorders := Value;
    Realign;
    InvalidateBackground;
  end;
end;

procedure TCubxSkinCustomContainer.InvalidateBackground(
  InvalidateChildren: Boolean);
begin
  { Force background repaint: calling Invalidate doesn't repaint children
    controls, and it will not fire WM_ERASEBKGND because csOpaque is setted }
  if FIsResizing then
    CubxInvalidateSkinControl(Self, InvalidateChildren)
  else
    if not (csDestroying in ComponentState) and HandleAllocated then
      if InvalidateChildren then
        RedrawWindow(Handle, nil, 0,
          RDW_ERASE or RDW_INVALIDATE or RDW_ALLCHILDREN or RDW_FRAME)
      else
        RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or RDW_FRAME);
end;

procedure TCubxSkinCustomContainer.WMEraseBkgnd(var Message: TLMEraseBkgnd);
var
  R: TRect;
  ACanvas: TCanvas;
  PaintDefault: Boolean;
  SaveIndex: Integer;
begin
  Message.Result := 1;
  { NOTE: the legacy design guards against VCL Styles painting into a memory DC
    (DoubleBuffered + wParam<>lParam, then a GetWindowOrgEx check) and has a
    TStyleManager.Enabled branch that fills the glass/parent background; LCL
    has no VCL Styles, so both are dropped. }
  R := ClientRect;
  ACanvas := TCanvas.Create;
  ACanvas.Handle := Message.DC;
  SaveIndex := SaveDC(Message.DC);
  try
    ACanvas.Lock;
    if Color = clNone then
      { NOTE: the legacy design fills with the style services' system color;
        the port uses the plain Win32 system color. }
      CubxFillRect(ACanvas, R, TColor(GetSysColor(COLOR_BTNFACE)))
    else
      CubxFillRect(ACanvas, R, Color);
    { NOTE: the legacy design resets the canvas font after the (dropped)
      parent-background painting because that Win32 API destroys it; a
      plain fill cannot damage the font. }
    PaintDefault := True;
    DoDrawBackground(ACanvas, R, pstPrePaint, PaintDefault);
    if PaintDefault then
      DrawBackground(ACanvas, R);
    PaintDefault := True;
    DoDrawBackground(ACanvas, R, pstPostPaint, PaintDefault);
  finally
    ACanvas.Unlock;
    ACanvas.Handle := 0;
    ACanvas.Free;
    RestoreDC(Message.DC, SaveIndex);
  end;
end;

procedure TCubxSkinCustomContainer.WMSkinChange(var Message: TLMessage);
begin
  InvalidateBackground(True);
end;

procedure TCubxSkinCustomContainer.WMWindowPosChanged(
  var Message: TLMWindowPosChanged);
begin
  { Run the inherited LCL handler first (bounds realization). }
  inherited;
  FIsResizing := True;
  try
    InvalidateBackground(True);
  finally
    FIsResizing := False;
  end;
  if (Message.WindowPos^.flags and SWP_NOSIZE) = 0 then begin
    Realign;
    Update;
  end;
end;

{ TCubxSkinCompoundItemsControl }

constructor TCubxSkinCompoundItemsControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Color := clBtnFace;
  ParentColor := False;

  FDock := GetDockClass.Create(Self);
  FDock.Parent := Self;
  FDock.OnRequestDock := @DockRequestDock;

  FToolbar := GetToolbarClass.Create(Self);
  FToolbar.CompoundToolbar := True;
  FToolbar.Parent := FDock;
  FToolbar.CurrentDock := FDock;
  FToolbar.Name := Name + 'Toolbar';
  FToolbar.Customizable := False;
  FToolbar.BorderStyle := bsNone;
  FToolbar.DockMode := dmCannotFloatOrChangeDocks;
  FToolbar.DragHandleStyle := dhNone;
  FToolbar.Stretch := True;
  FToolbar.ShrinkMode := tbsmNone;
  FToolbar.ShowCaption := False;
end;

destructor TCubxSkinCompoundItemsControl.Destroy;
begin
  FToolbar.Free;
  FDock.Free;
  inherited;
end;

procedure TCubxSkinCompoundItemsControl.Loaded;
var
  I: Integer;
  C: TControl;
  DesignerRootItem: TCubxItem;
begin
  inherited;
  { The parent of TCubxControlItem.Control should be the toolbar, not Self
    (as set in GetChildren for LFM streaming). }
  DesignerRootItem := GetItems;
  for I := 0 to DesignerRootItem.Count - 1 do
    if DesignerRootItem[I] is TCubxControlItem then begin
      C := TCubxControlItem(DesignerRootItem[I]).Control;
      if Assigned(C) and (C.Parent <> FToolbar) then
        C.Parent := FToolbar;
    end;
end;

procedure TCubxSkinCompoundItemsControl.DockRequestDock(Sender: TObject;
  Bar: TCubxCustomDockableWindow; var Accept: Boolean);
begin
  if Assigned(FToolbar) then Accept := Bar = FToolbar;
end;

procedure TCubxSkinCompoundItemsControl.GetChildren(Proc: TGetChildProc;
  Root: TComponent);
var
  I: Integer;
  C: TControl;
  DesignerRootItem: TCubxItem;
begin
  { Needed to fake the streaming system because the owner of the items is
    the Form and not the Toolbar nor Self, but the parent must be the
    Toolbar. GetChildren passes the children components of Self to the
    streaming system; the controls of the TCubxControlItems need the same
    treatment. }
  DesignerRootItem := GetItems;
  TCubxItemAccess(DesignerRootItem).GetChildren(Proc, Root);
  for I := 0 to DesignerRootItem.Count - 1 do
    if DesignerRootItem[I] is TCubxControlItem then begin
      C := TCubxControlItem(DesignerRootItem[I]).Control;
      if Assigned(C) then
        if CubxFindControl(Self, C) = -1 then Proc(C);
    end;
  inherited;
end;

function TCubxSkinCompoundItemsControl.GetItems: TCubxItem;
begin
  Result := FToolbar.Items;
end;

function TCubxSkinCompoundItemsControl.GetRootItems: TCubxRootItem;
begin
  Result := FToolbar.Items;
end;

function TCubxSkinCompoundItemsControl.GetDockClass: TCubxSkinDockClass;
begin
  Result := TCubxSkinDock;
end;

function TCubxSkinCompoundItemsControl.GetToolbarClass
  : TCubxSkinToolbarClass;
begin
  Result := TCubxSkinToolbar;
end;

function TCubxSkinCompoundItemsControl.GetView: TCubxSkinToolbarView;
begin
  Result := FToolbar.View as TCubxSkinToolbarView;
end;

function TCubxSkinCompoundItemsControl.GetImages: TCustomImageList;
begin
  if Assigned(FToolbar) then
    Result := FToolbar.Images
  else
    Result := nil;
end;

procedure TCubxSkinCompoundItemsControl.SetImages(
  const Value: TCustomImageList);
begin
  if Assigned(FToolbar) then FToolbar.Images := Value;
end;

procedure TCubxSkinCompoundItemsControl.SetName(
  const Value: TComponentName);
begin
  inherited;
  { NOTE: the legacy design guards with Name = Value after the inherited call;
    after a successful rename Name always equals Value, so this mirrors the
    legacy design (the guard only skips the sync if the rename was rejected). }
  if Name = Value then
    if Assigned(FToolbar) then
      FToolbar.Name := Name + 'Toolbar';
end;

{ TCubxSkinCompoundBar }

constructor TCubxSkinCompoundBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Height := FDock.Height;
  FDock.OnDrawBackground := @DrawDockBackground;
  FDock.OnResize := @DockResize;
  FToolbar.OnDrawBackground := @DrawToolbarBackground;
end;

procedure TCubxSkinCompoundBar.DockResize(Sender: TObject);
begin
  if Assigned(FDock) then
    if Height <> FDock.Height then
      Height := FDock.Height;
end;

procedure TCubxSkinCompoundBar.DoDrawDockBackground(ACanvas: TCanvas;
  ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawDockBackground) then
    FOnDrawDockBackground(Self, ACanvas, ARect, PaintStage, PaintDefault);
end;

procedure TCubxSkinCompoundBar.DrawDockBackground(Sender: TObject;
  ACanvas: TCanvas; ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
var
  InternalPaintDefault: Boolean;
begin
  if PaintStage = pstPrePaint then begin
    { OnDrawBackground is triggered by the dock and by the docked toolbar.
      The docked toolbar only triggers it when the dock paints a themed
      background; the port has no theme engine (the themed branches are
      dropped), so this handler drives the shared background painting. }
    ACanvas.Brush.Color := clBtnFace;
    InternalPaintDefault := True;
    DoDrawDockBackground(ACanvas, ARect, pstPrePaint, InternalPaintDefault);
    PaintDefault := InternalPaintDefault;
    InternalPaintDefault := True;
    DoDrawDockBackground(ACanvas, ARect, pstPostPaint, InternalPaintDefault);
  end;
end;

procedure TCubxSkinCompoundBar.DrawToolbarBackground(Sender: TObject;
  ACanvas: TCanvas; ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  { Let the background be painted by the dock }
  if PaintStage = pstPrePaint then
    PaintDefault := False;
end;

{ ---------------------------------------------------------------- }
{ Status-bar family local helpers                                    }
{ ---------------------------------------------------------------- }

{ The legacy design's XP status-bar painter dispatches on the skin type;
  the control/DPI parameters feed the themed and skin branches. The
  sknNone border is the legacy design's beveled-rectangle painter
  instantiated with CornerSize=0: dark left/top edges, light right/
  bottom edges. NOTE: the legacy design's themed branch resolves the
  descriptors through the control's style services; the port routes
  them through the skin engine. }
procedure CubxDrawStatusBar(AControl: TControl; ACanvas: TCanvas;
  ARect, AGripRect: TRect; DPI: Integer);
var
  SaveColor: TColor;
  C1, C2: TColor;
begin
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone:
      begin
        if not IsRectEmpty(ARect) then begin
          CubxFillRect(ACanvas, ARect, clBtnFace);
          SaveColor := ACanvas.Pen.Color;
          ACanvas.Pen.Width := 1;
          with ARect do begin
            ACanvas.Pen.Color := clBtnShadow;
            ACanvas.PolyLine([Point(Left, Bottom - 1), Point(Left, Top)]);
            ACanvas.PolyLine([Point(Left, Top), Point(Right - 1, Top)]);
            ACanvas.Pen.Color := clWindow;
            ACanvas.PolyLine([Point(Right - 1, Bottom - 1),
              Point(Right - 1, Top - 1)]);
            ACanvas.PolyLine([Point(Left, Bottom - 1),
              Point(Right - 1, Bottom - 1)]);
          end;
          ACanvas.Pen.Color := SaveColor;
        end;
        if not IsRectEmpty(AGripRect) then begin
          InflateRect(AGripRect, 0, -1);
          DrawFrameControl(ACanvas.Handle, AGripRect, DFC_SCROLL,
            DFCS_SCROLLSIZEGRIP);
        end;
      end;
    sknWindows:
      begin
        { NOTE: the legacy design merges the Delphi-style case with this
          one; that backend drops. }
        if not IsRectEmpty(ARect) then
          CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
            AControl, ACanvas, ARect, skncStatusBar, True, False, False,
            False, False, False, False, DPI);
        if not IsRectEmpty(AGripRect) then
          CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
            AControl, ACanvas, AGripRect, skncStatusBarGrip, True, False,
            False, False, False, False, False, DPI);
      end;
    sknSkin:
      begin
        if not IsRectEmpty(ARect) then
          CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
            skncStatusBar, sknsNormal, True, True);
        if not IsRectEmpty(AGripRect) then begin
          C1 := CubxSkinManager.CurrentSkin.Options(skncStatusBarGrip,
            sknsNormal).Body.Color1;
          C2 := CubxSkinManager.CurrentSkin.Options(skncStatusBarGrip,
            sknsNormal).Body.Color2;
          CubxDrawXPGrip(ACanvas, AGripRect, C1, C2, DPI);
        end;
      end;
  end;
end;

{ Returns the first parent of the given class in the control's parent
  chain (mirrors the legacy design's parent-search helper). }
function CubxFindParent(Control: TControl; ParentClass: TClass): TWinControl;
var
  P: TWinControl;
begin
  Result := nil;
  if Assigned(Control) then begin
    P := Control.Parent;
    while Assigned(P) do
      if P is ParentClass then begin
        Result := P;
        Break;
      end
      else
        P := P.Parent;
  end;
end;

{ TCubxSkinStatusToolbar }

constructor TCubxSkinStatusToolbar.Create(AOwner: TComponent);
begin
  inherited;
  FSizeGrip := True;
end;

destructor TCubxSkinStatusToolbar.Destroy;
begin
  FParentForm := nil;
  inherited;
end;

procedure TCubxSkinStatusToolbar.DoItemNotification(Ancestor: TCubxItem;
  Relayed: Boolean; AAction: TCubxItemChangedAction; Index: Integer;
  Item: TCubxItem);
begin
  inherited;

  if not (csDestroying in ComponentState) and
    not (csReading in ComponentState) and
    not (tstResizing in FState) and not IsItemMoving then
  begin
    if (AAction = tbicInvalidateAndResize) and Assigned(Owner) and
      (Owner is TCubxSkinCustomStatusBar) then
      if NeedsSeparatorRepaint then
        TCubxSkinCustomStatusBar(Owner).InvalidateBackground;
  end;
end;

function TCubxSkinStatusToolbar.GetParentFormWindowState: TWindowState;
// This method is more accurate than FParentForm.WindowState
var
  R: TRect;
begin
  if not Assigned(FParentForm) then
    FParentForm := GetParentForm(Self);
  Result := CubxGetFormWindowState(FParentForm, R);
end;

function TCubxSkinStatusToolbar.IsPointInGrip(P: TPoint): Boolean;
var
  GR: TRect;
begin
  Result := False;
  GR := GetGripRect;
  if not IsRectEmpty(GR) and Types.PtInRect(GR, P) then
    Result := True;
end;

function TCubxSkinStatusToolbar.GetGripRect: TRect;
var
  C: TWinControl;
  FS: TWindowState;
  HasGrip: Boolean;
begin
  Result := Rect(0, 0, 0, 0);
  if not (csDestroying in ComponentState) and FSizeGrip and
    Assigned(CurrentDock) then begin
    FS := GetParentFormWindowState; // initializes FParentForm
    if Assigned(FParentForm) and FParentForm.HandleAllocated then begin
      { NOTE: the legacy design reads the title bar's Active/FixedSize
        (protected members) directly - same unit there; the port reaches
        them through the access class. MouseActive is public. }
      C := CubxFindParent(Self, TCubxSkinTitleBar);
      if Assigned(C) and TCubxSkinTitleBarAccess(C).Active and
        not TCubxSkinTitleBarAccess(C).FixedSize then
        HasGrip := (FS = wsNormal) or
          not TCubxSkinTitleBar(C).MouseActive
      else
        HasGrip := (FS = wsNormal) and
          (GetWindowLong(FParentForm.Handle, GWL_STYLE) and
            WS_THICKFRAME <> 0);
      if HasGrip then begin
        Result := CurrentDock.ClientRect;
        Result.Left := Result.Right - GetSystemMetrics(SM_CXVSCROLL);
        Result.Top := Result.Bottom - GetSystemMetrics(SM_CXVSCROLL);
      end;
    end;
  end;
end;

function TCubxSkinStatusToolbar.GetItemsTextColor(
  State: TCubxSkinStatesType): TColor;
begin
  { NOTE: the legacy design asks the skin manager for the status-bar text
    colour (CurrentSkin.GetTextColor); the ported base uses plain system
    colours (see TCubxSkinToolbar.GetItemsTextColor). }
  if Assigned(Owner) and (Owner is TCubxSkinCustomStatusBar) then
    Result := inherited GetItemsTextColor(State)
  else
    Result := clNone;
end;

function TCubxSkinStatusToolbar.GetRightAlignMargin: Integer;
var
  R: TRect;
begin
  R := GetGripRect;
  Result := R.Right - R.Left;
  if Result = 0 then
    Result := CubxPPIScale(4, CubxGetControlDPI(Self));
end;

function TCubxSkinStatusToolbar.NeedsSeparatorRepaint: Boolean;
var
  SkinType: TCubxSkinType;
begin
  { Office themes have rectangle panels: the separator must be painted
    by the toolbar itself, so the Office-status-bar skin option (skin
    branch) and the plain sknNone path both request the repaint. }
  if Assigned(Owner) and (Owner is TCubxSkinCustomStatusBar) then begin
    SkinType := CubxSkinManager.GetSkinType(Self);
    Result := (CubxSkinManager.CurrentSkin.OfficeStatusBar and
      (SkinType = sknSkin)) or (SkinType = sknNone);
  end
  else
    Result := False;
end;

procedure TCubxSkinStatusToolbar.SetSizeGrip(const Value: Boolean);
begin
  if FSizeGrip <> Value then begin
    FSizeGrip := Value;
    { NOTE: the legacy design checks the mirror class here (narrower than the
      CustomStatusBar checks used by the other handlers); mirrored as-is. }
    if Assigned(Owner) and (Owner is TCubxSkinStatusBar) then
      TCubxSkinStatusBar(Owner).InvalidateBackground;
  end;
end;

procedure TCubxSkinStatusToolbar.MouseDown(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  P: TPoint;
begin
  { A left click in the size grip starts a form resize }
  if not (csDesigning in ComponentState) and (Button = mbLeft) and
    Assigned(FParentForm) then begin
    P := Point(X, Y);
    if IsPointInGrip(P) then begin
      ReleaseCapture;
      SendMessage(FParentForm.Handle, WM_SYSCOMMAND, SC_SIZE, 0);
      Exit;
    end;
  end;

  inherited;
end;

procedure TCubxSkinStatusToolbar.WMNCLButtonDown(var Message: TLMessage);
var
  P: TPoint;
  L: DWORD;
begin
  if not (csDesigning in ComponentState) and Assigned(FParentForm) then begin
    { Unpack the packed message position (same idiom as the dock unit's
      message-position helper) }
    L := GetMessagePos;
    P := ScreenToClient(Point(Smallint(L and $FFFF),
      Smallint((L shr 16) and $FFFF)));
    if IsPointInGrip(P) then begin
      ReleaseCapture;
      SendMessage(FParentForm.Handle, WM_SYSCOMMAND, SC_SIZE, 0);
      Exit;
    end;
  end;

  inherited;
end;

procedure TCubxSkinStatusToolbar.WMSetCursor(var Message: TLMessage);
var
  P: TPoint;
begin
  { The legacy design reads Message.CursorWnd; the dispatched LMessage
    carries the cursor window in WParam. }
  if not (csDesigning in ComponentState) and
    (Message.WParam = WPARAM(Handle)) and
    (Screen.Cursor = crDefault) and Assigned(FParentForm) then
  begin
    GetCursorPos(P);
    P := ScreenToClient(P);
    if IsPointInGrip(P) then begin
      { The legacy design uses the -8 cursor index, which is crSizeNWSE }
      Windows.SetCursor(Screen.Cursors[crSizeNWSE]);
      Message.Result := 1;
      Exit;
    end;
  end;

  { No inherited call: no LCL ancestor declares an LM_SETCURSOR handler. }
end;

{ TCubxSkinCustomStatusBar }

constructor TCubxSkinCustomStatusBar.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle - [csAcceptsControls];
  Align := alBottom;
end;

procedure TCubxSkinCustomStatusBar.DoDrawDockBackground(ACanvas: TCanvas;
  ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
var
  G: TRect;
begin
  inherited DoDrawDockBackground(ACanvas, ARect, PaintStage, PaintDefault);
  if (PaintStage = pstPrePaint) and PaintDefault then begin
    PaintDefault := False;
    G := Toolbar.GetGripRect;
    if not IsRectEmpty(G) then begin
      { When this is called by the toolbar the grip position must be
        corrected; do not scale the border }
      if (ARect.Left = -Toolbar.DockedBorderSize) and
        (ARect.Top = -Toolbar.DockedBorderSize) then
        OffsetRect(G, -Toolbar.DockedBorderSize, -Toolbar.DockedBorderSize);
    end;
    CubxDrawStatusBar(Self, ACanvas, ARect, G, CubxGetControlDPI(Self));
    if Toolbar.NeedsSeparatorRepaint then
      DrawSeparators(ACanvas, ARect);
  end;
end;

procedure TCubxSkinCustomStatusBar.DrawSeparators(ACanvas: TCanvas;
  ARect: TRect);
// Draws Office separators when the skin has OfficeStatusBar set to true
var
  I: Integer;
  IV: TCubxItemViewer;
  R: TRect;
  SaveIndex: Integer;
  DPI: Integer;
begin
  SaveIndex := SaveDC(ACanvas.Handle);
  try
    DPI := CubxGetControlDPI(Self);
    for I := 0 to FToolbar.View.ViewerCount - 1 do begin
      IV := FToolbar.View.Viewers[I];
      if (IV is TCubxSkinSeparatorItemViewer) and
        (not TCubxSkinSeparatorItem(IV.Item).Blank) then begin
        R := IV.BoundsRect;
        if IsRectEmpty(R) then
          Continue;

        OffsetRect(R, ARect.Left + CubxPPIScale(2, DPI),
          ARect.Top + CubxPPIScale(2, DPI));
        R.Top := ARect.Top;
        R.Bottom := ARect.Bottom;
        R.Left := ((R.Right + R.Left) div 2) - CubxPPIScale(2, DPI);
        R.Right := R.Left + 3;

        { NOTE: the legacy design's Office/skin branch (double clWindow lines
          plus clip exclusion, and the trailing skin frame) is dropped:
          the ported skin manager always reports sknNone. }
        ACanvas.Brush.Color := clBtnFace;
        ACanvas.FillRect(R);
        CubxDrawLine(ACanvas, R.Left, R.Top, R.Left, R.Bottom, clWindow);
        CubxDrawLine(ACanvas, R.Right, R.Top, R.Right, R.Bottom,
          clBtnShadow);
      end;
    end;
  finally
    RestoreDC(ACanvas.Handle, SaveIndex);
  end;
end;

function TCubxSkinCustomStatusBar.GetStatusToolbar: TCubxSkinStatusToolbar;
begin
  Result := FToolbar as TCubxSkinStatusToolbar;
end;

function TCubxSkinCustomStatusBar.GetToolbarClass: TCubxSkinToolbarClass;
begin
  Result := TCubxSkinStatusToolbar;
end;

function TCubxSkinCustomStatusBar.GetSizeGrip: Boolean;
begin
  Result := Toolbar.SizeGrip;
end;

procedure TCubxSkinCustomStatusBar.SetSizeGrip(const Value: Boolean);
begin
  Toolbar.SizeGrip := Value;
end;

procedure TCubxSkinCustomStatusBar.WMEraseBkgnd(var Message: TLMEraseBkgnd);
begin
  { Prevent background painting: not needed, the dock/toolbar paints it.
    Since csAcceptsControls is not set the control is clipped on resize,
    causing incorrect background painting }
  Message.Result := 1;
end;

end.
