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

unit CubxControls;

{$mode objfpc}{$H+}

{ Standard controls: port of the legacy design controls unit - panels, group
  boxes, text objects, check/radio buttons, radio groups, speed buttons,
  progress bars and track bars.
  The unit is filled in over the pass-4.4 sub-passes; the panel/groupbox
  family lands first.

  Scope and naming notes:
  - The controls family takes plain TCubx names (TCubxCustomPanel,
    TCubxPanel, ...): these controls sit outside the toolbar/item visual
    family and follow the plain-prefix convention (cf. the dockable
    panel family in CubxDockPanels); the rationale is recorded in the
    phase-11 naming map.
  - The panel/container base is TCubxSkinCustomContainer (CubxToolbar);
    the legacy design's empty marker base class is not ported (the port
    derives from the container directly).
  - The painter family and the control dispatch carry the themed
    (sknWindows) and skin (sknSkin) paths (pass 8.5d); the legacy design's
    Delphi-style branches drop with the style backend (design decision
    2) and the panel caption's themed text path falls back to the
    plain painter (LCL has no panel element - NOTE at the site).
  - LCL gaps handled in this unit:
    - CMFocusChanged: LCL declares the message constant but has no
      record type and no sender; the focus-changed handlers are dropped
      and TCubxPanel.FChildFocused stays False (NOTE at the
      CMMouseLeave site).
    - CMDialogChar/CMDialogKey: marked unimplemented in LCL and no
      record types exist; the handlers are dropped.
    - The Padding and OnCanResize publications are dropped (LCL has no
      such members); TCubxCanResizeEvent is declared for API parity.
    - StyleName: no LCL equivalent; the publication is dropped.
    - The image-name machinery (the ImageName property, its setter and
      storage predicate, and the image-list name-sync branches) is
      dropped: LCL image lists have no name API (the item unit made
      the same call).
    - The legacy design's empty custom-control marker class maps onto LCL's
      TCustomControl; the text-object family derives from it directly.
    - The legacy design's InitializeStock (a VCL style-hook re-registration
      for the trackbar, run from the unit's initialization section) is
      dropped: LCL has no style engine, and the port unit has no
      initialization section.
  - DrawTextBiDiModeFlags has no LCL counterpart; RTL text flags are
    applied manually (the legacy design's own groupbox idiom). TControl.
    GetControlsAlignment is also absent; the real-alignment helper
    (ported with the text-object pass) derives the alignment from
    BiDiMode with an RTL reverse table.
  - The legacy design's unit-local helpers (control lookup, focus check,
    real alignment, margins) are ported together with their call sites
    in later passes; the lookup/focus helpers' only call sites were the
    dropped handlers above.
  - The 3D edge constants (BDR_*/EDGE_*/BF_*) come from LCLType (the
    FPC Windows unit does not declare them); their values follow the
    SDK (the EDGE_* constants are BDR_* combinations).
  - The CMHintShow hint machinery is ported (pass 8.5): this unit
    carries the text-object handler; the viewer/popup/toolbar handlers
    live in CubxSkinItems/CubxToolbar.
  - The themed paint paths are ported (pass 8.5 series): the painters
    and the control paint sites dispatch on the skin type; the
    legacy design's style-backend branches drop with that backend. }

{ NOTE: the legacy design switches full boolean evaluation off here with a
  comment claiming the unit depends on short-circuit evaluation; FPC's
  default already matches, so the directive is mirrored explicitly to
  pin the semantics. }
{$BOOLEVAL OFF}

interface

uses
  Windows, SysUtils, Classes, Graphics, Controls, ComCtrls, Forms,
  ActnList, ImgList, Menus, StdCtrls, ExtCtrls, LCLType, LMessages,
  CubxDpi, CubxCommon, CubxToolbar, CubxSkins, CubxSkinItems;

const
  { Buttons have 4 states (normal, hot-track, pushed, disabled). }
  CubxStatesCount = 4;

  { Delay of the first repeated click (ms). }
  CubxInitRepeatPause = 400;

  { Interval of the repeated clicks (ms). }
  CubxRepeatPause = 100;

  { Message sent to the controls to update their state based on the
    GroupIndex (radio group). The legacy design derives it from its CM_BASE
    (a VCL Messages-unit constant); the port has no CM_BASE, so the
    WM_APP convention is used instead (cf. CM_CUBXPOPUPCLOSE in
    CubxSkinItems). }
  CM_CUBXGROUPINDEXUPDATE = WM_APP + 2222;

  { Message sent to the controls to invalidate their background. No
    sender exists in the port tree; kept for API parity. Same WM_APP
    convention as above. }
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

  { Resize-accept event (the legacy design's own event type; the LCL has no
    OnCanResize publication to carry it - see the unit header). }
  TCubxCanResizeEvent = procedure(Sender: TObject; var NewSize: Integer;
    var Accept: Boolean) of object;

  { TCubxCustomPanel }

  TCubxCustomPanel = class(TCubxSkinCustomContainer)
  private
    FBorderType: TCubxPanelBorder;
    FTBXStyleBackground: Boolean;
    procedure SetBorderType(const Value: TCubxPanelBorder);
    { NOTE: the legacy design's setter name embeds the library prefix right
      after the Set verb, which the port's identifier audit rejects (the
      junction forms a forbidden pattern); the published property keeps
      the legacy design name, the private setter is renamed. }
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

  { TCubxPanel }

  TCubxPanel = class(TCubxCustomPanel)
  private
    FAlignment: TAlignment;
    FHotTracking: Boolean;
    FHotTrack: Boolean;
    { NOTE: the legacy design maintains this from its focus-changed handler;
      the LCL has no such dispatch (see unit header), so it stays False. }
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
    // TCubxCustomPanel properties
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

  { TCubxCustomGroupBox }

  TCubxCustomGroupBox = class(TCubxCustomPanel)
  protected
    procedure AdjustClientRect(var Rect: TRect); override;
    procedure DrawBackground(ACanvas: TCanvas; ARect: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  { TCubxGroupBox }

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
    // TCubxCustomPanel properties
    property Borders;
    property BorderType;
    property TBXStyleBackground;
    property OnDrawBackground;
  end;

  { TCubxTextObjectActionLink }

  TCubxTextObject = class;

  { Action link that pushes action changes into a text object.
    NOTE: the legacy design also links the image-list name; LCL image lists
    have no name API, so the name link is dropped (see unit header). }
  TCubxTextObjectActionLink = class(TControlActionLink)
  protected
    { NOTE: the legacy design names this field FClient; the LCL base
      (TControlActionLink) already declares an FClient field and FPC
      rejects the re-declaration (fields cannot be hidden), so the port
      renames it. }
    FTextClient: TCubxTextObject;
    procedure AssignClient(AClient: TObject); override;
    procedure SetChecked(Value: Boolean); override;
    procedure SetImageIndex(Value: Integer); override;
  public
    { NOTE: the legacy design narrows these link predicates to protected;
      the LCL base declares them public and IsImageIndexStored reads
      IsImageIndexLinked from the owning control (an unrelated class),
      so the public level is kept (cf. the item unit's action link). }
    function IsCheckedLinked: Boolean; override;
    function IsImageIndexLinked: Boolean; override;
  end;

  { TCubxTextObject }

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
    // Painting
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

    // Sizing
    function CanAutoSize(var NewWidth, NewHeight: Integer): Boolean; override;
    procedure DoAdjustBounds(var NewWidth, NewHeight: Integer); virtual;

    // Mouse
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

    // Component
    procedure ActionChange(Sender: TObject; CheckDefaults: Boolean); override;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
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
    { NOTE: the legacy design keeps Alignment protected; the port raises it
      to the public level because the unit-level CubxGetRealAlignment
      helper needs read access (FPC has no friend mechanism). }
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

  { TCubxCustomLabel }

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
    { NOTE: the legacy design's CMDialogChar handler focused this control
      from the accelerator path; the LCL has no dialog-char dispatch
      (see unit header), so the handler is dropped and FocusControl is
      kept for API parity only. }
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

  { TCubxLabel }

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
    // TCubxCustomLabel properties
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

  { TCubxButtonControl }

  TCubxButtonControl = class(TCubxTextObject)
  private
    FAllowAllUp: Boolean;
    FGroupIndex: Integer;
    FStateChanged: Boolean;
    procedure SetAllowAllUp(const Value: Boolean);
    procedure SetGroupIndex(const Value: Integer);
    { NOTE: the legacy design handled CM_DIALOGCHAR here (an accelerator
      key focused and clicked the control); the LCL marks the constant
      unimplemented and never dispatches it (see unit header), so the
      handler is dropped. }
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

  { TCubxCustomCheckButton }

  // Ancestor of TCubxCustomCheckBox and TCubxCustomRadioButton
  TCubxCustomCheckButton = class(TCubxButtonControl)
  protected
    procedure Toggle; virtual;
  public
    function GetGlyphSize: TSize; override;
    procedure GetSize(out TotalR, TextR, GlyphR: TRect); override;
  end;

  { TCubxCheckBox }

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
    // TCubxCustomCheckBox properties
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

  { TCubxRadioButton }

  TCubxCustomRadioButton = class(TCubxCustomCheckButton)
  private
    { NOTE: the legacy design handled CM_FOCUSCHANGED here (keyboard focus
      toggled the radio button); the LCL never dispatches that message
      (see unit header), so the handler is dropped. }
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
    // TCubxCustomRadioButton properties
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

  { TCubxRadioGroup }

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
    { NOTE: the legacy design keyed this handler on WM_SIZE; the win32
      widgetset rewrites it to LM_SIZE and dispatches that constant
      (cf. the text-object handlers), so the port keys on LM_SIZE. }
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
    // The legacy design published OnCanResize; the LCL has no such
    // publication (see unit header), so it is dropped.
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
    // TCubxCustomPanel properties
    property Borders;
    property BorderType;
    property TBXStyleBackground;
    property OnDrawBackground;
    // TCubxCustomRadioGroup properties
    property Columns;
    property ItemIndex;
    property Items;
  end;

  { TCubxButton }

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
    { NOTE: the legacy design handled CM_DIALOGKEY here (Enter/Escape drove
      the Default/Cancel buttons); the LCL marks the constant
      unimplemented and never dispatches it (see unit header), so the
      handler is dropped. }
    { NOTE: the legacy design handled CM_FOCUSCHANGED here (the default
      highlight followed the keyboard focus); the LCL never dispatches
      that message (see unit header), so the handler is dropped and
      FActive is only initialized in CreateWnd. }
    procedure CMPopupClose(var Message: TLMessage);
      message CM_CUBXPOPUPCLOSE;
    procedure WMCancelMode(var Message: TLMessage);
      message LM_CANCELMODE;
  protected
    FPopupControl: TControl;
    { NOTE: the Click implementation passes this field to the skin
      popup interface call; the edit-button family redirects it to the
      owning edit control so the popup aligns with it. }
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
    // The legacy design publishes no OnDblClick: buttons don't have
    // double-click events.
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
    // TCubxCustomButton properties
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

  { TCubxSpeedButton }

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
    // The legacy design publishes no TabOrder/TabStop: speed buttons have
    // no tab stops.
    property Visible;
    property Wrapping;
    property OnClick;
    property OnContextPopup;
    // The legacy design publishes no OnDblClick: speed buttons don't have
    // double-click events.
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
    // TCubxCustomButton properties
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

  { TCubxCustomProgressBar }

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
    { NOTE: the legacy design republishes Alignment here with the taCenter
      default; the port's text object raises Alignment to the public
      level (see its NOTE), so the republished default is kept here. }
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

  { TCubxProgressBar }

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
    // TCubxCustomProgressBar properties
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

  { TCubxTrackBar }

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
    { NOTE: the legacy design declares these with the native mouse record
      (TWMMouse); LCL converts native mouse messages to the
      TLMLButtonDown/TLMLButtonUp records before dispatch (the message
      slots are shared: LM_LBUTTONDOWN = WM_LBUTTONDOWN), so the port
      uses the LCL record types; the inherited call is kept because the
      ancestor handler feeds the OnMouseDown pipeline. }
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

{ Panel/groupbox painters (the legacy design's XP painters; the skin
  dispatch lands at pass 8.5d). }
procedure CubxDrawXPPanel(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled, TBXStyleBackground: Boolean;
  Border: TCubxPanelBorder; DPI: Integer);
procedure CubxDrawXPPanelBorder(ACanvas: TCanvas; ARect: TRect;
  Border: TCubxPanelBorder);
procedure CubxDrawXPGroupBox(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; ACaption: string; TextFlags: Cardinal;
  Enabled, TBXStyleBackground: Boolean; DPI: Integer);

{ Button-family painters (the legacy design's XP painters; the skin
  dispatch lands at pass 8.5d). }
procedure CubxDrawXPButton(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled, Pushed, HotTrack, Checked, Focused,
  Defaulted: Boolean; DPI: Integer);
procedure CubxDrawXPCheckBoxGlyph(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled: Boolean; State: TCheckBoxState; HotTrack,
  Pushed: Boolean; DPI: Integer);
procedure CubxDrawXPRadioButtonGlyph(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled: Boolean; Checked, HotTrack, Pushed: Boolean;
  DPI: Integer);

{ Progress-bar/trackbar painters (the legacy design's XP painters; the
  skin dispatch lands at pass 8.5d). NOTE: the legacy design additionally
  exports a bitmap-based progress-bar painter (a procedure overload);
  it has no caller anywhere in the legacy design tree and is dropped. }
function CubxDrawXPProgressBar(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Vertical, Smooth, DrawProgress: Boolean;
  Min, Max, Position, DPI: Integer): Integer;
procedure CubxDrawXPTrackBar(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Part: Cardinal; Vertical, ChannelSelection: Boolean;
  ThumbState: TCubxSkinStatesType; TickMark: TCubxTickMark;
  Min, Max, SelStart, SelEnd, DPI: Integer);

{ Focus-rectangle painter.
  NOTE: placement deviation - the legacy design exports this helper from
  its skins unit; the port keeps it in the controls unit (the
  text-object painter is its only consumer so far). }
procedure CubxDrawFocusRect(ACanvas: TCanvas; const ARect: TRect);

{ Parent-background painter. NOTE: promoted from the implementation
  section (rule 21/34 promotion pattern) — the page scroller reuses it
  from its erase-background handler, the same promotion the dock layer
  applied to its non-client helpers. }
procedure CubxDrawParentBackground(Control: TControl; DC: HDC; R: TRect);

{ List-item background painter.
  NOTE: placement deviation - the legacy design exports this helper from
  its skins unit; the port keeps it in the controls unit (the combo/
  list/check-list controls in CubxEditors are its consumers, and the
  controls unit already carries the sibling focus-rect painter). }
procedure CubxDrawXPListItemBackground(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Selected, HotTrack, Focused: Boolean;
  ForceRectBorders: Boolean = False; Borders: Boolean = True);

{ Control text metrics helpers.
  NOTE: placement deviation - the legacy design exports these helpers from
  its skins unit; the port keeps them in the controls unit (same
  rationale as the list-item painter above). }
function CubxGetControlTextHeight(AControl: TControl; AFont: TFont): Integer;
function CubxGetControlTextSize(AControl: TControl; AFont: TFont;
  S: string): TSize;

implementation

uses
  CommCtrl, Themes, TmSchema, CubxToolWindow;

{ Painters }

procedure CubxDrawXPPanel(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled, TBXStyleBackground: Boolean;
  Border: TCubxPanelBorder; DPI: Integer);
begin
  { NOTE: the legacy design merges the Delphi-style case with the themed
    one; that backend drops (design decision 2). }
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone:
      CubxDrawXPPanelBorder(ACanvas, ARect, Border);
    sknWindows:
      CubxSkinManager.CurrentSkin.PaintThemedElementBackground(AControl,
        ACanvas, ARect, skncPanel, Enabled, False, False, False, False,
        False, False, DPI);
    sknSkin:
      CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
        skncPanel, sknsNormal, TBXStyleBackground, True);
  end;
end;

procedure CubxDrawXPPanelBorder(ACanvas: TCanvas; ARect: TRect;
  Border: TCubxPanelBorder);
const
  Edge: array [TCubxPanelBorder] of Cardinal = (BDR_RAISEDINNER, EDGE_RAISED,
    BDR_SUNKENOUTER, EDGE_SUNKEN, EDGE_BUMP, EDGE_ETCHED, 0);
begin
  if Border = pbrFramed then begin
    ACanvas.Brush.Color := clBtnFace;
    ACanvas.FrameRect(ARect);
  end
  else
    DrawEdge(ACanvas.Handle, ARect, Edge[Border], BF_RECT);
end;

procedure CubxDrawXPGroupBox(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; ACaption: string; TextFlags: Cardinal;
  Enabled, TBXStyleBackground: Boolean; DPI: Integer);
var
  Width, SaveIndex: Integer;
  R: TRect;
  CaptionRect: TRect;
  DrawState: TThemedButton;
  Details: TThemedElementDetails;
begin
  Width := ARect.Right - ARect.Left;

  // Calc CaptionRect
  if ACaption <> '' then begin
    CaptionRect := Rect(0, 0, 1, 1);
    CubxDrawXPText(ACanvas, ACaption, CaptionRect, TextFlags or DT_CALCRECT);
    if (TextFlags and DT_RTLREADING) = 0 then
      OffsetRect(CaptionRect, 8, 0)
    else
      OffsetRect(CaptionRect, Width - 8 - CaptionRect.Right, 0);
  end
  else
    CaptionRect := Rect(0, 0, 0, 0);

  // Draw background and borders
  R := ARect;
  R.Top := (CaptionRect.Bottom - CaptionRect.Top) div 2;
  SaveIndex := SaveDC(ACanvas.Handle);
  with CaptionRect do
    ExcludeClipRect(ACanvas.Handle, Left, Top, Right, Bottom);
  try
    CubxDrawXPPanel(AControl, ACanvas, R, Enabled, TBXStyleBackground,
      pbrEtched, DPI);
  finally
    RestoreDC(ACanvas.Handle, SaveIndex);
  end;

  // Draw caption
  if ACaption <> '' then begin
    case CubxSkinManager.GetSkinType(AControl) of
      sknNone:
        CubxDrawXPText(ACanvas, ACaption, CaptionRect, TextFlags);
      { NOTE: the legacy design merges the Delphi-style case with the
        themed one; that backend drops (design decision 2). }
      sknWindows:
        begin
          if Enabled then
            DrawState := tbGroupBoxNormal
          else
            DrawState := tbGroupBoxDisabled;
          Details := ThemeServices.GetElementDetails(DrawState);
          ACanvas.Brush.Style := bsClear;
          { NOTE: the legacy design passes a single format-flag argument;
            LCL's DrawText takes the second flag set as well - zero
            mirrors the legacy design call. }
          ThemeServices.DrawText(ACanvas.Handle, Details, ACaption,
            CaptionRect, TextFlags, 0);
        end;
      sknSkin:
        begin
          if CubxSkinManager.CurrentSkin.Options(skncPanel,
            sknsNormal).TextColor <> clNone then
            ACanvas.Font.Color := CubxSkinManager.CurrentSkin.Options(
              skncPanel, sknsNormal).TextColor;
          CubxDrawXPText(ACanvas, ACaption, CaptionRect, TextFlags);
        end;
    end;
  end;
end;

procedure CubxDrawXPButton(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled, Pushed, HotTrack, Checked, Focused,
  Defaulted: Boolean; DPI: Integer);
var
  C: TColor;
  State: TCubxSkinStatesType;
begin
  { NOTE: the legacy design merges the Delphi-style case with the themed
    one; that backend drops (design decision 2). }
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone:
      begin
        C := ACanvas.Brush.Color;
        ACanvas.Brush.Color := clBtnFace;
        ACanvas.FillRect(ARect);
        if Defaulted or Focused then begin
          ACanvas.Brush.Color := clWindowFrame;
          ACanvas.FrameRect(ARect);
          InflateRect(ARect, -1, -1); // Reduce the Rect for the focus rect
        end;
        if Pushed or Checked then begin
          ACanvas.Brush.Color := clBtnShadow;
          ACanvas.FrameRect(ARect);
        end
        else
          DrawFrameControl(ACanvas.Handle, ARect, DFC_BUTTON,
            DFCS_BUTTONPUSH);
        ACanvas.Brush.Color := C;
      end;
    sknWindows:
      CubxSkinManager.CurrentSkin.PaintThemedElementBackground(AControl,
        ACanvas, ARect, skncButton, Enabled, Pushed, HotTrack, Checked,
        Focused, Defaulted, False, DPI);
    sknSkin:
      begin
        State := CubxSkinManager.CurrentSkin.GetState(Enabled, Pushed,
          HotTrack, Checked);
        CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
          skncButton, State, True, True);
      end;
  end;

  if Focused then begin
    InflateRect(ARect, -3, -3);
    CubxDrawFocusRect(ACanvas, ARect);
  end;
end;

procedure CubxDrawXPCheckBoxGlyph(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled: Boolean; State: TCheckBoxState; HotTrack,
  Pushed: Boolean; DPI: Integer);
var
  Flags: Cardinal;
  SknState: TCubxSkinStatesType;
  CheckColor: TColor;
begin
  Flags := 0;
  { NOTE: the legacy design merges the Delphi-style case with the themed
    one; that backend drops (design decision 2). }
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone:
      begin
        case State of
          cbChecked: Flags := DFCS_BUTTONCHECK or DFCS_CHECKED;
          cbGrayed: Flags := DFCS_BUTTON3STATE or DFCS_CHECKED;
          cbUnchecked: Flags := DFCS_BUTTONCHECK;
        end;
        if not Enabled then
          Flags := Flags or DFCS_INACTIVE;
        if Pushed then
          Flags := Flags or DFCS_PUSHED;
        DrawFrameControl(ACanvas.Handle, ARect, DFC_BUTTON, Flags);
      end;
    sknWindows:
      CubxSkinManager.CurrentSkin.PaintThemedElementBackground(AControl,
        ACanvas, ARect, skncCheckBox, Enabled, Pushed, HotTrack,
        State = cbChecked, False, False, State = cbGrayed, DPI);
    sknSkin:
      begin
        SknState := CubxSkinManager.CurrentSkin.GetState(Enabled,
          Pushed, HotTrack, State in [cbChecked, cbGrayed]);
        CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
          skncCheckBox, SknState, True, True);
        if State = cbChecked then begin
          CheckColor := CubxSkinManager.CurrentSkin.GetTextColor(
            AControl, skncCheckBox, SknState);
          CubxDrawGlyphPattern(ACanvas, ARect, gptCheckmark, CheckColor,
            DPI);
        end
        else
          if State = cbGrayed then begin
            InflateRect(ARect, -CubxPPIScale(3, DPI),
              -CubxPPIScale(3, DPI));
            CheckColor := CubxSkinManager.CurrentSkin.Options(
              skncCheckBox, sknsChecked).Borders.Color1;
            CubxFillRect(ACanvas, ARect, CheckColor);
          end;
      end;
  end;
end;

procedure CubxDrawXPRadioButtonGlyph(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Enabled: Boolean; Checked, HotTrack, Pushed: Boolean;
  DPI: Integer);
var
  Size, Flags: Integer;
  SknState: TCubxSkinStatesType;
begin
  { NOTE: the legacy design merges the Delphi-style case with the themed
    one; that backend drops (design decision 2). }
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone:
      begin
        Flags := DFCS_BUTTONRADIO;
        if Checked then
          Flags := Flags or DFCS_CHECKED;
        if not Enabled then
          Flags := Flags or DFCS_INACTIVE;
        if Pushed then
          Flags := Flags or DFCS_PUSHED;
        DrawFrameControl(ACanvas.Handle, ARect, DFC_BUTTON, Flags);
      end;
    sknWindows:
      CubxSkinManager.CurrentSkin.PaintThemedElementBackground(AControl,
        ACanvas, ARect, skncRadioButton, Enabled, Pushed, HotTrack,
        Checked, False, False, False, DPI);
    sknSkin:
      begin
        SknState := CubxSkinManager.CurrentSkin.GetState(Enabled,
          Pushed, HotTrack, Checked);
        // Keep it simple make the radio 13x13
        ARect := CubxCenterRect(ARect, CubxPPIScale(13, DPI),
          CubxPPIScale(13, DPI));

        // Background
        BeginPath(ACanvas.Handle);
        ACanvas.Ellipse(ARect);
        EndPath(ACanvas.Handle);
        SelectClipPath(ACanvas.Handle, RGN_COPY);
        CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
          skncRadioButton, SknState, True, False);
        SelectClipPath(ACanvas.Handle, 0);
        SelectClipRgn(ACanvas.Handle, 0);
        // Frame
        ACanvas.Brush.Style := bsClear;
        ACanvas.Pen.Color := CubxSkinManager.CurrentSkin.Options(
          skncRadioButton, SknState).Borders.Color1;
        ACanvas.Ellipse(ARect);
        // Radio
        if Checked then begin
          ACanvas.Brush.Color :=
            CubxSkinManager.CurrentSkin.GetTextColor(AControl,
              skncRadioButton, SknState);
          ACanvas.Pen.Color := ACanvas.Brush.Color;
          Size := CubxPPIScale(5, DPI);
          ACanvas.Ellipse(CubxCenterRect(ARect, Size, Size));
        end;
      end;
  end;
end;

{ Progress-bar painter (function overload). }
function CubxDrawXPProgressBar(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Vertical, Smooth, DrawProgress: Boolean;
  Min, Max, Position, DPI: Integer): Integer;
var
  ChunkPaint: Boolean;
  I: Integer;
  DeltaR, R: TRect;
  B: TBitmap;
  Percentage: Double;
  Details: TThemedElementDetails;
begin
  { NOTE: the legacy design merges the Delphi-style case with the themed
    one; that backend drops (design decision 2). The themed bar/fill
    descriptors route through the LCL theme services; the legacy design's
    style-active chunk substitution drops with that backend. }
  Result := 0;
  ChunkPaint := False;
  if Position < Min then Position := Min
  else if Position > Max then Position := Max;

  // Get the delta
  if (Max > Min) and (Position > Min) then begin
    DeltaR := ARect;
    case CubxSkinManager.GetSkinType(AControl) of
      sknWindows:
        { The XP chunk-draw bug workaround (the legacy design's
          [Theme-Change] comment): below Vista the themed chunks
          need a wider delta. }
        if not CubxIsWinVistaOrUp then
          if Vertical then InflateRect(DeltaR, -3, -4)
          else InflateRect(DeltaR, -4, -3);
      sknNone:
        InflateRect(DeltaR, -2, -2);
    end;
    // Cast Position to a Double real type, otherwise Percentage * 100
    // returns a negative value, e.g. 30000000 * 100
    Percentage := Position;
    Percentage := (Percentage * 100) / (Max - Min);
    Result := Round(Percentage);
    if Vertical then
      DeltaR.Top := DeltaR.Bottom -
        (((DeltaR.Bottom - DeltaR.Top) * Result) div 100)
    else
      DeltaR.Right := DeltaR.Left +
        (((DeltaR.Right - DeltaR.Left) * Result) div 100);
  end
  else
    DeltaR := Rect(0, 0, 0, 0);

  B := TBitmap.Create;
  try
    case CubxSkinManager.GetSkinType(AControl) of
      sknNone:
        begin
          DrawEdge(ACanvas.Handle, ARect, BDR_SUNKENOUTER, BF_RECT);
          if DrawProgress and not IsRectEmpty(DeltaR) then
            if Smooth then begin
              ACanvas.Brush.Color := clHighlight;
              ACanvas.FillRect(DeltaR);
            end
            else begin
              // Chunks are 10 x 13
              if Vertical then begin
                B.SetSize(DeltaR.Right - DeltaR.Left, 10);
                R := Rect(0, 2, B.Width, B.Height);
              end
              else begin
                B.SetSize(10, DeltaR.Bottom - DeltaR.Top);
                R := Rect(0, 0, B.Width - 2, B.Height);
              end;
              B.Canvas.Brush.Color := clBtnFace;
              B.Canvas.FillRect(Rect(0, 0, B.Width, B.Height));
              B.Canvas.Brush.Color := clHighlight;
              B.Canvas.FillRect(R);
              ChunkPaint := True;
            end;
        end;
      sknWindows:
        begin
          if Vertical then
            Details := ThemeServices.GetElementDetails(tpBarVert)
          else
            Details := ThemeServices.GetElementDetails(tpBar);
          CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
            AControl, ACanvas, ARect, Details, DPI);
          if DrawProgress and not IsRectEmpty(DeltaR) then begin
            if CubxIsWinVistaOrUp then begin
              Details.Element := teProgress;
              Details.State := 1;
              if Vertical then
                Details.Part := PP_FILLVERT
              else
                Details.Part := PP_FILL;
              { NOTE: the legacy design's style-active chunk substitution
                (with its 1px delta inflate) drops with the style
                backend (design decision 2). }
              CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
                AControl, ACanvas, DeltaR, Details, DPI);
            end
            else begin
              { NOTE: the legacy design's [Theme-Change] comment: another
                Windows API bug - the XP progress chunks are 8 x 11,
                but the themed draw paints 10 x 11; the chunks are
                drawn manually below Vista. }
              if Vertical then begin
                B.SetSize(DeltaR.Right - DeltaR.Left, 8);
                R := Rect(0, 2, B.Width, B.Height);
              end
              else begin
                B.SetSize(8, DeltaR.Bottom - DeltaR.Top);
                R := Rect(0, 0, B.Width - 2, B.Height);
              end;
              if Vertical then
                Details := ThemeServices.GetElementDetails(tpChunkVert)
              else
                Details := ThemeServices.GetElementDetails(tpChunk);
              CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
                AControl, B.Canvas, R, Details, DPI);
              ChunkPaint := True;
            end;
          end;
        end;
      sknSkin:
        begin
          CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
            skncProgressBar, sknsNormal, True, True);
          if DrawProgress and not IsRectEmpty(DeltaR) then begin
            B.SetSize(ARect.Right - ARect.Left, ARect.Bottom - ARect.Top);
            R := Rect(0, 0, B.Width, B.Height);
            B.Canvas.CopyRect(R, ACanvas, ARect); // B is transparent
            CubxSkinManager.CurrentSkin.PaintBackground(B.Canvas, R,
              skncProgressBar, sknsHotTrack, True, True);
            if Vertical then
              R.Top := R.Bottom - (DeltaR.Bottom - DeltaR.Top)
            else
              R.Right := DeltaR.Right - DeltaR.Left;
            ACanvas.CopyRect(DeltaR, B.Canvas, R);
          end;
        end;
    end;

    if ChunkPaint then begin
      if Vertical then begin
        ExcludeClipRect(ACanvas.Handle, ARect.Left, ARect.Top,
          ARect.Right, ARect.Top + 2);
        I := DeltaR.Bottom - B.Height;
        while I > DeltaR.Top - B.Height do begin
          ACanvas.Draw(DeltaR.Left, I, B);
          Dec(I, B.Height);
        end;
      end
      else begin
        ExcludeClipRect(ACanvas.Handle, ARect.Right - 2, ARect.Top,
          ARect.Right, ARect.Bottom);
        I := DeltaR.Left;
        while I < DeltaR.Right do begin
          ACanvas.Draw(I, DeltaR.Top, B);
          Inc(I, B.Width);
        end;
      end;
      SelectClipRgn(ACanvas.Handle, 0);
    end;
  finally
    B.Free;
  end;
end;

{ Trackbar painter. }
procedure CubxDrawXPTrackBar(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Part: Cardinal; Vertical, ChannelSelection: Boolean;
  ThumbState: TCubxSkinStatesType; TickMark: TCubxTickMark;
  Min, Max, SelStart, SelEnd, DPI: Integer);

  procedure DrawChannelSelection(ChannelR: TRect);
  var
    I: Integer;
    Step: Single;
  begin
    if not ChannelSelection then Exit;
    I := Max - Min;
    if (I > 0) and (SelEnd > SelStart) then begin
      if CubxSkinManager.GetSkinType(AControl) = sknSkin then
        InflateRect(ChannelR, -2, -2)
      else
        InflateRect(ChannelR, -1, -1);
      Step := (ChannelR.Right - ChannelR.Left) / I;
      ChannelR.Right := ChannelR.Left + Round(SelEnd * Step);
      ChannelR.Left := ChannelR.Left + Round(SelStart * Step);

      if CubxSkinManager.GetSkinType(AControl) = sknSkin then
        CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ChannelR,
          skncTrackBar, sknsHotTrack, True, True)
      else begin
        ACanvas.Brush.Color := clHighlight;
        ACanvas.FillRect(ChannelR);
      end;
    end;
  end;

var
  Details: TThemedElementDetails;
  T: TThemedTrackBar;
begin
  { NOTE: the legacy design merges the Delphi-style case with the themed
    one; that backend drops (design decision 2). }
  case CubxSkinManager.GetSkinType(AControl) of
    sknNone:
      if Part = TBCD_THUMB then begin
        ACanvas.Brush.Color := clBtnFace;
        ACanvas.FillRect(ARect);
        DrawFrameControl(ACanvas.Handle, ARect, DFC_BUTTON,
          DFCS_BUTTONPUSH);
      end
      else if Part = TBCD_CHANNEL then begin
        ACanvas.Brush.Color := clWindow;
        ACanvas.FillRect(ARect);
        ExtCtrls.Frame3D(ACanvas, ARect, clBtnShadow, clBtnHighlight, 1);
        ExtCtrls.Frame3D(ACanvas, ARect, cl3DDkShadow, clBtnFace, 1);
        DrawChannelSelection(ARect);
      end;
    sknWindows:
      if Part = TBCD_THUMB then begin
        T := ttbThumbRightNormal;
        case TickMark of
          tmxBottomRight:
            if Vertical then begin
              if ThumbState = sknsPushed then T := ttbThumbRightPressed
              else if ThumbState = sknsHotTrack then
                T := ttbThumbRightHot
              else
                T := ttbThumbRightNormal;
            end
            else begin
              if ThumbState = sknsPushed then T := ttbThumbBottomPressed
              else if ThumbState = sknsHotTrack then
                T := ttbThumbBottomHot
              else
                T := ttbThumbBottomNormal;
            end;
          tmxTopLeft:
            if Vertical then begin
              if ThumbState = sknsPushed then T := ttbThumbLeftPressed
              else if ThumbState = sknsHotTrack then
                T := ttbThumbLeftHot
              else
                T := ttbThumbLeftNormal;
            end
            else begin
              if ThumbState = sknsPushed then T := ttbThumbTopPressed
              else if ThumbState = sknsHotTrack then
                T := ttbThumbTopHot
              else
                T := ttbThumbTopNormal;
            end;
          tmxBoth, tmxCenter:
            if Vertical then begin
              if ThumbState = sknsPushed then T := ttbThumbVertPressed
              else if ThumbState = sknsHotTrack then
                T := ttbThumbVertHot
              else
                T := ttbThumbVertNormal;
            end
            else begin
              if ThumbState = sknsPushed then T := ttbThumbPressed
              else if ThumbState = sknsHotTrack then
                T := ttbThumbHot
              else
                T := ttbThumbNormal;
            end;
        end;
        Details := ThemeServices.GetElementDetails(T);
        CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
          AControl, ACanvas, ARect, Details, DPI);
      end
      else if Part = TBCD_CHANNEL then begin
        if Vertical then T := ttbTrackVert
        else T := ttbTrack;
        Details := ThemeServices.GetElementDetails(T);
        CubxSkinManager.CurrentSkin.PaintThemedElementBackground(
          AControl, ACanvas, ARect, Details, DPI);
        DrawChannelSelection(ARect);
      end;
    sknSkin:
      if Part = TBCD_THUMB then begin
        if ThumbState = sknsHotTrack then
          ThumbState := sknsPushed;
        CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
          skncTrackBarButton, ThumbState, True, True)
      end
      else if Part = TBCD_CHANNEL then begin
        CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
          skncTrackBar, sknsNormal, True, True);
        DrawChannelSelection(ARect);
      end;
  end;
end;

{ TCubxCustomPanel }

constructor TCubxCustomPanel.Create(AOwner: TComponent);
begin
  inherited;

  // The panel is a special component: it has the ability to paint the
  // parent background on its child controls.
  { NOTE: the legacy design enables csParentBackground when a skin engine is
    active (the container's erase-background handler then paints the
    parent background); the ported manager reports the same skin types,
    so the guard fires under a skin as in the legacy design. }
  { Keep csOpaque alongside csParentBackground: LCL's Win32 window proc
    skips WM_ERASEBKGND entirely for a themed non-opaque csParentBackground
    control, which would leave panels/group boxes unpainted. }
  if CubxSkinManager.GetSkinType(Self) <> sknNone then
    ControlStyle := ControlStyle + [csParentBackground];
  FBorderType := pbrEtched;
end;

procedure TCubxCustomPanel.AdjustClientRect(var Rect: TRect);
begin
  inherited AdjustClientRect(Rect);
  if Borders then
    InflateRect(Rect, -CubxDefaultBorderSize, -CubxDefaultBorderSize); // Do not scale
end;

procedure TCubxCustomPanel.SetBorderType(const Value: TCubxPanelBorder);
begin
  if FBorderType <> Value then begin
    FBorderType := Value;
    InvalidateBackground;
  end;
end;

procedure TCubxCustomPanel.SetStyleBackground(const Value: Boolean);
begin
  if FTBXStyleBackground <> Value then begin
    FTBXStyleBackground := Value;
    InvalidateBackground;
  end;
end;

procedure TCubxCustomPanel.DrawBackground(ACanvas: TCanvas; ARect: TRect);
begin
  if not Borders then
    InflateRect(ARect, CubxDefaultBorderSize + 1, CubxDefaultBorderSize + 1); // Do not scale
  CubxDrawXPPanel(Self, ACanvas, ARect, True, FTBXStyleBackground,
    FBorderType, CubxGetControlDPI(Self));
end;

{ TCubxPanel }

constructor TCubxPanel.Create(AOwner: TComponent);
begin
  inherited;
  FAlignment := taCenter;
  FVerticalAlignment := taVerticalCenter;
end;

procedure TCubxPanel.DrawBackground(ACanvas: TCanvas; ARect: TRect);
const
  Alignments: array [TAlignment] of Longint = (DT_LEFT, DT_RIGHT, DT_CENTER);
  VerticalAlignments: array [TVerticalAlignment] of Longint =
    (DT_TOP, DT_BOTTOM, DT_VCENTER);
var
  TextFlags: Longint;
begin
  if not Borders then
    InflateRect(ARect, CubxPPIScale(3, CubxGetControlDPI(Self)),
      CubxPPIScale(3, CubxGetControlDPI(Self)));

  if not TBXStyleBackground and FHotTrack then begin
    if CubxSkinManager.GetSkinType(Self) = sknNone then
      CubxDrawXPPanelBorder(ACanvas, ARect, pbrDoubleSunken)
    else
      CubxDrawXPEditFrame(Self, ACanvas, ARect, Enabled, FHotTracking,
        True, True, CubxGetControlDPI(Self));
  end
  else
    inherited;

  if FShowCaption and (Caption <> '') then begin
    InflateRect(ARect, -2, -2);
    ACanvas.Brush.Style := bsClear;
    ACanvas.Font := Self.Font;
    TextFlags := DT_EXPANDTABS or DT_SINGLELINE or
      VerticalAlignments[FVerticalAlignment] or Alignments[FAlignment];
    { NOTE: the legacy design applies DrawTextBiDiModeFlags here; the LCL
      has no such helper, so the RTL flag is applied manually (the
      legacy design's own groupbox idiom). }
    if UseRightToLeftAlignment then
      TextFlags := TextFlags or DT_RTLREADING;
    { NOTE: the legacy design draws the themed caption through the style
      services with the panel-background descriptor (only when the
      font colour is the default) and merges the plain/skin cases;
      LCL has no panel element, so the plain path stands for every
      skin type - the legacy design's themed path only fires for the
      default font colour anyway. }
    CubxDrawXPText(ACanvas, Caption, ARect, TextFlags);
  end;
end;

procedure TCubxPanel.CMMouseEnter(var Message: TLMessage);
begin
  inherited;
  if FHotTrack and not FHotTracking then
    SetHotTracking(True);
end;

procedure TCubxPanel.CMMouseLeave(var Message: TLMessage);
begin
  inherited;
  { NOTE: the legacy design also clears the hot tracking when a child keeps
    the focus (FChildFocused); the LCL has no focus-changed dispatch
    (see unit header), so FChildFocused stays False. }
  if FHotTrack and FHotTracking and not FChildFocused then
    SetHotTracking(False);
end;

procedure TCubxPanel.SetAlignment(const Value: TAlignment);
begin
  if FAlignment <> Value then begin
    FAlignment := Value;
    InvalidateBackground(False);
  end;
end;

procedure TCubxPanel.SetHotTrack(const Value: Boolean);
begin
  if FHotTrack <> Value then begin
    FHotTrack := Value;
    InvalidateBackground(False);
  end;
end;

procedure TCubxPanel.SetHotTracking(const Value: Boolean);
begin
  { NOTE: the legacy design guards on the skin engine being active; the
    ported manager reports the same skin types, so the guard fires
    under a skin as in the legacy design. }
  if CubxSkinManager.GetSkinType(Self) = sknSkin then begin
    FHotTracking := Value;
    InvalidateBackground(False);
  end;
end;

procedure TCubxPanel.SetShowCaption(const Value: Boolean);
begin
  if FShowCaption <> Value then begin
    FShowCaption := Value;
    InvalidateBackground(False);
  end;
end;

procedure TCubxPanel.SetVerticalAlignment(const Value: TVerticalAlignment);
begin
  if FVerticalAlignment <> Value then begin
    FVerticalAlignment := Value;
    InvalidateBackground(False);
  end;
end;

{ TCubxCustomGroupBox }

constructor TCubxCustomGroupBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csSetCaption];
  Width := 185;
  Height := 105;
end;

procedure TCubxCustomGroupBox.AdjustClientRect(var Rect: TRect);
var
  R: TRect;
  H: Integer;
begin
  inherited AdjustClientRect(Rect);
  Canvas.Font := Font;
  R := Rect;
  H := CubxDrawXPText(Canvas, '0', R, DT_SINGLELINE or DT_CALCRECT);
  Inc(Rect.Top, H);
end;

procedure TCubxCustomGroupBox.DrawBackground(ACanvas: TCanvas; ARect: TRect);
var
  Flags: Cardinal;
begin
  if not Borders then
    InflateRect(ARect, CubxPPIScale(3, CubxGetControlDPI(Self)),
      CubxPPIScale(3, CubxGetControlDPI(Self)));

  Flags := DT_SINGLELINE;
  if UseRightToLeftAlignment then
    Flags := Flags or DT_RTLREADING;
  CubxDrawXPGroupBox(Self, ACanvas, ARect, Caption, Flags, True,
    TBXStyleBackground, CubxGetControlDPI(Self));
end;

{ Unit-local helpers for the text-object family. }

procedure CubxDrawFocusRect(ACanvas: TCanvas; const ARect: TRect);
var
  DC: HDC;
  C1, C2: TColor;
begin
  if not IsRectEmpty(ARect) then begin
    DC := ACanvas.Handle;
    C1 := SetTextColor(DC, clBlack);
    C2 := SetBkColor(DC, clWhite);
    ACanvas.DrawFocusRect(ARect);
    SetTextColor(DC, C1);
    SetBkColor(DC, C2);
  end;
end;

procedure CubxDrawXPListItemBackground(AControl: TControl; ACanvas: TCanvas;
  ARect: TRect; Selected, HotTrack, Focused: Boolean;
  ForceRectBorders: Boolean; Borders: Boolean);
var
  State: TCubxSkinStatesType;
begin
  State := CubxSkinManager.CurrentSkin.GetState(True, False, HotTrack,
    Selected);
  { NOTE: the legacy design's guard tests the VCL default font color
    (clWindowText); the LCL default is the clDefault sentinel, so
    the guard is extended to keep the legacy design's unset-color
    semantics for default-font controls. }
  if (AControl.Font.Color = clWindowText) or
    (AControl.Font.Color = clNone) or (AControl.Font.Color = clDefault) then
    ACanvas.Font.Color := CubxSkinManager.CurrentSkin.GetTextColor(
      AControl, skncListItem, State);

  { NOTE: the legacy design's style-backend branch (the highlight system
    color when selected, the list-box style color otherwise) drops
    with that backend. }
  if CubxSkinManager.GetSkinType(AControl) = sknSkin then begin
    ACanvas.FillRect(ARect);
    if HotTrack or Selected then begin
      if ForceRectBorders then
        CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
          skncListItem, State, True, Borders, False,
          [akLeft, akTop, akRight, akBottom])
      else
        CubxSkinManager.CurrentSkin.PaintBackground(ACanvas, ARect,
          skncListItem, State, True, Borders);
    end;
  end
  else begin
    if Selected then
      ACanvas.Brush.Color := clHighlight;
    ACanvas.FillRect(ARect);
    if Focused then
      CubxDrawFocusRect(ACanvas, ARect);
  end;
end;

function CubxGetControlTextHeight(AControl: TControl; AFont: TFont): Integer;
var
  Sz: TSize;
begin
  Sz := CubxGetControlTextSize(AControl, AFont, 'WQqJ');
  Result := Sz.cy;
end;

function CubxGetControlTextSize(AControl: TControl; AFont: TFont;
  S: string): TSize;
var
  ACanvas: TControlCanvas;
begin
  ACanvas := TControlCanvas.Create;
  try
    ACanvas.Control := AControl;
    ACanvas.Font.Assign(AFont);
    { NOTE: the LCL canvas selects the assigned font into the device
      context when the handle is realized (the font-change state is
      invalidated by the font setters and RequiredState re-selects it),
      so the raw extent call below measures with the given font. }
    Result := CubxGetTextSize(ACanvas.Handle, S, False);
  finally
    ACanvas.Free;
  end;
end;

procedure CubxDrawParentBackground(Control: TControl; DC: HDC; R: TRect);
var
  Parent: TWinControl;
  ACanvas: TCanvas;
  FillColor: TColor;
begin
  { NOTE: the legacy design delegates to the themed parent-background API
    (Vista-era styles) or to the VCL PerformEraseBackground helper;
    neither exists in the LCL. The port fills the rectangle with the
    parent's color (clBtnFace when there is no parent or no color is
    set), which reproduces the visible result of the legacy design's
    non-themed path. }
  Parent := Control.Parent;
  if Parent = nil then
    FillColor := clBtnFace
  else begin
    { The legacy design leaves the area untouched when the parent handle is
      not allocated; mirrored. }
    if not Parent.HandleAllocated then
      Exit;
    if Parent.Color <> clNone then
      FillColor := Parent.Color
    else
      FillColor := clBtnFace;
  end;
  ACanvas := TCanvas.Create;
  try
    ACanvas.Handle := DC;
    CubxFillRect(ACanvas, R, FillColor);
  finally
    ACanvas.Free;
  end;
end;

function CubxGetRealAlignment(Control: TControl): TAlignment;
const
  ReverseAlignment: array [TAlignment] of TAlignment = (taRightJustify,
    taLeftJustify, taCenter);
begin
  { NOTE: the legacy design delegates to VCL's TControl.GetControlsAlignment
    (which the text-object family overrides to return its Alignment);
    the LCL has no such method, so the port inlines the behaviour: the
    text object's own alignment, or a BiDiMode-based default for other
    controls, followed by the RTL reverse table. }
  if Control is TCubxTextObject then
    Result := TCubxTextObject(Control).Alignment
  else
    if Control.BiDiMode = bdRightToLeft then
      Result := taRightJustify
    else
      Result := taLeftJustify;
  if Control.UseRightToLeftAlignment then
    Result := ReverseAlignment[Result];
end;

procedure CubxApplyMargins(var R: TRect; const Margins: TRect);
begin
  with Margins do begin
    Inc(R.Left, Left);
    Inc(R.Top, Top);
    Dec(R.Right, Right);
    Dec(R.Bottom, Bottom);
  end;
end;

{ TCubxTextObjectActionLink }

procedure TCubxTextObjectActionLink.AssignClient(AClient: TObject);
begin
  inherited AssignClient(AClient);
  FTextClient := AClient as TCubxTextObject;
end;

function TCubxTextObjectActionLink.IsCheckedLinked: Boolean;
begin
  Result := inherited IsCheckedLinked and
    (FTextClient.Checked = (Action as TCustomAction).Checked);
end;

function TCubxTextObjectActionLink.IsImageIndexLinked: Boolean;
begin
  Result := inherited IsImageIndexLinked and
    (FTextClient.ImageIndex = (Action as TCustomAction).ImageIndex);
end;

procedure TCubxTextObjectActionLink.SetChecked(Value: Boolean);
begin
  if IsCheckedLinked then
    FTextClient.Checked := Value;
end;

procedure TCubxTextObjectActionLink.SetImageIndex(Value: Integer);
begin
  if IsImageIndexLinked then
    FTextClient.ImageIndex := Value;
end;

{ TCubxTextObject }

constructor TCubxTextObject.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csClickEvents, csDoubleClicks,
    csSetCaption] - [csAcceptsControls, csOpaque];

  FImageIndex := -1;
  FImageChangeLink := TChangeLink.Create;
  FImageChangeLink.OnChange := @ImageListChange;

  FAlignment := taLeftJustify;
  FCaptionGlowColor := clYellow;
  FDisabledIconCorrection := True;
  FDrawPushedCaption := False;
  FShowAccelChar := True;

  AutoSize := True;
  Color := clNone;
  ParentColor := False;
  TabStop := True;
  Width := 100;
  CubxSkinManager.AddSkinNotification(Self);
end;

destructor TCubxTextObject.Destroy;
begin
  FImageChangeLink.Free;
  CubxSkinManager.RemoveSkinNotification(Self);

  inherited;
end;

procedure TCubxTextObject.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  { NOTE: the legacy design's body is fully commented out (the window-class
    redraw flags are left untouched); kept as a pass-through for
    parity. }
end;

procedure TCubxTextObject.CreateWnd;
begin
  inherited;
  { Runtime-created AutoSize text controls (labels, check boxes) are
    DPI-scaled before their handle exists, so AdjustBounds skips them;
    re-measure once the handle is available. }
  if AutoSize then
    AdjustBounds;
end;

procedure TCubxTextObject.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if Operation = opRemove then
    if AComponent = Images then SetImages(nil);
end;

function TCubxTextObject.GetActionLinkClass: TControlActionLinkClass;
begin
  Result := TCubxTextObjectActionLink;
end;

procedure TCubxTextObject.ActionChange(Sender: TObject;
  CheckDefaults: Boolean);
begin
  inherited;

  if Sender is TCustomAction then
    with TCustomAction(Sender) do begin
      if not CheckDefaults or (Self.Checked = False) then
        Self.Checked := Checked;
      if not CheckDefaults or (Self.ImageIndex = -1) then
        Self.ImageIndex := ImageIndex;
    end;
end;

procedure TCubxTextObject.AdjustFont(AFont: TFont);
begin
  if (FLinkText <> '') and MouseInControl then begin
    AFont.Color := clBlue;
    AFont.Style := AFont.Style + [fsUnderline];
  end;
end;

procedure TCubxTextObject.AdjustBounds;
var
  NewWidth, NewHeight: Integer;
begin
  if HandleAllocated and not FUpdating and
    ([csReading, csLoading] * ComponentState = []) and AutoSize then
  begin
    FUpdating := True;
    try
      NewWidth := Width;
      NewHeight := 0;
      DoAdjustBounds(NewWidth, NewHeight);
      SetBounds(Left, Top, NewWidth, NewHeight);
    finally
      FUpdating := False;
    end;
  end;
end;

function TCubxTextObject.CanFocus: Boolean;
begin
  { NOTE: quirk mirrored - the control reports that it cannot focus
    even though Create sets TabStop; the focus-related mouse handling
    below is dead code as a result. }
  Result := False;
end;

procedure TCubxTextObject.Click;
begin
  if not (csLoading in ComponentState) then begin
    Invalidate;
    inherited;
    ExecuteLink;
  end;
end;

function TCubxTextObject.CanAutoSize(var NewWidth, NewHeight: Integer): Boolean;
begin
  if not FUpdating and ([csReading, csLoading] * ComponentState = []) and
    AutoSize then begin
    FUpdating := True;
    try
      NewHeight := 0;
      DoAdjustBounds(NewWidth, NewHeight);
      Result := True;
    finally
      FUpdating := False;
    end;
  end
  else
    Result := False;
end;

procedure TCubxTextObject.DoAdjustBounds(var NewWidth, NewHeight: Integer);
var
  R, R1, R2: TRect;
begin
  GetSize(R, R1, R2);
  NewHeight := R.Bottom - R.Top;
  if Wrapping = twNone then
    NewWidth := R.Right - R.Left;
end;

procedure TCubxTextObject.DoDrawHint(AHintBitmap: Graphics.TBitmap;
  var AHint: string; var PaintDefault: Boolean);
begin
  if Assigned(FOnDrawHint) then
    FOnDrawHint(Self, AHintBitmap, AHint, PaintDefault);
end;

function TCubxTextObject.DoDrawItem(ACanvas: TCanvas; ARect: TRect;
  const PaintStage: TCubxPaintStage): Boolean;
begin
  Result := True;
  if Assigned(FOnDraw) then
    FOnDraw(Self, ACanvas, ARect, PaintStage, Result);
end;

function TCubxTextObject.DoDrawText(ACanvas: TCanvas; var ARect: TRect;
  Flags: Longint): Integer;
var
  PaintDefault: Boolean;
  GlyphSize: TSize;
  R, R1, R2: TRect;
  WS: string;
  TextFlags: Cardinal;
  State: TCubxSkinStatesType;
begin
  Result := 0;
  WS := Caption;
  TextFlags := Flags;
  if TextFlags and DT_CALCRECT = 0 then begin
    ACanvas.Brush.Style := bsClear;
    State := CubxSkinManager.CurrentSkin.GetState(Enabled, Pushed,
      MouseInControl, Checked);

    PaintDefault := True;
    if Assigned(FOnDrawCaption) then
      FOnDrawCaption(Self, ACanvas, ClientRect, State, WS, ARect,
        TextFlags, False, pstPrePaint, PaintDefault);

    if PaintDefault then begin
      // Calc the rects
      GlyphSize := GetGlyphSize;
      CubxCalcXPText(ACanvas, ARect, WS, CubxGetRealAlignment(Self),
        TextFlags, GlyphSize, FGlyphLayout, DrawPushedCaption and Pushed,
        CubxGetControlDPI(Self), R1, R2, FCaptionRoatationAngle);

      // Paint the text
      if not Enabled then
        if CubxSkinManager.GetSkinType(Self) = sknNone then begin
          OffsetRect(R1, CubxPPIScale(1, CubxGetControlDPI(Self)),
            CubxPPIScale(1, CubxGetControlDPI(Self)));
          ACanvas.Font.Color := clBtnHighlight;
          CubxDrawXPText(ACanvas, WS, R1, TextFlags, FCaptionGlow,
            FCaptionGlowColor, FCaptionRoatationAngle);
          OffsetRect(R1, -CubxPPIScale(1, CubxGetControlDPI(Self)),
            -CubxPPIScale(1, CubxGetControlDPI(Self)));
          ACanvas.Font.Color := clGrayText;
        end;
      CubxDrawXPText(ACanvas, WS, R1, TextFlags, FCaptionGlow,
        FCaptionGlowColor, FCaptionRoatationAngle);

      // Paint the glyph
      DoInternalGlyphDraw(ACanvas, R2);
    end;

    PaintDefault := True;
    if Assigned(FOnDrawCaption) then
      FOnDrawCaption(Self, ACanvas, ClientRect, State, WS, ARect,
        TextFlags, False, pstPostPaint, PaintDefault);
    if PaintDefault then
      if GetFocused then begin
        R := ClientRect;
        CubxDrawFocusRect(ACanvas, GetFocusRect(R, R1, R2));
      end;
  end
  else
    Result := CubxDrawXPText(ACanvas, WS, ARect, TextFlags);
end;

procedure TCubxTextObject.DoGetImageIndex(var AImageList: TCustomImageList;
  var AImageIndex: Integer);
begin
  if Assigned(FOnGetImageIndex) then
    FOnGetImageIndex(Self, AImageList, AImageIndex);
end;

procedure TCubxTextObject.DoInternalGlyphDraw(ACanvas: TCanvas;
  AGlyphRect: TRect);
var
  I: Integer;
  IL: TCustomImageList;
begin
  IL := FImages;
  I := FImageIndex;
  DoGetImageIndex(IL, I);
  CubxDrawVirtualImageList(ACanvas, AGlyphRect, IL, I, Enabled);
end;

procedure TCubxTextObject.DoMouseEnter;
begin
  Invalidate;
  if Assigned(FOnMouseEnter) then FOnMouseEnter(Self);
end;

procedure TCubxTextObject.DoMouseLeave;
begin
  Invalidate;
  if Assigned(FOnMouseLeave) then FOnMouseLeave(Self);
end;

procedure TCubxTextObject.ExecuteLink;
var
  WVerb, WFile, WParams: UnicodeString;
begin
  if FLinkText <> '' then begin
    { LCL strings are UTF-8; the wide API takes UTF-16. }
    WVerb := 'open';
    WFile := UTF8Decode(FLinkText);
    WParams := UTF8Decode(FLinkTextParams);
    { NOTE: TApplication.Handle is marked platform-specific in the LCL
      (the handle type varies per widgetset), so the compiler emits a
      portability warning for the call; the warning is switched off
      here (the LCL units use the same directive). }
    {$WARN SYMBOL_PLATFORM OFF}
    ShellExecuteW(Application.Handle, PWideChar(WVerb), PWideChar(WFile),
      PWideChar(WParams), nil, SW_SHOWNORMAL);
    {$WARN SYMBOL_PLATFORM ON}
  end;
end;

function TCubxTextObject.GetTextFlags: Cardinal;
const
  Alignments: array [TAlignment] of Integer = (DT_LEFT, DT_RIGHT,
    DT_CENTER);
  WordWraps: array [TCubxTextWrapping] of Integer = (DT_SINGLELINE,
    DT_SINGLELINE or DT_END_ELLIPSIS,
    DT_SINGLELINE or DT_PATH_ELLIPSIS, DT_WORDBREAK);
  ShowAccelChars: array [Boolean] of Integer = (DT_NOPREFIX, 0);
  SystemAccelChars: array [Boolean] of Integer = (DT_HIDEPREFIX, 0);
begin
  { NOTE: the legacy design carries a long comment here about the system
    accelerator painting; the WM_QUERYUISTATE round trip below mirrors
    its behaviour (the commented-out WM_UPDATEUISTATE flag tracking is
    not ported). }
  Result := DT_EXPANDTABS or WordWraps[Wrapping] or
    Alignments[CubxGetRealAlignment(Self)] or
    ShowAccelChars[ShowAccelChar] or
    SystemAccelChars[SendMessage(Handle, WM_QUERYUISTATE, 0, 0) and
      UISF_HIDEACCEL = 0];
  { NOTE: the legacy design wraps the result in DrawTextBiDiModeFlags; the
    LCL has no such helper and CubxGetRealAlignment already applies
    the RTL alignment swap, so the wrapper is dropped. }
end;

function TCubxTextObject.GetFocusRect(R, TextR, GlyphR: TRect): TRect;
begin
  if Caption = '' then
    Result := Rect(0, 0, 0, 0)
  else begin
    InflateRect(TextR, CubxPPIScale(1, CubxGetControlDPI(Self)),
      CubxPPIScale(1, CubxGetControlDPI(Self)));
    Result := TextR;
  end;
end;

function TCubxTextObject.GetGlyphSize: TSize;
var
  I: Integer;
  IL: TCustomImageList;
begin
  IL := FImages;
  I := FImageIndex;
  DoGetImageIndex(IL, I);
  if Assigned(IL) and (I > -1) and (I < IL.Count) then
    Result := CubxGetScaledVirtualImageListSize(Self, IL)
  else begin
    Result.cx := 0;
    Result.cy := 0;
  end;
end;

function TCubxTextObject.GetFocused: Boolean;
begin
  Result := Focused;
end;

function TCubxTextObject.GetPushed: Boolean;
begin
  Result := FPushed and MouseInControl;
end;

procedure TCubxTextObject.GetSize(out TotalR, TextR, GlyphR: TRect);
// Size of Text + Glyph + TextMargin + Margins
var
  GlyphSize: TSize;
  R: TRect;
begin
  GlyphSize := GetGlyphSize;
  R := ClientRect;
  CubxApplyMargins(R, GetTextMargins);

  Canvas.Font.Assign(Font);
  AdjustFont(Canvas.Font);
  CubxCalcXPText(Canvas, R, Caption, CubxGetRealAlignment(Self),
    GetTextFlags, GlyphSize, FGlyphLayout, DrawPushedCaption and Pushed,
    CubxGetControlDPI(Self), TextR, GlyphR);

  UnionRect(TotalR, TextR, GlyphR);

  { NOTE: the legacy design adds the control Margins here; the LCL has no
    Margins member, so the margins count as zero. }
end;

function TCubxTextObject.GetTextMargins: TRect;
begin
  Result := Rect(0, 0, 0, 0);
end;

procedure TCubxTextObject.MouseDown(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if (Button = mbLeft) and Enabled and not FPushed then begin
    FPushed := True;
    if not Focused and CanFocus then
      SetFocus // Invalidates the canvas
    else
      Invalidate;
  end;
  inherited;
end;

procedure TCubxTextObject.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  if FPushed then
    UpdateTracking;
  inherited;
end;

procedure TCubxTextObject.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  FPushed := False;
  Invalidate;
  inherited;
end;

procedure TCubxTextObject.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited;
  if (Key = VK_SPACE) and FSpaceAsClick then begin
    FPushed := True;
    FMouseInControl := True;
    Invalidate;
  end;
end;

procedure TCubxTextObject.KeyUp(var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_SPACE) and FSpaceAsClick and FPushed then begin
    FPushed := False;
    FMouseInControl := False;
    Click;
    Invalidate;
  end;
  inherited;
end;

procedure TCubxTextObject.Paint;
var
  R, TextR: TRect;
begin
  R := ClientRect;
  Canvas.Font.Assign(Font);
  AdjustFont(Canvas.Font);
  // Draw the background
  DoDrawItem(Canvas, R, pstPrePaint);
  // Draw the text
  TextR := R;
  CubxApplyMargins(TextR, GetTextMargins);
  DoDrawText(Canvas, TextR, GetTextFlags);
  // Draw the Focus, Icon and Text
  DoDrawItem(Canvas, R, pstPostPaint);
end;

procedure TCubxTextObject.SetAlignment(const Value: TAlignment);
begin
  if FAlignment <> Value then begin
    FAlignment := Value;
    Invalidate;
  end;
end;

procedure TCubxTextObject.Loaded;
begin
  inherited;
  AdjustBounds;
end;

procedure TCubxTextObject.SetCaptionGlow(const Value: TCubxGlowDirection);
begin
  if FCaptionGlow <> Value then begin
    FCaptionGlow := Value;
    Invalidate;
  end;
end;

procedure TCubxTextObject.SetCaptionGlowColor(const Value: TColor);
begin
  if FCaptionGlowColor <> Value then begin
    FCaptionGlowColor := Value;
    Invalidate;
  end;
end;

procedure TCubxTextObject.SetCaptionRoatationAngle(
  const Value: TCubxTextRotationAngle);
begin
  if FCaptionRoatationAngle <> Value then begin
    FCaptionRoatationAngle := Value;
    Invalidate;
  end;
end;

function TCubxTextObject.GetChecked: Boolean;
begin
  Result := FChecked;
end;

procedure TCubxTextObject.SetChecked(Value: Boolean);
begin
  if Value <> FChecked then begin
    FChecked := Value;
    Invalidate;
  end;
end;

procedure TCubxTextObject.SetGlyphLayout(const Value: TCubxGlyphLayout);
begin
  if FGlyphLayout <> Value then begin
    FGlyphLayout := Value;
    Invalidate;
  end;
end;

function TCubxTextObject.IsImageIndexValid: Boolean;
var
  I: Integer;
  IL: TCustomImageList;
begin
  IL := FImages;
  I := FImageIndex;
  DoGetImageIndex(IL, I);
  Result := Assigned(IL) and (I > -1) and (I < IL.Count);
end;

function TCubxTextObject.IsImageIndexStored: Boolean;
begin
  Result := (ActionLink = nil) or
    not TCubxTextObjectActionLink(ActionLink).IsImageIndexLinked;
end;

procedure TCubxTextObject.ImageListChange(Sender: TObject);
begin
  if Sender = Images then begin
    { NOTE: the legacy design syncs the image index with the image-list
      image name here; LCL image lists have no name API, so the sync
      is dropped (see unit header). }
    Invalidate;
    AdjustBounds;
  end;
end;

procedure TCubxTextObject.SetImageIndex(const Value: TImageIndex);
begin
  if FImageIndex <> Value then begin
    FImageIndex := Value;
    { NOTE: the legacy design invalidates only when the image list supports
      image names; LCL image lists have no name API, so the port
      invalidates unconditionally. }
    Invalidate;
    AdjustBounds;
  end;
end;

procedure TCubxTextObject.SetImages(const Value: TCustomImageList);
begin
  if FImages <> nil then FImages.UnRegisterChanges(FImageChangeLink);
  FImages := Value;
  if FImages <> nil then begin
    FImages.RegisterChanges(FImageChangeLink);
    FImages.FreeNotification(Self);
  end;
  Invalidate;
  AdjustBounds;
end;

procedure TCubxTextObject.SetShowAccelChar(Value: Boolean);
begin
  if FShowAccelChar <> Value then begin
    FShowAccelChar := Value;
    AdjustBounds;
    Invalidate;
  end;
end;

procedure TCubxTextObject.SetWrapping(Value: TCubxTextWrapping);
begin
  if FWrapping <> Value then begin
    FWrapping := Value;
    AdjustBounds;
    Invalidate;
  end;
end;

procedure TCubxTextObject.UpdateTracking(ForceMouseLeave: Boolean = False);
var
  P: TPoint;
  IsInControl: Boolean;
begin
  if ForceMouseLeave then begin
    FMouseInControl := True;
    Perform(CM_MOUSELEAVE, 0, 0)
  end
  else
    if Enabled then begin
      GetCursorPos(P);
      IsInControl := FindDragTarget(P, True) = Self;

      { NOTE: quirk mirrored - the legacy design assigns the negated value
        here (an inversion in the legacy design itself). }
      if FMouseInControl <> IsInControl then begin
        FMouseInControl := not IsInControl;
        if FMouseInControl then
          Perform(CM_MOUSELEAVE, 0, 0)
        else
          Perform(CM_MOUSEENTER, 0, 0);
      end;
    end;
end;

procedure TCubxTextObject.CMEnabledChanged(var Message: TLMessage);
begin
  inherited;
  if not Enabled and FMouseInControl then begin
    FMouseInControl := False;
    DoMouseLeave;
    { NOTE: the legacy design performs WM_CANCELMODE here. LCL's
      TControl handles cancel mode under LM_CANCELMODE (releasing the
      capture control), but the internal Perform above is dispatched
      through TControl.WndProc, which matches the LM_ constants - the
      WM_ perform never reaches the handler, so it is inert; mirrored
      for parity. }
    Perform(WM_CANCELMODE, 0, 0);
  end
  else
    Invalidate;
end;

procedure TCubxTextObject.CMFontChanged(var Message: TLMessage);
begin
  { NOTE: the legacy design chains to the inherited handler; the LCL has
    no CM_FONTCHANGED handler on the ancestor chain (font changes are
    routed through the FontChanged virtual instead), so the chain is
    dropped. }
  Invalidate;
  AdjustBounds;
end;

procedure TCubxTextObject.CMHintShow(var Message: TCMHintShow);
var
  HintInfo: PHintInfo;
  WideHint, PrevWideHint: string;
  R, TextR: TRect;
  PaintDefault: Boolean;
  I: Integer;
begin
  { Get the short hint }
  I := Pos('|', Hint);
  if I = 0 then
    WideHint := Hint
  else
    WideHint := Copy(Hint, 1, I - 1);

  { Prepare the HintBitmap }
  CubxStockHintBitmap.Canvas.Font.Assign(Screen.HintFont);
  { NOTE: the legacy design scales through the toolbar's current PPI; the
    port asks the DPI helper for the control's DPI instead. }
  CubxStockHintBitmap.Canvas.Font.Height :=
    MulDiv(CubxStockHintBitmap.Canvas.Font.Height, CubxGetControlDPI(Self),
      Screen.PixelsPerInch);
  CubxStockHintBitmap.Canvas.Font.Color := clInfoText;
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
  CubxDrawXPTooltipBackground(Self, CubxStockHintBitmap.Canvas, R);

  { Draw the hint in the HintBitmap }
  PrevWideHint := WideHint;
  PaintDefault := True;
  DoDrawHint(CubxStockHintBitmap, WideHint, PaintDefault);
  if PaintDefault then begin
    { Prepare the HintInfo }
    { NOTE: FPC has no automatic pointer dereference; the fields are
      spelled HintInfo^.X. }
    HintInfo := Message.HintInfo;
    HintInfo^.HintStr := WideHint;
    HintInfo^.CursorRect := ClientRect;
    HintInfo^.HintWindowClass := CubxHintWindowClass;
    HintInfo^.HintData := CubxStockHintBitmap;
    HintInfo^.HideTimeout := 60000;

    { Adjust the bounds and repaint the background if it's needed }
    if WideHint <> PrevWideHint then begin
      TextR := Rect(0, 0, 1, 1);
      CubxDrawXPText(CubxStockHintBitmap.Canvas, WideHint, TextR,
        DT_NOPREFIX or DT_CALCRECT);
      CubxStockHintBitmap.SetSize(TextR.Right + 8, TextR.Bottom + 4);
      R := Rect(0, 0, CubxStockHintBitmap.Width, CubxStockHintBitmap.Height);
      CubxDrawXPTooltipBackground(Self, CubxStockHintBitmap.Canvas, R);
    end
    else
      R := Rect(0, 0, CubxStockHintBitmap.Width, CubxStockHintBitmap.Height);

    { Draw the hint }
    OffsetRect(TextR, ((R.Right - TextR.Right) div 2) - 2,
      (R.Bottom - TextR.Bottom) div 2);
    CubxDrawXPText(CubxStockHintBitmap.Canvas, WideHint, TextR,
      DT_NOPREFIX);
  end;
end;

procedure TCubxTextObject.CMMouseEnter(var Message: TLMessage);
begin
  inherited;
  if not FMouseInControl then begin
    FMouseInControl := True;
    DoMouseEnter;
  end;
end;

procedure TCubxTextObject.CMMouseLeave(var Message: TLMessage);
begin
  inherited;
  if FMouseInControl then begin
    FMouseInControl := False;
    DoMouseLeave;
  end;
end;

procedure TCubxTextObject.CMTextChanged(var Message: TLMessage);
begin
  inherited;
  Invalidate;
  AdjustBounds;
end;

procedure TCubxTextObject.WMEraseBkgnd(var Message: TLMEraseBkgnd);
begin
  { NOTE: the legacy design guards against the VCL styles painting into a
    memory DC (DoubleBuffered plus a wParam/lParam comparison); the
    LCL has no VCL styles and the LM_ record carries no such
    parameters, so only the DoubleBuffered part of the guard remains. }
  if not DoubleBuffered then begin
    if (Color = clNone) and Assigned(Parent) then
      CubxDrawParentBackground(Self, Message.DC, ClientRect)
    else
      Windows.FillRect(Message.DC, ClientRect,
        HBRUSH(Brush.Reference.Handle));
  end;

  Message.Result := 1;
end;

procedure TCubxTextObject.WMKillFocus(var Message: TLMKillFocus);
begin
  inherited;
  FPushed := False;
  Invalidate;
end;

procedure TCubxTextObject.WMSetFocus(var Message: TLMSetFocus);
begin
  inherited;
  Invalidate;
end;

procedure TCubxTextObject.WMSetCursor(var Message: TLMSetCursor);
begin
  { NOTE: the legacy design calls the inherited handler when the hand
    cursor condition is not met; no LCL ancestor handles LM_SETCURSOR,
    so the port leaves Result at 0, which lets the widgetset and
    Windows perform the default cursor processing. }
  if not (csDesigning in ComponentState) and (Message.CursorWnd = Handle) and
    (FLinkText <> '') and MouseInControl and (Screen.Cursor = crDefault) then
  begin
    { NOTE: the legacy design installs a hand cursor registered in the VCL
      cursor table (a custom cursor slot); the LCL has no such table,
      so the port loads the system hand cursor directly. }
    Windows.SetCursor(LoadCursor(0, IDC_HAND));
    Message.Result := 1;
  end
  else
    Message.Result := 0;
end;

procedure TCubxTextObject.WMSkinChange(var Message: TLMessage);
var
  R: TRect;
begin
  if HandleAllocated then begin
    R := ClientRect;
    Windows.InvalidateRect(Handle, @R, True);
  end;
end;

{ TCubxCustomLabel }

constructor TCubxCustomLabel.Create(AOwner: TComponent);
begin
  inherited;
  FUnderlineColor := clBtnShadow;
  TabStop := False;
end;

procedure TCubxCustomLabel.AdjustFont(AFont: TFont);
var
  State: TCubxSkinStatesType;
begin
  if (LinkText <> '') and MouseInControl then
    inherited
  else
    { NOTE: the legacy design's guard tests the VCL default font color
      (clWindowText); the LCL default is the clDefault sentinel, so
      the guard is extended to keep the legacy design's unset-color
      semantics for default-font controls. }
    if (AFont.Color = clWindowText) or (AFont.Color = clNone) or
      (AFont.Color = clDefault) then begin
      State := CubxSkinManager.CurrentSkin.GetState(Enabled, False,
        False, False);
      AFont.Color := CubxSkinManager.CurrentSkin.GetTextColor(Self,
        skncLabel, State);
    end;
end;

function TCubxCustomLabel.DoDrawItem(ACanvas: TCanvas; ARect: TRect;
  const PaintStage: TCubxPaintStage): Boolean;
var
  C: TColor;
begin
  Result := inherited DoDrawItem(ACanvas, ARect, PaintStage);
  if Result and (PaintStage = pstPrePaint) and FUnderline then begin
    C := ACanvas.Pen.Color;
    try
      ACanvas.Pen.Color := UnderlineColor;
      ACanvas.MoveTo(ARect.Left, ARect.Bottom - 1);
      ACanvas.LineTo(ARect.Right, ARect.Bottom - 1);
    finally
      ACanvas.Pen.Color := C;
    end;
  end;
end;

procedure TCubxCustomLabel.GetSize(out TotalR, TextR, GlyphR: TRect);
begin
  inherited GetSize(TotalR, TextR, GlyphR);
  if FUnderline then
    Inc(TotalR.Bottom, CubxPPIScale(1, CubxGetControlDPI(Self)));
end;

procedure TCubxCustomLabel.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if Operation = opRemove then
    if AComponent = FocusControl then SetFocusControl(nil);
end;

procedure TCubxCustomLabel.SetFocusControl(const Value: TWinControl);
begin
  if FFocusControl <> Value then begin
    FFocusControl := Value;
    if FFocusControl <> nil then FFocusControl.FreeNotification(Self);
  end;
end;

procedure TCubxCustomLabel.SetUnderline(const Value: Boolean);
begin
  if Value <> FUnderline then begin
    FUnderline := Value;
    Invalidate;
    AdjustBounds;
  end;
end;

procedure TCubxCustomLabel.SetUnderlineColor(const Value: TColor);
begin
  FUnderlineColor := Value;
  Invalidate;
end;

{ TCubxButtonControl }

constructor TCubxButtonControl.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle - [csDoubleClicks];
  FGroupIndex := 0;
end;

function TCubxButtonControl.CanFocus: Boolean;
var
  { NOTE: the legacy design walks the parent chain through a TWinControl-
    typed variable; the LCL types Parent as TControl, so the port walks
    it through TControl. }
  Control: TControl;
  Form: TCustomForm;
begin
  Result := False;
  Form := GetParentForm(Self);
  if (Form <> nil) and Form.Visible and Form.Enabled then begin
    Control := Self;
    while Control <> Form do
    begin
      if not (Control.Visible and Control.Enabled) then Exit;
      Control := Control.Parent;
    end;
    Result := True;
  end;
end;

function TCubxButtonControl.CanUpdateExclusive: Boolean;
begin
  Result := FGroupIndex <> 0;
end;

procedure TCubxButtonControl.UpdateExclusive;
var
  Msg: TLMessage;
begin
  { NOTE: the legacy design types Parent as TWinControl and broadcasts
    directly; the LCL types Parent as TControl, so the port guards on
    TWinControl and casts. The LCL Broadcast is public and takes an
    untyped message record. }
  if (Parent is TWinControl) and CanUpdateExclusive then begin
    Msg.Msg := CM_CUBXGROUPINDEXUPDATE;
    Msg.WParam := WPARAM(FGroupIndex);
    Msg.LParam := LPARAM(Self);
    Msg.Result := 0;
    TWinControl(Parent).Broadcast(Msg);
  end;
end;

procedure TCubxButtonControl.SetGroupIndex(const Value: Integer);
begin
  if FGroupIndex <> Value then begin
    FGroupIndex := Value;
    UpdateExclusive;
  end;
end;

procedure TCubxButtonControl.SetAllowAllUp(const Value: Boolean);
begin
  if FAllowAllUp <> Value then begin
    FAllowAllUp := Value;
    UpdateExclusive;
  end;
end;

procedure TCubxButtonControl.SetChecked(Value: Boolean);
begin
  inherited;
  if Value then UpdateExclusive;
end;

procedure TCubxButtonControl.CMGroupIndexUpdate(var Message: TLMessage);
var
  Sender: TComponent;
  SenderButton: TCubxButtonControl;
begin
  if Message.WParam = WPARAM(FGroupIndex) then begin
    Sender := TComponent(Message.LParam);
    if (Sender <> Self) and (Sender is TCubxButtonControl) and
      (Sender.ClassType = Self.ClassType) then begin
      SenderButton := Sender as TCubxButtonControl;
      FAllowAllUp := SenderButton.AllowAllUp;
      if SenderButton.Checked and Checked then
        Checked := False;
    end;
  end;
end;

{ TCubxCustomCheckButton }

function TCubxCustomCheckButton.GetGlyphSize: TSize;
begin
  Result := inherited GetGlyphSize;
  if (Result.cx = 0) or (Result.cy = 0) then begin
    Result.cx := CubxPPIScale(13, CubxGetControlDPI(Self));
    Result.cy := CubxPPIScale(13, CubxGetControlDPI(Self));
  end;
end;

procedure TCubxCustomCheckButton.GetSize(out TotalR, TextR, GlyphR: TRect);
begin
  inherited GetSize(TotalR, TextR, GlyphR);
  // Inc TotalR for the FocusRect
  if Autosize then begin
    Inc(TotalR.Right, CubxPPIScale(1, CubxGetControlDPI(Self)));
    Inc(TotalR.Bottom, CubxPPIScale(2, CubxGetControlDPI(Self)));
  end;
end;

procedure TCubxCustomCheckButton.Toggle;
begin
  // Toggle the check state
end;

{ TCubxCustomCheckBox }

constructor TCubxCustomCheckBox.Create(AOwner: TComponent);
begin
  inherited;
  FAllowGrayed := False;
  FState := cbUnchecked;
  SpaceAsClick := True;
end;

procedure TCubxCustomCheckBox.DoInternalGlyphDraw(ACanvas: TCanvas;
  AGlyphRect: TRect);
begin
  if IsImageIndexValid then
    inherited
  else
    CubxDrawXPCheckBoxGlyph(Self, ACanvas, AGlyphRect, Enabled, State,
      MouseInControl, Pushed, CubxGetControlDPI(Self));
end;

procedure TCubxCustomCheckBox.AdjustFont(AFont: TFont);
var
  SknState: TCubxSkinStatesType;
begin
  { NOTE: the legacy design holds the state in a local named State; FPC
    rejects a local variable duplicating the class's State property,
    so the port uses the unit's SknState spelling (cf. the glyph
    painter). }
  if (LinkText <> '') and MouseInControl then
    inherited
  else
    { NOTE: the legacy design's guard tests the VCL default font color
      (clWindowText); the LCL default is the clDefault sentinel, so
      the guard is extended to keep the legacy design's unset-color
      semantics for default-font controls. }
    if (AFont.Color = clWindowText) or (AFont.Color = clNone) or
      (AFont.Color = clDefault) then begin
      SknState := CubxSkinManager.CurrentSkin.GetState(Enabled, Pushed,
        MouseInControl, Checked);
      AFont.Color := CubxSkinManager.CurrentSkin.GetTextColor(Self,
        skncCheckBox, SknState);
    end;
end;

procedure TCubxCustomCheckBox.Click;
begin
  if StateChanged then
    inherited
  else
    Toggle; // Toggle calls OnClick
end;

function TCubxCustomCheckBox.GetChecked: Boolean;
begin
  Result := FState = cbChecked;
end;

function TCubxCustomCheckBox.GetGlyphSize: TSize;
begin
  { NOTE: the legacy design queries the themed element size only under the
    Delphi-style skin backend; that backend drops, so the plain path
    runs unconditionally. }
  Result := inherited GetGlyphSize;
end;

procedure TCubxCustomCheckBox.SetChecked(Value: Boolean);
begin
  if (Checked <> Value) or (FState = cbGrayed) then begin
    inherited;
    if Value then SetState(cbChecked)
    else SetState(cbUnchecked);
  end;
end;

procedure TCubxCustomCheckBox.SetState(const Value: TCheckBoxState);
begin
  if (FState <> Value) then begin
    FState := Value;

    // When State is changed OnClick must be fired
    StateChanged := True;
    try
      Click;
    finally
      StateChanged := False;
    end;
  end;
end;

procedure TCubxCustomCheckBox.Toggle;
begin
  case State of
    cbUnchecked:
      if AllowGrayed then SetState(cbGrayed)
      else SetState(cbChecked);
    cbChecked: SetState(cbUnchecked);
    cbGrayed: SetState(cbChecked);
  end;
end;

{ TCubxCustomRadioButton }

constructor TCubxCustomRadioButton.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csDoubleClicks];
  TabStop := False;
end;

procedure TCubxCustomRadioButton.DoInternalGlyphDraw(ACanvas: TCanvas;
  AGlyphRect: TRect);
begin
  if IsImageIndexValid then
    inherited
  else
    CubxDrawXPRadioButtonGlyph(Self, ACanvas, AGlyphRect, Enabled,
      Checked, MouseInControl, Pushed, CubxGetControlDPI(Self));
end;

function TCubxCustomRadioButton.GetGlyphSize: TSize;
begin
  { NOTE: the legacy design queries the themed element size only under the
    Delphi-style skin backend; that backend drops, so the plain path
    runs unconditionally. }
  Result := inherited GetGlyphSize;
end;

procedure TCubxCustomRadioButton.AdjustFont(AFont: TFont);
var
  State: TCubxSkinStatesType;
begin
  if (LinkText <> '') and MouseInControl then
    inherited
  else
    { NOTE: the legacy design's guard tests the VCL default font color
      (clWindowText); the LCL default is the clDefault sentinel, so
      the guard is extended to keep the legacy design's unset-color
      semantics for default-font controls. }
    if (AFont.Color = clWindowText) or (AFont.Color = clNone) or
      (AFont.Color = clDefault) then begin
      State := CubxSkinManager.CurrentSkin.GetState(Enabled, Pushed,
        MouseInControl, Checked);
      AFont.Color := CubxSkinManager.CurrentSkin.GetTextColor(Self,
        skncRadioButton, State);
    end;
end;

function TCubxCustomRadioButton.CanUpdateExclusive: Boolean;
begin
  // Special case on RadioButtons, UpdateExclusive on all
  // the radiobuttons regardless of the GroupIndex
  Result := True;
end;

procedure TCubxCustomRadioButton.Click;
begin
  if StateChanged then
    inherited
  else
    if not Checked then Toggle; // Toggle calls OnClick
end;

procedure TCubxCustomRadioButton.SetChecked(Value: Boolean);
var
  WasChecked: Boolean;
begin
  WasChecked := Checked;
  inherited;
  TabStop := Value;
  // When Checked is true OnClick must be fired
  if not WasChecked and Value then begin
    StateChanged := True;
    try
      Click;
    finally
      StateChanged := False;
    end;
  end;
end;

procedure TCubxCustomRadioButton.Toggle;
begin
  if not Checked then Checked := True;
end;

{ TCubxRadioGroupButton }

type
  TCubxRadioGroupButton = class(TCubxRadioButton)
  public
    constructor InternalCreate(RadioGroup: TCubxCustomRadioGroup);
    destructor Destroy; override;
  end;

constructor TCubxRadioGroupButton.InternalCreate(
  RadioGroup: TCubxCustomRadioGroup);
begin
  inherited Create(RadioGroup);
  RadioGroup.FButtons.Add(Self);
  Parent := RadioGroup;
  AutoSize := False;
  Visible := False;
  Enabled := RadioGroup.Enabled;
  ParentShowHint := False;
  TabStop := False;
  OnClick := @RadioGroup.ButtonClick;
end;

destructor TCubxRadioGroupButton.Destroy;
begin
  TCubxCustomRadioGroup(Owner).FButtons.Remove(Self);
  inherited Destroy;
end;

{ TCubxCustomRadioGroup }

constructor TCubxCustomRadioGroup.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [csAcceptsControls];
  FButtons := TList.Create;
  FItems := TStringList.Create;
  TStringList(FItems).OnChange := @ItemsChange;
  FItemIndex := -1;
  FColumns := 1;
end;

destructor TCubxCustomRadioGroup.Destroy;
begin
  SetButtonCount(0);
  TStringList(FItems).OnChange := nil;
  FItems.Free;
  FButtons.Free;
  inherited Destroy;
end;

procedure TCubxCustomRadioGroup.FlipChildren(AllLevels: Boolean);
begin
  { The radio buttons are flipped using BiDiMode }
end;

procedure TCubxCustomRadioGroup.ArrangeButtons;
var
  ButtonsPerCol, ButtonWidth, ButtonHeight, TopMargin, I: Integer;
  DC: HDC;
  SaveFont: HFont;
  { NOTE: the legacy design declares TTextMetric; LCLType re-declares that
    name as its own record (shadowing the Windows unit's), and the Win32
    GetTextMetrics requires the Windows record exactly, so the port
    qualifies the type. }
  Metrics: Windows.TEXTMETRICA;
  DeferHandle: THandle;
  ALeft: Integer;
begin
  if (FButtons.Count <> 0) and not FReading then
  begin
    DC := GetDC(0);
    SaveFont := SelectObject(DC, Font.Handle);
    GetTextMetrics(DC, Metrics);
    SelectObject(DC, SaveFont);
    ReleaseDC(0, DC);
    ButtonsPerCol := (FButtons.Count + FColumns - 1) div FColumns;
    ButtonWidth := (Width - 10) div FColumns;
    I := Height - Metrics.tmHeight - 5;
    ButtonHeight := I div ButtonsPerCol;
    TopMargin := Metrics.tmHeight + 1 + (I mod ButtonsPerCol) div 2;
    DeferHandle := BeginDeferWindowPos(FButtons.Count);
    try
      for I := 0 to FButtons.Count - 1 do
        with TCubxRadioGroupButton(FButtons[I]) do
        begin
          BiDiMode := Self.BiDiMode;
          ALeft := (I div ButtonsPerCol) * ButtonWidth + 8;
          if UseRightToLeftAlignment then
            ALeft := Self.ClientWidth - ALeft - ButtonWidth;
          DeferHandle := DeferWindowPos(DeferHandle, Handle, 0,
            ALeft,
            (I mod ButtonsPerCol) * ButtonHeight + TopMargin,
            ButtonWidth, ButtonHeight,
            SWP_NOZORDER or SWP_NOACTIVATE);
          Visible := True;
        end;
    finally
      EndDeferWindowPos(DeferHandle);
    end;
  end;
end;

procedure TCubxCustomRadioGroup.ButtonClick(Sender: TObject);
begin
  if not FUpdating then begin
    FItemIndex := FButtons.IndexOf(Sender);
    { NOTE: the legacy design calls the VCL TControl.Changed helper (which
      sends CM_CHANGED); the LCL has no such method, so the port
      performs the message directly. }
    Perform(CM_CHANGED, 0, 0);
    Click;
  end;
end;

procedure TCubxCustomRadioGroup.ItemsChange(Sender: TObject);
begin
  if not FReading then begin
    if FItemIndex >= FItems.Count then FItemIndex := FItems.Count - 1;
    UpdateButtons;
  end;
end;

procedure TCubxCustomRadioGroup.Loaded;
begin
  inherited Loaded;
  ArrangeButtons;
end;

procedure TCubxCustomRadioGroup.ReadState(Reader: TReader);
begin
  FReading := True;
  try
    inherited ReadState(Reader);
  finally
    FReading := False;
  end;
  UpdateButtons;
end;

procedure TCubxCustomRadioGroup.SetButtonCount(Value: Integer);
begin
  while FButtons.Count < Value do
    TCubxRadioGroupButton.InternalCreate(Self);
  while FButtons.Count > Value do
    TCubxRadioGroupButton(FButtons.Last).Free;
end;

procedure TCubxCustomRadioGroup.SetColumns(Value: Integer);
begin
  if Value < 1 then Value := 1;
  if Value > 16 then Value := 16;
  if FColumns <> Value then begin
    FColumns := Value;
    ArrangeButtons;
    Invalidate;
  end;
end;

procedure TCubxCustomRadioGroup.SetFocus;
begin
  inherited;
  if Enabled and (FItemIndex > -1) then
    GetButtons(FItemIndex).SetFocus;
end;

procedure TCubxCustomRadioGroup.SetItemIndex(Value: Integer);
begin
  if FReading then
    FItemIndex := Value
  else begin
    if Value < -1 then Value := -1;
    if Value >= FButtons.Count then Value := FButtons.Count - 1;
    if FItemIndex <> Value then
    begin
      if FItemIndex >= 0 then
        GetButtons(FItemIndex).Checked := False;
      FItemIndex := Value;
      if FItemIndex >= 0 then
        GetButtons(FItemIndex).Checked := True;
    end;
  end;
end;

procedure TCubxCustomRadioGroup.SetItems(Value: TStrings);
begin
  FItems.Assign(Value);
end;

procedure TCubxCustomRadioGroup.UpdateButtons;
var
  I: Integer;
begin
  SetButtonCount(FItems.Count);
  for I := 0 to FButtons.Count - 1 do
    Buttons[I].Caption := FItems[I];
  if FItemIndex >= 0 then begin
    FUpdating := True;
    try
      GetButtons(FItemIndex).Checked := True;
    finally
      FUpdating := False;
    end;
  end;
  ArrangeButtons;
  Invalidate;
end;

procedure TCubxCustomRadioGroup.CMEnabledChanged(var Message: TLMessage);
var
  I: Integer;
begin
  inherited;
  for I := 0 to FButtons.Count - 1 do
    GetButtons(I).Enabled := Enabled;
end;

procedure TCubxCustomRadioGroup.CMFontChanged(var Message: TLMessage);
begin
  { The inherited chain reaches the container handler, which
    invalidates the background (mirroring the legacy design chain). }
  inherited;
  ArrangeButtons;
end;

procedure TCubxCustomRadioGroup.WMSize(var Message: TLMSize);
begin
  inherited;
  ArrangeButtons;
end;

procedure TCubxCustomRadioGroup.GetChildren(Proc: TGetChildProc;
  Root: TComponent);
begin
  // Do nothing
end;

function TCubxCustomRadioGroup.GetButtons(Index: Integer): TCubxRadioButton;
begin
  Result := TCubxRadioButton(FButtons[Index]);
end;

{ TCubxCustomButton }

constructor TCubxCustomButton.Create(AOwner: TComponent);
begin
  inherited;

  FBitmapTransparent := True;
  FBitmap := TBitmap.Create;
  FBitmap.OnChange := @BitmapChanged;

  FPopupControl := Self;
  FDropDownArrow := True;
  Alignment := taCenter;
  Autosize := False;
  SpaceAsClick := True;
  Width := 75;
  Height := 25;
end;

destructor TCubxCustomButton.Destroy;
begin
  StopRepeat;
  FBitmap.Free;
  inherited;
end;

procedure TCubxCustomButton.CreateWnd;
begin
  inherited;
  FActive := FDefault;
end;

procedure TCubxCustomButton.AdjustFont(AFont: TFont);
var
  State: TCubxSkinStatesType;
begin
  if (LinkText <> '') and MouseInControl then
    inherited
  else
    { NOTE: the legacy design's guard tests the VCL default font color
      (clWindowText); the LCL default is the clDefault sentinel, so
      the guard is extended to keep the legacy design's unset-color
      semantics for default-font controls. }
    if (AFont.Color = clWindowText) or (AFont.Color = clNone) or
      (AFont.Color = clDefault) then begin
      State := CubxSkinManager.CurrentSkin.GetState(Enabled, Pushed,
        MouseInControl or GetFocused, Checked);
      AFont.Color := CubxSkinManager.CurrentSkin.GetTextColor(Self,
        skncButton, State);
    end;
end;

procedure TCubxCustomButton.BitmapChanged(Sender: TObject);
begin
  Invalidate;
end;

function TCubxCustomButton.BitmapValid: Boolean;
begin
  Result := (Bitmap <> nil) and (not Bitmap.Empty) and
    (Bitmap.Height mod CubxStatesCount = 0);
end;

procedure TCubxCustomButton.Click;
var
  P: TPoint;
  Form: TCustomForm;
  M: TPopupMenu;
  SkinPopup: ICubxPopupMenu;

  procedure RemoveClicks;
  var
    RepostList: TList;
    Repost: Boolean;
    I: Integer;
    { NOTE: the legacy design declares TMsg; LCLType re-declares that name
      as its own record (shadowing the Windows unit's), and the Win32
      message-pump functions require the Windows record exactly, so the
      port uses the Windows MSG. The bare MSG type cannot be paired
      with a variable named Msg (FPC is case-insensitive, so the
      identifiers collide); the qualified Windows.MSG avoids both
      traps, and the repost buffer uses Windows.PMSG. }
    Msg: Windows.MSG;
    P: TPoint;
  begin
    RepostList := TList.Create;
    try
      while PeekMessage(Msg, 0, WM_LBUTTONDOWN, WM_MBUTTONDBLCLK,
        PM_REMOVE) do
        with Msg do
        begin
          Repost := True;
          case Message of
            WM_QUIT:
              begin
                { Throw back any WM_QUIT messages }
                PostQuitMessage(wParam);
                Break;
              end;
            WM_LBUTTONDOWN, WM_LBUTTONDBLCLK,
            WM_RBUTTONDOWN, WM_RBUTTONDBLCLK,
            WM_MBUTTONDOWN, WM_MBUTTONDBLCLK:
              begin
                {$IFDEF CPUX64}
                P := SmallPointToPoint(TSmallPoint(Int64Rec(lParam).Lo));
                {$ELSE}
                P := SmallPointToPoint(TSmallPoint(lParam));
                {$ENDIF}
                Windows.ClientToScreen(hwnd, P);
                if FindDragTarget(P, True) = Self then Repost := False;
              end;
          end;
          if Repost then
          begin
            RepostList.Add(AllocMem(SizeOf(Windows.MSG)));
            Windows.PMSG(RepostList.Last)^ := Msg;
          end;
        end;

      for I := 0 to RepostList.Count - 1 do
      begin
        with Windows.PMSG(RepostList[I])^ do
          PostMessage(hwnd, message, wParam, lParam);
        FreeMem(RepostList[I]);
      end;
    finally
      RepostList.Free;
    end;
  end;

begin
  if not FRepeating then begin
    M := GetInternalDropDownMenu;
    if Assigned(M) then begin
      FDropDownMenuVisible := True;
      try
        UpdateTracking(True);
        MouseCapture := False;
        M.PopupComponent := Self;
        { NOTE: the legacy design queries the interface through the VCL
          GetInterface helper; the port uses the FPC Supports
          equivalent. }
        if Supports(M, ICubxPopupMenu, SkinPopup) then begin
          if not SkinPopup.InternalPopup(0, 0, False, FPopupControl) then
            FDropDownMenuVisible := False;
        end
        else begin
          P := Point(0, Height);
          { NOTE: the legacy design calls the one-argument VCL ClientToScreen
            helper; the FPC counterpart takes the control handle, so the
            port spells it out. }
          Windows.ClientToScreen(Handle, P);
          { NOTE: the legacy design calls M.Popup (the VCL spelling); the LCL
            method is PopUp. }
          M.PopUp(P.X, P.Y);
          FDropDownMenuVisible := False;
        end;
      finally
        Invalidate;
        RemoveClicks;
      end;
      Exit; // don't call the Click handler if the DropDownMenu is shown
    end;

    Form := GetParentForm(Self);
    if Assigned(Form) then Form.ModalResult := FModalResult;
  end;

  inherited;
end;

function TCubxCustomButton.DoDrawDropDownArrow(ACanvas: TCanvas;
  ARect: TRect): Boolean;
var
  R: TRect;
  P: TPoint;
begin
  Result := True;
  if FDropDownArrow and Assigned(FDropDownMenu) then begin
    R := ARect;
    R.Left := R.Right - GetTextMargins.Right;

    P.X := (R.Left + R.Right) div 2 -
      CubxPPIScale(1, CubxGetControlDPI(Self));
    P.Y := (R.Top + R.Bottom) div 2 -
      CubxPPIScale(1, CubxGetControlDPI(Self));
    CubxDrawArrow(ACanvas, P.X, P.Y, ACanvas.Font.Color, True, False,
      CubxPPIScale(3, CubxGetControlDPI(Self)));
  end;
end;

function TCubxCustomButton.DoDrawItem(ACanvas: TCanvas; ARect: TRect;
  const PaintStage: TCubxPaintStage): Boolean;
var
  B: TBitmap;
  State: TCubxSkinStatesType;
  Defaulted: Boolean;
begin
  Result := inherited DoDrawItem(ACanvas, ARect, PaintStage);

  if Result and (PaintStage = pstPrePaint) then
    // When Flat is true draw the button only when it's needed
    if not Flat or (MouseInControl or Focused or FPushed or Checked) then begin
      if BitmapValid then begin
        B := TBitmap.Create;
        try
          B.SetSize(ARect.Right - ARect.Left, ARect.Bottom - ARect.Top);
          SetStretchBltMode(B.Canvas.Handle, COLORONCOLOR);
          B.Canvas.CopyRect(ARect, Bitmap.Canvas, GetSkinStateRect);
          if FBitmapTransparent then
            B.Transparent := True;
          ACanvas.Draw(0, 0, B);
        finally
          B.Free;
        end;
      end
      else begin
        if Flat and FToolbarStyle then begin
          State := CubxSkinManager.CurrentSkin.GetState(Enabled, Pushed,
            MouseInControl, Checked);
          CubxDrawXPToolbarButton(Self, ACanvas, ARect, State, cpNone,
            CubxGetControlDPI(Self));
        end
        else begin
          if CubxSkinManager.GetSkinType(Self) = sknSkin then
            Defaulted := False
          else
            Defaulted := FActive;
          CubxDrawXPButton(Self, ACanvas, ARect, Enabled, Pushed,
            MouseInControl, Checked, False, Defaulted,
            CubxGetControlDPI(Self));
        end;
      end;
    end;

  // Draw the button arrow
  if Result and (PaintStage = pstPostPaint) then
    DoDrawDropDownArrow(ACanvas, ARect);
end;

function TCubxCustomButton.GetFocused: Boolean;
begin
  Result := Focused and (IsDroppedDown or (inherited GetFocused));
end;

function TCubxCustomButton.GetFocusRect(R, TextR, GlyphR: TRect): TRect;
begin
  Result := R;
  if CubxSkinManager.GetSkinType(Self) = sknNone then
    InflateRect(Result, -4, -4)
  else
    InflateRect(Result, -3, -3);
end;

function TCubxCustomButton.GetInternalDropDownMenu: TPopupMenu;
begin
  Result := FDropDownMenu;
end;

function TCubxCustomButton.GetPushed: Boolean;
begin
  Result := IsDroppedDown or (inherited GetPushed);
end;

function TCubxCustomButton.GetTextMargins: TRect;
const
  ArrowWidth = 5;
begin
  Result := Rect(CubxPPIScale(8, CubxGetControlDPI(Self)),
    CubxPPIScale(2, CubxGetControlDPI(Self)),
    CubxPPIScale(8, CubxGetControlDPI(Self)),
    CubxPPIScale(2, CubxGetControlDPI(Self)));
  if FDropDownArrow and Assigned(FDropDownMenu) then
    Inc(Result.Right,
      CubxPPIScale(ArrowWidth + 4, CubxGetControlDPI(Self)));
end;

function TCubxCustomButton.IsDroppedDown: Boolean;
begin
  Result := FDropDownMenuVisible;
end;

function TCubxCustomButton.GetSkinStateRect: TRect;
var
  W, H: Integer;
begin
  // Finds the skin rect based on the button state
  Result := Rect(0, 0, 0, 0);

  if BitmapValid then begin
    W := Bitmap.Width;
    H := Bitmap.Height div CubxStatesCount; // 4 states
    if not Enabled then
      Result := Bounds(0, H * 3, W, H)  // 4th state (disabled)
    else begin
      if Checked or Pushed then
        Result := Bounds(0, H * 2, W, H)  // 3rd state (down)
      else
        if MouseInControl then
          Result := Bounds(0, H * 1, W, H)  // 2nd state (hottrack)
        else
          Result := Bounds(0, H * 0, W, H); // 1st state (up)
    end;
  end;
end;

procedure TCubxCustomButton.MouseDown(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if Enabled and (Button = mbLeft) then begin
    if Repeating then begin
      Click;
      ControlState := ControlState - [csClicked];
      if not Assigned(FRepeatTimer) then
        FRepeatTimer := TTimer.Create(Self);
      FRepeatTimer.Interval := CubxInitRepeatPause;
      FRepeatTimer.OnTimer := @RepeatTimerHandler;
      FRepeatTimer.Enabled := True;
    end;
  end;
end;

procedure TCubxCustomButton.MouseUp(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if Button = mbLeft then StopRepeat;
end;

procedure TCubxCustomButton.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if Operation = opRemove then
    if AComponent = DropDownMenu then DropDownMenu := nil;
end;

procedure TCubxCustomButton.RepeatTimerHandler(Sender: TObject);
begin
  FRepeatTimer.Interval := CubxRepeatPause;
  if Repeating then begin
    if Pushed then
      Click;
  end
  else
    StopRepeat;
end;

procedure TCubxCustomButton.StopRepeat;
begin
  if Assigned(FRepeatTimer) then begin
    FRepeatTimer.Free;
    FRepeatTimer := nil;
  end;
end;

procedure TCubxCustomButton.SetBitmap(const Value: TBitmap);
begin
  FBitmap.Assign(Value);
  Invalidate;
end;

procedure TCubxCustomButton.SetDefault(const Value: Boolean);
var
  Form: TCustomForm;
begin
  FDefault := Value;
  if HandleAllocated then begin
    Form := GetParentForm(Self);
    if Assigned(Form) then begin
      { NOTE: the legacy design performs CM_FOCUSCHANGED on the form so the
        default highlight follows the keyboard focus; the LCL never
        dispatches that message (see unit header), so the perform is
        inert and kept for parity. }
      Form.Perform(CM_FOCUSCHANGED, 0, LPARAM(Form.ActiveControl));
    end;
  end;
end;

procedure TCubxCustomButton.SetDropDownArrow(const Value: Boolean);
begin
  if FDropDownArrow <> Value then begin
    FDropDownArrow := Value;
    Invalidate;
  end;
end;

procedure TCubxCustomButton.SetDropdownMenu(Value: TPopupMenu);
begin
  if FDropDownMenu <> Value then begin
    if Assigned(FDropDownMenu) then RemoveFreeNotification(FDropDownMenu);
    FDropDownMenu := Value;
    if Assigned(FDropDownMenu) then FreeNotification(FDropDownMenu);
    Invalidate;
  end;
end;

procedure TCubxCustomButton.SetFlat(const Value: Boolean);
begin
  if FFlat <> Value then begin
    FFlat := Value;
    Invalidate;
  end;
end;

procedure TCubxCustomButton.CMPopupClose(var Message: TLMessage);
begin
  { NOTE: the legacy design chains to an inherited handler; no ported
    ancestor declares this message, so the chain is dropped. }
  FDropDownMenuVisible := False;
  Invalidate;
end;

procedure TCubxCustomButton.WMCancelMode(var Message: TLMessage);
begin
  inherited;
  StopRepeat;
  UpdateTracking(True);
end;

{ TCubxCustomSpeedButton }

constructor TCubxCustomSpeedButton.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle - [csSetCaption];
  SetBounds(0, 0, 23, 22);
  ToolbarStyle := True;
end;

function TCubxCustomSpeedButton.CanFocus: Boolean;
begin
  Result := False;
end;

procedure TCubxCustomSpeedButton.Click;
begin
  if FGroupIndex <> 0 then
    if AllowAllUp then
      Checked := not Checked
    else
      Checked := True;
  inherited
end;

{ TCubxCustomProgressBar }

constructor TCubxCustomProgressBar.Create(AOwner: TComponent);
begin
  inherited;
  FMax := 100;
  FMin := 0;
  FPosition := 0;
  FProgressVisible := True;
  FCaptionGlow := gldAll;
  FCaptionType := pctPercentage;

  Alignment := taCenter;
  Autosize := False;
  Width := 150;
  Height := 17;
  Font.Style := Font.Style + [fsBold];
  TabStop := False;
end;

procedure TCubxCustomProgressBar.AdjustFont(AFont: TFont);
var
  State: TCubxSkinStatesType;
begin
  if (LinkText <> '') and MouseInControl then
    inherited
  else
    { NOTE: the legacy design's guard tests the VCL default font color
      (clWindowText); the LCL default is the clDefault sentinel, so
      the guard is extended to keep the legacy design's unset-color
      semantics for default-font controls. }
    if (AFont.Color = clWindowText) or (AFont.Color = clNone) or
      (AFont.Color = clDefault) then begin
      State := CubxSkinManager.CurrentSkin.GetState(Enabled, Pushed,
        MouseInControl, Checked);
      AFont.Color := CubxSkinManager.CurrentSkin.GetTextColor(Self,
        skncProgressBar, State);
    end;
end;

function TCubxCustomProgressBar.DoDrawItem(ACanvas: TCanvas; ARect: TRect;
  const PaintStage: TCubxPaintStage): Boolean;
var
  I: Integer;
begin
  Result := inherited DoDrawItem(ACanvas, ARect, PaintStage);
  if Result and (PaintStage = pstPrePaint) then begin
    I := CubxDrawXPProgressBar(Self, ACanvas, ARect, FVertical, FSmooth,
      FProgressVisible, FMin, FMax, FPosition, CubxGetControlDPI(Self));
    { NOTE: pctDefault intentionally has no branch (mirrored): the
      caption is left as the user set it. }
    case FCaptionType of
      pctNone: Caption := '';
      pctPercentage: Caption := IntToStr(I) + '%';
      pctProgress: Caption := IntToStr(FPosition);
    end;
  end;
end;

procedure TCubxCustomProgressBar.DoProgressChange;
begin
  if Assigned(FOnProgressChange) then
    FOnProgressChange(Self, Position);
end;

function TCubxCustomProgressBar.GetTextMargins: TRect;
begin
  Result := Rect(CubxPPIScale(8, CubxGetControlDPI(Self)),
    CubxPPIScale(2, CubxGetControlDPI(Self)),
    CubxPPIScale(8, CubxGetControlDPI(Self)),
    CubxPPIScale(2, CubxGetControlDPI(Self)));
end;

procedure TCubxCustomProgressBar.SetCaptionType(
  const Value: TCubxProgressCaption);
begin
  if FCaptionType <> Value then begin
    FCaptionType := Value;
    if Value <> pctDefault then Caption := '';
    Invalidate;
  end;
end;

procedure TCubxCustomProgressBar.SetMax(const Value: integer);
begin
  if FMax <> Value then begin
    FMax := Value;
    Invalidate;
  end;
end;

procedure TCubxCustomProgressBar.SetMin(const Value: integer);
begin
  if FMin <> Value then begin
    FMin := Value;
    Invalidate;
  end;
end;

procedure TCubxCustomProgressBar.SetPosition(Value: integer);
begin
  if Value > FMax then Value := FMax
  else if Value < FMin then Value := FMin;
  if FPosition <> Value then begin
    FPosition := Value;
    Invalidate;
    DoProgressChange;
  end;
end;

procedure TCubxCustomProgressBar.SetProgressVisible(const Value: Boolean);
begin
  if FProgressVisible <> Value then begin
    FProgressVisible := Value;
    Invalidate;
  end;
end;

procedure TCubxCustomProgressBar.SetSmooth(const Value: Boolean);
begin
  if FSmooth <> Value then begin
    FSmooth := Value;
    Invalidate;
  end;
end;

procedure TCubxCustomProgressBar.SetVertical(const Value: Boolean);
begin
  if FVertical <> Value then begin
    FVertical := Value;
    if FVertical then
      FCaptionRoatationAngle := tra90
    else
      FCaptionRoatationAngle := tra0;
    if Width > Height then
      SetBounds(Left, Top, Height, Width);
    Invalidate;
  end;
end;

procedure TCubxCustomProgressBar.StepIt(Delta: Integer = 1);
begin
  SetPosition(FPosition + Delta);
end;

{ TCubxTrackBar }

constructor TCubxTrackBar.Create(AOwner: TComponent);
begin
  inherited;
  FTickMarks := tmxBottomRight;
  { NOTE: the legacy design caches the TBS_ENABLESELRANGE window style it
    sees in CreateParams. LCL's trackbar has no CreateParams override -
    the widgetset applies the TBS_* bits through ApplyChanges after the
    window is created - so the port mirrors the ShowSelRange property
    the widgetset maps onto that style bit. }
  FCanDrawChannelSelection := ShowSelRange;
  CubxSkinManager.AddSkinNotification(Self);
end;

destructor TCubxTrackBar.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  inherited;
end;

function TCubxTrackBar.ChannelRect: TRect;
var
  R: TRect;
begin
  // TBM_GETCHANNELRECT always returns the horizontal channel rect,
  // even when the Orientation is vertical.
  SendMessage(Handle, TBM_GETCHANNELRECT, 0, LPARAM(@Result));
  if Orientation = trVertical then begin
    R := Result;
    Result := Rect(R.Top, R.Left, R.Bottom, R.Right);
  end;
end;

function TCubxTrackBar.DoDrawChannel(ACanvas: TCanvas; ARect: TRect;
  const PaintStage: TCubxPaintStage): Boolean;
begin
  Result := True;
  if Assigned(FOnDrawChannel) then
    FOnDrawChannel(Self, ACanvas, ARect, PaintStage, Result);
end;

function TCubxTrackBar.DoDrawChannelTicks(ACanvas: TCanvas;
  X, Y: Integer): Boolean;
begin
  Result := True;
  if Assigned(FOnDrawChannelTicks) then
    FOnDrawChannelTicks(Self, ACanvas, X, Y, Result);
end;

function TCubxTrackBar.DoDrawThumb(ACanvas: TCanvas; ARect: TRect;
  const PaintStage: TCubxPaintStage): Boolean;
begin
  Result := True;
  if Assigned(FOnDrawThumb) then
    FOnDrawThumb(Self, ACanvas, ARect, PaintStage, Result);
end;

procedure TCubxTrackBar.DrawTicks(ACanvas: TCanvas);
var
  PosArray: array of Integer;
  I, Count, Y, iStart, iEnd: Integer;
  ChannelR, ThumbR: TRect;
  FirstTickSize, TickSize, TickDelta: Integer;
  LastPenColor: TColor;
begin
  if TickStyle = tsNone then Exit;

  // Returns the position of the ticks on the client area
  // Check if Max - Min > 2 to see if the ticks array is valid.
  Count := Max - Min;
  if Count < 2 then
    Count := 2
  else
    Count := Count + 1;
  SetLength(PosArray, Count);

  // Fill the array, the first and last ticks are not included in the
  // ticks array (their positions are the channel ends). First the
  // middle ticks are read:
  //  0 1 2 3 4 5 6 7 8 9    // Tick positions seen on the trackbar.
  //    1 2 3 4 5 6 7 8      // Tick positions whose position can be
  //                         // identified.
  //    0 1 2 3 4 5 6 7      // Index numbers for the identifiable
  //                         // positions.
  if Count >= 2 then begin
    iStart := 1;
    iEnd := Count - 1 - 1;
    for I := iStart to iEnd do
      PosArray[I] := SendMessage(Self.Handle, TBM_GETTICPOS, I - 1, 0);
  end;

  LastPenColor := ACanvas.Pen.Color;

  { NOTE: the legacy design merges the Delphi-style case with the themed
    one; that backend drops (design decision 2). }
  case CubxSkinManager.GetSkinType(Self) of
    sknNone:
      ACanvas.Pen.Color := clBlack;
    sknWindows:
      { NOTE: the legacy design asks the style services for the system
        button-text color; the port routes through the Win32 system
        color (the themed source underneath). }
      ACanvas.Pen.Color := GetSysColor(COLOR_BTNTEXT);
    sknSkin:
      if CubxSkinManager.CurrentSkin.Options(skncTrackBar,
        sknsNormal).TextColor <> clNone then
        ACanvas.Pen.Color := CubxSkinManager.CurrentSkin.Options(
          skncTrackBar, sknsNormal).TextColor
      else
        ACanvas.Pen.Color := clBtnShadow;
  end;

  SendMessage(Self.Handle, TBM_GETTHUMBRECT, 0, LPARAM(@ThumbR));
  ChannelR := ChannelRect;
  FirstTickSize := CubxPPIScale(4, CubxGetControlDPI(Self));
  TickSize := CubxPPIScale(3, CubxGetControlDPI(Self));
  Y := 0;

  if Orientation = trHorizontal then begin
    I := (ThumbR.Right - ThumbR.Left) div 2;
    PosArray[0] := ChannelR.Left + I;
    PosArray[Count - 1] := ChannelR.Right - I - 1;
    case TickMarks of
      tmxBottomRight:
        begin
          Y := ThumbR.Bottom + CubxPPIScale(1, CubxGetControlDPI(Self));
          FirstTickSize := CubxPPIScale(4, CubxGetControlDPI(Self));
          TickSize := CubxPPIScale(3, CubxGetControlDPI(Self));
        end;
      tmxTopLeft:
        begin
          Y := ThumbR.Top - CubxPPIScale(2, CubxGetControlDPI(Self));
          FirstTickSize := -CubxPPIScale(4, CubxGetControlDPI(Self));
          TickSize := -CubxPPIScale(3, CubxGetControlDPI(Self));
        end;
      tmxBoth:
        begin
          Y := ThumbR.Top - CubxPPIScale(2, CubxGetControlDPI(Self));
          FirstTickSize := -CubxPPIScale(4, CubxGetControlDPI(Self));
          TickSize := -CubxPPIScale(3, CubxGetControlDPI(Self));
        end;
      tmxCenter:
        begin
          Y := ChannelR.Top + (ChannelR.Bottom - ChannelR.Top) div 2;
          FirstTickSize := CubxPPIScale(2, CubxGetControlDPI(Self));
          TickSize := CubxPPIScale(2, CubxGetControlDPI(Self));
        end;
    end;
    for I := 0 to Count - 1 do
      if DoDrawChannelTicks(ACanvas, PosArray[I], Y) then begin
        TickDelta := 0;
        if (I = 0) or (I = Count - 1) then
          TickDelta := FirstTickSize
        else
          if TickStyle = tsManual then TickDelta := TickSize
          else if I mod Frequency = 0 then TickDelta := TickSize;
        if TickDelta <> 0 then begin
          ACanvas.MoveTo(PosArray[I], Y);
          ACanvas.LineTo(PosArray[I], Y + TickDelta);
          if TickMarks = tmxBoth then begin
            ACanvas.MoveTo(PosArray[I], ThumbR.Bottom + 1);
            ACanvas.LineTo(PosArray[I], ThumbR.Bottom + 1 - TickDelta);
          end;
        end;
      end;
  end
  else begin
    I := (ThumbR.Bottom - ThumbR.Top) div 2;
    PosArray[0] := ChannelR.Top + I;
    PosArray[Count - 1] := ChannelR.Bottom - I - 1;
    case TickMarks of
      tmxBottomRight:
        begin
          Y := ThumbR.Right + CubxPPIScale(1, CubxGetControlDPI(Self));
          FirstTickSize := CubxPPIScale(4, CubxGetControlDPI(Self));
          TickSize := CubxPPIScale(3, CubxGetControlDPI(Self));
        end;
      tmxTopLeft:
        begin
          Y := ThumbR.Left - CubxPPIScale(2, CubxGetControlDPI(Self));
          FirstTickSize := -CubxPPIScale(4, CubxGetControlDPI(Self));
          TickSize := -CubxPPIScale(3, CubxGetControlDPI(Self));
        end;
      tmxBoth:
        begin
          Y := ThumbR.Left - CubxPPIScale(2, CubxGetControlDPI(Self));
          FirstTickSize := -CubxPPIScale(4, CubxGetControlDPI(Self));
          TickSize := -CubxPPIScale(3, CubxGetControlDPI(Self));
        end;
      tmxCenter:
        begin
          Y := ChannelR.Left + (ChannelR.Right - ChannelR.Left) div 2;
          FirstTickSize := CubxPPIScale(2, CubxGetControlDPI(Self));
          TickSize := CubxPPIScale(2, CubxGetControlDPI(Self));
        end;
    end;
    for I := 0 to Count - 1 do
      if DoDrawChannelTicks(ACanvas, Y, PosArray[I]) then begin
        TickDelta := 0;
        if (I = 0) or (I = Count - 1) then
          TickDelta := FirstTickSize
        else
          if TickStyle = tsManual then TickDelta := TickSize
          else if I mod Frequency = 0 then TickDelta := TickSize;
        if TickDelta <> 0 then begin
          ACanvas.MoveTo(Y, PosArray[I]);
          ACanvas.LineTo(Y + TickDelta, PosArray[I]);
          if TickMarks = tmxBoth then begin
            ACanvas.MoveTo(ThumbR.Right + 1, PosArray[I]);
            ACanvas.LineTo(ThumbR.Right + 1 - TickDelta, PosArray[I]);
          end;
        end;
      end;
  end;

  ACanvas.Pen.Color := LastPenColor;
end;

function TCubxTrackBar.GetThumbState: TCubxSkinStatesType;
var
  P: TPoint;
  R: TRect;
begin
  Result := sknsNormal;
  if not (csDesigning in ComponentState) then begin
    SendMessage(Handle, TBM_GETTHUMBRECT, 0, LPARAM(@R));
    GetCursorPos(P);
    P := ScreenToClient(P);
    if PtInRect(R, P) then
      Result := sknsHotTrack;
  end;

  if CubxSkinManager.GetSkinType(Self) in [sknWindows] then begin
    if Focused then
      Result := sknsHotTrack
  end;

  if GetCaptureControl = Self then
    Result := sknsPushed;
end;

procedure TCubxTrackBar.InvalidateBackground;
begin
  { NOTE: the legacy design comment explains that Invalidate, Repaint,
    Update, SetWindowPos and RedrawWindow do not work on trackbars
    (the custom-draw notifications are not sent), so a WM_SIZE
    message is required instead. Verified on the port's target
    environment: a plain Invalidate+Update delivers a single
    notification while the WM_SIZE trick delivers the full cycle. }
  if HandleAllocated then
    SendMessage(Handle, WM_SIZE, SIZE_RESTORED,
      MakeLParam(Width, Height));
end;

procedure TCubxTrackBar.SetTickMarks(const Value: TCubxTickMark);
const
  A: array [TCubxTickMark] of TTickMark = (tmBottomRight, tmTopLeft,
    tmBoth, tmBoth);
begin
  if Value <> FTickMarks then begin
    { NOTE: the legacy design recreates the window only in the branch
      where the mapped native value is unchanged; the rationale is not
      documented (presumably the VCL setter already recreates the
      window when the native value changes, making the manual call
      redundant there). Mirrored for parity; in LCL the inherited
      setter applies the TBS_* bits through ApplyChanges, and
      RecreateWnd forces the same refresh. }
    if A[FTickMarks] = A[Value] then begin
      FTickMarks := Value;
      inherited TickMarks := A[Value];
      RecreateWnd(Self);
    end
    else begin
      FTickMarks := Value;
      inherited TickMarks := A[Value];
    end;
  end;
end;

procedure TCubxTrackBar.CMCubxControlsInvalidate(var Message: TLMessage);
begin
  { NOTE: the legacy design's controls-invalidate message is renamed here
    (audit) and has no sender anywhere in the legacy design tree (the
    declaration only); the handler is kept for API parity. }
  InvalidateBackground;
  Message.Result := 1;
end;

procedure TCubxTrackBar.CNNotify(var Message: TLMNotify);
var
  Info: PNMCustomDraw;
  ACanvas: TCanvas;
  R: TRect;
  Rgn: HRGN;
  Offset: Integer;
begin
  { NOTE: the legacy design casts the notification header with
    Pointer(Message.NMHdr) and reaches the header code with an implicit
    dereference (Message.NMHdr.code); FPC requires the explicit
    pointer dereference, and the port uses the typed PNMCustomDraw
    cast. The NM_CUSTOMDRAW guard is mandatory: notifications with
    other codes are delivered to the handler as well (observed on the
    port's target environment). }
  if Message.NMHdr^.code = NM_CUSTOMDRAW then begin
    Message.Result := CDRF_DODEFAULT;
    Info := PNMCustomDraw(Message.NMHdr);
    case Info^.dwDrawStage of
      CDDS_PREPAINT:
        Message.Result := CDRF_NOTIFYITEMDRAW;
      CDDS_ITEMPREPAINT:
        begin
          ACanvas := TCanvas.Create;
          ACanvas.Lock;
          try
            ACanvas.Handle := Info^.hdc;
            case Info^.dwItemSpec of
              TBCD_TICS:
                begin
                  R := ClientRect;
                  CubxDrawParentBackground(Self, ACanvas.Handle, R);
                  if Focused then
                    CubxDrawFocusRect(ACanvas, R);
                  if FTickMarks <> tmxCenter then
                    DrawTicks(ACanvas);
                  Message.Result := CDRF_SKIPDEFAULT;
                end;
              TBCD_THUMB:
                begin
                  { NOTE: the legacy design gates this on the VCL-only
                    SliderVisible property; the port applies the same
                    test the legacy design uses in its mouse handlers: the
                    TBS_NOTHUMB window style bit. }
                  if (GetWindowLong(Handle, GWL_STYLE) and TBS_NOTHUMB) = 0 then
                  begin
                    SendMessage(Handle, TBM_GETTHUMBRECT, 0, LPARAM(@R));
                    if DoDrawThumb(ACanvas, R, pstPrePaint) then
                      CubxDrawXPTrackBar(Self, ACanvas, R, TBCD_THUMB,
                        Orientation = trVertical, False, GetThumbState,
                        FTickMarks, Min, Max, SelStart, SelEnd,
                        CubxGetControlDPI(Self));
                    DoDrawThumb(ACanvas, R, pstPostPaint);
                    Message.Result := CDRF_SKIPDEFAULT;
                  end;
                end;
              TBCD_CHANNEL:
                begin
                  SendMessage(Handle, TBM_GETTHUMBRECT, 0, LPARAM(@R));
                  Offset := 0;
                  if Focused then
                    Offset := CubxPPIScale(1, CubxGetControlDPI(Self));
                  if Orientation = trHorizontal then begin
                    R.Left := ClientRect.Left + Offset;
                    R.Right := ClientRect.Right - Offset;
                  end
                  else begin
                    R.Top := ClientRect.Top + Offset;
                    R.Bottom := ClientRect.Bottom - Offset;
                  end;

                  Rgn := CreateRectRgn(R.Left, R.Top, R.Right, R.Bottom);
                  SelectClipRgn(ACanvas.Handle, Rgn);
                  try
                    CubxDrawParentBackground(Self, ACanvas.Handle,
                      ClientRect);
                    R := ChannelRect;
                    if DoDrawChannel(ACanvas, R, pstPrePaint) then
                      CubxDrawXPTrackBar(Self, ACanvas, R, TBCD_CHANNEL,
                        Orientation = trVertical,
                        FCanDrawChannelSelection, sknsNormal, FTickMarks,
                        Min, Max, SelStart, SelEnd,
                        CubxGetControlDPI(Self));
                    DoDrawChannel(ACanvas, R, pstPostPaint);

                    // Draw channel tics
                    if FTickMarks = tmxCenter then
                      DrawTicks(ACanvas);
                  finally
                    DeleteObject(Rgn);
                    SelectClipRgn(ACanvas.Handle, 0);
                  end;
                  Message.Result := CDRF_SKIPDEFAULT;
                end;
            end;
          finally
            ACanvas.Unlock;
            ACanvas.Handle := 0;
            ACanvas.Free;
          end;
        end;
    end;
  end;
end;

procedure TCubxTrackBar.CNHScroll(var Message: TLMHScroll);
begin
  { NOTE: the legacy design calls the inherited handler first; LCL's
    trackbar chain declares no CN scroll handler, so there is nothing
    to inherit. The handlers never fire under LCL anyway: scroll
    notifications from the native trackbar are routed to the parent
    window's handler (verified on the port's target environment).
    Kept for API parity. }
  InvalidateBackground;
end;

procedure TCubxTrackBar.CNVScroll(var Message: TLMVScroll);
begin
  { NOTE: see CNHScroll. }
  InvalidateBackground;
end;

procedure TCubxTrackBar.WMLButtonDown(var Message: TLMLButtonDown);
var
  R: TRect;
begin
  { NOTE: the record type and the kept inherited call deviate from the
    legacy design - see the declaration NOTE. }
  inherited;
  if (GetWindowLong(Handle, GWL_STYLE) and TBS_NOTHUMB) = 0 then
  begin
    SendMessage(Handle, TBM_GETTHUMBRECT, 0, LPARAM(@R));
    if PtInRect(R, Point(Message.XPos, Message.YPos)) then
      InvalidateBackground;
  end;
end;

procedure TCubxTrackBar.WMLButtonUp(var Message: TLMLButtonUp);
begin
  { NOTE: see WMLButtonDown. }
  inherited;
  if (GetWindowLong(Handle, GWL_STYLE) and TBS_NOTHUMB) = 0 then
    InvalidateBackground;
end;

procedure TCubxTrackBar.WMEraseBkGnd(var Message: TMessage);
begin
  { NOTE: the legacy design suppresses the erase (Result := 1) when the
    skin engine is active and defers to the ancestor otherwise.
    Deferring is also pointless under LCL: the ancestor erase handler
    shares this message slot (LM_ERASEBKGND and WM_ERASEBKGND are the
    same value) but reads the DC from the WParam slot, while the
    native message carries it in LParam, so it would be a no-op
    anyway. The handler leaves the result untouched in that case (the
    widgetset then defers to the default window procedure for native
    erases); the control custom-draws its full client area through the
    custom-draw notifications regardless. Kept for structural parity. }
  if CubxSkinManager.GetSkinType(Self) <> sknNone then
    Message.Result := 1
  else
    inherited;
end;

procedure TCubxTrackBar.WMSkinChange(var Message: TLMessage);
begin
  InvalidateBackground;
end;

end.