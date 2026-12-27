# CubxCommon

Shared types, constants, drawing/format helpers and common Win32/window helpers.

**Source:** `source/CubxCommon.pas`  
**Uses (interface):** Windows, Classes, SysUtils, Types, Graphics, Controls, Forms, ImgList

**Public types/classes declared:** `TCubxPaintStage`, `TCubxSkinType`, `TCubxSkinStatesType`, `TCubxSkinStatesSet`, `TCubxComboPart`, `TCubxTextRotationAngle`, `TCubxTextInfo`, `TCubxGlyphLayout`, `TCubxGlowDirection`, `TCubxTextWrapping`, `TCubxItemDisplayMode`, `TCubxToolbarDisplayMode`, `TCubxToolbarState`, `TCubxToolbarStates`, `TCubxItemOption`, `TCubxItemOptions`, `TCubxItemStyle`, `TCubxShrinkMode`, `TCubxDockPosition`, `TCubxDockType`, `TCubxDragHandleStyle`, `TCubxFloatingMode`, `TCubxItemChangedAction`, `TCubxPopupAlignment`, `TCubxSearchItemViewerType`, `TCubxMenuItemMarginsInfo`, `TCubxMenuItemInfo`, `TCubxDrawEvent`, `TCubxDrawImageEvent`, `TCubxDrawItemEvent`, `TCubxDrawPosEvent`, `TCubxDrawTextEvent`, `TCubxDrawHintEvent`, `TCubxGetImageIndexEvent`, `TCubxPositionReadIntProc`, `TCubxPositionReadStringProc`, `TCubxPositionWriteIntProc`, `TCubxPositionWriteStringProc`, `TCubxFontSettings`

**Unit routines:** `CubxMeasureText`, `CubxDrawSeparatorLine`, `CubxFillGradient`, `CubxPoint`, `CubxRect`, `CubxMethodsEqual`, `CubxEscapeAmpersands`, `CubxGetFormWindowState`, `CubxSetFormWindowState`, `CubxGetRectOfMonitorContainingRect`, `CubxGetRectOfMonitorContainingPoint`, `CubxGetMessagePosAsPoint`, `CubxAddToList`, `CubxRemoveFromList`, `CubxCreateMonoBitmap`, `CubxIsWindowsXP`, `CubxCallTrackMouseEvent`, `CubxFindControl`

## Interface declarations

```pascal
uses
  Windows, Classes, SysUtils, Types, Graphics, Controls, Forms, ImgList;

type

  TCubxPaintStage = (
    pstPrePaint,
    pstPostPaint
  );

  TCubxSkinType = (
    sknNone,
    sknWindows,
    sknSkin,
    sknDelphiStyle

  );

  TCubxSkinStatesType = (
    sknsNormal,
    sknsDisabled,
    sknsHotTrack,
    sknsPushed,
    sknsChecked,
    sknsCheckedAndHotTrack
  );
  TCubxSkinStatesSet = set of TCubxSkinStatesType;

  TCubxComboPart = (cpNone, cpCombo, cpSplitLeft, cpSplitRight);

  TCubxTextRotationAngle = (
    tra0,
    tra90,
    tra270
  );

  TCubxTextInfo = record
    Text: string;
    TextAngle: TCubxTextRotationAngle;
    TextFlags: Cardinal;
    TextSize: TSize;
    IsCaptionShown: Boolean;
    IsTextRotated: Boolean;
  end;

  TCubxGlyphLayout = (
    ghlGlyphLeft,
    ghlGlyphTop
  );

  TCubxGlowDirection = (
    gldNone,
    gldAll,
    gldTopLeft,
    gldBottomRight
  );

  TCubxTextWrapping = (
    twNone,
    twEndEllipsis,
    twPathEllipsis,
    twWrap
  );

  TCubxItemDisplayMode = (
    nbdmDefault,
    nbdmTextOnly,
    nbdmTextOnlyInMenus,
    nbdmImageAndText
  );

  TCubxToolbarDisplayMode = (
    tbdmSelectiveCaption,
    tbdmImageOnly,
    tbdmImageAboveCaption,
    tbdmTextOnly
  );

  TCubxToolbarState = (
    tstResizing,
    tstRightAligning,
    tstAnchoring
  );
  TCubxToolbarStates = set of TCubxToolbarState;

  TCubxItemOption = (
    tboDefault,
    tboDropdownArrow,
    tboImageAboveCaption,
    tboLongHintInMenuOnly,
    tboNoAutoHint,
    tboNoRotation,
    tboSameWidth,
    tboShowHint,
    tboToolbarStyle,
    tboToolbarSize
  );
  TCubxItemOptions = set of TCubxItemOption;

  TCubxItemStyle = set of (
    tbisSubmenu,
    tbisSelectable,
    tbisSeparator,
    tbisEmbeddedGroup,
    tbisClicksTransparent,
    tbisCombo,
    tbisNoAutoOpen,
    tbisSubitemsEditable,
    tbisNoLineBreak,
    tbisRightAlign,
    tbisDontSelectFirst,
    tbisRedrawOnSelChange,
    tbisRedrawOnMouseOverChange
  );

  TCubxShrinkMode = (
    tbsmNone,
    tbsmWrap,
    tbsmChevron
  );

  TCubxDockPosition = (dpTop, dpBottom, dpLeft, dpRight);

  TCubxDockType = (dtNotDocked, dtFloating, dtTopBottom, dtLeftRight);

  TCubxDragHandleStyle = (dhNone, dhSingle, dhDouble);

  TCubxFloatingMode = (fmOnTopOfParentForm, fmOnTopOfAllForms);

  TCubxItemChangedAction = (
    tbicInserted,
    tbicDeleting,
    tbicSubitemsChanged,
    tbicSubitemsBeginUpdate,
    tbicSubitemsEndUpdate,
    tbicInvalidate,
    tbicInvalidateAndResize,
    tbicRecreateItemViewers,
    tbicNameChanged,
    tbicSubMenuImagesChanged
  );

  TCubxPopupAlignment = (
    tbpaLeft,
    tbpaRight,
    tbpaCenter
  );

  TCubxSearchItemViewerType = (
    sivtNormal,
    sivtInmediate,
    sivtInmediateSkipNonVisible
  );

  TCubxMenuItemMarginsInfo = record
    Margins: TRect;
    GutterSize: Integer;
    LeftCaptionMargin: Integer;
    RightCaptionMargin: Integer;
    ImageTextSpace: Integer;
  end;

  TCubxMenuItemInfo = record
    CurrentPPI: Integer;
    Enabled: Boolean;
    HotTrack: Boolean;
    Pushed: Boolean;
    Checked: Boolean;
    HasArrow: Boolean;
    ImageShown: Boolean;
    ImageOrCheckShown: Boolean;
    ImageSize: TSize;
    RightImageSize: TSize;
    IsDesigning: Boolean;
    IsOnMenuBar: Boolean;
    IsOnToolbox: Boolean;
    IsOpen: Boolean;
    IsSplit: Boolean;
    IsSunkenCaption: Boolean;
    IsVertical: Boolean;
    MenuMargins: TCubxMenuItemMarginsInfo;
    ComboPart: TCubxComboPart;
    ComboRect: TRect;
    ComboState: TCubxSkinStatesType;
    ToolbarStyle: Boolean;
    State: TCubxSkinStatesType;
    SkinType: TCubxSkinType;
  end;

  TCubxDrawEvent = procedure(Sender: TObject; ACanvas: TCanvas;
    ARect: TRect; const PaintStage: TCubxPaintStage;
    var PaintDefault: Boolean) of object;

  TCubxDrawImageEvent = procedure(Sender: TObject; ACanvas: TCanvas;
    State: TCubxSkinStatesType; const PaintStage: TCubxPaintStage;
    var AImageList: TCustomImageList; var AImageIndex: Integer;
    var ARect: TRect; var PaintDefault: Boolean) of object;

  TCubxDrawItemEvent = procedure(Sender: TObject; ACanvas: TCanvas;
    ARect: TRect; ItemInfo: TCubxMenuItemInfo;
    const PaintStage: TCubxPaintStage;
    var PaintDefault: Boolean) of object;

  TCubxDrawPosEvent = procedure(Sender: TObject; ACanvas: TCanvas;
    X, Y: Integer; var PaintDefault: Boolean) of object;

  TCubxDrawTextEvent = procedure(Sender: TObject; ACanvas: TCanvas;
    ClientAreaRect: TRect; State: TCubxSkinStatesType; var ACaption: string;
    var CaptionRect: TRect; var CaptionFormat: Cardinal;
    IsTextRotated: Boolean; const PaintStage: TCubxPaintStage;
    var PaintDefault: Boolean) of object;

  TCubxDrawHintEvent = procedure(Sender: TObject;
    AHintBitmap: Graphics.TBitmap;
    var AHint: string; var PaintDefault: Boolean) of object;

  TCubxGetImageIndexEvent = procedure(Sender: TObject;
    var AImageList: TCustomImageList; var AItemIndex: Integer) of object;

  TCubxPositionExtraData = Pointer;

  TCubxPositionReadIntProc = function(const ToolbarName, Value: String;
    const Default: Longint; const ExtraData: TCubxPositionExtraData): Longint;

  TCubxPositionReadStringProc = function(const ToolbarName, Value,
    Default: String; const ExtraData: TCubxPositionExtraData): String;

  TCubxPositionWriteIntProc = procedure(const ToolbarName, Value: String;
    const Data: Longint; const ExtraData: TCubxPositionExtraData);

  TCubxPositionWriteStringProc = procedure(const ToolbarName, Value,
    Data: String; const ExtraData: TCubxPositionExtraData);

  TCubxFontSize = 25..1000;

  TCubxFontSettings = class(TPersistent)
  private
    FColor: TColor;
    FName: string;
    FSize: TCubxFontSize;
    FStyle: TFontStyles;
    FOnChange: TNotifyEvent;
    procedure SetColor(Value: TColor);
    procedure SetName(const Value: string);
    procedure SetSize(Value: TCubxFontSize);
    procedure SetStyle(const Value: TFontStyles);
  protected
    procedure Modified; virtual;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  public
    constructor Create;
    procedure Apply(AFont: TFont);
    procedure Assign(Src: TPersistent); override;
  published
    property Color: TColor read FColor write SetColor default clNone;
    property Name: string read FName write SetName;
    property Size: TCubxFontSize read FSize write SetSize default 100;
    property Style: TFontStyles read FStyle write SetStyle default [];
  end;

function CubxMeasureText(ACanvas: TCanvas; const S: string;
  MaxWidth: Integer = 0): TPoint;

procedure CubxDrawSeparatorLine(ACanvas: TCanvas; const R: TRect;
  Vertical: Boolean);

procedure CubxFillGradient(ACanvas: TCanvas; const R: TRect;
  AColor1, AColor2: TColor; Horizontal: Boolean = False);

function CubxPoint(X, Y: Integer): TPoint;

function CubxRect(ALeft, ATop, ARight, ABottom: Integer): TRect;

function CubxMethodsEqual(const M1, M2: TMethod): Boolean;

function CubxEscapeAmpersands(const S: String): String;

function CubxGetFormWindowState(F: TCustomForm;
  out RestoreBoundsRect: TRect): TWindowState;
procedure CubxSetFormWindowState(F: TCustomForm;
  WindowState: TWindowState; RestoreBoundsRect: TRect);
function CubxGetRectOfMonitorContainingRect(const R: TRect;
  const WorkArea: Boolean): TRect;
function CubxGetRectOfMonitorContainingPoint(const P: TPoint;
  const WorkArea: Boolean): TRect;
function CubxGetMessagePosAsPoint: TPoint;
function CubxAddToList(var List: TList; Item: TObject): Boolean;
function CubxRemoveFromList(List: TList; Item: TObject): Boolean;
function CubxCreateMonoBitmap(const AWidth, AHeight: Integer;
  const ABits: array of Byte): HBITMAP;
function CubxIsWindowsXP: Boolean;
function CubxCallTrackMouseEvent(Wnd: HWND; Flags: DWORD): Boolean;
function CubxFindControl(Parent: TWinControl; Child: TControl): Integer;
```
