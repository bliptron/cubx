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

unit CubxTabs;

{$mode objfpc}{$H+}

{ ---------------------------------------------------------------------------
  CubxTabs - the tab family: tab items and their viewers, the item-cache
  types, the tab-toolbar family (dock/view/toolbar), the tab set, the
  tab sheet and the tab-control classes, and the local navigation/
  painting helpers (phase 6 - passes 6.2-6.4 ported the complete
  legacy design unit, see the site NOTEs).

  Port notes (details in the architecture notes):
  - The legacy design's tabs are toolbar-based: a tab is an item hosted by a
    tab toolbar and the tab set is a compound items control - they are
    not LCL page controls.
  - Pass split: the item/viewer family and the item-cache synthesis
    shipped at pass 6.2, the toolbar family at pass 6.3 and the tab
    set / tab sheet / tab-control classes at pass 6.4 (the toolbar
    consumes the tab set's pulled-forward active-index dispatch
    methods).
  - Placement deviation: the legacy design exports the item-cache types from
    its item unit; every consumer in the port lives in this unit, so the
    cache is declared here (visibility mirrors the legacy design).
  - The tab painters keep the sknNone path only: the legacy design's themed
    and skin-engine branches, including the bottom-tab bitmap flip, are
    dropped with NOTEs. The legacy design declares the painters in the
    interface section but only this unit consumes them; the port keeps
    them implementation-local - the tab painter was pulled forward from
    the planned painter batch because the viewer's DrawTab needs it
    (pass 6.2); the tab-control background painter (pane strip)
    arrives with the toolbar family (pass 6.3).
  - The legacy design's tab toolbar overrides the items-text-colour lookup
    to route through the skin engine; the engine is deferred, so the
    inherited plain-colour base answer stands (the viewer's fallback
    chain is unchanged).
  - The legacy design scales layout pixels through a per-control helper;
    the port maps it to CubxPPIScale with CubxGetControlDPI. The scroll
    helpers mirror the legacy design's quirks: the first-spacer lookup keeps
    the last match, and the scroll loop trusts the located tab viewer.
  - The legacy design carries a boolean-evaluation compiler directive whose
    comment claims the unit depends on short-circuit evaluation; FPC's
    default is short-circuit and an audit of the ported range found no
    side-effect-carrying operands, so the directive is dropped (the
    legacy design's conditional-compilation directive has no FPC
    counterpart and is dropped too).
  - The legacy design republishes an image-name property on the tab item
    that the port base does not declare (same deviation as
    TCubxSkinItem); the DisplayMode/GroupIndex republishes the legacy design
    comments out are mirrored as NOTEs.
  - The tab sheet's focus-restore machinery consumes the focus helpers
    the port exports from the skin-items unit beside the can-focus
    helper (the legacy design exports all of them from its item unit); the
    legacy design also tests the VCL radio-group base when it saves the
    focused control - the port tests its own radio-group base only
    (there is no VCL counterpart).
  - Republish gaps: the sheet's padding republish targets a property no
    ancestor of the legacy design declares either (dropped - legacy design-tree
    gap); the canvas republish is unnecessary (the LCL control chain
    exposes it publicly); the on-can-resize republishes have no LCL
    counterpart on the control chain (dropped - the page-scroller
    precedent). The design-time sheet names carry the Cubx prefix (the
    legacy design's carry its own library prefix).
  - Development notes mirrored from the legacy design: a hidden item's
    viewer bounds are invalid, and the deleting-item notification fires
    after the viewer is destroyed while the item is still in the
    toolbar's list. The legacy design's tabbed-docking wish is an unshipped
    idea and is out of scope.
  - The viewer's mouse-move parameter correction mirrors the legacy design:
    the base viewer's MouseMove is called by the toolbar's modal mouse
    loop with coordinates that still need the viewer's bounds offset.
}

interface

uses
  Windows, SysUtils, Classes, Graphics, Controls, ImgList,
  LMessages, CubxCommon, CubxItem, CubxToolbar, CubxSkinItems, CubxDock,
  CubxControls, CubxSkins;

const
  { All tab items share one group index }
  CubxTabGroupIndex = 7777;

  { Background-invalidation message; the tab set handles it (pass 6.4).
    The offset mirrors the legacy design. }
  WM_CUBXINVALIDATETABBACKGROUND = WM_USER + 7777;

type
  TCubxTabPosition = (
    ttpTop,          // Top aligned tabset
    ttpBottom        // Bottom aligned tabset
  );

  TCubxTabCloseButton = (
    tcbNone,         // No close button on tabs
    tcbActive,       // Close button only on active tab
    tcbAll,          // Close button on all the tabs
    tcbOnHotTrack    // Close button on active and hottracked tab
  );

  TCubxTabChangeEvent = procedure(Sender: TObject;
    TabIndex: Integer) of object;
  TCubxTabChangingEvent = procedure(Sender: TObject;
    TabIndex, NewTabIndex: Integer; var Allow: Boolean) of object;
  TCubxTabClosingEvent = procedure(Sender: TObject;
    var Allow, CloseAndFree: Boolean) of object;

  { ------------------------------------------------------------------- }
  { Item cache: per-tab geometry snapshot used to restore hidden tabs.  }
  {                                                                      }
  { NOTE (placement): the legacy design exports these types from its item   }
  { unit; every consumer in the port lives in this unit, so they are    }
  { declared here. Members mirror the legacy design 1:1.                     }
  { ------------------------------------------------------------------- }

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

  { ------------------------------------------------------------------- }
  { Tab item drag object                                                 }
  { ------------------------------------------------------------------- }

  TCubxTabItemDragObject = class(TCubxCustomDragObject)
  public
    constructor Create(ASourceControl: TControl; AItem: TCubxItem); override;
  end;

  { ------------------------------------------------------------------- }
  { Custom tab set: a compound items control hosting the tab toolbar in  }
  { a dock; it owns the active-index machinery, the hidden-item         }
  { streaming and the tab-sheet lifecycle dispatch.                     }
  {                                                                     }
  { NOTE (pass split): the four dispatch methods and their event       }
  { fields are declared in the pulled-forward section below (the tab    }
  { item's click path and the toolbar consume them); their bodies live  }
  { in the same pulled-forward implementation section. The event        }
  { properties are protected, mirroring the legacy design (the concrete     }
  { tab set republishes them).                                          }
  { ------------------------------------------------------------------- }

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
    { Painting }
    procedure DrawBackground(ACanvas: TCanvas; ARect: TRect); override;
    { Tabs }
    function CanActiveTabChange(const TabIndex,
      NewTabIndex: Integer): Boolean; virtual;
    procedure DoActiveTabChange(const TabIndex: Integer); virtual;
    function CanActiveTabReorder(const TabIndex,
      NewTabIndex: Integer): Boolean; virtual;
    procedure DoActiveTabReorder(const TabIndex: Integer); virtual;
    procedure ItemNotification(Ancestor: TCubxItem; Relayed: Boolean;
      AAction: TCubxItemChangedAction; Index: Integer;
      Item: TCubxItem); virtual;  { Items change notification }
    procedure TabInserted(Item: TCubxTabItem); virtual;
    procedure TabDeleting(Item: TCubxTabItem;
      FreeTabSheet: Boolean = True); virtual;
    { Component }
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
    { NOTE: the legacy design republishes the canvas property here; the
      port base exposes it publicly through the LCL control chain, so
      no republish is needed. }
    property Toolbar: TCubxTabToolbar read GetTabToolbar;
  end;

  { ------------------------------------------------------------------- }
  { Tab set: the concrete design-time tab set.                           }
  {                                                                      }
  { NOTE: the legacy design's on-can-resize republish below has no LCL       }
  { counterpart on the control chain (the page-scroller precedent); it   }
  { is dropped.                                                          }
  { ------------------------------------------------------------------- }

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
    { Custom tab set properties }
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

  { ------------------------------------------------------------------- }
  { Tab sheet: the skin container hosting one tab's page content. It     }
  { mirrors its item (caption/image index/visibility) and saves the      }
  { focused control across hide/show cycles.                             }
  {                                                                      }
  { NOTE: the legacy design republishes a padding property here that no      }
  { ancestor of the legacy design declares either (legacy design-tree gap); it   }
  { is dropped. The legacy design's win-control type typo is not mirrored -  }
  { the port spells it correctly.                                        }
  { ------------------------------------------------------------------- }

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

  { ------------------------------------------------------------------- }
  { Custom tab control: the tab set extended with the tab-sheet         }
  { lifecycle - the pages list mirrors the items.                       }
  { ------------------------------------------------------------------- }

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

  { ------------------------------------------------------------------- }
  { Tab control: the concrete design-time tab control.                  }
  {                                                                      }
  { NOTE: the legacy design's on-can-resize republish below has no LCL       }
  { counterpart on the control chain (the page-scroller precedent); it   }
  { is dropped.                                                          }
  { ------------------------------------------------------------------- }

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
    { Custom tab control properties }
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

  { ------------------------------------------------------------------- }
  { Tab item                                                             }
  { ------------------------------------------------------------------- }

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
    property Control;  { the tab sheet }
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
    { NOTE: the legacy design hides the display mode here (the constructor
      forces the image-and-text mode); the republish is commented out
      there and mirrored by its absence here. }
    property Enabled;
    { NOTE: the legacy design hides the group index - all tab items must
      share one (the constructor sets CubxTabGroupIndex). }
    property HelpContext;
    { NOTE: the legacy design republishes an image-name property here; the
      port base has no such property (same deviation as TCubxSkinItem). }
    property Images;
    property InheritOptions;
    property MaskOptions;
    property Options;
    property ShortCut;
    property Visible;
    property OnClick;
    property OnSelect;
    { TCubxSkinCustomItem properties }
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
    { TCubxTabItem properties }
    property OnDrawTabCloseButton: TCubxDrawImageEvent
      read FOnDrawTabCloseButton write FOnDrawTabCloseButton;
    property OnTabClose: TNotifyEvent read FOnTabClose write FOnTabClose;
    property OnTabClosing: TCubxTabClosingEvent read FOnTabClosing
      write FOnTabClosing;
  end;

  { ------------------------------------------------------------------- }
  { Tab item viewer                                                      }
  { ------------------------------------------------------------------- }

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
    { NOTE: A-prefixed parameter; an FPC parameter cannot shadow the
      inherited public State field of the base viewer. }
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
    { NOTE: the protected visibility mirrors the legacy design; the port
      base exposes the method public (rule 34), so FPC emits a
      visibility note - expected and accepted. }
    procedure InternalMouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(X, Y: Integer; MouseWasDownOnMenu: Boolean); override;
    procedure MouseMove(X, Y: Integer); override;
    procedure Leaving; override;
  public
    function IsOnTabToolbar: Boolean;
    { Hides the inherited viewer Item property (the legacy design hides it
      too - the base viewer's is typed to the generic skin item) }
    property Item: TCubxTabItem read GetItem;
    property TabCloseButtonState: TCubxSkinStatesType read FTabCloseButtonState;
    property TabPosition: TCubxTabPosition read GetTabPosition;
  end;

  { ------------------------------------------------------------------- }
  { Tab toolbar family: dock, view and toolbar.                          }
  {                                                                      }
  { NOTE (pass split): pass 6.3 completes the toolbar family here; the }
  { tab set / control / sheet classes above stay skeletons until pass   }
  { 6.4. The legacy design derives the tab toolbar from its single toolbar   }
  { class; the port splits that legacy design class in two (palette/skin),   }
  { and the tab family takes the skin-toolbar parent because the members }
  { it reads (the items-text-colour lookup behind the viewer's           }
  { text-colour override) live there.                                    }
  { ------------------------------------------------------------------- }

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
    { NOTE: the legacy design overrides the items-text-colour lookup here to
      route through the skin engine (its tab-toolbar paint component);
      the engine is deferred, so no override is declared and the
      inherited plain-colour base answer stands. }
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
      write SetTabAutofitMaxSize default 200;  // Un scaled
    property TabColor: TColor read FTabColor write SetTabColor
      default clBtnFace;
    property TabMaxSize: Integer read FTabMaxSize write SetTabMaxSize
      default -1;  // Un scaled
    property TabPosition: TCubxTabPosition read FTabPosition
      write SetTabPosition default ttpTop;
    property TabDragReorder: Boolean read FTabDragReorder
      write FTabDragReorder default False;
  end;

implementation

uses
  ExtCtrls, Forms, CubxDpi;

type
  { Cross-unit protected access helpers (the cross-unit access rule): the items-text
    colour lookup on the skin toolbar, and the item viewer's protected
    size measurement (the port base declares the same helper for it). }
  TCubxSkinToolbarAccess = class(TCubxSkinToolbar);
  TCubxItemViewerAccess = class(TCubxItemViewer);

// ===========================================================================
{ Helpers }
// ===========================================================================

{ NOTE: the legacy design exports its same-edge navigation helper from its item
  unit and declares the tab-viewer lookup in the interface section of this
  family; the port keeps all three local - no other consumer exists in the
  port tree. }

function CubxGetNextItemSameEdge(View: TCubxView; IV: TCubxItemViewer;
  GoForward: Boolean; SearchType: TCubxSearchItemViewerType): TCubxItemViewer;
// Returns the left or right tab item depending on GoForward
// SearchType can be:
//  sivtNormal: Normal search
//  sivtInmediate: Search for the inmediate ItemViewer
//  sivtInmediateSkipNonVisible: Search for the next inmediate ItemViewer,
//    skipping non visible ones
var
  Temp: TCubxItemViewer;
  I: Integer;
begin
  Result := nil;
  if IV = nil then
    Result := View.NextSelectable(nil, GoForward)
  else begin
    View.ValidatePositions;
    I := View.IndexOf(IV);
    while not Assigned(Result) do begin
      if GoForward then Inc(I)
      else Dec(I);

      if (I > View.ViewerCount - 1) or (I < 0) then
        Break
      else begin
        Temp := View.Viewers[I];
        // Skip non visible items, search for same edge items
        // Can't test the viewers' top edges: an item without a caption
        // reports an inconsistent top
        if Temp.Item.Visible and (Temp.OffEdge = IV.OffEdge) then begin
          Result := Temp;  // Found IV
          Break;
        end
        else begin
          case SearchType of
            sivtInmediate:
              Break;  // Inmediate not found, exit
            sivtInmediateSkipNonVisible:
              if Temp.Item.Visible then
                Break;  // Inmediate not found and visible, exit
          end;
        end;
      end;
    end;
  end;
end;

function CubxGetNextTabItemViewer(View: TCubxView; IV: TCubxItemViewer;
  GoForward: Boolean; SearchType: TCubxSearchItemViewerType): TCubxItemViewer;
// Returns the left or right tab item viewer depending on GoForward; the
// search modes are documented on the same-edge helper above.
begin
  Result := nil;
  while Result = nil do begin
    IV := CubxGetNextItemSameEdge(View, IV, GoForward, SearchType);
    if not Assigned(IV) then
      Break  // Not found, exit
    else
      if IV.Item is TCubxTabItem then begin
        Result := IV;  // Found tab
        Break;
      end
      else begin
        case SearchType of
          sivtInmediate:
            Break;  // Inmediate not found, exit
          sivtInmediateSkipNonVisible:
            if IV.Item.Visible then
              Break;  // Inmediate not found and visible, exit
        end;
      end;
  end;
end;

function CubxFindItemViewer(View: TCubxView; Item: TCubxItem): TCubxItemViewer;
// NOTE: the port base's view Find raises when the item is missing; the
// legacy design helper returns nil - mirrored here with a viewer scan.
var
  I: Integer;
begin
  Result := nil;
  if Assigned(Item) then
    for I := 0 to View.ViewerCount - 1 do
      if View.Viewers[I].Item = Item then begin
        Result := View.Viewers[I];
        Exit;
      end;
end;

function CubxGetFirstRightAlignSpacer(View: TCubxView): TCubxItemViewer;
{ NOTE: mirrors the legacy design helper, which its item unit exports but
  only the tabs family consumes - kept local here (placement rule). The
  name says first but the scan keeps the LAST match (no Break) - a
  mirrored quirk. }
var
  I: Integer;
  IV: TCubxItemViewer;
begin
  Result := nil;
  for I := 0 to View.ViewerCount - 1 do begin
    IV := View.Viewers[I];
    if IV.Item.Visible and (IV.Item is TCubxSkinRightAlignSpacerItem) then
      Result := IV;
  end;
end;

// ===========================================================================
{ Tab painter }
// ===========================================================================

{ NOTE: the legacy design declares this painter in its interface section, but
  only this unit consumes it; the port keeps it local. The legacy design paints
  themed tabs and skin-engine tabs and flips the bitmap for bottom tabs;
  the sknNone-only port drops those branches - an unchecked tab is never
  painted here (the legacy design exits early for unchecked sknNone tabs), and
  the flip never applied to sknNone. Pulled forward from the planned
  painter batch because the viewer's DrawTab needs it now. }
procedure CubxDrawXPTab(AControl: TControl; ACanvas: TCanvas; ARect: TRect;
  Enabled, Checked, HotTrack, Focused: Boolean; Position: TCubxTabPosition;
  DPI: Integer);
var
  B: TBitmap;
  R: TRect;
begin
  if not Checked then
    Exit;

  B := TBitmap.Create;
  try
    B.SetSize(ARect.Right - ARect.Left, ARect.Bottom - ARect.Top);
    R := CubxRect(0, 0, B.Width, B.Height);
    B.Canvas.Brush.Color := ACanvas.Brush.Color;
    B.Canvas.FillRect(R);
    ExtCtrls.Frame3D(B.Canvas, R, clWindow, clWindowFrame, 1);
    ExtCtrls.Frame3D(B.Canvas, R, B.Canvas.Brush.Color, clBtnShadow, 1);
    R := CubxRect(0, 0, B.Width, B.Height);  // Frame3D changed R

    // Draw focus
    if Checked and Focused then begin
      InflateRect(R, -3, -3);
      CubxDrawFocusRect(B.Canvas, R);
    end;

    ACanvas.Draw(ARect.Left, ARect.Top, B);
  finally
    B.Free;
  end;
end;

{ NOTE: the legacy design's themed branch draws a pane element through the
  style services and its skin branch paints through the skin engine; the
  port reports sknNone only, so those branches are dropped. The bottom-tab
  flip is dead code under sknNone (the sknNone branch forces the flag
  off) and is dropped with it - including the legacy design's puzzled comment
  about an extra one-pixel offset in the flip. The control parameter is
  kept for signature parity (it fed the skin-type dispatch); the
  bottom-tabs parameter is kept but never flips. }
procedure CubxDrawXPTabControlBackground(AControl: TControl;
  ACanvas: TCanvas; ARect: TRect; AColor: TColor; BottomTabs: Boolean);
var
  B: TBitmap;
  R: TRect;
begin
  B := TBitmap.Create;
  try
    B.SetSize(ARect.Right - ARect.Left, ARect.Bottom - ARect.Top);
    R := CubxRect(0, 0, B.Width, B.Height);

    // Draw the top/bottom border
    BottomTabs := False; // Don't flip
    if AColor = clNone then
      AColor := clBtnFace;
    B.Canvas.Brush.Color := AColor;
    B.Canvas.FillRect(R);
    ExtCtrls.Frame3D(B.Canvas, R, clWindow, clWindowFrame, 1);
    ExtCtrls.Frame3D(B.Canvas, R, AColor, clBtnShadow, 1);
    R := CubxRect(0, 0, B.Width, B.Height);  // Frame3D changed R

    ACanvas.CopyRect(ARect, B.Canvas, R);
  finally
    B.Free;
  end;
end;

// ===========================================================================
{ TCubxTabItemDragObject }
// ===========================================================================

constructor TCubxTabItemDragObject.Create(ASourceControl: TControl;
  AItem: TCubxItem);
begin
  inherited Create(ASourceControl, AItem);
  DragCursorAccept := crDefault;
  DragCursorCancel := crDefault;
end;

// ===========================================================================
{ TCubxCustomTabSet (pulled-forward dispatch methods) }
// ===========================================================================

function TCubxCustomTabSet.CanActiveTabChange(const TabIndex,
  NewTabIndex: Integer): Boolean;
begin
  Result := True;
  if not (csLoading in ComponentState) then
    if (NewTabIndex > -1) and not Items[NewTabIndex].Checked then
      if Assigned(FOnActiveTabChanging) then
        FOnActiveTabChanging(Self, TabIndex, NewTabIndex, Result);
end;

procedure TCubxCustomTabSet.DoActiveTabChange(const TabIndex: Integer);
begin
  if not (csLoading in ComponentState) then
    if Assigned(FOnActiveTabChange) then
      FOnActiveTabChange(Self, TabIndex);
end;

function TCubxCustomTabSet.CanActiveTabReorder(const TabIndex,
  NewTabIndex: Integer): Boolean;
begin
  Result := True;
  if Assigned(FOnActiveTabReordering) then
    FOnActiveTabReordering(Self, TabIndex, NewTabIndex, Result);
end;

procedure TCubxCustomTabSet.DoActiveTabReorder(const TabIndex: Integer);
begin
  if Assigned(FOnActiveTabReorder) then
    FOnActiveTabReorder(Self, TabIndex);
end;

// ===========================================================================
{ TCubxItemCache }
// ===========================================================================

procedure TCubxItemCache.Assign(Source: TPersistent);
var
  C: TCubxItemCache;
begin
  if Source is TCubxItemCache then
  begin
    C := Source as TCubxItemCache;
    Dock := C.Dock;
    Item := C.Item;
    Width := C.Width;
    Height := C.Height;
    ParentWidth := C.ParentWidth;
    ParentHeight := C.ParentHeight;
  end
  else inherited Assign(Source);
end;

function TCubxItemCache.GetName: TComponentName;
begin
  if Assigned(FItem) then
    Result := FItem.Name
  else
    Result := FName;
end;

// ===========================================================================
{ TCubxItemCacheCollection }
// ===========================================================================

function TCubxItemCacheCollection.Add(AItem: TCubxItem): Integer;
var
  F: TCubxItemCache;
begin
  F := TCubxItemCache(inherited Add);
  F.Item := AItem;
  Result := F.Index;
end;

function TCubxItemCacheCollection.GetItem(Index: Integer): TCubxItemCache;
begin
  { NOTE: the legacy design routes through the inherited Items property; the
    port calls the base accessor directly (same member). }
  Result := TCubxItemCache(inherited GetItem(Index));
end;

function TCubxItemCacheCollection.IndexOf(AItem: TCubxItem): Integer;
var
  I: Integer;
begin
  Result := -1;
  if Assigned(AItem) then
    for I := 0 to Count - 1 do
      if Items[I].Item = AItem then begin
        Result := I;
        Break;
      end;
end;

procedure TCubxItemCacheCollection.SetItem(Index: Integer;
  const Value: TCubxItemCache);
begin
  inherited SetItem(Index, Value);
end;

// ===========================================================================
{ TCubxTabItem }
// ===========================================================================

constructor TCubxTabItem.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  DisplayMode := nbdmImageAndText;
  GroupIndex := CubxTabGroupIndex;
  Wrapping := twEndEllipsis;
  Margins := 4;
end;

procedure TCubxTabItem.Click;
var
  T: TCubxTabToolbar;
  I: Integer;
begin
  // Set the Checked property to True; AutoCheck is False.
  // Checked will call the item's Invalidate; the tab set's item
  // notification handles the invalidation and sets the active tab index.
  if not Checked and Enabled and Visible then begin
    if GetTabToolbar(T) then begin
      I := T.Items.IndexOf(Self);
      if T.FOwnerTabControl.CanActiveTabChange(T.ActiveTabIndex, I) then
        Checked := True;
    end;
    inherited Click;
  end;
end;

procedure TCubxTabItem.TabClose;
var
  NextTab: TCubxTabItem;
  T: TCubxTabToolbar;
  CloseAndFree, CanTabClose: Boolean;
begin
  if Visible then begin
    GetTabToolbar(T);
    if not Assigned(T) then Exit;

    CanTabClose := True;
    CloseAndFree := False;
    DoTabClosing(CanTabClose, CloseAndFree);
    if CanTabClose then begin
      // Check the next visible tab
      NextTab := nil;
      if Checked then begin
        NextTab := GetNextTab(True, sivtInmediateSkipNonVisible);
        if not Assigned(NextTab) then
          NextTab := GetNextTab(False, sivtInmediateSkipNonVisible);
      end;

      Visible := False;
      DoTabClose;
      if CloseAndFree then
        Free;  // Removes the item from the parent, sends the tbicDeleting
               // notification and frees the item
      if Assigned(NextTab) then
        NextTab.Click;  // Sends the tbicInvalidate notification, handled by
                        // the tab set's item notification
    end;
  end;
end;

function TCubxTabItem.DialogChar(CharCode: Word): Boolean;
begin
  Result := inherited DialogChar(CharCode);
  if Enabled and Visible and IsAccel(CharCode, Caption) then begin
    Click;
    Result := True;
  end;
end;

procedure TCubxTabItem.DoDrawTabCloseButton(ACanvas: TCanvas;
  State: TCubxSkinStatesType; const PaintStage: TCubxPaintStage;
  var AImageList: TCustomImageList; var AImageIndex: Integer; var ARect: TRect;
  var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawTabCloseButton) then
    FOnDrawTabCloseButton(Self, ACanvas, State, PaintStage,
      AImageList, AImageIndex, ARect, PaintDefault);
end;

procedure TCubxTabItem.DoTabClose;
begin
  if Assigned(FOnTabClose) then FOnTabClose(Self);
end;

procedure TCubxTabItem.DoTabClosing(var Allow, CloseAndFree: Boolean);
begin
  if Assigned(FOnTabClosing) then FOnTabClosing(Self, Allow, CloseAndFree);
end;

function TCubxTabItem.GetItemViewerClass(
  AView: TCubxView): TCubxItemViewerClass;
begin
  Result := TCubxTabItemViewer;
end;

function TCubxTabItem.GetNextTab(GoForward: Boolean;
  SearchType: TCubxSearchItemViewerType): TCubxTabItem;
// Returns the left or right tab item depending on GoForward, skipping all
// the non-visible ones.
// If the search type is inmediate it will only search for the next
// inmediate tab
var
  T: TCubxTabToolbar;
  IV: TCubxItemViewer;
begin
  Result := nil;

  if GetTabToolbar(T) then begin
    IV := CubxFindItemViewer(T.View, Self);
    if Assigned(IV) then begin
      IV := CubxGetNextTabItemViewer(T.View, IV, GoForward, SearchType);
      if Assigned(IV) then
        Result := IV.Item as TCubxTabItem
    end;
  end;
end;

function TCubxTabItem.GetTabColor: TColor;
var
  T: TCubxTabToolbar;
begin
  Result := clBtnFace;
  if GetTabToolbar(T) then
    Result := T.TabColor;
end;

function TCubxTabItem.IsFirstVisible: Boolean;
var
  T: TCubxTabToolbar;
  IV: TCubxItemViewer;
begin
  Result := False;
  if GetTabToolbar(T) then begin
    IV := CubxFindItemViewer(T.View, Self);
    if Assigned(IV) then
      Result := T.View.NextSelectable(nil, True) = IV;
  end;
end;

function TCubxTabItem.IsFirstVisibleTab: Boolean;
var
  T: TCubxTabToolbar;
begin
  if GetTabToolbar(T) then
    Result := not Assigned(GetNextTab(False, sivtNormal))
  else
    Result := False;
end;

function TCubxTabItem.IsLastVisibleTab: Boolean;
var
  T: TCubxTabToolbar;
begin
  if GetTabToolbar(T) then
    Result := not Assigned(GetNextTab(True, sivtNormal))
  else
    Result := False;
end;

function TCubxTabItem.GetTabToolbar(out TabToolbar: TCubxTabToolbar): Boolean;
var
  C: TComponent;
begin
  C := GetParentComponent;
  if Assigned(C) and (C is TCubxTabToolbar) then
    TabToolbar := C as TCubxTabToolbar
  else
    TabToolbar := nil;
  Result := Assigned(TabToolbar);
end;

procedure TCubxTabItem.ToggleControl;
begin
  // Do nothing: the Control property is the tab sheet, and its visibility
  // is set by the tab set's active index
end;

// ===========================================================================
{ TCubxTabItemViewer }
// ===========================================================================

procedure TCubxTabItemViewer.CalcSize(const Canvas: TCanvas; var AWidth,
  AHeight: Integer);
var
  TabMaxSize: Integer;
begin
  inherited CalcSize(Canvas, AWidth, AHeight);

  if IsOnTabToolbar and not Item.Anchored then begin
    TabMaxSize := TCubxTabToolbar(View.Window).TabMaxSize;
    if TabMaxSize > 0 then
      if IsRotated then begin
        if AHeight > PPIScale(TabMaxSize) then
          AHeight := PPIScale(TabMaxSize);
      end
      else begin
        if AWidth > PPIScale(TabMaxSize) then
          AWidth := PPIScale(TabMaxSize);
      end;
  end;
end;

function TCubxTabItemViewer.CorrectTabRect(ARect: TRect): TRect;
// Offsets the rect to give a pushed effect on the tabs
begin
  Result := ARect;
  if not Item.Checked then
    case TabPosition of
      ttpTop:    OffsetRect(Result, 0, PPIScale(2));
      ttpBottom: OffsetRect(Result, 0, -PPIScale(2));
    end;
end;

procedure TCubxTabItemViewer.DoDrawButton(ACanvas: TCanvas; ARect: TRect;
  ItemInfo: TCubxMenuItemInfo; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
var
  RightT: TCubxItemViewer;
  IsHoverItem: Boolean;
  R: TRect;
  Position: TCubxTabPosition;
begin
  inherited DoDrawButton(ACanvas, ARect, ItemInfo, PaintStage, PaintDefault);

  if (PaintStage = pstPrePaint) and PaintDefault then begin
    PaintDefault := False;
    IsHoverItem := (ItemInfo.State = sknsHotTrack) or
      (ItemInfo.State = sknsCheckedAndHotTrack);
    Position := TabPosition;

    // Match the bottom of the tab with the bottom of the tab set
    case Position of
      ttpTop:    ARect.Bottom := ARect.Bottom + PPIScale(1);
      ttpBottom: ARect.Top := ARect.Top - PPIScale(1);
    end;
    R := ARect;

    { NOTE: the legacy design branches on the skin type here. sknNone only:
      the hover/skin-options condition and the themed border-painting
      branches (which also read the docked border size and look up the
      inmediate left/right tabs) are skin-engine cases and are dropped;
      a checked tab is drawn as a tab, an unchecked one falls to the
      separator path. }
    if Item.Checked then begin
      case Position of
        ttpTop:    Inc(R.Bottom, PPIScale(5));
        ttpBottom: Dec(R.Top, PPIScale(5));
      end;
      DrawTab(ACanvas, R, Item.Enabled, Item.Checked, IsHoverItem, Position);
    end
    else begin
      // Draw the separators
      RightT := CubxGetNextTabItemViewer(View, Self, True,
        sivtInmediateSkipNonVisible);
      if Assigned(RightT) and not RightT.Item.Checked then
        DrawTab(ACanvas, R, Item.Enabled, Item.Checked, IsHoverItem,
          Position, True);
    end;
  end;
end;

procedure TCubxTabItemViewer.DoDrawCaption(ACanvas: TCanvas;
  ClientAreaRect: TRect; AState: TCubxSkinStatesType; var ACaption: string;
  var CaptionRect: TRect; var CaptionFormat: Cardinal; IsTextRotated: Boolean;
  const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
begin
  // Offset the rect to give a pushed effect on the tabs
  CaptionRect := CorrectTabRect(CaptionRect);
  inherited DoDrawCaption(ACanvas, ClientAreaRect, AState, ACaption,
    CaptionRect, CaptionFormat, IsTextRotated, PaintStage, PaintDefault);
end;

procedure TCubxTabItemViewer.DoDrawImage(ACanvas: TCanvas;
  AState: TCubxSkinStatesType; const PaintStage: TCubxPaintStage;
  var AImageList: TCustomImageList; var AImageIndex: Integer; var ARect: TRect;
  var PaintDefault: Boolean);
begin
  // Offset the rect to give a pushed effect on the tabs
  ARect := CorrectTabRect(ARect);
  inherited DoDrawImage(ACanvas, AState, PaintStage, AImageList, AImageIndex,
    ARect, PaintDefault);
end;

procedure TCubxTabItemViewer.DoDrawTabCloseButton(ACanvas: TCanvas;
  AState: TCubxSkinStatesType; const PaintStage: TCubxPaintStage;
  var AImageList: TCustomImageList; var AImageIndex: Integer; var ARect: TRect;
  var PaintDefault: Boolean);
begin
  TCubxTabItem(Item).DoDrawTabCloseButton(ACanvas, AState, PaintStage,
    AImageList, AImageIndex, ARect, PaintDefault);
end;

procedure TCubxTabItemViewer.DrawBottomBorder(ACanvas: TCanvas; ARect: TRect);
var
  CR, R: TRect;
  Position: TCubxTabPosition;
  B: TBitmap;
  DockedBorderSize: Integer;
begin
  if not IsOnTabToolbar then Exit;
  // safe cast given IsOnTabToolbar
  DockedBorderSize := TCubxTabToolbar(View.Window).DockedBorderSize;

  Position := TabPosition;
  CR := ARect;

  case Position of
    ttpTop:
      Inc(CR.Bottom, DockedBorderSize);
    ttpBottom:
      Dec(CR.Top, DockedBorderSize);
  end;

  { NOTE: the legacy design grows the left/right borders here when a themed
    skin is active and a neighbouring tab exists; sknNone only draws the
    border strip. }

  B := TBitmap.Create;
  try
    // Larger than CR
    B.SetSize(CR.Right - CR.Left, CR.Bottom - CR.Top + DockedBorderSize * 2);
    R := CubxRect(0, 0, B.Width, B.Height);
    DrawTab(B.Canvas, R, True, True, False, Position, False);

    { NOTE: the legacy design builds these rects with Bounds(); the port has
      no Bounds counterpart - CubxRect takes the bottom edge directly. }
    case Position of
      ttpTop:
        // Copy from Y = 0
        R := CubxRect(0, 0, CR.Right - CR.Left, CR.Bottom - CR.Top);
      ttpBottom:
        // Copy from Y = DockedBorderSize
        R := CubxRect(0, DockedBorderSize, CR.Right - CR.Left,
          (CR.Bottom - CR.Top) + DockedBorderSize * 2);
    end;

    ACanvas.CopyRect(CR, B.Canvas, R);
  finally
    B.Free;
  end;
end;

procedure TCubxTabItemViewer.DrawItemRightImage(ACanvas: TCanvas; ARect: TRect;
  ItemInfo: TCubxMenuItemInfo);
var
  PaintDefault: Boolean;
  ImgList: TCustomImageList;
  ImgIndex: Integer;
  PatternColor: TColor;
begin
  if IsOnTabToolbar then begin
    if not IsTabCloseButtonVisible then
      Exit;

    GetTabCloseButtonImgList(ImgList, ImgIndex);
    // Offset the rect to give a pushed effect on the tabs
    ARect := CorrectTabRect(ARect);

    ItemInfo.Pushed := False;
    ItemInfo.Checked := False;
    if ItemInfo.Enabled then
      if FTabCloseButtonState = sknsHotTrack then
        ItemInfo.State := sknsHotTrack
      else begin
        ItemInfo.Enabled := False;
        ItemInfo.State := sknsDisabled;
      end;

    PaintDefault := True;
    DoDrawTabCloseButton(ACanvas, ItemInfo.State, pstPrePaint, ImgList,
      ImgIndex, ARect, PaintDefault);
    if PaintDefault and Assigned(ImgList) and
      (FTabCloseButtonState = sknsHotTrack) then
      if (ImgList = CubxMDIButtonsImgList) or
        ((ImgIndex >= 0) and (ImgIndex < ImgList.Count)) then
        CubxDrawXPMenuItem(View.Window, ACanvas, ARect, ItemInfo);

    PaintDefault := True;
    if ImgList = CubxMDIButtonsImgList then begin
      PatternColor := GetTextColor(ItemInfo.State);
      // NOTE: the legacy design reads the window control's current PPI here;
      // the port uses the DPI helper (same idiom as the skin-items unit).
      CubxDrawGlyphPattern(ACanvas, ARect, TCubxGlyphPattern(ImgIndex),
        PatternColor, CubxGetControlDPI(View.Window));
    end
    else
      DoDrawTabCloseButton(ACanvas, ItemInfo.State, pstPostPaint, ImgList,
        ImgIndex, ARect, PaintDefault);
    if PaintDefault and Assigned(ImgList) and (ImgIndex >= 0) and
      (ImgIndex < ImgList.Count) then
      CubxDrawXPMenuItemImage(ACanvas, ARect, ItemInfo, ImgList, ImgIndex);
  end;
end;

procedure TCubxTabItemViewer.DrawTab(ACanvas: TCanvas; ARect: TRect;
  AEnabled, AChecked, AHoverItem: Boolean; Position: TCubxTabPosition;
  ASeparator: Boolean);
begin
  if ASeparator then begin
    ARect.Left := ARect.Right - PPIScale(2);
    CubxDrawXPMenuSeparator(View.Window, ACanvas, ARect, False, True,
      CubxGetControlDPI(View.Window));
  end
  else begin
    ACanvas.Brush.Color := Item.TabColor;
    CubxDrawXPTab(View.Window, ACanvas, ARect, AEnabled, AChecked,
      AHoverItem, False, Position, CubxGetControlDPI(View.Window));
  end;
end;

function TCubxTabItemViewer.GetItem: TCubxTabItem;
begin
  Result := TCubxTabItem(inherited Item);
end;

function TCubxTabItemViewer.GetRightImageRect: TRect;
var
  RightGlyphSize: TSize;
  R: TRect;
begin
  RightGlyphSize := GetRightImageSize;
  R := BoundsRect;
  InflateRect(R, -PPIScale(4), -PPIScale(4));  // Apply borders

  Result.Left := R.Right - RightGlyphSize.cx;
  Result.Right := Result.Left + RightGlyphSize.cx;
  Result.Top := R.Top + (R.Bottom - R.Top - RightGlyphSize.cy) div 2;
  Result.Bottom := Result.Top + RightGlyphSize.cy;

  // Offset the rect to give a pushed effect on the tabs
  Result := CorrectTabRect(Result);
end;

function TCubxTabItemViewer.GetRightImageSize: TSize;
var
  IL: TCustomImageList;
  I: Integer;
begin
  Result.cx := 0;
  Result.cy := 0;
  GetTabCloseButtonImgList(IL, I);
  if Assigned(IL) then
    if IL = CubxMDIButtonsImgList then begin
      Result.cx := PPIScale(15);
      Result.cy := PPIScale(15);
    end
    else
      if (I >= 0) and (I < IL.Count) then
        // NOTE: mirrors the legacy design argument - the item's own image
        // list; outside the fallback path it is the same list the
        // close-button lookup returned.
        Result := CubxGetScaledVirtualImageListSize(View.Window,
          GetImageList);
end;

procedure TCubxTabItemViewer.GetTabCloseButtonImgList(
  var AImageList: TCustomImageList; var AImageIndex: Integer);
var
  T: TCubxTabToolbar;
begin
  AImageList := nil;
  AimageIndex := -1;
  if IsOnTabToolbar then begin
    T := TCubxTabToolbar(View.Window);
    if T.TabCloseButton <> tcbNone then begin
      AImageList := GetImageList;
      AImageIndex := T.TabCloseButtonImageIndex;
      if not Assigned(AImageList) or (AImageIndex < 0) or
        (AImageIndex >= AImageList.Count) then begin
        AImageList := CubxMDIButtonsImgList;
        AImageIndex := 0;
      end;
    end;
  end;
end;

function TCubxTabItemViewer.GetTabPosition: TCubxTabPosition;
begin
  if IsOnTabToolbar then
    Result := TCubxTabToolbar(View.Window).TabPosition
  else
    Result := ttpTop;
end;

function TCubxTabItemViewer.GetTextColor(
  AState: TCubxSkinStatesType): TColor;
begin
  Result := Item.FontSettings.Color;
  if Result = clNone then begin
    if View.Window is TCubxTabToolbar then
      Result := TCubxSkinToolbarAccess(View.Window).GetItemsTextColor(AState);
    { NOTE: the legacy design falls back to the skin engine's tab text colour
      here; the skin engine is not ported, so the toolbar's colour stands. }
  end;
end;

procedure TCubxTabItemViewer.InternalMouseMove(Shift: TShiftState; X,
  Y: Integer);
begin
  inherited InternalMouseMove(Shift, X, Y);
  UpdateTabCloseButtonState(CubxPoint(X, Y));
end;

function TCubxTabItemViewer.IsOnTabToolbar: Boolean;
begin
  Result := Assigned(View.Window) and (View.Window is TCubxTabToolbar);
end;

function TCubxTabItemViewer.IsTabCloseButtonVisible: Boolean;
var
  T: TCubxTabToolbar;
begin
  Result := False;
  if IsOnTabToolbar then begin
    T := TCubxTabToolbar(View.Window);
    case T.TabCloseButton of
      tcbAll:
        Result := True;
      tcbActive:
        if Item.Checked then
          Result := True;
      tcbOnHotTrack:
        if Item.Checked or (View.Selected = Self) then
          Result := True;
    end;
  end;
end;

procedure TCubxTabItemViewer.Leaving;
var
  R: TRect;
begin
  inherited Leaving;
  if FTabCloseButtonState = sknsHotTrack then begin
    FTabCloseButtonState := sknsNormal;
    R := GetRightImageRect;
    InvalidateRect(View.Window.Handle, @R, True);
  end;
end;

procedure TCubxTabItemViewer.MouseMove(X, Y: Integer);
var
  P: TPoint;
begin
  // The base viewer's MouseMove is only called when the modal handler is
  // active, that is when the mouse button is being clicked.
  // We need to update the tab close button state.
  inherited MouseMove(X, Y);

  // Correct the params: the base viewer's MouseMove is called by the
  // toolbar's modal mouse loop with incorrect param values
  P := CubxPoint(X, Y);
  Inc(P.X, BoundsRect.Left);
  Inc(P.Y, BoundsRect.Top);
  UpdateTabCloseButtonState(P);
end;

procedure TCubxTabItemViewer.MouseUp(X, Y: Integer;
  MouseWasDownOnMenu: Boolean);
begin
  inherited MouseUp(X, Y, MouseWasDownOnMenu);
  if Assigned(Item) and Item.Enabled and Item.Visible then begin
    // Close the tab if the close button is pressed
    if (TabCloseButtonState = sknsHotTrack) and IsTabCloseButtonVisible then
      Item.TabClose;
  end;
end;

procedure TCubxTabItemViewer.UpdateTabCloseButtonState(
  MousePosition: TPoint);
var
  R: TRect;
  NewState: TCubxSkinStatesType;
begin
  if FTabCloseButtonState in [sknsNormal, sknsHotTrack] then begin
    if not Item.Enabled then begin
      FTabCloseButtonState := sknsDisabled;
      Exit;
    end;
    R := GetRightImageRect;
    if PtInRect(R, MousePosition) then
      NewState := sknsHotTrack
    else
      NewState := sknsNormal;
    if NewState <> FTabCloseButtonState then begin
      FTabCloseButtonState := NewState;
      InvalidateRect(View.Window.Handle, @R, True);
    end;
  end;
end;

// ===========================================================================
{ TCubxTabToolbarDock }
// ===========================================================================

procedure TCubxTabToolbarDock.DoDrawBackground(ACanvas: TCanvas;
  ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  inherited DoDrawBackground(ACanvas, ARect, PaintStage, PaintDefault);
  { NOTE: the legacy design adds a themed override here - under the Windows
    default theme it repaints the area with the button-face system colour
    because the tab toolbar has no themed background of its own. The port
    reports sknNone only (the themed branch never fires), so the override
    reduces to the inherited call. }
end;

// ===========================================================================
{ TCubxTabToolbarView }
// ===========================================================================

procedure TCubxTabToolbarView.BeginUpdate;
var
  T: TCubxTabToolbar;
begin
  if (FUpdating = 0) and (Owner is TCubxTabToolbar) then begin
    T := TCubxTabToolbar(Owner);
    if Assigned(T.FOwnerTabControl) then
      { NOTE: the legacy design broadcasts the redraw suppression to the
        owner tab control's handle unguarded - mirrored (an unallocated
        handle would raise; in practice the tab control owns a window by
        the time updates run). }
      SendMessage(T.FOwnerTabControl.Handle, WM_SETREDRAW, 0, 0);
  end;
  inherited BeginUpdate;
end;

procedure TCubxTabToolbarView.EndUpdate;
var
  T: TCubxTabToolbar;
begin
  inherited EndUpdate;
  if (FUpdating = 0) and (Owner is TCubxTabToolbar) then begin
    T := TCubxTabToolbar(Owner);
    if Assigned(T.FOwnerTabControl) then begin
      SendMessage(T.FOwnerTabControl.Handle, WM_SETREDRAW, 1, 0);
      T.FOwnerTabControl.InvalidateBackground(True);
    end;
  end;
end;

// ===========================================================================
{ TCubxTabToolbar }
// ===========================================================================

constructor TCubxTabToolbar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FHiddenTabs := TCubxItemCacheCollection.Create(TCubxItemCache);
  if Owner is TCubxCustomTabSet then
    FOwnerTabControl := Owner as TCubxCustomTabSet
  else
    FOwnerTabControl := nil;
  FActiveTabIndex := -1;
  FActiveTabVisibleOnResize := True;
  FTabBackgroundBorders := False;
  FTabAutofitMaxSize := 200;
  FTabCloseButtonImageIndex := -1;
  FTabColor := clBtnFace;
  FTabMaxSize := -1;
  FTabPosition := ttpTop;
end;

destructor TCubxTabToolbar.Destroy;
begin
  FHiddenTabs.Free;
  inherited;
end;

procedure TCubxTabToolbar.DoItemNotification(Ancestor: TCubxItem;
  Relayed: Boolean; AAction: TCubxItemChangedAction; Index: Integer;
  Item: TCubxItem);
var
  Tab: TCubxTabItem;
  IV: TCubxItemViewer;
  R: TRect;
begin
  inherited DoItemNotification(Ancestor, Relayed, AAction, Index, Item);
  if AAction = tbicInvalidateAndResize then begin
    // Invalidate the NC area, draw the bottom border of the active tab
    // Instead of invalidating every time, save the Rect that needs to be
    // drawn (bottom border of the active tab) and see if it needs to be
    // repainted
    if not IsItemMoving then begin
      Tab := ActiveTab;
      if Assigned(Tab) and Tab.Visible then begin
        IV := CubxFindItemViewer(View, Tab);
        if Assigned(IV) then begin
          R := IV.BoundsRect;
          if not EqualRect(FActiveTabRect, R) then
            InvalidateNC;
        end;
      end;
    end;
  end;
end;

function TCubxTabToolbar.DoMouseWheelDown(Shift: TShiftState;
  MousePos: TPoint): Boolean;
begin
  Result := inherited DoMouseWheelDown(Shift, MousePos);
  if not Result then
    ScrollLeft;
end;

function TCubxTabToolbar.DoMouseWheelUp(Shift: TShiftState;
  MousePos: TPoint): Boolean;
begin
  Result := inherited DoMouseWheelUp(Shift, MousePos);
  if not Result then
    ScrollRight;
end;

procedure TCubxTabToolbar.InternalDrawBackground(ACanvas: TCanvas;
  ARect: TRect; PaintOnNCArea: Boolean; PaintBorders: Boolean);
var
  B: TBitmap;
  R, DestR: TRect;
  Tab: TCubxTabItem;
  IV: TCubxItemViewer;
  PrevDelta, NextDelta: Integer;
begin
  // Draw on NC area of the toolbar:
  // 1) Left border of the first tab if it's active
  // 2) Bottom border of the tab set
  if PaintOnNCArea and Assigned(FOwnerTabControl) then begin
    B := TBitmap.Create;
    try
      B.SetSize(ARect.Right - ARect.Left, ARect.Bottom - ARect.Top);
      R := CubxRect(0, 0, B.Width, B.Height);
      { NOTE: the legacy design delegates the background to the shared
        toolbar painter (skin-component aware); the port base carries its
        own sknNone background painting, so the inherited call stands.
        The borders flag is always False here: the legacy design ANDs the tab
        background-borders field with a skin-type test that never passes
        under sknNone-only. }
      inherited InternalDrawBackground(B.Canvas, R, PaintOnNCArea, False);

      // Draw the bottom border of the active tab
      Tab := ActiveTab;
      if Assigned(Tab) and Tab.Visible then begin
        IV := CubxFindItemViewer(View, Tab);
        if Assigned(IV) then begin
          FActiveTabRect := IV.BoundsRect;
          DestR := IV.BoundsRect;
          // Add the toolbar margins to DestR
          OffsetRect(DestR, DockedBorderSize, DockedBorderSize);
          // Draw the bottom border (and the left border if it's the first
          // active tab)
          TCubxTabItemViewer(IV).DrawBottomBorder(B.Canvas, DestR);
        end;

        // Exclude clip rect of the bottom borders
        // Do not scale borders!
        { NOTE: the legacy design grows the clip rect by one pixel per side
          for the themed styles; the port reports sknNone only, so the
          deltas stay positive. The legacy design also excludes the clip rect
          whenever the active tab is visible, even when its viewer was
          not found (the rect then holds stale values) - mirrored as-is. }
        PrevDelta := 1;
        NextDelta := 1;
        if FTabPosition = ttpTop then
          ExcludeClipRect(B.Canvas.Handle, DestR.Left + PrevDelta,
            R.Bottom - DockedBorderSize, DestR.Right - NextDelta,
            R.Bottom + DockedBorderSize * 2)
        else
          ExcludeClipRect(B.Canvas.Handle, DestR.Left + PrevDelta,
            R.Top + DockedBorderSize, DestR.Right - NextDelta,
            R.Top - DockedBorderSize * 2);
      end;

      // Draw the bottom border of the tabs pane
      // We just need the top or bottom borders, instead of painting the
      // whole tab control background just paint a 10 pixel height area,
      // don't need to scale
      { NOTE: the legacy design builds the strip with Bounds() (left/top/
        width/height); the port computes the edges (CubxRect). }
      if FTabPosition = ttpTop then
        DestR := CubxRect(R.Left, R.Bottom - DockedBorderSize,
          R.Left + (R.Right - R.Left), R.Bottom - DockedBorderSize + 10)
      else
        DestR := CubxRect(R.Left, R.Top - (10 - DockedBorderSize),
          R.Left + (R.Right - R.Left), R.Top - (10 - DockedBorderSize) + 10);
      CubxDrawXPTabControlBackground(Self, B.Canvas, DestR, Color,
        FTabPosition = ttpBottom);

      ACanvas.Draw(ARect.Left, ARect.Top, B);
    finally
      B.Free;
    end;
  end
  else begin
    { NOTE: same delegation as the NC branch above - the inherited base
      paints the sknNone background. }
    inherited InternalDrawBackground(ACanvas, ARect, PaintOnNCArea, False);
  end;
end;

procedure TCubxTabToolbar.InvalidateActiveTab;
var
  Tab: TCubxTabItem;
  IV: TCubxItemViewer;
begin
  Tab := ActiveTab;
  if Assigned(Tab) then begin
    IV := CubxFindItemViewer(View, Tab);
    if Assigned(IV) then
      View.Invalidate(IV);
  end;
end;

procedure TCubxTabToolbar.InvalidateNC;
begin
  if not IsUpdating and not (tstResizing in FState) and HandleAllocated then
    RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or RDW_FRAME);
end;

function TCubxTabToolbar.GetActiveTab: TCubxTabItem;
var
  Item: TCubxItem;
begin
  Result := nil;
  if Assigned(Items) and (FActiveTabIndex > -1) and (Items.Count > 0) and
    (FActiveTabIndex < Items.Count) then
  begin
    Item := Items[FActiveTabIndex];
    if not (csDestroying in Item.ComponentState) and
      (Item is TCubxTabItem) and Assigned(Item.Parent) then
      Result := Items[FActiveTabIndex] as TCubxTabItem;
  end;
end;

function TCubxTabToolbar.GetTabsCount(VisibleOnly: Boolean): Integer;
var
  I: Integer;
  IV: TCubxItemViewer;
begin
  Result := 0;
  for I := 0 to View.ViewerCount - 1 do begin
    IV := View.Viewers[I];
    if IV.Item is TCubxTabItem then
      if VisibleOnly then begin
        if IV.Item.Visible then Inc(Result);
      end
      else
        Inc(Result);
  end;
end;

function TCubxTabToolbar.GetViewClass: TCubxToolbarViewClass;
begin
  Result := TCubxTabToolbarView;
end;

procedure TCubxTabToolbar.Autofit;
var
  I, TabsCount, TabsWidth, TabsArea, NonTabsArea, RightAlignWidth: Integer;
  IV: TCubxItemViewer;
  R: TRect;
  DPI: Integer;
begin
  if not FTabAutofit or IsUpdating or (Items.Count = 0) then Exit;

  DPI := CubxGetControlDPI(Self);
  View.ValidatePositions;
  { NOTE: the view property is typed to the base view; the update
    counter lives on the skin view - the port base casts the same way. }
  TCubxSkinToolbarView(View).BeginUpdate;
  try
    // Make all the clipped items visible
    for I := 0 to FHiddenTabs.Count - 1 do
      FHiddenTabs.Items[I].Item.Visible := True;
    FHiddenTabs.Clear;

    TabsCount := 0;
    TabsWidth := 0;
    NonTabsArea := 0;
    RightAlignWidth := 0;

    // Get TabsCount and NonTabsArea
    for I := 0 to View.ViewerCount - 1 do begin
      IV := View.Viewers[I];
      if IV.Item.Visible then begin
        if IV.Item is TCubxTabItem then
          Inc(TabsCount)
        else
          if IV.Item is TCubxSkinRightAlignSpacerItem then
            Inc(RightAlignWidth, CubxPPIScale(20, DPI))
          else begin
            R := CubxGetBoundsRect(IV, Items);
            Inc(NonTabsArea, R.Right - R.Left);
          end;
      end;
    end;

    // Get TabsArea
    if TabsCount > 0 then begin
      TabsArea := CurrentDock.ClientWidth - CubxPPIScale(4, DPI) -
        NonTabsArea - RightAlignWidth;
      TabsWidth := TabsArea div TabsCount;
      if TabsWidth > CubxPPIScale(FTabAutofitMaxSize, DPI) then
        TabsWidth := CubxPPIScale(FTabAutofitMaxSize, DPI);
    end;

    // Get RightAlignWidth
    Inc(RightAlignWidth, CurrentDock.Width -
      ((TabsWidth * TabsCount) + NonTabsArea + RightAlignWidth));

    // Set TabsWidth and RightAlignWidth to the Items
    for I := 0 to View.ViewerCount - 1 do begin
      IV := View.Viewers[I];
      if IV.Item.Visible then begin
        if IV.Item is TCubxTabItem then
          TCubxTabItem(IV.Item).CustomWidth := TabsWidth
        else
          if IV.Item is TCubxSkinRightAlignSpacerItem then
            TCubxSkinRightAlignSpacerItem(IV.Item).CustomWidth :=
              RightAlignWidth - GetRightAlignMargin;
      end;
    end;
  finally
    TCubxSkinToolbarView(View).EndUpdate;
  end;
end;

procedure TCubxTabToolbar.RightAlignItems;
// Hide the Tab Items on resizing (only tab items!!!)
var
  I, J, W, H, VisibleTabsCount, iStart, iEnd: Integer;
  VisibleWidth, RightAlignedWidth, SpacerW, RightAlignedBorder: Integer;
  IV: TCubxItemViewer;
  Spacer: TCubxItemViewer;
  RightAlignedList: TList;
  IsRotated, IsFirstPartiallyVisible, CanHide: Boolean;
  DPI: Integer;
begin
  if (csDestroying in ComponentState) or (tstRightAligning in FState) or
    not Assigned(CurrentDock) or (Items.Count <= 0) or
    not Stretch or (ShrinkMode <> tbsmNone) or
    (CurrentDock.Width <= 0) or (CurrentDock.Height <= 0) or IsUpdating then
      Exit;

  if FTabAutofit then begin
    Autofit;
    Exit;
  end;

  { NOTE: when the component loads, a control item can have no valid
    bounds; right-aligning then would show the chevron item (the
    legacy design tracks this as an upstream issue). }
  for I := 0 to View.ViewerCount - 1 do begin
    IV := View.Viewers[I];
    if IV.Item is TCubxControlItem then
      if not IV.Show then
        Exit
      else
        if IV.BoundsRect.IsEmpty then
          Exit;
  end;

  DPI := CubxGetControlDPI(Self);
  FState := FState + [tstRightAligning];
  View.ValidatePositions;
  TCubxSkinToolbarView(View).BeginUpdate;
  RightAlignedList := TList.Create;
  try
    IsRotated := CurrentDock.Position in [dpLeft, dpRight];
    // Find the spacer and the right aligned items
    Spacer := CubxGetRightAlignedItems(View, RightAlignedList, IsRotated,
      VisibleWidth, RightAlignedWidth);
    if Assigned(Spacer) then begin
      SpacerW := Spacer.BoundsRect.Right - Spacer.BoundsRect.Left;
      RightAlignedBorder := CurrentDock.Width - CubxPPIScale(2, DPI) -
        RightAlignedWidth + SpacerW;
      VisibleWidth := VisibleWidth - SpacerW;
      SpacerW := CurrentDock.Width - VisibleWidth - CubxPPIScale(4, DPI);
    end
    else begin
      SpacerW := 0;
      RightAlignedBorder := CurrentDock.Width - CubxPPIScale(2, DPI);
    end;

    // Show items
    VisibleTabsCount := GetTabsCount(True);
    IsFirstPartiallyVisible := False;
    if VisibleTabsCount = 1 then begin
      if VisibleWidth > CurrentDock.Width - CubxPPIScale(2, DPI) then
        IsFirstPartiallyVisible := True;
    end;

    if not IsFirstPartiallyVisible then begin
      IV := View.NextSelectable(nil, True);
      if Assigned(IV) then begin
        iStart := IV.Index;
        iEnd := IV.Index;
      end
      else begin
        iStart := 0;
        iEnd := 0;
      end;
      // Show items from left side of the first visible tab
      for I := iStart downto 0 do begin
        IV := View.Viewers[I];
        if not IV.Item.Visible and
          (RightAlignedList.IndexOf(IV) = -1) then begin
          // If the item was hidden and can be showed remove it from the
          // HiddenList
          J := FHiddenTabs.IndexOf(IV.Item);
          if J > -1 then begin
            W := 0;
            H := 0;
            { NOTE: the legacy design measures through its own viewer access
              class; the port base uses the same idiom for this protected
              member (it is declared in another unit). }
            TCubxItemViewerAccess(IV).CalcSize(Canvas, W, H);
            VisibleWidth := VisibleWidth + W;
            if (VisibleTabsCount = 0) or (VisibleWidth <
              CurrentDock.Width - CubxPPIScale(2, DPI)) then begin
              SpacerW := SpacerW - W;
              FHiddenTabs.Delete(J);
              IV.Item.Visible := True;
              Inc(VisibleTabsCount);
            end
            else
              Break;
          end;
        end;
      end;
      // Show items from right side of the first visible tab
      for I := iEnd to View.ViewerCount - 1 do begin
        IV := View.Viewers[I];
        if not IV.Item.Visible and
          (RightAlignedList.IndexOf(IV) = -1) then begin
          // If the item was hidden and can be showed remove it from the
          // HiddenList
          J := FHiddenTabs.IndexOf(IV.Item);
          if J > -1 then begin
            W := 0;
            H := 0;
            TCubxItemViewerAccess(IV).CalcSize(Canvas, W, H);
            VisibleWidth := VisibleWidth + W;
            if (VisibleTabsCount = 0) or (VisibleWidth <
              CurrentDock.Width - CubxPPIScale(2, DPI)) then begin
              SpacerW := SpacerW - W;
              FHiddenTabs.Delete(J);
              IV.Item.Visible := True;
              Inc(VisibleTabsCount);
            end
            else
              Break;
          end;
        end;
      end;

      // Hide tab items
      if VisibleTabsCount > 1 then begin
        CanHide := False;
        for I := View.ViewerCount - 1 downto 0 do begin
          IV := View.Viewers[I];
          if (VisibleTabsCount > 1) and IV.Item.Visible and
            (RightAlignedList.IndexOf(IV) = -1) then begin
            if IV.BoundsRect.Right > RightAlignedBorder then
              CanHide := True;
            if CanHide and (IV is TCubxTabItemViewer) then begin
              W := IV.BoundsRect.Right - IV.BoundsRect.Left;
              // If the tab item can't be showed add it to the HiddenList
              SpacerW := SpacerW + (IV.BoundsRect.Right -
                IV.BoundsRect.Left);
              FHiddenTabs.Add(IV.Item);
              IV.Item.Visible := False;
              Dec(VisibleTabsCount);
              CanHide := False;
            end;
          end;
        end;
      end;
    end;

    // Resize the spacer
    { NOTE: the legacy design reaches CustomWidth through an item access
      class; the port's CustomWidth is public, so the skin-viewer cast is
      enough (the right-align helper only ever returns the skin spacer
      viewer). }
    if Assigned(Spacer) then
      TCubxSkinItemViewer(Spacer).Item.CustomWidth := SpacerW;

    View.UpdatePositions;
  finally
    RightAlignedList.Free;
    TCubxSkinToolbarView(View).EndUpdate;
    FState := FState - [tstRightAligning];
  end;
end;

procedure TCubxTabToolbar.TabClose(ATab: TCubxTabItem);
begin
  ATab.TabClose;
end;

procedure TCubxTabToolbar.MakeVisible(ATab: TCubxTabItem);
var
  TabIV, FirstIV, LastIV: TCubxItemViewer;
  I: Integer;
  Spacer: TCubxItemViewer;
begin
  if (Items.Count > 1) and Assigned(ATab) and (ATab.Visible = False) then begin
    { NOTE: the port base's view lookup raises when the item is missing;
      the nil-returning local helper stands in. The legacy design dereferences
      the found viewer unguarded - mirrored. }
    TabIV := CubxFindItemViewer(View, ATab);
    FirstIV := View.NextSelectable(nil, True);

    // LastIV minus the right aligned items
    Spacer := CubxGetFirstRightAlignSpacer(View);
    if Assigned(Spacer) then
      LastIV := View.NextSelectable(Spacer, False)
    else
      LastIV := View.NextSelectable(nil, False);

    if Assigned(FirstIV) and Assigned(LastIV) then begin
      for I := 0 to View.ViewerCount - 1 do begin
        if TabIV.Index >= FirstIV.Index then
          ScrollRight
        else
          ScrollLeft;
        if TabIV.Item.Visible then
          Break;
      end;
    end;
  end;
end;

procedure TCubxTabToolbar.Scroll(ToRight: Boolean);
var
  FirstIV, LastIV: TCubxItemViewer;
  I, VisibleWidth: Integer;
  Spacer: TCubxItemViewer;
  DPI: Integer;

  function ProcessScroll(IV: TCubxItemViewer): Boolean;
  var
    IVIndex, ClippedIndex, VisibleTabsCount, W, H: Integer;
  begin
    Result := False;

    ClippedIndex := FHiddenTabs.IndexOf(IV.Item);
    if Assigned(IV) and (ClippedIndex > -1) then begin
      Result := True; // a clipped tab was found
      BeginUpdate;
      try
        VisibleTabsCount := GetTabsCount(True);
        // Try to hide all the necessary tabs
        W := 0;
        H := 0;
        TCubxItemViewerAccess(IV).CalcSize(Canvas, W, H);
        if ToRight then begin
          while Assigned(FirstIV) and (VisibleWidth + W >=
            CurrentDock.ClientWidth - CubxPPIScale(2, DPI)) do begin
            VisibleWidth := VisibleWidth -
              (FirstIV.BoundsRect.Right - FirstIV.BoundsRect.Left);
            FHiddenTabs.Add(FirstIV.Item);
            FirstIV.Item.Visible := False;
            FirstIV := CubxGetNextTabItemViewer(View, FirstIV, True,
              sivtNormal);
            Dec(VisibleTabsCount);
          end
        end
        else begin
          while Assigned(LastIV) and (VisibleWidth + W >=
            CurrentDock.ClientWidth - CubxPPIScale(2, DPI)) do begin
            VisibleWidth := VisibleWidth -
              (LastIV.BoundsRect.Right - LastIV.BoundsRect.Left);
            FHiddenTabs.Add(LastIV.Item);
            LastIV.Item.Visible := False;
            LastIV := CubxGetNextTabItemViewer(View, LastIV, False,
              sivtNormal);
            Dec(VisibleTabsCount);
          end;
        end;

        // Try to show all the necessary clipped tabs
        IVIndex := IV.Index;
        while Assigned(IV) and (ClippedIndex > -1) and
          ((VisibleTabsCount = 0) or (VisibleWidth + W <=
          CurrentDock.ClientWidth - CubxPPIScale(2, DPI))) do begin
          VisibleWidth := VisibleWidth + W;
          IV.Item.Visible := True;
          FHiddenTabs.Delete(ClippedIndex);
          Inc(VisibleTabsCount);

          if ToRight then
            Inc(IVIndex)
          else
            Dec(IVIndex);

          if (IVIndex > -1) and (IVIndex < View.ViewerCount) then begin
            IV := View.Viewers[IVIndex];
            ClippedIndex := FHiddenTabs.IndexOf(IV.Item);
            W := 0;
            H := 0;
            TCubxItemViewerAccess(IV).CalcSize(Canvas, W, H);
          end
          else
            Break;
        end;
      finally
        EndUpdate;
      end;
    end;
  end;

begin
  DPI := CubxGetControlDPI(Self);
  if (Items.Count > 1) and not FTabAutofit then begin
    // Find the first Tab
    FirstIV := CubxGetNextTabItemViewer(View, nil, True, sivtNormal);

    // Get the VisibleWidth
    LastIV := View.NextSelectable(nil, False);
    if not Assigned(LastIV) then Exit;
    VisibleWidth := LastIV.BoundsRect.Right;

    // LastIV minus the right aligned items
    Spacer := CubxGetFirstRightAlignSpacer(View);
    if Assigned(Spacer) then begin
      VisibleWidth := VisibleWidth -
        (Spacer.BoundsRect.Right - Spacer.BoundsRect.Left);
      LastIV := View.NextSelectable(Spacer, False);
    end;
    if Assigned(LastIV) and not (LastIV.Item is TCubxTabItem) then
      LastIV := CubxGetNextTabItemViewer(View, LastIV, False, sivtNormal);

    if Assigned(FirstIV) and Assigned(LastIV) then begin
      if ToRight then begin
        // Find the first clipped tab from the right side of the tab set
        for I := LastIV.Index + 1 to View.ViewerCount - 1 do
          if ProcessScroll(View.Viewers[I]) then
            Break;
      end
      else begin
        // Find the first clipped tab from the left side of the tab set
        for I := FirstIV.Index - 1 downto 0 do
          if ProcessScroll(View.Viewers[I]) then
            Break;
      end;
    end;
  end;
end;

procedure TCubxTabToolbar.ScrollLeft;
begin
  Scroll(False);
end;

procedure TCubxTabToolbar.ScrollRight;
begin
  Scroll(True);
end;

procedure TCubxTabToolbar.ScrollState(out CanScrollToLeft,
  CanScrollToRight: Boolean);
var
  FirstIV, LastIV: TCubxItemViewer;
  I, ClippedIndex: Integer;
  Spacer: TCubxItemViewer;
begin
  CanScrollToLeft := False;
  CanScrollToRight := False;
  if (FHiddenTabs.Count > 0) and not FTabAutofit then begin
    // Find the first Tab
    FirstIV := CubxGetNextTabItemViewer(View, nil, True, sivtNormal);

    if Assigned(FirstIV) then begin
      // Find the first clipped tab from the left side of the tab set
      for I := FirstIV.Index - 1 downto 0 do begin
        ClippedIndex := FHiddenTabs.IndexOf(View.Viewers[I].Item);
        if ClippedIndex > -1 then begin
          CanScrollToLeft := True;
          Break;
        end;
      end;
    end;

    // Find the last visible Tab minus the right aligned items
    Spacer := CubxGetFirstRightAlignSpacer(View);
    LastIV := CubxGetNextTabItemViewer(View, Spacer, False, sivtNormal);

    // Find the first clipped tab from the right side of the tab set
    if Assigned(LastIV) then begin
      for I := LastIV.Index + 1 to View.ViewerCount - 1 do begin
        ClippedIndex := FHiddenTabs.IndexOf(View.Viewers[I].Item);
        if ClippedIndex > -1 then begin
          CanScrollToRight := True;
          Break;
        end;
      end;
    end;
  end;
end;

procedure TCubxTabToolbar.SetActiveTabIndex(Value: Integer);
var
  ATab, APrevTab: TCubxTabItem;
  I: Integer;
begin
  if not Assigned(FOwnerTabControl) then Exit;

  if (Value > -1) and (Value < Items.Count) and
    not (csDestroying in Items[Value].ComponentState) then begin
    if not (Items[Value] is TCubxTabItem) then
      Value := FActiveTabIndex;
  end
  else
    Value := -1;

  if (Value <> FActiveTabIndex) and
    FOwnerTabControl.CanActiveTabChange(FActiveTabIndex, Value) then
  begin
    I := FActiveTabIndex;
    FActiveTabIndex := Value;

    // Hide the previous TabSheet
    if (I > -1) and (I < Items.Count) and
      not (csDestroying in Items[I].ComponentState) and
      (Items[I] is TCubxTabItem) then
    begin
      APrevTab := Items[I] as TCubxTabItem;
      APrevTab.Checked := False;
      if Assigned(APrevTab.Control) then
        APrevTab.Control.Visible := False;
    end;

    // Check the item and invalidate NC
    if FActiveTabIndex > -1 then begin
      // Show the TabSheet
      ATab := Items[FActiveTabIndex] as TCubxTabItem;
      ATab.Checked := True;
      if Assigned(ATab.Control) then begin
        ATab.Control.Visible := True;
        ATab.Control.BringToFront;
      end;
      MakeVisible(ATab);
    end;
    FOwnerTabControl.DoActiveTabChange(FActiveTabIndex);
    InvalidateNC;
  end;
end;

procedure TCubxTabToolbar.SetTabCloseButton(const Value: TCubxTabCloseButton);
begin
  if FTabCloseButton <> Value then begin
    FTabCloseButton := Value;
    View.InvalidatePositions;
    RightAlignItems;
    InvalidateNC;
  end;
end;

procedure TCubxTabToolbar.SetTabCloseButtonImageIndex(const Value: Integer);
begin
  if FTabCloseButtonImageIndex <> Value then begin
    FTabCloseButtonImageIndex := Value;
    Invalidate;
  end;
end;

procedure TCubxTabToolbar.SetTabAutofit(const Value: Boolean);
begin
  if FTabAutofit <> Value then begin
    FTabAutofit := Value;
    if FTabAutofit then begin
      Autofit;
      InvalidateNC;
    end;
  end;
end;

procedure TCubxTabToolbar.SetTabAutofitMaxSize(const Value: Integer);
begin
  if FTabAutofitMaxSize <> Value then begin
    FTabAutofitMaxSize := Value;
    if FTabAutofit then Autofit;
  end;
end;

procedure TCubxTabToolbar.SetTabBackgroundBorders(const Value: Boolean);
begin
  if FTabBackgroundBorders <> Value then begin
    FTabBackgroundBorders := Value;
    InvalidateNC;
  end;
end;

procedure TCubxTabToolbar.SetTabColor(const Value: TColor);
begin
  if FTabColor <> Value then begin
    FTabColor := Value;
    { NOTE: the legacy design skips the repaint while the skin engine is
      active; the port reports sknNone only, so the repaint always runs. }
    Invalidate;
    InvalidateNC;
  end;
end;

procedure TCubxTabToolbar.SetTabMaxSize(const Value: Integer);
begin
  if FTabMaxSize <> Value then begin
    FTabMaxSize := Value;
    View.InvalidatePositions;
    RightAlignItems;
    InvalidateNC;
  end;
end;

procedure TCubxTabToolbar.SetTabPosition(const Value: TCubxTabPosition);
begin
  if FTabPosition <> Value then
    FTabPosition := Value;
end;

procedure TCubxTabToolbar.CMDesignHitTest(var Message: TCMDesignHitTest);
var
  P: TPoint;
  IV: TCubxItemViewer;
  Shift: TShiftState;
begin
  // Allow left-clicks on TabItems at design time
  Shift := KeysToShiftState(Message.Keys);
  if (csDesigning in ComponentState) and (ssLeft in Shift) and
    Assigned(View) then begin
    P := SmallPointToPoint(Message.Pos);
    IV := View.ViewerFromPoint(P);
    if Assigned(IV) and Assigned(IV.Item) and (IV.Item is TCubxTabItem) then
      IV.Item.Click;
  end;
  { NOTE: no inherited call - the port chain has no design-hit-test
    handler (LCL only declares the message type and constant); the
    legacy design's inherited chain reaches a themed-handler base that does
    not exist here. }
end;

function TCubxTabToolbar.CanDragCustomize(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer): Boolean;
var
  IV: TCubxItemViewer;
  TabIV: TCubxTabItemViewer;
begin
  Result := False;
  FBeginDragIV := nil;

  if not (csDesigning in ComponentState) and (Button = mbLeft) then begin
    IV := CubxGetItemViewerFromPoint(Items, View, CubxPoint(X, Y));
    if Assigned(IV) and (IV is TCubxTabItemViewer) and Assigned(IV.Item) and
      IV.Item.Enabled and IV.Item.Visible then begin
      // Close the tab if the close button is pressed
      TabIV := TCubxTabItemViewer(IV);
      if (TabIV.TabCloseButtonState = sknsHotTrack) and
        TabIV.IsTabCloseButtonVisible then begin
        // Do nothing, let the tab viewer's MouseUp handle the close
      end
      else begin
        // Click the item on mouse down
        if not IV.Item.Checked then begin
          Result := True; // Bypass the inherited mouse down
          IV.Item.Click;
          if Assigned(OnMouseDown) then
            OnMouseDown(Self, Button, Shift, X, Y);
        end;
        // Drag reorder
        if FTabDragReorder and not IsCustomizing and
          IV.Item.Checked then begin
          Result := True; // Bypass the inherited mouse down
          FBeginDragIV := IV;
          BeginDrag(False, CubxPPIScale(2, CubxGetControlDPI(Self)));
        end;
      end;
    end
    else
      Result := inherited CanDragCustomize(Button, Shift, X, Y);
  end;
end;

procedure TCubxTabToolbar.DoStartDrag(var DragObject: TDragObject);
begin
  if FTabDragReorder and Assigned(FBeginDragIV) and
    Assigned(FBeginDragIV.Item) and
    (FBeginDragIV is TCubxTabItemViewer) then begin
    DragObject := TCubxTabItemDragObject.Create(Self, FBeginDragIV.Item);
    inherited DoStartDrag(DragObject);
  end
  else
    inherited DoStartDrag(DragObject);
end;

procedure TCubxTabToolbar.DragOver(Source: TObject; X, Y: Integer;
  State: TDragState; var Accept: Boolean);
var
  D: TCubxTabItemDragObject;
  DestIV, RightAlignIV: TCubxItemViewer;
  OrigItem: TCubxItem;
  OrigPos, DestPos, RightAlignPos: Integer;
begin
  inherited DragOver(Source, X, Y, State, Accept);

  if FTabDragReorder and Assigned(Source) and
    (Source is TCubxTabItemDragObject) then begin
    D := Source as TCubxTabItemDragObject;
    OrigItem := D.SouceItem;
    OrigPos := OrigItem.Parent.IndexOf(OrigItem);

    // Move the dragging item in the toolbar
    if OrigItem.Parent = Items then begin
      Accept := True;
      CubxGetDropPosItemViewer(Items, View, CubxPoint(X, Y), OrigPos,
        DestIV, DestPos);
      RightAlignIV := CubxGetFirstRightAlignSpacer(View);
      if Assigned(RightAlignIV) then
        RightAlignPos := Items.IndexOf(RightAlignIV.Item)
      else
        RightAlignPos := -CubxPPIScale(1, CubxGetControlDPI(Self));
      if (OrigPos <> DestPos) and (DestPos > -1) and
        (DestPos < Items.Count) and (OrigItem <> DestIV.Item) and
        not ((RightAlignPos > -1) and (DestPos >= RightAlignPos)) then
      begin
        if FOwnerTabControl.CanActiveTabReorder(OrigPos, DestPos) then begin
          BeginItemMove;
          TCubxSkinToolbarView(View).BeginUpdate;
          try
            // The item is the active tab, we need to update the
            // ActiveTabIndex
            // Just set the internal value because the page didn't change
            FActiveTabIndex := DestPos;
            Items.Move(OrigPos, DestPos);
            FOwnerTabControl.DoActiveTabReorder(DestPos);
          finally
            TCubxSkinToolbarView(View).EndUpdate;
            EndItemMove;
            InvalidateNC;
          end;
        end;
      end;
    end;
  end;
end;

procedure TCubxTabToolbar.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
var
  IV: TCubxItemViewer;
begin
  if FTabCloseMiddleClick and (Button = mbMiddle) then begin
    IV := View.ViewerFromPoint(CubxPoint(X, Y));
    if Assigned(IV) and (IV is TCubxTabItemViewer) then begin
      TCubxTabItem(IV.Item).TabClose;
    end;
  end;

  inherited MouseUp(Button, Shift, X, Y);
end;

// ===========================================================================
{ TCubxTabSheet }
// ===========================================================================

procedure TCubxTabSheet.AdjustClientRect(var Rect: TRect);
var
  Margin, XPMargin: Integer;
begin
  inherited AdjustClientRect(Rect);

  if Assigned(FTabControl) then begin
    Margin := 2;
    XPMargin := 2;
    { NOTE: the legacy design widens the bottom margin when the active
      skin is an XP-style one; the port has no skin engine (the skin
      type always reports none) - the margin stays at the default. }
    Inc(Rect.Left, Margin);
    Dec(Rect.Right, XPMargin);
    case FTabControl.TabPosition of
      ttpTop: Dec(Rect.Bottom, XPMargin);
      ttpBottom: Inc(Rect.Top, XPMargin);
    end;
  end;
end;

constructor TCubxTabSheet.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Color := clBtnFace;
  Align := alClient;
  Visible := False;
end;

procedure TCubxTabSheet.DefineProperties(Filer: TFiler);
begin
  inherited;
  Filer.DefineProperty('TabItem', @ReadItemName, @WriteItemName, True);
end;

destructor TCubxTabSheet.Destroy;
begin
  { If the item is still assigned, the sheet was removed from the form
    at design time or freed at runtime: the tab control's deletion
    path did not run, so run it here to free the item and drop the
    sheet from the pages list. }
  if Assigned(FItem) then
    if Assigned(FTabControl) and
      not (csDestroying in FTabControl.ComponentState) then
      FTabControl.TabDeleting(FItem, False);

  FTabControl := nil;
  FItem := nil;
  inherited;
end;

procedure TCubxTabSheet.DrawBackground(ACanvas: TCanvas; ARect: TRect);
var
  DPI: Integer;
begin
  if Assigned(FTabControl) and Visible then begin
    if FTabControl.TabVisible then begin
      DPI := CubxGetControlDPI(Self);
      case FTabControl.TabPosition of
        ttpTop: Dec(ARect.Top, CubxPPIScale(4, DPI));
        ttpBottom: Inc(ARect.Bottom, CubxPPIScale(4, DPI));
      end;
    end;
    FTabControl.DrawBackground(ACanvas, ARect);
  end;
end;

procedure TCubxTabSheet.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if Operation = opRemove then
    if AComponent = FPrevFocused then
      FPrevFocused := nil;
end;

procedure TCubxTabSheet.VisibleChanging;
begin
  if not (csDesigning in ComponentState) then
    if Visible then begin
      { The tab sheet will be hidden - save the focused control. }
      if Assigned(FPrevFocused) then
        FPrevFocused.RemoveFreeNotification(Self);
      CubxIsFocused(Self, FPrevFocused);
      if Assigned(FPrevFocused) then begin
        { NOTE: the legacy design also accepts the VCL radio-group base
          here and in the show handler below; the port has no VCL
          counterpart and tests its own radio-group base only. }
        if Assigned(FPrevFocused.Parent) then
          if FPrevFocused.Parent is TCubxCustomRadioGroup then
            FPrevFocused := FPrevFocused.Parent;
        FPrevFocused.FreeNotification(Self);
      end;
    end;

  inherited;
end;

procedure TCubxTabSheet.CMVisiblechanged(var Message: TLMessage);
begin
  if not (csDesigning in ComponentState) then
    if Visible then begin
      { The tab sheet was shown: focus the previously focused control,
        or the first child. }
      if Assigned(FPrevFocused) then begin
        FPrevFocused.RemoveFreeNotification(Self);
        if CubxCanFocus(FPrevFocused) then
          if FPrevFocused is TCubxCustomRadioGroup then
            CubxFocusFirstChild(FPrevFocused)
          else
            FPrevFocused.SetFocus;
        FPrevFocused := nil;
      end
      else
        CubxFocusFirstChild(Self);
    end;

  inherited;
end;

function TCubxTabSheet.GetCaption: string;
begin
  if Assigned(FItem) then Result := FItem.Caption
  else Result := '';
end;

function TCubxTabSheet.GetImageIndex: Integer;
begin
  if Assigned(FItem) then Result := FItem.ImageIndex
  else Result := -1;
end;

function TCubxTabSheet.GetTabVisible: Boolean;
begin
  if Assigned(FItem) then Result := FItem.Visible
  else Result := False;
end;

procedure TCubxTabSheet.SetCaption(const Value: string);
begin
  if Assigned(FItem) then FItem.Caption := Value;
end;

procedure TCubxTabSheet.SetImageIndex(const Value: Integer);
begin
  if Assigned(FItem) then FItem.ImageIndex := Value;
end;

procedure TCubxTabSheet.SetTabVisible(const Value: Boolean);
begin
  if Assigned(FItem) then FItem.Visible := Value;
end;

procedure TCubxTabSheet.ReadItemName(Reader: TReader);
begin
  case Reader.NextValue of
    vaLString, vaString:
      FItemName := Reader.ReadString;
  end;
end;

procedure TCubxTabSheet.WriteItemName(Writer: TWriter);
begin
  if Assigned(Item) then
    FItemName := Item.Name;
  Writer.WriteString(FItemName);
end;

procedure TCubxTabSheet.ReadState(Reader: TReader);
var
  C: TComponent;
  TC: TCubxCustomTabControl;
begin
  { The tab sheet is being created from the stream: set the initial
    TabControl/Item values and add the sheet to the parent tab
    control's pages list. }
  inherited ReadState(Reader);
  if Reader.Parent is TCubxCustomTabControl then begin
    { Set the tab control. }
    TC := TCubxCustomTabControl(Reader.Parent);
    TabControl := TC;
    { Set the item and add the sheet to the tab control's pages. }
    if not Assigned(FItem) and (FItemName <> '') then begin
      C := Owner.FindComponent(FItemName);
      if Assigned(C) and (C is TCubxTabItem) then begin
        FItem := C as TCubxTabItem;
        FItem.Control := Self;
        if TC.FPages.IndexOf(Self) = -1 then
          TC.FPages.Add(Self);
      end;
    end;
  end;
end;

// ===========================================================================
{ TCubxCustomTabSet }
// ===========================================================================

constructor TCubxCustomTabSet.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FTabVisible := True;
  Width := 289;
  Height := FDock.Height + CubxDefaultBorderSize;  // Do not scale
  FToolbar.Items.RegisterNotification(@ItemNotification);
end;

destructor TCubxCustomTabSet.Destroy;
begin
  FToolbar.Items.UnregisterNotification(@ItemNotification);
  inherited;
end;

procedure TCubxCustomTabSet.DefineProperties(Filer: TFiler);
begin
  inherited;
  Filer.DefineProperty('HiddenItems', @ReadHiddenItems,
    @WriteHiddenItems, True);
end;

procedure TCubxCustomTabSet.ReadHiddenItems(Reader: TReader);
begin
  if Reader.ReadValue = vaCollection then
    Reader.ReadCollection(Toolbar.FHiddenTabs);
end;

procedure TCubxCustomTabSet.Resize;
begin
  inherited;
  // Make the selected tab always visible
  if ActiveTabVisibleOnResize and not TabAutofit then begin
    Toolbar.RightAlignItems;
    MakeVisible(ActiveTab);
  end;
end;

procedure TCubxCustomTabSet.WriteHiddenItems(Writer: TWriter);
begin
  Writer.WriteCollection(Toolbar.FHiddenTabs);
end;

procedure TCubxCustomTabSet.Loaded;
var
  I: Integer;
  CacheCollection: TCubxItemCacheCollection;
  Cache: TCubxItemCache;
  C: TComponent;
begin
  ActiveTabIndex := FLoadingActiveIndex;

  inherited;
  { Read the hidden-tabs collection and fill the item property of its
    entries, reading the name from the stream. }
  CacheCollection := Toolbar.FHiddenTabs;
  if Assigned(CacheCollection) then
    for I := CacheCollection.Count - 1 downto 0 do begin
      Cache := CacheCollection[I];
      if not Assigned(Cache.Item) then begin
        if Cache.Name = '' then
          CacheCollection.Delete(I)
        else begin
          C := Owner.FindComponent(Cache.Name);
          if Assigned(C) and (C is TCubxItem) then begin
            Cache.Item := C as TCubxItem;
            { If the item is visible the entry is not valid - delete
              it. }
            if Cache.Item.Visible then
              CacheCollection.Delete(I);
          end;
        end;
      end;
    end;

  if TabAutofit then
    Toolbar.Autofit;
end;

function TCubxCustomTabSet.GetDockClass: TCubxSkinDockClass;
begin
  Result := TCubxTabToolbarDock;
end;

function TCubxCustomTabSet.GetToolbarClass: TCubxSkinToolbarClass;
begin
  Result := TCubxTabToolbar;
end;

function TCubxCustomTabSet.Add(ACaption: string): TCubxTabItem;
var
  I: Integer;
  SpacerIV: TCubxItemViewer;
begin
  Result := TCubxTabItem.Create(Self);
  try
    Result.Caption := ACaption;
    SpacerIV := CubxGetFirstRightAlignSpacer(View);

    if Assigned(SpacerIV) then begin
      I := Items.IndexOf(SpacerIV.Item);
      if I > -1 then
        Items.Insert(I, Result);
    end
    else
      Items.Add(Result);
  except
    Result.Free;
    Result := nil;
  end;
end;

function TCubxCustomTabSet.Insert(NewIndex: Integer;
  ACaption: string): TCubxTabItem;
begin
  Result := TCubxTabItem.Create(Self);
  try
    Result.Caption := ACaption;
    Items.Insert(NewIndex, Result);
  except
    Result.Free;
    Result := nil;
  end;
end;

procedure TCubxCustomTabSet.TabClick(ATab: TCubxTabItem);
begin
  { Clicking the tab checks it - the owner tab control's change gate
    runs first - and fires the item's click. }
  ATab.Click;
end;

procedure TCubxCustomTabSet.MakeVisible(ATab: TCubxTabItem);
begin
  if Assigned(FToolbar) then
    Toolbar.MakeVisible(ATab);
end;

procedure TCubxCustomTabSet.ScrollLeft;
begin
  if Assigned(FToolbar) then
    Toolbar.ScrollLeft;
end;

procedure TCubxCustomTabSet.ScrollRight;
begin
  if Assigned(FToolbar) then
    Toolbar.ScrollRight;
end;

procedure TCubxCustomTabSet.ScrollState(out ALeft, Right: Boolean);
begin
  if Assigned(FToolbar) then
    Toolbar.ScrollState(ALeft, Right);
end;

function TCubxCustomTabSet.GetActiveTab: TCubxTabItem;
begin
  if Assigned(FToolbar) then
    Result := Toolbar.ActiveTab
  else
    Result := nil;
end;

function TCubxCustomTabSet.GetActiveTabIndex: Integer;
begin
  if Assigned(FToolbar) then
    Result := Toolbar.ActiveTabIndex
  else
    Result := -1;
end;

function TCubxCustomTabSet.GetActiveTabVisibleOnResize: Boolean;
begin
  if Assigned(FToolbar) then
    Result := Toolbar.ActiveTabVisibleOnResize
  else
    Result := True;
end;

procedure TCubxCustomTabSet.SetActiveTabIndex(Value: Integer);
begin
  { While the component reads the stream the items are not created
    yet: save the value set at design time and use it once the form
    has finally loaded. }
  if csReading in ComponentState then
    FLoadingActiveIndex := Value
  else
    if Assigned(FToolbar) then
      Toolbar.ActiveTabIndex := Value;
end;

procedure TCubxCustomTabSet.SetActiveTabVisibleOnResize(
  const Value: Boolean);
begin
  if Assigned(FToolbar) then
    Toolbar.ActiveTabVisibleOnResize := Value;
end;

function TCubxCustomTabSet.GetTabCloseButton: TCubxTabCloseButton;
begin
  if Assigned(FToolbar) then
    Result := Toolbar.TabCloseButton
  else
    Result := tcbNone;
end;

procedure TCubxCustomTabSet.SetTabCloseButton(
  const Value: TCubxTabCloseButton);
begin
  if Assigned(FToolbar) then
    Toolbar.TabCloseButton := Value;
end;

function TCubxCustomTabSet.GetTabCloseButtonImageIndex: Integer;
begin
  if Assigned(FToolbar) then
    Result := Toolbar.TabCloseButtonImageIndex
  else
    Result := -1;
end;

procedure TCubxCustomTabSet.SetTabCloseButtonImageIndex(
  const Value: Integer);
begin
  if Assigned(FToolbar) then
    Toolbar.TabCloseButtonImageIndex := Value;
end;

function TCubxCustomTabSet.GetTabCloseMiddleClick: Boolean;
begin
  if Assigned(FToolbar) then
    Result := Toolbar.TabCloseMiddleClick
  else
    Result := False;
end;

procedure TCubxCustomTabSet.SetTabCloseMiddleClick(
  const Value: Boolean);
begin
  if Assigned(FToolbar) then
    Toolbar.TabCloseMiddleClick := Value;
end;

function TCubxCustomTabSet.GetTabAutofit: Boolean;
begin
  if Assigned(FToolbar) then
    Result := Toolbar.TabAutofit
  else
    Result := False;
end;

procedure TCubxCustomTabSet.SetTabAutofit(const Value: Boolean);
begin
  if Assigned(FToolbar) then
    Toolbar.TabAutofit := Value;
end;

function TCubxCustomTabSet.GetTabAutofitMaxSize: Integer;
begin
  { NOTE: the no-toolbar fallback returns -1 although the property
    default is 200 - mirrored. }
  if Assigned(FToolbar) then
    Result := Toolbar.TabAutofitMaxSize
  else
    Result := -1;
end;

procedure TCubxCustomTabSet.SetTabAutofitMaxSize(
  const Value: Integer);
begin
  if Assigned(FToolbar) then
    Toolbar.TabAutofitMaxSize := Value;
end;

function TCubxCustomTabSet.GetTabBackgroundBorders: Boolean;
begin
  { NOTE: the no-toolbar fallback returns True although the property
    default is False - mirrored. }
  if Assigned(FToolbar) then
    Result := Toolbar.TabBackgroundBorders
  else
    Result := True;
end;

procedure TCubxCustomTabSet.SetTabBackgroundBorders(
  const Value: Boolean);
begin
  if Assigned(FToolbar) then
    Toolbar.TabBackgroundBorders := Value;
end;

function TCubxCustomTabSet.GetTabBackgroundColor: TColor;
begin
  if Assigned(FToolbar) then
    Result := FToolbar.Color
  else
    Result := clNone;
end;

procedure TCubxCustomTabSet.SetTabBackgroundColor(const Value: TColor);
begin
  if Assigned(FToolbar) then
    FToolbar.Color := Value;
end;

function TCubxCustomTabSet.GetTabDragReorder: Boolean;
begin
  Result := False;
  if Assigned(FToolbar) then
    Result := Toolbar.TabDragReorder;
end;

procedure TCubxCustomTabSet.SetTabDragReorder(const Value: Boolean);
begin
  if Assigned(FToolbar) then
    Toolbar.TabDragReorder := Value;
end;

function TCubxCustomTabSet.GetTabMaxSize: Integer;
begin
  Result := -1;
  if Assigned(FToolbar) then
    Result := Toolbar.TabMaxSize;
end;

procedure TCubxCustomTabSet.SetTabMaxSize(const Value: Integer);
begin
  if Assigned(FToolbar) then
    Toolbar.TabMaxSize := Value;
end;

function TCubxCustomTabSet.GetTabToolbar: TCubxTabToolbar;
begin
  Result := FToolbar as TCubxTabToolbar;
end;

function TCubxCustomTabSet.GetTabPosition: TCubxTabPosition;
begin
  if Assigned(FToolbar) then
    Result := Toolbar.TabPosition
  else
    Result := ttpTop;
end;

procedure TCubxCustomTabSet.SetTabPosition(
  const Value: TCubxTabPosition);
var
  T: TCubxTabToolbar;
begin
  if Assigned(FToolbar) and Assigned(FDock) then begin
    T := Toolbar;
    if T.TabPosition <> Value then begin
      T.Visible := False;
      T.Parent := nil;
      T.TabPosition := Value;
      case Value of
        ttpTop: FDock.Position := dpTop;
        ttpBottom: FDock.Position := dpBottom;
      end;
      T.CurrentDock := FDock;
      T.Visible := True;

      InvalidateBackground;
    end;
  end;
end;

procedure TCubxCustomTabSet.SetTabVisible(const Value: Boolean);
begin
  if FTabVisible <> Value then begin
    FTabVisible := Value;
    if Assigned(FDock) then
      FDock.Visible := Value;
  end;
end;

function TCubxCustomTabSet.GetTabSetHeight: Integer;
begin
  if Assigned(FDock) then
    Result := FDock.Height
  else
    Result := 0;
end;

procedure TCubxCustomTabSet.DrawBackground(ACanvas: TCanvas;
  ARect: TRect);
begin
  CubxDrawXPTabControlBackground(Self, ACanvas, ARect, Color,
    TabPosition = ttpBottom);
end;

procedure TCubxCustomTabSet.ItemNotification(Ancestor: TCubxItem;
  Relayed: Boolean; AAction: TCubxItemChangedAction; Index: Integer;
  Item: TCubxItem);
var
  I: Integer;
  Tab: TCubxTabItem;
begin
  { NOTE: no ancestor of the port chain implements this method - the
    inherited call is a documented no-op (mirrored). }
  inherited;

  if Assigned(FToolbar) and not Relayed and not FToolbar.IsItemMoving then
    case AAction of
      tbicSubitemsBeginUpdate:
        begin
          { When a tab item is moved, the delete/insert change actions
            fire, but the associated tab sheet must not be recreated
            because its children would be destroyed: a move simply
            deletes and reinserts the item's legacy design in the items
            array - the item itself is not recreated. Detect the move
            and stop the sheet recreation. The action sequence for a
            move operation is:
            tbicSubitemsBeginUpdate    (FItemMoveCount = 1)
              tbicDeleting             (FItemMoveCount = 2)
              tbicSubitemsBeginUpdate  (FItemMoveCount = 1)
                tbicInserted           (FItemMoveCount = 0)
              tbicSubitemsEndUpdate    (FItemMoveCount = 0)
            tbicSubitemsEndUpdate      (FItemMoveCount = 0) }
          FItemMoveCount := 1;
          FItemMoved := nil;
        end;
      tbicSubitemsEndUpdate:
        begin
          { Destroy the tab sheet if the sequence was:
            tbicSubitemsBeginUpdate - tbicDeleting -
            tbicSubitemsEndUpdate }
          if FItemMoveCount = 2 then
            TabDeleting(FItemMoved);
          FItemMoveCount := 0;
          FItemMoved := nil;
        end;
      tbicInserted:
        if Assigned(Item) then begin
          { Update the index if a new item is inserted before the
            active tab index. }
          I := Items.IndexOf(Item);
          if (I > -1) and (I <= ActiveTabIndex) then begin
            FUpdatingIndex := True;
            try
              { Don't change the active tab index - just set the
                internal value, because the page didn't change. }
              Toolbar.FActiveTabIndex := Toolbar.FActiveTabIndex + 1;
            finally
              FUpdatingIndex := False;
            end;
          end;
          if Item is TCubxTabItem then
            TabInserted(Item as TCubxTabItem);
          InvalidateBackground;
          FItemMoveCount := 0;
          FItemMoved := nil;
        end;
      tbicDeleting:
        { The item viewer of the item is not valid - the view
          destroyed it. The items array still has the item. }
        if not (csDestroying in ComponentState) and Assigned(Item) then
        begin
          FUpdatingIndex := True;
          try
            Tab := nil;
            I := Items.IndexOf(Item);
            if I > -1 then begin
              if I < ActiveTabIndex then
                { Don't change the active tab index - just set the
                  internal value, because the page didn't change. }
                Toolbar.FActiveTabIndex := Toolbar.FActiveTabIndex - 1
              else
                if I = ActiveTabIndex then
                  if I = 0 then begin
                    if (Items.Count > 1) and
                      (Items[1] is TCubxTabItem) then begin
                      { The first tab was deleted: update the checked
                        tab on the tab-background invalidation. }
                      Tab := Items[1] as TCubxTabItem;
                      Tab.Click;
                    end
                    else
                      Toolbar.FActiveTabIndex := -1;
                  end
                  else begin
                    Dec(I);  // Previous tab
                    if (I > -1) and (I < Items.Count) and
                      (Items[I] is TCubxTabItem) then
                      SetActiveTabIndex(I)
                    else
                      Toolbar.FActiveTabIndex := -1;
                  end;
            end;

            if Item is TCubxTabItem then
              if FItemMoveCount = 1 then begin
                FItemMoveCount := 2;
                FItemMoved := Item as TCubxTabItem;
              end
              else begin
                FItemMoveCount := 0;
                TabDeleting(Item as TCubxTabItem);
              end;

            if (csDesigning in ComponentState) or Assigned(Tab) then
              PostMessage(Handle, WM_CUBXINVALIDATETABBACKGROUND, 0, 0)
            else
              InvalidateBackground;
          finally
            FUpdatingIndex := False;
          end;
        end;
      tbicInvalidate:
        { When the item's checked property changes, reset the active
          tab index. }
        if not FUpdatingIndex and Assigned(Item) and
          (Item is TCubxTabItem) and Item.Checked and Item.Enabled then
        begin
          I := Items.IndexOf(Item);
          if I <> ActiveTabIndex then begin
            FUpdatingIndex := True;
            try
              SetActiveTabIndex(I);
            finally
              FUpdatingIndex := False;
            end;
          end;
        end;
    end;
end;

procedure TCubxCustomTabSet.TabDeleting(Item: TCubxTabItem;
  FreeTabSheet: Boolean);
begin
  if not (csDestroying in ComponentState) then
    ScrollLeft;
end;

procedure TCubxCustomTabSet.TabInserted(Item: TCubxTabItem);
var
  I: Integer;
  IV: TCubxItemViewer;
begin
  if not (csLoading in ComponentState) and Assigned(Item) and
    (Item is TCubxTabItem) then
    if Items.Count = 1 then
      Item.Click  // Select the first tab
    else begin
      { If the item is inserted after a hidden tab, hide it as well. }
      I := Items.IndexOf(Item) - 1;
      if I > -1 then
        if Toolbar.FHiddenTabs.IndexOf(Items[I]) > -1 then begin
          { NOTE: the legacy design looks the viewer up through the view
            directly; the port routes through the local helper (the
            pass 6.3 precedent). }
          IV := CubxFindItemViewer(View, Item);
          if Assigned(IV) then begin
            Toolbar.BeginUpdate;
            try
              Toolbar.FHiddenTabs.Add(Item);
              Item.Visible := False;
            finally
              Toolbar.EndUpdate;
            end;
          end;
        end;
    end;
end;

procedure TCubxCustomTabSet.CMColorchanged(var Message: TLMessage);
begin
  inherited;
  if Assigned(FToolbar) then
    Toolbar.TabColor := Color;
end;

procedure TCubxCustomTabSet.WMInvalidateTabBackground(
  var Message: TLMessage);
var
  Tab: TCubxTabItem;
  I: Integer;
begin
  if Assigned(FToolbar) then begin
    Tab := Toolbar.ActiveTab;
    if Assigned(Tab) then begin
      I := Items.IndexOf(Tab);
      FUpdatingIndex := True;
      try
        Toolbar.FActiveTabIndex := -1;
        SetActiveTabIndex(I);
      finally
        FUpdatingIndex := False;
      end;
    end;
    if HandleAllocated then
      RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_INVALIDATE or
        RDW_ALLCHILDREN);
  end;
end;

// ===========================================================================
{ TCubxCustomTabControl }
// ===========================================================================

constructor TCubxCustomTabControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  { NOTE: the legacy design carries a commented-out control-style
    adjustment for the control itself here (the empty sheet below
    gets the real adjustment) - mirrored as a note. }
  FPages := TList.Create;

  { The empty tab sheet hides the rest of the sheets when the active
    tab index is -1 at design time. }
  FEmptyTabSheet := TCubxTabSheet.Create(Self);
  FEmptyTabSheet.Parent := Self;
  FEmptyTabSheet.TabControl := Self;
  FEmptyTabSheet.Item := nil;
  FEmptyTabSheet.Visible := True;
  FEmptyTabSheet.BringToFront;
  FEmptyTabSheet.ControlStyle := FEmptyTabSheet.ControlStyle -
    [csAcceptsControls];

  Width := 289;
  Height := 193;
end;

destructor TCubxCustomTabControl.Destroy;
begin
  FPages.Free;
  inherited;
end;

procedure TCubxCustomTabControl.DoActiveTabChange(const ItemIndex: Integer);
begin
  if ItemIndex = -1 then begin
    FEmptyTabSheet.Visible := True;
    FEmptyTabSheet.BringToFront;
  end
  else
    FEmptyTabSheet.Visible := False;
  inherited;
end;

procedure TCubxCustomTabControl.RealignTabSheets;
var
  I, C: Integer;
begin
  if HandleAllocated then begin
    C := PagesCount;
    for I := 0 to C - 1 do
      Pages[I].Realign;
  end;
end;

function TCubxCustomTabControl.GetPage(Item: TCubxTabItem): TCubxTabSheet;
var
  I: Integer;
begin
  Result := nil;
  I := Items.IndexOf(Item);
  if (I > -1) and Assigned(Item.Control) and
    (Item.Control is TCubxTabSheet) then
    Result := Item.Control as TCubxTabSheet;
end;

function TCubxCustomTabControl.GetActivePage: TCubxTabSheet;
begin
  if ActiveTabIndex > -1 then
    Result := GetPage(Items[ActiveTabIndex] as TCubxTabItem)
  else
    Result := nil;
end;

procedure TCubxCustomTabControl.SetActivePage(const Value: TCubxTabSheet);
var
  I: Integer;
begin
  if Assigned(Value) and (FPages.IndexOf(Value) > -1) and
    Assigned(FToolbar) then begin
    I := FToolbar.Items.IndexOf(Value.Item);
    if I > -1 then
      ActiveTabIndex := I;
  end;
end;

function TCubxCustomTabControl.GetPages(Index: Integer): TCubxTabSheet;
begin
  Result := TCubxTabSheet(FPages[Index]);
end;

function TCubxCustomTabControl.GetPagesCount: Integer;
begin
  Result := FPages.Count;
end;

procedure TCubxCustomTabControl.TabInserted(Item: TCubxTabItem);
var
  T: TCubxTabSheet;
  I: Integer;
begin
  { Create a tab sheet and link it to the tab item - but only when
    the item is created at design time: items coming from the stream
    get their sheets streamed too, and the link is done by the
    sheet's read-state handling. }
  if (csLoading in ComponentState) or not Assigned(Item) then Exit;

  for I := 0 to FPages.Count - 1 do begin
    T := TCubxTabSheet(FPages[I]);
    if T.Item = Item then begin
      { NOTE: the raise after the exit is dead code in the legacy design -
        mirrored. }
      Exit;
      raise Exception.Create('TabSheet Already Exists');
    end;
  end;

  { NOTE: the design-time sheet names carry the Cubx prefix (the
    legacy design names carry its own library prefix). }
  { Find a unique name. }
  I := 1;
  while Owner.FindComponent('CubxTabSheet' + IntToStr(I)) <> nil do
    Inc(I);

  { The form owns the sheet - it streams it to the form stream. }
  T := TCubxTabSheet.Create(Owner);
  T.Name := 'CubxTabSheet' + IntToStr(I);
  T.Parent := Self;
  T.TabControl := Self;
  T.Item := Item;
  Item.Control := T;
  T.SendToBack;
  FPages.Add(T);

  inherited;
end;

procedure TCubxCustomTabControl.TabDeleting(Item: TCubxTabItem;
  FreeTabSheet: Boolean);
var
  I: Integer;
  T: TCubxTabSheet;
begin
  { The toolbar frees the items and the form frees the tab sheets. }
  if (csDestroying in ComponentState) or not Assigned(Item) then Exit;

  for I := 0 to FPages.Count - 1 do begin
    T := TCubxTabSheet(FPages[I]);
    if Assigned(T) and Assigned(T.Item) and (T.Item = Item) then begin
      FPages[I] := nil;
      FPages.Delete(I);
      if FreeTabSheet then begin
        T.Item := nil;
        T.Free;
      end
      else begin
        { Tab sheet deleted at design time - free the linked item. }
        T.Item.Free;
        T.Item := nil;
      end;
      Break;
    end;
  end;
end;

procedure TCubxCustomTabControl.WMSkinChange(var Message: TLMessage);
begin
  inherited;
  RealignTabSheets;
end;

end.