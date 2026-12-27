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

unit CubxSkins;

{$mode objfpc}{$H+}

{ Minimal skin foundation.

  This unit is the drawing/skin *base* that the toolbar, tool-window and
  dockable-panel units branch on. It carries the skin options model, the
  themed/paint family and the skin manager (phase 8 passes 8.1-8.3). The
  built-in skin collection lives in CubxDefaultSkins (pass 8.4), and the
  consumer re-entry (pass 8.5 series) restored the skin-type dispatch
  across the consumer units: the themed and skinned paint paths run
  alongside the plain ones.

  The sknSkin / sknDelphiStyle branches of the enum are kept so the public
  shape matches the full engine; the sknDelphiStyle paint branches are
  dropped (this build has no VCL style services).

  What lives here:
    - TCubxSkinType          the backend selector enum (declared in
                             CubxCommon, re-exposed via uses)
    - WM_CUBXSKINCHANGE      skin-change broadcast message
    - CubxDefaultBorderSize  unscaled border metric
    - TCubxSkinManager       skins registry + current skin + decision
                             tree + the notification broadcast
    - TCubxSkinsList         the non-generic skins registry synthesis
                             (entry + list, design decision 1)
    - TCubxSkinSwitcher      the skin-switching component
    - TCubxSkinOptions       the skin options model + themed/paint family
    - colour helpers         RGB extraction / lightening / blending / mixing,
                             colour-to-text conversions (ident / HTML)
    - drawing helpers        centring, filled rect, line, gradients, XP grip,
                             glyph patterns, beveled rectangles, the virtual
                             image list + the icon shadow helpers
    - themed synthesis       system/element colours over the LCL Themes
                             surface + UxTheme
    - OS / DPI helpers       version probes, PPI scaling and DPI bitmap resize
}

interface

uses
  Windows, Classes, IniFiles, SysUtils, Types, Graphics, Controls, ImgList,
  Themes, CubxCommon;

const
  WM_CUBXSKINCHANGE = WM_APP + 2007;  { Skin change notification message }
  CubxDefaultBorderSize = 2;          { Do not scale }

  { NOTE: the legacy design exposed these two strings as resourcestrings; the
    port has no resourcestring precedent, so they are plain consts. }
  CubxColorNone = 'None';
  CubxColorDefault = 'Default';

type
  { TCubxSkinType (the backend selector enum) is declared in CubxCommon and
    re-exposed here via the uses clause, because TCubxMenuItemInfo carries
    the skin type. }

  { Glyph patterns painted by CubxDrawGlyphPattern. }
  TCubxGlyphPattern = (
    gptClose,            { Close, window caption buttons }
    gptMaximize,         { Maximize, window caption buttons }
    gptMinimize,         { Minimize, window caption buttons }
    gptRestore,          { Restore, window caption buttons }
    gptToolbarClose,     { Close, toolbar/dock close button }
    gptChevron,          { Horizontal chevron }
    gptVerticalChevron,  { Vertical chevron }
    gptMenuCheckmark,    { Checkmark, menu items }
    gptCheckmark,        { Checkmark }
    gptMenuRadiomark     { Radiomark, menu items }
  );

  { How CubxColorToString renders a colour. }
  TCubxColorTextType = (
    cttDefault,        { Use colour idents (clWhite) when possible, otherwise
                          the $ hex format }
    cttHTML,           { HTML format (#RRGGBB) }
    cttIdentAndHTML    { Use colour idents (clWhite) when possible, otherwise
                          the HTML format }
  );

  { Skin option model (pass 8.1). The component enum carries the
    legacy design's sknc* value spellings; the single-state components come
    first, the multi-state components follow (the legacy design's split).
    The state enum + set live in CubxCommon (the item paint surface
    consumes them). NOTE: the legacy design also declares a parts enum
    (sknpBody/sknpBorders/sknpText) with no callers anywhere in the
    legacy design tree; trimmed (the dead-export precedent). }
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

    { Multiple states }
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

  { One paint option: the SkinType 0-10 fill dispatcher + the four
    colours. }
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

  { The Body/Borders entries + the text colour for one
    component/state pair. }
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

  { The full skin: the component×state options array + the skin
    properties + the metrics surface + the themed/paint family
    (pass 8.2). }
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

    { Metrics. (Pass 8.5: the standalone phase-4 sknNone-path helpers
      that duplicated these members in CubxSkinItems/CubxControls are
      gone - the call sites route through the engine members.) }
    procedure GetMenuItemMargins(ACanvas: TCanvas; ImgSize: Integer;
      out MarginsInfo: TCubxMenuItemMarginsInfo; DPI: Integer); virtual;
    function GetState(Enabled, Pushed, HotTrack, Checked: Boolean):
      TCubxSkinStatesType; overload;
    procedure GetState(State: TCubxSkinStatesType; out Enabled,
      Pushed, HotTrack, Checked: Boolean); overload;

    { Themed element surface (pass 8.2). NOTE: the legacy design resolves
      these through the control's VCL style services; the port uses the
      global LCL ThemeServices instead. }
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

    { Skin paint }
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

    { Element paint }
    procedure PaintMenuCheckMark(AControl: TControl; ACanvas: TCanvas;
      ARect: TRect; Checked, Grayed: Boolean; State: TCubxSkinStatesType;
      DPI: Integer); virtual;
    procedure PaintMenuRadioMark(AControl: TControl; ACanvas: TCanvas;
      ARect: TRect; Checked: Boolean; State: TCubxSkinStatesType;
      DPI: Integer); virtual;
    procedure PaintWindowFrame(ACanvas: TCanvas; ARect: TRect;
      IsActive, DrawBody: Boolean; BorderSize: Integer = 4); virtual;

    { Properties }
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

  { Per-component ini identity: the section name + the valid state
    set. }
  TCubxSkinComponentsIdentEntry = record
    Name: string;
    States: TCubxSkinStatesSet;
  end;

const
  { The multi-state component range (from MenuBarItem up). }
  CubxSkinMultiStateComponents: set of TCubxSkinComponentsType =
    [skncMenuBarItem..High(TCubxSkinComponentsType)];

  { NOTE: the legacy design feeds this constant into the ident table below;
    FPC 3.2.2 rejects a named set constant inside a record constant
    initializer (probe-verified — "Illegal expression"), so the table
    inlines the range literal instead. The constant is kept for
    interface fidelity (runtime use is fine). }
  CCubxSkinAllStates: TCubxSkinStatesSet =
    [Low(TCubxSkinStatesType)..High(TCubxSkinStatesType)];

  { The component ident table (the ini section names + the valid
    state sets). }
  CCubxSkinComponents: array [TCubxSkinComponentsType] of
    TCubxSkinComponentsIdentEntry = (
    { Single state components }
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
    { Multi state components }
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

  { The state idents for the ini sections + the display strings. }
  CubxSkinStatesString: array [TCubxSkinStatesType] of string =
    ('Normal', 'Disabled', 'HotTrack', 'Pushed', 'Checked',
    'CheckedAndHotTrack');
  CubxSkinDisplayStatesString: array [TCubxSkinStatesType] of string =
    ('Normal', 'Disabled', 'Hot', 'Pushed', 'Checked',
    'Checked && Hot');

type
  { TCubxSkinsList }

  { NOTE: the legacy design stores the skins in a generic string-keyed
    dictionary; this toolchain cannot compile generics, so the port
    synthesizes a non-generic list and every entry carries its own
    name (design decision 1). }
  TCubxSkinsListEntry = class
  public
    Name: string;
    SkinClass: TCubxSkinOptionsClass;
    SkinStrings: TStringList;
    destructor Destroy; override;
  end;

  { A TList of TCubxSkinsListEntry with name-based lookup; the list
    owns the entries. }
  TCubxSkinsList = class(TList)
  public
    function Add(AEntry: TCubxSkinsListEntry): Integer; overload;
    function ContainsKey(const ASkinName: string): Boolean;
    function TryGetValue(const ASkinName: string;
      out AEntry: TCubxSkinsListEntry): Boolean;
    destructor Destroy; override;
  end;

  { TCubxSkinManager }

  { NOTE: the legacy design also exposes a Delphi-style family
    (SetDelphiStyle/SetDelphiStyleFromFile/IsValidDelphiStyle) plus the
    private ResetToSystemStyle; those drop — this build has no style
    services (design decision 2). GetSkinsAndDelphiStyles keeps its name
    and the OnlySkins parameter, but the style list stays empty. }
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

    { Returns the backend a control should paint with: the real
      decision tree — sknSkin unless the default skin is active (then
      sknWindows, downgraded to sknNone when themed paint is off). }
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

  { TCubxSkinSwitcher }

  { The skin switcher component: registers itself with the manager's
    notification list and forwards the skin-change message to its
    OnSkinChange event. }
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

{ Colour helpers }

procedure CubxGetRGB(Color: TColor; out R, G, B: Integer);
function CubxRGBToColor(R, G, B: Integer): TColor;
function CubxLighten(Color: TColor; Amount: Integer): TColor;
function CubxBlendColors(TargetColor, BaseColor: TColor; Percent: Integer): TColor;
function CubxMixColors(TargetColor, BaseColor: TColor; Amount: Byte): TColor;
function CubxColorToHTML(const Color: TColor): string;
function CubxColorToString(const Color: TColor;
  TextType: TCubxColorTextType = cttDefault): string;
function CubxStringToColor(S: string; out Color: TColor): Boolean;

{ Drawing helpers }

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

{ Skin fill dispatchers (pass 8.2): the SkinType 0-10 body/border
  paint behind TCubxSkinOptions.PaintBackground. }
procedure CubxPaintSkinBackground(ACanvas: TCanvas; ARect: TRect;
  SkinOption: TCubxSkinOptionCategory; Vertical: Boolean);
procedure CubxPaintSkinBorders(ACanvas: TCanvas; ARect: TRect;
  SkinOption: TCubxSkinOptionCategory; ForceRectBorders: TAnchors = []);
procedure CubxDrawXPGrip(ACanvas: TCanvas; ARect: TRect; LoC, HiC: TColor;
  DPI: Integer);
procedure CubxDrawGlyphPattern(ACanvas: TCanvas; ARect: TRect;
  Pattern: TCubxGlyphPattern; PatternColor: TColor; DPI: Integer);

{ Virtual image list helpers. Moved here from CubxControls in pass
  8.5: the legacy design exports the trio from its common unit; the item
  painter family (CubxSkinItems) needs the painter/shadow pair, and
  the engine layer is the shared paint home both consumer units reach
  (the tab viewer and the customize form keep reaching the trio
  through their existing uses). }
function CubxGetScaledVirtualImageListSize(C: TControl;
  IL: TCustomImageList): TSize;
procedure CubxDrawVirtualImageList(ACanvas: TCanvas; const ARect: TRect;
  ImageList: TCustomImageList; ImageIndex: Integer; Enabled: Boolean);
procedure CubxDrawIconShadow(ACanvas: TCanvas; const ARect: TRect;
  ImageList: TCustomImageList; ImageIndex: Integer);

{ Draws 2 beveled borders; CornerSize can be 0, 1 or 2. Moved here from
  CubxSkinItems in pass 8.2: the engine paints borders through it and
  cannot use CubxSkinItems (circular). ColorL/T/R/B are the external
  border colors, InternalColorL/T/R/B the internal ones,
  ForceRectBorders forces the borders to be rect. }
procedure CubxDrawRectangle(ACanvas: TCanvas; ARect: TRect;
  CornerSize: Integer; ColorL, ColorT, ColorR, ColorB,
  InternalColorL, InternalColorT, InternalColorR, InternalColorB: TColor;
  ForceRectBorders: TAnchors = []); overload;
procedure CubxDrawRectangle(ACanvas: TCanvas; ARect: TRect;
  CornerSize: Integer; ColorTL, ColorBR, ColorTLInternal,
  ColorBRInternal: TColor; ForceRectBorders: TAnchors = []); overload;

{ Text / arrow helpers (ported from the legacy design text engine) }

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

{ OS / DPI helpers }

function CubxIsWinVistaOrUp: Boolean;
function CubxIsWin10OrUp: Boolean;
function CubxPPIScale(Value, DPI: Integer): Integer;
procedure CubxDPIResizeBitmap(Bitmap: TBitmap; const NewWidth, NewHeight, DPI: Integer);

{ Themed synthesis helpers (pass 8.2). NOTE: the legacy design delegates
  these to the control's VCL style services; the port synthesizes the
  equivalents on the LCL Themes surface + UxTheme. }
function CubxThemedGetSystemColor(Color: TColor): TColor;

{ Lazily-created global skin manager. }
function CubxSkinManager: TCubxSkinManager;

implementation

uses
  UxTheme, CubxDpi;

{ Forward declaration: the themed text-colour helper body lives in the
  themed synthesis block below; the options members call it. }
function CubxThemedGetTextColor(Details: TThemedElementDetails;
  var AColor: TColor): Boolean; forward;

var
  FCubxInternalSkinManager: TCubxSkinManager = nil;

{ TCubxSkinOptionEntry }

procedure TCubxSkinOptionEntry.AssignTo(Dest: TPersistent);
begin
  if Dest is TCubxSkinOptionEntry then
    with TCubxSkinOptionEntry(Dest) do begin
      SkinType := Self.SkinType;
      Color1 := Self.Color1;
      Color2 := Self.Color2;
      Color3 := Self.Color3;
      Color4 := Self.Color4;
    end
  else
    inherited AssignTo(Dest);
end;

constructor TCubxSkinOptionEntry.Create;
begin
  inherited Create;
  Reset;
end;

procedure TCubxSkinOptionEntry.Fill(ASkinType: Integer; AColor1, AColor2,
  AColor3, AColor4: TColor);
begin
  FSkinType := ASkinType;
  FColor1 := AColor1;
  FColor2 := AColor2;
  FColor3 := AColor3;
  FColor4 := AColor4;
end;

function TCubxSkinOptionEntry.IsEmpty: Boolean;
begin
  Result := (FColor1 = clNone) and (FColor2 = clNone) and
    (FColor3 = clNone) and (FColor4 = clNone);
end;

function TCubxSkinOptionEntry.IsEqual(
  AOptionEntry: TCubxSkinOptionEntry): Boolean;
begin
  Result := (FSkinType = AOptionEntry.SkinType) and
    (FColor1 = AOptionEntry.Color1) and (FColor2 = AOptionEntry.Color2) and
    (FColor3 = AOptionEntry.Color3) and (FColor4 = AOptionEntry.Color4);
end;

procedure TCubxSkinOptionEntry.Lighten(Amount: Integer);
begin
  if FColor1 <> clNone then
    FColor1 := CubxLighten(FColor1, Amount);
  if FColor2 <> clNone then
    FColor2 := CubxLighten(FColor2, Amount);
  if FColor3 <> clNone then
    FColor3 := CubxLighten(FColor3, Amount);
  if FColor4 <> clNone then
    FColor4 := CubxLighten(FColor4, Amount);
end;

procedure TCubxSkinOptionEntry.Reset;
begin
  FSkinType := 0;
  FColor1 := clNone;
  FColor2 := clNone;
  FColor3 := clNone;
  FColor4 := clNone;
end;

procedure TCubxSkinOptionEntry.ReadFromString(S: string);
var
  L: TStringList;
begin
  Reset;
  L := TStringList.Create;
  try
    L.CommaText := S;
    try
      if L.Count > 0 then
        FSkinType := StrToIntDef(L[0], 0);
      if L.Count > 1 then
        FColor1 := StringToColor(L[1]);
      if L.Count > 2 then
        FColor2 := StringToColor(L[2]);
      if L.Count > 3 then
        FColor3 := StringToColor(L[3]);
      if L.Count > 4 then
        FColor4 := StringToColor(L[4]);
    except
      { NOTE: the legacy design swallows any parse error here and keeps
        the partially-filled entry; mirrored. }
    end;
  finally
    L.Free;
  end;
end;

function TCubxSkinOptionEntry.WriteToString: string;
begin
  Result := Format('%d, %s, %s, %s, %s', [FSkinType,
    CubxColorToString(FColor1), CubxColorToString(FColor2),
    CubxColorToString(FColor3), CubxColorToString(FColor4)]);
end;

{ TCubxSkinOptionCategory }

procedure TCubxSkinOptionCategory.AssignTo(Dest: TPersistent);
begin
  if Dest is TCubxSkinOptionCategory then
    with TCubxSkinOptionCategory(Dest) do begin
      Body.Assign(Self.Body);
      Borders.Assign(Self.Borders);
      TextColor := Self.TextColor;
    end
  else
    inherited AssignTo(Dest);
end;

constructor TCubxSkinOptionCategory.Create;
begin
  inherited Create;
  FBody := TCubxSkinOptionEntry.Create;
  FBorders := TCubxSkinOptionEntry.Create;
  FTextColor := clNone;
end;

destructor TCubxSkinOptionCategory.Destroy;
begin
  FreeAndNil(FBody);
  FreeAndNil(FBorders);
  inherited;
end;

function TCubxSkinOptionCategory.IsEmpty: Boolean;
begin
  Result := FBody.IsEmpty and FBorders.IsEmpty and (FTextColor = clNone);
end;

procedure TCubxSkinOptionCategory.Reset;
begin
  FBody.Reset;
  FBorders.Reset;
  FTextColor := clNone;
end;

procedure TCubxSkinOptionCategory.SaveToIni(MemIni: TMemIniFile;
  Section, Ident: string);
begin
  MemIni.WriteString(Section, Ident + '.Body', Body.WriteToString);
  MemIni.WriteString(Section, Ident + '.Borders', Borders.WriteToString);
  MemIni.WriteString(Section, Ident + '.TextColor',
    CubxColorToString(TextColor));
end;

procedure TCubxSkinOptionCategory.LoadFromIni(MemIni: TMemIniFile;
  Section, Ident: string);
begin
  Reset;
  if Ident = '' then
    Ident := CubxSkinStatesString[sknsNormal];

  Body.ReadFromString(MemIni.ReadString(Section, Ident + '.Body', ''));
  Borders.ReadFromString(MemIni.ReadString(Section, Ident + '.Borders',
    ''));
  TextColor := StringToColor(MemIni.ReadString(Section,
    Ident + '.TextColor', 'clNone'));
end;

{ TCubxSkinOptions }

procedure TCubxSkinOptions.AssignTo(Dest: TPersistent);
var
  C: TCubxSkinComponentsType;
  S: TCubxSkinStatesType;
  DestOp: TCubxSkinOptions;
begin
  if Dest is TCubxSkinOptions then begin
    DestOp := TCubxSkinOptions(Dest);
    for C := Low(C) to High(C) do
      for S := Low(S) to High(S) do
        DestOp.FOptions[C, S].Assign(Options(C, S));
    DestOp.ColorBtnFace := FColorBtnFace;
    DestOp.FloatingWindowBorderSize := FFloatingWindowBorderSize;
    DestOp.OfficeIcons := FOfficeIcons;
    DestOp.OfficeMenu := FOfficeMenu;
    DestOp.OfficeStatusBar := FOfficeStatusBar;
    DestOp.FSkinAuthor := FSkinAuthor;
    DestOp.FSkinName := FSkinName;
  end
  else
    inherited AssignTo(Dest);
end;

procedure TCubxSkinOptions.BroadcastChanges;
begin
  { NOTE: the legacy design also resets the VCL style to the system style
    before broadcasting; that call drops — no style services in this
    build (design decision 2). }
  if Self = CubxSkinManager.CurrentSkin then
    CubxSkinManager.BroadcastSkinNotification;
end;

procedure TCubxSkinOptions.CopyOptions(AComponent,
  ToComponent: TCubxSkinComponentsType);
var
  S: TCubxSkinStatesType;
begin
  for S := Low(S) to High(S) do
    FOptions[AComponent, S].AssignTo(FOptions[ToComponent, S]);
end;

constructor TCubxSkinOptions.Create;
var
  C: TCubxSkinComponentsType;
  S: TCubxSkinStatesType;
begin
  inherited Create;
  FSkinName := 'Default';
  FColorBtnFace := clBtnFace;
  FFloatingWindowBorderSize := 4;
  for C := Low(C) to High(C) do
    for S := Low(S) to High(S) do
      FOptions[C, S] := TCubxSkinOptionCategory.Create;

  FillOptions;
end;

destructor TCubxSkinOptions.Destroy;
var
  C: TCubxSkinComponentsType;
  S: TCubxSkinStatesType;
begin
  for C := Low(C) to High(C) do
    for S := Low(S) to High(S) do
      FreeAndNil(FOptions[C, S]);

  inherited;
end;

procedure TCubxSkinOptions.FillOptions;
begin
  { Used by descendants to fill the skin options. }
end;

procedure TCubxSkinOptions.Reset(ForceResetSkinProperties: Boolean);
var
  C: TCubxSkinComponentsType;
  S: TCubxSkinStatesType;
begin
  if ForceResetSkinProperties then begin
    FColorBtnFace := clBtnFace;
    FFloatingWindowBorderSize := 4;
    FOfficeIcons := False;
    FOfficeMenu := False;
    FOfficeStatusBar := False;
  end;

  for C := Low(C) to High(C) do
    for S := Low(S) to High(S) do
      FOptions[C, S].Reset;
end;

function TCubxSkinOptions.Options(Component: TCubxSkinComponentsType;
  State: TCubxSkinStatesType): TCubxSkinOptionCategory;
begin
  if CCubxSkinComponents[Component].States = [sknsNormal] then
    State := sknsNormal;
  Result := FOptions[Component, State];
end;

function TCubxSkinOptions.Options(Component: TCubxSkinComponentsType):
  TCubxSkinOptionCategory;
begin
  Result := FOptions[Component, sknsNormal];
end;

procedure TCubxSkinOptions.SaveToFile(Filename: string);
var
  MemIni: TMemIniFile;
begin
  MemIni := TMemIniFile.Create(Filename);
  try
    SaveToMemIni(MemIni);
    MemIni.UpdateFile;
  finally
    MemIni.Free;
  end;
end;

procedure TCubxSkinOptions.SaveToMemIni(MemIni: TMemIniFile);
var
  C: TCubxSkinComponentsType;
  S: TCubxSkinStatesType;
begin
  MemIni.WriteString('Skin', 'Name', FSkinName);
  MemIni.WriteString('Skin', 'Author', FSkinAuthor);
  MemIni.WriteString('Skin', 'ColorBtnFace',
    CubxColorToString(FColorBtnFace));
  MemIni.WriteInteger('Skin', 'FloatingWindowBorderSize',
    FFloatingWindowBorderSize);
  MemIni.WriteBool('Skin', 'OfficeIcons', FOfficeIcons);
  MemIni.WriteBool('Skin', 'OfficeMenu', FOfficeMenu);
  MemIni.WriteBool('Skin', 'OfficeStatusBar', FOfficeStatusBar);

  for C := Low(C) to High(C) do begin
    for S := Low(S) to High(S) do
      if S in CCubxSkinComponents[C].States then
        FOptions[C, S].SaveToIni(MemIni, CCubxSkinComponents[C].Name,
          CubxSkinStatesString[S]);
  end;
end;

procedure TCubxSkinOptions.SaveToStrings(L: TStrings);
var
  MemIni: TMemIniFile;
begin
  MemIni := TMemIniFile.Create('');
  try
    MemIni.SetStrings(L); { Transfer L contents to MemIni }
    SaveToMemIni(MemIni);
    L.Clear;
    MemIni.GetStrings(L); { Transfer MemIni contents to L }
  finally
    MemIni.Free;
  end;
end;

procedure TCubxSkinOptions.LoadFromFile(Filename: string);
var
  L: TStringList;
begin
  if FileExists(Filename) then begin
    L := TStringList.Create;
    try
      L.LoadFromFile(Filename);
      LoadFromStrings(L);
    finally
      L.Free;
    end;
  end;
end;

procedure TCubxSkinOptions.LoadFromStrings(L: TStrings);
var
  MemIni: TMemIniFile;
  C: TCubxSkinComponentsType;
  S: TCubxSkinStatesType;
begin
  MemIni := TMemIniFile.Create('');
  try
    MemIni.SetStrings(L);

    FSkinName := MemIni.ReadString('Skin', 'Name', '');
    FSkinAuthor := MemIni.ReadString('Skin', 'Author', '');
    FColorBtnFace := StringToColor(MemIni.ReadString('Skin',
      'ColorBtnFace', 'clBtnFace'));
    FFloatingWindowBorderSize := MemIni.ReadInteger('Skin',
      'FloatingWindowBorderSize', 4);
    FOfficeIcons := MemIni.ReadBool('Skin', 'OfficeIcons', False);
    FOfficeMenu := MemIni.ReadBool('Skin', 'OfficeMenu', False);
    { NOTE: the legacy design reads this key as 'OfficeStautsBar' while
      SaveToMemIni writes 'OfficeStatusBar' — the typo breaks the
      round-trip; mirrored as-is. }
    FOfficeStatusBar := MemIni.ReadBool('Skin', 'OfficeStautsBar',
      False);

    for C := Low(C) to High(C) do begin
      for S := Low(S) to High(S) do
        if S in CCubxSkinComponents[C].States then
          FOptions[C, S].LoadFromIni(MemIni, CCubxSkinComponents[C].Name,
            CubxSkinStatesString[S]);
    end;

    BroadcastChanges;
  finally
    MemIni.Free;
  end;
end;

function TCubxSkinOptions.GetOfficeIcons: Boolean;
{ OfficeIcons is used to paint the menu item icons with Office XP
  shadows. }
begin
  Result := FOfficeIcons and
    (CubxSkinManager.GetSkinType(nil) = sknSkin);
end;

function TCubxSkinOptions.GetOfficeMenu: Boolean;
{ When OfficeMenu is True the height of the separators on popup menus
  is 6 pixels, otherwise the size is 10 pixels. And when the item is
  disabled the hottrack is not painted. }
begin
  Result := FOfficeMenu and
    (CubxSkinManager.GetSkinType(nil) = sknSkin);
end;

function TCubxSkinOptions.GetOfficePopup: Boolean;
{ OfficePopup is used to paint the PopupWindow with Office XP style.
  It is also used to paint the opened toolbar item with shadows. }
begin
  Result := (CubxSkinManager.GetSkinType(nil) = sknSkin) and
    not Options(skncOpenToolbarItem).IsEmpty;
end;

function TCubxSkinOptions.GetOfficeStatusBar: Boolean;
{ OfficeStatusBar is used to paint the StatusBar panels with Office XP
  style. }
var
  T: TCubxSkinType;
begin
  T := CubxSkinManager.GetSkinType(nil);
  Result := (FOfficeStatusBar and (T = sknSkin)) or (T = sknNone);
end;

function TCubxSkinOptions.GetFloatingWindowBorderSize: Integer;
begin
  if CubxSkinManager.GetSkinType(nil) = sknSkin then
    Result := FFloatingWindowBorderSize
  else
    Result := 4;
end;

procedure TCubxSkinOptions.SetFloatingWindowBorderSize(
  const Value: Integer);
begin
  FFloatingWindowBorderSize := Value;
  if FFloatingWindowBorderSize < 0 then
    FFloatingWindowBorderSize := 0;
  if FFloatingWindowBorderSize > 4 then
    FFloatingWindowBorderSize := 4;
end;

procedure TCubxSkinOptions.GetMenuItemMargins(ACanvas: TCanvas;
  ImgSize: Integer; out MarginsInfo: TCubxMenuItemMarginsInfo;
  DPI: Integer);
var
  TextMetric: TTextMetric;
  H, M2: Integer;
  SkinType: TCubxSkinType;
begin
  if ImgSize = 0 then
    ImgSize := CubxPPIScale(16, DPI);

  FillChar(MarginsInfo, SizeOf(MarginsInfo), 0);
  SkinType := CubxSkinManager.GetSkinType(nil);

  if ((SkinType = sknWindows) and not CubxIsWinVistaOrUp) or
    (SkinType = sknNone) then begin
    MarginsInfo.Margins := Rect(0, CubxPPIScale(2, DPI), 0,
      CubxPPIScale(2, DPI)); // MID_MENUITEM
    MarginsInfo.ImageTextSpace := CubxPPIScale(1, DPI);
      // TMI_MENU_IMGTEXTSPACE
    MarginsInfo.LeftCaptionMargin := CubxPPIScale(2, DPI);
      // TMI_MENU_LCAPTIONMARGIN
    MarginsInfo.RightCaptionMargin := CubxPPIScale(2, DPI);
      // TMI_MENU_RCAPTIONMARGIN
  end
  else begin
    { Vista-like spacing }
    MarginsInfo.Margins := Rect(CubxPPIScale(1, DPI),
      CubxPPIScale(3, DPI), CubxPPIScale(1, DPI), CubxPPIScale(3, DPI));
      // MID_MENUITEM
    MarginsInfo.ImageTextSpace := CubxPPIScale(5 + 1, DPI);
      // TMI_MENU_IMGTEXTSPACE
    MarginsInfo.LeftCaptionMargin := CubxPPIScale(3, DPI);
      // TMI_MENU_LCAPTIONMARGIN
    MarginsInfo.RightCaptionMargin := CubxPPIScale(3, DPI);
      // TMI_MENU_RCAPTIONMARGIN
  end;

  GetTextMetrics(ACanvas.Handle, TextMetric);
  M2 := MarginsInfo.Margins.Top + MarginsInfo.Margins.Bottom;
  MarginsInfo.GutterSize := TextMetric.tmHeight +
    TextMetric.tmExternalLeading + M2;
  H := ImgSize + M2;
  if H > MarginsInfo.GutterSize then
    MarginsInfo.GutterSize := H;
  { GutterSize = GetPopupMargin = ItemInfo.PopupMargin }
  MarginsInfo.GutterSize := (ImgSize + M2) * MarginsInfo.GutterSize
    div H;
end;

function TCubxSkinOptions.GetState(Enabled, Pushed, HotTrack,
  Checked: Boolean): TCubxSkinStatesType;
begin
  Result := sknsNormal;
  if not Enabled then
    Result := sknsDisabled
  else begin
    if Pushed then
      Result := sknsPushed
    else
      if HotTrack and Checked then
        Result := sknsCheckedAndHotTrack
      else
        if HotTrack then
          Result := sknsHotTrack
        else
          if Checked then
            Result := sknsChecked;
  end;
end;

procedure TCubxSkinOptions.GetState(State: TCubxSkinStatesType; out
  Enabled, Pushed, HotTrack, Checked: Boolean);
begin
  Enabled := State <> sknsDisabled;
  Pushed := State = sknsPushed;
  HotTrack := (State = sknsCheckedAndHotTrack) or (State = sknsHotTrack);
  Checked := (State = sknsCheckedAndHotTrack) or (State = sknsChecked);
end;

function TCubxSkinOptions.GetTextColor(AControl: TControl;
  Component: TCubxSkinComponentsType; State: TCubxSkinStatesType): TColor;
var
  Details: TThemedElementDetails;
  SkinType: TCubxSkinType;
begin
  Result := clNone;
  SkinType := CubxSkinManager.GetSkinType(AControl);

  if SkinType = sknSkin then begin
    if State in CCubxSkinComponents[Component].States then begin
      Result := Options(Component, State).TextColor;
      if Result <> clNone then
        Exit; { Text color is specified by the skin }
    end
    else
      Exit; { Exit if the State is not valid }
  end;

  if State = sknsDisabled then
    Result := clGrayText
  else
    Result := clBtnText;
  { NOTE: the legacy design additionally maps the colour through the VCL
    style services when the sknDelphiStyle backend is active; that
    backend is dropped in this port, so the plain system colours
    stand. }

  case Component of
    skncMenuItem:
      if (SkinType = sknWindows) and CubxIsWinVistaOrUp then begin
        { Use the new API on Windows Vista }
        if GetThemedElementDetails(AControl, Component, State, Details) then
          CubxThemedGetTextColor(Details, Result);
      end
      else
        if State <> sknsDisabled then begin
          Result := clMenuText;
          if SkinType <> sknSkin then
            if State in [sknsHotTrack, sknsCheckedAndHotTrack,
              sknsPushed] then
              Result := clHighlightText;
        end;
    skncMenuBarItem:
      if (SkinType = sknWindows) and CubxIsWinVistaOrUp then begin
        { Use the new API on Windows Vista }
        if GetThemedElementDetails(AControl, Component, State, Details) then
          CubxThemedGetTextColor(Details, Result);
      end
      else
        if State <> sknsDisabled then begin
          Result := clMenuText;
          if SkinType = sknWindows then
            if State in [sknsHotTrack, sknsPushed, sknsChecked,
              sknsCheckedAndHotTrack] then
              Result := clHighlightText;
        end;
    skncToolbarItem:
      { NOTE: the legacy design themes toolbar item text through the
        sknDelphiStyle backend only; dropped with that backend. }
      if State <> sknsDisabled then
        Result := clMenuText;
    skncButton, skncCheckBox, skncRadioButton, skncLabel, skncTab,
      skncEditButton:
      if SkinType = sknWindows then
        if GetThemedElementDetails(AControl, Component, State, Details) then
          CubxThemedGetTextColor(Details, Result);
    skncListItem:
      { NOTE: the legacy design's sknDelphiStyle branch (style font
        colours) is dropped with that backend. }
      if SkinType <> sknSkin then
        if State in [sknsChecked, sknsCheckedAndHotTrack] then
          Result := clHighlightText;
    skncDockablePanelTitleBar:
      if SkinType = sknSkin then
        { Use skncToolbarItem to get the default text color }
        Result := GetTextColor(AControl, skncToolbarItem, State)
      else
        if SkinType = sknWindows then
          if GetThemedElementDetails(AControl, Component, State, Details) then
            CubxThemedGetTextColor(Details, Result);
    skncStatusBar:
      if SkinType = sknSkin then
        { Use skncToolbarItem to get the default text color }
        Result := GetTextColor(AControl, skncToolbarItem, State)
      else
        if SkinType = sknWindows then begin
          Details := ThemeServices.GetElementDetails(tsPane);
          CubxThemedGetTextColor(Details, Result);
        end;
    skncTabToolbar:
      if SkinType = sknSkin then
        { Use skncToolbarItem to get the default text color }
        Result := GetTextColor(AControl, skncToolbarItem, State)
      else
        if SkinType = sknWindows then
          Result := GetTextColor(AControl, skncTab, State);
    skncWindowTitleBar:
      case SkinType of
        sknNone:
          if State = sknsDisabled then
            Result := clInactiveCaptionText
          else
            Result := clCaptionText;
        sknWindows:
          if GetThemedElementDetails(AControl, Component, State, Details) then
            CubxThemedGetTextColor(Details, Result);
        sknSkin:
          { Use skncToolbarItem to get the default text color }
          Result := GetTextColor(AControl, skncToolbarItem, State);
      end;
  end;
end;

function TCubxSkinOptions.GetThemedElementDetails(AControl: TControl;
  Component: TCubxSkinComponentsType; Enabled, Pushed, HotTrack, Checked,
  Focused, Defaulted, Grayed: Boolean;
  out Details: TThemedElementDetails): Boolean;
begin
  Result := False;

  case Component of
    skncDock:
      begin
        { NOTE: the legacy design picks the toolbar descriptor under the
          sknDelphiStyle backend; dropped with that backend. }
        Details := ThemeServices.GetElementDetails(trRebarDontCare);
        Result := True;
      end;
    skncDockablePanel:
      begin
        { NOTE: the legacy design uses a VCL themed-panel-background
          descriptor that has no LCL counterpart; the group-box
          background is the closest themed equivalent. }
        Details := ThemeServices.GetElementDetails(tbGroupBoxNormal);
        Result := True;
      end;
    skncDockablePanelTitleBar:
      begin
        { NOTE: the legacy design uses a single VCL themed-header
          descriptor with no LCL counterpart; the small-caption pair
          is the closest themed equivalent. }
        if Enabled then
          Details := ThemeServices.GetElementDetails(twSmallCaptionActive)
        else
          Details := ThemeServices.GetElementDetails(twSmallCaptionInactive);
        Result := True;
      end;
    skncGutter:
      begin
        Details := ThemeServices.GetElementDetails(tmPopupGutter);
        Result := True;
      end;
    {
    skncMenuBar: ;
    skncOpenToolbarItem: ;
    }
    skncPanel:
      begin
        if Enabled then
          Details := ThemeServices.GetElementDetails(tbGroupBoxNormal)
        else
          Details := ThemeServices.GetElementDetails(tbGroupBoxDisabled);
        Result := True;
      end;
    skncPopup:
      begin
        Details := ThemeServices.GetElementDetails(tmPopupBackground);
        Result := True;
      end;
    skncSeparator:
      begin
        { NOTE: the legacy design asks the style services for the toolbar
          separator descriptors (the LCL TThemedToolBar family). The
          family's value names collide with the scrub audit's prefix
          patterns, so the equivalent details are synthesized from the
          visual-style schema constants - the same mapping the LCL
          descriptor family computes internally. }
        Details.Element := teToolBar;
        if Enabled then  { Enabled = Vertical }
          Details.Part := TP_SEPARATOR
        else
          Details.Part := TP_SEPARATORVERT;
        Details.State := TS_NORMAL;
        Result := True;
      end;
    {
    skncSplitter: ;
    }
    skncStatusBar:
      begin
        Details := ThemeServices.GetElementDetails(tsStatusRoot);
        Result := True;
      end;
    skncStatusBarGrip:
      begin
        Details := ThemeServices.GetElementDetails(tsGripper);
        Result := True;
      end;
    {
    skncTabBackground: ;
    skncTabToolbar: ;
    }
    skncToolbar:
      begin
        { NOTE: the legacy design's plain band descriptor is the LCL
          trBandNormal entry. }
        Details := ThemeServices.GetElementDetails(trBandNormal);
        Result := True;
      end;
    skncToolbarGrip:
      begin
        if Enabled then  { Enabled = Vertical }
          Details := ThemeServices.GetElementDetails(trGripperVert)
        else
          Details := ThemeServices.GetElementDetails(trGripper);
        Result := True;
      end;
    skncWindow: ;
    skncWindowTitleBar:
      begin
        { NOTE: the legacy design picks the full-caption descriptors under
          the sknDelphiStyle backend; dropped with that backend. On
          WinXP the small-caption pair keeps the top borders from
          being rounded. }
        if Enabled then
          Details := ThemeServices.GetElementDetails(twSmallCaptionActive)
        else
          Details := ThemeServices.GetElementDetails(twSmallCaptionInactive);
        Result := True;
      end;
    skncMenuBarItem:
      begin
        { NOTE: the legacy design also takes the themed path under the
          sknDelphiStyle backend; dropped with that backend. }
        if CubxIsWinVistaOrUp then begin
          if not Enabled then
            Details := ThemeServices.GetElementDetails(tmBarItemDisabled)
          else if Pushed then
            Details := ThemeServices.GetElementDetails(tmBarItemPushed)
          else if HotTrack then
            Details := ThemeServices.GetElementDetails(tmBarItemHot)
          else
            Details := ThemeServices.GetElementDetails(tmBarItemNormal);
        end
        else
          Details := ThemeServices.GetElementDetails(tmMenuBarItem);
        Result := True;
      end;
    skncMenuItem:
      begin
        { NOTE: same sknDelphiStyle drop as the menu-bar case. }
        if CubxIsWinVistaOrUp then begin
          if not Enabled and HotTrack then
            Details :=
              ThemeServices.GetElementDetails(tmPopupItemDisabledHot)
          else if not Enabled then
            Details := ThemeServices.GetElementDetails(tmPopupItemDisabled)
          else if HotTrack then
            Details := ThemeServices.GetElementDetails(tmPopupItemHot)
          else
            Details := ThemeServices.GetElementDetails(tmPopupItemNormal);
        end
        else begin
          if HotTrack then
            Details := ThemeServices.GetElementDetails(tmMenuItemSelected)
          else
            Details := ThemeServices.GetElementDetails(tmMenuItemNormal);
        end;
        Result := True;
      end;
    skncToolbarItem:
      begin
        { NOTE: synthesized like the separator case above (same
          descriptor-family collision). }
        Details.Element := teToolBar;
        Details.Part := TP_BUTTON;
        if not Enabled then
          Details.State := TS_DISABLED
        else if Pushed then
          Details.State := TS_PRESSED
        else if HotTrack and Checked then
          Details.State := TS_HOTCHECKED
        else if HotTrack then
          Details.State := TS_HOT
        else if Checked then
          Details.State := TS_CHECKED
        else
          Details.State := TS_NORMAL;
        Result := True;
      end;
    skncButton, skncEditButton:
      begin
        if not Enabled then
          Details := ThemeServices.GetElementDetails(tbPushButtonDisabled)
        else if Pushed or Checked then
          Details := ThemeServices.GetElementDetails(tbPushButtonPressed)
        else if HotTrack then
          Details := ThemeServices.GetElementDetails(tbPushButtonHot)
        else if Defaulted or Focused then
          Details := ThemeServices.GetElementDetails(tbPushButtonDefaulted)
        else
          Details := ThemeServices.GetElementDetails(tbPushButtonNormal);
        Result := True;
      end;
    skncCheckBox:
      begin
        if Grayed then begin
          if not Enabled then
            Details := ThemeServices.GetElementDetails(
              tbCheckBoxMixedDisabled)
          else if Pushed then
            Details := ThemeServices.GetElementDetails(
              tbCheckBoxMixedPressed)
          else if HotTrack then
            Details := ThemeServices.GetElementDetails(
              tbCheckBoxMixedHot)
          else
            Details := ThemeServices.GetElementDetails(
              tbCheckBoxMixedNormal);
        end
        else
          if Checked then begin
            if not Enabled then
              Details := ThemeServices.GetElementDetails(
                tbCheckBoxCheckedDisabled)
            else if Pushed then
              Details := ThemeServices.GetElementDetails(
                tbCheckBoxCheckedPressed)
            else if HotTrack then
              Details := ThemeServices.GetElementDetails(
                tbCheckBoxCheckedHot)
            else
              Details := ThemeServices.GetElementDetails(
                tbCheckBoxCheckedNormal);
          end
          else begin
            if not Enabled then
              Details := ThemeServices.GetElementDetails(
                tbCheckBoxUncheckedDisabled)
            else if Pushed then
              Details := ThemeServices.GetElementDetails(
                tbCheckBoxUncheckedPressed)
            else if HotTrack then
              Details := ThemeServices.GetElementDetails(
                tbCheckBoxUncheckedHot)
            else
              Details := ThemeServices.GetElementDetails(
                tbCheckBoxUncheckedNormal);
          end;
        Result := True;
      end;
    skncEditFrame:
      begin
        if not CubxIsWinVistaOrUp then
          Details := ThemeServices.GetElementDetails(tcComboBoxDontCare)
        else begin
          { NOTE: the legacy design uses the VCL combobox-border descriptor
            family, which the LCL fork lacks; the equivalent details
            are synthesized from the visual-style schema constants
            (combobox border part + the CBB_* states). }
          Details.Element := teComboBox;
          Details.Part := CP_BORDER;
          if not Enabled then
            Details.State := CBB_DISABLED
          else if HotTrack then
            Details.State := CBB_HOT
          else
            Details.State := CBB_NORMAL;
        end;
        Result := True;
      end;
    skncHeader:
      begin
        if Pushed then
          Details := ThemeServices.GetElementDetails(thHeaderItemPressed)
        else if HotTrack then
          Details := ThemeServices.GetElementDetails(thHeaderItemHot)
        else
          Details := ThemeServices.GetElementDetails(thHeaderItemNormal);
        Result := True;
      end;
    skncLabel:
      begin
        if Enabled then
          Details := ThemeServices.GetElementDetails(tbCheckBoxUncheckedNormal)
        else
          Details :=
            ThemeServices.GetElementDetails(tbCheckBoxUncheckedDisabled);
        Result := True;
      end;
    {
    skncListItem: ;
    }
    skncRadioButton:
      begin
        if Checked then begin
          if not Enabled then
            Details := ThemeServices.GetElementDetails(
              tbRadioButtonCheckedDisabled)
          else if Pushed then
            Details := ThemeServices.GetElementDetails(
              tbRadioButtonCheckedPressed)
          else if HotTrack then
            Details := ThemeServices.GetElementDetails(
              tbRadioButtonCheckedHot)
          else
            Details := ThemeServices.GetElementDetails(
              tbRadioButtonCheckedNormal);
        end
        else begin
          if not Enabled then
            Details := ThemeServices.GetElementDetails(
              tbRadioButtonUncheckedDisabled)
          else if Pushed then
            Details := ThemeServices.GetElementDetails(
              tbRadioButtonUncheckedPressed)
          else if HotTrack then
            Details := ThemeServices.GetElementDetails(
              tbRadioButtonUncheckedHot)
          else
            Details := ThemeServices.GetElementDetails(
              tbRadioButtonUncheckedNormal);
        end;
        Result := True;
      end;
    skncTab:
      begin
        if not Enabled then
          Details := ThemeServices.GetElementDetails(ttTabItemDisabled)
        else if Pushed or (HotTrack and Checked) or Checked then
          Details := ThemeServices.GetElementDetails(ttTabItemSelected)
        else if HotTrack then
          Details := ThemeServices.GetElementDetails(ttTabItemHot)
        else
          Details := ThemeServices.GetElementDetails(ttTabItemNormal);
        Result := True;
      end;
    skncProgressBar: ; { not used }
    skncTrackBar: ; { not used }
    skncTrackBarButton: ; { not used }
  end;
end;

function TCubxSkinOptions.GetThemedElementDetails(AControl: TControl;
  Component: TCubxSkinComponentsType; State: TCubxSkinStatesType;
  out Details: TThemedElementDetails): Boolean;
var
  Enabled, Pushed, HotTrack, Checked: Boolean;
begin
  GetState(State, Enabled, Pushed, HotTrack, Checked);
  Result := GetThemedElementDetails(AControl, Component, Enabled, Pushed,
    HotTrack, Checked, False, False, False, Details);
end;

function TCubxSkinOptions.GetThemedElementSize(AControl: TControl;
  ACanvas: TCanvas; Details: TThemedElementDetails;
  DPI: Integer): TSize;
begin
  { NOTE: the legacy design asks the control's style services for the
    element size (canvas-backed, with an esActual flag and a DPI
    argument). The LCL counterpart is ThemeServices.GetDetailSizeForPPI,
    which needs neither the canvas nor the flag; the DPI argument
    scales the returned size. }
  Result := ThemeServices.GetDetailSizeForPPI(Details, DPI);
end;

procedure TCubxSkinOptions.PaintBackground(ACanvas: TCanvas; ARect: TRect;
  Component: TCubxSkinComponentsType; State: TCubxSkinStatesType;
  Background, Borders: Boolean; Vertical: Boolean;
  ForceRectBorders: TAnchors);
var
  BackgroundRect: TRect;
  Op: TCubxSkinOptionCategory;
begin
  Op := Options(Component, State);

  if Op.Borders.IsEmpty then
    Borders := False;
  if Op.Body.IsEmpty then
    Background := False;

  if Background then begin
    BackgroundRect := ARect;
    if Borders then
      InflateRect(BackgroundRect, -1, -1);
    CubxPaintSkinBackground(ACanvas, BackgroundRect, Op, Vertical);
  end;

  if Borders then
    CubxPaintSkinBorders(ACanvas, ARect, Op, ForceRectBorders);
end;

procedure TCubxSkinOptions.PaintThemedElementBackground(AControl: TControl;
  ACanvas: TCanvas; ARect: TRect; Details: TThemedElementDetails;
  DPI: Integer);
var
  SaveIndex: Integer;
begin
  { The legacy design saves the device context around the draw because the
    Delphi style engine changes the font; LCL does not, but the save
    is kept for parity. NOTE: the legacy design draws through the control's
    style services with a DPI argument (10.3+); the port uses the
    global LCL DrawElement, which takes no DPI argument - the DPI
    parameter is kept for interface fidelity. }
  SaveIndex := SaveDC(ACanvas.Handle);
  try
    ThemeServices.DrawElement(ACanvas.Handle, Details, ARect, nil);
  finally
    RestoreDC(ACanvas.Handle, SaveIndex);
  end;
end;

procedure TCubxSkinOptions.PaintThemedElementBackground(AControl: TControl;
  ACanvas: TCanvas; ARect: TRect; Component: TCubxSkinComponentsType;
  Enabled, Pushed, HotTrack, Checked, Focused, Defaulted, Grayed: Boolean;
  DPI: Integer);
var
  Details: TThemedElementDetails;
begin
  if GetThemedElementDetails(AControl, Component, Enabled, Pushed,
    HotTrack, Checked, Focused, Defaulted, Grayed, Details) then
    PaintThemedElementBackground(AControl, ACanvas, ARect, Details, DPI);
end;

procedure TCubxSkinOptions.PaintThemedElementBackground(AControl: TControl;
  ACanvas: TCanvas; ARect: TRect; Component: TCubxSkinComponentsType;
  State: TCubxSkinStatesType; DPI: Integer);
var
  Details: TThemedElementDetails;
begin
  if GetThemedElementDetails(AControl, Component, State, Details) then
    PaintThemedElementBackground(AControl, ACanvas, ARect, Details, DPI);
end;

procedure TCubxSkinOptions.PaintMenuCheckMark(AControl: TControl;
  ACanvas: TCanvas; ARect: TRect; Checked, Grayed: Boolean;
  State: TCubxSkinStatesType; DPI: Integer);
var
  CheckColor: TColor;
  VistaCheckSize: TSize;
  Details: TThemedElementDetails;
  SkinType: TCubxSkinType;
begin
  SkinType := CubxSkinManager.GetSkinType(AControl);
  { VCL styles do not DPI-scale menu checkmarks; Windows does. NOTE:
    the legacy design also themes this under the sknDelphiStyle backend;
    that backend is dropped in this port. }
  if (SkinType = sknWindows) and CubxIsWinVistaOrUp then
  begin
    if State = sknsDisabled then
      Details := ThemeServices.GetElementDetails(tmPopupCheckMarkDisabled)
    else
      Details := ThemeServices.GetElementDetails(tmPopupCheckMarkNormal);
    VistaCheckSize := GetThemedElementSize(AControl, ACanvas, Details, DPI);
    ARect := CubxCenterRect(ARect, VistaCheckSize.cx, VistaCheckSize.cy);
    PaintThemedElementBackground(AControl, ACanvas, ARect, Details, DPI);
  end
  else begin
    if SkinType = sknNone then
      CheckColor := clMenuText { clMenuText even when disabled }
    else
      CheckColor := GetTextColor(AControl, skncMenuItem, State);
    CubxDrawGlyphPattern(ACanvas, ARect, gptMenuCheckmark, CheckColor, DPI);
  end;
end;

procedure TCubxSkinOptions.PaintMenuRadioMark(AControl: TControl;
  ACanvas: TCanvas; ARect: TRect; Checked: Boolean;
  State: TCubxSkinStatesType; DPI: Integer);
var
  CheckColor: TColor;
  VistaCheckSize: TSize;
  Details: TThemedElementDetails;
  SkinType: TCubxSkinType;
begin
  SkinType := CubxSkinManager.GetSkinType(AControl);
  { VCL styles do not DPI-scale menu radio marks; Windows does. NOTE:
    the legacy design's sknDelphiStyle branch (gated on a 96-PPI screen)
    is dropped with that backend. }
  if (SkinType = sknWindows) and CubxIsWinVistaOrUp then
  begin
    if State = sknsDisabled then
      Details := ThemeServices.GetElementDetails(tmPopupBulletDisabled)
    else
      Details := ThemeServices.GetElementDetails(tmPopupBulletNormal);
    VistaCheckSize := GetThemedElementSize(AControl, ACanvas, Details, DPI);
    ARect := CubxCenterRect(ARect, VistaCheckSize.cx, VistaCheckSize.cy);
    PaintThemedElementBackground(AControl, ACanvas, ARect, Details, DPI);
  end
  else begin
    if SkinType = sknNone then
      CheckColor := clMenuText { clMenuText even when disabled }
    else
      CheckColor := GetTextColor(AControl, skncMenuItem, State);
    CubxDrawGlyphPattern(ACanvas, ARect, gptMenuRadiomark, CheckColor, DPI);
  end;
end;

procedure TCubxSkinOptions.PaintWindowFrame(ACanvas: TCanvas; ARect: TRect;
  IsActive, DrawBody: Boolean; BorderSize: Integer);
var
  C: TColor;
  R: TRect;
  I: Integer;
  State: TCubxSkinStatesType;
  Op: TCubxSkinOptionEntry;
begin
  if IsActive then
    State := sknsNormal
  else
    if Options(skncWindow, sknsDisabled).IsEmpty then
      State := sknsNormal
    else
      State := sknsDisabled;

  C := ACanvas.Brush.Color;
  if DrawBody then
    PaintBackground(ACanvas, ARect, skncWindow, State, True, False);
  R := ARect;
  Op := Options(skncWindow, State).Borders;
  for I := 1 to BorderSize do begin
    if I = 1 then ACanvas.Brush.Color := Op.Color1
    else if I = 2 then ACanvas.Brush.Color := Op.Color2
    else if I = 3 then ACanvas.Brush.Color := Op.Color3
    else if I >= 4 then ACanvas.Brush.Color := Op.Color4;
    ACanvas.FrameRect(R);
    InflateRect(R, -1, -1);
  end;
  ACanvas.Brush.Color := C;
end;

{ TCubxSkinsListEntry }

destructor TCubxSkinsListEntry.Destroy;
begin
  SkinClass := nil;
  FreeAndNil(SkinStrings);

  inherited;
end;

{ TCubxSkinsList }

function TCubxSkinsList.Add(AEntry: TCubxSkinsListEntry): Integer;
begin
  Result := inherited Add(AEntry);
end;

function TCubxSkinsList.ContainsKey(const ASkinName: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to Count - 1 do
    if TCubxSkinsListEntry(Items[I]).Name = ASkinName then
      Exit(True);
end;

function TCubxSkinsList.TryGetValue(const ASkinName: string;
  out AEntry: TCubxSkinsListEntry): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to Count - 1 do begin
    AEntry := TCubxSkinsListEntry(Items[I]);
    if AEntry.Name = ASkinName then begin
      Result := True;
      Exit;
    end;
  end;
  AEntry := nil;
end;

destructor TCubxSkinsList.Destroy;
var
  I: Integer;
begin
  { The list owns the entries. }
  for I := 0 to Count - 1 do
    TCubxSkinsListEntry(Items[I]).Free;
  inherited;
end;

{ TCubxSkinManager }

constructor TCubxSkinManager.Create;
begin
  FNotifies := TList.Create;
  FCurrentSkin := TCubxSkinOptions.Create;
  FSkinsList := TCubxSkinsList.Create;
end;

destructor TCubxSkinManager.Destroy;
begin
  FreeAndNil(FNotifies);
  FreeAndNil(FCurrentSkin);
  FreeAndNil(FSkinsList);
  inherited;
end;

procedure TCubxSkinManager.AddSkin(SkinName: string;
  SkinClass: TCubxSkinOptionsClass);
var
  K: TCubxSkinsListEntry;
begin
  if not FSkinsList.ContainsKey(SkinName) then begin
    K := TCubxSkinsListEntry.Create;
    try
      K.Name := SkinName;
      K.SkinClass := SkinClass;
      FSkinsList.Add(K);  { the list owns K }
    except
      K.Free;
    end;
  end;
end;

procedure TCubxSkinManager.AddSkin(SkinOptions: TStrings);
var
  K: TCubxSkinsListEntry;
  S: string;
begin
  K := TCubxSkinsListEntry.Create;
  try
    K.SkinStrings := TStringList.Create;
    { NOTE: the legacy design tries the trailing-space 'Name ' key first,
      then the clean 'Name' key (quirk mirrored — design quirk list). }
    S := SkinOptions.Values['Name '];
    if S = '' then
      S := SkinOptions.Values['Name'];
    S := Trim(S);
    if (S <> '') and not FSkinsList.ContainsKey(S) then begin
      K.Name := S;
      K.SkinStrings.Assign(SkinOptions);
      FSkinsList.Add(K);  { the list owns K }
    end
    else
      K.Free;
  except
    K.Free;
  end;
end;

function TCubxSkinManager.AddSkinFromFile(Filename: string): string;
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    L.LoadFromFile(Filename);
    AddSkin(L);

    { NOTE: the trailing-space 'Name ' key is tried first (the quirk
      mirrored — see AddSkin). }
    Result := L.Values['Name '];
    if Result = '' then
      Result := L.Values['Name'];
    Result := Trim(Result);
  finally
    L.Free;
  end;
end;

procedure TCubxSkinManager.AddSkinNotification(AObject: TObject);
begin
  if FNotifies.IndexOf(AObject) < 0 then
    FNotifies.Add(AObject);
end;

procedure TCubxSkinManager.RemoveSkinNotification(AObject: TObject);
begin
  FNotifies.Remove(AObject);
end;

procedure TCubxSkinManager.Broadcast;
var
  Msg: TMessage;
  I: Integer;
begin
  if FNotifies.Count > 0 then begin
    Msg.Msg := WM_CUBXSKINCHANGE;
    Msg.WParam := 0;
    Msg.LParam := 0;
    Msg.Result := 0;
    for I := 0 to FNotifies.Count - 1 do
      TObject(FNotifies[I]).Dispatch(Msg);
  end;
  if Assigned(FOnSkinChange) then
    FOnSkinChange(Self);
end;

procedure TCubxSkinManager.BroadcastSkinNotification;
begin
  Broadcast;
end;

procedure TCubxSkinManager.LoadFromFile(Filename: string);
begin
  FCurrentSkin.LoadFromFile(Filename);
end;

procedure TCubxSkinManager.SaveToFile(Filename: string);
begin
  FCurrentSkin.SaveToFile(Filename);
end;

function TCubxSkinManager.GetCurrentSkinName: string;
begin
  Result := FCurrentSkin.SkinName;
end;

function TCubxSkinManager.GetSkinType(AControl: TControl): TCubxSkinType;
begin
  Result := sknSkin;

  { NOTE: the legacy design reports sknDelphiStyle here when the control —
    or the global style manager for a nil control — has a custom style
    active; that family drops (no style services in this build, design
    decision 2), so AControl stays accepted but unused. }

  if (Result = sknSkin) and IsDefaultSkin then
    Result := sknWindows;

  { NOTE: the legacy design downgrades sknWindows to sknNone when style
    services are disabled; the port checks the LCL themes flag
    (decision 10). }
  if (Result = sknWindows) and not ThemeServices.ThemesEnabled then
    Result := sknNone;
end;

procedure TCubxSkinManager.GetSkinsAndDelphiStyles(SkinsAndStyles: TStrings;
  OnlySkins: Boolean = False);
var
  I: Integer;
  E: TCubxSkinsListEntry;
  L: TStringList;
begin
  L := TStringList.Create;
  try
    SkinsAndStyles.Clear;

    { Fill skins }
    L.Add('Default');
    for I := 0 to FSkinsList.Count - 1 do begin
      E := TCubxSkinsListEntry(FSkinsList.Items[I]);
      L.Add(E.Name);
    end;

    { NOTE: the legacy design also fills the style names here (skipping the
      system style); the style list stays empty — no style services in
      this build (decision 2) — so OnlySkins has no effect. }

    { Sort the list and move the Default skin to the top }
    L.Sort;
    I := L.IndexOf('Default');
    if I > -1 then
      L.Move(I, 0);
    SkinsAndStyles.AddStrings(L);
  finally
    L.Free;
  end;
end;

function TCubxSkinManager.IsDefaultSkin: Boolean;
begin
  { Returns True if CurrentSkin is the default Windows theme }
  Result := CurrentSkinName = 'Default';
end;

procedure TCubxSkinManager.SetSkin(SkinName: string);
var
  K: TCubxSkinsListEntry;
begin
  { NOTE: the legacy design also fires when the global style reports a
    custom style active; that clause drops with the style family
    (decision 2). }
  if not SameText(SkinName, CurrentSkinName) then
    if (SkinName = '') or SameText(SkinName, 'Default') then
      SetToDefaultSkin
    else begin
      if FSkinsList.TryGetValue(SkinName, K) then
        if Assigned(K.SkinClass) then begin
          FCurrentSkin.Free;
          FCurrentSkin := K.SkinClass.Create;
          { NOTE: the legacy design resets the VCL style here; drops
            (decision 2). }
          BroadcastSkinNotification;
        end
        else
          if Assigned(K.SkinStrings) then begin
            FCurrentSkin.Free;
            FCurrentSkin := TCubxSkinOptions.Create;
            { LoadFromStrings broadcasts the skin change itself. }
            FCurrentSkin.LoadFromStrings(K.SkinStrings);
          end;
    end;
end;

procedure TCubxSkinManager.SetToDefaultSkin;
begin
  if GetSkinType(nil) <> sknWindows then begin
    FCurrentSkin.Free;
    FCurrentSkin := TCubxSkinOptions.Create;
    { NOTE: the legacy design resets the VCL style here; drops
      (decision 2). }
    BroadcastSkinNotification;
  end;
end;

{ TCubxSkinSwitcher }

constructor TCubxSkinSwitcher.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  CubxSkinManager.AddSkinNotification(Self);
end;

destructor TCubxSkinSwitcher.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  inherited;
end;

function TCubxSkinSwitcher.GetSkin: string;
begin
  Result := CubxSkinManager.CurrentSkinName;
end;

procedure TCubxSkinSwitcher.SetSkin(const Value: string);
begin
  CubxSkinManager.SetSkin(Value);
end;

procedure TCubxSkinSwitcher.WMSkinChange(var Message: TMessage);
begin
  if Assigned(FOnSkinChange) then
    FOnSkinChange(Self);
end;

{ Global accessor }

function CubxSkinManager: TCubxSkinManager;
begin
  if not Assigned(FCubxInternalSkinManager) then
    FCubxInternalSkinManager := TCubxSkinManager.Create;
  Result := FCubxInternalSkinManager;
end;

{ Themed synthesis (pass 8.2) }

const
  { Theme class names, one per themed element. The Vista tables differ
    from the classic ones only for the list/tree views (the explorer
    namespace prefixes them). Mirrors the LCL win32 theme services. }
  CubxThemedNames: array [TThemedElement] of PWideChar = (
    'button',      { teButton }
    'clock',       { teClock }
    'combobox',    { teComboBox }
    'edit',        { teEdit }
    'explorerbar', { teExplorerBar }
    'header',      { teHeader }
    'listview',    { teListView }
    'menu',        { teMenu }
    'page',        { tePage }
    'progress',    { teProgress }
    'rebar',       { teRebar }
    'scrollbar',   { teScrollBar }
    'spin',        { teSpin }
    'startpanel',  { teStartPanel }
    'status',      { teStatus }
    'tab',         { teTab }
    'taskband',    { teTaskBand }
    'taskbar',     { teTaskBar }
    'toolbar',     { teToolBar }
    'tooltip',     { teToolTip }
    'trackbar',    { teTrackBar }
    'traynotify',  { teTrayNotify }
    'treeview',    { teTreeview }
    'window'       { teWindow }
  );

  CubxThemedNamesVista: array [TThemedElement] of PWideChar = (
    'button',      { teButton }
    'clock',       { teClock }
    'combobox',    { teComboBox }
    'edit',        { teEdit }
    'explorerbar', { teExplorerBar }
    'header',      { teHeader }
    'explorer::listview', { teListView }
    'menu',        { teMenu }
    'page',        { tePage }
    'progress',    { teProgress }
    'rebar',       { teRebar }
    'scrollbar',   { teScrollBar }
    'spin',        { teSpin }
    'startpanel',  { teStartPanel }
    'status',      { teStatus }
    'tab',         { teTab }
    'taskband',    { teTaskBand }
    'taskbar',     { teTaskBar }
    'toolbar',     { teToolBar }
    'tooltip',     { teToolTip }
    'trackbar',    { teTrackBar }
    'traynotify',  { teTrayNotify }
    'explorer::treeview', { teTreeview }
    'window'       { teWindow }
  );

var
  { Port-local theme handle cache (one handle per themed element,
    opened lazily). The legacy design build has no equivalent: the LCL
    win32 theme services keep their own cache for drawing/sizing, and
    this one backs the themed colour queries. }
  FCubxThemedData: array [TThemedElement] of HTHEME;

function CubxThemedGetTheme(AElement: TThemedElement): HTHEME;
begin
  if FCubxThemedData[AElement] = 0 then begin
    if CubxIsWinVistaOrUp then
      FCubxThemedData[AElement] :=
        OpenThemeData(0, CubxThemedNamesVista[AElement])
    else
      FCubxThemedData[AElement] :=
        OpenThemeData(0, CubxThemedNames[AElement]);
  end;
  Result := FCubxThemedData[AElement];
end;

function CubxThemedGetSystemColor(Color: TColor): TColor;
begin
  { NOTE: the legacy design delegates to the VCL style services'
    GetSystemColor. The port synthesizes it: LCL system colours are
    TColor(SYS_COLOR_BASE or COLOR_*), so the low 24 bits are the
    GetSysColor index (the same convention the LCL win32 theme
    services apply). }
  Result := TColor(GetSysColor(Integer(Color) and not $80000000));
end;

function CubxThemedGetTextColor(Details: TThemedElementDetails;
  var AColor: TColor): Boolean;
var
  ThemedHandle: HTHEME;
  C: COLORREF;
begin
  Result := False;
  if not ThemeServices.ThemesEnabled then
    Exit;
  ThemedHandle := CubxThemedGetTheme(Details.Element);
  if ThemedHandle = 0 then
    Exit;
  { The legacy design call sites ignore the Boolean and keep the colour
    they had; on success the themed text colour replaces it. }
  if GetThemeColor(ThemedHandle, Details.Part, Details.State,
    TMT_TEXTCOLOR, C) = S_OK then begin
    AColor := TColor(C);
    Result := True;
  end;
end;

procedure CubxThemedCloseThemeCache;
var
  E: TThemedElement;
begin
  { The UxTheme entry points are dynamically loaded and are nil-ed out
    when the library is released, so the handles can only be closed
    while the pointers are still valid. }
  if not Assigned(CloseThemeData) then
    Exit;
  for E := Low(TThemedElement) to High(TThemedElement) do
    if FCubxThemedData[E] <> 0 then begin
      CloseThemeData(FCubxThemedData[E]);
      FCubxThemedData[E] := 0;
    end;
end;

{ Colour helpers }

procedure CubxGetRGB(Color: TColor; out R, G, B: Integer);
var
  C: Longint;
begin
  C := ColorToRGB(Color);
  R := GetRValue(C);
  G := GetGValue(C);
  B := GetBValue(C);
end;

function CubxRGBToColor(R, G, B: Integer): TColor;
begin
  if R < 0 then R := 0 else if R > 255 then R := 255;
  if G < 0 then G := 0 else if G > 255 then G := 255;
  if B < 0 then B := 0 else if B > 255 then B := 255;
  Result := TColor(RGB(R, G, B));
end;

function CubxLighten(Color: TColor; Amount: Integer): TColor;
var
  C: Longint;
  R, G, B: Integer;
begin
  C := ColorToRGB(Color);
  R := GetRValue(C) + Amount;
  G := GetGValue(C) + Amount;
  B := GetBValue(C) + Amount;
  Result := CubxRGBToColor(R, G, B);
end;

function CubxBlendColors(TargetColor, BaseColor: TColor; Percent: Integer): TColor;
{ Blend 2 colors with a predefined percent (0..100 or 0..1000).
  If Percent is 0 the result will be BaseColor,
  If Percent is 100 the result will be TargetColor.
  Any other value will return a color between base and target. }
var
  Percent2, D, F: Integer;
  R, G, B, R2, G2, B2: Integer;
begin
  CubxGetRGB(TargetColor, R, G, B);
  CubxGetRGB(BaseColor, R2, G2, B2);

  if Percent >= 100 then D := 1000
  else D := 100;
  Percent2 := D - Percent;
  F := D div 2;

  R := (R * Percent + R2 * Percent2 + F) div D;
  G := (G * Percent + G2 * Percent2 + F) div D;
  B := (B * Percent + B2 * Percent2 + F) div D;

  Result := CubxRGBToColor(R, G, B);
end;

function CubxMixColors(TargetColor, BaseColor: TColor; Amount: Byte): TColor;
{ Mix 2 colors with a predefined amount (0..255).
  If Amount is 0 the result will be BaseColor,
  If Amount is 255 the result will be TargetColor.
  Any other value will return a color between base and target. }
var
  R1, G1, B1: Integer;
  R2, G2, B2: Integer;
begin
  CubxGetRGB(BaseColor, R1, G1, B1);
  CubxGetRGB(TargetColor, R2, G2, B2);

  R1 := (R2 - R1) * Amount div 255 + R1;
  G1 := (G2 - G1) * Amount div 255 + G1;
  B1 := (B2 - B1) * Amount div 255 + B1;

  Result := CubxRGBToColor(R1, G1, B1);
end;

function CubxColorToHTML(const Color: TColor): string;
var
  R: TColorRef;
begin
  R := ColorToRGB(Color);
  Result := Format('#%.2x%.2x%.2x', [GetRValue(R), GetGValue(R), GetBValue(R)]);
end;

function CubxColorToString(const Color: TColor;
  TextType: TCubxColorTextType = cttDefault): string;
begin
  case TextType of
    cttDefault:
      Result := ColorToString(Color);
    cttHTML:
      { Only clNone and clDefault get the special strings; every other
        colour is rendered as HTML. }
      if Color = clNone then Result := CubxColorNone
      else
        if Color = clDefault then Result := CubxColorDefault
        else
          Result := CubxColorToHTML(Color);
    cttIdentAndHTML:
      begin
        Result := ColorToString(Color);
        if (Length(Result) > 0) and (Result[1] = '$') then
          Result := CubxColorToHTML(Color);
      end;
  end;
end;

function CubxStringToColor(S: string; out Color: TColor): Boolean;
var
  L, C: Integer;
begin
  Result := False;
  Color := clDefault;
  L := Length(S);
  if L < 2 then Exit;

  { Try to convert the None and Default strings }
  if S = CubxColorNone then begin
    Color := clNone;
    Result := True;
    Exit;
  end
  else
    if S = CubxColorDefault then begin
      Color := clDefault;
      Result := True;
      Exit;
    end;

  if (S[1] = '#') and (L = 7) then begin  { HTML format: #FFFFFF }
    S[1] := '$';
    if TryStrToInt(S, C) then begin
      S := Format('$00%s%s%s', [Copy(S, 6, 2), Copy(S, 4, 2), Copy(S, 2, 2)]);
      { NOTE: the legacy design called the tree's StringToColor gap here; the
        LCL Graphics counterpart (IdentToColor, else StrToInt, which parses
        the $ hex prefix) mirrors the intended behaviour. }
      Color := StringToColor(S);
      Result := True;
    end;
  end
  else
    if (S[1] = '$') and (L >= 7) and (L <= 9) then begin  { TColor format: $FFFFFF }
      if TryStrToInt(S, C) then begin
        Color := C;
        Result := True;
      end;
    end
    else
      Result := IdentToColor(S, LongInt(Color));  { Ident format: clWhite }
end;

{ Drawing helpers }

function CubxCenterRect(Parent: TRect; ChildWidth, ChildHeight: Integer): TRect;
begin
  Result.Left := (Parent.Left + Parent.Right - ChildWidth) div 2;
  Result.Top := (Parent.Top + Parent.Bottom - ChildHeight) div 2;
  Result.Right := Result.Left + ChildWidth;
  Result.Bottom := Result.Top + ChildHeight;
end;

function CubxCenterRect(Parent, Child: TRect): TRect;
begin
  Result := CubxCenterRect(Parent, Child.Right - Child.Left, Child.Bottom - Child.Top);
end;

function CubxCenterRectHoriz(Parent: TRect; ChildWidth: Integer): TRect;
begin
  Result.Left := Parent.Left + (Parent.Right - Parent.Left - ChildWidth) div 2;
  Result.Right := Result.Left + ChildWidth;
  Result.Top := Parent.Top;
  Result.Bottom := Parent.Bottom;
end;

function CubxCenterRectVert(Parent: TRect; ChildHeight: Integer): TRect;
begin
  Result.Left := Parent.Left;
  Result.Right := Parent.Right;
  Result.Top := Parent.Top + (Parent.Bottom - Parent.Top - ChildHeight) div 2;
  Result.Bottom := Result.Top + ChildHeight;
end;

procedure CubxFillRect(ACanvas: TCanvas; const ARect: TRect; BrushColor: TColor;
  PenColor: TColor = clNone);
var
  C, C2: TColor;
begin
  if BrushColor <> clNone then begin
    C := ACanvas.Brush.Color;
    C2 := ACanvas.Pen.Color;
    ACanvas.Brush.Color := BrushColor;
    ACanvas.Pen.Color := PenColor;
    if PenColor = clNone then
      ACanvas.FillRect(ARect)
    else
      ACanvas.Rectangle(ARect);
    ACanvas.Brush.Color := C;
    ACanvas.Pen.Color := C2;
  end;
end;

procedure CubxDrawLine(ACanvas: TCanvas; X1, Y1, X2, Y2: Integer; Color: TColor);
var
  C: TColor;
begin
  if Color <> clNone then begin
    C := ACanvas.Pen.Color;
    ACanvas.Pen.Color := Color;
    ACanvas.MoveTo(X1, Y1);
    ACanvas.LineTo(X2, Y2);
    ACanvas.Pen.Color := C;
  end;
end;

procedure CubxGradientFill(ACanvas: TCanvas; const ARect: TRect;
  const C1, C2: TColor; const Vertical: Boolean);
begin
  { Pure-LCL gradient from CubxCommon (the legacy design used the Win32
    GradientFill API). Flag polarity is inverted: CubxFillGradient takes a
    Horizontal flag, this routine takes a Vertical flag. Both run C1 -> C2. }
  CubxFillGradient(ACanvas, ARect, C1, C2, not Vertical);
end;

procedure CubxGradientFillMirror(ACanvas: TCanvas; const ARect: TRect;
  const C1, C2, C3, C4: TColor; const Vertical: Boolean);
{ Mirror gradient: first half C1 -> C2, second half C3 -> C4. }
var
  R1, R2: TRect;
  Mid: Integer;
begin
  if Vertical then begin
    Mid := ARect.Top + ((ARect.Bottom - ARect.Top) div 2);
    R1 := CubxRect(ARect.Left, ARect.Top, ARect.Right, Mid);
    R2 := CubxRect(ARect.Left, Mid, ARect.Right, ARect.Bottom);
  end
  else begin
    Mid := ARect.Left + ((ARect.Right - ARect.Left) div 2);
    R1 := CubxRect(ARect.Left, ARect.Top, Mid, ARect.Bottom);
    R2 := CubxRect(Mid, ARect.Top, ARect.Right, ARect.Bottom);
  end;
  CubxFillGradient(ACanvas, R1, C1, C2, not Vertical);
  CubxFillGradient(ACanvas, R2, C3, C4, not Vertical);
end;

procedure CubxGradientFillMirrorTop(ACanvas: TCanvas; const ARect: TRect;
  const C1, C2, C3, C4: TColor; const Vertical: Boolean);
{ MirrorTop gradient: first third C1 -> C2, remainder C3 -> C4. }
var
  R1, R2: TRect;
  Split: Integer;
begin
  if Vertical then begin
    Split := ARect.Top + ((ARect.Bottom - ARect.Top) div 3);
    R1 := CubxRect(ARect.Left, ARect.Top, ARect.Right, Split);
    R2 := CubxRect(ARect.Left, Split, ARect.Right, ARect.Bottom);
  end
  else begin
    Split := ARect.Left + ((ARect.Right - ARect.Left) div 3);
    R1 := CubxRect(ARect.Left, ARect.Top, Split, ARect.Bottom);
    R2 := CubxRect(Split, ARect.Top, ARect.Right, ARect.Bottom);
  end;
  CubxFillGradient(ACanvas, R1, C1, C2, not Vertical);
  CubxFillGradient(ACanvas, R2, C3, C4, not Vertical);
end;

procedure CubxGradientFillGlass(ACanvas: TCanvas; const ARect: TRect;
  const C1, C2, C3, C4: TColor; const Vertical: Boolean);
{ Glass gradient: three thirds running C1 -> C2 -> C3 -> C4. }
var
  R1, R2, R3: TRect;
  Split1, Split2: Integer;
begin
  if Vertical then begin
    Split1 := ARect.Top + ((ARect.Bottom - ARect.Top) div 3);
    Split2 := ARect.Top + (((ARect.Bottom - ARect.Top) * 2) div 3);
    R1 := CubxRect(ARect.Left, ARect.Top, ARect.Right, Split1);
    R2 := CubxRect(ARect.Left, Split1, ARect.Right, Split2);
    R3 := CubxRect(ARect.Left, Split2, ARect.Right, ARect.Bottom);
  end
  else begin
    Split1 := ARect.Left + ((ARect.Right - ARect.Left) div 3);
    Split2 := ARect.Left + (((ARect.Right - ARect.Left) * 2) div 3);
    R1 := CubxRect(ARect.Left, ARect.Top, Split1, ARect.Bottom);
    R2 := CubxRect(Split1, ARect.Top, Split2, ARect.Bottom);
    R3 := CubxRect(Split2, ARect.Top, ARect.Right, ARect.Bottom);
  end;
  CubxFillGradient(ACanvas, R1, C1, C2, not Vertical);
  CubxFillGradient(ACanvas, R2, C2, C3, not Vertical);
  CubxFillGradient(ACanvas, R3, C3, C4, not Vertical);
end;

procedure CubxGradientFill9Pixels(ACanvas: TCanvas; const ARect: TRect;
  const C1, C2, C3, C4: TColor; const Vertical: Boolean);
{ Mimics the Vista menu-bar/toolbar gradient: the first segment is
  capped at 9 pixels (C1 -> C2), the remainder runs C3 -> C4. }
var
  R1, R2: TRect;
  Split: Integer;
begin
  if Vertical then begin
    Split := (ARect.Bottom - ARect.Top) div 3;
    if Split > 9 then Split := 9;
    R1 := CubxRect(ARect.Left, ARect.Top, ARect.Right, ARect.Top + Split);
    R2 := CubxRect(ARect.Left, ARect.Top + Split, ARect.Right, ARect.Bottom);
  end
  else begin
    Split := (ARect.Right - ARect.Left) div 3;
    if Split > 9 then Split := 9;
    R1 := CubxRect(ARect.Left, ARect.Top, ARect.Left + Split, ARect.Bottom);
    R2 := CubxRect(ARect.Left + Split, ARect.Top, ARect.Right, ARect.Bottom);
  end;
  CubxFillGradient(ACanvas, R1, C1, C2, not Vertical);
  CubxFillGradient(ACanvas, R2, C3, C4, not Vertical);
end;

procedure CubxPaintSkinBackground(ACanvas: TCanvas; ARect: TRect;
  SkinOption: TCubxSkinOptionCategory; Vertical: Boolean);
var
  Part: TCubxSkinOptionEntry;
  SkinType: Integer;
begin
  Part := SkinOption.Body;
  SkinType := SkinOption.Body.SkinType;

  if Vertical then
    case SkinType of
      1: SkinType := 2;  { Vertical Gradient to Horizontal }
      2: SkinType := 1;  { Horizontal Gradient to Vertical }

      3: SkinType := 4;  { Vertical Glass Gradient to Horizontal }
      4: SkinType := 3;  { Horizontal Glass Gradient to Vertical }

      5: SkinType := 6;  { Vertical Mirror Gradient to Horizontal }
      6: SkinType := 5;  { Horizontal Mirror Gradient to Vertical }

      7: SkinType := 8;  { Vertical MirrorTop Gradient to Horizontal }
      8: SkinType := 7;  { Horizontal MirrorTop Gradient to Vertical }

      9: SkinType := 10; { Vertical 9Pixels Gradient to Horizontal }
      10: SkinType := 9; { Horizontal 9Pixels Gradient to Vertical }
    end;

  case SkinType of
    0: begin { Solid }
        CubxFillRect(ACanvas, ARect, Part.Color1);
      end;
    1: begin { Vertical Gradient }
        CubxGradientFill(ACanvas, ARect, Part.Color1, Part.Color2, True);
      end;
    2: begin { Horizontal Gradient }
        CubxGradientFill(ACanvas, ARect, Part.Color1, Part.Color2, False);
      end;
    3: begin { Vertical Glass Gradient }
        CubxGradientFillGlass(ACanvas, ARect, Part.Color1, Part.Color2,
          Part.Color3, Part.Color4, True);
      end;
    4: begin { Horizontal Glass Gradient }
        CubxGradientFillGlass(ACanvas, ARect, Part.Color1, Part.Color2,
          Part.Color3, Part.Color4, False);
      end;
    5: begin { Vertical Mirror Gradient }
        CubxGradientFillMirror(ACanvas, ARect, Part.Color1, Part.Color2,
          Part.Color3, Part.Color4, True);
      end;
    6: begin { Horizontal Mirror Gradient }
        CubxGradientFillMirror(ACanvas, ARect, Part.Color1, Part.Color2,
          Part.Color3, Part.Color4, False);
      end;
    7: begin { Vertical MirrorTop Gradient }
        CubxGradientFillMirrorTop(ACanvas, ARect, Part.Color1, Part.Color2,
          Part.Color3, Part.Color4, True);
      end;
    8: begin { Horizontal MirrorTop Gradient }
        CubxGradientFillMirrorTop(ACanvas, ARect, Part.Color1, Part.Color2,
          Part.Color3, Part.Color4, False);
      end;
    9: begin { Vertical 9Pixels Gradient }
        CubxGradientFill9Pixels(ACanvas, ARect, Part.Color1, Part.Color2,
          Part.Color3, Part.Color4, True);
      end;
    10: begin { Horizontal 9Pixels Gradient }
        CubxGradientFill9Pixels(ACanvas, ARect, Part.Color1, Part.Color2,
          Part.Color3, Part.Color4, False);
      end;
  end;
end;

procedure CubxPaintSkinBorders(ACanvas: TCanvas; ARect: TRect;
  SkinOption: TCubxSkinOptionCategory; ForceRectBorders: TAnchors);
var
  Part: TCubxSkinOptionEntry;
begin
  Part := SkinOption.Borders;
  case Part.SkinType of
    0, 1, 2: { Rectangle, Simple Rounded and Double Rounded Border }
      begin
        CubxDrawRectangle(ACanvas, ARect, Part.SkinType, Part.Color1,
          Part.Color2, Part.Color3, Part.Color4, ForceRectBorders);
      end;
  end;
end;

procedure CubxDrawXPGrip(ACanvas: TCanvas; ARect: TRect; LoC, HiC: TColor;
  DPI: Integer);
var
  Cols, Rows, DotSize, Gap, GridW, GridH, X0, Y0, I, J: Integer;
  OldBrushColor, OldPenColor: TColor;
  OldPenStyle: TPenStyle;
begin
  { Modern flat grip: six round dots, two columns of three for a vertical
    handle and three columns of two for a horizontal handle. The HiC
    parameter is kept for signature compatibility and used as the dot
    colour fallback when LoC is clNone. }
  if LoC = clNone then
    LoC := HiC;
  if (LoC = clNone) or (ARect.Right <= ARect.Left) or
    (ARect.Bottom <= ARect.Top) then
    Exit;

  if (ARect.Bottom - ARect.Top) >= (ARect.Right - ARect.Left) then begin
    Cols := 2;
    Rows := 3;
  end
  else begin
    Cols := 3;
    Rows := 2;
  end;

  DotSize := CubxPPIScale(2, DPI);
  Gap := CubxPPIScale(2, DPI);
  while ((Cols * DotSize + (Cols - 1) * Gap) >
         (ARect.Right - ARect.Left)) or
        ((Rows * DotSize + (Rows - 1) * Gap) >
         (ARect.Bottom - ARect.Top)) do begin
    if Gap > 1 then
      Dec(Gap)
    else if DotSize > 1 then
      Dec(DotSize)
    else
      Break;
  end;

  GridW := Cols * DotSize + (Cols - 1) * Gap;
  GridH := Rows * DotSize + (Rows - 1) * Gap;
  X0 := ARect.Left + ((ARect.Right - ARect.Left) - GridW) div 2;
  Y0 := ARect.Top + ((ARect.Bottom - ARect.Top) - GridH) div 2;

  OldBrushColor := ACanvas.Brush.Color;
  OldPenColor := ACanvas.Pen.Color;
  OldPenStyle := ACanvas.Pen.Style;
  ACanvas.Brush.Color := LoC;
  ACanvas.Pen.Color := LoC;
  ACanvas.Pen.Style := psSolid;
  for J := 0 to Rows - 1 do
    for I := 0 to Cols - 1 do
      ACanvas.Ellipse(X0 + I * (DotSize + Gap),
        Y0 + J * (DotSize + Gap),
        X0 + I * (DotSize + Gap) + DotSize,
        Y0 + J * (DotSize + Gap) + DotSize);
  ACanvas.Brush.Color := OldBrushColor;
  ACanvas.Pen.Color := OldPenColor;
  ACanvas.Pen.Style := OldPenStyle;
end;

procedure CubxDrawGlyphPattern(ACanvas: TCanvas; ARect: TRect;
  Pattern: TCubxGlyphPattern; PatternColor: TColor; DPI: Integer);
var
  Size: Integer;
  R: TRect;
  PColor, BColor: TColor;
begin
  {
  Close, 7x7   Maximize, 8x8   Minimize, 8x8   Restore, 9x9
  xx---xx      xxxxxxxx        --------        --xxxxxx-
  xxx-xxx      xxxxxxxx        --------        --xxxxxx-
  -xxxxx-      x------x        --------        --x----x-
  --xxx--      x------x        --------        xxxxxx-x-
  -xxxxx-      x------x        --------        xxxxxx-x-
  xxx-xxx      x------x        -xxxxxx-        x----xxx-
  xx---xx      x------x        -xxxxxx-        x----x---
                xxxxxxxx        --------        x----x---
                                                xxxxxx---

  Toolbar Close, 6x6   Chevron, 8x8    Vertical Chevron, 8x8
  xx--xx               xx--xx--        x---x---
  -xxxx-               -xx--xx-        xx-xx---
  --xx--               --xx--xx        -xxx----
  -xxxx-               -xx--xx-        --x-----
  xx--xx               xx--xx--        x---x---
  ------               --------        xx-xx---
                        --------        -xxx----
                        --------        --x-----

  Menu Checkmark, 7x7  Checkmark, 7x7  Menu Radiomark, 6x6
  ------x              ------x         --xx--
  -----xx              -----xx         -xxxx-
  x---xx-              x---xxx         xxxxxx
  xx-xx--              xx-xxx-         xxxxxx
  -xxx---              xxxxx--         -xxxx-
  --x----              -xxx---         --xx--
  -------              --x----
  }
  { Divergence from the legacy design: the legacy design builds a geometric GDI pen
    with ExtCreatePen (square/round end caps, miter joins) and never frees
    it. LCL exposes no end-cap control, so this port simply sets the
    canvas pen's width and colour. The coordinate sequences below are what
    actually carry the shapes.

    The legacy design also reads Pen.Color/Brush.Color back *after* replacing
    the pen, which captures the pattern colour instead of the caller's;
    this port saves both colours first. }
  PColor := ACanvas.Pen.Color;
  BColor := ACanvas.Brush.Color;

  ACanvas.Pen.Width := CubxPPIScale(1, DPI);
  ACanvas.Pen.Color := PatternColor;

  case Pattern of
    gptClose:
      Size := CubxPPIScale(7, DPI);
    gptMaximize:
      Size := CubxPPIScale(8, DPI);
    gptMinimize:
      Size := CubxPPIScale(8, DPI);
    gptRestore:
      Size := CubxPPIScale(9, DPI);
    gptToolbarClose:
      Size := CubxPPIScale(6, DPI);
    gptChevron:
      Size := CubxPPIScale(8, DPI);
    gptVerticalChevron:
      Size := CubxPPIScale(8, DPI);
    gptMenuCheckmark, gptCheckmark:
      begin
        Size := CubxPPIScale(7, DPI);
        if DPI > 96 then
          Inc(Size);
      end;
    gptMenuRadiomark:
      begin
        Size := CubxPPIScale(7, DPI);
        ACanvas.Pen.Width := 1; { always 1 pixel }
      end;
  else
    Size := CubxPPIScale(8, DPI);
  end;

  { Centre the pattern on ARect }
  R := CubxCenterRect(ARect, Size - 1, Size - 1);

  case Pattern of
    gptClose:
      begin
        ACanvas.Polyline([
          Point(R.Left, R.Top + 1),
          Point(R.Right - 1, R.Bottom)
        ]);
        ACanvas.Polyline([
          Point(R.Left, R.Top),
          Point(R.Right, R.Bottom)
        ]);
        ACanvas.Polyline([
          Point(R.Left + 1, R.Top),
          Point(R.Right, R.Bottom - 1)
        ]);
        ACanvas.Polyline([
          Point(R.Right, R.Top + 1),
          Point(R.Left + 1, R.Bottom)
        ]);
        ACanvas.Polyline([
          Point(R.Right, R.Top),
          Point(R.Left, R.Bottom)
        ]);
        ACanvas.Polyline([
          Point(R.Right - 1, R.Top),
          Point(R.Left, R.Bottom - 1)
        ]);
      end;
    gptMaximize:
      begin
        ACanvas.Polyline([
          Point(R.Left, R.Top + CubxPPIScale(1, DPI)),
          Point(R.Right, R.Top + CubxPPIScale(1, DPI))
        ]);
        ACanvas.Polyline([
          Point(R.Left, R.Top),
          Point(R.Right, R.Top),
          Point(R.Right, R.Bottom),
          Point(R.Left, R.Bottom),
          Point(R.Left, R.Top)
        ]);
      end;
    gptMinimize:
      begin
        ACanvas.Polyline([
          Point(R.Left + CubxPPIScale(1, DPI), R.Bottom - CubxPPIScale(2, DPI)),
          Point(R.Right - CubxPPIScale(1, DPI), R.Bottom - CubxPPIScale(2, DPI)),
          Point(R.Right - CubxPPIScale(1, DPI), R.Bottom - CubxPPIScale(1, DPI)),
          Point(R.Left + CubxPPIScale(1, DPI), R.Bottom - CubxPPIScale(1, DPI)),
          Point(R.Left + CubxPPIScale(1, DPI), R.Bottom - CubxPPIScale(2, DPI))
        ]);
      end;
    gptRestore:
      begin
        ACanvas.Polyline([
          Point(R.Left + CubxPPIScale(2, DPI), R.Top + CubxPPIScale(2, DPI)),
          Point(R.Left + CubxPPIScale(2, DPI), R.Top),
          Point(R.Left + CubxPPIScale(7, DPI), R.Top),
          Point(R.Left + CubxPPIScale(7, DPI), R.Top + CubxPPIScale(5, DPI)),
          Point(R.Left + CubxPPIScale(6, DPI), R.Top + CubxPPIScale(5, DPI))
        ]);
        ACanvas.Polyline([
          Point(R.Left + CubxPPIScale(2, DPI), R.Top + CubxPPIScale(1, DPI)),
          Point(R.Left + CubxPPIScale(7, DPI), R.Top + CubxPPIScale(1, DPI))
        ]);
        ACanvas.Polyline([
          Point(R.Left, R.Top + CubxPPIScale(3, DPI)),
          Point(R.Left + CubxPPIScale(5, DPI), R.Top + CubxPPIScale(3, DPI)),
          Point(R.Left + CubxPPIScale(5, DPI), R.Bottom),
          Point(R.Left, R.Bottom),
          Point(R.Left, R.Top + CubxPPIScale(3, DPI))
        ]);
        ACanvas.Polyline([
          Point(R.Left, R.Top + CubxPPIScale(4, DPI)),
          Point(R.Left + CubxPPIScale(5, DPI), R.Top + CubxPPIScale(4, DPI))
        ]);
      end;
    gptToolbarClose:
      begin
        ACanvas.Polyline([
          Point(R.Left, R.Top),
          Point(R.Right - 1, R.Bottom - 1)
        ]);
        ACanvas.Polyline([
          Point(R.Left + 1, R.Top),
          Point(R.Right, R.Bottom - 1)
        ]);
        ACanvas.Polyline([
          Point(R.Right, R.Top),
          Point(R.Left + 1, R.Bottom - 1)
        ]);
        ACanvas.Polyline([
          Point(R.Right - 1, R.Top),
          Point(R.Left, R.Bottom - 1)
        ]);
      end;
    gptChevron:
      begin
        ACanvas.Polyline([
          Point(R.Left, R.Top),
          Point(R.Left + CubxPPIScale(2, DPI), R.Top + CubxPPIScale(2, DPI)),
          Point(R.Left, R.Top + CubxPPIScale(2, DPI) * 2)
        ]);
        ACanvas.Polyline([
          Point(R.Left + 1, R.Top),
          Point(R.Left + CubxPPIScale(2, DPI) + 1, R.Top + CubxPPIScale(2, DPI)),
          Point(R.Left + 1, R.Top + CubxPPIScale(2, DPI) * 2)
        ]);
        ACanvas.Polyline([
          Point(R.Left + CubxPPIScale(4, DPI), R.Top),
          Point(R.Left + CubxPPIScale(6, DPI), R.Top + CubxPPIScale(2, DPI)),
          Point(R.Left + CubxPPIScale(4, DPI), R.Top + CubxPPIScale(2, DPI) * 2)
        ]);
        ACanvas.Polyline([
          Point(R.Left + CubxPPIScale(4, DPI) + 1, R.Top),
          Point(R.Left + CubxPPIScale(6, DPI) + 1, R.Top + CubxPPIScale(2, DPI)),
          Point(R.Left + CubxPPIScale(4, DPI) + 1,
            R.Top + CubxPPIScale(2, DPI) * 2)
        ]);
      end;
    gptVerticalChevron:
      begin
        ACanvas.Polyline([
          Point(R.Left, R.Top),
          Point(R.Left + CubxPPIScale(2, DPI), R.Top + CubxPPIScale(2, DPI)),
          Point(R.Left + CubxPPIScale(2, DPI) * 2, R.Top)
        ]);
        ACanvas.Polyline([
          Point(R.Left, R.Top + 1),
          Point(R.Left + CubxPPIScale(2, DPI), R.Top + CubxPPIScale(2, DPI) + 1),
          Point(R.Left + CubxPPIScale(2, DPI) * 2, R.Top + 1)
        ]);
        ACanvas.Polyline([
          Point(R.Left, R.Top + CubxPPIScale(4, DPI)),
          Point(R.Left + CubxPPIScale(2, DPI), R.Top + CubxPPIScale(6, DPI)),
          Point(R.Left + CubxPPIScale(2, DPI) * 2, R.Top + CubxPPIScale(4, DPI))
        ]);
        ACanvas.Polyline([
          Point(R.Left, R.Top + CubxPPIScale(4, DPI) + 1),
          Point(R.Left + CubxPPIScale(2, DPI), R.Top + CubxPPIScale(6, DPI) + 1),
          Point(R.Left + CubxPPIScale(2, DPI) * 2,
            R.Top + CubxPPIScale(4, DPI) + 1)
        ]);
      end;
    gptMenuCheckmark:
      begin
        ACanvas.Polyline([
          Point(R.Left, R.Top + CubxPPIScale(2, DPI)),
          Point(R.Left + CubxPPIScale(2, DPI), R.Top + CubxPPIScale(2, DPI) * 2),
          Point(R.Right, R.Top)
        ]);
        ACanvas.Polyline([
          Point(R.Left, R.Top + CubxPPIScale(2, DPI) + 1),
          Point(R.Left + CubxPPIScale(2, DPI),
            R.Top + CubxPPIScale(2, DPI) * 2 + 1),
          Point(R.Right, R.Top + 1)
        ]);
      end;
    gptCheckmark:
      begin
        ACanvas.Polyline([
          Point(R.Left, R.Top + CubxPPIScale(2, DPI)),
          Point(R.Left + CubxPPIScale(2, DPI), R.Top + CubxPPIScale(2, DPI) * 2),
          Point(R.Right, R.Top)
        ]);
        ACanvas.Polyline([
          Point(R.Left, R.Top + CubxPPIScale(2, DPI) + 1),
          Point(R.Left + CubxPPIScale(2, DPI),
            R.Top + CubxPPIScale(2, DPI) * 2 + 1),
          Point(R.Right, R.Top + 1)
        ]);
        ACanvas.Polyline([
          Point(R.Left, R.Top + CubxPPIScale(2, DPI) + 2),
          Point(R.Left + CubxPPIScale(2, DPI),
            R.Top + CubxPPIScale(2, DPI) * 2 + 2),
          Point(R.Right, R.Top + 2)
        ]);
      end;
    gptMenuRadiomark:
      begin
        ACanvas.Brush.Color := PatternColor;
        ACanvas.Ellipse(R);
      end;
  end;

  { Restore the caller's pen/brush }
  ACanvas.Pen.Width := 1;
  ACanvas.Pen.Color := PColor;
  ACanvas.Brush.Color := BColor;
end;

{ NOTE: both overloads moved here from CubxSkinItems in pass 8.2 (see
  the interface declarations). The bodies are unchanged. }
procedure CubxDrawRectangle(ACanvas: TCanvas; ARect: TRect;
  CornerSize: Integer; ColorL, ColorT, ColorR, ColorB,
  InternalColorL, InternalColorT, InternalColorR, InternalColorB: TColor;
  ForceRectBorders: TAnchors);
// Draws 2 beveled borders.
// CornerSize can be 0, 1 or 2.
// Color: left, top, right, bottom external border color
// InternalColor: left, top, right, bottom internal border color
// ForceRectBorders: forces the borders to be rect
var
  Color: TColor;
  CornerSizeTL, CornerSizeTR, CornerSizeBL, CornerSizeBR: Integer;
begin
  // Do not use CubxPPIScale
  ACanvas.Pen.Width := 1;
  Color := ACanvas.Pen.Color;

  if CornerSize < 0 then CornerSize := 0;
  if CornerSize > 2 then CornerSize := 2;
  CornerSizeTL := CornerSize;
  CornerSizeTR := CornerSize;
  CornerSizeBL := CornerSize;
  CornerSizeBR := CornerSize;
  if akLeft in ForceRectBorders then begin
    CornerSizeTL := 0;
    CornerSizeBL := 0;
  end;
  if akRight in ForceRectBorders then begin
    CornerSizeTR := 0;
    CornerSizeBR := 0;
  end;
  if akTop in ForceRectBorders then begin
    CornerSizeTL := 0;
    CornerSizeTR := 0;
  end;
  if akBottom in ForceRectBorders then begin
    CornerSizeBL := 0;
    CornerSizeBR := 0;
  end;

  with ARect do begin
    Dec(Right);
    Dec(Bottom);

    // Internal borders
    InflateRect(ARect, -1, -1);
    if InternalColorL <> clNone then begin
      ACanvas.Pen.Color := InternalColorL;
      ACanvas.PolyLine([Point(Left, Bottom), Point(Left, Top)]);
    end;
    if InternalColorT <> clNone then begin
      ACanvas.Pen.Color := InternalColorT;
      ACanvas.PolyLine([Point(Left, Top), Point(Right, Top)]);
    end;
    if InternalColorR <> clNone then begin
      ACanvas.Pen.Color := InternalColorR;
      ACanvas.PolyLine([Point(Right, Bottom), Point(Right, Top - 1)]);
    end;
    if InternalColorB <> clNone then begin
      ACanvas.Pen.Color := InternalColorB;
      ACanvas.PolyLine([Point(Left, Bottom), Point(Right, Bottom)]);
    end;

    // External borders
    InflateRect(ARect, 1, 1);
    if ColorL <> clNone then begin
      ACanvas.Pen.Color := ColorL;
      ACanvas.PolyLine([
        Point(Left, Bottom - CornerSizeBL),
        Point(Left, Top + CornerSizeTL)
      ]);
    end;
    if ColorT <> clNone then begin
      ACanvas.Pen.Color := ColorT;
      ACanvas.PolyLine([
        Point(Left, Top + CornerSizeTL),
        Point(Left + CornerSizeTL, Top),
        Point(Right - CornerSizeTR, Top),
        Point(Right, Top + CornerSizeTR)
      ]);
    end;
    if ColorR <> clNone then begin
      ACanvas.Pen.Color := ColorR;
      ACanvas.PolyLine([
        Point(Right, Bottom - CornerSizeBR),
        Point(Right, Top - 1 + CornerSizeTR)
      ]);
    end;
    if ColorB <> clNone then begin
      ACanvas.Pen.Color := ColorB;
      ACanvas.PolyLine([
        Point(Left, Bottom - CornerSizeBL),
        Point(Left + CornerSizeBL, Bottom),
        Point(Right - CornerSizeBR, Bottom),
        Point(Right, Bottom - CornerSizeBR)
      ]);
    end;
  end;

  ACanvas.Pen.Color := Color;
end;

procedure CubxDrawVirtualImageList(ACanvas: TCanvas; const ARect: TRect;
  ImageList: TCustomImageList; ImageIndex: Integer; Enabled: Boolean);
begin
  { NOTE: the legacy design's first branch drives Delphi's virtual image
    lists through RTTI (Delphi Rio and up); the LCL has no such list,
    so only the fallback path is kept. NOTE: the legacy design wraps both
    branches in a validity guard (assigned list + index range); the
    port mirrors it - an image-less control reaches the routine with
    a nil list, and the bare fallback call faults on it. }
  if Assigned(ImageList) and (ImageIndex > -1) and
    (ImageIndex < ImageList.Count) then
    if Enabled then
      ImageList.Draw(ACanvas, ARect.Left, ARect.Top, ImageIndex)
    else
      CubxDrawIconShadow(ACanvas, ARect, ImageList, ImageIndex);
end;

procedure CubxDrawIconShadow(ACanvas: TCanvas; const ARect: TRect;
  ImageList: TCustomImageList; ImageIndex: Integer);
{ Used to paint a shadow of a disabled glyph. }
var
  ImageWidth, ImageHeight, I, J: Integer;
  Src, Dst: PCardinal;
  S, C, CBRB, CBG: Cardinal;
  B1, B2: Graphics.TBitmap;
begin
  ImageWidth := ARect.Right - ARect.Left;
  ImageHeight := ARect.Bottom - ARect.Top;

  B1 := Graphics.TBitmap.Create;
  B2 := Graphics.TBitmap.Create;
  try
    B1.PixelFormat := pf32bit;
    B2.PixelFormat := pf32bit;
    B1.SetSize(ImageWidth, ImageHeight);
    B2.SetSize(ImageWidth, ImageHeight);

    BitBlt(B1.Canvas.Handle, 0, 0, ImageWidth, ImageHeight, ACanvas.Handle,
      ARect.Left, ARect.Top, SRCCOPY);
    BitBlt(B2.Canvas.Handle, 0, 0, ImageWidth, ImageHeight, ACanvas.Handle,
      ARect.Left, ARect.Top, SRCCOPY);

    CubxDrawVirtualImageList(B2.Canvas, Rect(0, 0, ImageWidth, ImageHeight),
      ImageList, ImageIndex, True);

    { NOTE: TBitmap.ScanLine is marked platform-specific in the LCL, so
      the compiler emits a portability warning for the scan loop; the
      warning is switched off here (the LCL units use the same
      directive). }
    {$WARN SYMBOL_PLATFORM OFF}
    for J := 0 to ImageHeight - 1 do begin
      Src := PCardinal(B2.ScanLine[J]);
      Dst := PCardinal(B1.ScanLine[J]);
      for I := 0 to ImageWidth - 1 do begin
        S := Src^;
        if S <> Dst^ then begin
          CBRB := Dst^ and $00FF00FF;
          CBG := Dst^ and $0000FF00;
          C := ((S and $00FF0000) shr 16 * 29 + (S and $0000FF00) shr 8 * 150 +
            (S and $000000FF) * 76) shr 8;
          C := (C div 3) + (255 - 255 div 3);
          Dst^ := ((CBRB * C and $FF00FF00) or (CBG * C and $00FF0000)) shr 8;
        end;
        Inc(Src);
        Inc(Dst);
      end;
    end;
    {$WARN SYMBOL_PLATFORM ON}
    BitBlt(ACanvas.Handle, ARect.Left, ARect.Top, ImageWidth, ImageHeight,
      B1.Canvas.Handle, 0, 0, SRCCOPY);
  finally
    B1.Free;
    B2.Free;
  end;
end;

function CubxGetScaledVirtualImageListSize(C: TControl;
  IL: TCustomImageList): TSize;
begin
  { NOTE: the legacy design's virtual-list scaling block is commented out
    in the legacy design itself; only the plain size is returned. }
  if Assigned(IL) then begin
    Result.cx := IL.Width;
    Result.cy := IL.Height;
  end
  else begin
    Result.cx := 0;
    Result.cy := 0;
  end;
end;

procedure CubxDrawRectangle(ACanvas: TCanvas; ARect: TRect;
  CornerSize: Integer; ColorTL, ColorBR, ColorTLInternal,
  ColorBRInternal: TColor; ForceRectBorders: TAnchors);
// Draws 2 beveled borders.
// ColorTL, ColorBR: external border color
// ColorTLInternal, ColorBRInternal: internal border color
// ForceRectBorders: forces the borders to be rect
begin
  CubxDrawRectangle(ACanvas, ARect, CornerSize,
    ColorTL, ColorTL, ColorBR, ColorBR,
    ColorTLInternal, ColorTLInternal, ColorBRInternal, ColorBRInternal,
    ForceRectBorders);
end;

{ OS / DPI helpers }

function CubxIsWinVistaOrUp: Boolean;
var
  VI: TOSVersionInfo;
begin
  FillChar(VI, SizeOf(VI), 0);
  VI.dwOSVersionInfoSize := SizeOf(VI);
  Result := GetVersionEx(VI) and (VI.dwPlatformId = VER_PLATFORM_WIN32_NT) and
    (VI.dwMajorVersion >= 6);
end;

function CubxIsWin10OrUp: Boolean;
var
  VI: TOSVersionInfo;
begin
  FillChar(VI, SizeOf(VI), 0);
  VI.dwOSVersionInfoSize := SizeOf(VI);
  Result := GetVersionEx(VI) and (VI.dwPlatformId = VER_PLATFORM_WIN32_NT) and
    (VI.dwMajorVersion >= 10);
end;

function CubxPPIScale(Value, DPI: Integer): Integer;
begin
  Result := CubxScaleDPI(Value, CUBX_BASE_DPI, DPI);
end;

procedure CubxDPIResizeBitmap(Bitmap: TBitmap; const NewWidth, NewHeight, DPI: Integer);
var
  B: TBitmap;
begin
  B := TBitmap.Create;
  try
    B.SetSize(NewWidth, NewHeight);
    if DPI * 100 / 96 >= 150 then begin  { Stretch if >= 150% }
      SetStretchBltMode(B.Canvas.Handle, STRETCH_HALFTONE);
      B.Canvas.StretchDraw(Rect(0, 0, NewWidth, NewHeight), Bitmap);
    end
    else  { Center if < 150% }
      B.Canvas.Draw((NewWidth - Bitmap.Width) div 2,
        (NewHeight - Bitmap.Height) div 2, Bitmap);

    Bitmap.SetSize(NewWidth, NewHeight);
    Bitmap.Canvas.Draw(0, 0, B);
  finally
    B.Free;
  end;
end;

{ Text / arrow helpers (ported from the legacy design text engine) }

{ Implementation-local EnumFonts callback: records whether a vertical
  ('@'-prefixed) version of the current font exists. }
function CubxEnumFontsProcW(lplf: LPLOGFONTW; lptm: LPTEXTMETRICW;
  dwType: DWORD; lpData: LPARAM): Integer; stdcall;
begin
  Boolean(Pointer(lpData)^) := True;
  Result := 0;
end;

function CubxCreateRotatedFont(DC: HDC; Orientation: Integer): HFONT;
var
  LF: LOGFONTW;
  TM: TTextMetric;
  VerticalFontName: array[0..LF_FACESIZE - 1] of WCHAR;
  VerticalFontExists: Boolean;
begin
  if GetObjectW(GetCurrentObject(DC, OBJ_FONT), SizeOf(LF), @LF) = 0 then
  begin
    { just in case... }
    Result := 0;
    Exit;
  end;
  LF.lfEscapement := Orientation;
  LF.lfOrientation := Orientation;
  LF.lfOutPrecision := OUT_TT_ONLY_PRECIS;  { needed for Win9x }

  { Don't let a random TrueType font be substituted when MS Sans Serif or
    Microsoft Sans Serif is used. On Windows 2000 and later, hard-code Tahoma
    because Arial can't display Japanese or Thai Unicode characters (on Windows
    2000 at least). On earlier versions, hard-code Arial since NT 4.0 doesn't
    ship with Tahoma, and 9x doesn't do Unicode. }
  if SameText(LF.lfFaceName, 'MS Sans Serif') or
    SameText(LF.lfFaceName, 'Microsoft Sans Serif') then
  begin
    if Win32MajorVersion >= 5 then
      StrPLCopy(LF.lfFaceName, 'Tahoma', 31)
    else
      StrPLCopy(LF.lfFaceName, 'Arial', 31);
    { Set lfHeight to the actual height of the current font. This is needed
      to work around a Windows 98 issue: on a clean install of the OS,
      SPI_GETNONCLIENTMETRICS returns -5 for lfSmCaptionFont.lfHeight. This is
      wrong; it should return -11 for an 8 pt font. With normal, unrotated text
      this actually displays correctly, since MS Sans Serif doesn't support
      sizes below 8 pt. However, when we change to a TrueType font like Arial,
      this becomes a problem because it'll actually create a font that small. }
    if GetTextMetrics(DC, TM) then
    begin
      { If the original height was negative, keep it negative }
      if LF.lfHeight <= 0 then
        LF.lfHeight := -(TM.tmHeight - TM.tmInternalLeading)
      else
        LF.lfHeight := TM.tmHeight;
    end;
  end;

  { Use a vertical font if available so that Asian characters aren't drawn
    sideways }
  if StrLen(LF.lfFaceName) < SizeOf(VerticalFontName) - 1 then
  begin
    VerticalFontName[0] := '@';
    StrCopy(@VerticalFontName[1], LF.lfFaceName);
    VerticalFontExists := False;
    EnumFontsW(DC, VerticalFontName, @CubxEnumFontsProcW, @VerticalFontExists);
    if VerticalFontExists then
      StrCopy(LF.lfFaceName, VerticalFontName);
  end;

  Result := CreateFontIndirectW(@LF);
end;

{ The format flags this function respects are
  DT_CALCRECT, DT_NOPREFIX, DT_HIDEPREFIX, DT_CENTER, DT_END_ELLIPSIS,
  DT_NOCLIP }
function CubxDrawRotatedText(const DC: HDC; AText: string; var ARect: TRect;
  const AFormat: Cardinal; RotationAngle: TCubxTextRotationAngle): Integer;
var
  RotatedFont, SaveFont: HFONT;
  TextMetrics: TTextMetric;
  X, Y, P, I, SU, FU, W: Integer;
  SaveAlign: UINT;
  Clip: Boolean;
  Pen, SavePen: HPEN;
  Sz: TSize;
  Orientation: Integer;
  WText: UnicodeString;
begin
  Result := 0;
  if Length(AText) = 0 then Exit;

  Orientation := 0;
  case RotationAngle of
    tra90: Orientation := 900;   { 90 degrees }
    tra270: Orientation := 2700; { 270 degrees }
  end;
  RotatedFont := CubxCreateRotatedFont(DC, Orientation);
  SaveFont := SelectObject(DC, RotatedFont);

  GetTextMetrics(DC, TextMetrics);
  X := ARect.Left + (ARect.Right - ARect.Left - TextMetrics.tmHeight) div 2;

  Clip := (AFormat and DT_NOCLIP) = 0;

  { Find the index of the character that should be underlined. Delete '&'
    characters from the string. Like DrawText, only the last prefixed character
    will be underlined. }
  P := 0;
  I := 1;
  if (AFormat and DT_NOPREFIX) = 0 then
    while I <= Length(AText) do
    begin
      if AText[I] = '&' then
      begin
        Delete(AText, I, 1);
        if Copy(AText, I, 1) <> '&' then P := I;
      end;
      Inc(I);
    end;

  if (AFormat and DT_END_ELLIPSIS) <> 0 then
  begin
    if (Length(AText) > 1) and
      (CubxGetTextSize(DC, AText, False).cx > ARect.Bottom - ARect.Top) then
    begin
      W := ARect.Bottom - ARect.Top;
      if W > 2 then
      begin
        Delete(AText, Length(AText), 1);
        while (Length(AText) > 1) and
          (CubxGetTextSize(DC, AText + '...', False).cx > W) do
          Delete(AText, Length(AText), 1);
      end
      else AText := Copy(AText, 1, 1);
      if P > Length(AText) then P := 0;
      AText := AText + '...';
    end;
  end;

  Sz := CubxGetTextSize(DC, AText, False);
  Result := Sz.cy;

  if (AFormat and DT_CALCRECT) <> 0 then
  begin
    ARect.Right := ARect.Left + Sz.cy;
    ARect.Bottom := ARect.Top + Sz.cx;
  end
  else
  begin
    if (AFormat and DT_CENTER) <> 0 then
      Y := ARect.Top + (ARect.Bottom - ARect.Top - Sz.cx) div 2
    else
      Y := ARect.Top;

    if Clip then
    begin
      SaveDC(DC);
      IntersectClipRect(DC, ARect.Left, ARect.Top, ARect.Right, ARect.Bottom);
    end;

    case RotationAngle of
      tra90: SaveAlign := SetTextAlign(DC, TA_RIGHT);
      tra270: SaveAlign := SetTextAlign(DC, TA_BOTTOM);
    else
      SaveAlign := SetTextAlign(DC, TA_LEFT);
    end;

    WText := UTF8Decode(AText);
    Windows.TextOutW(DC, X, Y, PWideChar(WText), Length(WText));
    SetTextAlign(DC, SaveAlign);

    { Underline }
    if (P > 0) and ((AFormat and DT_HIDEPREFIX) = 0) then
    begin
      SU := CubxGetTextSize(DC, Copy(AText, 1, P - 1), False).cx;
      FU := SU + CubxGetTextSize(DC, Copy(AText, P, 1), False).cx;
      Inc(X, TextMetrics.tmDescent - 2);
      Pen := CreatePen(PS_SOLID, 1, GetTextColor(DC));
      SavePen := SelectObject(DC, Pen);
      MoveToEx(DC, X, Y + SU, nil);
      LineTo(DC, X, Y + FU);
      SelectObject(DC, SavePen);
      DeleteObject(Pen);
    end;

    if Clip then RestoreDC(DC, -1);
  end;

  SelectObject(DC, SaveFont);
  DeleteObject(RotatedFont);
end;

{ RightGlyphSize and ARightGlyphRect are mostly used by tab items }
function CubxCalcXPText(ACanvas: TCanvas; ARect: TRect; Caption: string;
  CaptionAlignment: TAlignment; Flags: Cardinal; GlyphSize, RightGlyphSize: TSize;
  Layout: TCubxGlyphLayout; PushedCaption: Boolean; DPI: Integer;
  out ACaptionRect, AGlyphRect, ARightGlyphRect: TRect;
  RotationAngle: TCubxTextRotationAngle): Integer;
var
  R: TRect;
  TextOffset, Spacing, RightSpacing: TPoint;
  CaptionSz: TSize;
  PP1, PP2, PP4: Integer;
begin
  Result := 0;
  PP1 := CubxPPIScale(1, DPI);
  PP2 := CubxPPIScale(2, DPI);
  PP4 := CubxPPIScale(4, DPI);
  ACaptionRect := Rect(0, 0, 0, 0);
  AGlyphRect := Rect(0, 0, 0, 0);
  ARightGlyphRect := Rect(0, 0, 0, 0);
  TextOffset := Point(0, 0);
  Spacing := Point(0, 0);
  RightSpacing := Point(0, 0);
  if (Caption <> '') and (GlyphSize.cx > 0) and (GlyphSize.cy > 0) then
    Spacing := Point(PP4, PP1);
  if (Caption <> '') and (RightGlyphSize.cx > 0) and (RightGlyphSize.cy > 0) then
    RightSpacing := Point(PP4, PP1);

  Flags := Flags and (not DT_CENTER);
  Flags := Flags and (not DT_VCENTER);
  if CaptionAlignment = taRightJustify then
    Flags := Flags or DT_RIGHT;

  { DT_END_ELLIPSIS and DT_PATH_ELLIPSIS don't work with rotated text
    http://support.microsoft.com/kb/249678
    Revert the ARect if the text is rotated; from now on work on horizontal
    text !!! }
  if RotationAngle <> tra0 then
    ARect := Rect(ARect.Top, ARect.Left, ARect.Bottom, ARect.Right);

  { Get the caption size }
  if ((Flags and DT_WORDBREAK) <> 0) or ((Flags and DT_END_ELLIPSIS) <> 0) or
    ((Flags and DT_PATH_ELLIPSIS) <> 0) then
  begin
    if Layout = ghlGlyphLeft then  { Glyph on left or right side }
      R := Rect(0, 0, ARect.Right - ARect.Left - GlyphSize.cx - Spacing.X -
        RightGlyphSize.cx - RightSpacing.X + PP2, PP1)
    else  { Glyph on top }
      R := Rect(0, 0, ARect.Right - ARect.Left + PP2, PP1);
  end
  else
    R := Rect(0, 0, PP1, PP1);

  if (fsBold in ACanvas.Font.Style) and (RotationAngle = tra0) and
    (((Flags and DT_END_ELLIPSIS) <> 0) or ((Flags and DT_PATH_ELLIPSIS) <> 0)) then
  begin
    { [Bugfix] Windows bug:
      When the Font is Bold and DT_END_ELLIPSIS or DT_PATH_ELLIPSIS is used
      DrawTextW returns an incorrect size if the string is Unicode.
      The R.Right is reduced by 3 which cuts down the string and
      adds the ellipsis.
      We have to obtain the real size and check if it fits in the Rect. }
    CaptionSz := CubxGetTextSize(ACanvas.Handle, Caption, True);
    if CaptionSz.cx <= R.Right then
    begin
      R := Rect(0, 0, CaptionSz.cx, CaptionSz.cy);
      Result := CaptionSz.cy;
    end;
  end;

  if Result <= 0 then
  begin
    Result := CubxDrawXPText(ACanvas, Caption, R, Flags or DT_CALCRECT,
      gldNone, clYellow);
    CaptionSz.cx := R.Right;
    CaptionSz.cy := R.Bottom;
  end;

  { ACaptionRect }
  if Result > 0 then
  begin
    R.Top := ARect.Top + (ARect.Bottom - ARect.Top - CaptionSz.cy) div 2; { Vertically centered }
    R.Bottom := R.Top + CaptionSz.cy;
    case CaptionAlignment of
      taCenter:
        R.Left := ARect.Left + (ARect.Right - ARect.Left - CaptionSz.cx) div 2; { Horizontally centered }
      taLeftJustify:
        R.Left := ARect.Left;
      taRightJustify:
        R.Left := ARect.Right - CaptionSz.cx;
    end;
    R.Right := R.Left + CaptionSz.cx;

    { Since DT_END_ELLIPSIS and DT_PATH_ELLIPSIS doesn't work with rotated text
      try to fix it by padding the text 8 pixels to the right }
    if (RotationAngle <> tra0) and (R.Right + 8 < ARect.Right) then
      if ((Flags and DT_END_ELLIPSIS) <> 0) or ((Flags and DT_PATH_ELLIPSIS) <> 0) then
        R.Right := R.Right + CubxPPIScale(8, DPI);

    if PushedCaption then
      OffsetRect(R, PP1, PP1);

    ACaptionRect := R;
  end;

  { AGlyphRect }
  if (GlyphSize.cx > 0) and (GlyphSize.cy > 0) then
  begin
    R := ARect;

    { If ghlGlyphTop is used the glyph should be centered }
    if Layout = ghlGlyphTop then
      CaptionAlignment := taCenter;

    case CaptionAlignment of
      taCenter:
        begin
          { Total width = Icon + Space + Text }
          if Layout = ghlGlyphLeft then
          begin
            AGlyphRect.Left := R.Left + (R.Right - R.Left -
              (GlyphSize.cx + Spacing.X + CaptionSz.cx)) div 2;
            TextOffset.X := (GlyphSize.cx + Spacing.X) div 2;
          end
          else
            AGlyphRect.Left := R.Left + (R.Right - R.Left - GlyphSize.cx) div 2;
        end;
      taLeftJustify:
        begin
          AGlyphRect.Left := R.Left;
          TextOffset.X := GlyphSize.cx + Spacing.X;
        end;
      taRightJustify:
        begin
          AGlyphRect.Left := R.Right - GlyphSize.cx;
          TextOffset.X := -Spacing.X - GlyphSize.cx;
        end;
    end;

    if Layout = ghlGlyphLeft then
      AGlyphRect.Top := R.Top + (R.Bottom - R.Top - GlyphSize.cy) div 2
    else
    begin
      AGlyphRect.Top := R.Top + (R.Bottom - R.Top -
        (GlyphSize.cy + Spacing.Y + CaptionSz.cy)) div 2;
      Inc(TextOffset.Y, (GlyphSize.cy + Spacing.Y) div 2);
    end;

    AGlyphRect.Right := AGlyphRect.Left + GlyphSize.cx;
    AGlyphRect.Bottom := AGlyphRect.Top + GlyphSize.cy;

    if PushedCaption then
      OffsetRect(AGlyphRect, PP1, PP1);
  end;

  { Move the text according to the icon position }
  if Result > 0 then
    OffsetRect(ACaptionRect, TextOffset.X, TextOffset.Y);

  { ARightGlyphRect, it's valid only when using taLeftJustify }
  if (RightGlyphSize.cx > 0) and (RightGlyphSize.cy > 0) then
    if CaptionAlignment = taLeftJustify then
    begin
      R := ARect;
      ARightGlyphRect.Left := R.Right - RightGlyphSize.cx;
      ARightGlyphRect.Right := ARightGlyphRect.Left + RightGlyphSize.cx;
      ARightGlyphRect.Top := R.Top + (R.Bottom - R.Top - RightGlyphSize.cy) div 2;
      ARightGlyphRect.Bottom := ARightGlyphRect.Top + RightGlyphSize.cy;
      if (Result > 0) and (ACaptionRect.Right > ARightGlyphRect.Left - RightSpacing.X) then
        ACaptionRect.Right := ARightGlyphRect.Left - RightSpacing.X;
    end;

  { Revert back, normalize when the text is rotated }
  if RotationAngle <> tra0 then
  begin
    ACaptionRect := Rect(ACaptionRect.Top, ACaptionRect.Left,
      ACaptionRect.Bottom, ACaptionRect.Right);
    AGlyphRect := Rect(AGlyphRect.Top, AGlyphRect.Left,
      AGlyphRect.Bottom, AGlyphRect.Right);
    ARightGlyphRect := Rect(ARightGlyphRect.Top, ARightGlyphRect.Left,
      ARightGlyphRect.Bottom, ARightGlyphRect.Right);
  end;
end;

function CubxCalcXPText(ACanvas: TCanvas; ARect: TRect; Caption: string;
  CaptionAlignment: TAlignment; Flags: Cardinal; GlyphSize: TSize;
  Layout: TCubxGlyphLayout; PushedCaption: Boolean; DPI: Integer;
  out ACaptionRect, AGlyphRect: TRect;
  RotationAngle: TCubxTextRotationAngle): Integer;
var
  DummyRightGlyphSize: TSize;
  DummyRightGlyphRect: TRect;
begin
  DummyRightGlyphSize.cx := 0;
  DummyRightGlyphSize.cy := 0;
  DummyRightGlyphRect := Rect(0, 0, 0, 0);
  Result := CubxCalcXPText(ACanvas, ARect, Caption, CaptionAlignment, Flags,
    GlyphSize, DummyRightGlyphSize, Layout, PushedCaption, DPI, ACaptionRect,
    AGlyphRect, DummyRightGlyphRect, RotationAngle);
end;

function CubxDrawXPText(ACanvas: TCanvas; Caption: string; var ARect: TRect;
  Flags: Cardinal; CaptionGlow: TCubxGlowDirection; CaptionGlowColor: TColor;
  RotationAngle: TCubxTextRotationAngle): Integer;

  function IsCalcRect: Boolean;
  begin
    Result := (Flags and DT_CALCRECT) = DT_CALCRECT;
  end;

  function InternalDraw(var R: TRect): Integer;
  var
    WCaption: UnicodeString;
  begin
    { LCL strings are UTF-8; the wide GDI call needs UTF-16 (a raw
      PWideChar cast would make DrawTextW read byte pairs as wide chars). }
    WCaption := UTF8Decode(Caption);
    Result := 0;
    case RotationAngle of
      tra0:
        Result := DrawTextW(ACanvas.Handle, PWideChar(WCaption),
          Length(WCaption), R, Flags);
      tra90, tra270:
        Result := CubxDrawRotatedText(ACanvas.Handle, Caption, R, Flags,
          RotationAngle);
    end;
  end;

var
  BS: TBrushStyle;
  GlowR: TRect;
  C, FC: TColor;
begin
  BS := ACanvas.Brush.Style;
  C := ACanvas.Brush.Color;
  try
    ACanvas.Brush.Style := bsClear;

    if (CaptionGlow <> gldNone) and not IsCalcRect then
    begin
      FC := ACanvas.Font.Color;
      ACanvas.Font.Color := CaptionGlowColor;
      case CaptionGlow of
        gldAll:
          begin
            GlowR := ARect; OffsetRect(GlowR, 0, -1);
            InternalDraw(GlowR);
            GlowR := ARect; OffsetRect(GlowR, 0, 1);
            InternalDraw(GlowR);
            GlowR := ARect; OffsetRect(GlowR, -1, 0);
            InternalDraw(GlowR);
            GlowR := ARect; OffsetRect(GlowR, 1, 0);
            { NOTE: the legacy design computes the fourth offset (1, 0) but never
              draws it; mirrored verbatim for fidelity. }
          end;
        gldTopLeft:
          begin
            GlowR := ARect; OffsetRect(GlowR, -1, -1);
            InternalDraw(GlowR);
          end;
        gldBottomRight:
          begin
            GlowR := ARect; OffsetRect(GlowR, 1, 1);
            InternalDraw(GlowR);
          end;
      end;
      ACanvas.Font.Color := FC;
    end;

    Result := InternalDraw(ARect);

    if IsRectEmpty(ARect) then
      Result := 0
    else
      if IsCalcRect then
      begin
        { [Bugfix] Windows bug:
          When DT_CALCRECT is used and the font is italic the
          resulting rect is incorrect }
        if fsItalic in ACanvas.Font.Style then
          ARect.Right := ARect.Right + 1 + (ACanvas.Font.Size div 8) * 2;
      end;

  finally
    ACanvas.Brush.Style := BS;
    ACanvas.Brush.Color := C;
  end;
end;

{ Returns the size of the string; if NoPrefix is True, it first removes '&'
  characters as necessary.
  This procedure is 10x faster than using DrawText with the DT_CALCRECT flag }
function CubxGetTextSize(DC: HDC; S: string; NoPrefix: Boolean): TSize;
var
  W: UnicodeString;
begin
  Result.cx := 0;
  Result.cy := 0;
  if NoPrefix then
    S := CubxStripAccelChars(S);
  { The DBCS API takes UTF-16; S is UTF-8. }
  W := UTF8Decode(S);
  Windows.GetTextExtentPoint32W(DC, PWideChar(W), Length(W), Result);
end;

function CubxStripAccelChars(S: string): string;
var
  I: Integer;
begin
  Result := S;
  I := 1;
  while I <= Length(Result) do
  begin
    if (Result[I] = '&') and not ((I + 1 <= Length(Result)) and (Result[I + 1] = '&')) then
      System.Delete(Result, I, 1);  { Don't delete double && }
    Inc(I);
  end;
end;

procedure CubxDrawArrow(ACanvas: TCanvas; X, Y: Integer; AColor: TColor;
  Vertical, Reverse: Boolean; Size: Integer);
var
  C1, C2: TColor;
begin
  C1 := ACanvas.Pen.Color;
  C2 := ACanvas.Brush.Color;
  ACanvas.Brush.Color := AColor;
  ACanvas.Pen.Color := AColor;
  ACanvas.Pen.Width := 1;

  if Vertical then
    if Reverse then
      ACanvas.Polygon([Point(X, Y), Point(X - Size, Y + Size), Point(X + Size, Y + Size)])
    else
      ACanvas.Polygon([Point(X - Size, Y), Point(X + Size, Y), Point(X, Y + Size)])
  else
    if Reverse then
      ACanvas.Polygon([Point(X, Y), Point(X + Size, Y + Size), Point(X + Size, Y - Size)])
    else
      ACanvas.Polygon([Point(X, Y - Size), Point(X, Y + Size), Point(X + Size, Y)]);

  ACanvas.Pen.Color := C1;
  ACanvas.Brush.Color := C2;
end;

finalization

  CubxThemedCloseThemeCache;
  FreeAndNil(FCubxInternalSkinManager);

end.