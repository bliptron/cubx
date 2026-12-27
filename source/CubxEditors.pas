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

unit CubxEditors;

{$mode objfpc}{$H+}

{ Standard editors: port of the legacy design editors unit - the edit
  control family (edit buttons, spin buttons, unicode edit, edit,
  custom/button edit, spin edit and the spin-edit options) lands in
  pass 4.5a; the combo/list/check-list family (TCubxComboBox,
  TCubxListBox, TCubxCheckListBox) lands in pass 4.5b; the skin
  edit-item family (TCubxSkinEditItem, TCubxSkinEditItemViewer,
  TCubxSkinSpinEditItem, TCubxSkinSpinEditViewer) lands in pass
  4.5c.

  Scope and naming notes:
  - The edit-control family takes plain TCubx names (TCubxEditButton,
    TCubxSpinButton, TCubxUnicodeEdit, TCubxEdit, ...): these controls
    sit outside the toolbar/item visual family and follow the
    plain-prefix convention (cf. the controls family in CubxControls);
    the rationale is recorded in the phase-11 naming map.
  - The skin edit-item family (pass 4.5c) takes TCubxSkin names
    (TCubxSkinEditItem, ...): the plain TCubxEditItem name is taken by
    the item-tree port in CubxExtItems.
  - The themed (sknWindows) and skin (sknSkin) paint paths are ported
    (pass 8.5): the edit-button / combo-button / spin-button painters
    and the combo's frame paint dispatch on the skin type; the
    legacy design's style-backend branches drop with that backend.
  - LCL gaps handled in this unit:
    - WM_NCPAINT is never routed to a control's message map by the
      widgetset (the window procedure falls through to DefWindowProc);
      the legacy design's non-client frame painters are dropped with a
      NOTE (at TCubxEdit and at the list/check-list classes).
    - WM_KILLFOCUS is rewritten to LM_KILLFOCUS before dispatch; the
      kill-focus handlers key to LM_KILLFOCUS (the key LCL's own edit
      controls use).
    - WM_PAINT is delivered as LM_PAINT; the combo's paint handler
      keys to LM_PAINT (the key LCL's own controls use).
    - WM_SETFONT is never converted to an LCL message; the combo's
      font-change handler keys to CM_FONTCHANGED instead of the
      legacy design's private font-changed message.
    - Owner-drawn items: the widgetset translates WM_DRAWITEM to
      LM_DRAWLISTITEM (typed struct) only for owner-draw styles (the
      combo's Style.IsOwnerDrawn / the list-box's Style <> lbStandard).
      The port's handlers replace LCL's private ones; the legacy design's
      CreateParams owner-draw bit forcing is dropped (routing is
      style-gated, so forcing the window bits on other styles would
      leave items blank - default styles degrade gracefully to the
      Windows item drawing).
    - The combo's measure-item handler is dropped: LCL routes
      WM_MEASUREITEM to LM_MEASUREITEM and its own handler already
      calls the virtual ItemHeight getter; the legacy design's extra +2
      for the edit-box item has no LCL routing. TControlCanvas has no
      UpdateTextFlags method.
    - EditWndProc/FEditHandle/FDefEditProc/ComboWndProc do not exist
      in the LCL; the combo's edit-window mouse-message blocker (a
      Delphi 2006/2007 bugfix) is dropped.
    - CM_FOCUSCHANGED: LCL declares the message constant but has no
      record type and no sender; the list/check-list focus handlers
      are dropped and FChildFocused stays False.
    - IsItemHeightStored: the LCL has no such streaming hook.
    - AutoDropDownWidth (a pre-Delphi-11 compatibility property): no
      LCL counterpart; the drop-down width helper is ported as
      CubxCalcMaxDropDownWidth (pass 4.5c, kept for API parity - the
      legacy design caller was gated on the dropped property).
    - The list-box DrawItem tab-stop block is dropped (the LCL list
      box has no TabWidth).
    - CM_FONTCHANGED: LCL broadcasts it from TControl.FontChanged but
      no LCL control declares a handler; the port's handlers are the
      first receivers and cannot call inherited.
    - MakeLParam is not declared by FPC's Windows unit; the edit
      margins are packed into the lParam with LongRec.
    - TEditCharCase value names differ from the legacy design's (the LCL
      spells them ecUppercase/ecLowerCase); the edit-item family uses
      the LCL values (pass 4.5c).
  - Deferred to later phases: MDI integration and accessibility
    (the accessibility decisions). }

{ NOTE: the legacy design switches full boolean evaluation off here with a
  comment claiming the unit depends on short-circuit evaluation; FPC's
  default already matches, so the directive is mirrored explicitly to
  pin the semantics. }
{$BOOLEVAL OFF}

interface

uses
  Windows, SysUtils, Classes, Graphics, Controls, ImgList,
  StdCtrls, ExtCtrls, CheckLst, LCLType, LMessages,
  CubxDpi, CubxCommon, CubxItem, CubxToolbar, CubxSkins, CubxSkinItems,
  CubxControls;

const
  { Change reasons for the edit-item Text property (the skin edit-item
    family, pass 4.5c). The legacy design keeps the same values. }
  tcrSetProperty = 0;  // direct assignment to Text property
  tcrEditControl = 2;  // change is caused by typing in edit area

type
  TCubxSpinType = (
    spnInteger,
    spnFloat,
    spnHex
  );

  TCubxEditChangeEvent = procedure(Sender: TObject; const AText: string) of object;
  TCubxEditAcceptTextEvent = procedure(Sender: TObject; var NewText: string; var Accept: Boolean) of object;
  TCubxEditGetTextEvent = procedure(Sender: TObject; var AText: string) of object;

  { Skin edit-item family: forward declarations (the events below and
    the classes further down legacy design them). }
  TCubxSkinEditItem = class;
  TCubxSkinEditItemViewer = class;
  TCubxSkinSpinEditItem = class;
  TCubxSkinSpinEditViewer = class;

  { NOTE: the plain CubxBeginEditEvent name is taken by the item-tree
    port in CubxExtItems (different signature); the skin family's
    begin-edit event takes the skin prefix (cf. TCubxSkinPopupEvent). }
  TCubxSkinBeginEditEvent = procedure(Sender: TObject;
    Viewer: TCubxSkinEditItemViewer; EditControl: TCustomEdit) of object;
  TCubxEditMessageEvent = procedure(Sender: TObject;
    Viewer: TCubxSkinEditItemViewer; var Message: TLMessage;
    var Handled: Boolean) of object;

  TCubxDrawListItemEvent = procedure(Sender: TObject; ACanvas: TCanvas;
    var ARect: TRect; Index: Integer; const State: TOwnerDrawState;
    const PaintStage: TCubxPaintStage; var PaintDefault: Boolean) of object;

  { TCubxEditButton }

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

  { TCubxSpinButton }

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

  { TCubxUnicodeEdit }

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
    { NOTE: this hides the LCL TCustomEdit publication of its own
      functional Alignment; the port keeps the legacy design's cosmetic
      field (the window style is applied in CreateParams). }
    property Alignment: TAlignment read FAlignment write SetAlignment default taLeftJustify;
  end;

  { TCubxEdit }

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
    { NOTE: the legacy design's WM_NCPAINT handler is dropped: the LCL
      widgetset never routes WM_NCPAINT to a control's message map
      (it falls through to DefWindowProc), so the non-client frame
      painting is unreachable. The legacy design painted the edit frame
      there through the control-level painter overload (no canvas or
      rect parameters); that overload is not ported, and the visual
      state is left to the platform default here. }
    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
  protected
    { NOTE: the legacy design hides the inherited BorderStyle setter (a plain
      method there); the LCL equivalent is virtual and protected, so the
      port overrides it - the published BorderStyle property keeps the
      legacy design's cosmetic semantics (field + frame repaint, no
      widgetset border change). }
    procedure SetBorderStyle(Value: TBorderStyle); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure InvalidateFrame;
    property MouseInControl: Boolean read FMouseInControl;
  published
    property BorderStyle: TBorderStyle read FBorderStyle write SetBorderStyle default bsSingle; // Hides the inherited BorderStyle
    property HotTrack: Boolean read FHotTrack write FHotTrack default True;
  end;

  { TCubxCustomButtonEdit }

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

  { TCubxSpinEdit }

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
    { NOTE: the legacy design keys this handler to WM_KILLFOCUS; the LCL
      widgetset rewrites WM_KILLFOCUS to LM_KILLFOCUS before dispatch,
      so the handler is re-keyed to LM_KILLFOCUS (the key LCL's own
      edit controls use). }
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

  { TCubxComboBox }

  TCubxComboBox = class(TComboBox)
  private
    { NOTE: the legacy design carries an AutoDropDownWidth field/property
      (a pre-Delphi-11 compatibility block gated on CompilerVersion);
      the property has no LCL counterpart and the drop-down width
      helper is deferred to pass 4.5c, so both are dropped. }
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
    { NOTE: the legacy design's CN_MEASUREITEM handler is dropped: the LCL
      widgetset routes WM_MEASUREITEM to LM_MEASUREITEM and its own
      private handler already calls the virtual ItemHeight getter, so
      the legacy design's recalculation lands in the GetItemHeight
      override below; the legacy design's extra +2 for the edit-box item
      (itemID = High(LongWord)) has no LCL routing and is dropped. }
    procedure CMMouseEnter(var Message: TLMessage); message CM_MOUSEENTER;
    { NOTE: the legacy design keys this handler to its private font-changed
      message, posted from its WM_SETFONT handler; the LCL widgetset
      never converts WM_SETFONT, and LCL broadcasts CM_FONTCHANGED from
      TControl.FontChanged (no LCL control declares a handler), so the
      port keys to CM_FONTCHANGED and is the first receiver (no
      inherited). }
    procedure CMFontChanged(var Message: TLMessage); message CM_FONTCHANGED;
    { NOTE: the legacy design's CNDrawItem handler is replaced by this
      LMDrawListItem handler: the LCL widgetset translates WM_DRAWITEM
      to LM_DRAWLISTITEM (typed struct) for owner-draw styles only. }
    procedure LMDrawListItem(var Message: TLMDrawListItem); message LM_DRAWLISTITEM;
    procedure WMMouseMove(var Message: TLMMouseMove); message LM_MOUSEMOVE;
    { NOTE: the legacy design keys this handler to WM_PAINT; the LCL
      widgetset delivers paint messages as LM_PAINT (the key LCL's own
      controls use). }
    procedure WMPaint(var Message: TLMPaint); message LM_PAINT;
    { NOTE: the legacy design's WM_SETFONT handler is dropped: the LCL
      widgetset never converts WM_SETFONT to an LCL message. }
    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
  protected
    { NOTE: the legacy design forces the owner-draw window bits in
      CreateParams; the port drops the override because the LCL
      widgetset gates draw routing on the control's Style (not on the
      window bits) - forcing the bits on other styles would leave the
      items blank. Default (non-owner-draw) styles degrade gracefully
      to the Windows item drawing. }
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
    { NOTE: the legacy design overrides EditWndProc to block mouse messages
      from the internal edit control (a Delphi 2006/2007 bugfix); the
      LCL has no EditWndProc/FEditHandle/FDefEditProc plumbing, so the
      override is dropped. }
    function GetItemHeight: Integer; override;
    { NOTE: the legacy design overrides IsItemHeightStored (a Delphi 2010
      bugfix); the LCL has no such streaming hook, so it is dropped. }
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
    property OnDrawItem: TCubxDrawListItemEvent read FOnDrawItem write FOnDrawItem; // Hides the inherited OnDrawItem
    property OnDrawItemBackground: TCubxDrawListItemEvent read FOnDrawItemBackground write FOnDrawItemBackground;
    property OnMouseMove;
  end;

  { TCubxListBox }

  TCubxListBox = class(TListBox)
  private
    FHotTracking: Boolean;
    FHotTrack: Boolean;
    { NOTE: the legacy design sets FChildFocused from its CM_FOCUSCHANGED
      handler; the LCL declares the message constant but has no record
      type and no sender, so the handler is dropped and FChildFocused
      stays False. }
    FChildFocused: Boolean;
    FOnDrawItem: TCubxDrawListItemEvent;
    FOnDrawItemBackground: TCubxDrawListItemEvent;
    procedure SetHotTrack(const Value: Boolean);
    procedure CMMouseEnter(var Message: TLMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TLMessage); message CM_MOUSELEAVE;
    { NOTE: the legacy design's CNDrawItem handler is replaced by this
      LMDrawListItem handler: the LCL widgetset translates WM_DRAWITEM
      to LM_DRAWLISTITEM (typed struct) for non-lbStandard styles. }
    procedure LMDrawListItem(var Message: TLMDrawListItem); message LM_DRAWLISTITEM;
    { NOTE: the legacy design's WMNCPaint handler is dropped: the LCL
      widgetset never routes WM_NCPAINT to a control's message map,
      and the legacy design's control-level edit-frame overload (painted
      from the non-client handler under Ctl3D) is not ported either. }
    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
  protected
    { NOTE: the legacy design forces the owner-draw window bits in
      CreateParams; the port drops the override (see the combo's NOTE
      - the LCL widgetset gates draw routing on the Style). }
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
    property OnDrawItem: TCubxDrawListItemEvent read FOnDrawItem write FOnDrawItem; // Hides the inherited OnDrawItem
    property OnDrawItemBackground: TCubxDrawListItemEvent read FOnDrawItemBackground write FOnDrawItemBackground;
  end;

  { TCubxCheckListBox }

  TCubxCheckListBox = class(TCheckListBox)
  private
    FHotTracking: Boolean;
    FHotTrack: Boolean;
    { NOTE: the legacy design sets FChildFocused from its CM_FOCUSCHANGED
      handler; the LCL declares the message constant but has no record
      type and no sender, so the handler is dropped and FChildFocused
      stays False. }
    FChildFocused: Boolean;
    FOnDrawItem: TCubxDrawListItemEvent;
    FOnDrawItemBackground: TCubxDrawListItemEvent;
    procedure SetHotTrack(const Value: Boolean);
    procedure CMMouseEnter(var Message: TLMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TLMessage); message CM_MOUSELEAVE;
    { NOTE: the legacy design's CNDrawItem handler is replaced by this
      LMDrawListItem handler: the LCL widgetset translates WM_DRAWITEM
      to LM_DRAWLISTITEM (typed struct) for non-lbStandard styles. }
    procedure LMDrawListItem(var Message: TLMDrawListItem); message LM_DRAWLISTITEM;
    { NOTE: the legacy design's WMNCPaint handler is dropped: the LCL
      widgetset never routes WM_NCPAINT to a control's message map,
      and the legacy design's control-level edit-frame overload (painted
      from the non-client handler under Ctl3D) is not ported either. }
    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
  protected
    { NOTE: the legacy design spells the owner-draw state parameter/local
      "State" in this class; the LCL's check-list box has a public
      State property and FPC rejects a parameter/local duplicating an
      inherited member name, so the port renames it AState here (the
      combo and list-box classes keep the legacy design spelling). }
    procedure DoDrawItem(ACanvas: TCanvas; var ARect: TRect; Index: Integer;
      const AState: TOwnerDrawState; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); virtual;
    procedure DoDrawItemBackground(ACanvas: TCanvas; var ARect: TRect;
      Index: Integer; const AState: TOwnerDrawState;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;
    { NOTE: this override replaces the inherited checkbox-and-text
      draw: the legacy design draws the text only (the checkbox glyph and
      the background are painted by DrawItemBackground, and the text
      rect is already inset for the checkbox by the draw handler). }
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
    property OnDrawItem: TCubxDrawListItemEvent read FOnDrawItem write FOnDrawItem; // Hides the inherited OnDrawItem
    property OnDrawItemBackground: TCubxDrawListItemEvent read FOnDrawItemBackground write FOnDrawItemBackground;
  end;

  { ---------------------------------------------------------------- }
  { Skin edit-item family (pass 4.5c)                               }
  { ---------------------------------------------------------------- }

  { Skin edit item: an item that edits its Text value in-place through
    a borderless edit control created on demand. }
  TCubxSkinEditItem = class(TCubxSkinCustomItem)
  private
    FEditCaption: string;
    FEditImageIndex: TImageIndex;
    FExtendedAccept: Boolean;
    FText: string;
    FAllowVerticalEditor: Boolean;
    FCharCase: TEditCharCase;
    FEditorFontSettings: TCubxFontSettings;
    { NOTE: the legacy design re-declares the ancestor's FFontSettings here;
      the shadowing copy is never assigned (the ancestor's constructor
      hooks its own field) and its free is a no-op. The port omits the
      re-declaration: TCubxSkinCustomItem creates, hooks and frees the
      effective font settings. }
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
    { TCubxSkinCustomItem properties }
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
    { NOTE: the legacy design republishes ImageName here; the port base has
      no such property (cf. the TCubxSkinItem note). }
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

  { Skin edit-item viewer: hosts the on-demand edit control. }
  TCubxSkinEditItemViewer = class(TCubxSkinItemViewer)
  private
    { LCL hook: the original WindowProc method pointer, saved while the
      edit control exists so unintercepted messages can be chained. }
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
    { NOTE: the legacy design also overrides the accessibility getters
      (GetAccRole/GetAccValue); accessibility is deferred (the accessibility decision). }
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
    { Hides the inherited Item property }
    property Item: TCubxSkinEditItem read GetItem;
  end;

  { Skin spin edit item: edit item with spin-edit options. }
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

  { Skin spin edit viewer: adds the spin-button painting and the
    spin-option message handling. }
  TCubxSkinSpinEditViewer = class(TCubxSkinEditItemViewer)
  private
    FUpPushed: Boolean;
    FDownPushed: Boolean;
    FTimer: TTimer;
    procedure TimerHandler(Sender: TObject);
    function GetItem: TCubxSkinSpinEditItem;
  protected
    function GetIndentAfter: Integer; override;
    { NOTE: the legacy design also overrides the accessibility getter
      GetAccRole; accessibility is deferred (the accessibility decision). }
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
    { Hides the inherited Item property }
    property Item: TCubxSkinSpinEditItem read GetItem;
  end;

{ Helpers }
{ Computes the drop-down width of Combo from its item widths and
  applies it via CB_SETDROPPEDWIDTH. NOTE: the legacy design gates the call
  on the combo's AutoDropDownWidth property (a pre-Delphi-11
  compatibility block); the port drops that property (pass 4.5b), so
  the helper is kept for API parity and has no in-port caller. }
procedure CubxCalcMaxDropDownWidth(Combo: TCubxComboBox;
  RightMargin: Integer = 8);
function CubxFocusEditItem(Item: TCubxItem; View: TCubxView): Boolean;

{ Painting helpers }
function CubxCanEditFrameBeHotTracked(AControl: TControl; BorderStyle: TBorderStyle): Boolean;
procedure CubxDrawXPEditButton(ACanvas: TCanvas; ARect: TRect; Enabled, FrameHotTrack, HotTrack, Pushed, RightAligned: Boolean);
procedure CubxDrawXPComboButton(AControl: TControl; ACanvas: TCanvas; ARect: TRect; Enabled, FrameHotTrack, HotTrack, DroppedDown, RightAligned: Boolean; DPI: Integer);
procedure CubxDrawXPSpinButton(AControl: TControl; ACanvas: TCanvas; ARect: TRect; Enabled, FrameHotTrack, UpHotTrack, DownHotTrack, UpPushed, DownPushed, RightAligned: Boolean; DPI: Integer);

implementation

uses
  Math, Themes;

type
  { Cross-unit protected access helper (the cross-unit access rule): the font
    settings' OnChange is protected; the skin edit item hooks it from
    this unit. }
  TCubxFontSettingsAccess = class(TCubxFontSettings);

const
  CDefaultSpinButtonSize = 14;

{ Helpers }

procedure CubxCalcMaxDropDownWidth(Combo: TCubxComboBox;
  RightMargin: Integer);
var
  I, MaxWidth: Integer;
  Sz: TSize;
  C: TControlCanvas;
begin
  MaxWidth := 0;

  C := TControlCanvas.Create;
  try
    C.Control := Combo;
    C.Font.Assign(Combo.Font);
    for I := 0 to Combo.Items.Count - 1 do begin
      { NOTE: the legacy design measures through the canvas extent call and
        comments that the DC-based text-size helper returns zero on
        64bit (unknown reason); the canvas call is kept. }
      Sz := C.TextExtent(Combo.Items[I]);
      if Sz.cx > MaxWidth then MaxWidth := Sz.cx;
    end;

    { NOTE: the legacy design calls the Delphi-12-only TWinControl member
      GetSystemMetrics; the port calls the Win32 API directly. }
    MaxWidth := MaxWidth + GetSystemMetrics(SM_CXVSCROLL) + RightMargin;
    if Combo.Width < MaxWidth then
      SendMessage(Combo.Handle, CB_SETDROPPEDWIDTH, MaxWidth, 0);
  finally
    C.Free;
  end;
end;

function CubxFocusEditItem(Item: TCubxItem; View: TCubxView): Boolean;
var
  IV: TCubxItemViewer;
begin
  Result := False;
  IV := View.Find(Item);
  if Assigned(IV) then begin
    View.Select(IV, False);
    if vsModal in View.State then
      View.ExecuteSelected(False)
    else begin
      // Call View.EnterToolbarLoop to reset FDoneActionData.DoneAction to
      // tbdaNone and execute the selected edit item viewer.
      View.EnterToolbarLoop([tbetExecuteSelected]);
    end;
    Result := True;
  end;
end;

{ Painting helpers }

function CubxCanEditFrameBeHotTracked(AControl: TControl; BorderStyle: TBorderStyle): Boolean;
var
  NormalB, HotTrackB: TCubxSkinOptionEntry;
begin
  Result := False;
  if (BorderStyle <> bsNone)
    and (CubxSkinManager.GetSkinType(AControl) <> sknNone) then begin
    // If the HotTrack borders are different than the Normal borders
    // then return true.
    NormalB := CubxSkinManager.CurrentSkin.Options(skncEditFrame,
      sknsNormal).Borders;
    HotTrackB := CubxSkinManager.CurrentSkin.Options(skncEditFrame,
      sknsHotTrack).Borders;
    if not NormalB.IsEqual(HotTrackB) then
      Result := True;
  end;
end;

procedure CubxDrawXPEditButton(ACanvas: TCanvas; ARect: TRect; Enabled,
  FrameHotTrack, HotTrack, Pushed, RightAligned: Boolean);
var
  State: TCubxSkinStatesType;
begin
  State := CubxSkinManager.CurrentSkin.GetState(Enabled, Pushed,
    HotTrack or FrameHotTrack, False);
  if FrameHotTrack then begin
    InflateRect(ARect, 1, 1);
    if RightAligned then
      ARect.Left := ARect.Left + 1
    else
      ARect.Right := ARect.Right - 1;
  end;
  CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
    skncEditButton, State, True, True);
end;

procedure CubxDrawXPComboButton(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled, FrameHotTrack, HotTrack, DroppedDown,
  RightAligned: Boolean; DPI: Integer);
var
  State: TCubxSkinStatesType;
  C: TColor;
  X, Y: Integer;
  Details: TThemedElementDetails;
begin
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone:
      begin
        Inc(ARect.Left, 4);
        CubxFillRect(ACanvas, ARect, clBtnFace, clWindow);
        if DroppedDown then
          DrawEdge(ACanvas.Handle, ARect, BDR_SUNKENOUTER, BF_RECT)
        else if FrameHotTrack or HotTrack then
          DrawEdge(ACanvas.Handle, ARect, BDR_RAISEDINNER, BF_RECT);
        State := CubxSkinManager.CurrentSkin.GetState(Enabled,
          DroppedDown, HotTrack, False);
        C := CubxSkinManager.CurrentSkin.GetTextColor(AControl,
          skncEditButton, State);
        X := (ARect.Left + ARect.Right) div 2;
        Y := (ARect.Top + ARect.Bottom) div 2 - 1;
        CubxDrawArrow(ACanvas, X, Y, C, True, False, CubxPPIScale(3, DPI));
      end;
    { NOTE: the legacy design's themed case also lists the Delphi-style
      skin type; that backend drops. Its right-side descriptor family
      (picked when the Vista theme is up) has no LCL counterpart, so
      both legacy design paths converge on these descriptors. }
    sknWindows:
      begin
        if not Enabled then
          Details := ThemeServices.GetElementDetails(tcDropDownButtonDisabled)
        else if DroppedDown then
          Details := ThemeServices.GetElementDetails(tcDropDownButtonPressed)
        else if HotTrack then
          Details := ThemeServices.GetElementDetails(tcDropDownButtonHot)
        else
          Details := ThemeServices.GetElementDetails(tcDropDownButtonNormal);
        CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
          AControl, ACanvas, ARect, Details, DPI);
      end;
    sknSkin:
      begin
        State := CubxSkinManager.CurrentSkin.GetState(Enabled,
          DroppedDown, FrameHotTrack, False);
        ACanvas.FillRect(ARect);
        CubxDrawXPEditButton(ACanvas, ARect, Enabled, FrameHotTrack,
          HotTrack, DroppedDown, RightAligned);
        C := CubxSkinManager.CurrentSkin.GetTextColor(AControl,
          skncEditButton, State);
        X := (ARect.Left + ARect.Right) div 2;
        Y := (ARect.Top + ARect.Bottom) div 2 - 1;
        CubxDrawArrow(ACanvas, X, Y, C, True, False, CubxPPIScale(3, DPI));
      end;
  end;
end;

procedure CubxDrawXPSpinButton(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled, FrameHotTrack, UpHotTrack, DownHotTrack,
  UpPushed, DownPushed, RightAligned: Boolean; DPI: Integer);
var
  ButtonR, BR: TRect;
  Details: TThemedElementDetails;
  Flags: Cardinal;
  X, Y: Integer;
  State: TCubxSkinStatesType;
  C: TColor;
begin
  ButtonR := ARect;

  case CubxSkinManager.GetSkinType(AControl) of
    sknNone:
      begin
        // Up button
        Flags := DFCS_SCROLLUP;
        if UpPushed then
          Flags := Flags or DFCS_PUSHED;
        BR := Rect(ButtonR.Left, ButtonR.Top, ButtonR.Right, (ButtonR.Bottom + ButtonR.Top) div 2);
        DrawFrameControl(ACanvas.Handle, BR, DFC_SCROLL, Flags);
        // Down button
        Flags := DFCS_SCROLLDOWN;
        if DownPushed then
          Flags := Flags or DFCS_PUSHED;
        BR := Rect(ButtonR.Left, BR.Bottom - 1, ButtonR.Right, ButtonR.Bottom);
        DrawFrameControl(ACanvas.Handle, BR, DFC_SCROLL, Flags);
      end;
    { NOTE: the legacy design's style-backend branch paints with the
      arrow-button descriptors (some styles lack spin descriptors);
      that backend drops. }
    sknWindows:
      begin
        InflateRect(ButtonR, 1, 1);
        // Up button
        BR := ButtonR;
        BR.Bottom := (ButtonR.Top + ButtonR.Bottom) div 2;
        if not Enabled then
          Details := ThemeServices.GetElementDetails(tsUpDisabled)
        else if UpPushed then
          Details := ThemeServices.GetElementDetails(tsUpPressed)
        else if UpHotTrack then
          Details := ThemeServices.GetElementDetails(tsUpHot)
        else
          Details := ThemeServices.GetElementDetails(tsUpNormal);
        CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
          AControl, ACanvas, BR, Details, DPI);
        // Down button
        BR := ButtonR;
        BR.Top := (ButtonR.Top + ButtonR.Bottom) div 2;
        if not Enabled then
          Details := ThemeServices.GetElementDetails(tsDownDisabled)
        else if DownPushed then
          Details := ThemeServices.GetElementDetails(tsDownPressed)
        else if DownHotTrack then
          Details := ThemeServices.GetElementDetails(tsDownHot)
        else
          Details := ThemeServices.GetElementDetails(tsDownNormal);
        CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
          AControl, ACanvas, BR, Details, DPI);
      end;
    sknSkin:
      begin
        // Up button
        BR := Rect(ButtonR.Left, ButtonR.Top, ButtonR.Right,
          (ButtonR.Top + ButtonR.Bottom) div 2 + 1);
        X := (BR.Left + BR.Right) div 2;
        Y := (BR.Top + BR.Bottom) div 2 - 1;
        State := CubxSkinManager.CurrentSkin.GetState(Enabled,
          UpPushed, UpHotTrack or FrameHotTrack, False);
        if FrameHotTrack then
          BR.Bottom := BR.Bottom - 1;
        CubxDrawXPEditButton(ACanvas, BR, Enabled, FrameHotTrack,
          UpHotTrack, UpPushed, RightAligned);
        C := CubxSkinManager.CurrentSkin.GetTextColor(AControl,
          skncEditButton, State);
        CubxDrawArrow(ACanvas, X, Y, C, True, True, CubxPPIScale(3, DPI));
        if FrameHotTrack then
          BR.Bottom := BR.Bottom + 1;
        // Down button
        BR := Rect(ButtonR.Left, BR.Bottom - 1, ButtonR.Right, ButtonR.Bottom);
        X := (BR.Left + BR.Right) div 2;
        Y := (BR.Top + BR.Bottom) div 2 - 1;
        State := CubxSkinManager.CurrentSkin.GetState(Enabled,
          DownPushed, DownHotTrack or FrameHotTrack, False);
        if FrameHotTrack then
          BR.Top := BR.Top + 1;
        CubxDrawXPEditButton(ACanvas, BR, Enabled, FrameHotTrack,
          DownHotTrack, DownPushed, RightAligned);
        C := CubxSkinManager.CurrentSkin.GetTextColor(AControl,
          skncEditButton, State);
        CubxDrawArrow(ACanvas, X, Y, C, True, False, CubxPPIScale(3, DPI));
      end;
  end;
end;

{ TCubxEditButton }

constructor TCubxEditButton.Create(AOwner: TComponent);
var
  Index: Integer;
const
  DefaultName = 'SubEditButton';
begin
  inherited;

  // Find unique name
  if Assigned(AOwner) then begin
    Index := 0;
    while AOwner.FindComponent(DefaultName + IntToStr(Index)) <> nil do
      Inc(Index);
    Name := DefaultName + IntToStr(Index);
  end;

  // Change the FPopupControl, we need to align
  // the DropdownMenu to the Edit control not the button.
  // (FPopupControl is kept for API parity - see the TCubxCustomButton
  // field NOTE.)
  if Assigned(AOwner) and (AOwner is TControl) then
    FPopupControl := AOwner as TControl;

  SetSubComponent(True);
end;

procedure TCubxEditButton.AdjustFont(AFont: TFont);
var
  State: TCubxSkinStatesType;
begin
  if (LinkText <> '') and MouseInControl then
    inherited
  else begin
    State := CubxSkinManager.CurrentSkin.GetState(Enabled, Pushed,
      MouseInControl or GetFrameHotTrack, Checked);
    AFont.Color := CubxSkinManager.CurrentSkin.GetTextColor(Self,
      skncEditButton, State);
  end;
end;

procedure TCubxEditButton.Click;
begin
  if Assigned(Parent) and CubxCanFocus(Parent) then
    Parent.SetFocus;
  inherited;
end;

function TCubxEditButton.DoDrawDropDownArrow(ACanvas: TCanvas;
  ARect: TRect): Boolean;
begin
  if (Caption = '') and not IsImageIndexValid then
    Result := False  // Paint the default Windows combo button
  else
    Result := inherited DoDrawDropDownArrow(ACanvas, ARect);
end;

function TCubxEditButton.DoDrawItem(ACanvas: TCanvas; ARect: TRect;
  const PaintStage: TCubxPaintStage): Boolean;
var
  FrameHotTrack, RightAligned: Boolean;
begin
  if (PaintStage = pstPrePaint) and not BitmapValid then begin
    Result := True;
    if Assigned(OnDraw) then OnDraw(Self, ACanvas, ARect, PaintStage, Result);
    if Result then begin
      FrameHotTrack := GetFrameHotTrack;
      RightAligned := Align <> alLeft;

      // Draw the ComboButton if the caption is not set
      if (Length(Caption) = 0) and not IsImageIndexValid then
        CubxDrawXPComboButton(Self, ACanvas, ARect, Enabled, FrameHotTrack, MouseInControl, Pushed, RightAligned, CubxGetControlDPI(Self))
      else begin
        case CubxSkinManager.GetSkinType(Self) of
          sknNone:
            CubxDrawXPButton(Self, ACanvas, ARect, Enabled, Pushed,
              MouseInControl, Checked, Focused, Default,
              CubxGetControlDPI(Self));
          { NOTE: the legacy design's themed case also lists the
            Delphi-style skin type; that backend drops. }
          sknWindows:
            begin
              InflateRect(ARect, 1, 1);
              CubxDrawXPButton(Self, ACanvas, ARect, Enabled, Pushed,
                MouseInControl, Checked, Focused, Default,
                CubxGetControlDPI(Self));
            end;
          sknSkin:
            CubxDrawXPEditButton(ACanvas, ARect, Enabled, FrameHotTrack,
              FrameHotTrack or MouseInControl, Pushed, RightAligned);
        end;
      end;
    end;
  end
  else
    Result := inherited DoDrawItem(ACanvas, ARect, PaintStage);
end;

function TCubxEditButton.GetFrameHotTrack: Boolean;
begin
  if Parent is TCubxEdit then begin
    { NOTE: the legacy design clears the hot track under the Delphi-style
      skin backend; that backend drops, so the normal path runs here
      unconditionally. }
    Result := TCubxEdit(Parent).MouseInControl or Parent.Focused;
  end
  else
    Result := False;
end;

{ TCubxSpinButton }

constructor TCubxSpinButton.Create(AOwner: TComponent);
begin
  inherited;
  Repeating := True;
end;

procedure TCubxSpinButton.Click;
var
  P: TPoint;
begin
  FUpPushed := False;
  FDownPushed := False;
  if Enabled then begin
    GetCursorPos(P);
    P := ScreenToClient(P);
    if P.Y < Height div 2 then begin
      FUpPushed := True;
      if Assigned(FOnUpClick) then FOnUpClick(Self);
    end
    else begin
      FDownPushed := True;
      if Assigned(FOnDownClick) then FOnDownClick(Self);
    end;
  end;

  inherited;
end;

function TCubxSpinButton.DoDrawItem(ACanvas: TCanvas; ARect: TRect;
  const PaintStage: TCubxPaintStage): Boolean;
var
  UpHotTrack, DownHotTrack, EditFrameHotTrack, RightAligned: Boolean;
begin
  // Draw rectangle buttons
  if (PaintStage = pstPrePaint) and not BitmapValid then begin
    Result := True;
    if Assigned(OnDraw) then OnDraw(Self, ACanvas, ARect, PaintStage, Result);
    if Result then begin
      IsHotTracking(UpHotTrack, DownHotTrack, EditFrameHotTrack);
      RightAligned := Align <> alLeft;
      CubxDrawXPSpinButton(Self, ACanvas, ARect, Enabled, EditFrameHotTrack, UpHotTrack, DownHotTrack, FUpPushed, FDownPushed, RightAligned, CubxGetControlDPI(Self));
    end;
  end
  else
    Result := inherited DoDrawItem(ACanvas, ARect, PaintStage);
end;

procedure TCubxSpinButton.IsHotTracking(out UpButton, DownButton, EditFrame: Boolean);
var
  Edit: TCubxEdit;
  P: TPoint;
  R: TRect;
begin
  UpButton := False;
  DownButton := False;
  EditFrame := False;

  if GetCursorPos(P) then begin
    P := ScreenToClient(P);
    R := Rect(0, 0, Width, Height div 2);
    UpButton := PtInRect(R, P);
    if not UpButton then begin
      R := Rect(0, Height div 2, Width, Height);
      DownButton := PtInRect(R, P);
    end;
  end;

  if Assigned(Owner) and (Owner is TCubxEdit) then begin
    Edit := Owner as TCubxEdit;
    if Edit.HotTrack then
      EditFrame := Edit.MouseInControl or Edit.Focused;
  end;
end;

procedure TCubxSpinButton.DoMouseLeave;
begin
  FUpPushed := False;
  FDownPushed := False;
  inherited;
end;

procedure TCubxSpinButton.MouseUp(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  FUpPushed := False;
  FDownPushed := False;
  inherited;
end;

procedure TCubxSpinButton.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if Enabled then
    Repaint;
end;

{ TCubxUnicodeEdit }

procedure TCubxUnicodeEdit.CreateWnd;
begin
  inherited;
  if HandleAllocated then UpdateEditRect;
end;

procedure TCubxUnicodeEdit.CreateParams(var Params: TCreateParams);
const
  Alignments: array[TAlignment] of Cardinal = (ES_LEFT, ES_RIGHT, ES_CENTER);
begin
  inherited CreateParams(Params);
  // WS_CLIPCHILDREN needed for edit buttons
  Params.Style := Params.Style or Alignments[FAlignment] or WS_CLIPCHILDREN;
end;

procedure TCubxUnicodeEdit.SetAlignment(Value: TAlignment);
begin
  if Value <> FAlignment then begin
    FAlignment := Value;
    { NOTE: the legacy design calls the TWinControl.RecreateWnd method; the
      LCL equivalent is a standalone procedure taking the control. }
    RecreateWnd(Self);
  end;
end;

function TCubxUnicodeEdit.AddEditButton(RightAligned: Boolean;
  AWidth: Integer): TCubxEditButton;
begin
  Result := TCubxEditButton.Create(Self);
  Result.Parent := Self;
  Result.FreeNotification(Self);
  if RightAligned then
    Result.Align := alRight
  else
    Result.Align := alLeft;
  if AWidth = -1 then
    Result.Width := GetSystemMetrics(SM_CXVSCROLL)
  else
    Result.Width := AWidth;
  UpdateEditRect;
end;

function TCubxUnicodeEdit.HasEditButton: Boolean;
var
  I: Integer;
begin
  Result := False;
  if not HandleAllocated then Exit;
  for I := 0 to ControlCount - 1 do begin
    if Controls[I] is TCubxEditButton then begin
      Result := True;
      Break;
    end;
  end;
end;

procedure TCubxUnicodeEdit.UpdateEditRect;
var
  I, X1, X2: Integer;
  B: TCubxEditButton;
  LP: LPARAM;
begin
  if not HandleAllocated then Exit;

  X1 := 0;
  X2 := 0;

  for I := 0 to ControlCount - 1 do begin
    if Controls[I] is TCubxEditButton then begin
      B := Controls[I] as TCubxEditButton;
      if B.Visible then
        case B.Align of
          alLeft: X1 := X1 + B.Width;
          alRight: X2 := X2 + B.Width;
        end;
    end;
  end;

  if X1 > 0 then Inc(X1, 2);
  if X2 > 0 then Inc(X2, 2);

  { NOTE: FPC's Windows unit does not declare the legacy design's MakeLParam
    helper, and FPC's LongRec variant record is 32-bit wide while the
    win64 LPARAM is 64-bit, so the margins are packed arithmetically
    (Lo = left margin, Hi = right margin). }
  LP := LPARAM(X1) or (LPARAM(X2) shl 16);
  SendMessage(Handle, EM_SETMARGINS, EC_LEFTMARGIN or EC_RIGHTMARGIN, LP);
end;

procedure TCubxUnicodeEdit.CMEnabledChanged(var Message: TLMessage);
var
  I: Integer;
begin
  inherited;
  for I := 0 to ControlCount - 1 do
    if Controls[I] is TCubxEditButton then
      TCubxEditButton(Controls[I]).Enabled := Enabled;
end;

procedure TCubxUnicodeEdit.CMFontChanged(var Message: TLMessage);
begin
  { NOTE: the legacy design calls inherited (the VCL font-change
    bookkeeping); LCL's control chain declares no CM_FONTCHANGED
    handler - TControl.FontChanged broadcasts the message via Perform
    and the port's handler is its first receiver. }
  UpdateEditRect;
end;

{ TCubxEdit }

constructor TCubxEdit.Create(AOwner: TComponent);
begin
  inherited;
  FHotTrack := True;
  FBorderStyle := bsSingle;
  CubxSkinManager.AddSkinNotification(Self);

  if not (csDesigning in ComponentState) then
    DoubleBuffered := True;
end;

destructor TCubxEdit.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  inherited;
end;

procedure TCubxEdit.CMEnabledChanged(var Message: TLMessage);
begin
  inherited;
  FMouseInControl := False;
  if FHotTrack then InvalidateFrame;
end;

procedure TCubxEdit.CMEnter(var Message: TLMessage);
begin
  inherited;
  FMouseInControl := True;
  if FHotTrack then InvalidateFrame;
end;

procedure TCubxEdit.CMExit(var Message: TLMessage);
begin
  inherited;
  FMouseInControl := False;
  if FHotTrack then InvalidateFrame;
end;

procedure TCubxEdit.CMMouseEnter(var Message: TLMessage);
begin
  inherited;
  if not FMouseInControl then begin
    FMouseInControl := True;
    if FHotTrack and not Focused and (HasEditButton or CubxCanEditFrameBeHotTracked(Self, BorderStyle)) then
      InvalidateFrame;
  end;
end;

procedure TCubxEdit.CMMouseLeave(var Message: TLMessage);
begin
  inherited;
  if FMouseInControl then begin
    FMouseInControl := False;
    if FHotTrack and not Focused and (HasEditButton or CubxCanEditFrameBeHotTracked(Self, BorderStyle)) then
      InvalidateFrame;
  end;
end;

procedure TCubxEdit.InvalidateFrame;
begin
  if HandleAllocated then
    RedrawWindow(Handle, nil, 0, RDW_FRAME or RDW_ERASE or RDW_INVALIDATE or RDW_ALLCHILDREN);
end;

procedure TCubxEdit.SetBorderStyle(Value: TBorderStyle);
begin
  if FBorderStyle <> Value then begin
    FBorderStyle := Value;
    InvalidateFrame;
  end;
end;

procedure TCubxEdit.WMSkinChange(var Message: TLMessage);
begin
  inherited;
  InvalidateFrame;
end;

{ TCubxCustomButtonEdit }

constructor TCubxCustomButtonEdit.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle - [csSetCaption];
  FEditButton := AddEditButton(True, 19);
end;

destructor TCubxCustomButtonEdit.Destroy;
begin
  FreeAndNil(FEditButton);
  inherited;
end;

procedure TCubxCustomButtonEdit.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if (AComponent = FEditButton) and (Operation = opRemove) then
    FEditButton := nil;
end;

procedure TCubxCustomButtonEdit.SetName(const Value: TComponentName);
begin
  inherited SetName(Value);
  if not (csLoading in ComponentState) then begin
    FEditButton.Caption := '...';
    Text := '';
  end;
end;

{ TCubxSpinEditOptions }

constructor TCubxSpinEditOptions.Create;
begin
  inherited Create;
  FDecimal := 2;
  FIncrement := 1;
  FValueSnap := True;
  FValueType := spnInteger;
  FMouseWheel := True;
end;

procedure TCubxSpinEditOptions.DoValueChanged;
begin
  if Assigned(FOnValueChanged) then FOnValueChanged(Self);
end;

function TCubxSpinEditOptions.GetValueAsInteger: Int64;
begin
  Result := Round(Value);
end;

function TCubxSpinEditOptions.IsIncrementStored: Boolean;
begin
  Result := FIncrement <> 1;
end;

function TCubxSpinEditOptions.IsMaxValueStored: Boolean;
begin
  Result := FMaxValue <> 0;
end;

function TCubxSpinEditOptions.IsMinValueStored: Boolean;
begin
  Result := FMinValue <> 0;
end;

function TCubxSpinEditOptions.IsValueStored: Boolean;
begin
  Result := FValue <> 0;
end;

procedure TCubxSpinEditOptions.SetDecimal(NewDecimal: Integer);
begin
  if NewDecimal > 10 then NewDecimal := 10;
  if NewDecimal < 0 then NewDecimal := 0;
  if NewDecimal <> FDecimal then begin
    FDecimal := NewDecimal;
    UpdateTextFromValue;
  end;
end;

procedure TCubxSpinEditOptions.SetMaxValue(const NewValue: Extended);
begin
  if NewValue <> FMaxValue then begin
    FMaxValue := NewValue;
    if FValue > NewValue then SetValue(NewValue);
  end;
end;

procedure TCubxSpinEditOptions.SetMinValue(const NewValue: Extended);
begin
  if NewValue <> FMinValue then begin
    FMinValue := NewValue;
    if FValue < NewValue then SetValue(NewValue);
  end;
end;

procedure TCubxSpinEditOptions.SetPostfix(const ValueString: string);
begin
  if FPostfix <> ValueString then begin
    FPostfix := ValueString;
    UpdateTextFromValue;
  end;
end;

procedure TCubxSpinEditOptions.SetPrefix(const ValueString: string);
begin
  if FPrefix <> ValueString then begin
    FPrefix := ValueString;
    UpdateTextFromValue;
  end;
end;

procedure TCubxSpinEditOptions.SetValue(const NewValue: Extended);
begin
  if NewValue <> FValue then
    if (FMaxValue = FMinValue) or
      (FMaxValue <> FMinValue) and (NewValue >= FMinValue) and (NewValue <= FMaxValue) then
    begin
      FValue := NewValue;
      DoValueChanged;
      UpdateTextFromValue;
    end;
end;

procedure TCubxSpinEditOptions.SetValueAsInteger(const NewValue: Int64);
begin
  Value := NewValue;
end;

procedure TCubxSpinEditOptions.SetValueType(NewType: TCubxSpinType);
begin
  if NewType <> FValueType then begin
    FValueType := NewType;
    if NewType in [spnInteger, spnHex] then FIncrement := Max(Round(FIncrement), 1);
    UpdateTextFromValue;
  end;
end;

procedure TCubxSpinEditOptions.UpdateTextFromValue;
var
  WS: string;
begin
  WS := '';
  case FValueType of
    spnInteger: WS := IntToStr(Round(FValue));
    spnFloat:   WS := FloatToStrF(FValue, ffFixed, 15, FDecimal);
    spnHex:     WS := IntToHex(Round(FValue), 1);
  end;
  if Assigned(FOnSetText) then FOnSetText(Self, FPrefix + WS + FPostfix);
end;

procedure TCubxSpinEditOptions.UpdateValueFromText(RevertWhenInvalid: Boolean = True);
var
  WS: string;
  PrevValue, NewValue: Extended;
  I: Integer;
  Dummy: Boolean;
begin
  PrevValue := FValue;
  NewValue := FValue;
  Dummy := True;
  WS := '';
  if Assigned(FOnGetText) then FOnGetText(Self, WS, Dummy);

  // Remove the Prefix and Postfix from the text
  I := Pos(Prefix, WS);
  if I > 0 then
    Delete(WS, I, Length(Prefix));
  I := Pos(Postfix, WS);
  if I > 0 then
    Delete(WS, I, Length(Postfix));

  // Try to parse the text to get the value
  WS := Trim(WS);
  if Length(WS) > 0 then begin
    case FValueType of
      spnInteger: NewValue := StrToInt64Def(WS, Round(PrevValue));
      spnFloat:   NewValue := StrToFloatDef(WS, PrevValue);
      spnHex:     NewValue := StrToInt64Def('$' + WS, Round(PrevValue));
    end;
  end;

  if RevertWhenInvalid or (NewValue <> PrevValue) then begin
    SetValue(NewValue);
    UpdateTextFromValue;
  end;
end;

procedure TCubxSpinEditOptions.ValueInc;
var
  NewValue: Extended;
begin
  if FValueSnap then
    NewValue := Math.Floor(FValue / FIncrement + 1 + FIncrement * 0.0000000001) * FIncrement
  else
    NewValue := FValue + FIncrement;
  SetValue(NewValue);
end;

procedure TCubxSpinEditOptions.ValueDec;
var
  NewValue: Extended;
begin
  if FValueSnap then
    NewValue := Math.Ceil(FValue / FIncrement - 1 - FIncrement * 0.0000000001) * FIncrement
  else
    NewValue := FValue - FIncrement;
  SetValue(NewValue);
end;

{ TCubxSpinEdit }

constructor TCubxSpinEdit.Create(AOwner: TComponent);
begin
  inherited;
  Alignment := taRightJustify;

  FSpinOptions := TCubxSpinEditOptions.Create;
  FSpinOptions.OnGetText := @SpinOptionsGetText;
  FSpinOptions.OnSetText := @SpinOptionsSetText;

  FSpinButton := TCubxSpinButton.Create(Self);
  FSpinButton.Parent := Self;
  FSpinButton.FreeNotification(Self);
  FSpinButton.OnUpClick := @UpClick;
  FSpinButton.OnDownClick := @DownClick;
  FSpinButton.Align := alRight;
  FSpinButton.Width := CDefaultSpinButtonSize;
  UpdateEditRect;

  Text := '0';
end;

destructor TCubxSpinEdit.Destroy;
begin
  FreeAndNil(FSpinOptions);
  FreeAndNil(FSpinButton);
  inherited;
end;

procedure TCubxSpinEdit.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if (AComponent = FSpinButton) and (Operation = opRemove) then
    FSpinButton := nil;
end;

procedure TCubxSpinEdit.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited;
  case Key of
    VK_UP: SpinOptions.ValueInc;
    VK_DOWN: SpinOptions.ValueDec;
  end;
end;

procedure TCubxSpinEdit.KeyPress(var Key: Char);
begin
  inherited;
  if Key = #13 then begin
    Key := #0;
    SpinOptions.UpdateValueFromText;
  end;
end;

procedure TCubxSpinEdit.UpClick(Sender: TObject);
begin
  SpinOptions.ValueInc;
end;

procedure TCubxSpinEdit.DownClick(Sender: TObject);
begin
  SpinOptions.ValueDec;
end;

function TCubxSpinEdit.DoMouseWheelDown(Shift: TShiftState;
  MousePos: TPoint): Boolean;
begin
  Result := inherited DoMouseWheelDown(Shift, MousePos);
  if not Result and SpinOptions.MouseWheel then
    SpinOptions.ValueDec;
end;

function TCubxSpinEdit.DoMouseWheelUp(Shift: TShiftState;
  MousePos: TPoint): Boolean;
begin
  Result := inherited DoMouseWheelUp(Shift, MousePos);
  if not Result and SpinOptions.MouseWheel then
    SpinOptions.ValueInc;
end;

procedure TCubxSpinEdit.Change;
begin
  if FExtendedAccept then
    SpinOptions.UpdateValueFromText(False); // Don't revert when an invalid text is entered
  inherited;
end;

function TCubxSpinEdit.GetValue: Extended;
begin
  Result := SpinOptions.Value;
end;

procedure TCubxSpinEdit.SetValue(const Value: Extended);
begin
  SpinOptions.Value := Value;
end;

function TCubxSpinEdit.GetValueChanged: TNotifyEvent;
begin
  Result := SpinOptions.OnValueChanged;
end;

procedure TCubxSpinEdit.SetValueChanged(const ValueChangedEvent: TNotifyEvent);
begin
  SpinOptions.OnValueChanged := ValueChangedEvent;
end;

procedure TCubxSpinEdit.SpinOptionsGetText(Sender: TObject;
  var NewText: string; var Accept: Boolean);
begin
  // Event used by SpinOptions to get the text from the edit control
  NewText := Text;
end;

procedure TCubxSpinEdit.SpinOptionsSetText(Sender: TObject;
  const AText: string);
var
  L, L2: Integer;
begin
  // Event used by SpinOptions to set the edit control text
  if Text = AText then Exit;

  // Change the EditControl text and reposition the edit caret
  L := Length(Text);
  Text := AText;
  L2 := Length(Text);
  if L2 > L then
    SelStart := L + Length(SpinOptions.Prefix);
end;

procedure TCubxSpinEdit.WMKillFocus(var Message: TWMKillFocus);
begin
  SpinOptions.UpdateValueFromText;
  inherited;
end;

{ TCubxComboBox }

constructor TCubxComboBox.Create(AOwner: TComponent);
begin
  inherited;
  FAutoItemHeight := True;
  FMouseTimer := nil;
  FHotTrack := True;
  CubxSkinManager.AddSkinNotification(Self);

  { NOTE: the legacy design enables double buffering here, but the line is
    commented out in the legacy design itself (a conflict when painting on
    Glass); the port omits it, matching the legacy design's active state. }
end;

destructor TCubxComboBox.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  if Assigned(FMouseTimer) then begin
    FMouseTimer.Enabled := False;
    FreeAndNil(FMouseTimer);
  end;
  inherited;
end;

procedure TCubxComboBox.CloseUp;
begin
  inherited;
  InvalidateFrame;
end;

procedure TCubxComboBox.CMEnter(var Message: TLMessage);
begin
  inherited;
  FMouseInControl := True;
  InvalidateFrame;
end;

procedure TCubxComboBox.CMExit(var Message: TLMessage);
begin
  inherited;
  FMouseInControl := False;
  InvalidateFrame;
end;

procedure TCubxComboBox.CMMouseEnter(var Message: TLMessage);
begin
  inherited;
  if Message.LParam = 0 then begin
    if not (csDestroying in ComponentState) and not FMouseInControl and HandleAllocated then begin
      FMouseInControl := True;
      if FHotTrack and not Focused then
        InvalidateFrame;
      if not Assigned(FMouseTimer) then begin
        FMouseTimer := TTimer.Create(nil);
        FMouseTimer.Enabled := False;
        FMouseTimer.Interval := 125;
        FMouseTimer.OnTimer := @MouseTimerHandler;
        FMouseTimer.Enabled := True;
      end;
    end;
  end;
end;

{ NOTE: the LCL widgetset pre-casts the native owner-draw state bits
  into the TOwnerDrawState set delivered with LM_DRAWLISTITEM (the LCL
  enum ordinals mirror the native bit positions), so the legacy design's
  LongRec parse and the extra ODS_DEFAULT/ODS_COMBOBOXEDIT augmentation
  are redundant here. }
procedure TCubxComboBox.LMDrawListItem(var Message: TLMDrawListItem);
var
  State: TOwnerDrawState;
begin
  with Message.DrawListItemStruct^ do
  begin
    State := ItemState;

    Canvas.Handle := DC;
    Canvas.Lock;
    try
      Canvas.Font := Font;
      Canvas.Brush := Brush;
      if (Integer(ItemID) >= 0) and (Integer(ItemID) < Items.Count) then begin
        DrawItemBackground(ItemID, Area, State);
        { NOTE: the legacy design calls TControlCanvas.UpdateTextFlags
          here; the LCL's TControlCanvas has no such method. }
        Canvas.Brush.Style := bsClear;
        DrawItem(ItemID, Area, State);
      end
      else
        CubxDrawXPListItemBackground(Self, Canvas, Area, False, False,
          odFocused in State)
    finally
      Canvas.Unlock;
      Canvas.Handle := 0;
    end;
  end;
end;

procedure TCubxComboBox.MouseTimerHandler(Sender: TObject);
var
  P: TPoint;
  R: TRect;
  InControl: Boolean;
begin
  if not (csDestroying in ComponentState) and not DroppedDown and HandleAllocated and GetCursorPos(P) then begin
    GetWindowRect(Handle, R);
    InControl := PtInRect(R, P);
    if InControl <> FMouseInControl then begin
      FMouseInControl := InControl;
      if FHotTrack and not Focused then InvalidateFrame;
    end;

    if not InControl then begin
      FMouseTimer.Enabled := False;
      FreeAndNil(FMouseTimer);
    end;
  end;
end;

procedure TCubxComboBox.DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
  const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawBackground) then FOnDrawBackground(Self, ACanvas, ARect,
    PaintStage, PaintDefault);
end;

procedure TCubxComboBox.DoDrawItem(ACanvas: TCanvas; var ARect: TRect;
  Index: Integer; const State: TOwnerDrawState;
  const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawItem) then FOnDrawItem(Self, ACanvas, ARect, Index, State, PaintStage, PaintDefault);
end;

procedure TCubxComboBox.DoDrawItemBackground(ACanvas: TCanvas;
  var ARect: TRect; Index: Integer; const State: TOwnerDrawState;
  const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawItemBackground) then FOnDrawItemBackground(Self, ACanvas, ARect, Index, State, PaintStage, PaintDefault);
end;

procedure TCubxComboBox.DrawItem(Index: Integer; Rect: TRect;
  State: TOwnerDrawState);
var
  Flags: Integer;
  PaintDefault: Boolean;
begin
  // Draw the item text
  PaintDefault := True;
  DoDrawItem(Canvas, Rect, Index, State, pstPrePaint, PaintDefault);
  if PaintDefault then begin
    { NOTE: the legacy design applies DrawTextBiDiModeFlags here; the LCL
      has no such helper, so the RTL flag is applied manually (the
      idiom used throughout this port). }
    Flags := DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX;
    if UseRightToLeftAlignment then
      Flags := Flags or DT_RTLREADING;
    Inc(Rect.Left, 2);

    // [Bugfix] Delphi 7-2009 bug:
    // When the Style is set to csDropDownList and the control is disabled the
    // text is not painted with csGrayText. This is a VCL bug the same happens
    // with TComboBox when you set it to csDropDownFixed (TCubxComboBox uses
    // csDropDownFixed instead of csDropDownList).
    { NOTE: the legacy design leaves the font color changed after this
      (no restore) - the quirk is mirrored. }
    if odDisabled in State then
      Canvas.Font.Color := clGrayText;
    CubxDrawXPText(Canvas, Items[Index], Rect, Flags);
  end;

  PaintDefault := True;
  DoDrawItem(Canvas, Rect, Index, State, pstPostPaint, PaintDefault);
end;

procedure TCubxComboBox.DrawItemBackground(Index: Integer; Rect: TRect;
  State: TOwnerDrawState);
var
  PaintDefault: Boolean;
begin
  // Draw the list items background
  PaintDefault := True;
  DoDrawItemBackground(Canvas, Rect, Index, State, pstPrePaint, PaintDefault);
  if PaintDefault then
    CubxDrawXPListItemBackground(Self, Canvas, Rect, odSelected in State,
      False, odFocused in State);

  PaintDefault := True;
  DoDrawItemBackground(Canvas, Rect, Index, State, pstPostPaint, PaintDefault);
end;

procedure TCubxComboBox.DropDown;
begin
  { NOTE: the legacy design recalculates the drop-down width here when the
    AutoDropDownWidth property is set (a pre-Delphi-11 compatibility
    block); the property has no LCL counterpart and the width helper
    (CubxCalcMaxDropDownWidth) is deferred to pass 4.5c, so the block
    is dropped. }
  inherited;
end;

function TCubxComboBox.GetDropDownButtonRect: TRect;
var
  ButtonWidth: Integer;
begin
  if Style = csSimple then
    ButtonWidth := 0
  else
    ButtonWidth := GetSystemMetrics(SM_CXHSCROLL);
  Result.Left := Width - ButtonWidth;
  Result.Top := 0;
  Result.Right := Result.Left + ButtonWidth;
  Result.Bottom := Height;

  case CubxSkinManager.GetSkinType(Self) of
    sknNone, sknWindows:
      begin
        InflateRect(Result, 0, -1);
        OffsetRect(Result, -1, 0);
      end;
    { NOTE: the legacy design's themed case also lists the Delphi-style
      skin type; that backend drops. }
    sknSkin:
      begin
        InflateRect(Result, 0, -2);
        OffsetRect(Result, -2, 0);
      end;
  end;
end;

function TCubxComboBox.GetMouseInDropDownButton: Boolean;
var
  P: TPoint;
  ButtonR: TRect;
  ButtonWidth: Integer;
begin
  Result := False;

  if not (csDesigning in ComponentState) and GetCursorPos(P) then begin
    P := ScreenToClient(P);
    if Style = csSimple then
      ButtonWidth := 0
    else
      ButtonWidth := GetSystemMetrics(SM_CXHSCROLL);
    ButtonR.Left := Width - ButtonWidth;
    ButtonR.Top := 0;
    ButtonR.Right := ButtonR.Left + ButtonWidth;
    ButtonR.Bottom := Height;

    Result := PtInRect(ButtonR, P);
  end;
end;

procedure TCubxComboBox.InvalidateFrame;
begin
  if HandleAllocated then
    Invalidate;
end;

procedure TCubxComboBox.UpdateDropDownButton;
var
  ButtonState: Boolean;
begin
  if not DroppedDown and not Focused then begin
    ButtonState := GetMouseInDropDownButton;
    if ButtonState <> FMouseInDropDownButton then
      InvalidateFrame;
    FMouseInDropDownButton := ButtonState;
  end;
end;

function TCubxComboBox.GetItemHeight: Integer;
// Automatically update the Height/ItemHeight when Style is csDropDown,
// csDropDownList or csSimple
{ NOTE: the legacy design spells this GetItemHt (a VCL-era name); the LCL
  spells it GetItemHeight. }
begin
  // CB_GETITEMHEIGHT doesn't work when Style is csOwnerDrawFixed or
  // csOwnerDrawVariable.
  // Since TCubxComboBox is always owner-drawed we must calculate the
  // ItemHeight based on the font when Style <> csOwnerDrawFixed/csOwnerDrawVariable.
  // Look at TCustomComboBox.GetItemHeight
  if Style in [csOwnerDrawFixed, csOwnerDrawVariable] then
    Result := inherited GetItemHeight
  else
    if not FAutoItemHeight then  // When AutoItemHeight is turned off return the ItemHeight
      Result := FInternalItemHeight
    else
      Result := CubxGetControlTextHeight(Self, Font);
end;

procedure TCubxComboBox.SetItemHeight(const Value: Integer);
begin
  if Value > 0 then
    FInternalItemHeight := Value;
  inherited;
end;

procedure TCubxComboBox.WMMouseMove(var Message: TLMMouseMove);
begin
  inherited;
  UpdateDropDownButton;
end;

procedure TCubxComboBox.WMPaint(var Message: TLMPaint);
var
  ACanvas: TControlCanvas;
  R, ButtonR: TRect;
  ButtonWidth: Integer;
  PaintDefault, HotTrackFrame, VistaNewComCtrls: Boolean;
begin
  inherited;

  ACanvas := TControlCanvas.Create;
  try
    ACanvas.Control := Self;
    ACanvas.Lock; { lock the canvas to prevent flicker on mouse click }
    GetWindowRect(Handle, R);
    OffsetRect(R, -R.Left, -R.Top);

    if Style = csSimple then
      ButtonWidth := 0
    else
      ButtonWidth := GetSystemMetrics(SM_CXHSCROLL);

    ExcludeClipRect(ACanvas.Handle, 2, 2, R.Right - 2 - ButtonWidth, R.Bottom - 2);
    try
      PaintDefault := True;
      DoDrawBackground(ACanvas, R, pstPrePaint, PaintDefault);

      { NOTE: the legacy design relies on its VCL canvas state here; the
        LCL TControlCanvas does not adopt the control's font, so the
        canvas passed to the draw events carries the default font. }
      // Don't custom paint if we are on Vista with ComCtrls 6, let the
      // OS draw the frame
      VistaNewComCtrls := not (csDesigning in ComponentState)
        and CubxIsWinVistaOrUp
        and (CubxSkinManager.GetSkinType(Self) = sknWindows);

      if PaintDefault and (CubxSkinManager.GetSkinType(Self) <> sknNone)
        and not VistaNewComCtrls then begin
        if csDesigning in ComponentState then
          HotTrackFrame := False
        else if FHotTrack then
          HotTrackFrame := FMouseInControl or Focused
        else
          HotTrackFrame := DroppedDown;

        ButtonR := GetDropDownButtonRect;
        if CubxSkinManager.GetSkinType(Self) = sknSkin then
          CubxDrawParentBackground(Self, ACanvas.Handle, R);
        CubxDrawXPEditFrame(Self, ACanvas, R, Enabled, HotTrackFrame,
          False, False, CubxGetControlDPI(Self));
        if Style <> csSimple then
          CubxDrawXPComboButton(Self, ACanvas, ButtonR, Enabled,
            HotTrackFrame, GetMouseInDropDownButton, DroppedDown, True,
            CubxGetControlDPI(Self));
      end;

      PaintDefault := True;
      DoDrawBackground(ACanvas, R, pstPostPaint, PaintDefault);
    finally
      SelectClipRgn(ACanvas.Handle, 0);
    end;
  finally
    ACanvas.Unlock;
    ACanvas.Free;
  end;
end;

{ NOTE: see the declaration NOTE - the legacy design keys this handler to
  its private font-changed message; the port keys to CM_FONTCHANGED. }
procedure TCubxComboBox.CMFontChanged(var Message: TLMessage);
// Automatically update the Height/ItemHeight when Style is csDropDown,
// csDropDownList or csSimple
// Recreate when the font is changed
begin
  if not FFontChanging and not (Style in [csOwnerDrawFixed, csOwnerDrawVariable]) then begin
    FFontChanging := True;
    if not DroppedDown and HandleAllocated then
      RecreateWnd(Self);
    FFontChanging := False;
  end;
end;

procedure TCubxComboBox.WMSkinChange(var Message: TLMessage);
begin
  inherited;
  InvalidateFrame;
end;

{ TCubxListBox }

constructor TCubxListBox.Create(AOwner: TComponent);
begin
  inherited;
  FHotTrack := True;
  CubxSkinManager.AddSkinNotification(Self);
  Style := lbOwnerDrawFixed;
end;

destructor TCubxListBox.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  inherited;
end;

procedure TCubxListBox.InvalidateBorders;
begin
  if HandleAllocated then
    RedrawWindow(Handle, nil, 0, RDW_FRAME or RDW_INVALIDATE);
end;

procedure TCubxListBox.SetHotTrack(const Value: Boolean);
begin
  if FHotTrack <> Value then begin
    FHotTrack := Value;
    InvalidateBorders;
  end;
end;

procedure TCubxListBox.CMMouseEnter(var Message: TLMessage);
begin
  inherited;
  if FHotTrack and not FHotTracking then begin
    FHotTracking := True;
    if CubxCanEditFrameBeHotTracked(Self, BorderStyle) then
      InvalidateBorders;
  end;
end;

procedure TCubxListBox.CMMouseLeave(var Message: TLMessage);
begin
  inherited;
  if FHotTrack and FHotTracking and not FChildFocused then begin
    FHotTracking := False;
    if CubxCanEditFrameBeHotTracked(Self, BorderStyle) then
      InvalidateBorders;
  end;
end;

{ NOTE: see the field NOTE - the legacy design's CM_FOCUSCHANGED handler
  is dropped (the LCL never dispatches the message). }

{ NOTE: the LCL widgetset pre-casts the native owner-draw state bits
  into the TOwnerDrawState set delivered with LM_DRAWLISTITEM (the LCL
  enum ordinals mirror the native bit positions), so the legacy design's
  LoWord parse is redundant here. }
procedure TCubxListBox.LMDrawListItem(var Message: TLMDrawListItem);
var
  State: TOwnerDrawState;
begin
  with Message.DrawListItemStruct^ do
  begin
    State := ItemState;
    Canvas.Handle := DC;
    Canvas.Lock;
    try
      Canvas.Font := Font;
      Canvas.Brush := Brush;
      if (Integer(ItemID) >= 0) and (Integer(ItemID) < Items.Count) then begin
        DrawItemBackground(ItemID, Area, State);
        Canvas.Brush.Style := bsClear;
        DrawItem(ItemID, Area, State);
      end
      else
        Canvas.FillRect(Area);
    finally
      Canvas.Unlock;
      Canvas.Handle := 0;
    end;
  end;
end;

procedure TCubxListBox.DoDrawItem(ACanvas: TCanvas; var ARect: TRect;
  Index: Integer; const State: TOwnerDrawState;
  const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawItem) then FOnDrawItem(Self, ACanvas, ARect, Index, State, PaintStage, PaintDefault);
end;

procedure TCubxListBox.DoDrawItemBackground(ACanvas: TCanvas; var ARect: TRect;
  Index: Integer; const State: TOwnerDrawState;
  const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawItemBackground) then FOnDrawItemBackground(Self, ACanvas, ARect, Index, State, PaintStage, PaintDefault);
end;

procedure TCubxListBox.DrawItem(Index: Integer; Rect: TRect;
  State: TOwnerDrawState);
var
  R: TRect;
  Flags: Integer;
  PaintDefault: Boolean;
begin
  // Draw the item text
  PaintDefault := True;
  DoDrawItem(Canvas, Rect, Index, State, pstPrePaint, PaintDefault);
  if PaintDefault then begin
    { NOTE: the legacy design applies DrawTextBiDiModeFlags here; the LCL
      has no such helper, so the RTL flag is applied manually (the
      idiom used throughout this port). }
    Flags := DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX;
    if UseRightToLeftAlignment then
      Flags := Flags or DT_RTLREADING;

    { NOTE: the legacy design adjusts the flags here for the list box's
      TabWidth (a manual DT_EXPANDTABS workaround); the LCL list box
      has no TabWidth, so the block is dropped. }

    // Add a margin to the rect
    R := Rect;
    if not UseRightToLeftAlignment then
      Inc(R.Left, 3)
    else
      Dec(R.Right, 3);
    CubxDrawXPText(Canvas, Items[Index], R, Flags);
  end;

  PaintDefault := True;
  DoDrawItem(Canvas, Rect, Index, State, pstPostPaint, PaintDefault);
end;

procedure TCubxListBox.DrawItemBackground(Index: Integer; Rect: TRect;
  State: TOwnerDrawState);
var
  PaintDefault: Boolean;
begin
  // Draw the item background
  PaintDefault := True;
  DoDrawItemBackground(Canvas, Rect, Index, State, pstPrePaint, PaintDefault);
  if PaintDefault then
    CubxDrawXPListItemBackground(Self, Canvas, Rect, odSelected in State,
      False, odFocused in State);

  PaintDefault := True;
  DoDrawItemBackground(Canvas, Rect, Index, State, pstPostPaint, PaintDefault);
end;

procedure TCubxListBox.WMSkinChange(var Message: TLMessage);
begin
  inherited;
  InvalidateBorders;
end;

{ TCubxCheckListBox }

constructor TCubxCheckListBox.Create(AOwner: TComponent);
begin
  inherited;
  FHotTrack := True;
  CubxSkinManager.AddSkinNotification(Self);
  Style := lbOwnerDrawFixed;
end;

destructor TCubxCheckListBox.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  inherited;
end;

procedure TCubxCheckListBox.InvalidateBorders;
begin
  if HandleAllocated then
    RedrawWindow(Handle, nil, 0, RDW_FRAME or RDW_INVALIDATE);
end;

procedure TCubxCheckListBox.SetHotTrack(const Value: Boolean);
begin
  if FHotTrack <> Value then begin
    FHotTrack := Value;
    InvalidateBorders;
  end;
end;

procedure TCubxCheckListBox.CMMouseEnter(var Message: TLMessage);
begin
  inherited;
  if FHotTrack and not FHotTracking then begin
    FHotTracking := True;
    if CubxCanEditFrameBeHotTracked(Self, BorderStyle) then
      InvalidateBorders;
  end;
end;

procedure TCubxCheckListBox.CMMouseLeave(var Message: TLMessage);
begin
  inherited;
  if FHotTrack and FHotTracking and not FChildFocused then begin
    FHotTracking := False;
    if CubxCanEditFrameBeHotTracked(Self, BorderStyle) then
      InvalidateBorders;
  end;
end;

{ NOTE: see the field NOTE - the legacy design's CM_FOCUSCHANGED handler
  is dropped (the LCL never dispatches the message). }

{ NOTE: the LCL widgetset pre-casts the native owner-draw state bits
  into the TOwnerDrawState set delivered with LM_DRAWLISTITEM (the LCL
  enum ordinals mirror the native bit positions), so the legacy design's
  LongRec parse is redundant here. }
procedure TCubxCheckListBox.LMDrawListItem(var Message: TLMDrawListItem);
var
  AState: TOwnerDrawState;
begin
  if Items.Count = 0 then Exit;

  with Message.DrawListItemStruct^ do
  begin
    AState := ItemState;
    Canvas.Handle := DC;
    Canvas.Lock;
    try
      Canvas.Font := Font;
      Canvas.Brush := Brush;
      if (Integer(ItemID) >= 0) and (Integer(ItemID) < Items.Count) then begin
        // Exclude the checkbox area
        if not Header[ItemID] then
          if not UseRightToLeftAlignment then
            Area.Left := Area.Left + GetCheckWidth
          else
            Area.Right := Area.Right - GetCheckWidth;

        DrawItemBackground(ItemID, Area, AState);
        Canvas.Brush.Style := bsClear;
        DrawItem(ItemID, Area, AState);
      end
      else
        Canvas.FillRect(Area);
    finally
      Canvas.Unlock;
      Canvas.Handle := 0;
    end;
  end;
end;

procedure TCubxCheckListBox.DoDrawItem(ACanvas: TCanvas; var ARect: TRect;
  Index: Integer; const AState: TOwnerDrawState;
  const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawItem) then FOnDrawItem(Self, ACanvas, ARect, Index, AState, PaintStage, PaintDefault);
end;

procedure TCubxCheckListBox.DoDrawItemBackground(ACanvas: TCanvas;
  var ARect: TRect; Index: Integer; const AState: TOwnerDrawState;
  const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawItemBackground) then FOnDrawItemBackground(Self, ACanvas, ARect, Index, AState, PaintStage, PaintDefault);
end;

procedure TCubxCheckListBox.DrawItem(Index: Integer; Rect: TRect;
  AState: TOwnerDrawState);
var
  R: TRect;
  Flags: Integer;
  PaintDefault: Boolean;
begin
  // Draw the item text
  PaintDefault := True;
  DoDrawItem(Canvas, Rect, Index, AState, pstPrePaint, PaintDefault);
  if PaintDefault then begin
    { NOTE: the legacy design applies DrawTextBiDiModeFlags here; the LCL
      has no such helper, so the RTL flag is applied manually (the
      idiom used throughout this port). }
    Flags := DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX;
    if UseRightToLeftAlignment then
      Flags := Flags or DT_RTLREADING;

    // Add a margin to the rect
    R := Rect;
    if not UseRightToLeftAlignment then
      Inc(R.Left, CubxPPIScale(3, CubxGetControlDPI(Self)))
    else
      Dec(R.Right, CubxPPIScale(3, CubxGetControlDPI(Self)));
    CubxDrawXPText(Canvas, Items[Index], R, Flags);
  end;

  PaintDefault := True;
  DoDrawItem(Canvas, Rect, Index, AState, pstPostPaint, PaintDefault);
end;

procedure TCubxCheckListBox.DrawItemBackground(Index: Integer; ARect: TRect;
  AState: TOwnerDrawState);
var
  ACheckWidth: Integer;
  R: TRect;
  PaintDefault: Boolean;
begin
  // Draw the checkbox, background and focus
  PaintDefault := True;
  DoDrawItemBackground(Canvas, ARect, Index, AState, pstPrePaint, PaintDefault);
  if PaintDefault then begin
    if not Header[Index] then begin
      // Draw the checkbox
      ACheckWidth := GetCheckWidth;
      if not UseRightToLeftAlignment then begin
        R.Right := ARect.Left;
        R.Left := R.Right - ACheckWidth;
      end
      else begin
        R.Left := ARect.Right;
        R.Right := R.Left + ACheckWidth;
      end;
      R.Top := ARect.Top + (ARect.Bottom - ARect.Top - ACheckWidth) div 2;
      R.Bottom := R.Top + ACheckWidth;

      if CubxSkinManager.GetSkinType(Self) = sknSkin then
        Canvas.FillRect(R);
      CubxDrawXPCheckBoxGlyph(Self, Canvas, R, ItemEnabled[Index],
        Self.State[Index], False, False, CubxGetControlDPI(Self));

      // Draw the background and focus
      CubxDrawXPListItemBackground(Self, Canvas, ARect, odSelected in AState,
        False, odFocused in AState);
    end
    else begin
      Canvas.Font.Color := HeaderColor;
      Canvas.Brush.Color := HeaderBackgroundColor;
      Canvas.FillRect(ARect);
      if odFocused in AState then
        CubxDrawFocusRect(Canvas, ARect);
    end;
  end;

  PaintDefault := True;
  DoDrawItemBackground(Canvas, ARect, Index, AState, pstPostPaint, PaintDefault);
end;

procedure TCubxCheckListBox.WMSkinChange(var Message: TLMessage);
begin
  inherited;
  InvalidateBorders;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinEditItem                                                 }
{ ---------------------------------------------------------------- }

constructor TCubxSkinEditItem.Create(AOwner: TComponent);
begin
  inherited;
  FEditImageIndex := -1;
  FEditorFontSettings := TCubxFontSettings.Create;
  { NOTE: FPC requires the @ operator when taking a method pointer; the
    legacy design assigned the bare method name (Delphi accepts it). }
  TCubxFontSettingsAccess(FEditorFontSettings).OnChange := @FontSettingsChanged;
  CustomWidth := 64;
  Alignment := taLeftJustify;
end;

destructor TCubxSkinEditItem.Destroy;
begin
  { NOTE: the legacy design frees both font-settings objects; its own
    FFontSettings re-declaration shadows the ancestor's (never assigned,
    dead). The port's ancestor TCubxSkinCustomItem.Destroy frees the
    effective FFontSettings, so only the editor settings are freed here. }
  FreeAndNil(FEditorFontSettings);
  inherited;
end;

function TCubxSkinEditItem.DoAcceptText(var NewText: string): Boolean;
begin
  Result := True;
  if Assigned(FOnAcceptText) then FOnAcceptText(Self, NewText, Result);
end;

function TCubxSkinEditItem.DoAutoComplete(var AText: string): Boolean;
begin
  { NOTE: kept for API parity; the legacy design body is a stub and no
    caller exists in the port yet. }
  Result := False;
end;

procedure TCubxSkinEditItem.DoBeginEdit(Viewer: TCubxSkinEditItemViewer);
begin
  if Assigned(FOnBeginEdit) then
    FOnBeginEdit(Self, Viewer, Viewer.EditControl);
end;

procedure TCubxSkinEditItem.DoChange(const AText: string);
begin
  if Assigned(FOnChange) then FOnChange(Self, AText);
end;

procedure TCubxSkinEditItem.DoTextChanging(const OldText: string;
  var NewText: string; Reason: Integer);
begin
  { NOTE: the LCL spells the case values ecUppercase/ecLowerCase (the
    legacy design's values are ecUpperCase/ecLowerCase); OldText and Reason
    are unused by the legacy design body. }
  case CharCase of
    ecUppercase: NewText := UpperCase(NewText);
    ecLowerCase: NewText := LowerCase(NewText);
  end;
end;

procedure TCubxSkinEditItem.FontSettingsChanged(Sender: TObject);
begin
  Change(True);
end;

function TCubxSkinEditItem.GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
begin
  if not FAllowVerticalEditor and (AView.Orientation = tbvoVertical) then
    Result := inherited GetItemViewerClass(AView)
  else
    Result := TCubxSkinEditItemViewer;
end;

function TCubxSkinEditItem.NeedToRecreateViewer(AViewer: TCubxItemViewer): Boolean;
begin
  Result := GetItemViewerClass(AViewer.View) <> AViewer.ClassType;
end;

procedure TCubxSkinEditItem.SetPasswordChar(Value: Char);
begin
  if Value <> FPasswordChar then begin
    FPasswordChar := Value;
    Change(True);
  end;
end;

procedure TCubxSkinEditItem.SetShowImage(const Value: Boolean);
begin
  if FShowImage <> Value then begin
    FShowImage := Value;
    Change(True);
  end;
end;

function TCubxSkinEditItem.StartEditing(AView: TCubxView): Boolean;
var
  SaveText: string;
begin
  SaveText := Text;
  CubxFocusEditItem(Self, AView);
  // Case Sensitive, Result is true when the text is changed
  Result := Text <> SaveText;
end;

procedure TCubxSkinEditItem.SetAllowVerticalEditor(const Value: Boolean);
begin
  if FAllowVerticalEditor <> Value then begin
    FAllowVerticalEditor := Value;
    Change(True);
  end;
end;

procedure TCubxSkinEditItem.SetCharCase(Value: TEditCharCase);
begin
  if FCharCase <> Value then begin
    FCharCase := Value;
    SetText(Text);  // Updates case
  end;
end;

procedure TCubxSkinEditItem.SetEditCaption(const Value: string);
begin
  if FEditCaption <> Value then begin
    FEditCaption := Value;
    Change(True);
  end;
end;

procedure TCubxSkinEditItem.SetEditorFontSettings(const Value: TCubxFontSettings);
begin
  FEditorFontSettings.Assign(Value);
end;

procedure TCubxSkinEditItem.SetMaxLength(Value: Integer);
begin
  if FMaxLength <> Value then begin
    FMaxLength := Value;
    Change(False);
  end;
end;

procedure TCubxSkinEditItem.SetText(Value: string);
begin
  SetTextEx(Value, tcrSetProperty);
end;

procedure TCubxSkinEditItem.SetTextEx(Value: string; Reason: Integer);
begin
  DoTextChanging(FText, Value, Reason);
  // Case Sensitive, fire the event when the text is changed
  if FText <> Value then begin
    FText := Value;
    Change(False);
    DoChange(Text);
  end;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinEditItemViewer                                           }
{ ---------------------------------------------------------------- }

procedure TCubxSkinEditItemViewer.EditWndProc(var Message: TLMessage);

  procedure AcceptText;
  var
    S: string;
  begin
    S := GetEditControlText;
    if Item.DoAcceptText(S) then Item.SetTextEx(S, tcrEditControl);
  end;

begin
  if FEditControl = nil then
    Exit;

  { NOTE: the raw message keys below mirror the legacy design; the LCL
    widgetset converts WM_CHAR/WM_KEYDOWN/WM_MOUSEWHEEL/WM_KILLFOCUS
    to LM_*/CN_* messages before the control's WindowProc chain sees
    them (the committed CubxExtItems edit viewer uses the same raw-key
    pattern). If the checks below never fire at runtime, re-key them to
    the converted messages and read the payloads from the matching LCL
    message records. }
  if not HandleEditMessage(Message) then begin
    if Message.Msg = WM_CHAR then
      case Word(Message.WParam) of
        VK_TAB: begin
            FEditControlStatus := [ecsAccept];
            AcceptText;
            Exit;
          end;
        VK_RETURN: begin
            FEditControlStatus := [ecsAccept, ecsClose];
            AcceptText;
            Exit;
          end;
        VK_ESCAPE: begin
            FEditControlStatus := [];
            Exit;
          end;
      end;
    { NOTE: LCL chain - call the saved original WindowProc (the
      legacy design called the base edit control's WndProc through an
      access class instead). }
    FOrgEditWndProc(Message);
  end;

  if Message.Msg = WM_KILLFOCUS then begin
    View.CancelMode;
    FEditControlStatus := [ecsClose];
  end;
end;

function TCubxSkinEditItemViewer.GetEditControlClass: TCubxEditClass;
begin
  Result := TCubxUnicodeEdit;
end;

function TCubxSkinEditItemViewer.GetEditControlText: string;
begin
  Result := '';
  if Assigned(FEditControl) then begin
    { NOTE: the legacy design branched through an edit access class for the
      unicode-edit case; the LCL publishes Text on TCustomEdit, so both
      branches collapse. }
    Result := FEditControl.Text;
  end;
end;

procedure TCubxSkinEditItemViewer.GetEditHeight(const DC: HDC;
  out EditHeight, ExternalLeading: Integer);
var
  { NOTE: the legacy design declares TTextMetric; LCLType re-declares that
    name as its own record (shadowing the Windows unit's), and the Win32
    GetTextMetrics requires the Windows record exactly, so the port
    qualifies the type (cf. the CubxControls precedent). }
  TextMetric: Windows.TEXTMETRICA;
begin
  GetTextMetrics(DC, TextMetric);
  EditHeight := TextMetric.tmHeight;
  ExternalLeading := TextMetric.tmExternalLeading;
end;

procedure TCubxSkinEditItemViewer.GetEditRect(var R: TRect);
var
  TextSize: TSize;
  MarginsInfo: TCubxMenuItemMarginsInfo;
  Bitmap: TBitmap;
begin
  R := BoundsRect;
  if not IsToolbarStyle then begin
    TextSize := MeasureEditCaption;
    { NOTE: the legacy design measured the margins through the shared stock
      bitmap (whose font was set by the preceding MeasureEditCaption
      call); the port sets up a local bitmap the same way. }
    Bitmap := TBitmap.Create;
    try
      Bitmap.SetSize(8, 8);
      Bitmap.Canvas.Font.Assign(View.GetFont);
      Bitmap.Canvas.Font.Height := MulDiv(Bitmap.Canvas.Font.Height,
        CubxGetControlDPI(View.Window), View.GetFont.PixelsPerInch);
      Item.FontSettings.Apply(Bitmap.Canvas.Font);
      CubxSkinManager.CurrentSkin.GetMenuItemMargins(Bitmap.Canvas, 0,
        MarginsInfo, CubxGetControlDPI(View.Window));
    finally
      Bitmap.Free;
    end;
    Inc(R.Left, MarginsInfo.GutterSize + MarginsInfo.ImageTextSpace);
    if Length(Item.EditCaption) > 0 then
      Inc(R.Left, MarginsInfo.LeftCaptionMargin + TextSize.cx +
        MarginsInfo.RightCaptionMargin + 1);
  end;

  InflateRect(R, 1, 0);
  Inc(R.Left, GetIndentBefore);
  Dec(R.Right, GetIndentAfter);
end;

function TCubxSkinEditItemViewer.GetImageShown: Boolean;
begin
  Result := (Item.EditImageIndex >= 0) and
    ((Item.DisplayMode in [nbdmDefault, nbdmImageAndText]) or
    (IsToolbarStyle and (Item.DisplayMode = nbdmTextOnlyInMenus)));

  { NOTE: the legacy design tests View.Owner (a base-engine member); the port
    view exposes the hosting control through Window. }
  if Assigned(View) and Assigned(View.Window) and
    (View.Window is TCubxSkinToolbar) then
    if TCubxSkinToolbar(View.Window).DisplayMode = tbdmTextOnly then
      Result := False;
end;

function TCubxSkinEditItemViewer.GetIndentAfter: Integer;
begin
  Result := 1;
end;

function TCubxSkinEditItemViewer.GetIndentBefore: Integer;
var
  ImgList: TCustomImageList;
begin
  Result := 1;

  if ShowImage then begin
    ImgList := GetImageList;
    if Assigned(ImgList) and (Item.ImageIndex >= 0) and
      (Item.ImageIndex <= ImgList.Count - 1) then
      Result := ImgList.Width + 4;
  end;
end;

function TCubxSkinEditItemViewer.GetItem: TCubxSkinEditItem;
var
  BaseItem: TCubxItem;
begin
  BaseItem := inherited Item;
  if Assigned(BaseItem) then
    Result := BaseItem as TCubxSkinEditItem
  else
    Result := nil;
end;

function TCubxSkinEditItemViewer.HandleEditMessage(
  var Message: TLMessage): Boolean;
begin
  Result := False;
  if Assigned(Item.OnEditMessage) then
    Item.OnEditMessage(Item, Self, Message, Result);
end;

procedure TCubxSkinEditItemViewer.CalcSize(const Canvas: TCanvas;
  var AWidth, AHeight: Integer);
var
  TextSize: TSize;
  MarginsInfo: TCubxMenuItemMarginsInfo;
  EditBoxHeight: Integer;
  Bitmap: TBitmap;
begin
  if Item.CustomWidth > -1 then
    AWidth := PPIScale(Item.CustomWidth);

  if not IsToolbarStyle then begin
    TextSize := MeasureEditCaption;
    { NOTE: the legacy design measured the margins through the shared stock
      bitmap (whose font was set by the preceding MeasureEditCaption
      call); the port sets up a local bitmap the same way. }
    Bitmap := TBitmap.Create;
    try
      Bitmap.SetSize(8, 8);
      Bitmap.Canvas.Font.Assign(View.GetFont);
      Bitmap.Canvas.Font.Height := MulDiv(Bitmap.Canvas.Font.Height,
        CubxGetControlDPI(View.Window), View.GetFont.PixelsPerInch);
      Item.FontSettings.Apply(Bitmap.Canvas.Font);
      CubxSkinManager.CurrentSkin.GetMenuItemMargins(Bitmap.Canvas, 0,
        MarginsInfo, CubxGetControlDPI(View.Window));
    finally
      Bitmap.Free;
    end;
    Inc(AWidth, MarginsInfo.GutterSize + MarginsInfo.ImageTextSpace);
    if Length(Item.EditCaption) > 0 then
      Inc(AWidth, MarginsInfo.LeftCaptionMargin + TextSize.cx +
        MarginsInfo.RightCaptionMargin + 2);
  end
  else begin
    TextSize.cx := 0;
    TextSize.cy := 0;
  end;

  EditBoxHeight := MeasureTextHeight + 1;
  Inc(EditBoxHeight, 2 + 4);
  AHeight := Max(EditBoxHeight, TextSize.cy);
  { NOTE: the legacy design's non-toolbar branch re-assigns AHeight to
    itself (a no-op); only the toolbar branch rounds the height up. }
  if IsToolbarStyle then
    AHeight := AHeight or $01;

  if (Item.CustomHeight > -1) and IsToolbarStyle then
    AHeight := PPIScale(Item.CustomHeight);
end;

function TCubxSkinEditItemViewer.CaptionShown: Boolean;
begin
  Result := not IsToolbarStyle and inherited CaptionShown;
end;

function TCubxSkinEditItemViewer.GetCaptionText: string;
begin
  Result := Item.EditCaption;
end;

procedure TCubxSkinEditItemViewer.InternalDrawFrame(ACanvas: TCanvas;
  ARect: TRect; ItemInfo: TCubxMenuItemInfo);
begin
  { NOTE: the legacy design's first branch (a plain window-colored fill for
    the default skin on pre-Vista systems) is dropped: the port targets
    Vista and up, so that branch never fires there (pass 4.5b
    precedent). }
  CubxDrawXPEditFrame(View.Window, ACanvas, ARect, ItemInfo.Enabled,
    ItemInfo.HotTrack, False, False, CubxGetControlDPI(View.Window));
  InflateRect(ARect, -2, -2);  // Do not DPI scale, border size is always 2
  CubxFillRect(ACanvas, ARect, clWindow);
end;

procedure TCubxSkinEditItemViewer.InternalEditControlChange(Sender: TObject);
begin
  // Used by descendants
  Item.DoChange(GetEditControlText);
end;

procedure TCubxSkinEditItemViewer.InternalEditControlExit;
begin
  // Used by descendants
end;

procedure TCubxSkinEditItemViewer.Paint(const Canvas: TCanvas;
  const ClientAreaRect: TRect; IsSelected, IsPushed, UseDisabledShadow: Boolean);
const
  Alignments: array [TAlignment] of Integer = (DT_LEFT, DT_RIGHT, DT_CENTER);
var
  DC: HDC;
  S: string;
  R, ImageRect: TRect;
  ImgList: TCustomImageList;
  TextSize: TSize;
  ItemInfo: TCubxMenuItemInfo;
  MarginsInfo: TCubxMenuItemMarginsInfo;
begin
  DC := Canvas.Handle;
  R := ClientAreaRect;
  CubxFillItemInfo(Canvas, Self, ItemInfo);

  Canvas.Font.Assign(View.GetFont);
  Canvas.Font.Height := MulDiv(Canvas.Font.Height,
    CubxGetControlDPI(View.Window), View.GetFont.PixelsPerInch);
  Item.FontSettings.Apply(Canvas.Font);

  { Item Caption, only on MenuItems }
  if not IsToolbarStyle then begin
    S := Item.EditCaption;
    CubxSkinManager.CurrentSkin.GetMenuItemMargins(Canvas, 0, MarginsInfo,
      CubxGetControlDPI(View.Window));
    TextSize := CubxGetTextSize(DC, S, True);

    if Length(S) > 0 then
      R.Right := MarginsInfo.GutterSize + MarginsInfo.ImageTextSpace +
        TextSize.cx + MarginsInfo.LeftCaptionMargin +
        MarginsInfo.RightCaptionMargin
    else
      R.Right := MarginsInfo.GutterSize + MarginsInfo.ImageTextSpace -
        PPIScale(1);
    CubxDrawXPMenuItem(View.Window, Canvas, R, ItemInfo);

    R.Right := ClientAreaRect.Right;
    Inc(R.Left, MarginsInfo.GutterSize + MarginsInfo.ImageTextSpace);

    if Length(S) > 0 then begin
      { NOTE: the legacy design queries the current skin for the menu text
        color; the port viewer's GetTextColor replaces it. }
      if Canvas.Font.Color = clNone then
        Canvas.Font.Color := GetTextColor(ItemInfo.State);
      Inc(R.Left, MarginsInfo.LeftCaptionMargin);
      CubxDrawXPText(Canvas, S, R, DT_SINGLELINE or DT_LEFT or DT_VCENTER);
      Inc(R.Left, TextSize.cx + MarginsInfo.RightCaptionMargin + 1);
    end;

    ImageRect := ClientAreaRect;
    ImageRect.Right := ImageRect.Left + ItemInfo.MenuMargins.GutterSize;
    if ItemInfo.ImageShown then begin
      ImageRect.Left := ImageRect.Left +
        ((ImageRect.Right - ImageRect.Left) - ItemInfo.ImageSize.cx) div 2;
      ImageRect.Top := ImageRect.Top +
        ((ImageRect.Bottom - ImageRect.Top) - ItemInfo.ImageSize.cy) div 2;
      ImageRect.Right := ImageRect.Left + ItemInfo.ImageSize.cx;
      ImageRect.Bottom := ImageRect.Top + ItemInfo.ImageSize.cy;
      DrawItemImage(Canvas, ImageRect, ItemInfo, Item.EditImageIndex);
    end;
  end;

  { Edit Frame }
  InternalDrawFrame(Canvas, R, ItemInfo);
  InflateRect(R, PPIScale(1), 0);

  { Editor Image }
  if ShowImage then begin
    ImgList := GetImageList;
    if Assigned(ImgList) and (Item.ImageIndex >= 0) and
      (Item.ImageIndex <= ImgList.Count - 1) then begin
      ImageRect.Left := R.Left + PPIScale(4);
      ImageRect.Right := R.Left + ImgList.Width;
      ImageRect.Top := (R.Top + R.Bottom + 1 - ImgList.Height) div 2;
      ImageRect.Bottom := ImageRect.Top + ImgList.Height;

      { NOTE: the legacy design drew through its virtual-image-list helper
        (which handles RTTI-only virtual lists); the port draws the
        list directly (the LCL Draw takes AX/AY, not a rect). }
      ImgList.Draw(Canvas, ImageRect.Left, ImageRect.Top,
        Item.ImageIndex, Item.Enabled);
    end;
  end;

  { Editor text }
  if Length(Item.Text) > 0 then begin
    if Item.PasswordChar <> #0 then
      { NOTE: legacy design quirk, mirrored: the mask repeats the
        PasswordChar the length of the previous S (the caption string -
        empty on toolbars), not the length of the text. }
      S := StringOfChar(Item.PasswordChar, Length(S))
    else
      S := Item.Text;

    Canvas.Font.Assign(View.GetFont);
    Canvas.Font.Height := MulDiv(Canvas.Font.Height,
      CubxGetControlDPI(View.Window), View.GetFont.PixelsPerInch);
    Item.EditorFontSettings.Apply(Canvas.Font);
    if Canvas.Font.Color = clNone then
      { NOTE: the legacy design queries its style services for the system
        color; the port uses the LCL system-color constants directly. }
      if Item.Enabled then
        Canvas.Font.Color := clWindowText
      else
        Canvas.Font.Color := clGrayText;
    InflateRect(R, -PPIScale(2), -PPIScale(1));
    if not IsToolbarStyle then
      Inc(R.Left, GetIndentBefore + PPIScale(1))
    else
      Inc(R.Left, GetIndentBefore + PPIScale(2));
    Dec(R.Top, PPIScale(1));
    if IsToolbarStyle then
      Inc(R.Left, -PPIScale(1));
    CubxDrawXPText(Canvas, S, R, DT_SINGLELINE or DT_VCENTER or
      DT_NOPREFIX or Alignments[Item.Alignment]);
  end;
end;

function TCubxSkinEditItemViewer.ShowImage: Boolean;
begin
  Result := Item.ShowImage;
end;

procedure TCubxSkinEditItemViewer.GetCursor(const Pt: TPoint;
  var ACursor: HCURSOR);
var
  R: TRect;
begin
  if not Item.Enabled then
    Exit;
  GetEditRect(R);
  OffsetRect(R, -BoundsRect.Left, -BoundsRect.Top);
  InflateRect(R, -2, -2);
  if PtInRect(R, Pt) then
    ACursor := LoadCursor(0, IDC_IBEAM);
end;

function TCubxSkinEditItemViewer.EditLoop(const CapHandle: HWND): Boolean;

  procedure ControlMessageLoop;

    function PointInWindow(const Wnd: HWND; const P: TPoint): Boolean;
    var
      W: HWND;
    begin
      Result := False;
      W := WindowFromPoint(P);
      if W = 0 then Exit;
      if W = Wnd then
        Result := True
      else
        if IsChild(Wnd, W) then
          Result := True;
    end;

    function ContinueLoop: Boolean;
    begin
      Result := (ecsContinueLoop in FEditControlStatus) and
        not View.IsModalEnding and FEditControl.Focused and Item.Enabled;
      { NOTE: View.IsModalEnding is checked since the view's CancelMode
        doesn't destroy popup windows; it merely hides them and calls
        EndModal. So if IsModalEnding returns True we can infer that
        CancelMode was likely called. }
    end;

  var
    { NOTE: Windows.TMsg is qualified - LCLType re-declares its own
      TMsg/tagMSG record, which would shadow the Windows one the message
      API expects. }
    Msg: Windows.TMsg;
    IsKeypadDigit: Boolean;
    ScanCode: Byte;
    V: Integer;
  begin
    try
      while ContinueLoop do begin
        { Examine the next message before popping it out of the queue }
        if not Windows.PeekMessage(Msg, 0, 0, 0, PM_NOREMOVE) then begin
          Windows.WaitMessage;
          Continue;
        end;
        case Msg.message of
          WM_SYSKEYDOWN: begin
              { Exit immediately if Alt+[key] or F10 are pressed, but not
                Alt+Shift, Alt+`, or Alt+[keypad digit] }
              if not(Word(Msg.wParam) in [VK_MENU, VK_SHIFT, VK_HANJA]) then begin
                IsKeypadDigit := False;
                { This detect digits regardless of whether Num Lock is on: }
                ScanCode := Byte(Msg.lParam shr 16);
                if ScanCode <> 0 then
                  for V := VK_NUMPAD0 to VK_NUMPAD9 do
                    if MapVirtualKey(V, 0) = ScanCode then begin
                      IsKeypadDigit := True;
                      Break;
                    end;
                if not IsKeypadDigit then begin
                  FEditControlStatus := [ecsClose];
                  Exit;
                end;
              end;
            end;
          WM_SYSKEYUP: begin
              { Exit when Alt is released by itself }
              if Word(Msg.wParam) = VK_MENU then begin
                FEditControlStatus := [ecsClose];
                Exit;
              end;
            end;
          WM_LBUTTONDOWN, WM_LBUTTONDBLCLK,
          WM_RBUTTONDOWN, WM_RBUTTONDBLCLK,
          WM_MBUTTONDOWN, WM_MBUTTONDBLCLK,
          WM_NCLBUTTONDOWN, WM_NCLBUTTONDBLCLK,
          WM_NCRBUTTONDOWN, WM_NCRBUTTONDBLCLK,
          WM_NCMBUTTONDOWN, WM_NCMBUTTONDBLCLK: begin
              { If a mouse click outside the edit control is in the queue,
                exit and let the upstream message loop deal with it }
              if Msg.hwnd <> FEditControl.Handle then
                Exit;
            end;
          WM_MOUSEMOVE, WM_NCMOUSEMOVE: begin
              if GetCapture = CapHandle then begin
                if PointInWindow(FEditControl.Handle, Msg.pt) then
                  ReleaseCapture;
              end
              else if GetCapture = 0 then begin
                if not PointInWindow(FEditControl.Handle, Msg.pt) then
                  SetCapture(CapHandle);
              end;
              if GetCapture = CapHandle then
                SetCursor(LoadCursor(0, IDC_ARROW));
            end;
        end;
        { Now pop the message out of the queue }
        if not Windows.PeekMessage(Msg, 0, Msg.message, Msg.message,
            PM_REMOVE or PM_NOYIELD) then
          Continue;
        if ((Msg.message >= WM_MOUSEFIRST) and (Msg.message <= WM_MOUSELAST)) and
           (Msg.hwnd = CapHandle) then
          { discard, so that the selection doesn't get changed }
        else begin
          Windows.TranslateMessage(Msg);
          Windows.DispatchMessage(Msg);
        end;
      end;
    finally
      { Make sure there are no outstanding WM_*CHAR messages }
      { NOTE: FPC has no RemoveMessages; the legacy design's purge becomes
        filtered PeekMessage(PM_REMOVE) loops. }
      while Windows.PeekMessage(Msg, 0, WM_CHAR, WM_DEADCHAR, PM_REMOVE) do
        ; { discard }
      while Windows.PeekMessage(Msg, 0, WM_SYSCHAR, WM_SYSDEADCHAR,
          PM_REMOVE) do
        ; { discard }
    end;
  end;

var
  R: TRect;
  ActiveWnd, FocusWnd: HWND;
  S: string;
begin
  GetEditRect(R);
  if IsRectEmpty(R) then begin
    Result := False;
    Exit;
  end;

  ActiveWnd := GetActiveWindow;
  FocusWnd := GetFocus;

  { Create the edit control }
  { NOTE: the legacy design inflates by a raw -3 (not DPI-scaled); mirrored. }
  InflateRect(R, -3, -3);
  FEditControl := GetEditControlClass.Create(nil);
  try
    FEditControl.Name := Format('%s_edit_control_%p',
      [ClassName, Pointer(FEditControl)]);
    FEditControl.Visible := False;
    { NOTE: the legacy design set ReadOnly/BorderStyle/AutoSize/Font/OnChange
      through an edit access class (VCL-private members); the LCL
      publishes them, so the port assigns them directly. }
    FEditControl.ReadOnly := Item.ReadOnly;
    FEditControl.BorderStyle := bsNone;
    FEditControl.AutoSize := False;
    FEditControl.Font.Assign(View.GetFont);
    FEditControl.Font.Height :=
      MulDiv(FEditControl.Font.Height, CubxGetControlDPI(View.Window),
        View.GetFont.PixelsPerInch);
    Item.EditorFontSettings.Apply(FEditControl.Font);
    if FEditControl is TCubxUnicodeEdit then begin
      TCubxUnicodeEdit(FEditControl).Alignment := Item.Alignment;
      TCubxUnicodeEdit(FEditControl).PasswordChar := Item.PasswordChar;
      TCubxUnicodeEdit(FEditControl).Text := Item.Text
    end
    else
      FEditControl.Text := Item.Text;
    FEditControl.CharCase := Item.FCharCase;
    FEditControl.MaxLength := Item.FMaxLength;
    FEditControl.BoundsRect := R;
    { NOTE: LCL hook - save the original WindowProc, then install the
      intercept handler (FPC requires the @ operator for method
      pointers; the legacy design assigned the bare method name). }
    FOrgEditWndProc := FEditControl.WindowProc;
    FEditControl.WindowProc := @EditWndProc;
    FEditControl.ParentWindow := View.Window.Handle;
    FEditControl.OnChange := @InternalEditControlChange;
    FEditControl.SelectAll;
    DoBeginEdit;
    FEditControl.Visible := True;
    FEditControl.SetFocus;

    { Invalidate the popup window }
    if View.IsPopup then
      View.Window.Invalidate;

    if GetActiveWindow <> ActiveWnd then
      { Don't gray out title bar of old active window }
      SendMessage(ActiveWnd, WM_NCACTIVATE, 1, 0)
    else
      ActiveWnd := 0;

    FEditControlStatus := [ecsContinueLoop];
    ControlMessageLoop;
  finally
    if FEditControlStatus = [ecsContinueLoop] then
      InternalEditControlExit;
    S := GetEditControlText;
    { NOTE: LCL hook - restore the original WindowProc before destroying
      the control so it doesn't see a WM_KILLFOCUS message (the
      legacy design did not restore; the LCL chain would call the freed
      handler). }
    FEditControl.WindowProc := FOrgEditWndProc;
    FreeAndNil(FEditControl);
  end;

  if (FEditControlStatus = [ecsContinueLoop]) and Item.ExtendedAccept then
    if Item.DoAcceptText(S) then Item.SetTextEx(S, tcrEditControl);

  { ensure the area underneath the edit control is repainted immediately }
  View.Window.Update;
  { If app is still active, set focus to previous control and restore
    capture to CapHandle if another control hasn't taken it }
  if GetActiveWindow <> 0 then begin
    SetFocus(FocusWnd);
    if GetCapture = 0 then
      SetCapture(CapHandle);
  end;
  if ActiveWnd <> 0 then
    SendMessage(ActiveWnd, WM_NCACTIVATE, Ord(GetActiveWindow = ActiveWnd), 0);
  { The SetFocus call above can change the Z order of windows. If the parent
    window is a popup window, reassert its topmostness. }
  if View.Window is TCubxPopupWindow then
    SetWindowPos(View.Window.Handle, HWND_TOPMOST, 0, 0, 0, 0,
      SWP_NOACTIVATE or SWP_NOMOVE or SWP_NOSIZE);
  { Send an MSAA "focus" event now that we're returning to the regular modal loop }
  View.NotifyFocusEvent;

  Result := ecsClose in FEditControlStatus;
  if not Result and (GetCapture = CapHandle) then begin
    if ecsAccept in FEditControlStatus then begin
      { if we are accepting but not closing, Tab must have been pressed }
      View.Selected := View.NextSelectable(View.Selected,
        GetKeyState(VK_SHIFT) >= 0);
    end;
  end;
end;

procedure TCubxSkinEditItemViewer.DoBeginEdit;
begin
  Item.DoBeginEdit(Self);
end;

function TCubxSkinEditItemViewer.DoExecute: Boolean;
begin
  // Close any delay-close popup menus before entering the edit loop
  View.CancelChildPopups;
  Result := False;
  if EditLoop(View.GetCaptureWnd) then begin
    View.EndModal;
    if ecsAccept in FEditControlStatus then
      Result := True;
  end;
end;

function TCubxSkinEditItemViewer.MeasureEditCaption: TSize;
var
  Bitmap: TBitmap;
begin
  { NOTE: the legacy design measures through a shared stock bitmap (whose
    font side-effect the margin calls rely on); the port uses a local
    bitmap with the same font setup at every measurement site. }
  Bitmap := TBitmap.Create;
  try
    Bitmap.SetSize(8, 8);
    Bitmap.Canvas.Font.Assign(View.GetFont);
    Bitmap.Canvas.Font.Height := MulDiv(Bitmap.Canvas.Font.Height,
      CubxGetControlDPI(View.Window), View.GetFont.PixelsPerInch);
    Item.FontSettings.Apply(Bitmap.Canvas.Font);
    Result := CubxGetTextSize(Bitmap.Canvas.Handle, Item.EditCaption, True);
  finally
    Bitmap.Free;
  end;
end;

function TCubxSkinEditItemViewer.MeasureTextHeight: Integer;
var
  Bitmap: TBitmap;
  I: Integer;
begin
  Bitmap := TBitmap.Create;
  try
    Bitmap.SetSize(8, 8);
    Bitmap.Canvas.Font.Assign(View.GetFont);
    Bitmap.Canvas.Font.Height := MulDiv(Bitmap.Canvas.Font.Height,
      CubxGetControlDPI(View.Window), View.GetFont.PixelsPerInch);
    Item.EditorFontSettings.Apply(Bitmap.Canvas.Font);
    GetEditHeight(Bitmap.Canvas.Handle, Result, I);
    Inc(Result, I);
  finally
    Bitmap.Free;
  end;
end;

procedure TCubxSkinEditItemViewer.MouseBeginEdit;
begin
  if Item.Enabled then
    Execute(True)
  else begin
    if (View.ParentView = nil) and not View.IsPopup then
      View.EndModal;
  end;
end;

procedure TCubxSkinEditItemViewer.MouseDown(Shift: TShiftState;
  X, Y: Integer; var MouseDownOnMenu: Boolean);
begin
  if IsPtInButtonPart(X, Y) then
    MouseBeginEdit
  else
    inherited;
end;

procedure TCubxSkinEditItemViewer.MouseUp(X, Y: Integer;
  MouseWasDownOnMenu: Boolean);
begin
  if IsPtInButtonPart(X, Y) then
    MouseBeginEdit
  else
    inherited;
end;

function TCubxSkinEditItemViewer.UsesSameWidth: Boolean;
begin
  Result := False;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinSpinEditItem                                             }
{ ---------------------------------------------------------------- }

constructor TCubxSkinSpinEditItem.Create(AOwner: TComponent);
begin
  inherited;
  FSpinOptions := TCubxSpinEditOptions.Create;
  FSpinOptions.OnGetText := @SpinOptionsGetText;
  FSpinOptions.OnSetText := @SpinOptionsSetText;

  Alignment := taRightJustify;
  Text := '0';
end;

destructor TCubxSkinSpinEditItem.Destroy;
begin
  FreeAndNil(FSpinOptions);
  inherited;
end;

function TCubxSkinSpinEditItem.GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
begin
  if not FAllowVerticalEditor and (AView.Orientation = tbvoVertical) then
    Result := inherited GetItemViewerClass(AView)
  else
    Result := TCubxSkinSpinEditViewer;
end;

function TCubxSkinSpinEditItem.GetValue: Extended;
begin
  Result := SpinOptions.Value;
end;

procedure TCubxSkinSpinEditItem.SetValue(const Value: Extended);
begin
  SpinOptions.Value := Value;
end;

function TCubxSkinSpinEditItem.GetValueChanged: TNotifyEvent;
begin
  Result := SpinOptions.OnValueChanged;
end;

procedure TCubxSkinSpinEditItem.SetValueChanged(const ValueChangedEvent: TNotifyEvent);
begin
  SpinOptions.OnValueChanged := ValueChangedEvent;
end;

procedure TCubxSkinSpinEditItem.SpinOptionsGetText(Sender: TObject;
  var NewText: string; var Accept: Boolean);
begin
  // Event used by SpinOptions to get the text from the edit control
  NewText := Text;
end;

procedure TCubxSkinSpinEditItem.SpinOptionsSetText(Sender: TObject;
  const AText: string);
begin
  // Event used by SpinOptions to set the edit control text
  Text := AText;
end;

{ ---------------------------------------------------------------- }
{ TCubxSkinSpinEditViewer                                           }
{ ---------------------------------------------------------------- }

destructor TCubxSkinSpinEditViewer.Destroy;
begin
  FreeAndNil(FTimer);
  inherited;
end;

function TCubxSkinSpinEditViewer.GetIndentAfter: Integer;
begin
  if IsToolbarStyle then
    Result := PPIScale(CDefaultSpinButtonSize + 1)
  else begin
    { NOTE: the legacy design calls the Delphi-12-only TWinControl member
      GetSystemMetrics; the port calls the Win32 API directly. }
    Result := GetSystemMetrics(SM_CXMENUCHECK) + PPIScale(1);
  end;
end;

function TCubxSkinSpinEditViewer.GetItem: TCubxSkinSpinEditItem;
var
  BaseItem: TCubxSkinEditItem;
begin
  BaseItem := inherited Item;
  Result := BaseItem as TCubxSkinSpinEditItem;
end;

function TCubxSkinSpinEditViewer.HandleEditMessage(
  var Message: TLMessage): Boolean;
begin
  { NOTE: see the base viewer's EditWndProc - the LCL widgetset converts
    the raw message keys below to LM_*/CN_* before the WindowProc
    chain; if they never fire at runtime, re-key per that note. }
  case Message.Msg of
    WM_CHAR:
      case Word(Message.WParam) of
        VK_TAB, VK_RETURN:
          begin
            Item.Text := EditControl.Text;
            Item.SpinOptions.UpdateValueFromText;
            EditControl.Text := Item.Text;
          end;
      end;
    WM_KEYDOWN:
      case Word(Message.WParam) of
        VK_UP:
          begin
            Item.SpinOptions.ValueInc;
            EditControl.Text := Item.Text;
            EditControl.SelectAll;
            Result := True;
            Exit;
          end;
        VK_DOWN:
          begin
            Item.SpinOptions.ValueDec;
            EditControl.Text := Item.Text;
            EditControl.SelectAll;
            Result := True;
            Exit;
          end;
      end;
    WM_MOUSEWHEEL:
      if Item.SpinOptions.MouseWheel then begin
        if Smallint(Message.WParam shr 16) > 0 then
          Item.SpinOptions.ValueInc
        else
          Item.SpinOptions.ValueDec;
        EditControl.Text := Item.Text;
      end;
  end;

  Result := inherited HandleEditMessage(Message);
end;

procedure TCubxSkinSpinEditViewer.InternalDrawFrame(ACanvas: TCanvas;
  ARect: TRect; ItemInfo: TCubxMenuItemInfo);
var
  IsHotTrack: Boolean;
  R: TRect;
begin
  inherited;
  R := ARect;
  InflateRect(R, -PPIScale(2), -PPIScale(2));
  R.Left := ARect.Right - GetIndentAfter;

  IsHotTrack := ItemInfo.HotTrack;
  CubxDrawXPSpinButton(View.Window, ACanvas, R, ItemInfo.Enabled,
    IsHotTrack, IsHotTrack, IsHotTrack, FUpPushed, FDownPushed, True,
    CubxGetControlDPI(View.Window));
end;

procedure TCubxSkinSpinEditViewer.InternalEditControlChange(Sender: TObject);
var
  L, L2: Integer;
begin
  if Item.ExtendedAccept then begin
    Item.Text := EditControl.Text;
    Item.SpinOptions.UpdateValueFromText(False); // Don't revert when an invalid text is entered
    // Change the EditControl text and reposition the edit caret
    L := Length(EditControl.Text);
    EditControl.Text := Item.Text;
    L2 := Length(EditControl.Text);
    if L2 > L then
      EditControl.SelStart := L + Length(Item.SpinOptions.Prefix);
  end
  else
    inherited;
end;

procedure TCubxSkinSpinEditViewer.InternalEditControlExit;
begin
  Item.Text := EditControl.Text;
  Item.SpinOptions.UpdateValueFromText;
  EditControl.Text := Item.Text;
end;

procedure TCubxSkinSpinEditViewer.InvalidateButtons;
var
  R: TRect;
begin
  if Show and not IsRectEmpty(BoundsRect) then begin
    R := BoundsRect;
    R.Left := R.Right - GetIndentAfter;
    InvalidateRect(View.Window.Handle, @R, False);
    Include(State, tbisInvalidated);
  end;
end;

function TCubxSkinSpinEditViewer.IsPtInButtonPart(X, Y: Integer): Boolean;
begin
  Result := X <= (BoundsRect.Right - BoundsRect.Left) - GetIndentAfter;
end;

procedure TCubxSkinSpinEditViewer.LosingCapture;
begin
  FUpPushed := False;
  FDownPushed := False;
  FreeAndNil(FTimer);
  inherited;
end;

procedure TCubxSkinSpinEditViewer.MouseDown(Shift: TShiftState;
  X, Y: Integer; var MouseDownOnMenu: Boolean);
begin
  if not Item.Enabled then Exit;

  FUpPushed := False;
  FDownPushed := False;

  if X >= BoundsRect.Right - BoundsRect.Left - GetIndentAfter then begin
    if Y < (BoundsRect.Bottom - BoundsRect.Top) div 2 then begin
      FUpPushed := True;
      Item.SpinOptions.ValueInc;
    end
    else begin
      FDownPushed := True;
      Item.SpinOptions.ValueDec;
    end;

    if not Assigned(FTimer) then begin
      FTimer := TTimer.Create(nil);
      FTimer.OnTimer := @TimerHandler;
    end;
    FTimer.Interval := 400;
    FTimer.Enabled := True;
  end;

  if FUpPushed or FDownPushed then begin
    InvalidateButtons;
    inherited;
    View.SetCapture;
  end
  else
    inherited;
end;

procedure TCubxSkinSpinEditViewer.MouseUp(X, Y: Integer;
  MouseWasDownOnMenu: Boolean);
begin
  if FUpPushed or FDownPushed then begin
    FUpPushed := False;
    FDownPushed := False;
    FreeAndNil(FTimer);
    InvalidateButtons;
  end;
  inherited;
end;

procedure TCubxSkinSpinEditViewer.TimerHandler(Sender: TObject);
begin
  FTimer.Interval := 100;
  if FUpPushed then Item.SpinOptions.ValueInc
  else
    if FDownPushed then Item.SpinOptions.ValueDec
    else FreeAndNil(FTimer);
end;

end.