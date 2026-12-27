# CubxSkinItems

Skin-painted item family: skin root/item/submenu/label/color/palette/chevron/system-menu items and viewers.

**Source:** `source/CubxSkinItems.pas`  
**Uses (interface):** Windows, SysUtils, Classes, Graphics, Controls, Forms, ActnList, ImgList, Themes, Types, LCLType, LMessages, LCLIntf, CubxDpi, CubxCommon, CubxDock, CubxItem, CubxToolbar, CubxSkins

**Public types/classes declared:** `TCubxSkinPopupEvent`, `TCubxRadioGroupFillStringsEvent`, `TCubxSkinCustomItemActionLink`, `TCubxSkinCustomItem`, `TCubxSkinRootItem`, `TCubxBitmapHint`, `TCubxSkinItemViewer`, `TCubxSkinItem`, `TCubxSkinSubmenuItem`, `TCubxSkinColorItem`, `TCubxSkinColorItemViewer`, `TCubxSkinCustomLabelItem`, `TCubxSkinLabelItemViewer`, `TCubxSkinLabelItem`, `TCubxSkinSeparatorItem`, `TCubxSkinSeparatorItemViewer`, `TCubxSkinRightAlignSpacerItem`, `TCubxRadioGroupItem`, `TCubxSkinGroupItem`, `TCubxSkinSystemMenuItem`, `TCubxSkinSystemMenuItemViewer`, `TCubxSkinTPGetCellHint`, `TCubxSkinTPDrawCellImage`, `TCubxSkinTPCellClick`, `TCubxSkinCPGetColorInfo`, `TCubxSkinCustomToolPalette`, `TCubxToolPalette`, `TCubxSkinToolViewer`, `TCubxSkinColorPalette`, `TCubxSkinButtonOptions`, `TCubxSkinPopupWindow`, `TCubxSkinCustomTitleBar`, `TCubxSkinTitleToolbar`, `TCubxSkinTitleBarButtonOptions`, `TCubxSkinTitleBar`

## Interface declarations

```pascal
uses
  Windows, SysUtils, Classes, Graphics, Controls, Forms, ActnList,
  ImgList, Themes, Types, LCLType, LMessages, LCLIntf,
  CubxDpi, CubxCommon, CubxDock, CubxItem, CubxToolbar, CubxSkins;

const

  CubxRadioGroupIndex = 8888;

  CM_CUBXPOPUPCLOSE = WM_APP + 1111;

  CM_CUBXTITLEBARACTIVATE = WM_APP + 1112;

  CubxCPDefaultCols = 8;
  CubxCPDefaultRows = 5;

type

  TCubxSkinPopupEvent = procedure(Sender: TObject;
    PopupView: TCubxView) of object;

  TCubxRadioGroupFillStringsEvent = procedure(Sender: TObject;
    Strings: TStringList) of object;

  TCubxSkinCustomItemActionLink = class(TCubxItemActionLink);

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
    property Margins: Integer read FMargins write SetMargins default 0;
    property MinHeight: Integer read FMinHeight write SetMinHeight
      default 0;
    property MinWidth: Integer read FMinWidth write SetMinWidth
      default 0;

    property ToolbarStylePopup: Boolean read FToolbarStylePopup
      write FToolbarStylePopup default False;

    property ToolBoxPopup: Boolean read FToolBoxPopup write SetToolBoxPopup
      default False;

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

    property ToolBoxPopup: Boolean read FToolBoxPopup write SetToolBoxPopup
      default False;
    property OnInitPopup: TCubxSkinPopupEvent read FOnInitPopup
      write FOnInitPopup;
    property OnClosePopup: TNotifyEvent read FOnClosePopup
      write FOnClosePopup;
  end;

  TCubxBitmapHint = class(THintWindow)
  private
    FHintBitmap: TBitmap;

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

  TCubxSkinItemViewer = class(TCubxItemViewer)
  private
    function GetItem: TCubxSkinCustomItem;

    procedure CMHintShow(var Message: TMessage); message CM_HINTSHOW;
    procedure InternalCalcSize(const Canvas: TCanvas; CalcStretch: Boolean;
      var AWidth, AHeight: Integer);
  protected
    function IsOnToolBoxPopup: Boolean;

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

    procedure InternalMouseMove(Shift: TShiftState; X, Y: Integer); virtual;

    function IsToolbarStyle: Boolean;

    property Item: TCubxSkinCustomItem read GetItem;
  end;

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

    property Images;
    property InheritOptions;
    property MaskOptions;
    property Options;
    property RadioItem;
    property ShortCut;
    property Visible;
    property OnClick;
    property OnSelect;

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

    procedure DoDrawImage(ACanvas: TCanvas; AState: TCubxSkinStatesType;
      const PaintStage: TCubxPaintStage; var AImageList: TCustomImageList;
      var AImageIndex: Integer; var ARect: TRect;
      var PaintDefault: Boolean); override;
    function GetImageShown: Boolean; override;
    function GetImageSize: TSize; override;
  end;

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

    property Images;
    property InheritOptions;
    property MaskOptions;
    property Options;
    property Visible;
    property OnClick;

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

  TCubxSkinSeparatorItem = class(TCubxSeparatorItem)
  protected
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass; override;
  end;

  TCubxSkinSeparatorItemViewer = class(TCubxSeparatorItemViewer)
  protected
    procedure Paint(const Canvas: TCanvas; const ClientAreaRect: TRect;
      IsSelected, IsPushed, UseDisabledShadow: Boolean); override;

  end;

  TCubxSkinRightAlignSpacerItem = class(TCubxSkinCustomLabelItem)
  published
    property ImageIndex;

    property Images;
    property MaskOptions;
    property Options;
    property OnClick;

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

  TCubxSkinPopupWindow = class(TCubxPopupWindow)
  private
    FMaximumImageSize: TSize;
    procedure CMHintShow(var Message: TCMHintShow); message CM_HINTSHOW;
    procedure CMShowingChanged(var Message: TLMessage);
      message CM_SHOWINGCHANGED;
  protected

    procedure DoPopupShowingChanged(AIsVisible: Boolean); virtual;
  public
    constructor CreatePopupWindow(AOwner: TComponent;
      const AParentView: TCubxView; const AItem: TCubxItem;
      const ACustomizing: Boolean); override;
    destructor Destroy; override;
    property MaximumImageSize: TSize read FMaximumImageSize;
  end;

  TCubxSkinCustomTitleBar = class;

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

    procedure CreateWnd; override;
    function GetFloatingBorderSize: TPoint;
    function GetItems: TCubxItem; override;
    function GetToolbarClass: TCubxSkinToolbarClass; override;
    procedure ChangeTitleBarState(Activate: Boolean);
    procedure UpdateSkinMetrics;

    procedure DoDrawDockBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); override;
    procedure DrawBackground(ACanvas: TCanvas; ARect: TRect); override;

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

    property Active;
    property FixedSize;
    property FullScreenMaximize;
    property Images;
    property Options;
    property OnDrawBackground;
    property OnDrawDockBackground;
    property OnSystemMenuPopup;
  end;

  function CubxHMenuGetCaption(Menu: HMENU; Index: Integer): string;

  function CubxHMenuToMenuItem(Menu: HMENU; ParentItem: TCubxItem): Boolean;

  function CubxFillSystemMenuItems(ParentForm: TCustomForm;
    ParentItem: TCubxItem; ShowSize, ShowMinimize, ShowMaximize,
    ShowClose: Boolean; ClickEvent: TNotifyEvent = nil): Boolean;

  function CubxGetMenuMaximumImageSize(View: TCubxView): TSize;

  function CubxCanFocus(WinControl: TWinControl): Boolean;

  function CubxIsFocused(WinControl: TWinControl;
    out FocusedChild: TWinControl): Boolean;
  function CubxFocusFirstChild(WinControl: TWinControl): TWinControl;

  procedure CubxFillItemInfo(ACanvas: TCanvas; IV: TCubxSkinItemViewer;
    out ItemInfo: TCubxMenuItemInfo);

  procedure CubxDrawXPMenuItem(AControl: TControl; ACanvas: TCanvas;
    ARect: TRect; ItemInfo: TCubxMenuItemInfo);

  procedure CubxDrawXPMenuItemImage(ACanvas: TCanvas; ARect: TRect;
    const ItemInfo: TCubxMenuItemInfo; ImageList: TCustomImageList;
    ImageIndex: Integer);

  procedure CubxDrawXPMenuSeparator(AControl: TControl; ACanvas: TCanvas;
    ARect: TRect; MenuItemStyle, Vertical: Boolean; DPI: Integer);

  procedure CubxDrawXPToolbarButton(AControl: TControl; ACanvas: TCanvas;
    ARect: TRect; State: TCubxSkinStatesType; ComboPart: TCubxComboPart;
    DPI: Integer);

  procedure CubxDrawXPToolbar(AControl: TControl; ACanvas: TCanvas;
    ARect: TRect; Docked, Floating, Vertical, PaintSkinBackground,
    PaintBorders: Boolean;
    SkinComponent: TCubxSkinComponentsType = skncToolbar);

  procedure CubxDrawXPDock(AControl: TControl; ACanvas: TCanvas;
    ARect: TRect; Vertical: Boolean; DPI: Integer);

  procedure CubxDrawXPToolbarGrip(W: TCubxCustomDockableWindow;
    ACanvas: TCanvas; ARect: TRect);

  procedure CubxDrawXPEditFrame(AControl: TControl; ACanvas: TCanvas;
    ARect: TRect; Enabled, HotTrack, ClipContent, AutoAdjust: Boolean;
    DPI: Integer);

  procedure CubxDrawXPTooltipBackground(AControl: TControl;
    ACanvas: TCanvas; ARect: TRect);

var

  CubxMDIButtonsImgList: TImageList;

  CubxStockHintBitmap: TBitmap;

  CubxHintWindowClass: THintWindowClass = TCubxBitmapHint;
```
