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

unit CubxSkinItems;

{$mode objfpc}{$H+}

{ Skin item engine: port of the legacy design skin-item family (the legacy design's
  item/viewer unit).

  Scope and naming notes:
  - The logic base is TCubxSkinCustomItem (the legacy design's custom-item
    base); TCubxSkinItem is the body-less republish mirror (the
    legacy design's plain item). Submenu and right-align spacer items
    inherit TCubxSkinItem.
  - The legacy design's right-align spacer item is ported as
    TCubxSkinRightAlignSpacerItem.
  - The item painter family (pass 8.5d+) carries the full dispatch:
    the sknNone plain paths, the sknWindows themed painting through
    the engine (LCL Themes surface) and the sknSkin painting through
    the skin options. The legacy design's Delphi-style branch label drops
    with the style backend (design decision 2); the Office XP/2003
    special cases are driven by the skin options (OfficeIcons /
    OfficeMenu / OfficePopup) and are mirrored.
  - Pass 4.5c additions: the edit-frame and rectangle painters
    (CubxDrawXPEditFrame, CubxDrawRectangle in two overloads) and the
    promoted item-info/menu painters (CubxFillItemInfo, CubxDrawXPMenuItem
    - implementation-private before 4.5c) serve the skin edit-item family
    in the editors unit. (CubxDrawRectangle moved to CubxSkins in pass
    8.2; the margin/state/text-color helpers moved to the engine members
    in pass 8.5.)
  - The CMHintShow hint machinery is ported (pass 8.5): the bitmap
    hint window + the stock hint bitmap + the viewer/popup dispatch
    handlers (the toolbar-level dispatch lives in CubxToolbar with the
    toolbar family, the text-object handler in CubxControls). The
    viewer-level DoDrawHint virtual and the popup MaximumImageSize
    were ported earlier with the tool-palette family; the compound
    items control lives in CubxToolbar with the skin toolbar family.
  - The port base has no DialogChar dispatch; TCubxSkinCustomItem keeps
    DialogChar virtual for API parity (no caller exists in the port yet).
  - TCubxSkinPopupWindow is minimal: the legacy design popup also paints
    themed backgrounds and handles hints; that arrives with the
    toolwindow phase.
  - The title-bar family (TCubxSkinTitleToolbar,
    TCubxSkinTitleBarButtonOptions, TCubxSkinCustomTitleBar and
    TCubxSkinTitleBar) is declared here although the legacy design keeps it
    with the item classes: the family depends on TCubxSkinButtonOptions,
    TCubxSkinSystemMenuItem and TCubxSkinPopupEvent from this unit, and
    CubxToolbar must not use this unit at interface level (split
    deviation from the legacy design's unit layout).
  - Dropped from the title-bar family: the application window-procedure
    hook (the LCL TApplication has no window handle), the
    CM_STYLECHANGED handler (the port has no such sender), the themed
    caption-region machinery (skin-engine phase), the title toolbar's
    text-colour override and the title button options' item-paint
    override (the ported bases already provide the needed behaviour).
  - The title bar hooks the parent form's window by subclassing its
    HWND (the LCL TControl.WindowProc is a relay, not a message
    dispatcher); the initial state application is deferred to a posted
    message so the form window cascade is not recreated mid-flight. }

interface

uses
  Windows, SysUtils, Classes, Graphics, Controls, Forms, ActnList,
  ImgList, Themes, Types, LCLType, LMessages, LCLIntf,
  CubxDpi, CubxCommon, CubxDock, CubxItem, CubxToolbar, CubxSkins;

const
  { Default GroupItem index used by TCubxRadioGroupItem's generated
    items (the legacy design keeps the same value). }
  CubxRadioGroupIndex = 8888;

  { Message sent to the PopupControl (and its children) after the skin
    popup closes, so they can refresh their state. The legacy design derives
    it from its CM_BASE (a VCL Messages-unit constant); the port has no
    CM_BASE, so the WM_APP convention is used instead (cf.
    WM_CUBXSKINCHANGE in CubxSkins). }
  CM_CUBXPOPUPCLOSE = WM_APP + 1111;

  { Internal message posted to a title bar by its CreateWnd override:
    the initial state application must run after the parent form's
    window cascade completes (recreating the form window inside the
    child-handle cascade is unsafe). }
  CM_CUBXTITLEBARACTIVATE = WM_APP + 1112;

  { Color-palette grid constants (the legacy design keeps the same values). }
  CubxCPDefaultCols = 8;
  CubxCPDefaultRows = 5;

type
  { Popup notification event (the legacy design's popup event type). Distinct from
    TCubxPopupEvent, the base item's OnPopup event. }
  TCubxSkinPopupEvent = procedure(Sender: TObject;
    PopupView: TCubxView) of object;

  { Radio-group fill-strings event: fills the string list that
    TCubxRadioGroupItem turns into the group's items. }
  TCubxRadioGroupFillStringsEvent = procedure(Sender: TObject;
    Strings: TStringList) of object;

  { ---------------------------------------------------------------- }
  { Action link                                                      }
  { ---------------------------------------------------------------- }

  { Declaration-only subclass kept for type identity with the legacy design's
    action-link class; descendants may specialize it. }
  TCubxSkinCustomItemActionLink = class(TCubxItemActionLink);

  { ---------------------------------------------------------------- }
  { Skin custom item: the logic base shared by every skin item       }
  { ---------------------------------------------------------------- }

  TCubxSkinCustomItem = class(TCubxItem)
  private
    FCaptionGlow: TCubxGlowDirection;
    FCaptionGlowColor: TColor;
    FAlignment: TAlignment;
    FAnchored: Boolean;
    FControl: TControl;
    FCustomWidth: Integer;
    FCustomHeight: Integer;
    FFontSettings: TCubxFontSettings;
    FMargins: Integer;
    FMinHeight: Integer;
    FMinWidth: Integer;
    FStretch: Boolean;
    FToolbarStylePopup: Boolean;
    FToolBoxPopup: Boolean;
    FWrapping: TCubxTextWrapping;
    FOnClosePopup: TNotifyEvent;
    FOnInitPopup: TCubxSkinPopupEvent;
    FOnDrawCaption: TCubxDrawTextEvent;
    FOnDrawHint: TCubxDrawHintEvent;
    FOnDrawItem: TCubxDrawItemEvent;
    FOnDrawImage: TCubxDrawImageEvent;
    procedure FontSettingsChanged(Sender: TObject);
    procedure SetAlignment(const Value: TAlignment);
    procedure SetAnchored(const Value: Boolean);
    procedure SetCaptionGlow(const Value: TCubxGlowDirection);
    procedure SetCaptionGlowColor(const Value: TColor);
    procedure SetControl(const Value: TControl);
    procedure SetCustomWidth(Value: Integer);
    procedure SetCustomHeight(Value: Integer);
    procedure SetFontSettings(const Value: TCubxFontSettings);
    procedure SetMargins(Value: Integer);
    procedure SetMinHeight(const Value: Integer);
    procedure SetMinWidth(const Value: Integer);
    procedure SetStretch(const Value: Boolean);
    procedure SetToolBoxPopup(const Value: Boolean);
    procedure SetWrapping(const Value: TCubxTextWrapping);
  protected
    procedure ActionChange(Sender: TObject; CheckDefaults: Boolean); override;
    function DialogChar(CharCode: Word): Boolean; virtual;
    procedure DoDrawAdjustFont(AFont: TFont;
      State: TCubxSkinStatesType); virtual;
    procedure DoDrawHint(AHintBitmap: TBitmap; var AHint: string;
      var PaintDefault: Boolean); virtual;
    procedure DoDrawButton(ACanvas: TCanvas; ARect: TRect;
      ItemInfo: TCubxMenuItemInfo; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); virtual;
    procedure DoDrawCaption(ACanvas: TCanvas; ClientAreaRect: TRect;
      State: TCubxSkinStatesType; var ACaption: string;
      var CaptionRect: TRect; var CaptionFormat: Cardinal;
      IsTextRotated: Boolean; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); virtual;
    procedure DoDrawImage(ACanvas: TCanvas; State: TCubxSkinStatesType;
      const PaintStage: TCubxPaintStage; var AImageList: TCustomImageList;
      var AImageIndex: Integer; var ARect: TRect;
      var PaintDefault: Boolean); virtual;
    procedure DoPopupShowingChanged(APopupWindow: TCubxPopupWindow;
      IsVisible: Boolean); virtual;
    function GetActionLinkClass: TCubxItemActionLinkClass; override;
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass; override;
    function GetPopupWindowClass: TCubxPopupWindowClass; override;
    procedure ToggleControl; virtual;
    procedure UpdateProps; virtual;
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;

    property Alignment: TAlignment read FAlignment write SetAlignment
      default taCenter;
    property CaptionGlow: TCubxGlowDirection read FCaptionGlow
      write SetCaptionGlow default gldNone;
    property CaptionGlowColor: TColor read FCaptionGlowColor
      write SetCaptionGlowColor default clYellow;
    property Control: TControl read FControl write SetControl;
    property FontSettings: TCubxFontSettings read FFontSettings
      write SetFontSettings;
    property Margins: Integer read FMargins write SetMargins default 0; { Unscaled }
    property MinHeight: Integer read FMinHeight write SetMinHeight
      default 0; { Unscaled }
    property MinWidth: Integer read FMinWidth write SetMinWidth
      default 0; { Unscaled }
    { Used on submenus }
    property ToolbarStylePopup: Boolean read FToolbarStylePopup
      write FToolbarStylePopup default False;
    { Used on submenus }
    property ToolBoxPopup: Boolean read FToolBoxPopup write SetToolBoxPopup
      default False;
    { Hidden: all items are stretched by default }
    property Stretch: Boolean read FStretch write SetStretch default True;
    property OnClosePopup: TNotifyEvent read FOnClosePopup
      write FOnClosePopup;
    property OnInitPopup: TCubxSkinPopupEvent read FOnInitPopup
      write FOnInitPopup;
    property OnDrawCaption: TCubxDrawTextEvent read FOnDrawCaption
      write FOnDrawCaption;
    property OnDrawHint: TCubxDrawHintEvent read FOnDrawHint
      write FOnDrawHint;
    property OnDrawImage: TCubxDrawImageEvent read FOnDrawImage
      write FOnDrawImage;
    property OnDrawItem: TCubxDrawItemEvent read FOnDrawItem
      write FOnDrawItem;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Click; override;
    procedure InitiateAction; override;
    procedure Invalidate;
    { NOTE: protected in the legacy design, whose toolbar and items share one
      unit (FPC allows cross-class protected access within a unit). This
      port splits them across units and FPC enforces visibility
      cross-unit (rule 34), so CubxToolbar's skin-toolbar bodies need
      them public. }
    property Anchored: Boolean read FAnchored write SetAnchored
      default False;
    property CustomWidth: Integer read FCustomWidth write SetCustomWidth
      default -1;
    property CustomHeight: Integer read FCustomHeight write SetCustomHeight
      default -1;
  published
    property Caption;
    property Hint;
    property Wrapping: TCubxTextWrapping read FWrapping write SetWrapping
      default twWrap;
  end;

  { ---------------------------------------------------------------- }
  { Skin root item: the skin parts of the root item. The plain        }
  { TCubxRootItem is body-less; these members are reached through     }
  { TCubxSkinPopupMenu.GetRootItemClass.                              }
  { ---------------------------------------------------------------- }

  TCubxSkinRootItem = class(TCubxRootItem)
  private
    FToolBoxPopup: Boolean;
    FOnInitPopup: TCubxSkinPopupEvent;
    FOnClosePopup: TNotifyEvent;
    procedure SetToolBoxPopup(const Value: Boolean);
  protected
    procedure DoPopupShowingChanged(APopupWindow: TCubxPopupWindow;
      IsVisible: Boolean); virtual;
    function GetPopupWindowClass: TCubxPopupWindowClass; override;
  public
    { NOTE: ToolBoxPopup is protected in the legacy design, whose root item
      and popup menu share one unit; the port splits them across units
      and FPC enforces visibility cross-unit (rule 34), so the popup-menu
      class in CubxToolWindow needs it public. }
    property ToolBoxPopup: Boolean read FToolBoxPopup write SetToolBoxPopup
      default False;
    property OnInitPopup: TCubxSkinPopupEvent read FOnInitPopup
      write FOnInitPopup;
    property OnClosePopup: TNotifyEvent read FOnClosePopup
      write FOnClosePopup;
  end;

  { ---------------------------------------------------------------- }
  { Bitmap hint window: the custom hint window the hint machinery     }
  { installs through the hint info; it paints the pre-rendered hint   }
  { bitmap the viewer/text-object handlers pass as the hint data.     }
  { ---------------------------------------------------------------- }

  TCubxBitmapHint = class(THintWindow)
  private
    FHintBitmap: TBitmap;
    { NOTE: the legacy design redeclares the base's private Activating
      field here; FPC allows the shadowing (probe-verified) and the
      base's own guard keeps working on its private copy. }
    FActivating: Boolean;
    procedure CMTextChanged(var Message: TMessage);
      message CM_TEXTCHANGED;
  protected
    procedure Paint; override;
  public
    property Activating: Boolean read FActivating;
    procedure ActivateHint(ARect: TRect; const AHint: string); override;
    procedure ActivateHintData(ARect: TRect; const AHint: string;
      AData: Pointer); override;
  end;

  { ---------------------------------------------------------------- }
  { Skin item viewer                                                 }
  { ---------------------------------------------------------------- }

  TCubxSkinItemViewer = class(TCubxItemViewer)
  private
    function GetItem: TCubxSkinCustomItem;
    { NOTE: the legacy design declares the handler with a TMessage parameter
      + the TCMHintShow cast (the viewer is reached through
      TObject.Dispatch, whose untyped var param is the record storage);
      mirrored. FPC has no automatic pointer dereference: the body
      spells the hint-info fields HintInfo^.X. }
    procedure CMHintShow(var Message: TMessage); message CM_HINTSHOW;
    procedure InternalCalcSize(const Canvas: TCanvas; CalcStretch: Boolean;
      var AWidth, AHeight: Integer);
  protected
    function IsOnToolBoxPopup: Boolean;

    { Custom painting methods }
    { NOTE: parameters are A-prefixed; an FPC parameter cannot shadow the
      inherited public State field of TCubxItemViewer (duplicate
      identifier). }
    procedure DoDrawAdjustFont(AFont: TFont;
      AState: TCubxSkinStatesType); virtual;
    procedure DoDrawButton(ACanvas: TCanvas; ARect: TRect;
      ItemInfo: TCubxMenuItemInfo; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); virtual;
    procedure DoDrawCaption(ACanvas: TCanvas; ClientAreaRect: TRect;
      AState: TCubxSkinStatesType; var ACaption: string;
      var CaptionRect: TRect; var CaptionFormat: Cardinal;
      IsTextRotated: Boolean; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); virtual;
    procedure DoDrawImage(ACanvas: TCanvas; AState: TCubxSkinStatesType;
      const PaintStage: TCubxPaintStage; var AImageList: TCustomImageList;
      var AImageIndex: Integer; var ARect: TRect;
      var PaintDefault: Boolean); virtual;
    procedure DoDrawHint(AHintBitmap: TBitmap; CursorPos: TPoint;
      var CursorRect: TRect; var AHint: string;
      var PaintDefault: Boolean); virtual;

    { Painting methods }
    function CaptionShown: Boolean; override;
    function GetImageShown: Boolean; virtual;
    function GetRightImageSize: TSize; virtual;
    function GetTextColor(AState: TCubxSkinStatesType): TColor; virtual;
    procedure DrawItemImage(ACanvas: TCanvas; ARect: TRect;
      ItemInfo: TCubxMenuItemInfo; ImgIndex: Integer); virtual;
    procedure DrawItemRightImage(ACanvas: TCanvas; ARect: TRect;
      ItemInfo: TCubxMenuItemInfo); virtual;
    procedure CalcSize(const Canvas: TCanvas; var AWidth,
      AHeight: Integer); override;
    procedure GetTextInfo(ACanvas: TCanvas; AState: TCubxSkinStatesType;
      out TextInfo: TCubxTextInfo);
    procedure Paint(const Canvas: TCanvas; const ClientAreaRect: TRect;
      IsSelected, IsPushed, UseDisabledShadow: Boolean); override;

  public
    { Hints }
    { NOTE: the legacy design keeps this protected — its toolbar dispatches
      from a same-unit sibling class (FPC allows same-unit protected
      access). Cross-unit from TCubxSkinToolbar.MouseMove it must be
      public (rule 34). The legacy design base leaves it empty (the tab
      viewer overrides it). }
    procedure InternalMouseMove(Shift: TShiftState; X, Y: Integer); virtual;
    { Hides the inherited TCubxItemViewer.IsToolbarStyle function }
    function IsToolbarStyle: Boolean;
    { Hides the inherited TCubxItemViewer.Item property }
    property Item: TCubxSkinCustomItem read GetItem;
  end;

  { ---------------------------------------------------------------- }
  { Skin item: body-less republish mirror                            }
  { ---------------------------------------------------------------- }

  TCubxSkinItem = class(TCubxSkinCustomItem)
  published
    property Action;
    property AutoCheck;
    property Checked;
    property DisplayMode;
    property Enabled;
    property GroupIndex;
    property HelpContext;
    property ImageIndex;
    { NOTE: the legacy design republishes ImageName here; the port base has
      no such property. }
    property Images;
    property InheritOptions;
    property MaskOptions;
    property Options;
    property RadioItem;
    property ShortCut;
    property Visible;
    property OnClick;
    property OnSelect;
    { TCubxSkinCustomItem properties }
    property Alignment;
    property Anchored;
    property CaptionGlow;
    property CaptionGlowColor;
    property Control;
    property CustomWidth;
    property CustomHeight;
    property FontSettings;
    property Margins;
    property MinHeight;
    property MinWidth;
    property OnDrawCaption;
    property OnDrawHint;
    property OnDrawImage;
    property OnDrawItem;
  end;

  { ---------------------------------------------------------------- }
  { Submenu item                                                     }
  { ---------------------------------------------------------------- }

  TCubxSkinSubmenuItem = class(TCubxSkinItem)
  private
    FHideEmptyPopup: Boolean;
    function GetDropdownCombo: Boolean;
    procedure SetDropdownCombo(Value: Boolean);
  public
    constructor Create(AOwner: TComponent); override;
  published
    property DropdownCombo: Boolean read GetDropdownCombo
      write SetDropdownCombo default False;
    { NOTE: the legacy design uses HideEmptyPopup to skip the fade animation
      of empty popups; kept for API parity, the animation is not ported. }
    property HideEmptyPopup: Boolean read FHideEmptyPopup
      write FHideEmptyPopup default False;
    property LinkSubitems;
    property SubMenuImages;
    property ToolbarStylePopup;
    property ToolBoxPopup;
    property OnPopup;
    property OnClosePopup;
    property OnInitPopup;
  end;

  { ---------------------------------------------------------------- }
  { Color item: paints a colour swatch instead of an image            }
  { ---------------------------------------------------------------- }

  TCubxSkinColorItem = class(TCubxSkinCustomItem)
  private
    FColor: TColor;
    procedure SetColor(Value: TColor);
  protected
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Color: TColor read FColor write SetColor default clWhite;
  end;

  TCubxSkinColorItemViewer = class(TCubxSkinItemViewer)
  protected
    { NOTE: A-prefixed parameters; an FPC parameter cannot shadow the
      inherited public State field of TCubxItemViewer. }
    procedure DoDrawImage(ACanvas: TCanvas; AState: TCubxSkinStatesType;
      const PaintStage: TCubxPaintStage; var AImageList: TCustomImageList;
      var AImageIndex: Integer; var ARect: TRect;
      var PaintDefault: Boolean); override;
    function GetImageShown: Boolean; override;
    function GetImageSize: TSize; override;
  end;

  { ---------------------------------------------------------------- }
  { Custom label item: base of the label item and the spacer         }
  { ---------------------------------------------------------------- }

  TCubxSkinCustomLabelItem = class(TCubxSkinCustomItem)
  protected
    function DialogChar(CharCode: Word): Boolean; override;
    procedure DoDrawButton(ACanvas: TCanvas; ARect: TRect;
      ItemInfo: TCubxMenuItemInfo; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); override;
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass; override;
    procedure ToggleControl; override;
    procedure UpdateProps; override;
    property Alignment default taLeftJustify;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TCubxSkinLabelItemViewer = class(TCubxSkinItemViewer)
  protected
    procedure CalcSize(const Canvas: TCanvas; var AWidth,
      AHeight: Integer); override;
    function DoExecute: Boolean; override;
  end;

  TCubxSkinLabelItem = class(TCubxSkinCustomLabelItem)
  published
    property Enabled;
    property ImageIndex;
    { NOTE: the legacy design republishes ImageName; skipped. }
    property Images;
    property InheritOptions;
    property MaskOptions;
    property Options;
    property Visible;
    property OnClick;
    { TCubxSkinCustomItem properties }
    property Alignment;
    property Anchored;
    property CaptionGlow;
    property CaptionGlowColor;
    property Control;
    property CustomWidth;
    property CustomHeight;
    property FontSettings;
    property Margins;
    property MinHeight;
    property MinWidth;
    property OnDrawCaption;
    property OnDrawHint;
    property OnDrawImage;
    property OnDrawItem;
  end;

  { ---------------------------------------------------------------- }
  { Separator item                                                   }
  { ---------------------------------------------------------------- }

  TCubxSkinSeparatorItem = class(TCubxSeparatorItem)
  protected
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass; override;
  end;

  TCubxSkinSeparatorItemViewer = class(TCubxSeparatorItemViewer)
  protected
    procedure Paint(const Canvas: TCanvas; const ClientAreaRect: TRect;
      IsSelected, IsPushed, UseDisabledShadow: Boolean); override;
    { NOTE: the legacy design viewer also has IsStatusBarSeparator (status
      toolbar repaint hook) and a CalcSize override; the status toolbar
      is out of scope and the inherited CalcSize already produces the
      PPIScale(10) menu / 6x6 toolbar sizes. }
  end;

  { ---------------------------------------------------------------- }
  { Right-align spacer item                                          }
  { ---------------------------------------------------------------- }

  TCubxSkinRightAlignSpacerItem = class(TCubxSkinCustomLabelItem)
  published
    property ImageIndex;
    { NOTE: the legacy design republishes ImageName; skipped. }
    property Images;
    property MaskOptions;
    property Options;
    property OnClick;
    { TCubxSkinCustomItem properties }
    property Alignment;
    property CaptionGlow;
    property CaptionGlowColor;
    property CustomWidth;
    property CustomHeight;
    property FontSettings;
    property OnDrawCaption;
    property OnDrawHint;
    property OnDrawImage;
    property OnDrawItem;
  end;

  { ---------------------------------------------------------------- }
  { Radio group item: fills itself from a string list                  }
  { ---------------------------------------------------------------- }

  { NOTE: the legacy design redeclares OnClick with its own field here; the
    port base TCubxItem already provides the same OnClick storage, so
    the inherited property is used instead. }
  TCubxRadioGroupItem = class(TCubxGroupItem)
  private
    FDefaultIndex: Integer;
    FLastClickedIndex: Integer;
    FOnFillStrings: TCubxRadioGroupFillStringsEvent;
    FOnUpdate: TNotifyEvent;
  protected
    FStrings: TStringList;
    procedure Loaded; override;
    procedure ItemClickEvent(Sender: TObject); virtual;
    procedure DoClick(AItem: TCubxSkinItem); virtual;
    procedure DoFillStrings; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Recreate;
    property DefaultIndex: Integer read FDefaultIndex write FDefaultIndex;
    property LastClickedIndex: Integer read FLastClickedIndex;
  published
    property OnFillStrings: TCubxRadioGroupFillStringsEvent
      read FOnFillStrings write FOnFillStrings;
    property OnUpdate: TNotifyEvent read FOnUpdate write FOnUpdate;
  end;

  { ---------------------------------------------------------------- }
  { Skin group item: a radio group that switches the active skin      }
  { ---------------------------------------------------------------- }

  TCubxSkinGroupItem = class(TCubxRadioGroupItem)
  private
    FOnSkinChange: TNotifyEvent;
    procedure WMCubxSkinChange(var Message: TLMessage);
      message WM_CUBXSKINCHANGE;
  protected
    procedure DoClick(AItem: TCubxSkinItem); override;
    procedure DoFillStrings; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DoSkinChange; virtual;
  published
    property OnSkinChange: TNotifyEvent read FOnSkinChange
      write FOnSkinChange;
  end;

  { ---------------------------------------------------------------- }
  { System-menu item: opens the form's system menu as an item list    }
  { ---------------------------------------------------------------- }

  TCubxSkinSystemMenuItem = class(TCubxSkinCustomItem)
  private
    FMDISystemMenu: Boolean;
    FShowSize: Boolean;
    procedure CommandClick(Sender: TObject);
  protected
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass; override;
    function GetSystemMenuParentForm: TCustomForm;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
  published
    property MDISystemMenu: Boolean read FMDISystemMenu write FMDISystemMenu
      default False;
    property ShowSize: Boolean read FShowSize write FShowSize default True;
  end;

  TCubxSkinSystemMenuItemViewer = class(TCubxSkinItemViewer)
  protected
    procedure CalcSize(const Canvas: TCanvas; var AWidth, AHeight: Integer); override;
    procedure Paint(const Canvas: TCanvas; const ClientAreaRect: TRect;
      IsSelected, IsPushed, UseDisabledShadow: Boolean); override;
  end;

  { ---------------------------------------------------------------- }
  { Tool palette family: a grid of image cells (the tool palette and
    the color palette built on it)                                  }
  { ---------------------------------------------------------------- }

  TCubxSkinRowColCount = 1..100;

  TCubxSkinTPGetCellHint = procedure(Sender: TObject; ACol, ARow: Integer;
    var AHint: string) of object;

  TCubxSkinTPDrawCellImage = procedure(Sender: TObject; ACanvas: TCanvas;
    ARect: TRect; ACol, ARow: Integer; Selected, HotTrack,
    Enabled: Boolean) of object;

  TCubxSkinTPCellClick = procedure(Sender: TObject; ACol, ARow: Integer;
    var Allow: Boolean) of object;

  TCubxSkinCPGetColorInfo = procedure(Sender: TObject; ACol, ARow: Integer;
    var Color: TColor; var Name: string) of object;

  TCubxSkinCustomToolPalette = class(TCubxSkinCustomItem)
  private
    FCustomImages: Boolean;
    FColCount: TCubxSkinRowColCount;
    FRowCount: TCubxSkinRowColCount;
    FSelectedCell: TPoint;
    FOnChange: TNotifyEvent;
    FOnCellClick: TCubxSkinTPCellClick;
    FOnDrawCellImage: TCubxSkinTPDrawCellImage;
    FOnGetCellHint: TCubxSkinTPGetCellHint;
    procedure SetSelectedCell(Value: TPoint);
  protected
    function DoCellClick(ACol, ARow: Integer): Boolean; virtual;
    procedure DoChange; virtual;
    procedure DoDrawCellImage(ACanvas: TCanvas; const ARect: TRect;
      ACol, ARow: Integer; ItemInfo: TCubxMenuItemInfo); virtual;
    procedure DoGetCellHint(ACol, ARow: Integer; var AHint: string); virtual;
    function GetItemViewerClass(
      AView: TCubxView): TCubxItemViewerClass; override;
    procedure HandleClickCell(ACol, ARow: Integer); virtual;
    procedure SetColCount(Value: TCubxSkinRowColCount); virtual;
    procedure SetRowCount(Value: TCubxSkinRowColCount); virtual;
    property CustomImages: Boolean read FCustomImages write FCustomImages;
    property ColCount: TCubxSkinRowColCount read FColCount
      write SetColCount default 1;
    property RowCount: TCubxSkinRowColCount read FRowCount
      write SetRowCount default 1;
    property SelectedCell: TPoint read FSelectedCell write SetSelectedCell;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnCellClick: TCubxSkinTPCellClick read FOnCellClick
      write FOnCellClick;
    property OnDrawCellImage: TCubxSkinTPDrawCellImage
      read FOnDrawCellImage write FOnDrawCellImage;
    property OnGetCellHint: TCubxSkinTPGetCellHint read FOnGetCellHint
      write FOnGetCellHint;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TCubxToolPalette = class(TCubxSkinCustomToolPalette)
  public
    property SelectedCell;
  published
    property ColCount;
    property HelpContext;
    property Images;
    property Options;
    property RowCount;
    property Visible;
    property OnChange;
    property OnCellClick;
    property OnDrawCellImage;
    property OnGetCellHint;
  end;

  TCubxSkinToolViewer = class(TCubxSkinItemViewer)
  private
    FCellHeight: Integer;
    FCellWidth: Integer;
    FColCount: Integer;
    FRowCount: Integer;
    FHotCell: TPoint;
    function GetItem: TCubxSkinCustomToolPalette;
  protected
    FIndent: Integer;
    FMouseIsDown: Boolean;
    procedure CalcCellSize(ACanvas: TCanvas;
      var AWidth, AHeight: Integer); virtual;
    procedure CalcSize(const Canvas: TCanvas;
      var AWidth, AHeight: Integer); override;
    function GetImageIndex(Col, Row: Integer): Integer;
    function GetImageSize: TSize; override;
    function GetImageShown: Boolean; override;
    function GetCellAt(X, Y: Integer; out Col, Row: Integer): Boolean;
    function GetCellRect(ClientAreaRect: TRect;
      Col, Row: Integer): TRect; virtual;
    function GetCellHint(Col, Row: Integer): string;
    procedure DoDrawHint(AHintBitmap: TBitmap; CursorPos: TPoint;
      var CursorRect: TRect; var AHint: string;
      var PaintDefault: Boolean); override;
    procedure DrawCellImage(ACanvas: TCanvas; const ARect: TRect;
      Col, Row: Integer; ItemInfo: TCubxMenuItemInfo); virtual;
    procedure Entering; override;
    procedure InvalidateCell(ACol, ARow: Integer);
    function IsCellVisible(Cell: TPoint): Boolean; virtual;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure MouseDown(Shift: TShiftState; X, Y: Integer;
      var MouseDownOnMenu: Boolean); override;
    procedure MouseMove(X, Y: Integer); override;
    procedure MouseUp(X, Y: Integer; MouseWasDownOnMenu: Boolean); override;
    procedure Paint(const Canvas: TCanvas; const ClientAreaRect: TRect;
      IsSelected, IsPushed, UseDisabledShadow: Boolean); override;
  public
    constructor Create(AView: TCubxView; AItem: TCubxItem;
      AGroupLevel: Integer); override;
    { Hides the inherited TCubxSkinItemViewer.Item property }
    property Item: TCubxSkinCustomToolPalette read GetItem;
  end;

  TCubxSkinColorPalette = class(TCubxSkinCustomToolPalette)
  private
    FColor: TColor;
    FCustomColors: Boolean;
    FOnGetColor: TCubxSkinCPGetColorInfo;
    procedure SetColor(Value: TColor);
    procedure SetCustomColors(const Value: Boolean);
  protected
    procedure DoChange; override;
    procedure DoGetCellHint(ACol, ARow: Integer; var AHint: string); override;
    procedure DoDrawCellImage(ACanvas: TCanvas; const ARect: TRect;
      ACol, ARow: Integer; ItemInfo: TCubxMenuItemInfo); override;
    function GetCellColor(ACol, ARow: Integer): TColor;
    procedure GetCellInfo(ACol, ARow: Integer; out AColor: TColor;
      out AName: string);
    procedure SetColCount(Value: TCubxSkinRowColCount); override;
    procedure SetRowCount(Value: TCubxSkinRowColCount); override;
  public
    constructor Create(AOwner: TComponent); override;
    function FindCell(AColor: TColor): TPoint;
  published
    { NOTE: CustomColors must be published before ColCount }
    property CustomColors: Boolean read FCustomColors write SetCustomColors
      default False;
    property ColCount default CubxCPDefaultCols;
    property Color: TColor read FColor write SetColor default clNone;
    property HelpContext;
    property InheritOptions;
    property MaskOptions;
    property Options default [tboShowHint];
    property RowCount default CubxCPDefaultRows;
    property Visible;
    property OnChange;
    property OnCellClick;
    property OnGetCellHint;
    property OnGetColor: TCubxSkinCPGetColorInfo read FOnGetColor
      write FOnGetColor;
  end;

  { ---------------------------------------------------------------- }
  { Title-bar button options (close/minimize/maximize/caption)       }
  { ---------------------------------------------------------------- }

  TCubxSkinButtonOptions = class(TPersistent)
  private
    FEditableItems: TCubxGroupItem;
    FCloseButton: TCubxSkinItem;
    FMinimizeButton: TCubxSkinItem;
    FMaximizeButton: TCubxSkinItem;
    FRightAlignSpacer: TCubxSkinRightAlignSpacerItem;
    FCaptionImageIndex: Integer;
    FCloseImageIndex: Integer;
    FMinimizeImageIndex: Integer;
    FMaximizeImageIndex: Integer;
    FRestoreImageIndex: Integer;
    FCaptionLabel: string;
    FCaption: Boolean;
    FClose: Boolean;
    FMinimize: Boolean;
    FMaximize: Boolean;
    FButtonBorders: Boolean;
    procedure SetCaptionImageIndex(Value: Integer);
    procedure SetCloseImageIndex(Value: Integer);
    procedure SetCaptionLabel(const Value: string);
    procedure SetMaximizeImageIndex(Value: Integer);
    procedure SetRestoreImageIndex(Value: Integer);
    procedure SetMinimizeImageIndex(Value: Integer);
    procedure SetCaption(const Value: Boolean);
    procedure SetClose(const Value: Boolean);
    procedure SetMaximize(const Value: Boolean);
    procedure SetMinimize(const Value: Boolean);
    function GetTitleBarMaxSize: Integer;
    procedure SetTitleBarMaxSize(const Value: Integer);
  protected
    FParentControl: TWinControl;
    FToolbar: TCubxSkinToolbar;
    procedure ButtonsDrawImage(Sender: TObject; ACanvas: TCanvas;
      State: TCubxSkinStatesType; const PaintStage: TCubxPaintStage;
      var AImageList: TCustomImageList; var AImageIndex: Integer;
      var ARect: TRect; var PaintDefault: Boolean); virtual;
    procedure ButtonsDrawItem(Sender: TObject; ACanvas: TCanvas;
      ARect: TRect; ItemInfo: TCubxMenuItemInfo;
      const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); virtual;
    procedure ButtonsClick(Sender: TObject); virtual; abstract;
    procedure CreateButtons; virtual;
    procedure UpdateButtonsVisibility; virtual;
    procedure SetupButton(B: TCubxSkinCustomItem); virtual;
    function Restoring(B: TCubxSkinCustomItem): Boolean; virtual; abstract;
  public
    constructor Create(AParent: TWinControl); virtual;
    procedure SetupButtonIcon(B: TCubxSkinCustomItem); virtual;
    procedure MoveItemToTheLeft(B: TCubxItem);
    property EditableItems: TCubxGroupItem read FEditableItems;
    property RightAlignSpacer: TCubxSkinRightAlignSpacerItem
      read FRightAlignSpacer;
    property MinimizeButton: TCubxSkinItem read FMinimizeButton;
    property MaximizeButton: TCubxSkinItem read FMaximizeButton;
    property CloseButton: TCubxSkinItem read FCloseButton;
    property CaptionLabel: string read FCaptionLabel write SetCaptionLabel;
  published
    property ButtonBorders: Boolean read FButtonBorders write FButtonBorders
      default True;
    property Caption: Boolean read FCaption write SetCaption default True;
    property Close: Boolean read FClose write SetClose default True;
    property Minimize: Boolean read FMinimize write SetMinimize default True;
    property Maximize: Boolean read FMaximize write SetMaximize default True;
    property CaptionImageIndex: Integer read FCaptionImageIndex
      write SetCaptionImageIndex default -1;
    property CloseImageIndex: Integer read FCloseImageIndex
      write SetCloseImageIndex default -1;
    property MinimizeImageIndex: Integer read FMinimizeImageIndex
      write SetMinimizeImageIndex default -1;
    property MaximizeImageIndex: Integer read FMaximizeImageIndex
      write SetMaximizeImageIndex default -1;
    property RestoreImageIndex: Integer read FRestoreImageIndex
      write SetRestoreImageIndex default -1;
    property TitleBarMaxSize: Integer read GetTitleBarMaxSize
      write SetTitleBarMaxSize default 21;
  end;

  { ---------------------------------------------------------------- }
  { Minimal skin popup window                                        }
  { ---------------------------------------------------------------- }

  { The legacy design popup window also paints themed backgrounds and
    handles hints; those arrive with the toolwindow phase. What the item
    engine needs now is the showing-changed dispatch (so items can react
    to popup open/close) and the MaximumImageSize tracking the menu
    margin calculations rely on. }
  TCubxSkinPopupWindow = class(TCubxPopupWindow)
  private
    FMaximumImageSize: TSize;
    procedure CMHintShow(var Message: TCMHintShow); message CM_HINTSHOW;
    procedure CMShowingChanged(var Message: TLMessage);
      message CM_SHOWINGCHANGED;
  protected
    { NOTE: AIsVisible; an FPC parameter cannot shadow the inherited
      virtual TControl.IsVisible method (duplicate identifier). }
    procedure DoPopupShowingChanged(AIsVisible: Boolean); virtual;
  public
    constructor CreatePopupWindow(AOwner: TComponent;
      const AParentView: TCubxView; const AItem: TCubxItem;
      const ACustomizing: Boolean); override;
    destructor Destroy; override;
    property MaximumImageSize: TSize read FMaximumImageSize;
  end;

  { ---------------------------------------------------------------- }
  { Title-bar family                                                  }
  { ---------------------------------------------------------------- }

  { Forward declaration: the title button options hold a legacy design to the
    title bar they were created for. }
  TCubxSkinCustomTitleBar = class;

  { Title toolbar: the toolbar hosted by a title bar. Moves the parent
    form on transparent clicks, maximises/restores it on a double click
    and closes it on a double click over the system-menu button.
    NOTE: the legacy design overrides GetItemsTextColor here (skin title-bar
    text colour); the ported base already uses the plain system colours,
    so the override is dropped. WM_NCCALCSIZE is keyed raw and reached
    through the dock NC layer (LCL never routes WM_NCCALCSIZE itself). }
  TCubxSkinTitleToolbar = class(TCubxSkinToolbar)
  private
    procedure WMNCCalcSize(var Message: TLMessage);
      message WM_NCCALCSIZE;
  protected
    function GetTitleBar: TCubxSkinCustomTitleBar;
    function GetRightAlignMargin: Integer; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X: Integer; Y: Integer); override;
  end;

  { Title-bar button options: adds the system-menu button to the button
    set and dispatches button clicks to the title bar / parent form.
    NOTE: the legacy design overrides ButtonsDrawItem here (suppress the item
    background when ButtonBorders is off or the default theme is used);
    the ported base condition already lacks the IsDefaultSkin case, so
    the override is dropped. }
  TCubxSkinTitleBarButtonOptions = class(TCubxSkinButtonOptions)
  private
    FSystemMenu: Boolean;
    FSystemButton: TCubxSkinSystemMenuItem;
    procedure SetSystemMenu(const Value: Boolean);
  protected
    FTitleBar: TCubxSkinCustomTitleBar;
    procedure ButtonsClick(Sender: TObject); override;
    procedure CreateButtons; override;
    function Restoring(B: TCubxSkinCustomItem): Boolean; override;
  public
    constructor Create(AParent: TWinControl); override;
    property SystemButton: TCubxSkinSystemMenuItem read FSystemButton;
  published
    property SystemMenu: Boolean read FSystemMenu write SetSystemMenu
      default True;
  end;

  { Custom title bar: a compound bar that turns its parent form into a
    borderless, custom-chrome window (the hosted toolbar acts as the
    caption and carries the system-menu/close/minimise/maximise buttons).
    NOTE: the legacy design hooks the parent form in Loaded and also hooks
    the Application window procedure; the port hooks the form's HWND in
    CreateWnd (the LCL TApplication has no window handle, so the
    application hook is dropped) and applies the initial state through a
    posted message so the form window cascade is not recreated
    mid-flight. The themed caption-region machinery (UpdateRegion /
    FRegion / FUpdateRegionCalled) and the CM_STYLECHANGED handler are
    deferred to the skin-engine phase. }
  TCubxSkinCustomTitleBar = class(TCubxSkinCompoundBar)
  private
    FActive: Boolean;
    FFixedSize: Boolean;
    FFullScreenMaximize: Boolean;
    FMouseActive: Boolean;
    FOptions: TCubxSkinTitleBarButtonOptions;
    FHookedFormWnd: HWND;
    FOldFormWndProc: Pointer;
    FNewFormWndProc: Pointer;
    FActivationApplied: Boolean;
    procedure HookParentFormWndProc;
    procedure UnhookParentFormWndProc;
    procedure TitleBarFormWndProc(var Message: TMessage);
    procedure CMTitleBarActivate(var Message: TLMessage);
      message CM_CUBXTITLEBARACTIVATE;
    procedure CMTextChanged(var Message: TLMessage);
      message CM_TEXTCHANGED;
    procedure WMSkinChange(var Message: TLMessage);
      message WM_CUBXSKINCHANGE;
    procedure WMWindowPosChanged(var Message: TLMWindowPosChanged);
      message LM_WINDOWPOSCHANGED;
    procedure WMSetCursor(var Message: TLMessage);
      message LM_SETCURSOR;
    procedure SetActive(const Value: Boolean);
    procedure SetMouseActive(const Value: Boolean);
    procedure SetFullScreenMaximize(const Value: Boolean);
    function GetSystemMenuPopup: TCubxSkinPopupEvent;
    procedure SetSystemMenuPopup(const Value: TCubxSkinPopupEvent);
    function GetWindowState: TWindowState;
    procedure SetWindowState(const Value: TWindowState);
  protected
    FParentForm: TCustomForm;
    { NOTE: no Loaded override; the legacy design subclasses the parent form
      there, but the port hook is handle-level, so CreateWnd takes over
      that role. }
    procedure CreateWnd; override;
    function GetFloatingBorderSize: TPoint;
    function GetItems: TCubxItem; override;  { For the ICubxItems interface }
    function GetToolbarClass: TCubxSkinToolbarClass; override;
    procedure ChangeTitleBarState(Activate: Boolean);
    procedure UpdateSkinMetrics;
    { Painting }
    procedure DoDrawDockBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); override;
    procedure DrawBackground(ACanvas: TCanvas; ARect: TRect); override;
    { Sizing }
    procedure AdjustClientRect(var ARect: TRect); override;
    procedure GetSizeCursor(MousePos: TPoint; var SizeCursor,
      SizeCode: Integer);
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X: Integer; Y: Integer); override;
    property Active: Boolean read FActive write SetActive default True;
    property Align default alClient;
    property FixedSize: Boolean read FFixedSize write FFixedSize
      default False;
    property FullScreenMaximize: Boolean read FFullScreenMaximize
      write SetFullScreenMaximize default False;
    property Options: TCubxSkinTitleBarButtonOptions read FOptions
      write FOptions;
    property WindowState: TWindowState read GetWindowState
      write SetWindowState;
    property OnSystemMenuPopup: TCubxSkinPopupEvent read GetSystemMenuPopup
      write SetSystemMenuPopup;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function GetClientAreaRect: TRect;
    function IsActive: Boolean;
    property MouseActive: Boolean read FMouseActive write SetMouseActive
      default True;
    property Toolbar: TCubxSkinToolbar read FToolbar;
  published
    property Caption;
  end;

  { Title bar: the design-time mirror of the custom title bar.
    NOTE: OnCanResize is not republished (the LCL has no such property). }
  TCubxSkinTitleBar = class(TCubxSkinCustomTitleBar)
  published
    property Align;
    property Anchors;
    property Color;
    property BiDiMode;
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
    { TCubxSkinCustomTitleBar properties }
    property Active;
    property FixedSize;
    property FullScreenMaximize;
    property Images;
    property Options;
    property OnDrawBackground;
    property OnDrawDockBackground;
    property OnSystemMenuPopup;
  end;

  { ---------------------------------------------------------------- }
  { System-menu helpers                                               }
  { ---------------------------------------------------------------- }

  { Returns the caption of the menu item at Index (DBCS-safe). }
  function CubxHMenuGetCaption(Menu: HMENU; Index: Integer): string;

  { Fills ParentItem from the Win32 menu Menu; returns False when Menu
    is not a menu handle. }
  function CubxHMenuToMenuItem(Menu: HMENU; ParentItem: TCubxItem): Boolean;

  { Fills ParentItem with the standard system-menu items of ParentForm
    (minimize, restore, maximize, close, move and size, filtered by the
    Show* flags); every item's OnClick is set to ClickEvent. Returns
    False when the system menu cannot be read. }
  function CubxFillSystemMenuItems(ParentForm: TCustomForm;
    ParentItem: TCubxItem; ShowSize, ShowMinimize, ShowMaximize,
    ShowClose: Boolean; ClickEvent: TNotifyEvent = nil): Boolean;

  { Iterates the viewers of View and returns the maximum image size
    among the shown images. }
  function CubxGetMenuMaximumImageSize(View: TCubxView): TSize;

  { ---------------------------------------------------------------- }
  { Focus helpers                                                    }
  { ---------------------------------------------------------------- }

  { Returns True when WinControl can take the focus (its parent form
    is visible and enabled). The legacy design exports the equivalent
    helper from its item unit; the editors unit consumes it for its
    edit buttons. }
  function CubxCanFocus(WinControl: TWinControl): Boolean;

  { Saves the focused child of WinControl: the control itself when it
    holds the focus, otherwise the form's active control when it lies
    inside WinControl. CubxFocusFirstChild moves the focus to the first
    selectable child and returns the new active control. The legacy design
    exports the equivalents from its item unit; the tabs unit consumes
    them for the tab sheet's focus restore on show (pass 6.4). }
  function CubxIsFocused(WinControl: TWinControl;
    out FocusedChild: TWinControl): Boolean;
  function CubxFocusFirstChild(WinControl: TWinControl): TWinControl;

  { ---------------------------------------------------------------- }
  { Item-info and menu painters                                      }
  { ---------------------------------------------------------------- }

  { Fills ItemInfo from the viewer's item/view state (menu margins,
    image size, hot-track state, ...). (Promoted for pass 4.5c.) }
  procedure CubxFillItemInfo(ACanvas: TCanvas; IV: TCubxSkinItemViewer;
    out ItemInfo: TCubxMenuItemInfo);

  { Paints a menu-item background (glyph/check area, separators).
    (Promoted for pass 4.5c.) }
  procedure CubxDrawXPMenuItem(AControl: TControl; ACanvas: TCanvas;
    ARect: TRect; ItemInfo: TCubxMenuItemInfo);

  { Paints a menu-item image (check/glyph area icon). (Promoted for
    pass 6.2: the tabs unit's close-button glyphs.) }
  procedure CubxDrawXPMenuItemImage(ACanvas: TCanvas; ARect: TRect;
    const ItemInfo: TCubxMenuItemInfo; ImageList: TCustomImageList;
    ImageIndex: Integer);

  { Paints a menu separator. (Promoted for pass 6.2: the tabs unit's
    tab separators.) }
  procedure CubxDrawXPMenuSeparator(AControl: TControl; ACanvas: TCanvas;
    ARect: TRect; MenuItemStyle, Vertical: Boolean; DPI: Integer);

  { ---------------------------------------------------------------- }
  { XP painters                                                      }
  { ---------------------------------------------------------------- }

  { Paints a toolbar-style button background (the legacy design exports the
    equivalent painter from its item unit; the controls unit consumes
    it for its ToolbarStyle buttons). }
  procedure CubxDrawXPToolbarButton(AControl: TControl; ACanvas: TCanvas;
    ARect: TRect; State: TCubxSkinStatesType; ComboPart: TCubxComboPart;
    DPI: Integer);

  { Paints the toolbar band behind a dockable window depending on the
    skin type (the legacy design exports the equivalent painter overload
    from its item unit; the toolbar and tool-window units consume it
    through their InternalDrawBackground copies). }
  procedure CubxDrawXPToolbar(AControl: TControl; ACanvas: TCanvas;
    ARect: TRect; Docked, Floating, Vertical, PaintSkinBackground,
    PaintBorders: Boolean;
    SkinComponent: TCubxSkinComponentsType = skncToolbar);

  { Paints the dock-edge band depending on the skin type (the
    legacy design exports the equivalent painter from its item unit; the
    color-picker form's panel handler consumes it). }
  procedure CubxDrawXPDock(AControl: TControl; ACanvas: TCanvas;
    ARect: TRect; Vertical: Boolean; DPI: Integer);

  { Paints the drag-handle grip and the docked close button of a
    dockable window depending on the skin type (the legacy design exports
    the equivalent painter from its item unit; both DrawNCArea copies
    consume it). }
  procedure CubxDrawXPToolbarGrip(W: TCubxCustomDockableWindow;
    ACanvas: TCanvas; ARect: TRect);

  { Paints an edit-control frame (XP style): beveled borders, optional
    clipped content region. (Added in pass 4.5c for the editors unit's
    skin edit viewers.) }
  procedure CubxDrawXPEditFrame(AControl: TControl; ACanvas: TCanvas;
    ARect: TRect; Enabled, HotTrack, ClipContent, AutoAdjust: Boolean;
    DPI: Integer);

  { Paints the tooltip background behind a hint (the legacy design exports
    the equivalent painter from its item unit; the hint machinery and
    the controls unit's text-object handler consume it). }
  procedure CubxDrawXPTooltipBackground(AControl: TControl;
    ACanvas: TCanvas; ARect: TRect);

  { NOTE: CubxDrawRectangle (the two beveled-border overloads) moved to
    CubxSkins in pass 8.2 - the engine unit paints borders through it
    and cannot use CubxSkinItems (circular). Every caller already uses
    CubxSkins, so no call site changed. }

var
  { Dummy image list used by the MDI-style caption buttons (legacy design
    MDIButtonsImgList): the real glyphs are painted through the item's
    OnDrawImage event; the glyph indices match TCubxGlyphPattern
    (0=Close, 1=Maximize, 2=Minimize, 3=Restore). Promoted for pass
    6.2: the tabs unit compares its close-button list against it; the
    legacy design exports the equivalent global from its item unit. }
  CubxMDIButtonsImgList: TImageList;

  { Stock hint bitmap: the pre-rendered bitmap the hint handlers paint
    into and hand to the hint window as the hint data (the legacy design
    exports the equivalent global from its item unit). }
  CubxStockHintBitmap: TBitmap;

  { The custom hint-window class the hint info installs (the legacy design
    exports the equivalent global from its item unit). }
  CubxHintWindowClass: THintWindowClass = TCubxBitmapHint;

implementation

uses
  TmSchema;

{ Cross-unit protected access helpers (the cross-unit access rule). Same-unit
  protected members (e.g. TCubxSkinCustomItem properties) are reached
  directly: FPC allows protected access within the declaring unit. }
type
  TCubxItemAccess = class(TCubxItem);
  TCubxItemViewerAccess = class(TCubxItemViewer);
  TCubxSkinItemAccess = class(TCubxSkinCustomItem);
  TCubxFontSettingsAccess = class(TCubxFontSettings);
  TCubxSkinToolbarAccess = class(TCubxSkinToolbar);
  TCubxSkinToolbarViewAccess = class(TCubxSkinToolbarView);
  TCubxSkinCompoundItemsControlAccess = class(TCubxSkinCompoundItemsControl);
  { SelectFirst is protected on the LCL control chain; the focus
    helpers below consume it through this access (pass 6.4). }
  TCubxWinControlAccess = class(TWinControl);
  { The dockable-window grip members are protected on the base class;
    the toolbar band grip painter consumes them through this access
    (pass 8.5c - the legacy design reaches them the same way). }
  TCubxCustomDockableWindowAccess = class(TCubxCustomDockableWindow);

function CubxCanFocus(WinControl: TWinControl): Boolean;
{ Legacy design SpCanFocus. }
var
  Form: TCustomForm;
begin
  Result := False;
  if Assigned(WinControl) and not WinControl.Focused then begin
    Form := GetParentForm(WinControl);
    if Assigned(Form) and Form.Enabled and Form.Visible then
      Result := WinControl.CanFocus;
  end;
end;

function CubxIsFocused(WinControl: TWinControl;
  out FocusedChild: TWinControl): Boolean;
{ Legacy design SpIsFocused, mirrored. The legacy design derefs WinControl
  unguarded (unlike its can-focus helper) - mirrored; the callers in
  the tabs unit always pass a live control. }
var
  Form: TCustomForm;
begin
  Result := False;
  FocusedChild := nil;
  if WinControl.Focused then
    Result := True
  else begin
    Form := GetParentForm(WinControl);
    if Assigned(Form) and Form.Enabled and Form.Visible then
      if Assigned(Form.ActiveControl) and Form.ActiveControl.Focused then
        if IsChild(WinControl.Handle, Form.ActiveControl.Handle) then begin
          Result := True;
          FocusedChild := Form.ActiveControl;
        end;
  end;
end;

function CubxFocusFirstChild(WinControl: TWinControl): TWinControl;
{ Legacy design SpFocusFirstChild. }
var
  Form: TCustomForm;
begin
  Result := nil;
  Form := GetParentForm(WinControl);
  if Assigned(Form) and Form.Enabled and Form.Visible then begin
    TCubxWinControlAccess(WinControl).SelectFirst;
    Result := Form.ActiveControl;
  end;
end;

{ ---------------------------------------------------------------- }
{ sknNone painters                                                  }
{ ---------------------------------------------------------------- }

procedure CubxDrawXPToolbarButton(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; State: TCubxSkinStatesType; ComboPart: TCubxComboPart;
  DPI: Integer);
{ Legacy design CubxDrawXPToolbarButton mirrored. The legacy design's
  style-backend label (sknDelphiStyle) shares the themed branch; that
  backend drops (design decision 2). }
var
  ForceRectBorders: TAnchors;
  Details: TThemedElementDetails;
begin
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone:
      begin
        case State of
          sknsNormal, sknsDisabled: ; // Do nothing
          sknsHotTrack:
            DrawEdge(ACanvas.Handle, ARect, BDR_RAISEDINNER, BF_RECT);
          sknsPushed, sknsCheckedAndHotTrack:
            DrawEdge(ACanvas.Handle, ARect, BDR_SUNKENOUTER, BF_RECT);
          sknsChecked:
            begin
              { The legacy design assigns a fresh 2x2 AllocPatternBitmap with
                HandleType bmDDB; the port reuses the cached dither bitmap
                (CubxItem precedent) and leaves HandleType at its default. }
              ACanvas.Brush.Bitmap := CubxGetDitherBitmap;
              ACanvas.FillRect(ARect);
              ACanvas.Brush.Style := bsClear;
              DrawEdge(ACanvas.Handle, ARect, BDR_SUNKENOUTER, BF_RECT);
            end;
        end;
      end;
    sknWindows:
      begin
        { NOTE: the legacy design picks the toolbar descriptor family through
          the control's style services; the port synthesizes the
          equivalents from the theme schema constants - the LCL toolbar
          mapping is 1:1 (element teToolBar, parts TP_*, states TS_*). }
        if (ComboPart = cpNone) and
          (State in [sknsNormal, sknsDisabled]) then
          { The Windows toolbar theme leaves the normal/disabled button
            transparent; the LCL DrawElement path paints a white plate
            instead, so restore the toolbar band colour explicitly. }
          CubxFillRect(ACanvas, ARect, clBtnFace)
        else begin
          case ComboPart of
            cpNone:
              CubxSkinManager.CurrentSkin.GetThemedElementDetails(AControl,
                skncToolbarItem, State, Details);
          else
            begin
              Details.Element := teToolBar;
              case ComboPart of
                cpCombo: Details.Part := TP_DROPDOWNBUTTON;
                cpSplitLeft: Details.Part := TP_SPLITBUTTON;
              else
                Details.Part := TP_SPLITBUTTONDROPDOWN;
              end;
              { NOTE: the legacy design repeats the state case once per part;
                the mapping is identical, so the port merges it. }
              case State of
                sknsDisabled: Details.State := TS_DISABLED;
                sknsHotTrack: Details.State := TS_HOT;
                sknsPushed: Details.State := TS_PRESSED;
                sknsChecked: Details.State := TS_CHECKED;
                sknsCheckedAndHotTrack: Details.State := TS_HOTCHECKED;
              else
                Details.State := TS_NORMAL;
              end;
            end;
          end;
          CubxSkinManager.CurrentSkin.PaintThemedElementBackground(AControl,
            ACanvas, ARect, Details, DPI);
        end;
      end;
    sknSkin:
      begin
        ForceRectBorders := [];
        if ComboPart = cpSplitLeft then ForceRectBorders := [akRight]
        else
          if ComboPart = cpSplitRight then ForceRectBorders := [akLeft];
        CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
          skncToolbarItem, State, True, True, False, ForceRectBorders);
      end;
  end;
end;

procedure CubxDrawXPMenuItemImage(ACanvas: TCanvas; ARect: TRect;
  const ItemInfo: TCubxMenuItemInfo; ImageList: TCustomImageList;
  ImageIndex: Integer);
{ Legacy design CubxDrawXPMenuItemImage mirrored: the Office icon shadow
  branch is reachable (the Office skins set the OfficeIcons option) and
  the remaining dispatch goes through the engine virtual-image-list
  helper (its RTTI-drop note lives with the helper). }
begin
  if ImageList is TCubxCustomImageList then begin
    if ItemInfo.IsSunkenCaption then
      Types.OffsetRect(ARect, 1, 1);
    TCubxCustomImageList(ImageList).DrawState(ACanvas, ARect.Left, ARect.Top,
      ImageIndex, ItemInfo.Enabled, ItemInfo.HotTrack, ItemInfo.Checked);
    Exit;
  end;

  if ItemInfo.Enabled and CubxSkinManager.CurrentSkin.OfficeIcons then begin
    // Draw icon shadow for Office style icons
    if ItemInfo.HotTrack and not ItemInfo.Pushed then begin
      Types.OffsetRect(ARect, 1, 1);
      CubxDrawIconShadow(ACanvas, ARect, ImageList, ImageIndex);
      Types.OffsetRect(ARect, -2, -2);
    end;
  end
  else
    if ItemInfo.IsSunkenCaption then Types.OffsetRect(ARect, 1, 1);

  CubxDrawVirtualImageList(ACanvas, ARect, ImageList, ImageIndex,
    ItemInfo.Enabled);
end;

procedure CubxDrawXPMenuItem(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; ItemInfo: TCubxMenuItemInfo);
{ Legacy design CubxDrawXPMenuItem mirrored. The legacy design's style-backend
  label (sknDelphiStyle) shares the themed branches; that backend drops
  (design decision 2). }

  procedure ToolbarItemDraw(ARect: TRect);
  var
    ForceRectBorders: TAnchors;
  begin
    ForceRectBorders := [];
    if ItemInfo.IsSplit then
      if ItemInfo.ComboPart = cpSplitLeft then ForceRectBorders := [akRight]
      else
        if ItemInfo.ComboPart = cpSplitRight then
          ForceRectBorders := [akLeft];

    case ItemInfo.SkinType of
      sknNone:
        begin
          if ItemInfo.Checked then
            if not ItemInfo.HotTrack or
              (not ItemInfo.Enabled and ItemInfo.ToolbarStyle) then
              ItemInfo.State := sknsChecked;
              { Paint Disabled&Checked as Checked }

          if ItemInfo.State = sknsNormal then begin
            if ItemInfo.IsDesigning then
              DrawEdge(ACanvas.Handle, ARect, BDR_RAISEDINNER, BF_RECT);
          end
          else
            CubxDrawXPToolbarButton(AControl, ACanvas, ARect,
              ItemInfo.State, ItemInfo.ComboPart, ItemInfo.CurrentPPI);
        end;
      sknWindows:
        if ItemInfo.IsDesigning then
          CubxDrawRectangle(ACanvas, ARect, 2, clBtnShadow, clBtnShadow,
            clNone, clNone, ForceRectBorders)
        else
          if ItemInfo.IsOnMenuBar then begin
            if CubxIsWinVistaOrUp then begin
              if ItemInfo.State <> sknsNormal then
                CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
                  AControl, ACanvas, ARect, skncMenuBarItem,
                  ItemInfo.State, ItemInfo.CurrentPPI)
              else
                CubxFillRect(ACanvas, ARect, clBtnFace);
            end
            else
              if ItemInfo.State in [sknsHotTrack, sknsPushed, sknsChecked,
                sknsCheckedAndHotTrack] then
                CubxFillRect(ACanvas, ARect, clHighlight)
              else
                CubxFillRect(ACanvas, ARect, clBtnFace);
          end
          else
            CubxDrawXPToolbarButton(AControl, ACanvas, ARect,
              ItemInfo.State, ItemInfo.ComboPart, ItemInfo.CurrentPPI);
      sknSkin:
        if ItemInfo.IsOpen and
          CubxSkinManager.CurrentSkin.OfficePopup then begin
          // Paints skncOpenToolbarItem skin, hide the bottom border
          ARect.Bottom := ARect.Bottom + 2;
          CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
            skncOpenToolbarItem, sknsNormal, True, True);
        end
        else
          if ItemInfo.IsDesigning then
            CubxDrawRectangle(ACanvas, ARect, 2, clBtnShadow, clBtnShadow,
              clNone, clNone, ForceRectBorders)
          else
            if ItemInfo.IsOnMenuBar then
              CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
                skncMenuBarItem, ItemInfo.State, True, True, False,
                ForceRectBorders)
            else
              CubxDrawXPToolbarButton(AControl, ACanvas, ARect,
                ItemInfo.State, ItemInfo.ComboPart, ItemInfo.CurrentPPI);
    end;
  end;

  procedure MenuItemDraw(ARect: TRect);
  begin
    case ItemInfo.SkinType of
      sknNone:
        CubxFillRect(ACanvas, ARect, clHighlight);
      sknWindows:
        if CubxIsWinVistaOrUp then
          CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
            AControl, ACanvas, ARect, skncMenuItem, ItemInfo.Enabled,
            False, ItemInfo.HotTrack, False, False, False, False,
            ItemInfo.CurrentPPI)
        else
          CubxFillRect(ACanvas, ARect, clHighlight);
      sknSkin:
        CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
          skncMenuItem, sknsHotTrack, True, True);
    end;
  end;

var
  R: TRect;
  DrawCheckBoxFrame: Boolean;
  C: TColor;
  Details: TThemedElementDetails;
begin
  if ItemInfo.ToolbarStyle then begin // Toolbar item
    if ItemInfo.IsSplit then begin
      if ItemInfo.IsOpen and
        CubxSkinManager.CurrentSkin.OfficePopup then begin
        // If it's Split, Open and OfficePopup paint the
        // skncOpenToolbarItem skin
        ARect.Right := ItemInfo.ComboRect.Right;
        ToolbarItemDraw(ARect);
      end
      else begin
        // Draw the left side button
        if (ItemInfo.SkinType = sknSkin) or ItemInfo.IsDesigning then
          Inc(ARect.Right, 2);
        ItemInfo.ComboPart := cpSplitLeft;
        ToolbarItemDraw(ARect);

        // Draw the right side button
        ItemInfo.ComboPart := cpSplitRight;
        ItemInfo.State := ItemInfo.ComboState;
        ToolbarItemDraw(ItemInfo.ComboRect);
      end;
    end
    else
      ToolbarItemDraw(ARect);
  end
  else begin // Menu item
    // DrawCheckBoxFrame is true when the item is checked
    DrawCheckBoxFrame := False;
    case ItemInfo.SkinType of
      sknNone:
        DrawCheckBoxFrame := ItemInfo.Checked or ItemInfo.ImageOrCheckShown;
      sknWindows:
        if CubxIsWinVistaOrUp then
          DrawCheckBoxFrame := ItemInfo.Enabled and ItemInfo.Checked
        else
          DrawCheckBoxFrame := ItemInfo.Enabled and
            (ItemInfo.Checked or ItemInfo.ImageOrCheckShown);
      sknSkin:
        DrawCheckBoxFrame := ItemInfo.Enabled and ItemInfo.Checked;
    end;

    R := ARect;

    // Draw the item selection rectangle hottrack
    // Office doesn't draw the hottrack when the item is disabled, check
    // if OfficeMenu is set.
    if ItemInfo.HotTrack and (ItemInfo.Enabled or
      not CubxSkinManager.CurrentSkin.OfficeMenu) then begin
      // Don't draw the hottrack selection behind the checkbox frame
      // Make sure to add some margin to the left border
      if DrawCheckBoxFrame then begin
        case ItemInfo.SkinType of
          sknNone:
            Inc(R.Left, ItemInfo.MenuMargins.GutterSize + 1);
          { NOTE: the legacy design keeps the left-margin increment commented
            out in the themed branch. }
          sknWindows: ;
          sknSkin:
            // Only if the CheckedAndHottrack state doesn't have
            // external borders
            if CubxSkinManager.CurrentSkin.Options(skncMenuItem,
              sknsCheckedAndHotTrack).Borders.Color1 <> clNone then
              Inc(R.Left, 3);
        end;
      end;

      MenuItemDraw(R);
    end;

    // Draw the checkbox frame (the checkbox glyph is painted in the
    // ItemViewer.Paint method)
    if DrawCheckBoxFrame then begin
      R := ARect;
      R.Right := R.Left + ItemInfo.MenuMargins.GutterSize;

      case ItemInfo.SkinType of
        sknNone:
          ToolbarItemDraw(R);
        sknWindows:
          if CubxIsWinVistaOrUp then begin
            // The checkbox frame is not painted
            if ItemInfo.State = sknsDisabled then
              Details := ThemeServices.GetElementDetails(
                tmPopupCheckBackgroundDisabled)
            else if ItemInfo.ImageShown then
              Details := ThemeServices.GetElementDetails(
                tmPopupCheckBackgroundBitmap)
            else
              Details := ThemeServices.GetElementDetails(
                tmPopupCheckBackgroundNormal);
            CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
              AControl, ACanvas, R, Details, ItemInfo.CurrentPPI);
          end
          else
            ToolbarItemDraw(R);
        sknSkin:
          CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, R,
            skncMenuItem, ItemInfo.State, True, True);
      end;
    end;

    // Draw the combo item separator
    if ItemInfo.IsSplit then begin
      if ItemInfo.SkinType = sknSkin then
        C := CubxSkinManager.CurrentSkin.Options(skncMenuItem,
          ItemInfo.State).Borders.Color1
      else begin
        { NOTE: the legacy design reads the system color through the control's
          style services; the port synthesizes it with the engine helper. }
        C := CubxThemedGetSystemColor(clBtnShadow);
      end;
      R := ARect;
      R.Left := ARect.Right - CubxPPIScale(14, ItemInfo.CurrentPPI);
      CubxDrawLine(ACanvas, R.Left, R.Top + 1, R.Left, R.Bottom - 1, C);
    end;
  end;
end;

procedure CubxDrawXPMenuSeparator(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; MenuItemStyle, Vertical: Boolean; DPI: Integer);
{ Legacy design CubxDrawXPMenuSeparator mirrored. The legacy design's
  style-backend label (sknDelphiStyle) shares the themed branch; that
  backend drops (design decision 2). The legacy design's dead
  ToolbarPartFlags const (unused in its body) is not ported. }
var
  R: TRect;
  C: TColor;
  VistaSeparatorSize: TSize;
  Details: TThemedElementDetails;
  SkinType: TCubxSkinType;
begin
  R := ARect;
  SkinType := CubxSkinManager.GetSkinType(AControl);
  case SkinType of
    sknNone:
      if not Vertical then begin
        R.Top := (R.Top + R.Bottom) div 2 - 1;
        DrawEdge(ACanvas.Handle, R, EDGE_ETCHED, BF_TOP);
      end
      else begin
        R.Left := (R.Left + R.Right) div 2 - 1;
        DrawEdge(ACanvas.Handle, R, EDGE_ETCHED, BF_LEFT);
      end;
    sknWindows:
      if MenuItemStyle then begin
        if CubxIsWinVistaOrUp then begin
          Details := ThemeServices.GetElementDetails(tmPopupSeparator);
          VistaSeparatorSize :=
            CubxSkinManager.CurrentSkin.GetThemedElementSize(AControl,
              ACanvas, Details, DPI);
          R := CubxCenterRectVert(R, VistaSeparatorSize.cy);
          CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
            AControl, ACanvas, R, Details, DPI);
        end
        else
          if Vertical then begin
            R.Left := (R.Left + R.Right) div 2 - 1;
            DrawEdge(ACanvas.Handle, R, EDGE_ETCHED, BF_LEFT);
          end
          else begin
            R.Top := (R.Top + R.Bottom) div 2 - 1;
            DrawEdge(ACanvas.Handle, R, EDGE_ETCHED, BF_TOP);
          end;
      end
      else begin
        CubxSkinManager.CurrentSkin.GetThemedElementDetails(AControl,
          skncSeparator, Vertical, False, False, False, False, False,
          False, Details);
        CubxSkinManager.CurrentSkin.PaintThemedElementBackground(AControl,
          ACanvas, R, Details, DPI);
      end;
    sknSkin:
      if not Vertical then begin
        R.Top := (R.Bottom + R.Top) div 2 - 1;
        R.Bottom := R.Top;
        C := CubxSkinManager.CurrentSkin.Options(skncSeparator,
          sknsNormal).Body.Color1;
        CubxDrawLine(ACanvas, R.Left, R.Top, R.Right, R.Bottom, C);
        Types.OffsetRect(R, 0, 1);
        C := CubxSkinManager.CurrentSkin.Options(skncSeparator,
          sknsNormal).Body.Color2;
        CubxDrawLine(ACanvas, R.Left, R.Top, R.Right, R.Bottom, C);
      end
      else begin
        R.Left := (R.Right + R.Left) div 2 - 1;
        R.Right := R.Left;
        InflateRect(R, 0, -3);
        C := CubxSkinManager.CurrentSkin.Options(skncSeparator,
          sknsNormal).Body.Color1;
        CubxDrawLine(ACanvas, R.Left, R.Top, R.Right, R.Bottom, C);
        Types.OffsetRect(R, 1, 0);
        C := CubxSkinManager.CurrentSkin.Options(skncSeparator,
          sknsNormal).Body.Color2;
        CubxDrawLine(ACanvas, R.Left, R.Top, R.Right, R.Bottom, C);
      end;
  end;
end;

{ ---------------------------------------------------------------- }
{ Edit-frame and rectangle painters (pass 4.5c)                     }
{ ---------------------------------------------------------------- }

procedure CubxDrawXPEditFrame(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled, HotTrack, ClipContent, AutoAdjust: Boolean;
  DPI: Integer);
{ Legacy design CubxDrawXPEditFrame mirrored. The legacy design's style-backend
  label (sknDelphiStyle) shares the themed branch; that backend drops
  (design decision 2). The legacy design's control-level overload (framed
  window painting) is not ported: no in-port caller exists. }
var
  BorderR: TRect;
  State: TCubxSkinStatesType;
  Entry: TCubxSkinOptionEntry;
begin
  if ClipContent then begin
    BorderR := ARect;
    if HotTrack then
      InflateRect(BorderR, -1, -1)
    else
      InflateRect(BorderR, -2, -2);
    ExcludeClipRect(ACanvas.Handle, BorderR.Left, BorderR.Top,
      BorderR.Right, BorderR.Bottom);
  end;
  try
    case CubxSkinManager.GetSkinType(AControl) of
      sknNone:
        if HotTrack then
          CubxDrawRectangle(ACanvas, ARect, 0, clBtnShadow, clBtnHighlight,
            clBtnFace, clBtnFace)
        else
          CubxDrawRectangle(ACanvas, ARect, 0, clBtnFace, clBtnFace,
            clBtnFace, clBtnFace);
      sknWindows:
        CubxSkinManager.CurrentSkin.PaintThemedElementBackground(AControl,
          ACanvas, ARect, skncEditFrame, Enabled, False, HotTrack, False,
          False, False, False, DPI);
      sknSkin:
        begin
          State := CubxSkinManager.CurrentSkin.GetState(Enabled, False,
            HotTrack, False);
          { Try to adjust the borders if only the internal borders are
            specified - controls that paint their edit frame this way
            (the panel under hot-track, the list boxes, etc) rely on
            the AutoAdjust branch. }
          if AutoAdjust then begin
            Entry := CubxSkinManager.CurrentSkin.Options(skncEditFrame,
              State).Borders;
            if (Entry.Color1 = clNone) and (Entry.Color2 = clNone) and
              (Entry.Color3 <> clNone) and (Entry.Color4 <> clNone) then
            begin
              CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
                skncEditFrame, State, True, False);
              { NOTE: the legacy design relies on the defaulted internal
                colors of the rectangle helper; the port spells them
                out (the ported helper takes them explicitly). }
              CubxDrawRectangle(ACanvas, ARect, Entry.SkinType,
                Entry.Color3, Entry.Color4, clNone, clNone);
              Exit;
            end;
          end;

          CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
            skncEditFrame, State, True, True);
        end;
    end;
  finally
    if ClipContent then
      SelectClipRgn(ACanvas.Handle, 0);
  end;
end;

procedure CubxDrawXPTooltipBackground(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect);
var
  ClipRect: TRect;
  Details: TThemedElementDetails;
begin
  { NOTE: the legacy design additionally paints a manual gradient when the
    Delphi style backend is active (the sknDelphiStyle branch); that
    backend is dropped in this port. }
  if CubxIsWinVistaOrUp and
    (CubxSkinManager.GetSkinType(AControl) = sknWindows) then begin
    { Paint the themed tooltip background if themes are enabled }
    ClipRect := ARect;
    InflateRect(ARect, 4, 4);
    Details := ThemeServices.GetElementDetails(tttStandardNormal);
    ThemeServices.DrawElement(ACanvas.Handle, Details, ARect, @ClipRect);
  end
  else
    ACanvas.FillRect(ARect);
end;

procedure CubxDrawXPDock(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Vertical: Boolean; DPI: Integer);
begin
  { NOTE: the legacy design merges the Delphi-style case with the themed
    one; that backend drops (design decision 2). The themed fill color
    reads through the engine themed system-color helper (design
    decision 4); the legacy design passes the Vertical flag as the enabled
    flag of the themed call - mirrored. }
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone:
      begin
        ACanvas.Brush.Color := clBtnFace;
        ACanvas.FillRect(ARect);
      end;
    sknWindows:
      begin
        if Vertical then Inc(ARect.Bottom, 1);  // Fix WindowsXP bug
        ACanvas.Brush.Color := CubxThemedGetSystemColor(clBtnFace);
        ACanvas.FillRect(ARect);
        CubxSkinManager.CurrentSkin.PaintThemedElementBackground(AControl,
          ACanvas, ARect, skncDock, Vertical, False, False, False,
          False, False, False, DPI);
      end;
    sknSkin:
      CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
        skncDock, sknsNormal, True, True, Vertical);
  end;
end;

procedure CubxDrawXPToolbar(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Docked, Floating, Vertical, PaintSkinBackground,
  PaintBorders: Boolean; SkinComponent: TCubxSkinComponentsType);
begin
  { NOTE: the legacy design merges a Delphi-style sub-branch into the themed
    case (the style-services rectangle pair); that backend drops, so
    the Windows-theme branch stands alone. }
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone:
      if PaintBorders and Docked then
        DrawEdge(ACanvas.Handle, ARect, BDR_RAISEDINNER,
          BF_RECT or BF_ADJUST);
    sknWindows:
      if PaintBorders and Docked then
        CubxDrawRectangle(ACanvas, ARect, 0, CubxLighten(clBtnFace, 24),
          CubxLighten(clBtnFace, -32), clNone, clNone);
    sknSkin:
      if Docked or Floating then begin
        if Floating and CubxSkinManager.CurrentSkin.Options(
          SkinComponent, sknsNormal).Body.IsEmpty then
          { Floating and the component has no body: paint the dock
            background instead }
          CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
            skncDock, sknsNormal, True, False)
        else begin
          if Floating then
            PaintBorders := False;
          CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
            SkinComponent, sknsNormal, PaintSkinBackground, PaintBorders,
            Vertical);
        end;
      end;
  end;
end;

procedure CubxDrawXPToolbarGrip(W: TCubxCustomDockableWindow;
  ACanvas: TCanvas; ARect: TRect);
var
  GripR, CloseR, BgR: TRect;
  GripSize, DPI, PP1, PP2, PP3: Integer;
  Vertical: Boolean;
  C1, C2: TColor;
  State: TCubxSkinStatesType;
  Toolbar: TCubxCustomDockableWindowAccess;
begin
  { NOTE: the grip members the painter reads are protected on the base
    class; the legacy design reaches them through its own access class -
    mirrored here. }
  Toolbar := TCubxCustomDockableWindowAccess(W);
  GripSize := Toolbar.DragHandleSize;
  if GripSize <= 0 then Exit;

  { NOTE: the legacy design asks the shared vertical-window helper; the
    toolbar unit keeps its copy implementation-private, so the same
    dock-position logic is inlined here (the tool-window unit does the
    same in its IsVertical). }
  if Assigned(Toolbar.CurrentDock) then
    Vertical := Toolbar.CurrentDock.Position in [dpLeft, dpRight]
  else
    Vertical := False;

  GripR := ARect;
  if Vertical then begin
    GripR.Bottom := GripR.Top + GripSize;
    InflateRect(GripR, -2, 0);
  end
  else begin
    GripR.Right := GripR.Left + GripSize;
    InflateRect(GripR, 0, -2);
  end;

  DPI := CubxGetControlDPI(W);
  PP1 := CubxPPIScale(1, DPI);
  PP2 := CubxPPIScale(2, DPI);
  PP3 := CubxPPIScale(3, DPI);

  if Toolbar.DragHandleStyle <> dhNone then begin
    CloseR := ARect;
    if Toolbar.CloseButtonWhenDocked then begin
      if Vertical then begin
        CloseR.Left := ARect.Right - GripSize;
        CloseR.Right := CloseR.Left + GripSize - PP2;
        CloseR.Top := ARect.Top + PP2;
        CloseR.Bottom := CloseR.Top + GripSize - PP2;
        Dec(GripR.Right, GripSize - PP1);
      end
      else begin
        CloseR.Left := ARect.Left + PP2;
        CloseR.Right := CloseR.Left + GripSize - PP2;
        CloseR.Top := ARect.Top + PP2;
        CloseR.Bottom := CloseR.Top + GripSize - PP2;
        Inc(GripR.Top, GripSize - PP1);
      end;
    end;

    case CubxSkinManager.GetSkinType(W) of
      sknNone:
        begin
          Types.OffsetRect(CloseR, -PP1, -PP1);
          if Vertical then begin
            if Toolbar.CloseButtonWhenDocked then
              if Toolbar.DragHandleStyle = dhDouble then Inc(GripR.Top, PP1)
              else Inc(GripR.Top, PP3);
            Inc(GripR.Top, PP3);
            GripR.Bottom := GripR.Top + PP3;
          end
          else begin
            if Toolbar.CloseButtonWhenDocked then
              if Toolbar.DragHandleStyle = dhDouble then Inc(GripR.Left, PP1)
              else Inc(GripR.Left, PP3);
            Inc(GripR.Left, PP3);
            GripR.Right := GripR.Left + PP3;
          end;
          DrawEdge(ACanvas.Handle, GripR, BDR_RAISEDINNER, BF_RECT);
          ACanvas.Pixels[GripR.Left, GripR.Bottom - 1] := clBtnHighlight;
          if Toolbar.DragHandleStyle = dhDouble then begin
            if Vertical then Types.OffsetRect(GripR, 0, PP3)
            else Types.OffsetRect(GripR, PP3, 0);
            DrawEdge(ACanvas.Handle, GripR, BDR_RAISEDINNER, BF_RECT);
            ACanvas.Pixels[GripR.Left, GripR.Bottom - 1] := clBtnHighlight;
          end;

          // Close button
          if Toolbar.CloseButtonWhenDocked then begin
            if Toolbar.CloseButtonDown then
              DrawEdge(ACanvas.Handle, CloseR, BDR_SUNKENOUTER, BF_RECT)
            else
              if Toolbar.CloseButtonHover then
                DrawEdge(ACanvas.Handle, CloseR, BDR_RAISEDINNER, BF_RECT);
            if Toolbar.CloseButtonDown then Types.OffsetRect(CloseR, PP1, PP1);
            CubxDrawGlyphPattern(ACanvas, CloseR, gptToolbarClose,
              clBtnText, DPI);
          end;
        end;
      sknWindows:
        begin
          { NOTE: the legacy design's Delphi-style sub-branch (the gripper
            descriptors through the style services, with extra offsets)
            drops with that backend; the Windows-theme gripper stands
            alone. The bottom clip stays: the legacy design applies it to
            the themed draw regardless of the style backend. }
          if Vertical then
            InflateRect(GripR, -PP3, 0)
          else
            InflateRect(GripR, 0, -PP3);
          BgR := ARect;
          if Vertical then
            BgR.Bottom := BgR.Top + GripSize + PP2
          else
            BgR.Right := BgR.Left + GripSize + PP2;
          CubxFillRect(ACanvas, BgR, clBtnFace);
          CubxDrawXPGrip(ACanvas, GripR, GetSysColor(COLOR_BTNSHADOW),
            GetSysColor(COLOR_BTNHIGHLIGHT), DPI);

          // Close button
          if Toolbar.CloseButtonWhenDocked then begin
            CubxSkinManager.CurrentSkin.PaintThemedElementBackground(W,
              ACanvas, CloseR, skncToolbarItem, True, Toolbar.CloseButtonDown,
              Toolbar.CloseButtonHover, False, False, False, False, DPI);
            CubxDrawGlyphPattern(ACanvas, CloseR, gptToolbarClose,
              clBtnText, DPI);
          end;
        end;
      sknSkin:
        begin
          if Vertical then
            InflateRect(GripR, -PP3, 0)
          else
            InflateRect(GripR, 0, -PP3);
          C1 := CubxSkinManager.CurrentSkin.Options(skncToolbarGrip,
            sknsNormal).Body.Color1;
          C2 := CubxSkinManager.CurrentSkin.Options(skncToolbarGrip,
            sknsNormal).Body.Color2;
          CubxDrawXPGrip(ACanvas, GripR, C1, C2, DPI);

          // Close button
          if Toolbar.CloseButtonWhenDocked then begin
            State := sknsNormal;
            if Toolbar.CloseButtonDown then
              State := sknsPushed
            else if Toolbar.CloseButtonHover then
              State := sknsHotTrack;
            CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, CloseR,
              skncToolbarItem, State, True, True);
            if Toolbar.CloseButtonDown then Types.OffsetRect(CloseR, PP1, PP1);
            CubxDrawGlyphPattern(ACanvas, CloseR, gptToolbarClose,
              CubxSkinManager.CurrentSkin.GetTextColor(W,
                skncToolbarItem, State), DPI);
          end;
        end;
    end;
  end;
end;

{ ---------------------------------------------------------------- }
{ Item info                                                         }
{ ---------------------------------------------------------------- }

procedure CubxFillItemInfo(ACanvas: TCanvas; IV: TCubxSkinItemViewer;
  out ItemInfo: TCubxMenuItemInfo);
{ The legacy design's fill-item-info helper. NOTE: the legacy design accepts the
  base viewer because other viewers fill info too; the port restricts it
  to the skin viewer, so the isinstance dispatches collapse. }
var
  Item: TCubxSkinItemAccess;
  IsHoverItem, IsOpen, IsPushed: Boolean;
  IsSplit, IsComboPushed: Boolean;
  IsToolbarStyle, ImageIsShown: Boolean;
  ImgSize, RightImageSize: TSize;
begin
  Item := TCubxSkinItemAccess(IV.Item);

  IsToolbarStyle := IV.IsToolbarStyle;
  IsOpen := IV = IV.View.OpenViewer;
  IsHoverItem := IV = IV.View.Selected;
  IsPushed := IsHoverItem and (IsOpen or (IV.View.MouseOverSelected and
    IV.View.Capture and IsToolbarStyle));
  IsSplit := tbisCombo in Item.ItemStyle;
  IsComboPushed := IsSplit and IsPushed and not IV.View.Capture;
  if IsComboPushed then IsPushed := False;

  ImgSize.cx := 0;
  ImgSize.cy := 0;
  RightImageSize.cx := 0;
  RightImageSize.cy := 0;
  ImageIsShown := False;
  if IV.GetImageShown then begin
    ImgSize := IV.GetImageSize;
    if (ImgSize.cx > 0) and (ImgSize.cy > 0) then
      ImageIsShown := True;
  end;
  RightImageSize := IV.GetRightImageSize;

  FillChar(ItemInfo, SizeOf(ItemInfo), 0);
  ItemInfo.CurrentPPI := CubxGetControlDPI(IV.View.Window);
  ItemInfo.Enabled := Item.Enabled or IV.View.Customizing;
  ItemInfo.Pushed := IsPushed;
  ItemInfo.Checked := Item.Checked;
  ItemInfo.HotTrack := IsHoverItem;
  ItemInfo.ImageShown := ImageIsShown;
  ItemInfo.ImageOrCheckShown := ImageIsShown or
    (not IsToolbarStyle and Item.Checked);
  ItemInfo.ImageSize := ImgSize;
  ItemInfo.RightImageSize := RightImageSize;
  ItemInfo.IsDesigning := csDesigning in IV.View.ComponentState;
  ItemInfo.IsOnMenuBar := vsMenuBar in IV.View.Style;
  ItemInfo.IsVertical := (IV.View.Orientation = tbvoVertical) and not IsSplit;
  ItemInfo.IsOnToolbox := IV.IsOnToolBoxPopup;
  ItemInfo.IsOpen := IsOpen;
  ItemInfo.IsSplit := IsSplit;
  ItemInfo.ComboRect := Rect(0, 0, 0, 0);
  // HasArrow = tboDropdownArrow or (Submenu and Combo)
  ItemInfo.HasArrow := (tboDropdownArrow in Item.Options) or
    ((tbisSubmenu in Item.ItemStyle) and (tbisCombo in Item.ItemStyle));
  ItemInfo.ToolbarStyle := IsToolbarStyle;

  if ItemInfo.ToolbarStyle then
  begin
    if ItemInfo.HasArrow then
      ItemInfo.ComboPart := cpCombo;
    if ItemInfo.IsSplit then
      ItemInfo.ComboPart := cpSplitLeft;
  end
  else begin
    // Only for menu items
    if IV.View.Window is TCubxSkinPopupWindow then
      CubxSkinManager.CurrentSkin.GetMenuItemMargins(ACanvas,
        TCubxSkinPopupWindow(IV.View.Window).MaximumImageSize.cx,
        ItemInfo.MenuMargins, ItemInfo.CurrentPPI)
    else
      CubxSkinManager.CurrentSkin.GetMenuItemMargins(ACanvas, ImgSize.cx,
        ItemInfo.MenuMargins, ItemInfo.CurrentPPI);
  end;

  if tbisClicksTransparent in Item.ItemStyle then
    ItemInfo.State := CubxSkinManager.CurrentSkin.GetState(
      ItemInfo.Enabled, False, False, False)
  else
    ItemInfo.State := CubxSkinManager.CurrentSkin.GetState(
      ItemInfo.Enabled, ItemInfo.Pushed, ItemInfo.HotTrack,
      ItemInfo.Checked);

  ItemInfo.ComboState := sknsNormal;
  if IsSplit then begin
    ItemInfo.ComboState := ItemInfo.State;
    if IsComboPushed then
      ItemInfo.ComboState := sknsPushed
    else
      case ItemInfo.State of
        sknsPushed: ItemInfo.ComboState := sknsHotTrack;
        sknsChecked: ItemInfo.ComboState := sknsNormal;
        sknsCheckedAndHotTrack: ItemInfo.ComboState := sknsHotTrack;
      end;
  end;

  ItemInfo.SkinType := CubxSkinManager.GetSkinType(IV.View.Window);

  // [Theme-Change]
  // The Default theme paints the caption of the pushed button in a down
  // state, this only happens when the Item is on a toolbar and:
  // 1) Windows themes are enabled and the item is not on a menubar
  // 2) Windows themes are disabled
  ItemInfo.IsSunkenCaption := False;
  if (ItemInfo.Pushed or ItemInfo.Checked) and ItemInfo.ToolbarStyle then
    ItemInfo.IsSunkenCaption := (not ItemInfo.IsOnMenuBar and
      (ItemInfo.SkinType = sknWindows)) or (ItemInfo.SkinType = sknNone);
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinCustomItem                                               }
{ ---------------------------------------------------------------- }

constructor TCubxSkinCustomItem.Create(AOwner: TComponent);
begin
  inherited;
  FFontSettings := TCubxFontSettings.Create;
  TCubxFontSettingsAccess(FFontSettings).OnChange := @FontSettingsChanged;
  FAlignment := taCenter;
  FCaptionGlowColor := clYellow;
  FCustomWidth := -1;
  FCustomHeight := -1;
  FMargins := 0;
  SetStretch(True);
  FWrapping := twWrap;
end;

destructor TCubxSkinCustomItem.Destroy;
begin
  FreeAndNil(FFontSettings);
  inherited;
end;

procedure TCubxSkinCustomItem.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = Control) then Control := nil;
end;

procedure TCubxSkinCustomItem.ActionChange(Sender: TObject;
  CheckDefaults: Boolean);
begin
  if Action is TCustomAction then
    with TCustomAction(Sender) do begin
      if not CheckDefaults or (Self.Caption = '') then
        Self.Caption := Caption;
      if not CheckDefaults or (Self.Hint = '') then
        Self.Hint := Hint;
    end;
  inherited;
end;

function TCubxSkinCustomItem.DialogChar(CharCode: Word): Boolean;
{ NOTE: the port base has no DialogChar dispatch yet; kept virtual for
  API parity with the legacy design (TCubxSkinCustomLabelItem overrides it). }
begin
  Result := False;
end;

procedure TCubxSkinCustomItem.DoDrawAdjustFont(AFont: TFont;
  State: TCubxSkinStatesType);
begin
  // Do nothing
end;

procedure TCubxSkinCustomItem.DoDrawHint(AHintBitmap: TBitmap;
  var AHint: string; var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawHint) then FOnDrawHint(Self, AHintBitmap, AHint, PaintDefault);
end;

procedure TCubxSkinCustomItem.DoDrawButton(ACanvas: TCanvas; ARect: TRect;
  ItemInfo: TCubxMenuItemInfo; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawItem) then
    FOnDrawItem(Self, ACanvas, ARect, ItemInfo, PaintStage, PaintDefault);
end;

procedure TCubxSkinCustomItem.DoDrawCaption(ACanvas: TCanvas;
  ClientAreaRect: TRect; State: TCubxSkinStatesType; var ACaption: string;
  var CaptionRect: TRect; var CaptionFormat: Cardinal;
  IsTextRotated: Boolean; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawCaption) then
    FOnDrawCaption(Self, ACanvas, ClientAreaRect, State, ACaption,
      CaptionRect, CaptionFormat, IsTextRotated, PaintStage, PaintDefault);
end;

procedure TCubxSkinCustomItem.DoDrawImage(ACanvas: TCanvas;
  State: TCubxSkinStatesType; const PaintStage: TCubxPaintStage;
  var AImageList: TCustomImageList; var AImageIndex: Integer;
  var ARect: TRect; var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawImage) then
    FOnDrawImage(Self, ACanvas, State, PaintStage, AImageList, AImageIndex,
      ARect, PaintDefault);
end;

procedure TCubxSkinCustomItem.DoPopupShowingChanged(
  APopupWindow: TCubxPopupWindow; IsVisible: Boolean);
{ This method is called by TCubxSkinPopupWindow when the popup is
  opened and closed. }
begin
  if Assigned(APopupWindow) then begin
    if IsVisible then begin
      if Assigned(FOnInitPopup) then FOnInitPopup(Self, APopupWindow.View);
    end
    else begin
      if Assigned(FOnClosePopup) then FOnClosePopup(Self);
    end;
  end;
end;

procedure TCubxSkinCustomItem.FontSettingsChanged(Sender: TObject);
begin
  Change(True);
end;

function TCubxSkinCustomItem.GetActionLinkClass: TCubxItemActionLinkClass;
begin
  Result := TCubxSkinCustomItemActionLink;
end;

function TCubxSkinCustomItem.GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
begin
  Result := TCubxSkinItemViewer;
end;

function TCubxSkinCustomItem.GetPopupWindowClass: TCubxPopupWindowClass;
begin
  Result := TCubxSkinPopupWindow;
end;

procedure TCubxSkinCustomItem.Click;
begin
  if Assigned(FControl) then ToggleControl;
  inherited;
end;

procedure TCubxSkinCustomItem.InitiateAction;
begin
  inherited;
  UpdateProps;
end;

procedure TCubxSkinCustomItem.Invalidate;
begin
  Change(False);
end;

procedure TCubxSkinCustomItem.SetAlignment(const Value: TAlignment);
begin
  if FAlignment <> Value then begin
    FAlignment := Value;
    Change(False);
  end;
end;

procedure TCubxSkinCustomItem.SetAnchored(const Value: Boolean);
begin
  if FAnchored <> Value then begin
    FAnchored := Value;
  end;
end;

procedure TCubxSkinCustomItem.SetCaptionGlow(const Value: TCubxGlowDirection);
begin
  if FCaptionGlow <> Value then begin
    FCaptionGlow := Value;
    Change(False);
  end;
end;

procedure TCubxSkinCustomItem.SetCaptionGlowColor(const Value: TColor);
begin
  if FCaptionGlowColor <> Value then begin
    FCaptionGlowColor := Value;
    Change(False);
  end;
end;

procedure TCubxSkinCustomItem.SetControl(const Value: TControl);
begin
  if FControl <> Value then
  begin
    FControl := Value;
    if Assigned(Value) then
      Value.FreeNotification(Self);
    UpdateProps;
  end;
end;

procedure TCubxSkinCustomItem.SetCustomWidth(Value: Integer);
begin
  if Value < 0 then Value := -1;
  if FCustomWidth <> Value then begin
    FCustomWidth := Value;
    Change(True);
  end;
end;

procedure TCubxSkinCustomItem.SetCustomHeight(Value: Integer);
begin
  if Value < 0 then Value := -1;
  if FCustomHeight <> Value then begin
    FCustomHeight := Value;
    Change(True);
  end;
end;

procedure TCubxSkinCustomItem.SetFontSettings(const Value: TCubxFontSettings);
begin
  FFontSettings.Assign(Value);
end;

procedure TCubxSkinCustomItem.SetMargins(Value: Integer);
begin
  if FMargins <> Value then begin
    FMargins := Value;
    Change(True);
  end;
end;

procedure TCubxSkinCustomItem.SetMinHeight(const Value: Integer);
begin
  if Value <> FMinHeight then begin
    FMinHeight := Value;
    Change(True);
  end;
end;

procedure TCubxSkinCustomItem.SetMinWidth(const Value: Integer);
begin
  if Value <> FMinWidth then begin
    FMinWidth := Value;
    Change(True);
  end;
end;

procedure TCubxSkinCustomItem.SetStretch(const Value: Boolean);
begin
  if FStretch <> Value then begin
    FStretch := Value;
    Change(True);
  end;
end;

procedure TCubxSkinCustomItem.SetToolBoxPopup(const Value: Boolean);
begin
  FToolBoxPopup := Value;
  if FToolBoxPopup then
    Options := Options + [tboToolbarStyle]
  else
    Options := Options - [tboToolbarStyle];
end;

procedure TCubxSkinCustomItem.SetWrapping(const Value: TCubxTextWrapping);
begin
  if FWrapping <> Value then begin
    FWrapping := Value;
    Change(False);
  end;
end;

procedure TCubxSkinCustomItem.ToggleControl;
begin
  FControl.Visible := not FControl.Visible;
end;

procedure TCubxSkinCustomItem.UpdateProps;
begin
  if Assigned(Control) then
    if (ComponentState * [csDesigning, csLoading, csDestroying] = []) then
      Checked := Control.Visible;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinRootItem                                                }
{ ---------------------------------------------------------------- }

procedure TCubxSkinRootItem.DoPopupShowingChanged(
  APopupWindow: TCubxPopupWindow; IsVisible: Boolean);
{ This method is called by TCubxSkinPopupWindow when the popup is
  opened and closed. }
begin
  if Assigned(APopupWindow) then begin
    if IsVisible then begin
      if Assigned(FOnInitPopup) then FOnInitPopup(Self, APopupWindow.View);
    end
    else begin
      if Assigned(FOnClosePopup) then FOnClosePopup(Self);
    end;
  end;
end;

function TCubxSkinRootItem.GetPopupWindowClass: TCubxPopupWindowClass;
begin
  Result := TCubxSkinPopupWindow;
end;

procedure TCubxSkinRootItem.SetToolBoxPopup(const Value: Boolean);
begin
  FToolBoxPopup := Value;
  if FToolBoxPopup then
    Options := Options + [tboToolbarStyle]
  else
    Options := Options - [tboToolbarStyle];
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinItemViewer                                               }
{ ---------------------------------------------------------------- }

function TCubxSkinItemViewer.CaptionShown: Boolean;
var
  T: TCubxSkinToolbar;
begin
  Result := inherited CaptionShown;

  { NOTE: the legacy design tests View.Owner (a base-engine member); the port
    view exposes the hosting control through Window. }
  if Assigned(View) and Assigned(View.Window) and
    (View.Window is TCubxSkinToolbar) then begin
    T := View.Window as TCubxSkinToolbar;
    case T.DisplayMode of
      tbdmImageOnly:
        if GetImageShown then Result := False;
      tbdmTextOnly:
        Result := True;
    end;
  end;
end;

function TCubxSkinItemViewer.GetImageShown: Boolean;
begin
  Result := (Item.ImageIndex >= 0) and
    ((Item.DisplayMode in [nbdmDefault, nbdmImageAndText]) or
    (IsToolbarStyle and (Item.DisplayMode = nbdmTextOnlyInMenus)));

  { NOTE: View.Owner (legacy design) -> View.Window (port), see CaptionShown. }
  if Assigned(View) and Assigned(View.Window) and
    (View.Window is TCubxSkinToolbar) then
    if TCubxSkinToolbar(View.Window).DisplayMode = tbdmTextOnly then
      Result := False;
end;

function TCubxSkinItemViewer.GetRightImageSize: TSize;
begin
  Result.cx := 0;
  Result.cy := 0;
end;

procedure TCubxSkinItemViewer.DoDrawButton(ACanvas: TCanvas; ARect: TRect;
  ItemInfo: TCubxMenuItemInfo; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  Item.DoDrawButton(ACanvas, ARect, ItemInfo, PaintStage, PaintDefault);
end;

procedure TCubxSkinItemViewer.DoDrawCaption(ACanvas: TCanvas;
  ClientAreaRect: TRect; AState: TCubxSkinStatesType; var ACaption: string;
  var CaptionRect: TRect; var CaptionFormat: Cardinal;
  IsTextRotated: Boolean; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  Item.DoDrawCaption(ACanvas, ClientAreaRect, AState, ACaption, CaptionRect,
    CaptionFormat, IsTextRotated, PaintStage, PaintDefault);
end;

procedure TCubxSkinItemViewer.DoDrawImage(ACanvas: TCanvas;
  AState: TCubxSkinStatesType; const PaintStage: TCubxPaintStage;
  var AImageList: TCustomImageList; var AImageIndex: Integer;
  var ARect: TRect; var PaintDefault: Boolean);
begin
  Item.DoDrawImage(ACanvas, AState, PaintStage, AImageList, AImageIndex,
    ARect, PaintDefault);
end;

procedure TCubxSkinItemViewer.DoDrawHint(AHintBitmap: TBitmap;
  CursorPos: TPoint; var CursorRect: TRect; var AHint: string;
  var PaintDefault: Boolean);
begin
  { NOTE: the legacy design forwarder ignores CursorPos and CursorRect and
    forwards to the item's three-parameter DoDrawHint; mirrored. }
  Item.DoDrawHint(AHintBitmap, AHint, PaintDefault);
end;

procedure TCubxSkinItemViewer.CMHintShow(var Message: TMessage);
{ Handles the CM_HINTSHOW message: refills the hint info for the custom
  hint window and paints the stock hint bitmap. }
var
  HintInfo: PHintInfo;
  WideHint, PrevWideHint: string;
  R, TextR, CursorR: TRect;
  PaintDefault: Boolean;
begin
  HintInfo := TCMHintShow(Message).HintInfo;
  WideHint := GetHintText;
  CursorR := BoundsRect;

  { Prepare the HintInfo }
  HintInfo^.HintStr := WideHint;
  HintInfo^.CursorRect := CursorR;
  HintInfo^.HintWindowClass := CubxHintWindowClass;
  HintInfo^.HintData := CubxStockHintBitmap;
  HintInfo^.HideTimeout := 60000;

  { Prepare the HintBitmap }
  CubxStockHintBitmap.Canvas.Font.Assign(Screen.HintFont);
  CubxStockHintBitmap.Canvas.Font.Color := clInfoText;
  CubxStockHintBitmap.Canvas.Font.Height :=
    MulDiv(CubxStockHintBitmap.Canvas.Font.Height, PPIScale(96),
      Screen.PixelsPerInch);
  { NOTE: the legacy design additionally queries the Delphi style backend
    for the hint text colour (the sknDelphiStyle branch); that backend
    is dropped in this port, so the plain colour stands. }
  CubxStockHintBitmap.Canvas.Pen.Color := clBlack;
  CubxStockHintBitmap.Canvas.Brush.Color := clInfoBk;
  TextR := Rect(0, 0, 1, 1);
  CubxDrawXPText(CubxStockHintBitmap.Canvas, WideHint, TextR,
    DT_NOPREFIX or DT_CALCRECT);
  CubxStockHintBitmap.SetSize(TextR.Right + 8, TextR.Bottom + 4);
  R := Rect(0, 0, CubxStockHintBitmap.Width, CubxStockHintBitmap.Height);
  CubxDrawXPTooltipBackground(View.Window, CubxStockHintBitmap.Canvas, R);

  { Draw the hint in the HintBitmap }
  PrevWideHint := WideHint;
  PaintDefault := True;
  DoDrawHint(CubxStockHintBitmap, HintInfo^.CursorPos, CursorR, WideHint,
    PaintDefault);
  if PaintDefault then begin
    HintInfo^.HintStr := WideHint;
    HintInfo^.CursorRect := CursorR;

    { Adjust the bounds and repaint the background if it's needed }
    if WideHint <> PrevWideHint then begin
      TextR := Rect(0, 0, 1, 1);
      CubxDrawXPText(CubxStockHintBitmap.Canvas, WideHint, TextR,
        DT_NOPREFIX or DT_CALCRECT);
      CubxStockHintBitmap.SetSize(TextR.Right + 8, TextR.Bottom + 4);
      R := Rect(0, 0, CubxStockHintBitmap.Width, CubxStockHintBitmap.Height);
      CubxDrawXPTooltipBackground(View.Window, CubxStockHintBitmap.Canvas, R);
    end
    else
      R := Rect(0, 0, CubxStockHintBitmap.Width, CubxStockHintBitmap.Height);

    { Draw the hint }
    Types.OffsetRect(TextR, ((R.Right - TextR.Right) div 2) - 2,
      (R.Bottom - TextR.Bottom) div 2);
    CubxDrawXPText(CubxStockHintBitmap.Canvas, WideHint, TextR,
      DT_NOPREFIX);
  end;
end;

procedure TCubxSkinItemViewer.DoDrawAdjustFont(AFont: TFont;
  AState: TCubxSkinStatesType);
begin
  Item.FontSettings.Apply(AFont);
  AFont.Height := MulDiv(AFont.Height, CubxGetControlDPI(View.Window),
    AFont.PixelsPerInch);

  if tboDefault in Item.EffectiveOptions then
    AFont.Style := AFont.Style + [fsBold];

  if AFont.Color = clNone then
    AFont.Color := GetTextColor(AState);

  Item.DoDrawAdjustFont(AFont, AState);
end;

procedure TCubxSkinItemViewer.DrawItemImage(ACanvas: TCanvas; ARect: TRect;
  ItemInfo: TCubxMenuItemInfo; ImgIndex: Integer);
var
  PaintDefault: Boolean;
  ImgList: TCustomImageList;
  PatternColor: TColor;
begin
  ImgList := GetImageList;

  PaintDefault := True;
  DoDrawImage(ACanvas, ItemInfo.State, pstPrePaint, ImgList, ImgIndex, ARect, PaintDefault);
  if PaintDefault and Assigned(ImgList) then
    if ImgList = CubxMDIButtonsImgList then begin
      { The MDI dummy list carries glyph indices only (0=Close,
        1=Maximize, 2=Minimize, 3=Restore - matching TCubxGlyphPattern);
        the glyph is painted as a pattern. }
      if (Item.Enabled) and not IsToolbarStyle and
        (CubxSkinManager.GetSkinType(View.Window) <> sknSkin) then
        PatternColor := clMenuText
      else
        PatternColor := GetTextColor(ItemInfo.State);
      CubxDrawGlyphPattern(ACanvas, ARect, TCubxGlyphPattern(ImgIndex),
        PatternColor, CubxGetControlDPI(View.Window));
    end
    else
      if (ImgIndex >= 0) and (ImgIndex < ImgList.Count) then
        CubxDrawXPMenuItemImage(ACanvas, ARect, ItemInfo, ImgList, ImgIndex);
  PaintDefault := True;
  DoDrawImage(ACanvas, ItemInfo.State, pstPostPaint, ImgList, ImgIndex, ARect, PaintDefault);
end;

procedure TCubxSkinItemViewer.DrawItemRightImage(ACanvas: TCanvas; ARect: TRect;
  ItemInfo: TCubxMenuItemInfo);
begin
  // Do nothing
end;

procedure TCubxSkinItemViewer.InternalCalcSize(const Canvas: TCanvas;
  CalcStretch: Boolean; var AWidth, AHeight: Integer);
var
  I, W, H: Integer;
  SplitBtnArrowSize: Integer;
  ImgSize, RightImgSize: TSize;
  GlyphTop, ToolbarStyle: Boolean;
  WS: string;
  TextMetric: TTextMetric;
  MenuMargins: TCubxMenuItemMarginsInfo;
  { AState: an FPC local cannot shadow the inherited public State field of
    TCubxItemViewer (duplicate identifier). }
  AState: TCubxSkinStatesType;
  IsHoverItem, IsOpen, IsPushed: Boolean;
  TextInfo: TCubxTextInfo;
  TB: TCubxSkinToolbar;
  TView: TCubxSkinToolbarViewAccess;
  AItem: TCubxSkinItemAccess;
begin
  { NOTE: the legacy design adds PPIScale(2) to the split-button arrow width
    for sknWindows/sknDelphiStyle; sknNone uses the +PPIScale(1) branch. }
  SplitBtnArrowSize := cubxDropdownComboArrowWidth + PPIScale(1); // 12

  ToolbarStyle := IsToolbarStyle;

  ImgSize := GetImageSize;
  if (ImgSize.CX <= 0) or (ImgSize.CY <= 0) then begin
    ImgSize.CX := 0;
    ImgSize.CY := 0;
  end;
  RightImgSize := GetRightImageSize;
  if (RightImgSize.CX <= 0) or (RightImgSize.CY <= 0) then begin
    RightImgSize.CX := 0;
    RightImgSize.CY := 0;
  end;

  GlyphTop := False;
  if tboImageAboveCaption in Item.EffectiveOptions then
    GlyphTop := True;

  AItem := TCubxSkinItemAccess(Item);

  // Setup font and get the text info
  IsOpen := Self = View.OpenViewer;
  IsHoverItem := Self = View.Selected;
  IsPushed := IsHoverItem and (IsOpen or (View.MouseOverSelected and View.Capture));
  AState := CubxSkinManager.CurrentSkin.GetState(Item.Enabled, IsPushed,
    IsHoverItem, Item.Checked);
  GetTextInfo(Canvas, AState, TextInfo);

  // Measure size
  if ToolbarStyle then begin
    AWidth := PPIScale(6);
    AHeight := PPIScale(6);

    if CaptionShown then begin
      Inc(AWidth, TextInfo.TextSize.CX);
      Inc(AHeight, TextInfo.TextSize.CY);
      if not TextInfo.IsTextRotated then Inc(AWidth, PPIScale(4))
      else Inc(AHeight, PPIScale(4));
    end;

    if GetImageShown and (ImgSize.CX > 0) and (ImgSize.CY > 0) then begin
      if not GlyphTop then begin
        if not TextInfo.IsTextRotated then begin
          Inc(AWidth, ImgSize.CX);
          Inc(AWidth);
          if AHeight < ImgSize.CY + PPIScale(6) then AHeight := ImgSize.CY + PPIScale(6);
        end
        else begin
          Inc(AHeight, ImgSize.CY);
          Inc(AHeight);
          if AWidth < ImgSize.CX + PPIScale(6) then AWidth := ImgSize.CX + PPIScale(6);
        end;
      end
      else begin
        Inc(AHeight, ImgSize.CY);
        if AWidth < ImgSize.CX + PPIScale(7) then AWidth := ImgSize.CX + PPIScale(7);
      end;
    end;

    if (RightImgSize.cx > 0) and (RightImgSize.cy > 0) then begin
      if View.Orientation = tbvoVertical then
        Inc(AHeight, PPIScale(4) + RightImgSize.cy)
      else
        Inc(AWidth, PPIScale(4) + RightImgSize.cx);
    end;

    if (tbisSubmenu in AItem.ItemStyle) and (tbisCombo in AItem.ItemStyle) then
      Inc(AWidth, SplitBtnArrowSize)
    else begin
      if tboDropdownArrow in Item.Options then
        if not GlyphTop or (ImgSize.CX = 0) or TextInfo.IsTextRotated then begin
          if View.Orientation = tbvoVertical then Inc(AHeight, cubxDropdownArrowWidth)
          else Inc(AWidth, cubxDropdownArrowWidth);
        end
        else
          if GlyphTop and (TextInfo.IsTextRotated xor (View.Orientation <> tbvoVertical)) then begin
            W := ImgSize.CX + cubxDropdownArrowWidth + PPIScale(2);
            if W > AWidth - PPIScale(7) then AWidth := W + PPIScale(7);
          end
          else begin
            H := ImgSize.CY + cubxDropdownArrowWidth + PPIScale(2);
            if H > AHeight - PPIScale(7) then AHeight := H + PPIScale(7);
          end;
    end;

    // Widen MenuBar SubMenuItems
    if (tbisSubmenu in AItem.ItemStyle) and (vsMenuBar in View.Style) then
      Inc(AWidth, PPIScale(6));

    { NOTE: the legacy design carries a bug-report comment about
      Toolbar.Stretch; dropped, the stretch logic itself is ported. }
    if CalcStretch and AItem.Stretch and (View is TCubxSkinToolbarView) and
      (View.ViewerCount > 2) then begin
      TView := TCubxSkinToolbarViewAccess(View);
      if View.Orientation = tbvoVertical then begin
        if AWidth < TView.FTallestItemSize then AWidth := TView.FTallestItemSize;
      end
      else
        if AHeight < TView.FTallestItemSize then AHeight := TView.FTallestItemSize;
    end;
  end
  else begin // Menu item
    GetTextMetrics(Canvas.Handle, TextMetric);
    Inc(TextInfo.TextSize.cy, TextMetric.tmExternalLeading);

    AWidth := TextInfo.TextSize.cx;
    AHeight := TextInfo.TextSize.cy;

    if ImgSize.cy = 0 then ImgSize.cy := PPIScale(16);
    if AHeight < ImgSize.cy then AHeight := ImgSize.cy;

    if View.Window is TCubxSkinPopupWindow then
      CubxSkinManager.CurrentSkin.GetMenuItemMargins(Canvas,
        TCubxSkinPopupWindow(View.Window).MaximumImageSize.cx, MenuMargins,
        CubxGetControlDPI(View.Window))
    else
      CubxSkinManager.CurrentSkin.GetMenuItemMargins(Canvas, ImgSize.cx,
        MenuMargins, CubxGetControlDPI(View.Window));

    Inc(AWidth, MenuMargins.Margins.Left + MenuMargins.Margins.Right);
    Inc(AHeight, MenuMargins.Margins.Top + MenuMargins.Margins.Bottom);

    Inc(AWidth, MenuMargins.GutterSize + MenuMargins.ImageTextSpace +
      MenuMargins.LeftCaptionMargin + MenuMargins.RightCaptionMargin);
    WS := Item.GetShortCutText;
    if Length(WS) > 0 then
      Inc(AWidth, (AHeight - PPIScale(6)) +
        CubxGetTextSize(Canvas.Handle, WS, True).cx);
    Inc(AWidth, AHeight); { Note: maybe this should be controlled by the theme }
  end;

  if AWidth < PPIScale(AItem.MinWidth) then AWidth := PPIScale(AItem.MinWidth);
  if AHeight < PPIScale(AItem.MinHeight) then AHeight := PPIScale(AItem.MinHeight);

  if IsRotated then begin
    H := AWidth + PPIScale(AItem.Margins);
    W := AHeight;
  end
  else begin
    W := AWidth + PPIScale(AItem.Margins);
    H := AHeight;
  end;

  // Handle Spacer, anchored and custom sized items
  // Do not scale CustomWidth/CustomHeight, it's scaled in
  // TCubxSkinToolbar.ChangeScale
  // No min size for Anchored items; 0 is the min size for SpacerItem
  if IsRotated then begin
    if AItem.CustomWidth > -1 then
      W := AItem.CustomWidth;
    if (Item is TCubxSkinRightAlignSpacerItem) or (AItem.Anchored) or
      (AItem.CustomHeight > -1) then
      H := AItem.CustomHeight;
  end
  else begin
    if (Item is TCubxSkinRightAlignSpacerItem) or (AItem.Anchored) or
      (AItem.CustomWidth > -1) then
      W := AItem.CustomWidth;
    if AItem.CustomHeight > -1 then
      H := AItem.CustomHeight;
  end;

  if W < PPIScale(AItem.MinWidth) then W := PPIScale(AItem.MinWidth);
  if H < PPIScale(AItem.MinHeight) then H := PPIScale(AItem.MinHeight);
  // Apply View.MaxSize to the height of the item
  if View.Window is TCubxSkinToolbar then begin
    TB := View.Window as TCubxSkinToolbar;
    // Do not scale MaxSize, it's scaled in TCubxSkinToolbar.ChangeScale
    I := TB.MaxSize - TB.NonClientHeight;
    if (I > -1) and (H > I) then
      H := I;
  end;

  if IsRotated then begin
    // Reverse
    AWidth := H;
    AHeight := W;
  end
  else begin
    AWidth := W;
    AHeight := H;
  end;
end;

function TCubxSkinItemViewer.IsOnToolBoxPopup: Boolean;
// Returns True if the item is on a submenu with ToolBoxPopup set to True.
begin
  Result := False;
  if Assigned(View) and Assigned(View.ParentItem) then begin
    if View.ParentItem is TCubxSkinCustomItem then
      Result := TCubxSkinCustomItem(View.ParentItem).ToolBoxPopup
    else if View.ParentItem is TCubxSkinRootItem then
      Result := TCubxSkinRootItem(View.ParentItem).ToolBoxPopup;
  end;
end;

function TCubxSkinItemViewer.IsToolbarStyle: Boolean;
// Returns True if the item is on a toolbar or has tboToolbarStyle.
// We should return False if the item is a ToolBoxPopup and the parent
// doesn't have tboToolbarStyle, the main ToolBoxPopup should be painted
// as a menu item on submenus/popups.
begin
  Result := inherited IsToolbarStyle;
  // if ToolBoxPopup and tboToolbarStyle is set see if the item is the
  // parent ToolBox submenu.
  if Result and Item.ToolBoxPopup and not View.IsToolbar and Assigned(View) and
    Assigned(View.ParentItem) then
    if not (tboToolbarStyle in View.ParentItem.EffectiveOptions) then begin
      // The parent item doesn't have tboToolbarStyle, so the current
      // item is the main ToolBoxPopup submenu.
      Result := False;
    end;
end;

procedure TCubxSkinItemViewer.CalcSize(const Canvas: TCanvas; var AWidth,
  AHeight: Integer);
begin
  InternalCalcSize(Canvas, True, AWidth, AHeight);
end;

function TCubxSkinItemViewer.GetTextColor(AState: TCubxSkinStatesType): TColor;
begin
  Result := Item.FontSettings.Color;
  if Result = clNone then begin
    if IsToolbarStyle then begin
      if View.Window is TCubxSkinToolbar then
        Result := TCubxSkinToolbarAccess(View.Window).GetItemsTextColor(AState);
      if Result = clNone then begin
        if IsOnToolBoxPopup and
          not (AState in [sknsHotTrack, sknsCheckedAndHotTrack]) then
          // If it's on a toolbox popup and it's not in a hottrack state
          // then the background is the popup, get the text color of the
          // menu items
          Result := CubxSkinManager.CurrentSkin.GetTextColor(View.Window,
            skncMenuItem, AState)
        else
          Result := CubxSkinManager.CurrentSkin.GetTextColor(View.Window,
            skncToolbarItem, AState);
      end;
    end
    else
      Result := CubxSkinManager.CurrentSkin.GetTextColor(View.Window,
        skncMenuItem, AState);
  end;
end;

procedure TCubxSkinItemViewer.GetTextInfo(ACanvas: TCanvas;
  AState: TCubxSkinStatesType; out TextInfo: TCubxTextInfo);
var
  ToolbarStyle: Boolean;
  I: Integer;
const
  WordWraps: array [TCubxTextWrapping] of Cardinal = (0,
    DT_SINGLELINE or DT_END_ELLIPSIS,
    DT_SINGLELINE or DT_PATH_ELLIPSIS, DT_WORDBREAK);

  function GetRealTextSize(TextFlags: Cardinal): TSize;
  var
    R, CaptionRect: TRect;
  begin
    TextFlags := TextFlags and not DT_SINGLELINE;
    TextFlags := TextFlags and not (DT_WORDBREAK or DT_END_ELLIPSIS or DT_PATH_ELLIPSIS);
    if (TextFlags and (DT_WORDBREAK or DT_END_ELLIPSIS or DT_PATH_ELLIPSIS)) <> 0 then begin
      // will never get here, TextFlags doesn't have wrapping
      CaptionRect := BoundsRect;
      R := Rect(0, 0, CaptionRect.Right - CaptionRect.Left, PPIScale(80));
    end
    else
      R := Rect(0, 0, 1, 1);
    CubxDrawXPText(ACanvas, TextInfo.Text, R, TextFlags or DT_CALCRECT,
      gldNone, clYellow, TextInfo.TextAngle);
    Result.cx := R.Right;
    Result.cy := R.Bottom;
  end;

begin
  ToolbarStyle := IsToolbarStyle;
  FillChar(TextInfo, SizeOf(TextInfo), 0);

  // Setup Font
  ACanvas.Font.Assign(View.GetFont);
  DoDrawAdjustFont(ACanvas.Font, AState);  // Let the Item adjust the font

  // Text Flags
  TextInfo.TextFlags := 0;
  if not CubxAreKeyboardCuesEnabled and (vsUseHiddenAccels in View.Style) and
    not (vsShowAccels in View.State) then TextInfo.TextFlags := DT_HIDEPREFIX;
  TextInfo.TextFlags := TextInfo.TextFlags or DT_VCENTER or WordWraps[Item.Wrapping];

  TextInfo.IsCaptionShown := CaptionShown;
  if TextInfo.IsCaptionShown then begin
    TextInfo.Text := GetCaptionText;

    TextInfo.IsTextRotated := IsRotated;
    if TextInfo.IsTextRotated or not ToolbarStyle then
      TextInfo.TextFlags := TextInfo.TextFlags or DT_SINGLELINE;

    TextInfo.TextSize := GetRealTextSize(TextInfo.TextFlags);
    if TextInfo.IsTextRotated then begin
      I := TextInfo.TextSize.cx;
      TextInfo.TextSize.cx := TextInfo.TextSize.cy;
      TextInfo.TextSize.cy := I;
    end;
  end
  else begin
    TextInfo.Text := '';
    TextInfo.IsTextRotated := False;
    TextInfo.TextSize.cx := 0;
    TextInfo.TextSize.cy := 0;
  end;

  if TextInfo.IsTextRotated then
    TextInfo.TextAngle := tra270
  else
    TextInfo.TextAngle := tra0;
end;

procedure TCubxSkinItemViewer.Paint(const Canvas: TCanvas;
  const ClientAreaRect: TRect; IsSelected, IsPushed, UseDisabledShadow: Boolean);
var
  ItemInfo: TCubxMenuItemInfo;
  TextInfo: TCubxTextInfo;
  TextAlignment: TAlignment;
  TextMetrics: TTextMetric;
  PaintDefault, IsSpecialDropDown: Boolean;

  R, CaptionRect, ImageRect, RightImageRect: TRect;
  P: TPoint;

  SplitBtnArrowSize, ImgAndArrowWidth: Integer;
  WS: string;
  TextC, DropDownC: TColor;

  GlyphLayout: TCubxGlyphLayout;
  AItem: TCubxSkinItemAccess;
  { NOTE: the legacy design's Paint also declares a WordWraps const here but
    never uses it (the wrapping flags are applied in GetTextInfo); it is
    omitted. }
begin
  CaptionRect := Rect(0, 0, 0, 0);
  ImageRect := Rect(0, 0, 0, 0);
  RightImageRect := Rect(0, 0, 0, 0);

  { NOTE: the legacy design re-messages protected View members through a
    view access class; the port TCubxView exposes them as public
    properties. }
  { NOTE: the legacy design computes a themed split-button arrow width for
    sknWindows/sknDelphiStyle; sknNone uses the +PPIScale(1) branch. }
  SplitBtnArrowSize := cubxDropdownComboArrowWidth + PPIScale(1); // 12

  CubxFillItemInfo(Canvas, Self, ItemInfo);

  GlyphLayout := ghlGlyphLeft;
  if tboImageAboveCaption in Item.EffectiveOptions then GlyphLayout := ghlGlyphTop;

  AItem := TCubxSkinItemAccess(Item);

  { Setup font and get the text info }
  GetTextInfo(Canvas, ItemInfo.State, TextInfo);
  TextC := Canvas.Font.Color;
  TextAlignment := Item.Alignment;

  // Special DropDown, toolbar item with arrow, image and text. The Image
  // is above the caption the arrow must be aligned with the image, above
  // the text
  IsSpecialDropDown := ItemInfo.HasArrow and not ItemInfo.IsSplit and
    ItemInfo.ToolbarStyle and (tboImageAboveCaption in Item.EffectiveOptions) and
    (ItemInfo.ImageSize.cx > 0) and not (TextInfo.IsTextRotated) and
    (Length(Item.Caption) > 0);

  { Border & Arrows }
  R := ClientAreaRect;
  if ItemInfo.ToolbarStyle then begin
    if ItemInfo.HasArrow then begin
      if ItemInfo.IsSplit then begin
        ItemInfo.ComboRect := R;
        Dec(R.Right, SplitBtnArrowSize);
        ItemInfo.ComboRect.Left := R.Right;
      end
      else
        if not IsSpecialDropDown then begin
          if View.Orientation <> tbvoVertical then
            ItemInfo.ComboRect := Rect(R.Right - cubxDropdownArrowWidth - cubxDropdownArrowMargin, 0,
              R.Right - cubxDropdownArrowMargin, R.Bottom)
          else
            ItemInfo.ComboRect := Rect(0, R.Bottom - cubxDropdownArrowWidth - cubxDropdownArrowMargin,
              R.Right, R.Bottom - cubxDropdownArrowMargin);
        end
        else begin
          // Special DropDown, toolbar item with arrow, image and text.
          // The Image is above the caption the arrow must be aligned
          // with the image, above the text
          ImgAndArrowWidth := ItemInfo.ImageSize.cx + cubxDropdownArrowWidth + PPIScale(2);
          ItemInfo.ComboRect.Right := (R.Left + R.Right + ImgAndArrowWidth + PPIScale(2)) div 2;
          ItemInfo.ComboRect.Left := ItemInfo.ComboRect.Right - cubxDropdownArrowWidth;
          ItemInfo.ComboRect.Top := (R.Top + R.Bottom - ItemInfo.ImageSize.cy - PPIScale(2) - TextInfo.TextSize.CY) div 2;
          ItemInfo.ComboRect.Bottom := ItemInfo.ComboRect.Top + ItemInfo.ImageSize.cy;
        end;
    end;

    PaintDefault := True;
    DoDrawButton(Canvas, R, ItemInfo, pstPrePaint, PaintDefault);
    if PaintDefault then
      CubxDrawXPMenuItem(View.Window, Canvas, R, ItemInfo);
    PaintDefault := True;
    DoDrawButton(Canvas, R, ItemInfo, pstPostPaint, PaintDefault);

    // Draw dropdown arrow
    if PaintDefault and ItemInfo.HasArrow then begin
      P.X := (ItemInfo.ComboRect.Left + ItemInfo.ComboRect.Right - 1) div 2;
      P.Y := (ItemInfo.ComboRect.Top + ItemInfo.ComboRect.Bottom - 1) div 2;
      { NOTE: the legacy design skips the arrow for split buttons painted by
        the Windows theme; under sknNone the arrow is always drawn. }
      begin
        DropDownC := TextC;
        if ItemInfo.IsSplit and ItemInfo.Enabled then
          DropDownC := GetTextColor(ItemInfo.ComboState);
        if ItemInfo.IsSunkenCaption then
          P := Point(P.X + PPIScale(1), P.Y + PPIScale(1));
        CubxDrawArrow(Canvas, P.X, P.Y, DropDownC, not ItemInfo.IsVertical,
          False, PPIScale(3));
      end;
      if not ItemInfo.IsSplit and not IsSpecialDropDown then begin
        if View.Orientation <> tbvoVertical then Dec(R.Right, cubxDropdownArrowWidth)
        else Dec(R.Bottom, cubxDropdownArrowWidth);
      end;
    end;

    InflateRect(R, -PPIScale(4), -PPIScale(4));  // Adjust
  end
  else begin // Menu items
    PaintDefault := True;
    DoDrawButton(Canvas, R, ItemInfo, pstPrePaint, PaintDefault);
    if PaintDefault then
      CubxDrawXPMenuItem(View.Window, Canvas, R, ItemInfo);
    PaintDefault := True;
    DoDrawButton(Canvas, R, ItemInfo, pstPostPaint, PaintDefault);

    // Draw the submenu arrows
    if PaintDefault and (tbisSubmenu in AItem.ItemStyle) then
      CubxDrawArrow(Canvas, R.Right - PPIScale(10), R.Bottom div 2, TextC,
        False, False, PPIScale(3));

    // Don't apply the margins if the menu item has tbisClicksTransparent
    // itemstyle (like a TCubxSkinLabelItem); the caption will be
    // automatically centered.
    if not (tbisClicksTransparent in AItem.ItemStyle) then begin
      Inc(R.Left, ItemInfo.MenuMargins.Margins.Left);
      Dec(R.Right, ItemInfo.MenuMargins.Margins.Right);
      Inc(R.Top, ItemInfo.MenuMargins.Margins.Top);
      Dec(R.Bottom, ItemInfo.MenuMargins.Margins.Bottom);
    end;
  end;

  { Caption }
  if TextInfo.IsCaptionShown then
  begin
    WS := GetCaptionText;

    if ItemInfo.ToolbarStyle then begin
      TextInfo.TextFlags := TextInfo.TextFlags and not DT_VCENTER;
      // When ItemInfo.RightImageSize is valid use taLeftJustify
      if (ItemInfo.RightImageSize.cx > 0) and (ItemInfo.RightImageSize.cy > 0) then
        TextAlignment := taLeftJustify;
      case TextAlignment of
        taCenter:
          if GlyphLayout = ghlGlyphTop then
            TextInfo.TextFlags := TextInfo.TextFlags or DT_CENTER;
        taRightJustify:
          TextInfo.TextFlags := TextInfo.TextFlags or DT_RIGHT;
      end;
      CubxCalcXPText(Canvas, R, WS, TextAlignment, TextInfo.TextFlags,
        ItemInfo.ImageSize, ItemInfo.RightImageSize, GlyphLayout, False,
        ItemInfo.CurrentPPI, CaptionRect, ImageRect, RightImageRect,
        TextInfo.TextAngle);

      if ItemInfo.IsSunkenCaption then
        Types.OffsetRect(CaptionRect, PPIScale(1), PPIScale(1));
    end
    else begin
      if tbisClicksTransparent in AItem.ItemStyle then begin
        // The caption should be centered on the menu popup if the item
        // has tbisClicksTransparent itemstyle (TCubxSkinLabelItem)
        TextInfo.TextFlags := TextInfo.TextFlags or DT_CENTER;
        CaptionRect := R;
      end
      else begin
        TextInfo.TextFlags := TextInfo.TextFlags or DT_LEFT or DT_VCENTER;
        GetTextMetrics(Canvas.Handle, TextMetrics);
        CaptionRect := R;
        Inc(CaptionRect.Left, ItemInfo.MenuMargins.GutterSize +
          ItemInfo.MenuMargins.ImageTextSpace + ItemInfo.MenuMargins.LeftCaptionMargin);
        if (CaptionRect.Bottom - CaptionRect.Top) -
          (TextMetrics.tmHeight + TextMetrics.tmExternalLeading) =
          ItemInfo.MenuMargins.Margins.Bottom then
          Dec(CaptionRect.Bottom);
        Inc(CaptionRect.Top, TextMetrics.tmExternalLeading);
        CaptionRect.Right := CaptionRect.Left + TextInfo.TextSize.CX;
      end;
    end;

    Canvas.Font.Color := TextC;
    PaintDefault := True;
    DoDrawCaption(Canvas, ClientAreaRect, ItemInfo.State, WS, CaptionRect,
      TextInfo.TextFlags, TextInfo.IsTextRotated, pstPrePaint, PaintDefault);
    if PaintDefault then begin
      if (not IsSelected or ItemInfo.ToolbarStyle) and
        (ItemInfo.State = sknsDisabled) and (ItemInfo.SkinType = sknNone) then
      begin
        // Emboss the disabled caption
        Types.OffsetRect(CaptionRect, PPIScale(1), PPIScale(1));
        Canvas.Font.Color := clBtnHighlight;
        CubxDrawXPText(Canvas, WS, CaptionRect, TextInfo.TextFlags,
          AItem.CaptionGlow, AItem.CaptionGlowColor, TextInfo.TextAngle);
        Types.OffsetRect(CaptionRect, -PPIScale(1), -PPIScale(1));
        Canvas.Font.Color := clGrayText;
      end;

      { NOTE: the legacy design draws glass text under Vista Aero here
        (SpIsGlassPainting/SpDrawXPGlassText); not ported. }
      CubxDrawXPText(Canvas, WS, CaptionRect, TextInfo.TextFlags,
        AItem.CaptionGlow, AItem.CaptionGlowColor, TextInfo.TextAngle);
    end;
    PaintDefault := True;
    DoDrawCaption(Canvas, ClientAreaRect, ItemInfo.State, WS, CaptionRect,
      TextInfo.TextFlags, TextInfo.IsTextRotated, pstPostPaint, PaintDefault);
  end;

  { Shortcut }
  if not ItemInfo.ToolbarStyle then
  begin
    WS := Item.GetShortCutText;
    if Length(WS) > 0 then
    begin
      CaptionRect := R;
      CaptionRect.Left := CaptionRect.Right - (CaptionRect.Bottom - CaptionRect.Top) -
        CubxGetTextSize(Canvas.Handle, WS, True).cx;
      if (CaptionRect.Bottom - CaptionRect.Top) -
        (TextMetrics.tmHeight + TextMetrics.tmExternalLeading) =
        ItemInfo.MenuMargins.Margins.Bottom then
        Dec(CaptionRect.Bottom);
      Inc(CaptionRect.Top, TextMetrics.tmExternalLeading);
      Canvas.Font.Color := TextC;
      PaintDefault := True;
      DoDrawCaption(Canvas, ClientAreaRect, ItemInfo.State, WS, CaptionRect,
        TextInfo.TextFlags, TextInfo.IsTextRotated, pstPrePaint, PaintDefault);
      if PaintDefault then
        CubxDrawXPText(Canvas, WS, CaptionRect, TextInfo.TextFlags,
          AItem.CaptionGlow, AItem.CaptionGlowColor, TextInfo.TextAngle);
      PaintDefault := True;
      DoDrawCaption(Canvas, ClientAreaRect, ItemInfo.State, WS, CaptionRect,
        TextInfo.TextFlags, TextInfo.IsTextRotated, pstPostPaint, PaintDefault);
    end;
  end;

  { Image, or check box }
  if ItemInfo.ImageOrCheckShown then begin
    if ItemInfo.ToolbarStyle then begin
      if IsRectEmpty(ImageRect) then
        ImageRect := R;
      if IsSpecialDropDown then
        Types.OffsetRect(ImageRect, (-cubxDropdownArrowWidth + PPIScale(1)) div 2, 0);
    end
    else begin
      ImageRect := R;
      ImageRect.Right := ImageRect.Left + ItemInfo.MenuMargins.GutterSize;
    end;

    if ItemInfo.ImageShown then begin
      ImageRect := CubxCenterRect(ImageRect, ItemInfo.ImageSize.cx, ItemInfo.ImageSize.cy);
      DrawItemImage(Canvas, ImageRect, ItemInfo, Item.ImageIndex);
    end
    else begin
      if not ItemInfo.ToolbarStyle and Item.Checked then begin
        { NOTE: the legacy design dispatches through
          CurrentSkin.PaintMenuCheckMark/PaintMenuRadioMark; under
          sknNone the mark is always the glyph pattern in clMenuText
          (even when disabled). }
        if Item.RadioItem then
          CubxDrawGlyphPattern(Canvas, ImageRect, gptMenuRadiomark, clMenuText,
            ItemInfo.CurrentPPI)
        else
          CubxDrawGlyphPattern(Canvas, ImageRect, gptMenuCheckmark, clMenuText,
            ItemInfo.CurrentPPI);
      end;
    end;
  end;

  { Right Image }
  if ItemInfo.ToolbarStyle and (ItemInfo.RightImageSize.cx > 0) and
    (ItemInfo.RightImageSize.cy > 0) then begin
    if IsRectEmpty(RightImageRect) then begin
      RightImageRect.Left := R.Right - ItemInfo.RightImageSize.cx;
      RightImageRect.Right := RightImageRect.Left + ItemInfo.RightImageSize.cx;
      RightImageRect.Top := R.Top + (R.Bottom - R.Top - ItemInfo.RightImageSize.cy) div 2;
      RightImageRect.Bottom := RightImageRect.Top + ItemInfo.RightImageSize.cy;
    end;
    DrawItemRightImage(Canvas, RightImageRect, ItemInfo);
  end;
end;

procedure TCubxSkinItemViewer.InternalMouseMove(Shift: TShiftState; X, Y: Integer);
begin
  // Do nothing
end;

function TCubxSkinItemViewer.GetItem: TCubxSkinCustomItem;
var
  BaseItem: TCubxItem;
begin
  BaseItem := inherited Item;
  if Assigned(BaseItem) then
    Result := BaseItem as TCubxSkinCustomItem
  else
    Result := nil;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinSubmenuItem                                              }
{ ---------------------------------------------------------------- }

constructor TCubxSkinSubmenuItem.Create(AOwner: TComponent);
begin
  inherited;
  ItemStyle := ItemStyle + [tbisSubmenu, tbisSubitemsEditable];
end;

function TCubxSkinSubmenuItem.GetDropdownCombo: Boolean;
begin
  Result := tbisCombo in ItemStyle;
end;

procedure TCubxSkinSubmenuItem.SetDropdownCombo(Value: Boolean);
begin
  if (tbisCombo in ItemStyle) <> Value then begin
    if Value then ItemStyle := ItemStyle + [tbisCombo]
    else ItemStyle := ItemStyle - [tbisCombo];
    Change(True);
  end;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinColorItem / TCubxSkinColorItemViewer                     }
{ ---------------------------------------------------------------- }

constructor TCubxSkinColorItem.Create(AOwner: TComponent);
begin
  inherited;
  FColor := clWhite;
end;

function TCubxSkinColorItem.GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
begin
  Result := TCubxSkinColorItemViewer;
end;

procedure TCubxSkinColorItem.SetColor(Value: TColor);
begin
  if FColor <> Value then begin
    FColor := Value;
    Change(False);
  end;
end;

procedure TCubxSkinColorItemViewer.DoDrawImage(ACanvas: TCanvas;
  AState: TCubxSkinStatesType; const PaintStage: TCubxPaintStage;
  var AImageList: TCustomImageList; var AImageIndex: Integer;
  var ARect: TRect; var PaintDefault: Boolean);
var
  C: TColor;
begin
  if PaintStage = pstPrePaint then begin
    if AState = sknsDisabled then begin
      Inc(ARect.Right);
      Inc(ARect.Bottom);
      DrawEdge(ACanvas.Handle, ARect, BDR_SUNKENOUTER or BDR_RAISEDINNER,
        BF_RECT);
    end
    else begin
      if not IsToolbarStyle then
        InflateRect(ARect, -2, -2);
      C := TCubxSkinColorItem(Item).Color;
      if C <> clNone then begin
        ACanvas.Brush.Color := clBtnShadow;
        ACanvas.FrameRect(ARect);
        InflateRect(ARect, -1, -1);
        ACanvas.Brush.Color := C;
        ACanvas.FillRect(ARect);
      end;
    end;
  end;
  inherited;
end;

function TCubxSkinColorItemViewer.GetImageShown: Boolean;
begin
  Result := ((Item.DisplayMode in [nbdmDefault, nbdmImageAndText]) or
    (IsToolbarStyle and (Item.DisplayMode = nbdmTextOnlyInMenus)));
end;

function TCubxSkinColorItemViewer.GetImageSize: TSize;
begin
  if IsToolbarStyle then begin
    Result.cx := PPIScale(12);
    Result.cy := PPIScale(12);
  end
  else begin
    Result.cx := PPIScale(16);
    Result.cy := PPIScale(16);
  end;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinCustomLabelItem                                         }
{ ---------------------------------------------------------------- }

constructor TCubxSkinCustomLabelItem.Create(AOwner: TComponent);
begin
  inherited;
  ItemStyle := ItemStyle - [tbisSelectable, tbisRedrawOnSelChange,
    tbisRedrawOnMouseOverChange] + [tbisClicksTransparent];
  Alignment := taLeftJustify;
  Stretch := False;
  DisplayMode := nbdmImageAndText;
end;

function TCubxSkinCustomLabelItem.DialogChar(CharCode: Word): Boolean;
begin
  Result := inherited DialogChar(CharCode);
  if Enabled and Visible and Assigned(Control) and (Control is TWinControl) and
    IsAccel(CharCode, Caption) and CubxCanFocus(TWinControl(Control)) then
  begin
    TWinControl(Control).SetFocus;
    Result := True;
  end;
end;

procedure TCubxSkinCustomLabelItem.DoDrawButton(ACanvas: TCanvas;
  ARect: TRect; ItemInfo: TCubxMenuItemInfo; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  PaintDefault := True;
  inherited DoDrawButton(ACanvas, ARect, ItemInfo, PaintStage, PaintDefault);
  PaintDefault := False;
end;

function TCubxSkinCustomLabelItem.GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
begin
  Result := TCubxSkinLabelItemViewer;
end;

procedure TCubxSkinCustomLabelItem.ToggleControl;
begin
  // Do nothing, the Control property is not valid
end;

procedure TCubxSkinCustomLabelItem.UpdateProps;
begin
  // Do nothing, the Control property is not valid
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinLabelItemViewer                                          }
{ ---------------------------------------------------------------- }

procedure TCubxSkinLabelItemViewer.CalcSize(const Canvas: TCanvas;
  var AWidth, AHeight: Integer);
var
  TextMetrics: TTextMetric;
begin
  inherited CalcSize(Canvas, AWidth, AHeight);
  if not IsToolbarStyle and (Length(GetCaptionText) > 0) and
    (Item.CustomHeight <= -1) then begin
    GetTextMetrics(Canvas.Handle, TextMetrics);
    AHeight := TextMetrics.tmHeight;
  end;
end;

function TCubxSkinLabelItemViewer.DoExecute: Boolean;
begin
  // Clicking a TCubxSkinLabelItem on a popup menu causes the menu to
  // close: the base viewer's MouseUp calls DoExecute. The label item
  // viewer must not execute on click.
  Result := False;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinSeparatorItem / TCubxSkinSeparatorItemViewer             }
{ ---------------------------------------------------------------- }

function TCubxSkinSeparatorItem.GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
begin
  Result := TCubxSkinSeparatorItemViewer;
end;

procedure TCubxSkinSeparatorItemViewer.Paint(const Canvas: TCanvas;
  const ClientAreaRect: TRect; IsSelected, IsPushed, UseDisabledShadow: Boolean);
var
  Vertical, MenuItemStyle: Boolean;
  R: TRect;
begin
  { NOTE: the legacy design also exits for IsStatusBarSeparator; dropped. }
  if TCubxSeparatorItem(Item).Blank then
    Exit;

  R := ClientAreaRect;
  MenuItemStyle := View.IsPopup;
  if MenuItemStyle then begin
    Vertical := False;
    { NOTE: the legacy design draws the separator from the gutter end for
      themed/skin styles (using the popup MaximumImageSize); sknNone only
      adds the separator spacing when it's not on a ToolBoxPopup. }
    if not (tboToolbarStyle in Item.EffectiveOptions) then
      InflateRect(R, -cubxMenuSeparatorOffset, 0);
  end
  else
    Vertical := View.Orientation <> tbvoVertical;

  CubxDrawXPMenuSeparator(View.Window, Canvas, R, MenuItemStyle, Vertical,
    CubxGetControlDPI(View.Window));
end;

{ ---------------------------------------------------------------- }
{ TCubxRadioGroupItem / TCubxSkinGroupItem                          }
{ ---------------------------------------------------------------- }

constructor TCubxRadioGroupItem.Create(AOwner: TComponent);
begin
  inherited;
  FDefaultIndex := 0;
  FLastClickedIndex := 0;
  FStrings := TStringList.Create;
end;

destructor TCubxRadioGroupItem.Destroy;
begin
  FStrings.Free;
  inherited;
end;

procedure TCubxRadioGroupItem.DoClick(AItem: TCubxSkinItem);
begin
  { The port uses the inherited OnClick property instead of the
    legacy design's shadowed field (see the class declaration NOTE). }
  if Assigned(OnClick) then OnClick(AItem);
end;

procedure TCubxRadioGroupItem.DoFillStrings;
begin
  if Assigned(FOnFillStrings) then FOnFillStrings(Self, FStrings);
end;

procedure TCubxRadioGroupItem.ItemClickEvent(Sender: TObject);
var
  Item: TCubxSkinItem;
begin
  Item := Sender as TCubxSkinItem;
  if not Item.Checked and (Item.Tag > -1) and (Item.Tag < FStrings.Count) then
  begin
    Item.Checked := True;
    FLastClickedIndex := IndexOf(Item);
    DoClick(Item);
  end;
end;

procedure TCubxRadioGroupItem.Loaded;
begin
  inherited;
  if not (csDesigning in ComponentState) then
    Recreate;
end;

procedure TCubxRadioGroupItem.Recreate;
var
  I: Integer;
  A: TCubxSkinItem;
begin
  // Delete the generated items
  FStrings.Clear;
  for I := Count - 1 downto 0 do
    if Items[I].GroupIndex = CubxRadioGroupIndex then
      Delete(I);

  DoFillStrings;

  // Create group items
  for I := 0 to FStrings.Count - 1 do begin
    A := TCubxSkinItem.Create(Self);
    A.Caption := FStrings[I];
    A.AutoCheck := False;
    A.GroupIndex := CubxRadioGroupIndex;
    A.Tag := I;
    A.OnClick := @ItemClickEvent;
    Insert(I, A);
    if I = FDefaultIndex then A.Click;
  end;

  if Assigned(FOnUpdate) then FOnUpdate(Self);
end;

constructor TCubxSkinGroupItem.Create(AOwner: TComponent);
begin
  inherited;
  CubxSkinManager.AddSkinNotification(Self);
end;

destructor TCubxSkinGroupItem.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  inherited;
end;

procedure TCubxSkinGroupItem.DoClick(AItem: TCubxSkinItem);
var
  S: string;
begin
  { NOTE: the legacy design switches through the Delphi style backend when
    the clicked name resolves to a valid custom style; that backend is
    dropped in this port, so the skin switch stands alone. }
  S := FStrings[AItem.Tag];
  CubxSkinManager.SetSkin(S);
  inherited;
end;

procedure TCubxSkinGroupItem.DoSkinChange;
var
  I: Integer;
begin
  { NOTE: the legacy design locates the active Delphi style name first when
    a custom style is active; that backend is dropped in this port, so
    the active skin name is the only lookup. }
  I := FStrings.IndexOf(CubxSkinManager.CurrentSkinName);
  if I > -1 then
    Items[I].Click;
  if Assigned(FOnSkinChange) then FOnSkinChange(Self);
end;

procedure TCubxSkinGroupItem.DoFillStrings;
begin
  { NOTE: the legacy design matches the active Delphi style as the default
    index when a custom style is active; that backend is dropped in
    this port, so the active skin name is the only default lookup. }
  CubxSkinManager.GetSkinsAndDelphiStyles(FStrings);
  inherited;
  FDefaultIndex := FStrings.IndexOf(CubxSkinManager.CurrentSkinName);
end;

procedure TCubxSkinGroupItem.WMCubxSkinChange(var Message: TLMessage);
begin
  DoSkinChange;
end;

{ ---------------------------------------------------------------- }
{ System-menu helpers                                                }
{ ---------------------------------------------------------------- }

function CubxHMenuGetCaption(Menu: HMENU; Index: Integer): string;
var
  WideBuf: array[0..MAX_PATH] of WideChar;
  WS: UnicodeString;
  Size: Integer;
begin
  Result := '';
  // [Bugfix] Windows bug:
  // GetMenuStringW when a DBCS code page is active (e.g. Japanese)
  // the result of the function is incorrect (it returns Size * 2)
  FillChar(WideBuf, SizeOf(WideBuf), #0);
  GetMenuStringW(Menu, Index, @WideBuf, MAX_PATH, MF_BYPOSITION);
  Size := lstrlenW(@WideBuf);
  { The result is a UTF-8 string; the buffer is UTF-16. }
  if Size > 0 then begin
    SetLength(WS, Size);
    Move(WideBuf[0], WS[1], Size * SizeOf(WideChar));
    Result := UTF8Encode(WS);
  end;
end;

function CubxHMenuToMenuItem(Menu: HMENU; ParentItem: TCubxItem): Boolean;
var
  MenuInfo: TMenuItemInfo;
  I, C: Integer;
  Item: TCubxSkinItem;
  HasSubMenu: Boolean;
begin
  Result := False;
  if not Assigned(ParentItem) or not IsMenu(Menu) then Exit;

  C := GetMenuItemCount(Menu);

  for I := 0 to C - 1 do begin
    FillChar(MenuInfo, SizeOf(MenuInfo), #0);
    MenuInfo.cbSize := SizeOf(MenuInfo);
    MenuInfo.fMask := MIIM_TYPE or MIIM_STATE or MIIM_ID or MIIM_SUBMENU;
    GetMenuItemInfo(Menu, I, True, MenuInfo);

    if MenuInfo.fType and MFT_SEPARATOR <> 0 then
      ParentItem.Add(TCubxSkinSeparatorItem.Create(nil))
    else begin
      HasSubMenu := IsMenu(MenuInfo.hSubMenu);
      if HasSubMenu then
        Item := TCubxSkinSubmenuItem.Create(nil)
      else
        Item := TCubxSkinItem.Create(nil);

      Item.Caption := CubxHMenuGetCaption(Menu, I);
      Item.Tag := MenuInfo.wID;
      if MenuInfo.fState and MFS_DISABLED <> 0 then
        Item.Enabled := False;
      if MenuInfo.fState and MFS_CHECKED <> 0 then
        Item.Checked := True;
      if MenuInfo.fState and MFS_DEFAULT <> 0 then
        Item.Options := Item.Options + [tboDefault];
      ParentItem.Add(Item);
    end;
  end;

  Result := True;
end;

function CubxFillSystemMenuItems(ParentForm: TCustomForm; ParentItem: TCubxItem;
  ShowSize, ShowMinimize, ShowMaximize, ShowClose: Boolean;
  ClickEvent: TNotifyEvent = nil): Boolean;
var
  Menu: HMENU;
  I: Integer;
  Item: TCubxItem;
begin
  Result := False;
  Menu := GetSystemMenu(ParentForm.Handle, False);

  if CubxHMenuToMenuItem(Menu, ParentItem) then begin
    for I := 0 to ParentItem.Count - 1 do begin
      Item := ParentItem.Items[I];
      Item.OnClick := ClickEvent;
      case Item.Tag of
        SC_MINIMIZE:
          begin
            Item.Visible := ShowMinimize;
            Item.Enabled := ParentForm.WindowState <> wsMinimized;
            Item.Images := CubxMDIButtonsImgList;
            Item.ImageIndex := 2;
          end;
        SC_RESTORE:
          begin
            Item.Visible := ShowMaximize;
            Item.Enabled := ParentForm.WindowState <> wsNormal;
            Item.Images := CubxMDIButtonsImgList;
            Item.ImageIndex := 3;
          end;
        SC_MAXIMIZE:
          begin
            Item.Visible := ShowMaximize;
            Item.Enabled := ParentForm.WindowState <> wsMaximized;
            Item.Images := CubxMDIButtonsImgList;
            Item.ImageIndex := 1;
          end;
        SC_CLOSE:
          begin
            Item.Visible := ShowClose;
            Item.Options := Item.Options + [tboDefault];
            Item.Images := CubxMDIButtonsImgList;
            Item.ImageIndex := 0;
          end;
        SC_MOVE:
          begin
            Item.Enabled := ParentForm.WindowState <> wsMaximized;
          end;
        SC_SIZE:
          begin
            Item.Visible := ShowSize;
            Item.Enabled := ParentForm.WindowState <> wsMaximized;
          end;
      end;
    end;

    Result := True;
  end;
end;

function CubxGetMenuMaximumImageSize(View: TCubxView): TSize;
var
  I: Integer;
  IV: TCubxItemViewer;
  IL: TCustomImageList;
  ImageShown: Boolean;
begin
  Result.cx := 0;
  Result.cy := 0;
  for I := 0 to View.ViewerCount - 1 do begin
    IV := View.Viewers[I];
    if IV is TCubxSkinItemViewer then
      ImageShown := TCubxSkinItemViewer(IV).GetImageShown
    else
      ImageShown := TCubxItemViewerAccess(IV).ImageShown;

    if ImageShown then begin
      IL := TCubxItemViewerAccess(IV).GetImageList;
      if Assigned(IL) then begin
        if IL.Width > Result.cx then
          Result.cx := IL.Width;
        if IL.Height > Result.cy then
          Result.cy := IL.Height;
      end;
    end;
  end;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinSystemMenuItem / TCubxSkinSystemMenuItemViewer           }
{ ---------------------------------------------------------------- }

constructor TCubxSkinSystemMenuItem.Create(AOwner: TComponent);
begin
  inherited;
  ItemStyle := ItemStyle + [tbisSubMenu, tbisDontSelectFirst] -
    [tbisRedrawOnSelChange, tbisRedrawOnMouseOverChange];
  Caption := '&-';
  FShowSize := True;
end;

function TCubxSkinSystemMenuItem.GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
begin
  Result := TCubxSkinSystemMenuItemViewer;
end;

function TCubxSkinSystemMenuItem.GetSystemMenuParentForm: TCustomForm;
var
  C: TComponent;
begin
  Result := nil;
  C := GetParentComponent;
  if Assigned(C) and (C is TControl) then
    Result := GetParentForm(TControl(C));

  if not Assigned(Result) and Assigned(Application.MainForm) then begin
    if FMDISystemMenu then
      Result := Application.MainForm.ActiveMDIChild
    else
      Result := Application.MainForm;
  end;
end;

procedure TCubxSkinSystemMenuItem.Click;
var
  Form: TCustomForm;
begin
  inherited;
  Clear;

  Form := GetSystemMenuParentForm;
  if Assigned(Form) then
    CubxFillSystemMenuItems(Form, Self, True, True, True, True,
      @CommandClick);
end;

procedure TCubxSkinSystemMenuItem.CommandClick(Sender: TObject);
var
  Form: TCustomForm;
  I: Integer;
begin
  Form := GetSystemMenuParentForm;
  if Assigned(Form) and Assigned(Sender) then begin
    I := TComponent(Sender).Tag;
    if I = SC_MAXIMIZE then
      Form.WindowState := wsMaximized
    else
      SendMessage(Form.Handle, WM_SYSCOMMAND, WPARAM(I),
        LPARAM(GetMessagePos));
  end;
end;

procedure TCubxSkinSystemMenuItemViewer.CalcSize(const Canvas: TCanvas;
  var AWidth, AHeight: Integer);
begin
  { NOTE: the legacy design queries View.Window.GetSystemMetrics; LCL's
    TWinControl has no such method, so the global Win32 API is used. }
  AWidth := GetSystemMetrics(SM_CXSMICON) + PPIScale(2);
  AHeight := GetSystemMetrics(SM_CYSMICON) + PPIScale(2);
end;

procedure TCubxSkinSystemMenuItemViewer.Paint(const Canvas: TCanvas;
  const ClientAreaRect: TRect; IsSelected, IsPushed, UseDisabledShadow: Boolean);

  function GetIconHandle: HICON;
  var
    Form: TCustomForm;
  begin
    Result := 0;
    if Assigned(Application.MainForm) then begin
      if TCubxSkinSystemMenuItem(Item).MDISystemMenu then
        Form := Application.MainForm.ActiveMDIChild
      else
        Form := Application.MainForm;
      if Assigned(Form) then
        Result := Form.Icon.Handle;
    end;
    if Result = 0 then
      Result := Application.Icon.Handle;
    if Result = 0 then
      Result := LoadIcon(0, IDI_APPLICATION);
  end;

var
  R: TRect;
  TempIcon: HICON;
begin
  R := ClientAreaRect;
  InflateRect(R, -1, -1);
  TempIcon := CopyImage(GetIconHandle, IMAGE_ICON, R.Right - R.Left,
    R.Bottom - R.Top, LR_COPYFROMRESOURCE);
  try
    DrawIconEx(Canvas.Handle, R.Left, R.Top, TempIcon, 0, 0, 0, 0,
      DI_NORMAL);
  finally
    DestroyIcon(TempIcon);
  end;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinCustomToolPalette / TCubxToolPalette                     }
{ ---------------------------------------------------------------- }

constructor TCubxSkinCustomToolPalette.Create(AOwner: TComponent);
begin
  inherited;
  FColCount := 1;
  FRowCount := 1;
  FSelectedCell.X := -1;
  { NOTE: the legacy design leaves FSelectedCell.Y unassigned here; the
    intended "no selection" point is (-1, 0) (cf. the viewer's hot-cell
    default), so the port assigns Y explicitly. }
  FSelectedCell.Y := 0;
end;

function TCubxSkinCustomToolPalette.DoCellClick(ACol, ARow: Integer): Boolean;
begin
  Result := True;
  if Assigned(FOnCellClick) then
    FOnCellClick(Self, ACol, ARow, Result);
end;

procedure TCubxSkinCustomToolPalette.DoChange;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TCubxSkinCustomToolPalette.DoDrawCellImage(ACanvas: TCanvas;
  const ARect: TRect; ACol, ARow: Integer; ItemInfo: TCubxMenuItemInfo);
begin
  if Assigned(FOnDrawCellImage) then
    FOnDrawCellImage(Self, ACanvas, ARect, ACol, ARow, ItemInfo.Checked,
      ItemInfo.HotTrack, ItemInfo.Enabled);
end;

procedure TCubxSkinCustomToolPalette.DoGetCellHint(ACol, ARow: Integer;
  var AHint: string);
begin
  if Assigned(FOnGetCellHint) then
    FOnGetCellHint(Self, ACol, ARow, AHint);
end;

function TCubxSkinCustomToolPalette.GetItemViewerClass(
  AView: TCubxView): TCubxItemViewerClass;
begin
  Result := TCubxSkinToolViewer;
end;

procedure TCubxSkinCustomToolPalette.HandleClickCell(ACol, ARow: Integer);
begin
  if DoCellClick(ACol, ARow) then
    SetSelectedCell(Point(ACol, ARow));
end;

procedure TCubxSkinCustomToolPalette.SetColCount(
  Value: TCubxSkinRowColCount);
begin
  if FColCount <> Value then begin
    FColCount := Value;
    Change(True);
  end;
end;

procedure TCubxSkinCustomToolPalette.SetRowCount(
  Value: TCubxSkinRowColCount);
begin
  if FRowCount <> Value then begin
    FRowCount := Value;
    Change(True);
  end;
end;

procedure TCubxSkinCustomToolPalette.SetSelectedCell(Value: TPoint);
begin
  FSelectedCell := Value;
  Change(True);
  DoChange;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinToolViewer                                               }
{ ---------------------------------------------------------------- }

constructor TCubxSkinToolViewer.Create(AView: TCubxView; AItem: TCubxItem;
  AGroupLevel: Integer);
begin
  inherited;
  FColCount := TCubxSkinCustomToolPalette(AItem).ColCount;
  FRowCount := TCubxSkinCustomToolPalette(AItem).RowCount;
end;

procedure TCubxSkinToolViewer.CalcCellSize(ACanvas: TCanvas;
  var AWidth, AHeight: Integer);
var
  ImageSize: TSize;
begin
  ImageSize := GetImageSize;
  AWidth := ImageSize.cx + PPIScale(6);
  AHeight := ImageSize.cy + PPIScale(6);
end;

procedure TCubxSkinToolViewer.CalcSize(const Canvas: TCanvas;
  var AWidth, AHeight: Integer);
var
  W, H: Integer;
  MarginsInfo: TCubxMenuItemMarginsInfo;
begin
  if IsToolbarStyle then
    FIndent := 0
  else begin
    { NOTE: the legacy design reads View.Window.CurrentPPI (a VCL property);
      the port uses CubxGetControlDPI. }
    if View.Window is TCubxSkinPopupWindow then
      CubxSkinManager.CurrentSkin.GetMenuItemMargins(Canvas,
        TCubxSkinPopupWindow(View.Window).MaximumImageSize.cx, MarginsInfo,
        CubxGetControlDPI(View.Window))
    else
      CubxSkinManager.CurrentSkin.GetMenuItemMargins(Canvas, 0,
        MarginsInfo, CubxGetControlDPI(View.Window));
    FIndent := MarginsInfo.GutterSize + MarginsInfo.ImageTextSpace +
      MarginsInfo.LeftCaptionMargin - 3;
  end;

  FColCount := Item.ColCount;
  FRowCount := Item.RowCount;
  CalcCellSize(Canvas, W, H);
  AWidth := FIndent + W * FColCount;
  if not IsToolbarStyle then
    Inc(AWidth, MarginsInfo.RightCaptionMargin);
  AHeight := H * FRowCount;
  if AWidth < PPIScale(8) then AWidth := PPIScale(8);
  if AHeight < PPIScale(8) then AHeight := PPIScale(8);
end;

procedure TCubxSkinToolViewer.DoDrawHint(AHintBitmap: TBitmap;
  CursorPos: TPoint; var CursorRect: TRect; var AHint: string;
  var PaintDefault: Boolean);
var
  Col, Row: Integer;
begin
  if GetCellAt(CursorPos.X - BoundsRect.Left,
    CursorPos.Y - BoundsRect.Top, Col, Row) then begin
    AHint := GetCellHint(Col, Row);
    CursorRect := GetCellRect(CursorRect, Col, Row);
    inherited DoDrawHint(AHintBitmap, CursorPos, CursorRect, AHint,
      PaintDefault);
  end
  else
    PaintDefault := False;
end;

procedure TCubxSkinToolViewer.DrawCellImage(ACanvas: TCanvas;
  const ARect: TRect; Col, Row: Integer; ItemInfo: TCubxMenuItemInfo);
var
  I: Integer;
begin
  if not Item.CustomImages then begin
    I := GetImageIndex(Col, Row);
    { NOTE: the legacy design draws through an RTTI-based virtual-image-list
      helper (Delphi/VCL-only); the port draws the glyph directly, with
      the same guards the helper applies. }
    if Assigned(Item.Images) and (I > -1) and (I < Item.Images.Count) then
      Item.Images.Draw(ACanvas, ARect.Left, ARect.Top, I,
        ItemInfo.Enabled);
  end;
  Item.DoDrawCellImage(ACanvas, ARect, Col, Row, ItemInfo);
end;

procedure TCubxSkinToolViewer.Entering;
begin
  FHotCell := Point(-1, 0);
  if (View is TCubxPopupView) and Assigned(View.Selected) then begin
    if View.Selected.Index > Index then begin
      FHotCell := Point(FColCount - 1, FRowCount - 1);
      while (FHotCell.X > 0) and not IsCellVisible(FHotCell) do
        Dec(FHotCell.X);
    end
    else
      if View.Selected.Index < Index then
        FHotCell := Point(0, 0);
  end;
  inherited;
end;

function TCubxSkinToolViewer.GetCellAt(X, Y: Integer;
  out Col, Row: Integer): Boolean;
begin
  if (FCellWidth = 0) or (FCellHeight = 0) then begin
    Col := 0;
    Row := 0;
  end
  else begin
    Col := (X - FIndent) div FCellWidth;
    Row := Y div FCellHeight;
  end;
  Result := (Col >= 0) and (Row >= 0) and (Col < FColCount) and
    (Row < FRowCount);
end;

function TCubxSkinToolViewer.GetCellHint(Col, Row: Integer): string;
begin
  Result := '';
  Item.DoGetCellHint(Col, Row, Result);
end;

function TCubxSkinToolViewer.GetCellRect(ClientAreaRect: TRect;
  Col, Row: Integer): TRect;
begin
  Result := Bounds(ClientAreaRect.Left + FIndent + Col * FCellWidth,
    ClientAreaRect.Top + Row * FCellHeight, FCellWidth, FCellHeight);
end;

function TCubxSkinToolViewer.GetImageIndex(Col, Row: Integer): Integer;
begin
  Result := Col + Row * FColCount;
end;

function TCubxSkinToolViewer.GetImageShown: Boolean;
begin
  Result := True;
end;

function TCubxSkinToolViewer.GetImageSize: TSize;
var
  IL: TCustomImageList;
begin
  if Item.CustomImages then
    IL := nil
  else
    IL := Item.Images;

  if Assigned(IL) then begin
    { NOTE: the legacy design queries a scaling helper whose scaling path is
      disabled (vestigial since the legacy design moved to Delphi 11), so it
      returns the raw list sizes; the port reads them directly. }
    Result.cx := IL.Width;
    Result.cy := IL.Height;
  end
  else begin
    Result.cx := PPIScale(12);
    Result.cy := PPIScale(12);
  end;
end;

function TCubxSkinToolViewer.GetItem: TCubxSkinCustomToolPalette;
var
  BaseItem: TCubxItem;
begin
  BaseItem := inherited Item;
  if Assigned(BaseItem) then
    Result := BaseItem as TCubxSkinCustomToolPalette
  else
    Result := nil;
end;

procedure TCubxSkinToolViewer.InvalidateCell(ACol, ARow: Integer);
var
  R: TRect;
begin
  R := GetCellRect(BoundsRect, ACol, ARow);
  InvalidateRect(View.Window.Handle, @R, False);
end;

function TCubxSkinToolViewer.IsCellVisible(Cell: TPoint): Boolean;
var
  IL: TCustomImageList;
begin
  Result := (Cell.X >= 0) and (Cell.Y >= 0) and (Cell.X < FColCount) and
    (Cell.Y < FRowCount);
  if Result and not Item.CustomImages then begin
    IL := Item.Images;
    if Assigned(IL) then
      Result := (Cell.X + Cell.Y * FColCount) < IL.Count;
  end;
end;

procedure TCubxSkinToolViewer.KeyDown(var Key: Word;
  Shift: TShiftState);
var
  OldPos, Pos: TPoint;
begin
  if IsCellVisible(FHotCell) then
    OldPos := FHotCell
  else
    if IsCellVisible(Item.SelectedCell) then
      OldPos := Item.SelectedCell
    else
      OldPos.X := -1;

  if OldPos.X >= 0 then begin
    Pos := OldPos;
    case Key of
      VK_LEFT:
        begin
          Dec(Pos.X);
          if Pos.X < 0 then begin
            Pos.X := FColCount - 1;
            Dec(Pos.Y);
          end;
        end;
      VK_UP: Dec(Pos.Y);
      VK_RIGHT:
        begin
          Inc(Pos.X);
          if Pos.X >= FColCount then
          begin
            Pos.X := 0;
            Inc(Pos.Y);
          end;
        end;
      VK_DOWN: Inc(Pos.Y);
      VK_PRIOR: Pos.Y := 0;
      VK_NEXT: Pos.Y := FRowCount - 1;
      VK_HOME: Pos.X := 0;
      { NOTE: the legacy design assigns Pos.Y here (VK_END moving the row);
        it looks like a copy/paste slip, mirrored as-is. }
      VK_END: Pos.Y := FColCount - 1;
      VK_RETURN:
        if IsCellVisible(FHotCell) then begin
          Item.HandleClickCell(FHotCell.X, FHotCell.Y);
          Exit;
        end;
    else
      inherited;
      Exit;
    end;
  end
  else begin
    OldPos := Point(-1, 0);
    Pos := Point(0, 0);
  end;

  if ((OldPos.X <> Pos.X) or (OldPos.Y <> Pos.Y)) and
    IsCellVisible(Pos) then begin
    Key := 0;
    FHotCell := Pos;
    Item.Change(False);
  end;
end;

procedure TCubxSkinToolViewer.MouseDown(Shift: TShiftState; X, Y: Integer;
  var MouseDownOnMenu: Boolean);
begin
  FMouseIsDown := True;
  MouseMove(X, Y);
  inherited;
  View.SetCapture;
end;

procedure TCubxSkinToolViewer.MouseMove(X, Y: Integer);
var
  OldHotCell: TPoint;
begin
  OldHotCell := FHotCell;
  if not GetCellAt(X, Y, FHotCell.X, FHotCell.Y) then
    FHotCell := Point(-1, 0);

  if (FHotCell.X <> OldHotCell.X) or (FHotCell.Y <> OldHotCell.Y) then
    if Show and not IsRectEmpty(BoundsRect) then begin
      Include(State, tbisInvalidated);
      InvalidateCell(OldHotCell.X, OldHotCell.Y);
      InvalidateCell(FHotCell.X, FHotCell.Y);
    end;
end;

procedure TCubxSkinToolViewer.MouseUp(X, Y: Integer;
  MouseWasDownOnMenu: Boolean);
var
  Col, Row: Integer;
begin
  FMouseIsDown := False;
  if GetCellAt(X, Y, Col, Row) then
    Item.HandleClickCell(Col, Row);
  View.EndModalWithClick(Self);
  inherited;
end;

procedure TCubxSkinToolViewer.Paint(const Canvas: TCanvas;
  const ClientAreaRect: TRect; IsSelected, IsPushed,
  UseDisabledShadow: Boolean);
var
  I, J: Integer;
  ItemInfo: TCubxMenuItemInfo;
  CellRect: TRect;
  ItemHotTrack: Boolean;
  ImageSize: TSize;
begin
  CalcCellSize(Canvas, FCellWidth, FCellHeight);

  CubxFillItemInfo(Canvas, Self, ItemInfo);
  ItemInfo.ToolbarStyle := True;
  ItemHotTrack := False;
  if IsSelected then
    if not ItemInfo.Enabled and not View.MouseOverSelected then
      ItemHotTrack := True
    else if ItemInfo.Enabled then ItemHotTrack := True;

  for J := 0 to FRowCount - 1 do
    for I := 0 to FColCount - 1 do
      if IsCellVisible(Point(I, J)) then begin
        ItemInfo.HotTrack := False;
        ItemInfo.Pushed := False;
        if ItemHotTrack and (FHotCell.X = I) and (FHotCell.Y = J) then begin
          ItemInfo.HotTrack := True;
          if IsPushed then ItemInfo.Pushed := True;
        end;
        if (Item.SelectedCell.X = I) and (Item.SelectedCell.Y = J) then
          ItemInfo.Checked := True
        else
          ItemInfo.Checked := False;
        ItemInfo.State := CubxSkinManager.CurrentSkin.GetState(
          ItemInfo.Enabled, ItemInfo.Pushed, ItemInfo.HotTrack,
          ItemInfo.Checked);
        CellRect := GetCellRect(ClientAreaRect, I, J);

        // Paint the cell
        CubxDrawXPMenuItem(View.Window, Canvas, CellRect, ItemInfo);
        ImageSize := GetImageSize;
        CellRect := CubxCenterRect(CellRect, ImageSize.cx, ImageSize.cy);
        DrawCellImage(Canvas, CellRect, I, J, ItemInfo);
      end;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinColorPalette                                             }
{ ---------------------------------------------------------------- }

const
  CubxCPDefaultColors: array[0..CubxCPDefaultCols * CubxCPDefaultRows - 1]
    of TIdentMapEntry = (
    (Value: $000000; Name: 'Black'),
    (Value: $003399; Name: 'Brown'),
    (Value: $003333; Name: 'Olive Green'),
    (Value: $003300; Name: 'Dark Green'),
    (Value: $663300; Name: 'Dark Teal'),
    (Value: $800000; Name: 'Dark blue'),
    (Value: $993333; Name: 'Indigo'),
    (Value: $333333; Name: 'Gray-80%'),

    (Value: $000080; Name: 'Dark Red'),
    (Value: $0066FF; Name: 'Orange'),
    (Value: $008080; Name: 'Dark Yellow'),
    (Value: $008000; Name: 'Green'),
    (Value: $808000; Name: 'Teal'),
    (Value: $FF0000; Name: 'Blue'),
    (Value: $996666; Name: 'Blue-Gray'),
    (Value: $808080; Name: 'Gray-50%'),

    (Value: $0000FF; Name: 'Red'),
    (Value: $0099FF; Name: 'Light Orange'),
    (Value: $00CC99; Name: 'Lime'),
    (Value: $669933; Name: 'Sea Green'),
    (Value: $CCCC33; Name: 'Aqua'),
    (Value: $FF6633; Name: 'Light Blue'),
    (Value: $800080; Name: 'Violet'),
    (Value: $969696; Name: 'Gray-40%'),

    (Value: $FF00FF; Name: 'Pink'),
    (Value: $00CCFF; Name: 'Gold'),
    (Value: $00FFFF; Name: 'Yellow'),
    (Value: $00FF00; Name: 'Bright Green'),
    (Value: $FFFF00; Name: 'Turquoise'),
    (Value: $FFCC00; Name: 'Sky Blue'),
    (Value: $663399; Name: 'Plum'),
    (Value: $C0C0C0; Name: 'Gray-25%'),

    (Value: $CC99FF; Name: 'Rose'),
    (Value: $99CCFF; Name: 'Tan'),
    (Value: $99FFFF; Name: 'Light Yellow'),
    (Value: $CCFFCC; Name: 'Light Green'),
    (Value: $FFFFCC; Name: 'Light Turquoise'),
    (Value: $FFCC99; Name: 'Pale Blue'),
    (Value: $FF99CC; Name: 'Lavender'),
    (Value: $FFFFFF; Name: 'White'));

constructor TCubxSkinColorPalette.Create(AOwner: TComponent);
begin
  inherited;
  CustomImages := True;
  FCustomColors := False;
  ColCount := CubxCPDefaultCols;
  RowCount := CubxCPDefaultRows; // 40 Default Colors
  Options := Options + [tboShowHint];
  FColor := clNone;
end;

procedure TCubxSkinColorPalette.DoChange;
begin
  if SelectedCell.X >= 0 then
    FColor := GetCellColor(SelectedCell.X, SelectedCell.Y);
  inherited;
end;

procedure TCubxSkinColorPalette.DoDrawCellImage(ACanvas: TCanvas;
  const ARect: TRect; ACol, ARow: Integer; ItemInfo: TCubxMenuItemInfo);
var
  R: TRect;
begin
  R := ARect;
  ACanvas.Brush.Color := clBtnShadow;
  ACanvas.FrameRect(R);
  InflateRect(R, -1, -1);
  if ItemInfo.Enabled then begin
    ACanvas.Brush.Color := GetCellColor(ACol, ARow);
    ACanvas.FillRect(R);
  end;
end;

procedure TCubxSkinColorPalette.DoGetCellHint(ACol, ARow: Integer;
  var AHint: string);
var
  C: TColor;
begin
  GetCellInfo(ACol, ARow, C, AHint);
end;

function TCubxSkinColorPalette.FindCell(AColor: TColor): TPoint;
var
  I, J: Integer;
  C: TColor;
begin
  if AColor <> clNone then
    AColor := ColorToRGB(AColor);
  for J := 0 to RowCount - 1 do
    for I := 0 to ColCount - 1 do begin
      C := GetCellColor(I, J);
      if C <> clNone then
        C := ColorToRGB(C);
      if C = AColor then begin
        Result.X := I;
        Result.Y := J;
        Exit;
      end;
    end;
  Result.X := -1;
  Result.Y := 0;
end;

function TCubxSkinColorPalette.GetCellColor(ACol, ARow: Integer): TColor;
var
  S: string;
begin
  GetCellInfo(ACol, ARow, Result, S);
end;

procedure TCubxSkinColorPalette.GetCellInfo(ACol, ARow: Integer;
  out AColor: TColor; out AName: string);
var
  I: Integer;
begin
  AColor := clNone;
  AName := '';
  if not FCustomColors then begin
    I := ACol + ARow * ColCount;
    if (I > -1) and (I < CubxCPDefaultCols * CubxCPDefaultRows) then begin
      AColor := CubxCPDefaultColors[I].Value;
      AName := CubxCPDefaultColors[I].Name;
    end;
  end;

  if Assigned(FOnGetColor) then
    FOnGetColor(Self, ACol, ARow, AColor, AName);
end;

procedure TCubxSkinColorPalette.SetColor(Value: TColor);
begin
  FColor := Value;
  SelectedCell := FindCell(Value);
end;

procedure TCubxSkinColorPalette.SetCustomColors(const Value: Boolean);
begin
  if FCustomColors <> Value then begin
    FCustomColors := Value;
    if not Value then begin
      { NOTE: the legacy design assigns the column count to RowCount and the
        row count to ColCount here (swapped relative to the constructor);
        mirrored as-is. }
      RowCount := CubxCPDefaultCols;
      ColCount := CubxCPDefaultRows;
    end;
    Change(True);
  end;
end;

procedure TCubxSkinColorPalette.SetColCount(Value: TCubxSkinRowColCount);
begin
  if FCustomColors then
    inherited SetColCount(Value)
  else
    inherited SetColCount(CubxCPDefaultCols);
end;

procedure TCubxSkinColorPalette.SetRowCount(Value: TCubxSkinRowColCount);
begin
  if FCustomColors then
    inherited SetRowCount(Value)
  else
    inherited SetRowCount(CubxCPDefaultRows);
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinButtonOptions                                            }
{ ---------------------------------------------------------------- }

constructor TCubxSkinButtonOptions.Create(AParent: TWinControl);
begin
  inherited Create;

  FToolbar := nil;
  if AParent is TCubxSkinCompoundItemsControl then
    FToolbar := TCubxSkinCompoundItemsControlAccess(AParent).FToolbar;
  FParentControl := AParent;

  FCaption := True;
  FClose := True;
  FMinimize := True;
  FMaximize := True;
  FCaptionImageIndex := -1;
  FCloseImageIndex := -1;
  FMinimizeImageIndex := -1;
  FMaximizeImageIndex := -1;
  FRestoreImageIndex := -1;
  TitleBarMaxSize := 21;
  FButtonBorders := True;
  CreateButtons;
end;

procedure TCubxSkinButtonOptions.CreateButtons;
begin
  { NOTE: the legacy design assumes the parent is a compound items control
    (FToolbar is only assigned for such a parent) and would raise on any
    other parent; this guard keeps a non-compound parent from crashing. }
  if not Assigned(FToolbar) then
    Exit;

  FRightAlignSpacer := TCubxSkinRightAlignSpacerItem.Create(nil);
  FRightAlignSpacer.FontSettings.Style :=
    FRightAlignSpacer.FontSettings.Style + [fsBold];
  FRightAlignSpacer.Wrapping := twEndEllipsis;
  FToolbar.Items.Add(FRightAlignSpacer);

  FEditableItems := TCubxGroupItem.Create(nil);
  FToolbar.Items.Add(FEditableItems);

  FMinimizeButton := TCubxSkinItem.Create(nil);
  SetupButton(FMinimizeButton);
  FMinimizeButton.Visible := FMinimize;

  FMaximizeButton := TCubxSkinItem.Create(nil);
  SetupButton(FMaximizeButton);
  FMaximizeButton.Visible := FMaximize;

  FCloseButton := TCubxSkinItem.Create(nil);
  SetupButton(FCloseButton);
  FCloseButton.Visible := FClose;
end;

procedure TCubxSkinButtonOptions.SetupButtonIcon(B: TCubxSkinCustomItem);
var
  Index, GlyphIndex: Integer;
begin
  if Assigned(B) then begin
    Index := -1;
    GlyphIndex := -1;

    if B = FRightAlignSpacer then begin
      Index := FCaptionImageIndex;
    end else
    if B = FCloseButton then begin
      Index := FCloseImageIndex;
      GlyphIndex := 0;
    end else
    if B = FMaximizeButton then begin
      if Restoring(B) then begin
        Index := FRestoreImageIndex;
        GlyphIndex := 3;
      end
      else begin
        Index := FMaximizeImageIndex;
        GlyphIndex := 1;
      end;
    end else
    if B = FMinimizeButton then begin
      if Restoring(B) then begin
        Index := FRestoreImageIndex;
        GlyphIndex := 3;
      end
      else begin
        Index := FMinimizeImageIndex;
        GlyphIndex := 2;
      end;
    end;

    if Index = -1 then begin
      B.Images := CubxMDIButtonsImgList;
      B.ImageIndex := GlyphIndex;
    end
    else begin
      B.Images := nil;
      B.ImageIndex := Index;
    end;
  end;
end;

procedure TCubxSkinButtonOptions.UpdateButtonsVisibility;
begin
  { NOTE: the legacy design assumes the spacer exists; it is only created
    when CreateButtons found a toolbar, so the guard keeps a
    non-compound parent from raising. }
  if Assigned(FRightAlignSpacer) then
    FRightAlignSpacer.Visible := FCaption or FClose or FMaximize or FMinimize;
end;

procedure TCubxSkinButtonOptions.MoveItemToTheLeft(B: TCubxItem);
var
  I: Integer;
begin
  I := EditableItems.IndexOf(B);
  if I > -1 then begin
    EditableItems.Delete(I);
    I := FToolbar.Items.IndexOf(RightAlignSpacer);
    FToolbar.Items.Insert(I, B);
  end;
end;

procedure TCubxSkinButtonOptions.SetupButton(B: TCubxSkinCustomItem);
begin
  { 96-DPI value; the legacy design scales it in TCubxSkinToolbar.ChangeScale. }
  B.CustomWidth := CubxScaleDPI(17, CUBX_BASE_DPI,
    CubxGetControlDPI(FToolbar));
  B.CustomHeight := TitleBarMaxSize;
  B.DisplayMode := nbdmImageAndText;
  B.OnDrawImage := @ButtonsDrawImage;
  B.OnDrawItem := @ButtonsDrawItem;
  B.OnClick := @ButtonsClick;
  FToolbar.Items.Add(B);
  B.Visible := False;
  SetupButtonIcon(B);
end;

procedure TCubxSkinButtonOptions.ButtonsDrawImage(Sender: TObject;
  ACanvas: TCanvas; State: TCubxSkinStatesType;
  const PaintStage: TCubxPaintStage; var AImageList: TCustomImageList;
  var AImageIndex: Integer; var ARect: TRect; var PaintDefault: Boolean);
begin
  // Empty, useful for descendants
end;

procedure TCubxSkinButtonOptions.ButtonsDrawItem(Sender: TObject;
  ACanvas: TCanvas; ARect: TRect; ItemInfo: TCubxMenuItemInfo;
  const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
begin
  // [Theme-Change]
  // Don't draw the items background if ButtonBorders is False
  if (PaintStage = pstPrePaint) and not ButtonBorders then
    PaintDefault := False;
end;

procedure TCubxSkinButtonOptions.SetCaptionLabel(const Value: string);
begin
  if FCaptionLabel <> Value then begin
    FCaptionLabel := Value;
    if Assigned(FRightAlignSpacer) then
      FRightAlignSpacer.Caption := Value;
  end;
end;

procedure TCubxSkinButtonOptions.SetCaption(const Value: Boolean);
begin
  FCaption := Value;
  if Assigned(FRightAlignSpacer) then begin
    if Value then
      FRightAlignSpacer.Caption := CaptionLabel
    else
      FRightAlignSpacer.Caption := '';
    UpdateButtonsVisibility;
  end;
end;

procedure TCubxSkinButtonOptions.SetClose(const Value: Boolean);
begin
  FClose := Value;
  if Assigned(FCloseButton) then begin
    FCloseButton.Visible := Value;
    UpdateButtonsVisibility;
  end;
end;

procedure TCubxSkinButtonOptions.SetMaximize(const Value: Boolean);
begin
  FMaximize := Value;
  if Assigned(FMaximizeButton) then begin
    FMaximizeButton.Visible := Value;
    UpdateButtonsVisibility;
  end;
end;

procedure TCubxSkinButtonOptions.SetMinimize(const Value: Boolean);
begin
  FMinimize := Value;
  if Assigned(FMinimizeButton) then begin
    FMinimizeButton.Visible := Value;
    UpdateButtonsVisibility;
  end;
end;

procedure TCubxSkinButtonOptions.SetCaptionImageIndex(Value: Integer);
begin
  if Value < 0 then Value := -1;
  FCaptionImageIndex := Value;
  if Assigned(FRightAlignSpacer) then SetupButtonIcon(FRightAlignSpacer);
end;

procedure TCubxSkinButtonOptions.SetCloseImageIndex(Value: Integer);
begin
  if Value < 0 then Value := -1;
  FCloseImageIndex := Value;
  if Assigned(FCloseButton) then SetupButtonIcon(FCloseButton);
end;

procedure TCubxSkinButtonOptions.SetMinimizeImageIndex(Value: Integer);
begin
  if Value < 0 then Value := -1;
  FMinimizeImageIndex := Value;
  if Assigned(FMinimizeButton) then SetupButtonIcon(FMinimizeButton);
end;

procedure TCubxSkinButtonOptions.SetMaximizeImageIndex(Value: Integer);
begin
  if Value < 0 then Value := -1;
  FMaximizeImageIndex := Value;
  if Assigned(FMaximizeButton) then SetupButtonIcon(FMaximizeButton);
end;

procedure TCubxSkinButtonOptions.SetRestoreImageIndex(Value: Integer);
begin
  if Value < 0 then Value := -1;
  FRestoreImageIndex := Value;
  SetupButtonIcon(FMinimizeButton);
  SetupButtonIcon(FMaximizeButton);
end;

function TCubxSkinButtonOptions.GetTitleBarMaxSize: Integer;
begin
  if Assigned(FToolbar) then
    Result := FToolbar.MaxSize
  else
    Result := -1;
end;

procedure TCubxSkinButtonOptions.SetTitleBarMaxSize(const Value: Integer);
begin
  if Assigned(FToolbar) then
    { The legacy design stores the 96-DPI value and scales it in
      TCubxSkinToolbar.ChangeScale; LCL never calls ChangeScale for
      runtime-created controls, so the port scales through CubxDpi. }
    if Value > -1 then
      FToolbar.MaxSize := CubxScaleDPI(Value, CUBX_BASE_DPI,
        CubxGetControlDPI(FToolbar))
    else
      FToolbar.MaxSize := Value;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinPopupWindow                                              }
{ ---------------------------------------------------------------- }

constructor TCubxSkinPopupWindow.CreatePopupWindow(AOwner: TComponent;
  const AParentView: TCubxView; const AItem: TCubxItem;
  const ACustomizing: Boolean);
begin
  inherited CreatePopupWindow(AOwner, AParentView, AItem, ACustomizing);
  if AItem is TCubxSkinCustomItem then
    if Assigned(View) and (View is TCubxPopupView) then begin
      if TCubxSkinCustomItem(AItem).ToolbarStylePopup then
        TCubxPopupView(View).SetIsToolbar(True);
      { NOTE: the legacy design also copies the parent window's StyleName
        here; the port has no style-name mechanism (skin-only). }
    end;

  FMaximumImageSize := CubxGetMenuMaximumImageSize(View);
end;

destructor TCubxSkinPopupWindow.Destroy;
begin
  DoPopupShowingChanged(False);

  inherited;
end;

procedure TCubxSkinPopupWindow.CMShowingChanged(var Message: TLMessage);
begin
  inherited;
  { NOTE: the legacy design also handles the HideEmptyPopup fade-animation
    branch here; LCL shows/hides the window directly and the animation
    machinery is not ported. }
  DoPopupShowingChanged(Visible);
end;

procedure TCubxSkinPopupWindow.CMHintShow(var Message: TCMHintShow);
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

procedure TCubxSkinPopupWindow.DoPopupShowingChanged(AIsVisible: Boolean);
begin
  if View.ParentItem is TCubxSkinCustomItem then
    TCubxSkinCustomItem(View.ParentItem).DoPopupShowingChanged(Self, AIsVisible)
  else if View.ParentItem is TCubxSkinRootItem then
    TCubxSkinRootItem(View.ParentItem).DoPopupShowingChanged(Self, AIsVisible);
  { NOTE: the legacy design also issues a RedrawWindow(RDW_FRAME...) after the
    dispatch; the frame redraw is not needed under sknNone. }
end;

{ ---------------------------------------------------------------- }
{ Title-bar helpers                                                }
{ ---------------------------------------------------------------- }

const
  { AppBar / taskbar constants (the FPC Windows unit does not define
    them). }
  ABM_GETSTATE      = 4;
  ABM_GETTASKBARPOS = 5;
  ABS_AUTOHIDE      = 2;
  ABE_LEFT          = 0;
  ABE_TOP           = 1;
  ABE_RIGHT         = 2;
  ABE_BOTTOM        = 3;

function SHAppBarMessage(uMsg: UINT; var pData: TAppBarData): UINT;
  stdcall; external 'shell32';

{ Returns the taskbar state and bounds. State can be: 0,
  ABS_ALWAYSONTOP, ABS_AUTOHIDE; Edge can be: ABE_LEFT, ABE_RIGHT,
  ABE_TOP, ABE_BOTTOM. }
function CubxGetTaskBar(out State, Edge: Cardinal; out Bounds: TRect): Boolean;
var
  AppData: TAppBarData;
begin
  Result := False;
  State := 0;
  Edge := 0;
  Bounds := Rect(0, 0, 0, 0);

  { 'Shell_TrayWnd' is the name of the taskbar's window }
  AppData.hWnd := FindWindow('Shell_TrayWnd', nil);
  if AppData.hWnd <> 0 then begin
    AppData.cbSize := SizeOf(TAppBarData);
    if SHAppBarMessage(ABM_GETTASKBARPOS, AppData) <> 0 then begin
      Edge := AppData.uEdge;
      Bounds := AppData.rc;

      { Reset the size field before the second call }
      AppData.cbSize := SizeOf(TAppBarData);
      State := SHAppBarMessage(ABM_GETSTATE, AppData);

      Result := True;
    end;
  end;
end;

{ Returns the area of the monitor containing the window (the work area
  when WorkArea is True). NOTE: the legacy design queries the MultiMon APIs
  directly; the port uses the LCL TScreen so multi-monitor and DPI
  handling stays consistent with the rest of the library (the CubxDock
  monitor helpers use the same idiom). The unused legacy design helpers
  (multiple-monitor check / primary-monitor rect) are skipped: the LCL
  idiom subsumes them. }
function CubxGetRectOfMonitorContainingWindow(const W: HWND;
  const WorkArea: Boolean): TRect;
var
  Mon: TMonitor;
begin
  Mon := Screen.MonitorFromWindow(W);
  if WorkArea then
    Result := Mon.WorkareaRect
  else
    Result := Mon.BoundsRect;
end;

{ Paints the caption strip with the plain Windows 9x-style caption API.
  NOTE: the legacy design also paints themed caption backgrounds for the
  Windows/Delphi-style/skin cases; the port has no skin engine, so only
  the plain case is kept. The legacy design's AControl/DPI parameters are
  dropped (unused in the kept branch). }
procedure CubxDrawTitleBar(ACanvas: TCanvas; ARect: TRect; IsActive: Boolean);
const
  W9xFlags: array [Boolean] of Integer = (0, DC_ACTIVE);
  W9xGradientFlag: array [Boolean] of Integer = (0, DC_GRADIENT);
var
  Gradient: Boolean;
  GradientFlags: UINT;
begin
  { NOTE: the FPC BOOL is a single byte, so the query writes into a
    full-sized flags variable (the port's keyboard-cues helper uses the
    same convention). }
  Gradient := SystemParametersInfo(SPI_GETGRADIENTCAPTIONS, 0,
    @GradientFlags, 0) and (GradientFlags <> 0);
  Windows.DrawCaption(GetDesktopWindow, ACanvas.Handle, ARect,
    DC_TEXT or W9xFlags[IsActive] or W9xGradientFlag[Gradient]);
end;

{ Paints the title-bar body: fills the rect and draws the raised edge
  around it. NOTE: the legacy design also paints themed window frames for
  the Windows/Delphi-style/skin cases; the port has no skin engine, so
  only the plain case is kept. The legacy design's AControl/IsActive/DPI
  parameters are dropped (unused in the kept branch). }
procedure CubxDrawTitleBarBody(ACanvas: TCanvas; ARect: TRect;
  BorderSize: TPoint; DrawBody: Boolean);
var
  R: TRect;
  SaveIndex: Integer;
begin
  if DrawBody then
    ACanvas.FillRect(ARect);
  SaveIndex := SaveDC(ACanvas.Handle);
  try
    R := ARect;
    InflateRect(R, -BorderSize.X, -BorderSize.Y);
    ExcludeClipRect(ACanvas.Handle, R.Left, R.Top, R.Right, R.Bottom);
    if not DrawBody then
      ACanvas.FillRect(ARect);
    Windows.DrawEdge(ACanvas.Handle, ARect, EDGE_RAISED, BF_RECT);
  finally
    RestoreDC(ACanvas.Handle, SaveIndex);
  end;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinTitleToolbar                                             }
{ ---------------------------------------------------------------- }

function TCubxSkinTitleToolbar.GetTitleBar: TCubxSkinCustomTitleBar;
begin
  { NOTE: the legacy design casts the dock's parent unguarded; a title
    toolbar is only ever docked inside a title bar. }
  Result := CurrentDock.Parent as TCubxSkinCustomTitleBar;
end;

function TCubxSkinTitleToolbar.GetRightAlignMargin: Integer;
var
  TitleBar: TCubxSkinCustomTitleBar;
begin
  Result := inherited GetRightAlignMargin;

  TitleBar := GetTitleBar;
  if Assigned(TitleBar) and (TitleBar.WindowState = wsMaximized) then
    Result := 0;
end;

procedure TCubxSkinTitleToolbar.MouseDown(Button: TMouseButton;
  Shift: TShiftState; X: Integer; Y: Integer);
var
  TransparentClick: Boolean;
  F: TCustomForm;
  TitleBar: TCubxSkinCustomTitleBar;
  P: TPoint;
  IV: TCubxItemViewer;
begin
  { Move the parent form when the toolbar's client area or an item with
    the tbisClicksTransparent item style is clicked (like a label item) }
  if not (csDesigning in ComponentState) then begin
    TitleBar := GetTitleBar;
    { NOTE: the legacy design dereferences TitleBar before its Assigned
      check below (the check is therefore dead); mirrored as-is. }
    F := TitleBar.FParentForm;
    if not Assigned(F) or not Assigned(TitleBar) then Exit;
    if not TitleBar.IsActive then Exit;

    if Assigned(View.Selected) then
      TransparentClick := tbisClicksTransparent in
        TCubxItemAccess(View.Selected.Item).ItemStyle
    else
      TransparentClick := True;

    case Button of
      mbLeft:
        if TransparentClick then begin
          if ssDouble in Shift then begin
            { Maximize or restore when double-clicking the toolbar }
            if TitleBar.Options.Maximize and not TitleBar.FixedSize then
              TitleBar.Options.MaximizeButton.Click;
          end
          else
            if F.WindowState <> wsMaximized then begin
              { Drag the form when dragging the toolbar. NOTE: the
                legacy design uses the literal $F012 here; the FPC SC_MOVE
                constant is $F010 - mirrored as-is. }
              ReleaseCapture;
              SendMessage(F.Handle, WM_SYSCOMMAND, $F012, 0);
            end;
          Exit; { Do not process transparent clicks }
        end
        else
          if (ssDouble in Shift) and TitleBar.Options.SystemMenu then begin
            { Close the form when the system-menu button is double
              clicked }
            IV := View.ViewerFromPoint(Point(X, Y));
            if Assigned(IV) and
              (IV.Item = TitleBar.Options.SystemButton) then begin
              F.Close;
              Exit; { Do not process transparent clicks }
            end;
          end;
      mbRight:
        if TransparentClick and TitleBar.Options.SystemMenu then begin
          P := ClientToScreen(Point(X, Y));
          TitleBar.Options.SystemButton.Popup(P.X, P.Y, True);
          Exit; { Do not process transparent clicks }
        end;
    end;
  end;

  inherited;
end;

procedure TCubxSkinTitleToolbar.WMNCCalcSize(var Message: TLMessage);
var
  TitleBar: TCubxSkinCustomTitleBar;
  P: PNCCalcSizeParams;
begin
  { Run the dockable-window handler first (border compensation + drag
    handle). NOTE: the legacy design's VCL ancestor declares no
    WM_NCCALCSIZE handler, so its inherited call was a no-op - a net
    platform difference. }
  inherited;

  { The dock NC layer only dispatches WM_NCCALCSIZE with a valid
    parameter block when wParam is set; harden against a malformed
    call. }
  if Docked and (Message.WParam <> 0) then begin
    TitleBar := GetTitleBar;
    if Assigned(TitleBar) and (TitleBar.WindowState = wsMaximized) then begin
      P := PNCCalcSizeParams(Message.LParam);
      if P <> nil then
        InflateRect(P^.rgrc[0], DockedBorderSize, DockedBorderSize);
    end;
  end;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinTitleBarButtonOptions                                    }
{ ---------------------------------------------------------------- }

constructor TCubxSkinTitleBarButtonOptions.Create(AParent: TWinControl);
begin
  { Set the fields the virtual CreateButtons needs before the base
    constructor runs. NOTE: the legacy design hard-casts the parent; a title
    button options object is only ever created for a title bar. }
  FSystemMenu := True;
  FTitleBar := AParent as TCubxSkinCustomTitleBar;
  inherited Create(AParent);
end;

procedure TCubxSkinTitleBarButtonOptions.CreateButtons;
begin
  FSystemButton := TCubxSkinSystemMenuItem.Create(nil);
  SetupButton(FSystemButton);
  FSystemButton.Visible := FSystemMenu;

  inherited;
end;

procedure TCubxSkinTitleBarButtonOptions.SetSystemMenu(
  const Value: Boolean);
begin
  FSystemMenu := Value;
  if Assigned(FSystemButton) then
    FSystemButton.Visible := Value;
end;

procedure TCubxSkinTitleBarButtonOptions.ButtonsClick(Sender: TObject);
begin
  if not Assigned(FTitleBar.FParentForm) or not FTitleBar.IsActive then Exit;

  if Sender = FSystemButton then
    FSystemButton.ShowSize := not FTitleBar.FixedSize
  else
    if Sender = MinimizeButton then
      FTitleBar.WindowState := wsMinimized
    else
      if Sender = CloseButton then
        FTitleBar.FParentForm.Close
      else
        if Sender = MaximizeButton then begin
          if FTitleBar.WindowState = wsNormal then
            FTitleBar.WindowState := wsMaximized
          else
            FTitleBar.WindowState := wsNormal;
        end;
end;

function TCubxSkinTitleBarButtonOptions.Restoring(
  B: TCubxSkinCustomItem): Boolean;
begin
  Result := False;
  if (B = MaximizeButton) and (FTitleBar.WindowState = wsMaximized) then
    Result := True;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinCustomTitleBar                                           }
{ ---------------------------------------------------------------- }

constructor TCubxSkinCustomTitleBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  { The form-hook bookkeeping starts neutral (the fields are not
    zero-initialised). }
  FHookedFormWnd := 0;
  FOldFormWndProc := nil;
  FNewFormWndProc := nil;
  FActivationApplied := False;

  FActive := True;
  FMouseActive := True;

  Align := alClient;
  { Clear the compound bar's resize hook: the title bar drives the dock
    through the parent form instead (the legacy design keeps the same
    order). }
  FDock.OnResize := nil;

  FParentForm := GetParentForm(Self);
  FOptions := TCubxSkinTitleBarButtonOptions.Create(Self);
  FOptions.CaptionLabel := Caption;
end;

destructor TCubxSkinCustomTitleBar.Destroy;
begin
  ChangeTitleBarState(False);
  FOptions.Free;
  { NOTE: the legacy design also restores the Application window procedure
    and deletes the themed caption region here; the application hook was
    dropped (the LCL TApplication has no window handle) and the region
    machinery is deferred to the skin-engine phase. }
  UnhookParentFormWndProc;
  inherited;
end;

procedure TCubxSkinCustomTitleBar.CreateWnd;
begin
  inherited;

  { The legacy design applies the initial state in Loaded (where it also
    subclasses the parent form window procedure); the port hook is
    handle-level, so this override takes over that role. Design-time and
    destruction cascades are skipped. }
  if (csDesigning in ComponentState) or
    (csDestroying in ComponentState) then Exit;

  FParentForm := GetParentForm(Self);
  if not Assigned(FParentForm) then Exit;

  { Hook the (possibly recreated) parent form window procedure. }
  HookParentFormWndProc;

  { Apply the initial state once, after the form window cascade
    completes: changing the border style inside the cascade would
    recreate the form window mid-flight. }
  if not FActivationApplied then begin
    FActivationApplied := True;
    PostMessage(Handle, CM_CUBXTITLEBARACTIVATE, 0, 0);
  end;
end;

procedure TCubxSkinCustomTitleBar.HookParentFormWndProc;
begin
  { Idempotent per handle: the form window may be recreated (e.g. when
    the border style changes), so the hook is (re-)armed whenever the
    current form handle differs from the hooked one. The captured
    original procedure and the thunk are created once - the LCL form
    class window procedure is stable across recreation. }
  if not Assigned(FParentForm) or not FParentForm.HandleAllocated then Exit;

  if FHookedFormWnd <> FParentForm.Handle then begin
    if FOldFormWndProc = nil then
      FOldFormWndProc := Pointer(GetWindowLongPtr(FParentForm.Handle,
        GWLP_WNDPROC));
    if FNewFormWndProc = nil then
      FNewFormWndProc := MakeObjectInstance(@TitleBarFormWndProc);
    SetWindowLongPtr(FParentForm.Handle, GWLP_WNDPROC,
      PtrInt(FNewFormWndProc));
    FHookedFormWnd := FParentForm.Handle;
  end;
end;

procedure TCubxSkinCustomTitleBar.UnhookParentFormWndProc;
begin
  { Restore the original window procedure first (only when the hooked
    handle is still the form's current one), then release the thunk. }
  if (FHookedFormWnd <> 0) and Assigned(FParentForm) and
    FParentForm.HandleAllocated and (FHookedFormWnd = FParentForm.Handle) then
    SetWindowLongPtr(FHookedFormWnd, GWLP_WNDPROC, PtrInt(FOldFormWndProc));
  if FNewFormWndProc <> nil then begin
    FreeObjectInstance(FNewFormWndProc);
    FNewFormWndProc := nil;
  end;
  FHookedFormWnd := 0;
end;

procedure TCubxSkinCustomTitleBar.CMTitleBarActivate(var Message: TLMessage);
begin
  { Posted by CreateWnd: apply the initial state after the form window
    cascade completes. }
  ChangeTitleBarState(FActive);
end;

procedure TCubxSkinCustomTitleBar.TitleBarFormWndProc(var Message: TMessage);
var
  I: Integer;
  Key: Integer;
  HandleSpaceKey: Boolean;
  MMI: PMINMAXINFO;
  MonitorBounds, WorkArea, TaskBarBounds: TRect;
  TaskBarState, TaskBarEdge: Cardinal;
  SystemButtonIV: TCubxItemViewer;
  SystemButtonP: TPoint;
  DPI: Integer;
begin
  if not Assigned(FParentForm) then Exit;

  case Message.Msg of
    $0313:
      begin
        { Handle the undocumented $0313 message: it is sent when the
          taskbar button of the window is right-clicked. With the
          main-form-on-taskbar arrangement the message reaches the form
          instead of the application window. }
        GetCursorPos(SystemButtonP);
        FOptions.SystemButton.Popup(SystemButtonP.X, SystemButtonP.Y, True);
        Exit;
      end;
    WM_GETMINMAXINFO:
      if IsActive and not FFullScreenMaximize then begin
        { NOTE: the legacy design queries the monitor of the title bar's own
          Handle here; touching Handle may recursively create it. }
        MMI := PMINMAXINFO(Message.LParam);
        WorkArea := CubxGetRectOfMonitorContainingWindow(Handle, True);
        MonitorBounds := CubxGetRectOfMonitorContainingWindow(Handle, False);

        { Calculate the max position and size }
        MMI^.ptMaxPosition.X := WorkArea.Left - MonitorBounds.Left;
        MMI^.ptMaxPosition.Y := WorkArea.Top - MonitorBounds.Top;
        MMI^.ptMaxSize.X := WorkArea.Right - WorkArea.Left;
        MMI^.ptMaxSize.Y := WorkArea.Bottom - WorkArea.Top;

        { Reduce the max size when the taskbar is auto-hidden }
        DPI := CubxGetControlDPI(Self);
        if CubxGetTaskBar(TaskBarState, TaskBarEdge, TaskBarBounds) then
          if (TaskBarState and ABS_AUTOHIDE) = ABS_AUTOHIDE then
            case TaskBarEdge of
              ABE_LEFT, ABE_RIGHT:
                MMI^.ptMaxSize.X := MMI^.ptMaxSize.X - CubxPPIScale(2, DPI);
              ABE_TOP, ABE_BOTTOM:
                MMI^.ptMaxSize.Y := MMI^.ptMaxSize.Y - CubxPPIScale(2, DPI);
            end;

        { Max size during window resize: change the parent form
          constraints to make it work }
        if WindowState = wsMaximized then begin
          MMI^.ptMaxTrackSize.X := MMI^.ptMaxSize.X;
          MMI^.ptMaxTrackSize.Y := MMI^.ptMaxSize.Y;
          FParentForm.Constraints.MaxWidth := MMI^.ptMaxSize.X;
          FParentForm.Constraints.MaxHeight := MMI^.ptMaxSize.Y;
        end
        else begin
          FParentForm.Constraints.MaxWidth := 0;
          FParentForm.Constraints.MaxHeight := 0;
        end;

        Message.Result := 0;
      end;
    WM_SYSCOMMAND:
      if IsActive and Options.SystemMenu then begin
        { NOTE: the legacy design decodes the VCL TWMSysCommand record; the
          FPC variant record over WParam is decoded manually. }
        if (Message.WParam and $FFF0) = SC_KEYMENU then begin
          Key := Message.WParam and $FFFF;
          case Key of
            VK_SPACE:
              begin
                { Show the custom system menu }
                SystemButtonIV := FToolbar.View.Find(FOptions.SystemButton);
                if Assigned(SystemButtonIV) then begin
                  SystemButtonP.X := SystemButtonIV.BoundsRect.Left;
                  SystemButtonP.Y := SystemButtonIV.BoundsRect.Bottom;
                  SystemButtonP := FToolbar.ClientToScreen(SystemButtonP);
                  FOptions.SystemButton.Popup(SystemButtonP.X,
                    SystemButtonP.Y, True);
                  Message.Result := 1;
                  Exit;
                end;
              end;
            0:
              if GetCapture = 0 then begin
                { When only the Alt key is pressed and a few seconds
                  later the Space key is pressed, the default system
                  menu is shown; this only happens when there are no
                  menu bars on the form. In that case the WM_SYSCOMMAND
                  is sent when the Alt key is pressed (Key = 0), but not
                  when the Space key is pressed. There is no way to
                  override this, so the Alt key press (Key = 0) is
                  handled instead. }

                { If the form has a main menu, VK_SPACE will be handled
                  correctly }
                HandleSpaceKey := True;
                if Assigned(FParentForm.Menu) then
                  HandleSpaceKey := False
                else
                  if FToolbar.MenuBar then
                    HandleSpaceKey := False
                  else
                    for I := 0 to FParentForm.ComponentCount - 1 do
                      if FParentForm.Components[I] is TCubxCustomToolbar then
                        if TCubxCustomToolbar(
                          FParentForm.Components[I]).MenuBar then begin
                          HandleSpaceKey := False;
                          Break;
                        end;
                if HandleSpaceKey then begin
                  Message.Result := 1;
                  Exit;
                end;
              end;
          end;
        end;
      end;
  end;

  { Default processing: chain to the original form window procedure.
    NOTE: the legacy design falls through here after the branches above as
    well; the chained procedure overwrites Message.Result in turn
    (mirrored). }
  if FOldFormWndProc <> nil then
    { NOTE: the cast is qualified: inside a TControl descendant method the
      bare WNDPROC identifier resolves to the inherited WndProc virtual
      member (FPC identifiers are case-insensitive and the class scope
      wins over the unit-level type name), turning the cast into a call. }
    Message.Result := CallWindowProc(Windows.WNDPROC(FOldFormWndProc),
      FParentForm.Handle, Message.Msg, Message.WParam, Message.LParam)
  else
    Message.Result := 0;
end;

procedure TCubxSkinCustomTitleBar.ChangeTitleBarState(Activate: Boolean);
var
  FloatingBorderSize: TPoint;
  Style: PtrInt;
  RestoreR: TRect;
  WState: TWindowState;
  OnParentFormShow: TNotifyEvent;
begin
  if Assigned(FParentForm) and FParentForm.HandleAllocated and
    (not (csDesigning in FParentForm.ComponentState)) and
    (not (csDestroying in FParentForm.ComponentState)) then
  begin
    if FMouseActive then begin
      FloatingBorderSize := GetFloatingBorderSize;

      { Changing the BorderStyle of the form will recreate it, causing
        it to call Form.OnShow every time Active is changed; the OnShow
        call must be disabled meanwhile. }
      OnParentFormShow := FParentForm.OnShow;
      FParentForm.OnShow := nil;
      try
        WState := CubxGetFormWindowState(FParentForm, RestoreR);

        if Activate then begin
          { Remove the border and titlebar from the form, and add the
            system menu }
          FParentForm.BorderStyle := bsNone;
          { NOTE: the legacy design uses the 32-bit GetWindowLong /
            SetWindowLong; the port uses the pointer-wide variants on
            the same GWL_STYLE key. }
          Style := GetWindowLongPtr(FParentForm.Handle, GWL_STYLE);
          Style := Style or WS_SYSMENU;
          SetWindowLongPtr(FParentForm.Handle, GWL_STYLE, Style);

          { Resize the form to retain the same size before it was
            activated; this is needed to keep the design-time size }
          if (WState <> wsMaximized) and
            (FParentForm.FormStyle <> fsMDIChild) then begin
            FParentForm.Height := FParentForm.Height -
              GetSystemMetrics(SM_CYCAPTION) - (FloatingBorderSize.Y * 2);
            FParentForm.Width := FParentForm.Width -
              (FloatingBorderSize.X * 2);
          end;
        end
        else begin
          FParentForm.BorderStyle := bsSizeable;

          { Resize the form to retain the same size before it was
            deactivated; this is needed to keep the design-time size }
          if (WState <> wsMaximized) and
            (FParentForm.FormStyle <> fsMDIChild) then begin
            FParentForm.Height := FParentForm.Height +
              GetSystemMetrics(SM_CYCAPTION) + (FloatingBorderSize.Y * 2);
            FParentForm.Width := FParentForm.Width +
              (FloatingBorderSize.X * 2);
          end;
        end;

        { When Active is changed the form is recreated; the restore size
          must be reset if the form is currently maximized }
        if WState = wsMaximized then
          CubxSetFormWindowState(FParentForm, WState, RestoreR);

        InvalidateBackground;
      finally
        FParentForm.OnShow := OnParentFormShow;
      end;
    end;

    FDock.Visible := FActive;
  end;
end;

procedure TCubxSkinCustomTitleBar.UpdateSkinMetrics;
begin
  if HandleAllocated then begin
    { Update the NC area size (the floating window border size could
      have changed) and make sure to realign the toolbars }
    CubxRecalcNCArea(Self);
    Realign;
  end;
end;

procedure TCubxSkinCustomTitleBar.DoDrawDockBackground(ACanvas: TCanvas;
  ARect: TRect; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  inherited DoDrawDockBackground(ACanvas, ARect, PaintStage, PaintDefault);
  if (PaintStage = pstPrePaint) and PaintDefault then begin
    { NOTE: the legacy design inflates the rect by the floating border size
      for the themed skins (sknWindows/sknDelphiStyle) so the caption
      overlaps the NC area; those skin types do not exist in the port,
      so the inflate is unreachable. }
    PaintDefault := False;
    CubxDrawTitleBar(ACanvas, ARect, True);
  end;
end;

procedure TCubxSkinCustomTitleBar.DrawBackground(ACanvas: TCanvas;
  ARect: TRect);
var
  FloatingBorderSize: TPoint;
  Maximized: Boolean;
  DPI: Integer;
begin
  { The brush colour is needed by the body painter }
  ACanvas.Brush.Color := Color;
  ACanvas.FillRect(ARect);

  DPI := CubxGetControlDPI(Self);
  Maximized := (WindowState = wsMaximized) and FMouseActive;
  if Maximized then
    InflateRect(ARect, CubxPPIScale(4, DPI), CubxPPIScale(4, DPI));
  if Active then begin
    FloatingBorderSize := GetFloatingBorderSize;
    CubxDrawTitleBarBody(ACanvas, ARect, FloatingBorderSize, True);

    { NOTE: the legacy design also repaints the dock-area strip for the
      themed skins (sknWindows/sknDelphiStyle); those skin types do not
      exist in the port, so the branch is unreachable. }
  end;
end;

procedure TCubxSkinCustomTitleBar.AdjustClientRect(var ARect: TRect);
begin
  inherited AdjustClientRect(ARect);
  ARect := GetClientAreaRect;
end;

procedure TCubxSkinCustomTitleBar.GetSizeCursor(MousePos: TPoint;
  var SizeCursor, SizeCode: Integer);
var
  R: TRect;
  Pt, FloatingBorderSize: TPoint;
  DPI: Integer;
const
  SC_SizeLeft      = $F001;
  SC_SizeRight     = $F002;
  SC_SizeUp        = $F003;
  SC_SizeUpLeft    = $F004;
  SC_SizeUpRight   = $F005;
  SC_SizeDown      = $F006;
  SC_SizeDownLeft  = $F007;
  SC_SizeDownRight = $F008;
begin
  SizeCursor := 0;
  SizeCode := 0;

  if not IsActive or (Assigned(FParentForm) and
    (FParentForm.WindowState = wsMaximized)) then Exit;

  DPI := CubxGetControlDPI(Self);
  R := ClientRect;
  FloatingBorderSize := GetFloatingBorderSize;
  InflateRect(R, -FloatingBorderSize.X, -FloatingBorderSize.Y);
  Pt := MousePos;
  if not Types.PtInRect(R, Pt) then begin
    if (Pt.X < CubxPPIScale(10, DPI)) and (Pt.Y < CubxPPIScale(10, DPI)) then
      SizeCode := SC_SizeUpLeft
    else if (Pt.X > Width - CubxPPIScale(10, DPI)) and
      (Pt.Y < CubxPPIScale(10, DPI)) then
      SizeCode := SC_SizeUpRight
    else if (Pt.X < CubxPPIScale(10, DPI)) and
      (Pt.Y > Height - CubxPPIScale(10, DPI)) then
      SizeCode := SC_SizeDownLeft
    else if (Pt.X > Width - CubxPPIScale(10, DPI)) and
      (Pt.Y > Height - CubxPPIScale(10, DPI)) then
      SizeCode := SC_SizeDownRight
    else if (Pt.X > CubxPPIScale(10, DPI)) and
      (Pt.X < Width - CubxPPIScale(10, DPI)) and
      (Pt.Y < CubxPPIScale(10, DPI)) then
      SizeCode := SC_SizeUp
    else if (Pt.X > CubxPPIScale(10, DPI)) and
      (Pt.X < Width - CubxPPIScale(10, DPI)) and
      (Pt.Y > Height - CubxPPIScale(10, DPI)) then
      SizeCode := SC_SizeDown
    else if (Pt.Y > CubxPPIScale(10, DPI)) and
      (Pt.Y < Height - CubxPPIScale(10, DPI)) and
      (Pt.X < CubxPPIScale(10, DPI)) then
      SizeCode := SC_SizeLeft
    else if (Pt.Y > CubxPPIScale(10, DPI)) and
      (Pt.Y < Height - CubxPPIScale(10, DPI)) and
      (Pt.X > Width - CubxPPIScale(10, DPI)) then
      SizeCode := SC_SizeRight;

    case SizeCode of
      SC_SizeLeft, SC_SizeRight: SizeCursor := -9;
      SC_SizeUp, SC_SizeDown: SizeCursor := -7;
      SC_SizeUpLeft, SC_SizeDownRight: SizeCursor := -8;
      SC_SizeDownLeft, SC_SizeUpRight: SizeCursor := -6;
    end;
  end;
end;

procedure TCubxSkinCustomTitleBar.MouseDown(Button: TMouseButton;
  Shift: TShiftState; X: Integer; Y: Integer);
var
  Pt: TPoint;
  SizeCursor, SizeCode: Integer;
begin
  inherited;
  if not FixedSize and (Button = mbLeft) then begin
    Pt := Point(X, Y);
    GetSizeCursor(Pt, SizeCursor, SizeCode);
    if (SizeCode > 0) and Assigned(FParentForm) then begin
      ReleaseCapture;
      { NOTE: the legacy design uses Form.Perform(WM_SYSCOMMAND, ...); the
        port sends the command directly to the form handle (the
        status-toolbar idiom in CubxToolbar). }
      SendMessage(FParentForm.Handle, WM_SYSCOMMAND, SizeCode, 0);
    end;
  end;
end;

function TCubxSkinCustomTitleBar.GetClientAreaRect: TRect;
var
  FloatingBorderSize: TPoint;
begin
  Result := ClientRect;
  if Active then begin
    FloatingBorderSize := GetFloatingBorderSize;
    if Assigned(FParentForm) then begin
      if not FMouseActive or (FParentForm.WindowState <> wsMaximized) then
        InflateRect(Result, -FloatingBorderSize.X, -FloatingBorderSize.Y);
    end
    else
      InflateRect(Result, -FloatingBorderSize.X, -FloatingBorderSize.Y);
  end;
end;

function TCubxSkinCustomTitleBar.GetFloatingBorderSize: TPoint;
begin
  { NOTE: the legacy design queries the themed skins for the frame element
    size; the port has no themed skin engine, so the plain system frame
    metrics are used. }
  Result.X := GetSystemMetrics(SM_CXFRAME);
  Result.Y := GetSystemMetrics(SM_CYFRAME);
end;

function TCubxSkinCustomTitleBar.GetItems: TCubxItem;
begin
  { The toolbar editor will open the editable items and not the
    toolbar's items }
  Result := Options.EditableItems;
end;

function TCubxSkinCustomTitleBar.GetToolbarClass: TCubxSkinToolbarClass;
begin
  Result := TCubxSkinTitleToolbar;
end;

function TCubxSkinCustomTitleBar.GetSystemMenuPopup: TCubxSkinPopupEvent;
begin
  Result := FOptions.FSystemButton.OnInitPopup;
end;

procedure TCubxSkinCustomTitleBar.SetSystemMenuPopup(
  const Value: TCubxSkinPopupEvent);
begin
  FOptions.FSystemButton.OnInitPopup := Value;
end;

function TCubxSkinCustomTitleBar.GetWindowState: TWindowState;
begin
  if Assigned(FParentForm) then
    Result := FParentForm.WindowState
  else
    Result := wsNormal;
end;

procedure TCubxSkinCustomTitleBar.SetWindowState(const Value: TWindowState);
begin
  if Assigned(FParentForm) then begin
    case Value of
      wsMinimized:
        begin
          { WindowState := wsMinimized will not minimize the app
            correctly }
          SendMessage(FParentForm.Handle, WM_SYSCOMMAND, SC_MINIMIZE, 0);
        end;
      wsMaximized, wsNormal:
        FParentForm.WindowState := Value;
    end;
  end;
end;

function TCubxSkinCustomTitleBar.IsActive: Boolean;
begin
  Result := FActive and FMouseActive;
end;

procedure TCubxSkinCustomTitleBar.SetActive(const Value: Boolean);
begin
  if FActive <> Value then begin
    FActive := Value;
    ChangeTitleBarState(Value);
  end;
end;

procedure TCubxSkinCustomTitleBar.SetMouseActive(const Value: Boolean);
begin
  if FMouseActive <> Value then begin
    FMouseActive := Value;
    ChangeTitleBarState(Value);
  end;
end;

procedure TCubxSkinCustomTitleBar.SetFullScreenMaximize(
  const Value: Boolean);
begin
  if FFullScreenMaximize <> Value then begin
    FFullScreenMaximize := Value;
    if IsActive and Assigned(FParentForm) and
      FParentForm.HandleAllocated then begin
      FParentForm.Constraints.MaxWidth := 0;
      FParentForm.Constraints.MaxHeight := 0;
      if (WindowState = wsMaximized) and
        not (csDesigning in ComponentState) then
        { NOTE: the LCL moved RecreateWnd from a TWinControl member to
          a unit-level procedure. }
        RecreateWnd(FParentForm);
    end;
  end;
end;

procedure TCubxSkinCustomTitleBar.CMTextChanged(var Message: TLMessage);
begin
  inherited;
  if Assigned(FOptions) then
    FOptions.CaptionLabel := Caption;
end;

procedure TCubxSkinCustomTitleBar.WMSkinChange(var Message: TLMessage);
begin
  UpdateSkinMetrics;
  { Bare inherited: the container handler invalidates the background }
  inherited;
end;

procedure TCubxSkinCustomTitleBar.WMWindowPosChanged(
  var Message: TLMWindowPosChanged);
begin
  { Run the inherited LCL handler first (bounds realization). }
  inherited;

  { NOTE: the legacy design also refreshes the themed caption region here
    (UpdateRegion); the region machinery is deferred to the skin-engine
    phase. }

  if (not (csDesigning in ComponentState)) and
    (not (csDestroying in ComponentState)) then
  begin
    if FOptions.Maximize then
      FOptions.SetupButtonIcon(FOptions.MaximizeButton);
    { Hide the toolbar when the parent form is a maximized MDI child }
    if Assigned(FParentForm) and FParentForm.HandleAllocated then begin
      if FParentForm.FormStyle = fsMDIChild then
        FDock.Visible := FParentForm.WindowState <> wsMaximized;
    end;
  end;
end;

procedure TCubxSkinCustomTitleBar.WMSetCursor(var Message: TLMessage);
var
  P: TPoint;
  SizeCursor, SizeCode: Integer;
begin
  { The legacy design reads Message.CursorWnd; the dispatched LMessage
    carries the cursor window in WParam. }
  if not FixedSize and not (csDesigning in ComponentState) and
    (Message.WParam = WPARAM(Handle)) and (Screen.Cursor = crDefault) then
  begin
    GetCursorPos(P);
    P := ScreenToClient(P);
    GetSizeCursor(P, SizeCursor, SizeCode);
    if SizeCursor <> 0 then begin
      { The legacy design uses the raw cursor indices (-6..-9) }
      Windows.SetCursor(Screen.Cursors[SizeCursor]);
      Message.Result := 1;
    end;
  end;

  { No inherited call: no LCL ancestor declares an LM_SETCURSOR handler
    (the legacy design's else-inherited branches were VCL default
    processing). }
end;

{ ---------------------------------------------------------------- }
{ Stock                                                             }
{ ---------------------------------------------------------------- }

procedure TCubxBitmapHint.ActivateHint(ARect: TRect; const AHint: string);
var
  SaveActivating: Boolean;
begin
  SaveActivating := FActivating;
  try
    FActivating := True;
    inherited ActivateHint(ARect, AHint);
  finally
    FActivating := SaveActivating;
  end;
end;

procedure TCubxBitmapHint.ActivateHintData(ARect: TRect;
  const AHint: string; AData: Pointer);
begin
  { The AData parameter is a bitmap. }
  FHintBitmap := TBitmap(AData);
  ARect.Right := ARect.Left + FHintBitmap.Width - 2;
  ARect.Bottom := ARect.Top + FHintBitmap.Height - 2;
  inherited ActivateHintData(ARect, AHint, AData);
end;

procedure TCubxBitmapHint.CMTextChanged(var Message: TMessage);
begin
  Message.Result := 1;
end;

procedure TCubxBitmapHint.Paint;
begin
  if Assigned(FHintBitmap) then
    Canvas.Draw(0, 0, FHintBitmap);
end;

initialization
  { NOTE: the legacy design sizes this dummy list with VCL SetSize(8, 8); the
    LCL TCustomImageList has no SetSize, so the public Width/Height
    property setters are used instead (both default to 16). }
  CubxMDIButtonsImgList := TImageList.Create(nil);
  CubxMDIButtonsImgList.Width := 8;
  CubxMDIButtonsImgList.Height := 8;

  { The stock hint bitmap. NOTE: the legacy design's stock routine also
    creates a small-caption font and registers the library cursors
    there; those are not ported. }
  CubxStockHintBitmap := TBitmap.Create;

finalization
  FreeAndNil(CubxMDIButtonsImgList);
  FreeAndNil(CubxStockHintBitmap);

end.
