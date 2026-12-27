# CubxControls

Skin-aware standard controls: panel, group box, label/text object, buttons, check/radio controls, progress bar and track bar.

**Source:** `source/CubxControls.pas`  
**Uses (interface):** Windows, SysUtils, Classes, Graphics, Controls, ComCtrls, Forms, ActnList, ImgList, Menus, StdCtrls, ExtCtrls, LCLType, LMessages, CubxDpi, CubxCommon, CubxToolbar, CubxSkins, CubxSkinItems

**Public types/classes declared:** `TCubxPanelBorder`, `TCubxProgressCaption`, `TCubxTickMark`, `TCubxCanResizeEvent`, `TCubxCustomPanel`, `TCubxPanel`, `TCubxCustomGroupBox`, `TCubxGroupBox`, `TCubxTextObject`, `TCubxTextObjectActionLink`, `TCubxCustomLabel`, `TCubxLabel`, `TCubxButtonControl`, `TCubxCustomCheckButton`, `TCubxCustomCheckBox`, `TCubxCheckBox`, `TCubxCustomRadioButton`, `TCubxRadioButton`, `TCubxCustomRadioGroup`, `TCubxRadioGroup`, `TCubxCustomButton`, `TCubxButton`, `TCubxCustomSpeedButton`, `TCubxSpeedButton`, `TCubxProgressBarChangeEvent`, `TCubxCustomProgressBar`, `TCubxProgressBar`, `TCubxTrackBar`

**Unit routines:** `CubxDrawXPPanel`, `CubxDrawXPPanelBorder`, `CubxDrawXPGroupBox`, `CubxDrawXPButton`, `CubxDrawXPCheckBoxGlyph`, `CubxDrawXPRadioButtonGlyph`, `CubxDrawXPProgressBar`, `CubxDrawXPTrackBar`, `CubxDrawFocusRect`, `CubxDrawParentBackground`, `CubxDrawXPListItemBackground`, `CubxGetControlTextHeight`, `CubxGetControlTextSize`

## Interface declarations

```pascal
uses
  Windows, SysUtils, Classes, Graphics, Controls, ComCtrls, Forms,
  ActnList, ImgList, Menus, StdCtrls, ExtCtrls, LCLType, LMessages,
  CubxDpi, CubxCommon, CubxToolbar, CubxSkins, CubxSkinItems;

const

  CubxStatesCount = 4;

  CubxInitRepeatPause = 400;

  CubxRepeatPause = 100;

  CM_CUBXGROUPINDEXUPDATE = WM_APP + 2222;

  CM_CUBXCONTROLSINVALIDATE = WM_APP + 3333;

type
  TCubxPanelBorder = (
    pbrRaised,
    pbrDoubleRaised,
    pbrSunken,
    pbrDoubleSunken,
    pbrBumped,
    pbrEtched,
    pbrFramed
  );

  TCubxProgressCaption = (
    pctNone,
    pctDefault,
    pctPercentage,
    pctProgress
  );

  TCubxTickMark = (
    tmxBottomRight,
    tmxTopLeft,
    tmxBoth,
    tmxCenter
  );

  TCubxCanResizeEvent = procedure(Sender: TObject; var NewSize: Integer;
    var Accept: Boolean) of object;

  TCubxCustomPanel = class(TCubxSkinCustomContainer)
  private
    FBorderType: TCubxPanelBorder;
    FTBXStyleBackground: Boolean;
    procedure SetBorderType(const Value: TCubxPanelBorder);

    procedure SetStyleBackground(const Value: Boolean);
  protected
    procedure AdjustClientRect(var Rect: TRect); override;
    procedure DrawBackground(ACanvas: TCanvas; ARect: TRect); override;
    property BorderType: TCubxPanelBorder read FBorderType
      write SetBorderType default pbrEtched;
    property TBXStyleBackground: Boolean read FTBXStyleBackground
      write SetStyleBackground default False;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Caption;
    property Hint;
    property Color;
  end;

  TCubxPanel = class(TCubxCustomPanel)
  private
    FAlignment: TAlignment;
    FHotTracking: Boolean;
    FHotTrack: Boolean;

    FChildFocused: Boolean;
    FShowCaption: Boolean;
    FVerticalAlignment: TVerticalAlignment;
    procedure SetVerticalAlignment(const Value: TVerticalAlignment);
    procedure SetAlignment(const Value: TAlignment);
    procedure SetHotTrack(const Value: Boolean);
    procedure SetHotTracking(const Value: Boolean);
    procedure SetShowCaption(const Value: Boolean);
    procedure CMMouseEnter(var Message: TLMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TLMessage); message CM_MOUSELEAVE;
  protected
    procedure DrawBackground(ACanvas: TCanvas; ARect: TRect); override;
  public
    property HotTracking: Boolean read FHotTracking;
    constructor Create(AOwner: TComponent); override;
  published
    property Align;
    property Anchors;
    property AutoSize;
    property BiDiMode;
    property Constraints;
    property UseDockManager;
    property DockSite;
    property DragCursor;
    property DragKind;
    property DragMode;
    property Enabled;
    property Font;
    property ParentBiDiMode;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property Visible;
    property OnAlignInsertBefore;
    property OnAlignPosition;
    property OnClick;
    property OnConstrainedResize;
    property OnContextPopup;
    property OnDockDrop;
    property OnDockOver;
    property OnDblClick;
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

    property Alignment: TAlignment read FAlignment write SetAlignment
      default taCenter;
    property Borders;
    property BorderType;
    property HotTrack: Boolean read FHotTrack write SetHotTrack
      default False;
    property ShowCaption: Boolean read FShowCaption write SetShowCaption
      default False;
    property TBXStyleBackground;
    property VerticalAlignment: TVerticalAlignment
      read FVerticalAlignment write SetVerticalAlignment
      default taVerticalCenter;
    property OnDrawBackground;
  end;

  TCubxCustomGroupBox = class(TCubxCustomPanel)
  protected
    procedure AdjustClientRect(var Rect: TRect); override;
    procedure DrawBackground(ACanvas: TCanvas; ARect: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TCubxGroupBox = class(TCubxCustomGroupBox)
  published
    property Align;
    property Anchors;
    property BiDiMode;
    property Color;
    property Constraints;
    property UseDockManager;
    property DockSite;
    property DragCursor;
    property DragKind;
    property DragMode;
    property Enabled;
    property Font;
    property ParentBiDiMode;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property Visible;
    property OnAlignInsertBefore;
    property OnAlignPosition;
    property OnClick;
    property OnConstrainedResize;
    property OnContextPopup;
    property OnDockDrop;
    property OnDockOver;
    property OnDblClick;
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

    property Borders;
    property BorderType;
    property TBXStyleBackground;
    property OnDrawBackground;
  end;

  TCubxTextObject = class;

  TCubxTextObjectActionLink = class(TControlActionLink)
  protected

    FTextClient: TCubxTextObject;
    procedure AssignClient(AClient: TObject); override;
    procedure SetChecked(Value: Boolean); override;
    procedure SetImageIndex(Value: Integer); override;
  public

    function IsCheckedLinked: Boolean; override;
    function IsImageIndexLinked: Boolean; override;
  end;

  TCubxTextObject = class(TCustomControl)
  private
    FAlignment: TAlignment;
    FCaptionGlow: TCubxGlowDirection;
    FCaptionGlowColor: TColor;
    FCaptionRoatationAngle: TCubxTextRotationAngle;
    FChecked: Boolean;
    FDisabledIconCorrection: Boolean;
    FDrawPushedCaption: Boolean;
    FGlyphLayout: TCubxGlyphLayout;
    FImages: TCustomImageList;
    FImageChangeLink: TChangeLink;
    FImageIndex: TImageIndex;
    FLinkText: string;
    FLinkTextParams: string;
    FMouseInControl: Boolean;
    FPushed: Boolean;
    FSpaceAsClick: Boolean;
    FShowAccelChar: Boolean;
    FUpdating: Boolean;
    FWrapping: TCubxTextWrapping;
    FOnDraw: TCubxDrawEvent;
    FOnDrawCaption: TCubxDrawTextEvent;
    FOnDrawHint: TCubxDrawHintEvent;
    FOnGetImageIndex: TCubxGetImageIndexEvent;
    FOnMouseEnter: TNotifyEvent;
    FOnMouseLeave: TNotifyEvent;
    procedure ImageListChange(Sender: TObject);
    function IsImageIndexStored: Boolean;
    procedure UpdateTracking(ForceMouseLeave: Boolean = False);
    procedure SetAlignment(const Value: TAlignment);
    procedure SetCaptionGlow(const Value: TCubxGlowDirection);
    procedure SetCaptionGlowColor(const Value: TColor);
    procedure SetCaptionRoatationAngle(const Value: TCubxTextRotationAngle);
    procedure SetGlyphLayout(const Value: TCubxGlyphLayout);
    procedure SetImageIndex(const Value: TImageIndex);
    procedure SetImages(const Value: TCustomImageList);
    procedure SetShowAccelChar(Value: Boolean);
    procedure SetWrapping(Value: TCubxTextWrapping);
    procedure CMEnabledChanged(var Message: TLMessage);
      message CM_ENABLEDCHANGED;
    procedure CMFontChanged(var Message: TLMessage);
      message CM_FONTCHANGED;
    procedure CMHintShow(var Message: TCMHintShow); message CM_HINTSHOW;
    procedure CMMouseEnter(var Message: TLMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TLMessage); message CM_MOUSELEAVE;
    procedure CMTextChanged(var Message: TLMessage); message CM_TEXTCHANGED;
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
    procedure WMKillFocus(var Message: TLMKillFocus); message LM_KILLFOCUS;
    procedure WMSetFocus(var Message: TLMSetFocus); message LM_SETFOCUS;
    procedure WMSetCursor(var Message: TLMSetCursor); message LM_SETCURSOR;
    procedure WMSkinChange(var Message: TLMessage);
      message WM_CUBXSKINCHANGE;
  protected

    procedure AdjustFont(AFont: TFont); virtual;
    procedure AdjustBounds;
    procedure DoDrawHint(AHintBitmap: Graphics.TBitmap; var AHint: string;
      var PaintDefault: Boolean); virtual;
    function DoDrawItem(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage): Boolean; virtual;
    function DoDrawText(ACanvas: TCanvas; var ARect: TRect;
      Flags: Longint): Integer; virtual;
    procedure DoGetImageIndex(var AImageList: TCustomImageList;
      var AImageIndex: Integer); virtual;
    procedure DoInternalGlyphDraw(ACanvas: TCanvas; AGlyphRect: TRect);
      virtual;
    function GetFocusRect(R, TextR, GlyphR: TRect): TRect; virtual;
    function GetTextMargins: TRect; virtual;
    function IsImageIndexValid: Boolean;
    procedure Paint; override;

    function CanAutoSize(var NewWidth, NewHeight: Integer): Boolean; override;
    procedure DoAdjustBounds(var NewWidth, NewHeight: Integer); virtual;

    function GetFocused: Boolean; virtual;
    function GetPushed: Boolean; virtual;
    procedure DoMouseEnter; virtual;
    procedure DoMouseLeave; virtual;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X,
      Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X,
      Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; Shift: TShiftState); override;

    procedure ActionChange(Sender: TObject; CheckDefaults: Boolean); override;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure ExecuteLink; virtual;
    function GetActionLinkClass: TControlActionLinkClass; override;
    function GetChecked: Boolean; virtual;
    procedure SetChecked(Value: Boolean); virtual;
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation);
      override;

    property AutoSize default True;
    property Checked: Boolean read GetChecked write SetChecked
      default False;
    property CaptionGlow: TCubxGlowDirection read FCaptionGlow
      write SetCaptionGlow default gldNone;
    property CaptionGlowColor: TColor read FCaptionGlowColor
      write SetCaptionGlowColor default clYellow;
    property CaptionRoatationAngle: TCubxTextRotationAngle
      read FCaptionRoatationAngle write SetCaptionRoatationAngle
      default tra0;
    property DrawPushedCaption: Boolean read FDrawPushedCaption
      write FDrawPushedCaption default False;
    property DisabledIconCorrection: Boolean read FDisabledIconCorrection
      write FDisabledIconCorrection default True;
    property GlyphLayout: TCubxGlyphLayout read FGlyphLayout
      write SetGlyphLayout default ghlGlyphLeft;
    property Images: TCustomImageList read FImages write SetImages;
    property ImageIndex: TImageIndex read FImageIndex write SetImageIndex
      stored IsImageIndexStored default -1;
    property LinkText: string read FLinkText write FLinkText;
    property LinkTextParams: string read FLinkTextParams
      write FLinkTextParams;
    property ShowAccelChar: Boolean read FShowAccelChar
      write SetShowAccelChar default True;
    property SpaceAsClick: Boolean read FSpaceAsClick
      write FSpaceAsClick default False;
    property Wrapping: TCubxTextWrapping read FWrapping write SetWrapping
      default twNone;
    property OnDraw: TCubxDrawEvent read FOnDraw write FOnDraw;
    property OnDrawCaption: TCubxDrawTextEvent read FOnDrawCaption
      write FOnDrawCaption;
    property OnDrawHint: TCubxDrawHintEvent read FOnDrawHint
      write FOnDrawHint;
    property OnGetImageIndex: TCubxGetImageIndexEvent read FOnGetImageIndex
      write FOnGetImageIndex;
    property OnMouseEnter: TNotifyEvent read FOnMouseEnter
      write FOnMouseEnter;
    property OnMouseLeave: TNotifyEvent read FOnMouseLeave
      write FOnMouseLeave;
    property TabStop default True;
    property ParentColor default False;
  public

    property Alignment: TAlignment read FAlignment write SetAlignment
      default taLeftJustify;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function CanFocus: Boolean; override;
    procedure Click; override;
    procedure GetSize(out TotalR, TextR, GlyphR: TRect); virtual;
    function GetTextFlags: Cardinal;
    function GetGlyphSize: TSize; virtual;
    property Canvas;
    property MouseInControl: Boolean read FMouseInControl;
    property Pushed: Boolean read GetPushed;
  published
    property Caption;
    property Hint;
    property Color default clNone;
  end;

  TCubxCustomLabel = class(TCubxTextObject)
  private
    FFocusControl: TWinControl;
    FUnderline: Boolean;
    FUnderlineColor: TColor;
    procedure SetFocusControl(const Value: TWinControl);
    procedure SetUnderline(const Value: Boolean);
    procedure SetUnderlineColor(const Value: TColor);
  protected
    procedure AdjustFont(AFont: TFont); override;
    function DoDrawItem(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage): Boolean; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation);
      override;

    property FocusControl: TWinControl read FFocusControl
      write SetFocusControl;
    property Underline: Boolean read FUnderline write SetUnderline
      default False;
    property UnderlineColor: TColor read FUnderlineColor
      write SetUnderlineColor default clBtnShadow;
  public
    constructor Create(AOwner: TComponent); override;
    procedure GetSize(out TotalR: TRect; out TextR: TRect;
      out GlyphR: TRect); override;
  end;

  TCubxLabel = class(TCubxCustomLabel)
  published
    property Action;
    property Align;
    property Anchors;
    property AutoSize;
    property BiDiMode;
    property Color;
    property Constraints;
    property DragCursor;
    property DragKind;
    property DragMode;
    property Enabled;
    property Font;
    property ParentBiDiMode;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowAccelChar;
    property ShowHint;
    property Visible;
    property Wrapping;
    property OnClick;
    property OnContextPopup;
    property OnDblClick;
    property OnDragDrop;
    property OnDragOver;
    property OnEndDock;
    property OnEndDrag;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseMove;
    property OnMouseUp;
    property OnStartDock;
    property OnStartDrag;

    property Alignment;
    property CaptionGlow;
    property CaptionGlowColor;
    property FocusControl;
    property GlyphLayout;
    property Images;
    property ImageIndex;
    property LinkText;
    property LinkTextParams;
    property Underline;
    property UnderlineColor;
    property OnDraw;
    property OnDrawCaption;
    property OnDrawHint;
    property OnGetImageIndex;
  end;

  TCubxButtonControl = class(TCubxTextObject)
  private
    FAllowAllUp: Boolean;
    FGroupIndex: Integer;
    FStateChanged: Boolean;
    procedure SetAllowAllUp(const Value: Boolean);
    procedure SetGroupIndex(const Value: Integer);

    procedure CMGroupIndexUpdate(var Message: TLMessage);
      message CM_CUBXGROUPINDEXUPDATE;
  protected
    function CanUpdateExclusive: Boolean; virtual;
    procedure SetChecked(Value: Boolean); override;
    procedure UpdateExclusive;
    property AllowAllUp: Boolean read FAllowAllUp write SetAllowAllUp
      default False;
    property GroupIndex: Integer read FGroupIndex write SetGroupIndex
      default 0;
    property StateChanged: Boolean read FStateChanged write FStateChanged;
  public
    constructor Create(AOwner: TComponent); override;
    function CanFocus: Boolean; override;
  end;

  TCubxCustomCheckButton = class(TCubxButtonControl)
  protected
    procedure Toggle; virtual;
  public
    function GetGlyphSize: TSize; override;
    procedure GetSize(out TotalR, TextR, GlyphR: TRect); override;
  end;

  TCubxCustomCheckBox = class(TCubxCustomCheckButton)
  private
    FAllowGrayed: Boolean;
    FState: TCheckBoxState;
    procedure SetState(const Value: TCheckBoxState);
  protected
    procedure AdjustFont(AFont: TFont); override;
    procedure DoInternalGlyphDraw(ACanvas: TCanvas;
      AGlyphRect: TRect); override;
    function GetChecked: Boolean; override;
    procedure SetChecked(Value: Boolean); override;
    procedure Toggle; override;
    property AllowGrayed: Boolean read FAllowGrayed write FAllowGrayed
      default False;
    property State: TCheckBoxState read FState write SetState
      default cbUnchecked;
  public
    constructor Create(AOwner: TComponent); override;
    function GetGlyphSize: TSize; override;
    procedure Click; override;
  end;

  TCubxCheckBox = class(TCubxCustomCheckBox)
  published
    property Action;
    property Align;
    property Anchors;
    property AutoSize;
    property BiDiMode;
    property Color;
    property Constraints;
    property DragCursor;
    property DragKind;
    property DragMode;
    property Enabled;
    property Font;
    property ParentBiDiMode;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowAccelChar;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property Visible;
    property Wrapping;
    property OnClick;
    property OnContextPopup;
    property OnDblClick;
    property OnDragDrop;
    property OnDragOver;
    property OnEndDock;
    property OnEndDrag;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnStartDock;
    property OnStartDrag;

    property Alignment;
    property AllowGrayed;
    property CaptionGlow;
    property CaptionGlowColor;
    property Checked;
    property State;
    property OnDraw;
    property OnDrawCaption;
    property OnDrawHint;
    property OnGetImageIndex;
  end;

  TCubxCustomRadioButton = class(TCubxCustomCheckButton)
  private

  protected
    procedure AdjustFont(AFont: TFont); override;
    function CanUpdateExclusive: Boolean; override;
    procedure DoInternalGlyphDraw(ACanvas: TCanvas;
      AGlyphRect: TRect); override;
    procedure SetChecked(Value: Boolean); override;
    procedure Toggle; override;
    property TabStop default False;
  public
    constructor Create(AOwner: TComponent); override;
    function GetGlyphSize: TSize; override;
    procedure Click; override;
  end;

  TCubxRadioButton = class(TCubxCustomRadioButton)
  published
    property Action;
    property Align;
    property Anchors;
    property AutoSize;
    property BiDiMode;
    property Color;
    property Constraints;
    property DragCursor;
    property DragKind;
    property DragMode;
    property Enabled;
    property Font;
    property ParentBiDiMode;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowAccelChar;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property Visible;
    property Wrapping;
    property OnClick;
    property OnContextPopup;
    property OnDblClick;
    property OnDragDrop;
    property OnDragOver;
    property OnEndDock;
    property OnEndDrag;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnStartDock;
    property OnStartDrag;

    property Alignment;
    property CaptionGlow;
    property CaptionGlowColor;
    property Checked;
    property GroupIndex;
    property OnDraw;
    property OnDrawCaption;
    property OnDrawHint;
    property OnGetImageIndex;
  end;

  TCubxCustomRadioGroup = class(TCubxCustomGroupBox)
  private
    FButtons: TList;
    FItems: TStrings;
    FItemIndex: Integer;
    FColumns: Integer;
    FReading: Boolean;
    FUpdating: Boolean;
    function GetButtons(Index: Integer): TCubxRadioButton;
    procedure ArrangeButtons;
    procedure ButtonClick(Sender: TObject);
    procedure ItemsChange(Sender: TObject);
    procedure SetButtonCount(Value: Integer);
    procedure SetColumns(Value: Integer);
    procedure SetItemIndex(Value: Integer);
    procedure SetItems(Value: TStrings);
    procedure UpdateButtons;
    procedure CMEnabledChanged(var Message: TLMessage);
      message CM_ENABLEDCHANGED;
    procedure CMFontChanged(var Message: TLMessage);
      message CM_FONTCHANGED;

    procedure WMSize(var Message: TLMSize); message LM_SIZE;
  protected
    procedure Loaded; override;
    procedure ReadState(Reader: TReader); override;
    property Columns: Integer read FColumns write SetColumns default 1;
    property ItemIndex: Integer read FItemIndex write SetItemIndex
      default -1;
    property Items: TStrings read FItems write SetItems;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure GetChildren(Proc: TGetChildProc; Root: TComponent); override;
    procedure FlipChildren(AllLevels: Boolean); override;
    procedure SetFocus; override;
    property Buttons[Index: Integer]: TCubxRadioButton read GetButtons;
  end;

  TCubxRadioGroup = class(TCubxCustomRadioGroup)
  published
    property Align;
    property Anchors;
    property BiDiMode;
    property Color;
    property Constraints;
    property UseDockManager;
    property DockSite;
    property DragCursor;
    property DragKind;
    property DragMode;
    property Enabled;
    property Font;
    property ParentBiDiMode;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property Visible;

    property OnClick;
    property OnConstrainedResize;
    property OnContextPopup;
    property OnDockDrop;
    property OnDockOver;
    property OnDblClick;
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

    property Borders;
    property BorderType;
    property TBXStyleBackground;
    property OnDrawBackground;

    property Columns;
    property ItemIndex;
    property Items;
  end;

  TCubxCustomButton = class(TCubxButtonControl)
  private
    FBitmap: TBitmap;
    FBitmapTransparent: Boolean;
    FActive: Boolean;
    FCancel: Boolean;
    FDefault: Boolean;
    FDropDownArrow: Boolean;
    FDropDownMenu: TPopupMenu;
    FDropDownMenuVisible: Boolean;
    FFlat: Boolean;
    FModalResult: TModalResult;
    FRepeating: Boolean;
    FRepeatTimer: TTimer;
    FToolbarStyle: Boolean;
    procedure BitmapChanged(Sender: TObject);
    procedure RepeatTimerHandler(Sender: TObject);
    procedure SetBitmap(const Value: TBitmap);
    procedure SetDefault(const Value: Boolean);
    procedure SetDropDownArrow(const Value: Boolean);
    procedure SetDropdownMenu(Value: TPopupMenu);
    procedure SetFlat(const Value: Boolean);

    procedure CMPopupClose(var Message: TLMessage);
      message CM_CUBXPOPUPCLOSE;
    procedure WMCancelMode(var Message: TLMessage);
      message LM_CANCELMODE;
  protected
    FPopupControl: TControl;

    procedure CreateWnd; override;
    procedure AdjustFont(AFont: TFont); override;
    function BitmapValid: Boolean;
    function DoDrawDropDownArrow(ACanvas: TCanvas;
      ARect: TRect): Boolean; virtual;
    function DoDrawItem(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage): Boolean; override;
    function GetFocused: Boolean; override;
    function GetFocusRect(R, TextR, GlyphR: TRect): TRect; override;
    function GetInternalDropDownMenu: TPopupMenu; virtual;
    function GetPushed: Boolean; override;
    function GetTextMargins: TRect; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X,
      Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X,
      Y: Integer); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation);
      override;
    property Alignment default taCenter;
    property Bitmap: TBitmap read FBitmap write SetBitmap;
    property BitmapTransparent: Boolean read FBitmapTransparent
      write FBitmapTransparent default True;
    property DrawPushedCaption;
    property Cancel: Boolean read FCancel write FCancel default False;
    property Default: Boolean read FDefault write SetDefault default False;
    property DropDownArrow: Boolean read FDropDownArrow
      write SetDropDownArrow default True;
    property DropDownMenu: TPopupMenu read FDropDownMenu
      write SetDropdownMenu;
    property Flat: Boolean read FFlat write SetFlat default False;
    property ModalResult: TModalResult read FModalResult write FModalResult
      default 0;
    property Repeating: Boolean read FRepeating write FRepeating
      default False;
    property ToolbarStyle: Boolean read FToolbarStyle write FToolbarStyle
      default False;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Click; override;
    function GetSkinStateRect: TRect;
    function IsDroppedDown: Boolean;
    procedure StopRepeat; virtual;
  end;

  TCubxButton = class(TCubxCustomButton)
  published
    property Action;
    property Align;
    property Anchors;
    property BiDiMode;
    property Color;
    property Constraints;
    property DragCursor;
    property DragKind;
    property DragMode;
    property Enabled;
    property Font;
    property ParentBiDiMode;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowAccelChar;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property Visible;
    property Wrapping;
    property OnClick;
    property OnContextPopup;

    property OnDragDrop;
    property OnDragOver;
    property OnEndDock;
    property OnEndDrag;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnStartDock;
    property OnStartDrag;

    property Alignment;
    property Bitmap;
    property BitmapTransparent;
    property Cancel;
    property CaptionGlow;
    property CaptionGlowColor;
    property Checked;
    property Default;
    property DrawPushedCaption;
    property DropDownArrow;
    property DropDownMenu;
    property Flat;
    property GlyphLayout;
    property GroupIndex;
    property Images;
    property ImageIndex;
    property LinkText;
    property LinkTextParams;
    property ModalResult;
    property Repeating;
    property OnDraw;
    property OnDrawCaption;
    property OnDrawHint;
    property OnGetImageIndex;
  end;

  TCubxCustomSpeedButton = class(TCubxCustomButton)
  public
    constructor Create(AOwner: TComponent); override;
    function CanFocus: Boolean; override;
    procedure Click; override;
  end;

  TCubxSpeedButton = class(TCubxCustomSpeedButton)
  published
    property Action;
    property Align;
    property Anchors;
    property BiDiMode;
    property Color;
    property Constraints;
    property DragCursor;
    property DragKind;
    property DragMode;
    property Enabled;
    property Font;
    property ParentBiDiMode;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowAccelChar;
    property ShowHint;

    property Visible;
    property Wrapping;
    property OnClick;
    property OnContextPopup;

    property OnDragDrop;
    property OnDragOver;
    property OnEndDock;
    property OnEndDrag;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnStartDock;
    property OnStartDrag;

    property Alignment;
    property AllowAllUp;
    property Bitmap;
    property BitmapTransparent;
    property Cancel;
    property CaptionGlow;
    property CaptionGlowColor;
    property Checked;
    property Default;
    property DrawPushedCaption;
    property DropDownArrow;
    property DropDownMenu;
    property Flat;
    property GlyphLayout;
    property GroupIndex;
    property Images;
    property ImageIndex;
    property LinkText;
    property LinkTextParams;
    property Repeating;
    property OnDraw;
    property OnDrawCaption;
    property OnDrawHint;
    property OnGetImageIndex;
  end;

  TCubxProgressBarChangeEvent = procedure(Sender: TObject;
    NewPosition: Integer) of object;

  TCubxCustomProgressBar = class(TCubxTextObject)
  private
    FMin: Integer;
    FMax: Integer;
    FPosition: Integer;
    FProgressVisible: Boolean;
    FSmooth: Boolean;
    FVertical: Boolean;
    FCaptionType: TCubxProgressCaption;
    FOnProgressChange: TCubxProgressBarChangeEvent;
    procedure SetMax(const Value: integer);
    procedure SetMin(const Value: integer);
    procedure SetPosition(Value: integer);
    procedure SetSmooth(const Value: Boolean);
    procedure SetVertical(const Value: Boolean);
    procedure SetCaptionType(const Value: TCubxProgressCaption);
    procedure SetProgressVisible(const Value: Boolean);
  protected
    procedure AdjustFont(AFont: TFont); override;
    function DoDrawItem(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage): Boolean; override;
    procedure DoProgressChange; virtual;
    function GetTextMargins: TRect; override;

    property Alignment default taCenter;
    property CaptionGlow default gldAll;
    property CaptionType: TCubxProgressCaption read FCaptionType
      write SetCaptionType default pctPercentage;
    property Max: Integer read FMax write SetMax default 100;
    property Min: Integer read FMin write SetMin default 0;
    property Position: Integer read FPosition write SetPosition
      default 0;
    property ProgressVisible: Boolean read FProgressVisible
      write SetProgressVisible default True;
    property Smooth: Boolean read FSmooth write SetSmooth
      default False;
    property Vertical: Boolean read FVertical write SetVertical
      default False;
    property OnProgressChange: TCubxProgressBarChangeEvent
      read FOnProgressChange write FOnProgressChange;
  public
    constructor Create(AOwner: TComponent); override;
    procedure StepIt(Delta: Integer = 1);
  end;

  TCubxProgressBar = class(TCubxCustomProgressBar)
  published
    property Align;
    property Anchors;
    property Color;
    property Constraints;
    property DragCursor;
    property DragKind;
    property DragMode;
    property Enabled;
    property Font;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property Visible;
    property OnClick;
    property OnContextPopup;
    property OnDblClick;
    property OnDragDrop;
    property OnDragOver;
    property OnEndDock;
    property OnEndDrag;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnStartDock;
    property OnStartDrag;

    property Alignment;
    property CaptionGlow;
    property CaptionGlowColor;
    property CaptionType;
    property Max;
    property Min;
    property Position;
    property Smooth;
    property Vertical;
    property OnDraw;
    property OnDrawCaption;
    property OnDrawHint;
    property OnProgressChange;
  end;

  TCubxTrackBar = class(TTrackBar)
  private
    FTickMarks: TCubxTickMark;
    FOnDrawChannel: TCubxDrawEvent;
    FOnDrawChannelTicks: TCubxDrawPosEvent;
    FOnDrawThumb: TCubxDrawEvent;
    FCanDrawChannelSelection: Boolean;
    procedure SetTickMarks(const Value: TCubxTickMark);
    procedure CMCubxControlsInvalidate(var Message: TLMessage);
      message CM_CUBXCONTROLSINVALIDATE;
    procedure CNNotify(var Message: TLMNotify); message CN_NOTIFY;
    procedure CNHScroll(var Message: TLMHScroll); message CN_HSCROLL;
    procedure CNVScroll(var Message: TLMVScroll); message CN_VSCROLL;

    procedure WMLButtonUp(var Message: TLMLButtonUp);
      message WM_LBUTTONUP;
    procedure WMLButtonDown(var Message: TLMLButtonDown);
      message WM_LBUTTONDOWN;
    procedure WMEraseBkGnd(var Message: TMessage);
      message WM_ERASEBKGND;
    procedure WMSkinChange(var Message: TLMessage);
      message WM_CUBXSKINCHANGE;
  protected
    function DoDrawChannel(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage): Boolean; virtual;
    function DoDrawChannelTicks(ACanvas: TCanvas; X, Y: Integer): Boolean; virtual;
    function DoDrawThumb(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage): Boolean; virtual;
    procedure DrawTicks(ACanvas: TCanvas); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function ChannelRect: TRect;
    function GetThumbState: TCubxSkinStatesType;
    procedure InvalidateBackground;
  published
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property TickMarks: TCubxTickMark read FTickMarks
      write SetTickMarks default tmxBottomRight;
    property OnDrawChannel: TCubxDrawEvent read FOnDrawChannel
      write FOnDrawChannel;
    property OnDrawChannelTicks: TCubxDrawPosEvent
      read FOnDrawChannelTicks write FOnDrawChannelTicks;
    property OnDrawThumb: TCubxDrawEvent read FOnDrawThumb
      write FOnDrawThumb;
  end;

procedure CubxDrawXPPanel(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled, TBXStyleBackground: Boolean;
  Border: TCubxPanelBorder; DPI: Integer);
procedure CubxDrawXPPanelBorder(ACanvas: TCanvas; ARect: TRect;
  Border: TCubxPanelBorder);
procedure CubxDrawXPGroupBox(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; ACaption: string; TextFlags: Cardinal;
  Enabled, TBXStyleBackground: Boolean; DPI: Integer);

procedure CubxDrawXPButton(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled, Pushed, HotTrack, Checked, Focused,
  Defaulted: Boolean; DPI: Integer);
procedure CubxDrawXPCheckBoxGlyph(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled: Boolean; State: TCheckBoxState; HotTrack,
  Pushed: Boolean; DPI: Integer);
procedure CubxDrawXPRadioButtonGlyph(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled: Boolean; Checked, HotTrack, Pushed: Boolean;
  DPI: Integer);

function CubxDrawXPProgressBar(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Vertical, Smooth, DrawProgress: Boolean;
  Min, Max, Position, DPI: Integer): Integer;
procedure CubxDrawXPTrackBar(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Part: Cardinal; Vertical, ChannelSelection: Boolean;
  ThumbState: TCubxSkinStatesType; TickMark: TCubxTickMark;
  Min, Max, SelStart, SelEnd, DPI: Integer);

procedure CubxDrawFocusRect(ACanvas: TCanvas; const ARect: TRect);

procedure CubxDrawParentBackground(Control: TControl; DC: HDC; R: TRect);

procedure CubxDrawXPListItemBackground(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Selected, HotTrack, Focused: Boolean;
  ForceRectBorders: Boolean = False; Borders: Boolean = True);

function CubxGetControlTextHeight(AControl: TControl; AFont: TFont): Integer;
function CubxGetControlTextSize(AControl: TControl; AFont: TFont;
  S: string): TSize;
```
