# CubxSkins

Skin engine: skin manager, skin options model, skin switcher, themed painting and helper routines.

**Source:** `source/CubxSkins.pas`  
**Uses (interface):** Windows, Classes, IniFiles, SysUtils, Types, Graphics, Controls, ImgList, Themes, CubxCommon

**Public types/classes declared:** `TCubxGlyphPattern`, `TCubxColorTextType`, `TCubxSkinComponentsType`, `TCubxSkinOptionEntry`, `TCubxSkinOptionCategory`, `TCubxSkinOptions`, `TCubxSkinOptionsClass`, `TCubxSkinComponentsIdentEntry`, `TCubxSkinsListEntry`, `TCubxSkinsList`, `TCubxSkinManager`, `TCubxSkinSwitcher`

**Unit routines:** `CubxGetRGB`, `CubxRGBToColor`, `CubxLighten`, `CubxBlendColors`, `CubxMixColors`, `CubxColorToHTML`, `CubxColorToString`, `CubxStringToColor`, `CubxCenterRect`, `CubxCenterRectHoriz`, `CubxCenterRectVert`, `CubxFillRect`, `CubxDrawLine`, `CubxGradientFill`, `CubxGradientFillMirror`, `CubxGradientFillMirrorTop`, `CubxGradientFillGlass`, `CubxGradientFill9Pixels`, `CubxPaintSkinBackground`, `CubxPaintSkinBorders`, `CubxDrawXPGrip`, `CubxDrawGlyphPattern`, `CubxGetScaledVirtualImageListSize`, `CubxDrawVirtualImageList`, `CubxDrawIconShadow`, `CubxDrawRectangle`, `CubxGetTextSize`, `CubxStripAccelChars`, `CubxCreateRotatedFont`, `CubxDrawRotatedText`, `CubxCalcXPText`, `CubxDrawXPText`, `CubxDrawArrow`, `CubxIsWinVistaOrUp`, `CubxIsWin10OrUp`, `CubxPPIScale`, `CubxDPIResizeBitmap`, `CubxThemedGetSystemColor`, `CubxSkinManager`

## Interface declarations

```pascal
uses
  Windows, Classes, IniFiles, SysUtils, Types, Graphics, Controls, ImgList,
  Themes, CubxCommon;

const
  WM_CUBXSKINCHANGE = WM_APP + 2007;
  CubxDefaultBorderSize = 2;

  CubxColorNone = 'None';
  CubxColorDefault = 'Default';

type

  TCubxGlyphPattern = (
    gptClose,
    gptMaximize,
    gptMinimize,
    gptRestore,
    gptToolbarClose,
    gptChevron,
    gptVerticalChevron,
    gptMenuCheckmark,
    gptCheckmark,
    gptMenuRadiomark
  );

  TCubxColorTextType = (
    cttDefault,

    cttHTML,
    cttIdentAndHTML

  );

  TCubxSkinComponentsType = (
    skncDock,
    skncDockablePanel,
    skncDockablePanelTitleBar,
    skncGutter,
    skncMenuBar,
    skncOpenToolbarItem,
    skncPanel,
    skncPopup,
    skncSeparator,
    skncSplitter,
    skncStatusBar,
    skncStatusBarGrip,
    skncTabBackground,
    skncTabToolbar,
    skncToolbar,
    skncToolbarGrip,
    skncWindow,
    skncWindowTitleBar,

    skncMenuBarItem,
    skncMenuItem,
    skncToolbarItem,
    skncButton,
    skncCheckBox,
    skncEditButton,
    skncEditFrame,
    skncHeader,
    skncLabel,
    skncListItem,
    skncProgressBar,
    skncRadioButton,
    skncTab,
    skncTrackBar,
    skncTrackBarButton
  );

  TCubxSkinOptionEntry = class(TPersistent)
  private
    FSkinType: Integer;
    FColor1, FColor2, FColor3, FColor4: TColor;
  protected
    procedure AssignTo(Dest: TPersistent); override;
  public
    constructor Create; virtual;
    procedure Fill(ASkinType: Integer; AColor1, AColor2, AColor3,
      AColor4: TColor);
    procedure ReadFromString(S: string);
    function WriteToString: string;
    function IsEmpty: Boolean;
    function IsEqual(AOptionEntry: TCubxSkinOptionEntry): Boolean;
    procedure Lighten(Amount: Integer);
    procedure Reset;
  published
    property SkinType: Integer read FSkinType write FSkinType;
    property Color1: TColor read FColor1 write FColor1;
    property Color2: TColor read FColor2 write FColor2;
    property Color3: TColor read FColor3 write FColor3;
    property Color4: TColor read FColor4 write FColor4;
  end;

  TCubxSkinOptionCategory = class(TPersistent)
  private
    FBody: TCubxSkinOptionEntry;
    FBorders: TCubxSkinOptionEntry;
    FTextColor: TColor;
  protected
    procedure AssignTo(Dest: TPersistent); override;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    function IsEmpty: Boolean;
    procedure Reset;
    procedure LoadFromIni(MemIni: TMemIniFile; Section, Ident: string);
    procedure SaveToIni(MemIni: TMemIniFile; Section, Ident: string);
  published
    property Body: TCubxSkinOptionEntry read FBody write FBody;
    property Borders: TCubxSkinOptionEntry read FBorders write FBorders;
    property TextColor: TColor read FTextColor write FTextColor;
  end;

  TCubxSkinOptions = class(TPersistent)
  private
    FColorBtnFace: TColor;
    FFloatingWindowBorderSize: Integer;
    FOptions: array [TCubxSkinComponentsType, TCubxSkinStatesType] of
      TCubxSkinOptionCategory;
    FOfficeIcons: Boolean;
    FOfficeMenu: Boolean;
    FOfficeStatusBar: Boolean;
    FSkinAuthor: string;
    FSkinName: string;
    function GetOfficeIcons: Boolean;
    function GetOfficeMenu: Boolean;
    function GetOfficePopup: Boolean;
    function GetOfficeStatusBar: Boolean;
    function GetFloatingWindowBorderSize: Integer;
    procedure SetFloatingWindowBorderSize(const Value: Integer);
  protected
    procedure AssignTo(Dest: TPersistent); override;
    procedure BroadcastChanges;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    procedure CopyOptions(AComponent,
      ToComponent: TCubxSkinComponentsType);
    procedure FillOptions; virtual;
    function Options(Component: TCubxSkinComponentsType;
      State: TCubxSkinStatesType): TCubxSkinOptionCategory; overload;
    function Options(Component: TCubxSkinComponentsType):
      TCubxSkinOptionCategory; overload;
    procedure LoadFromFile(Filename: string);
    procedure LoadFromStrings(L: TStrings); virtual;
    procedure SaveToFile(Filename: string);
    procedure SaveToStrings(L: TStrings); virtual;
    procedure SaveToMemIni(MemIni: TMemIniFile); virtual;
    procedure Reset(ForceResetSkinProperties: Boolean = False);

    procedure GetMenuItemMargins(ACanvas: TCanvas; ImgSize: Integer;
      out MarginsInfo: TCubxMenuItemMarginsInfo; DPI: Integer); virtual;
    function GetState(Enabled, Pushed, HotTrack, Checked: Boolean):
      TCubxSkinStatesType; overload;
    procedure GetState(State: TCubxSkinStatesType; out Enabled,
      Pushed, HotTrack, Checked: Boolean); overload;

    function GetTextColor(AControl: TControl;
      Component: TCubxSkinComponentsType; State: TCubxSkinStatesType):
      TColor; virtual;
    function GetThemedElementDetails(AControl: TControl;
      Component: TCubxSkinComponentsType; Enabled, Pushed, HotTrack,
      Checked, Focused, Defaulted, Grayed: Boolean;
      out Details: TThemedElementDetails): Boolean; overload;
    function GetThemedElementDetails(AControl: TControl;
      Component: TCubxSkinComponentsType; State: TCubxSkinStatesType;
      out Details: TThemedElementDetails): Boolean; overload;
    function GetThemedElementSize(AControl: TControl; ACanvas: TCanvas;
      Details: TThemedElementDetails; DPI: Integer): TSize;

    procedure PaintBackground(ACanvas: TCanvas; ARect: TRect;
      Component: TCubxSkinComponentsType; State: TCubxSkinStatesType;
      Background, Borders: Boolean; Vertical: Boolean = False;
      ForceRectBorders: TAnchors = []); virtual;
    procedure PaintThemedElementBackground(AControl: TControl;
      ACanvas: TCanvas; ARect: TRect; Details: TThemedElementDetails;
      DPI: Integer); overload;
    procedure PaintThemedElementBackground(AControl: TControl;
      ACanvas: TCanvas; ARect: TRect; Component: TCubxSkinComponentsType;
      State: TCubxSkinStatesType; DPI: Integer); overload;
    procedure PaintThemedElementBackground(AControl: TControl;
      ACanvas: TCanvas; ARect: TRect; Component: TCubxSkinComponentsType;
      Enabled, Pushed, HotTrack, Checked, Focused, Defaulted, Grayed:
      Boolean; DPI: Integer); overload;

    procedure PaintMenuCheckMark(AControl: TControl; ACanvas: TCanvas;
      ARect: TRect; Checked, Grayed: Boolean; State: TCubxSkinStatesType;
      DPI: Integer); virtual;
    procedure PaintMenuRadioMark(AControl: TControl; ACanvas: TCanvas;
      ARect: TRect; Checked: Boolean; State: TCubxSkinStatesType;
      DPI: Integer); virtual;
    procedure PaintWindowFrame(ACanvas: TCanvas; ARect: TRect;
      IsActive, DrawBody: Boolean; BorderSize: Integer = 4); virtual;

    property ColorBtnFace: TColor read FColorBtnFace write FColorBtnFace;
    property FloatingWindowBorderSize: Integer
      read GetFloatingWindowBorderSize write SetFloatingWindowBorderSize;
    property OfficeIcons: Boolean read GetOfficeIcons write FOfficeIcons;
    property OfficeMenu: Boolean read GetOfficeMenu write FOfficeMenu;
    property OfficePopup: Boolean read GetOfficePopup;
    property OfficeStatusBar: Boolean read GetOfficeStatusBar
      write FOfficeStatusBar;
    property SkinAuthor: string read FSkinAuthor write FSkinAuthor;
    property SkinName: string read FSkinName write FSkinName;
  end;

  TCubxSkinOptionsClass = class of TCubxSkinOptions;

  TCubxSkinComponentsIdentEntry = record
    Name: string;
    States: TCubxSkinStatesSet;
  end;

const

  CubxSkinMultiStateComponents: set of TCubxSkinComponentsType =
    [skncMenuBarItem..High(TCubxSkinComponentsType)];

  CCubxSkinAllStates: TCubxSkinStatesSet =
    [Low(TCubxSkinStatesType)..High(TCubxSkinStatesType)];

  CCubxSkinComponents: array [TCubxSkinComponentsType] of
    TCubxSkinComponentsIdentEntry = (

    (Name: 'Dock';                  States: [sknsNormal]),
    (Name: 'DockablePanel';         States: [sknsNormal]),
    (Name: 'DockablePanelTitleBar'; States: [sknsNormal]),
    (Name: 'Gutter';                States: [sknsNormal]),
    (Name: 'MenuBar';               States: [sknsNormal]),
    (Name: 'OpenToolbarItem';       States: [sknsNormal]),
    (Name: 'Panel';                 States: [sknsNormal]),
    (Name: 'Popup';                 States: [sknsNormal]),
    (Name: 'Separator';             States: [sknsNormal]),
    (Name: 'Splitter';              States: [sknsNormal]),
    (Name: 'StatusBar';             States: [sknsNormal]),
    (Name: 'StatusBarGrip';         States: [sknsNormal]),
    (Name: 'TabBackground';         States: [sknsNormal]),
    (Name: 'TabToolbar';            States: [sknsNormal]),
    (Name: 'Toolbar';               States: [sknsNormal]),
    (Name: 'ToolbarGrip';           States: [sknsNormal]),
    (Name: 'Window';                States: [sknsNormal]),
    (Name: 'WindowTitleBar';        States: [sknsNormal]),

    (Name: 'MenuBarItem';           States: [sknsNormal..
                                             sknsCheckedAndHotTrack]),
    (Name: 'MenuItem';              States: [sknsNormal..
                                             sknsCheckedAndHotTrack]),
    (Name: 'ToolbarItem';           States: [sknsNormal..
                                             sknsCheckedAndHotTrack]),
    (Name: 'Button';                States: [sknsNormal..
                                             sknsCheckedAndHotTrack]),
    (Name: 'CheckBox';              States: [sknsNormal..
                                             sknsCheckedAndHotTrack]),
    (Name: 'EditButton';            States: [sknsNormal..
                                             sknsCheckedAndHotTrack]),
    (Name: 'EditFrame';             States: [sknsNormal, sknsDisabled,
                                             sknsHotTrack]),
    (Name: 'Header';                States: [sknsNormal, sknsDisabled,
                                             sknsHotTrack, sknsPushed]),
    (Name: 'Label';                 States: [sknsNormal, sknsDisabled]),
    (Name: 'ListItem';              States: [sknsNormal..
                                             sknsCheckedAndHotTrack]),
    (Name: 'ProgressBar';           States: [sknsNormal, sknsHotTrack]),
    (Name: 'RadioButton';           States: [sknsNormal..
                                             sknsCheckedAndHotTrack]),
    (Name: 'Tab';                   States: [sknsNormal..
                                             sknsCheckedAndHotTrack]),
    (Name: 'TrackBar';              States: [sknsNormal, sknsHotTrack]),
    (Name: 'TrackBarButton';        States: [sknsNormal, sknsPushed])
  );

  CubxSkinStatesString: array [TCubxSkinStatesType] of string =
    ('Normal', 'Disabled', 'HotTrack', 'Pushed', 'Checked',
    'CheckedAndHotTrack');
  CubxSkinDisplayStatesString: array [TCubxSkinStatesType] of string =
    ('Normal', 'Disabled', 'Hot', 'Pushed', 'Checked',
    'Checked && Hot');

type

  TCubxSkinsListEntry = class
  public
    Name: string;
    SkinClass: TCubxSkinOptionsClass;
    SkinStrings: TStringList;
    destructor Destroy; override;
  end;

  TCubxSkinsList = class(TList)
  public
    function Add(AEntry: TCubxSkinsListEntry): Integer; overload;
    function ContainsKey(const ASkinName: string): Boolean;
    function TryGetValue(const ASkinName: string;
      out AEntry: TCubxSkinsListEntry): Boolean;
    destructor Destroy; override;
  end;

  TCubxSkinManager = class
  private
    FCurrentSkin: TCubxSkinOptions;
    FNotifies: TList;
    FSkinsList: TCubxSkinsList;
    FOnSkinChange: TNotifyEvent;
    procedure Broadcast;
    function GetCurrentSkinName: string;
  public
    constructor Create; virtual;
    destructor Destroy; override;

    function GetSkinType(AControl: TControl): TCubxSkinType;
    procedure GetSkinsAndDelphiStyles(SkinsAndStyles: TStrings;
      OnlySkins: Boolean = False);
    function IsDefaultSkin: Boolean;

    procedure AddSkinNotification(AObject: TObject);
    procedure RemoveSkinNotification(AObject: TObject);
    procedure BroadcastSkinNotification;

    procedure LoadFromFile(Filename: string);
    procedure SaveToFile(Filename: string);

    procedure AddSkin(SkinName: string;
      SkinClass: TCubxSkinOptionsClass); overload;
    procedure AddSkin(SkinOptions: TStrings); overload;
    function AddSkinFromFile(Filename: string): string;
    procedure SetToDefaultSkin;
    procedure SetSkin(SkinName: string);

    property CurrentSkin: TCubxSkinOptions read FCurrentSkin;
    property CurrentSkinName: string read GetCurrentSkinName;
    property SkinsList: TCubxSkinsList read FSkinsList;
    property OnSkinChange: TNotifyEvent read FOnSkinChange write FOnSkinChange;
  end;

  TCubxSkinSwitcher = class(TComponent)
  private
    FOnSkinChange: TNotifyEvent;
    function GetSkin: string;
    procedure SetSkin(const Value: string);
    procedure WMSkinChange(var Message: TMessage);
      message WM_CUBXSKINCHANGE;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Skin: string read GetSkin write SetSkin;
    property OnSkinChange: TNotifyEvent read FOnSkinChange write FOnSkinChange;
  end;

procedure CubxGetRGB(Color: TColor; out R, G, B: Integer);
function CubxRGBToColor(R, G, B: Integer): TColor;
function CubxLighten(Color: TColor; Amount: Integer): TColor;
function CubxBlendColors(TargetColor, BaseColor: TColor; Percent: Integer): TColor;
function CubxMixColors(TargetColor, BaseColor: TColor; Amount: Byte): TColor;
function CubxColorToHTML(const Color: TColor): string;
function CubxColorToString(const Color: TColor;
  TextType: TCubxColorTextType = cttDefault): string;
function CubxStringToColor(S: string; out Color: TColor): Boolean;

function CubxCenterRect(Parent: TRect; ChildWidth, ChildHeight: Integer): TRect; overload;
function CubxCenterRect(Parent, Child: TRect): TRect; overload;
function CubxCenterRectHoriz(Parent: TRect; ChildWidth: Integer): TRect;
function CubxCenterRectVert(Parent: TRect; ChildHeight: Integer): TRect;
procedure CubxFillRect(ACanvas: TCanvas; const ARect: TRect; BrushColor: TColor;
  PenColor: TColor = clNone);
procedure CubxDrawLine(ACanvas: TCanvas; X1, Y1, X2, Y2: Integer; Color: TColor);
procedure CubxGradientFill(ACanvas: TCanvas; const ARect: TRect;
  const C1, C2: TColor; const Vertical: Boolean);
procedure CubxGradientFillMirror(ACanvas: TCanvas; const ARect: TRect;
  const C1, C2, C3, C4: TColor; const Vertical: Boolean);
procedure CubxGradientFillMirrorTop(ACanvas: TCanvas; const ARect: TRect;
  const C1, C2, C3, C4: TColor; const Vertical: Boolean);
procedure CubxGradientFillGlass(ACanvas: TCanvas; const ARect: TRect;
  const C1, C2, C3, C4: TColor; const Vertical: Boolean);
procedure CubxGradientFill9Pixels(ACanvas: TCanvas; const ARect: TRect;
  const C1, C2, C3, C4: TColor; const Vertical: Boolean);

procedure CubxPaintSkinBackground(ACanvas: TCanvas; ARect: TRect;
  SkinOption: TCubxSkinOptionCategory; Vertical: Boolean);
procedure CubxPaintSkinBorders(ACanvas: TCanvas; ARect: TRect;
  SkinOption: TCubxSkinOptionCategory; ForceRectBorders: TAnchors = []);
procedure CubxDrawXPGrip(ACanvas: TCanvas; ARect: TRect; LoC, HiC: TColor;
  DPI: Integer);
procedure CubxDrawGlyphPattern(ACanvas: TCanvas; ARect: TRect;
  Pattern: TCubxGlyphPattern; PatternColor: TColor; DPI: Integer);

function CubxGetScaledVirtualImageListSize(C: TControl;
  IL: TCustomImageList): TSize;
procedure CubxDrawVirtualImageList(ACanvas: TCanvas; const ARect: TRect;
  ImageList: TCustomImageList; ImageIndex: Integer; Enabled: Boolean);
procedure CubxDrawIconShadow(ACanvas: TCanvas; const ARect: TRect;
  ImageList: TCustomImageList; ImageIndex: Integer);

procedure CubxDrawRectangle(ACanvas: TCanvas; ARect: TRect;
  CornerSize: Integer; ColorL, ColorT, ColorR, ColorB,
  InternalColorL, InternalColorT, InternalColorR, InternalColorB: TColor;
  ForceRectBorders: TAnchors = []); overload;
procedure CubxDrawRectangle(ACanvas: TCanvas; ARect: TRect;
  CornerSize: Integer; ColorTL, ColorBR, ColorTLInternal,
  ColorBRInternal: TColor; ForceRectBorders: TAnchors = []); overload;

function CubxGetTextSize(DC: HDC; S: string; NoPrefix: Boolean): TSize;
function CubxStripAccelChars(S: string): string;
function CubxCreateRotatedFont(DC: HDC; Orientation: Integer = 2700): HFONT;
function CubxDrawRotatedText(const DC: HDC; AText: string; var ARect: TRect;
  const AFormat: Cardinal;
  RotationAngle: TCubxTextRotationAngle = tra270): Integer;
function CubxCalcXPText(ACanvas: TCanvas; ARect: TRect; Caption: string;
  CaptionAlignment: TAlignment; Flags: Cardinal; GlyphSize,
  RightGlyphSize: TSize; Layout: TCubxGlyphLayout; PushedCaption: Boolean;
  DPI: Integer; out ACaptionRect, AGlyphRect, ARightGlyphRect: TRect;
  RotationAngle: TCubxTextRotationAngle = tra0): Integer; overload;
function CubxCalcXPText(ACanvas: TCanvas; ARect: TRect; Caption: string;
  CaptionAlignment: TAlignment; Flags: Cardinal; GlyphSize: TSize;
  Layout: TCubxGlyphLayout; PushedCaption: Boolean; DPI: Integer;
  out ACaptionRect, AGlyphRect: TRect;
  RotationAngle: TCubxTextRotationAngle = tra0): Integer; overload;
function CubxDrawXPText(ACanvas: TCanvas; Caption: string; var ARect: TRect;
  Flags: Cardinal; CaptionGlow: TCubxGlowDirection = gldNone;
  CaptionGlowColor: TColor = clYellow;
  RotationAngle: TCubxTextRotationAngle = tra0): Integer;
procedure CubxDrawArrow(ACanvas: TCanvas; X, Y: Integer; AColor: TColor;
  Vertical, Reverse: Boolean; Size: Integer);

function CubxIsWinVistaOrUp: Boolean;
function CubxIsWin10OrUp: Boolean;
function CubxPPIScale(Value, DPI: Integer): Integer;
procedure CubxDPIResizeBitmap(Bitmap: TBitmap; const NewWidth, NewHeight, DPI: Integer);

function CubxThemedGetSystemColor(Color: TColor): TColor;

function CubxSkinManager: TCubxSkinManager;
```
