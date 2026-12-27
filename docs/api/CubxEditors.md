# CubxEditors

Standard editors: edit, button edit, spin edit, combo box, list box, check-list box and toolbar edit items.

**Source:** `source/CubxEditors.pas`  
**Uses (interface):** Windows, SysUtils, Classes, Graphics, Controls, ImgList, StdCtrls, ExtCtrls, CheckLst, LCLType, LMessages, CubxDpi, CubxCommon, CubxItem, CubxToolbar, CubxSkins, CubxSkinItems, CubxControls

**Public types/classes declared:** `TCubxSpinType`, `TCubxEditChangeEvent`, `TCubxEditAcceptTextEvent`, `TCubxEditGetTextEvent`, `TCubxSkinEditItem`, `TCubxSkinEditItemViewer`, `TCubxSkinSpinEditItem`, `TCubxSkinSpinEditViewer`, `TCubxSkinBeginEditEvent`, `TCubxEditMessageEvent`, `TCubxDrawListItemEvent`, `TCubxEditButton`, `TCubxSpinButton`, `TCubxUnicodeEdit`, `TCubxEdit`, `TCubxCustomButtonEdit`, `TCubxButtonEdit`, `TCubxSpinEditOptions`, `TCubxSpinEdit`, `TCubxComboBox`, `TCubxListBox`, `TCubxCheckListBox`, `TCubxEditClass`

**Unit routines:** `CubxCalcMaxDropDownWidth`, `CubxFocusEditItem`, `CubxCanEditFrameBeHotTracked`, `CubxDrawXPEditButton`, `CubxDrawXPComboButton`, `CubxDrawXPSpinButton`

## Interface declarations

```pascal
uses
  Windows, SysUtils, Classes, Graphics, Controls, ImgList,
  StdCtrls, ExtCtrls, CheckLst, LCLType, LMessages,
  CubxDpi, CubxCommon, CubxItem, CubxToolbar, CubxSkins, CubxSkinItems,
  CubxControls;

const

  tcrSetProperty = 0;
  tcrEditControl = 2;

type
  TCubxSpinType = (
    spnInteger,
    spnFloat,
    spnHex
  );

  TCubxEditChangeEvent = procedure(Sender: TObject; const AText: string) of object;
  TCubxEditAcceptTextEvent = procedure(Sender: TObject; var NewText: string; var Accept: Boolean) of object;
  TCubxEditGetTextEvent = procedure(Sender: TObject; var AText: string) of object;

  TCubxSkinEditItem = class;
  TCubxSkinEditItemViewer = class;
  TCubxSkinSpinEditItem = class;
  TCubxSkinSpinEditViewer = class;

  TCubxSkinBeginEditEvent = procedure(Sender: TObject;
    Viewer: TCubxSkinEditItemViewer; EditControl: TCustomEdit) of object;
  TCubxEditMessageEvent = procedure(Sender: TObject;
    Viewer: TCubxSkinEditItemViewer; var Message: TLMessage;
    var Handled: Boolean) of object;

  TCubxDrawListItemEvent = procedure(Sender: TObject; ACanvas: TCanvas;
    var ARect: TRect; Index: Integer; const State: TOwnerDrawState;
    const PaintStage: TCubxPaintStage; var PaintDefault: Boolean) of object;

  TCubxEditButton = class(TCubxSpeedButton)
  protected
    procedure AdjustFont(AFont: TFont); override;
    function DoDrawDropDownArrow(ACanvas: TCanvas; ARect: TRect): Boolean; override;
    function DoDrawItem(ACanvas: TCanvas; ARect: TRect; const PaintStage: TCubxPaintStage): Boolean; override;
    function GetFrameHotTrack: Boolean;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
  end;

  TCubxSpinButton = class(TCubxEditButton)
  private
    FUpPushed: Boolean;
    FDownPushed: Boolean;
    FOnUpClick: TNotifyEvent;
    FOnDownClick: TNotifyEvent;
  protected
    function DoDrawItem(ACanvas: TCanvas; ARect: TRect; const PaintStage: TCubxPaintStage): Boolean; override;
    procedure DoMouseLeave; override;
    procedure MouseMove(Shift: TShiftState; X: Integer; Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X: Integer; Y: Integer); override;
    property OnUpClick: TNotifyEvent read FOnUpClick write FOnUpClick;
    property OnDownClick: TNotifyEvent read FOnDownClick write FOnDownClick;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
    procedure IsHotTracking(out UpButton, DownButton, EditFrame: Boolean);
  published
    property Repeating default True;
  end;

  TCubxUnicodeEdit = class(TEdit)
  private
    FAlignment: TAlignment;
    procedure SetAlignment(Value: TAlignment);
    procedure CMEnabledChanged(var Message: TLMessage); message CM_ENABLEDCHANGED;
    procedure CMFontChanged(var Message: TLMessage); message CM_FONTCHANGED;
  protected
    procedure CreateWnd; override;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure UpdateEditRect; virtual;
  public
    function AddEditButton(RightAligned: Boolean = True; AWidth: Integer = -1): TCubxEditButton;
    function HasEditButton: Boolean;
  published

    property Alignment: TAlignment read FAlignment write SetAlignment default taLeftJustify;
  end;

  TCubxEdit = class(TCubxUnicodeEdit)
  private
    FBorderStyle: TBorderStyle;
    FHotTrack: Boolean;
    FMouseInControl: Boolean;
    procedure CMEnabledChanged(var Message: TLMessage); message CM_ENABLEDCHANGED;
    procedure CMEnter(var Message: TLMessage); message CM_ENTER;
    procedure CMExit(var Message: TLMessage); message CM_EXIT;
    procedure CMMouseEnter(var Message: TLMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TLMessage); message CM_MOUSELEAVE;

    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
  protected

    procedure SetBorderStyle(Value: TBorderStyle); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure InvalidateFrame;
    property MouseInControl: Boolean read FMouseInControl;
  published
    property BorderStyle: TBorderStyle read FBorderStyle write SetBorderStyle default bsSingle;
    property HotTrack: Boolean read FHotTrack write FHotTrack default True;
  end;

  TCubxCustomButtonEdit = class(TCubxEdit)
  private
    FEditButton: TCubxEditButton;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure SetName(const Value: TComponentName); override;
    property EditButton: TCubxEditButton read FEditButton;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

  TCubxButtonEdit = class(TCubxCustomButtonEdit)
  published
    property EditButton;
  end;

  TCubxSpinEditOptions = class(TPersistent)
  private
    FDecimal: Integer;
    FIncrement: Extended;
    FMinValue: Extended;
    FMaxValue: Extended;
    FMouseWheel: Boolean;
    FValue: Extended;
    FValueSnap: Boolean;
    FValueType: TCubxSpinType;
    FPrefix: string;
    FPostfix: string;
    FOnGetText: TCubxEditAcceptTextEvent;
    FOnSetText: TCubxEditChangeEvent;
    FOnValueChanged: TNotifyEvent;
    function IsIncrementStored: Boolean;
    function IsMaxValueStored: Boolean;
    function IsMinValueStored: Boolean;
    function IsValueStored: Boolean;
    procedure SetDecimal(NewDecimal: Integer);
    procedure SetMaxValue(const NewValue: Extended);
    procedure SetMinValue(const NewValue: Extended);
    procedure SetValue(const NewValue: Extended);
    procedure SetValueType(NewType: TCubxSpinType);
    procedure SetPostfix(const ValueString: string);
    procedure SetPrefix(const ValueString: string);
    function GetValueAsInteger: Int64;
    procedure SetValueAsInteger(const NewValue: Int64);
  protected
    procedure DoValueChanged; virtual;
    procedure UpdateTextFromValue;
    procedure UpdateValueFromText(RevertWhenInvalid: Boolean = True);
    property OnGetText: TCubxEditAcceptTextEvent read FOnGetText write FOnGetText;
    property OnSetText: TCubxEditChangeEvent read FOnSetText write FOnSetText;
    property OnValueChanged: TNotifyEvent read FOnValueChanged write FOnValueChanged;
  public
    constructor Create; virtual;
    procedure ValueInc;
    procedure ValueDec;
    property ValueAsInteger: Int64 read GetValueAsInteger write SetValueAsInteger;
  published
    property Decimal: Integer read FDecimal write SetDecimal default 2;
    property Increment: Extended read FIncrement write FIncrement stored IsIncrementStored;
    property MaxValue: Extended read FMaxValue write SetMaxValue stored IsMaxValueStored;
    property MinValue: Extended read FMinValue write SetMinValue stored IsMinValueStored;
    property MouseWheel: Boolean read FMouseWheel write FMouseWheel default True;
    property Postfix: string read FPostfix write SetPostfix;
    property Prefix: string read FPrefix write SetPrefix;
    property Value: Extended read FValue write SetValue stored IsValueStored;
    property ValueSnap: Boolean read FValueSnap write FValueSnap default True;
    property ValueType: TCubxSpinType read FValueType write SetValueType default spnInteger;
  end;

  TCubxSpinEdit = class(TCubxEdit)
  private
    FExtendedAccept: Boolean;
    FSpinButton: TCubxSpinButton;
    FSpinOptions: TCubxSpinEditOptions;
    procedure SpinOptionsGetText(Sender: TObject; var NewText: string; var Accept: Boolean);
    procedure SpinOptionsSetText(Sender: TObject; const AText: string);
    function GetValue: Extended;
    function GetValueChanged: TNotifyEvent;
    procedure SetValue(const Value: Extended);
    procedure SetValueChanged(const ValueChangedEvent: TNotifyEvent);

    procedure WMKillFocus(var Message: TWMKillFocus); message LM_KILLFOCUS;
  protected
    procedure Change; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure KeyPress(var Key: Char); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure UpClick(Sender: TObject); virtual;
    procedure DownClick(Sender: TObject); virtual;
    function DoMouseWheelDown(Shift: TShiftState; MousePos: TPoint): Boolean; override;
    function DoMouseWheelUp(Shift: TShiftState; MousePos: TPoint): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property OnMouseWheelDown;
    property OnMouseWheelUp;
  published
    property Alignment default taRightJustify;
    property ExtendedAccept: Boolean read FExtendedAccept write FExtendedAccept default False;
    property Text stored False;
    property SpinButton: TCubxSpinButton read FSpinButton;
    property SpinOptions: TCubxSpinEditOptions read FSpinOptions write FSpinOptions;
    property Value: Extended read GetValue write SetValue stored False;
    property OnValueChanged: TNotifyEvent read GetValueChanged write SetValueChanged;
  end;

  TCubxComboBox = class(TComboBox)
  private

    FAutoItemHeight: Boolean;
    FFontChanging: Boolean;
    FHotTrack: Boolean;
    FInternalItemHeight: Integer;
    FMouseInControl: Boolean;
    FMouseInDropDownButton: Boolean;
    FMouseTimer: TTimer;
    FOnDrawBackground: TCubxDrawEvent;
    FOnDrawItem: TCubxDrawListItemEvent;
    FOnDrawItemBackground: TCubxDrawListItemEvent;
    procedure MouseTimerHandler(Sender: TObject);
    procedure UpdateDropDownButton;
    procedure CMEnter(var Message: TLMessage); message CM_ENTER;
    procedure CMExit(var Message: TLMessage); message CM_EXIT;

    procedure CMMouseEnter(var Message: TLMessage); message CM_MOUSEENTER;

    procedure CMFontChanged(var Message: TLMessage); message CM_FONTCHANGED;

    procedure LMDrawListItem(var Message: TLMDrawListItem); message LM_DRAWLISTITEM;
    procedure WMMouseMove(var Message: TLMMouseMove); message LM_MOUSEMOVE;

    procedure WMPaint(var Message: TLMPaint); message LM_PAINT;

    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
  protected

    procedure CloseUp; override;
    procedure DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;
    procedure DoDrawItem(ACanvas: TCanvas; var ARect: TRect; Index: Integer;
      const State: TOwnerDrawState; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); virtual;
    procedure DoDrawItemBackground(ACanvas: TCanvas; var ARect: TRect;
      Index: Integer; const State: TOwnerDrawState;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;
    procedure DrawItem(Index: Integer; Rect: TRect;
      State: TOwnerDrawState); override;
    procedure DrawItemBackground(Index: Integer; Rect: TRect;
      State: TOwnerDrawState); virtual;
    procedure DropDown; override;

    function GetItemHeight: Integer; override;

    procedure SetItemHeight(const Value: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function GetDropDownButtonRect: TRect;
    function GetMouseInDropDownButton: Boolean;
    procedure InvalidateFrame;
    property MouseInControl: Boolean read FMouseInControl;
  published
    property AutoItemHeight: Boolean read FAutoItemHeight write FAutoItemHeight default True;
    property HotTrack: Boolean read FHotTrack write FHotTrack default True;
    property OnDrawBackground: TCubxDrawEvent read FOnDrawBackground write FOnDrawBackground;
    property OnDrawItem: TCubxDrawListItemEvent read FOnDrawItem write FOnDrawItem;
    property OnDrawItemBackground: TCubxDrawListItemEvent read FOnDrawItemBackground write FOnDrawItemBackground;
    property OnMouseMove;
  end;

  TCubxListBox = class(TListBox)
  private
    FHotTracking: Boolean;
    FHotTrack: Boolean;

    FChildFocused: Boolean;
    FOnDrawItem: TCubxDrawListItemEvent;
    FOnDrawItemBackground: TCubxDrawListItemEvent;
    procedure SetHotTrack(const Value: Boolean);
    procedure CMMouseEnter(var Message: TLMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TLMessage); message CM_MOUSELEAVE;

    procedure LMDrawListItem(var Message: TLMDrawListItem); message LM_DRAWLISTITEM;

    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
  protected

    procedure DoDrawItem(ACanvas: TCanvas; var ARect: TRect; Index: Integer;
      const State: TOwnerDrawState; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); virtual;
    procedure DoDrawItemBackground(ACanvas: TCanvas; var ARect: TRect;
      Index: Integer; const State: TOwnerDrawState;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;
    procedure DrawItem(Index: Integer; Rect: TRect;
      State: TOwnerDrawState); override;
    procedure DrawItemBackground(Index: Integer; Rect: TRect;
      State: TOwnerDrawState); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure InvalidateBorders;
    property HotTracking: Boolean read FHotTracking;
  published
    property Style default lbOwnerDrawFixed;
    property HotTrack: Boolean read FHotTrack write SetHotTrack default True;
    property OnDrawItem: TCubxDrawListItemEvent read FOnDrawItem write FOnDrawItem;
    property OnDrawItemBackground: TCubxDrawListItemEvent read FOnDrawItemBackground write FOnDrawItemBackground;
  end;

  TCubxCheckListBox = class(TCheckListBox)
  private
    FHotTracking: Boolean;
    FHotTrack: Boolean;

    FChildFocused: Boolean;
    FOnDrawItem: TCubxDrawListItemEvent;
    FOnDrawItemBackground: TCubxDrawListItemEvent;
    procedure SetHotTrack(const Value: Boolean);
    procedure CMMouseEnter(var Message: TLMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TLMessage); message CM_MOUSELEAVE;

    procedure LMDrawListItem(var Message: TLMDrawListItem); message LM_DRAWLISTITEM;

    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
  protected

    procedure DoDrawItem(ACanvas: TCanvas; var ARect: TRect; Index: Integer;
      const AState: TOwnerDrawState; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); virtual;
    procedure DoDrawItemBackground(ACanvas: TCanvas; var ARect: TRect;
      Index: Integer; const AState: TOwnerDrawState;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;

    procedure DrawItem(Index: Integer; Rect: TRect;
      AState: TOwnerDrawState); override;
    procedure DrawItemBackground(Index: Integer; ARect: TRect;
      AState: TOwnerDrawState); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure InvalidateBorders;
    property HotTracking: Boolean read FHotTracking;
  published
    property Style default lbOwnerDrawFixed;
    property HotTrack: Boolean read FHotTrack write SetHotTrack default True;
    property OnDrawItem: TCubxDrawListItemEvent read FOnDrawItem write FOnDrawItem;
    property OnDrawItemBackground: TCubxDrawListItemEvent read FOnDrawItemBackground write FOnDrawItemBackground;
  end;

  TCubxSkinEditItem = class(TCubxSkinCustomItem)
  private
    FEditCaption: string;
    FEditImageIndex: TImageIndex;
    FExtendedAccept: Boolean;
    FText: string;
    FAllowVerticalEditor: Boolean;
    FCharCase: TEditCharCase;
    FEditorFontSettings: TCubxFontSettings;

    FMaxLength: Integer;
    FPasswordChar: Char;
    FReadOnly: Boolean;
    FShowImage: Boolean;
    FOnAcceptText: TCubxEditAcceptTextEvent;
    FOnBeginEdit: TCubxSkinBeginEditEvent;
    FOnChange: TCubxEditChangeEvent;
    FOnEditMessage: TCubxEditMessageEvent;
    procedure FontSettingsChanged(Sender: TObject);
    procedure SetAllowVerticalEditor(const Value: Boolean);
    procedure SetCharCase(Value: TEditCharCase);
    procedure SetEditCaption(const Value: string);
    procedure SetEditorFontSettings(const Value: TCubxFontSettings);
    procedure SetMaxLength(Value: Integer);
    procedure SetPasswordChar(Value: Char);
    procedure SetShowImage(const Value: Boolean);
    procedure SetText(Value: string);
  protected
    function DoAcceptText(var NewText: string): Boolean; virtual;
    function DoAutoComplete(var AText: string): Boolean; virtual;
    procedure DoBeginEdit(Viewer: TCubxSkinEditItemViewer); virtual;
    procedure DoChange(const AText: string); virtual;
    procedure DoTextChanging(const OldText: string;
      var NewText: string; Reason: Integer); virtual;
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass; override;
    function NeedToRecreateViewer(AViewer: TCubxItemViewer): Boolean; override;
    procedure SetTextEx(Value: string; Reason: Integer); virtual;
  public
    function StartEditing(AView: TCubxView): Boolean;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published

    property Action;
    property Alignment default taLeftJustify;
    property Caption;
    property CustomWidth default 64;
    property CustomHeight;
    property DisplayMode;
    property Enabled;
    property FontSettings;
    property GroupIndex;
    property HelpContext;
    property Hint;
    property ImageIndex;

    property Images;
    property ShortCut;
    property Visible;
    property OnClick;
    property OnDrawCaption;
    property OnDrawHint;
    property OnDrawItem;
    property OnSelect;

    property EditCaption: string read FEditCaption write SetEditCaption;
    property EditImageIndex: TImageIndex read FEditImageIndex
      write FEditImageIndex default -1;
    property Text: string read FText write SetText;
    property AllowVerticalEditor: Boolean read FAllowVerticalEditor
      write SetAllowVerticalEditor default False;
    property CharCase: TEditCharCase read FCharCase write SetCharCase
      default ecNormal;
    property EditorFontSettings: TCubxFontSettings
      read FEditorFontSettings write SetEditorFontSettings;
    property ExtendedAccept: Boolean read FExtendedAccept
      write FExtendedAccept default False;
    property MaxLength: Integer read FMaxLength write SetMaxLength
      default 0;
    property PasswordChar: Char read FPasswordChar write SetPasswordChar
      default #0;
    property ReadOnly: Boolean read FReadOnly write FReadOnly
      default False;
    property ShowImage: Boolean read FShowImage write SetShowImage
      default False;
    property OnAcceptText: TCubxEditAcceptTextEvent read FOnAcceptText
      write FOnAcceptText;
    property OnBeginEdit: TCubxSkinBeginEditEvent read FOnBeginEdit
      write FOnBeginEdit;
    property OnChange: TCubxEditChangeEvent read FOnChange write FOnChange;
    property OnEditMessage: TCubxEditMessageEvent read FOnEditMessage
      write FOnEditMessage;
  end;

  TCubxEditClass = class of TCustomEdit;

  TCubxSkinEditItemViewer = class(TCubxSkinItemViewer)
  private

    FOrgEditWndProc: TWndMethod;
    function EditLoop(const CapHandle: HWND): Boolean;
    procedure EditWndProc(var Message: TLMessage);
    function GetEditControlText: string;
    procedure GetEditHeight(const DC: HDC;
      out EditHeight, ExternalLeading: Integer);
    function GetItem: TCubxSkinEditItem;
    procedure MouseBeginEdit;
    function MeasureEditCaption: TSize;
    function MeasureTextHeight: Integer;
  protected
    FEditControl: TCustomEdit;
    FEditControlStatus: set of (ecsContinueLoop, ecsAccept, ecsClose);
    procedure CalcSize(const Canvas: TCanvas; var AWidth, AHeight: Integer); override;
    function CaptionShown: Boolean; override;
    procedure DoBeginEdit; virtual;
    function DoExecute: Boolean; override;
    function HandleEditMessage(var Message: TLMessage): Boolean; virtual;

    procedure GetCursor(const Pt: TPoint; var ACursor: HCURSOR); override;
    function GetEditControlClass: TCubxEditClass; virtual;
    procedure GetEditRect(var R: TRect); virtual;
    function GetImageShown: Boolean; override;
    function GetIndentBefore: Integer; virtual;
    function GetIndentAfter: Integer; virtual;
    procedure InternalDrawFrame(ACanvas: TCanvas; ARect: TRect;
      ItemInfo: TCubxMenuItemInfo); virtual;
    procedure InternalEditControlChange(Sender: TObject); virtual;
    procedure InternalEditControlExit; virtual;
    procedure MouseDown(Shift: TShiftState; X, Y: Integer;
      var MouseDownOnMenu: Boolean); override;
    procedure MouseUp(X, Y: Integer; MouseWasDownOnMenu: Boolean); override;
    procedure Paint(const Canvas: TCanvas; const ClientAreaRect: TRect;
      IsSelected, IsPushed, UseDisabledShadow: Boolean); override;
    function ShowImage: Boolean; virtual;
    function UsesSameWidth: Boolean; override;
  public
    function GetCaptionText: string; override;
    property EditControl: TCustomEdit read FEditControl;

    property Item: TCubxSkinEditItem read GetItem;
  end;

  TCubxSkinSpinEditItem = class(TCubxSkinEditItem)
  private
    FSpinOptions: TCubxSpinEditOptions;
    procedure SpinOptionsGetText(Sender: TObject; var NewText: string;
      var Accept: Boolean);
    procedure SpinOptionsSetText(Sender: TObject; const AText: string);
    function GetValue: Extended;
    function GetValueChanged: TNotifyEvent;
    procedure SetValue(const Value: Extended);
    procedure SetValueChanged(const ValueChangedEvent: TNotifyEvent);
  protected
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Alignment default taRightJustify;
    property Text stored False;
    property SpinOptions: TCubxSpinEditOptions read FSpinOptions
      write FSpinOptions;
    property Value: Extended read GetValue write SetValue stored False;
    property OnValueChanged: TNotifyEvent read GetValueChanged
      write SetValueChanged;
  end;

  TCubxSkinSpinEditViewer = class(TCubxSkinEditItemViewer)
  private
    FUpPushed: Boolean;
    FDownPushed: Boolean;
    FTimer: TTimer;
    procedure TimerHandler(Sender: TObject);
    function GetItem: TCubxSkinSpinEditItem;
  protected
    function GetIndentAfter: Integer; override;

    function HandleEditMessage(var Message: TLMessage): Boolean; override;
    procedure InvalidateButtons;
    function IsPtInButtonPart(X, Y: Integer): Boolean; override;
    procedure LosingCapture; override;
    procedure MouseDown(Shift: TShiftState; X, Y: Integer;
      var MouseDownOnMenu: Boolean); override;
    procedure MouseUp(X, Y: Integer; MouseWasDownOnMenu: Boolean); override;
    procedure InternalDrawFrame(ACanvas: TCanvas; ARect: TRect;
      ItemInfo: TCubxMenuItemInfo); override;
    procedure InternalEditControlChange(Sender: TObject); override;
    procedure InternalEditControlExit; override;
  public
    destructor Destroy; override;

    property Item: TCubxSkinSpinEditItem read GetItem;
  end;

procedure CubxCalcMaxDropDownWidth(Combo: TCubxComboBox;
  RightMargin: Integer = 8);
function CubxFocusEditItem(Item: TCubxItem; View: TCubxView): Boolean;

function CubxCanEditFrameBeHotTracked(AControl: TControl; BorderStyle: TBorderStyle): Boolean;
procedure CubxDrawXPEditButton(ACanvas: TCanvas; ARect: TRect; Enabled, FrameHotTrack, HotTrack, Pushed, RightAligned: Boolean);
procedure CubxDrawXPComboButton(AControl: TControl; ACanvas: TCanvas; ARect: TRect; Enabled, FrameHotTrack, HotTrack, DroppedDown, RightAligned: Boolean; DPI: Integer);
procedure CubxDrawXPSpinButton(AControl: TControl; ACanvas: TCanvas; ARect: TRect; Enabled, FrameHotTrack, UpHotTrack, DownHotTrack, UpPushed, DownPushed, RightAligned: Boolean; DPI: Integer);
```
