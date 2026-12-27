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

unit CubxExtItems;

{$mode objfpc}{$H+}

{ Extended item set: the editable text item family and the visibility
  toggle item.

  Scope and naming notes:
  - TCubxEditItem/TCubxEditItemViewer/TCubxEditAction/
    TCubxEditItemActionLink and TCubxVisibilityToggleItem mirror the
    legacy design's extended-item family.
  - The legacy design edit item's Click override was an empty 'inherited'
    forward and is not ported (no behavioral difference).
  - Viewer methods name their typed item local EItem: FPC, unlike Delphi,
    does not allow a local declaration to shadow the inherited Item
    property. The local is declared ahead of the nested procedures in
    EditWndProc/EditLoop: FPC also does not let a nested procedure see
    an outer local that is declared after it (Delphi does), so the
    declaration order is significant.
  - Accessibility members (GetAccRole/GetAccValue) of the edit viewer are
    not part of this build (the architecture notes, decision the accessibility decision); the ported base viewer
    has no such methods, so they are simply absent.
  - FPC's TBasicAction has no public Clients[]/ClientCount; the action
    setters below iterate the protected FClients list directly (the same
    access pattern LCL's TCustomAction setters use).
  - FPC has no RemoveMessages; the edit loop purges pending character
    messages with filtered PeekMessage(PM_REMOVE) loops instead.
  - The edit control's message handler is hooked by saving/replacing
    TControl.WindowProc (LCL's TWndMethod carries TLMessage); the
    legacy design swapped VCL's WndProc property through an access class
    instead. FPC needs the @ operator on the method pointer (the
    legacy design assigned the bare name, which Delphi accepts). The viewer
    is not a TControl descendant, so the unqualified Win32
    cursor/capture calls below carry no member-shadowing risk.
  - LCL's TControl.Caption is public, so the visibility-toggle item reads
    it directly (VCL keeps it protected, hence the legacy design's access
    class).
  - Text measurement goes through the port's shared helpers
    (CubxGetTextWidth/CubxGetTextSize) and Canvas.TextHeight; rect
    manipulation uses the Types unit helpers, as elsewhere in the tree. }

interface

uses
  Windows, SysUtils, Classes, Graphics, Controls, StdCtrls, ActnList,
  Types, LMessages, CubxCommon, CubxItem, CubxSkins;

type
  TCubxEditItemOption = (tboUseEditWhenVertical);
  TCubxEditItemOptions = set of TCubxEditItemOption;

const
  CubxEditItemDefaultEditOptions = [];
  CubxEditItemDefaultEditWidth = 64;

type
  TCubxEditItem = class;
  TCubxEditItemViewer = class;

  TCubxAcceptTextEvent = procedure(Sender: TObject; var NewText: String;
    var Accept: Boolean) of object;
  TCubxBeginEditEvent = procedure(Sender: TCubxEditItem;
    Viewer: TCubxEditItemViewer; EditControl: TEdit) of object;

  TCubxEditAction = class(TAction)
  private
    FEditOptions: TCubxEditItemOptions;
    FEditCaption: String;
    FEditWidth: Integer;
    FOnAcceptText: TCubxAcceptTextEvent;
    FText: String;
    procedure SetEditCaption(Value: String);
    procedure SetEditOptions(Value: TCubxEditItemOptions);
    procedure SetEditWidth(Value: Integer);
    procedure SetOnAcceptText(Value: TCubxAcceptTextEvent);
    procedure SetText(Value: String);
  public
    constructor Create(AOwner: TComponent); override;
  published
    property EditCaption: String read FEditCaption write SetEditCaption;
    property EditOptions: TCubxEditItemOptions read FEditOptions
      write SetEditOptions default CubxEditItemDefaultEditOptions;
    property EditWidth: Integer read FEditWidth write SetEditWidth
      default CubxEditItemDefaultEditWidth;
    property Text: String read FText write SetText;
    property OnAcceptText: TCubxAcceptTextEvent read FOnAcceptText
      write SetOnAcceptText;
  end;

  TCubxEditItemActionLink = class(TCubxItemActionLink)
  protected
    procedure AssignClient(AClient: TObject); override;
    function IsEditCaptionLinked: Boolean; virtual;
    function IsEditOptionsLinked: Boolean; virtual;
    function IsEditWidthLinked: Boolean; virtual;
    function IsOnAcceptTextLinked: Boolean; virtual;
    function IsTextLinked: Boolean; virtual;
    procedure SetEditCaption(const Value: String); virtual;
    procedure SetEditOptions(Value: TCubxEditItemOptions); virtual;
    procedure SetEditWidth(const Value: Integer); virtual;
    procedure SetOnAcceptText(Value: TCubxAcceptTextEvent); virtual;
    procedure SetText(const Value: String); virtual;
  end;

  TCubxEditItem = class(TCubxItem)
  private
    FCharCase: TEditCharCase;
    FEditCaption: String;
    FEditOptions: TCubxEditItemOptions;
    FEditWidth: Integer;
    FMaxLength: Integer;
    FOnAcceptText: TCubxAcceptTextEvent;
    FOnBeginEdit: TCubxBeginEditEvent;
    FText: String;
    function IsEditCaptionStored: Boolean;
    function IsEditOptionsStored: Boolean;
    function IsEditWidthStored: Boolean;
    function IsTextStored: Boolean;
    procedure SetCharCase(Value: TEditCharCase);
    procedure SetEditCaption(Value: String);
    procedure SetEditOptions(Value: TCubxEditItemOptions);
    procedure SetEditWidth(Value: Integer);
    procedure SetMaxLength(Value: Integer);
    procedure SetText(Value: String);
  protected
    procedure ActionChange(Sender: TObject; CheckDefaults: Boolean); override;
    procedure DoBeginEdit(Viewer: TCubxEditItemViewer); virtual;
    function GetActionLinkClass: TCubxItemActionLinkClass; override;
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
      override;
    function NeedToRecreateViewer(AViewer: TCubxItemViewer): Boolean;
      override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Clear;
  published
    property Action;
    property AutoCheck;
    property Caption;
    property CharCase: TEditCharCase read FCharCase write SetCharCase
      default ecNormal;
    property Checked;
    property DisplayMode;
    property EditCaption: String read FEditCaption write SetEditCaption
      stored IsEditCaptionStored;
    property EditOptions: TCubxEditItemOptions read FEditOptions
      write SetEditOptions stored IsEditOptionsStored;
    property EditWidth: Integer read FEditWidth write SetEditWidth
      stored IsEditWidthStored;
    property MaxLength: Integer read FMaxLength write SetMaxLength default 0;
    property Enabled;
    property GroupIndex;
    property HelpContext;
    property Hint;
    property ImageIndex;
    property InheritOptions;
    property MaskOptions;
    property Options;
    property RadioItem;
    property ShortCut;
    property Text: String read FText write SetText stored IsTextStored;
    property Visible;
    property OnAcceptText: TCubxAcceptTextEvent read FOnAcceptText
      write FOnAcceptText;
    property OnBeginEdit: TCubxBeginEditEvent read FOnBeginEdit
      write FOnBeginEdit;
    property OnClick;
    property OnSelect;
  end;

  TCubxEditItemViewer = class(TCubxItemViewer)
  private
    FEditControl: TEdit;
    FEditControlStatus: set of (ecsContinueLoop, ecsAccept, ecsClose);
    { LCL hook: the original WindowProc method pointer, saved while the
      edit control exists so unintercepted messages can be chained. }
    FOrgEditWndProc: TWndMethod;
    function EditLoop(const CapHandle: HWND): Boolean;
    procedure EditWndProc(var Message: TLMessage);
    procedure MouseBeginEdit;
    function GetEditMenuTextMargin: Integer;
    function GetEditMenuMidWidth: Integer;
  protected
    procedure CalcSize(const Canvas: TCanvas; var AWidth, AHeight: Integer);
      override;
    function CaptionShown: Boolean; override;
    function DoExecute: Boolean; override;
    function GetCaptionText: String; override;
    procedure GetCursor(const Pt: TPoint; var ACursor: HCURSOR); override;
    procedure GetEditRect(var R: TRect); virtual;
    procedure MouseDown(Shift: TShiftState; X, Y: Integer;
      var MouseDownOnMenu: Boolean); override;
    procedure MouseUp(X, Y: Integer; MouseWasDownOnMenu: Boolean); override;
    procedure Paint(const Canvas: TCanvas; const ClientAreaRect: TRect;
      IsSelected, IsPushed, UseDisabledShadow: Boolean); override;
    function UsesSameWidth: Boolean; override;
    property EditMenuTextMargin: Integer read GetEditMenuTextMargin;
    property EditMenuMidWidth: Integer read GetEditMenuMidWidth;
  public
    property EditControl: TEdit read FEditControl;
  end;

  { Visibility toggle item: mirrors the legacy design's toggle item. }

  TCubxVisibilityToggleItem = class(TCubxItem)
  private
    FControl: TControl;
    procedure SetControl(Value: TControl);
    procedure UpdateProps;
  protected
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
  public
    procedure Click; override;
    procedure InitiateAction; override;
  published
    property Caption;
    property Control: TControl read FControl write SetControl;
    property DisplayMode;
    property Enabled;
    property HelpContext;
    property Hint;
    property ImageIndex;
    property Images;
    property InheritOptions;
    property MaskOptions;
    property Options;
    property ShortCut;
    property Visible;
    property OnClick;
    property OnSelect;
  end;

implementation

const
  CubxEditMenuTextMargin = 3;
  CubxEditMenuMidWidth = 4;

{ TCubxEditAction }

constructor TCubxEditAction.Create(AOwner: TComponent);
begin
  inherited;
  FEditOptions := CubxEditItemDefaultEditOptions;
  FEditWidth := CubxEditItemDefaultEditWidth;
  DisableIfNoHandler := False;
end;

procedure TCubxEditAction.SetEditCaption(Value: String);
var
  I: Integer;
begin
  if FEditCaption <> Value then begin
    { NOTE: FPC's TBasicAction has no public Clients[]/ClientCount; the
      protected FClients list is iterated directly (the same pattern
      LCL's TCustomAction setters use). }
    for I := 0 to FClients.Count - 1 do
      if TBasicActionLink(FClients[I]) is TCubxEditItemActionLink then
        TCubxEditItemActionLink(FClients[I]).SetEditCaption(Value);
    FEditCaption := Value;
    Change;
  end;
end;

procedure TCubxEditAction.SetEditOptions(Value: TCubxEditItemOptions);
var
  I: Integer;
begin
  if FEditOptions <> Value then begin
    for I := 0 to FClients.Count - 1 do
      if TBasicActionLink(FClients[I]) is TCubxEditItemActionLink then
        TCubxEditItemActionLink(FClients[I]).SetEditOptions(Value);
    FEditOptions := Value;
    Change;
  end;
end;

procedure TCubxEditAction.SetEditWidth(Value: Integer);
var
  I: Integer;
begin
  if FEditWidth <> Value then begin
    for I := 0 to FClients.Count - 1 do
      if TBasicActionLink(FClients[I]) is TCubxEditItemActionLink then
        TCubxEditItemActionLink(FClients[I]).SetEditWidth(Value);
    FEditWidth := Value;
    Change;
  end;
end;

procedure TCubxEditAction.SetOnAcceptText(Value: TCubxAcceptTextEvent);
var
  I: Integer;
begin
  if not CubxMethodsEqual(TMethod(FOnAcceptText), TMethod(Value)) then begin
    for I := 0 to FClients.Count - 1 do
      if TBasicActionLink(FClients[I]) is TCubxEditItemActionLink then
        TCubxEditItemActionLink(FClients[I]).SetOnAcceptText(Value);
    FOnAcceptText := Value;
    Change;
  end;
end;

procedure TCubxEditAction.SetText(Value: String);
var
  I: Integer;
begin
  if FText <> Value then begin
    for I := 0 to FClients.Count - 1 do
      if TBasicActionLink(FClients[I]) is TCubxEditItemActionLink then
        TCubxEditItemActionLink(FClients[I]).SetText(Value);
    FText := Value;
    Change;
  end;
end;

{ TCubxEditItemActionLink }

procedure TCubxEditItemActionLink.AssignClient(AClient: TObject);
begin
  FClient := AClient as TCubxEditItem;
end;

function TCubxEditItemActionLink.IsEditCaptionLinked: Boolean;
begin
  if Action is TCubxEditAction then
    Result := TCubxEditItem(FClient).EditCaption =
      TCubxEditAction(Action).EditCaption
  else
    Result := False;
end;

function TCubxEditItemActionLink.IsEditOptionsLinked: Boolean;
begin
  if Action is TCubxEditAction then
    Result := TCubxEditItem(FClient).EditOptions =
      TCubxEditAction(Action).EditOptions
  else
    Result := False;
end;

function TCubxEditItemActionLink.IsEditWidthLinked: Boolean;
begin
  if Action is TCubxEditAction then
    Result := TCubxEditItem(FClient).EditWidth =
      TCubxEditAction(Action).EditWidth
  else
    Result := False;
end;

function TCubxEditItemActionLink.IsOnAcceptTextLinked: Boolean;
begin
  if Action is TCubxEditAction then
    Result := CubxMethodsEqual(
      TMethod(TCubxEditItem(FClient).OnAcceptText),
      TMethod(TCubxEditAction(Action).OnAcceptText))
  else
    Result := False;
end;

function TCubxEditItemActionLink.IsTextLinked: Boolean;
begin
  if Action is TCubxEditAction then
    Result := TCubxEditItem(FClient).Text = TCubxEditAction(Action).Text
  else
    Result := False;
end;

procedure TCubxEditItemActionLink.SetEditCaption(const Value: String);
begin
  if IsEditCaptionLinked then
    TCubxEditItem(FClient).EditCaption := Value;
end;

procedure TCubxEditItemActionLink.SetEditOptions(Value: TCubxEditItemOptions);
begin
  if IsEditOptionsLinked then
    TCubxEditItem(FClient).EditOptions := Value;
end;

procedure TCubxEditItemActionLink.SetEditWidth(const Value: Integer);
begin
  if IsEditWidthLinked then
    TCubxEditItem(FClient).EditWidth := Value;
end;

procedure TCubxEditItemActionLink.SetOnAcceptText(
  Value: TCubxAcceptTextEvent);
begin
  if IsOnAcceptTextLinked then
    TCubxEditItem(FClient).OnAcceptText := Value;
end;

procedure TCubxEditItemActionLink.SetText(const Value: String);
begin
  if IsTextLinked then
    TCubxEditItem(FClient).Text := Value;
end;

{ TCubxEditItem }

constructor TCubxEditItem.Create(AOwner: TComponent);
begin
  inherited;
  FEditOptions := CubxEditItemDefaultEditOptions;
  FEditWidth := CubxEditItemDefaultEditWidth;
end;

procedure TCubxEditItem.ActionChange(Sender: TObject; CheckDefaults: Boolean);
begin
  inherited;
  if Action is TCubxEditAction then
    with TCubxEditAction(Sender) do
    begin
      if not CheckDefaults or (Self.EditCaption = '') then
        Self.EditCaption := EditCaption;
      if not CheckDefaults or (Self.EditOptions = []) then
        Self.EditOptions := EditOptions;
      if not CheckDefaults or (Self.Text = '') then
        Self.Text := Text;
      if not CheckDefaults or not Assigned(Self.OnAcceptText) then
        Self.OnAcceptText := OnAcceptText;
    end;
end;

function TCubxEditItem.GetActionLinkClass: TCubxItemActionLinkClass;
begin
  Result := TCubxEditItemActionLink;
end;

function TCubxEditItem.GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
begin
  if not(tboUseEditWhenVertical in EditOptions) and
     (AView.Orientation = tbvoVertical) then
    Result := inherited GetItemViewerClass(AView)
  else
    Result := TCubxEditItemViewer;
end;

function TCubxEditItem.NeedToRecreateViewer(AViewer: TCubxItemViewer): Boolean;
begin
  Result := GetItemViewerClass(AViewer.View) <> AViewer.ClassType;
end;

procedure TCubxEditItem.Clear;
begin
  Text := '';
end;

procedure TCubxEditItem.DoBeginEdit(Viewer: TCubxEditItemViewer);
begin
  if Assigned(FOnBeginEdit) then
    FOnBeginEdit(Self, Viewer, Viewer.EditControl);
end;

function TCubxEditItem.IsEditOptionsStored: Boolean;
begin
  Result := (EditOptions <> CubxEditItemDefaultEditOptions) and
    ((ActionLink = nil) or not(ActionLink is TCubxEditItemActionLink) or
     not TCubxEditItemActionLink(ActionLink).IsEditOptionsLinked);
end;

function TCubxEditItem.IsEditCaptionStored: Boolean;
begin
  Result := (ActionLink = nil) or not(ActionLink is TCubxEditItemActionLink) or
    not TCubxEditItemActionLink(ActionLink).IsEditCaptionLinked;
end;

function TCubxEditItem.IsEditWidthStored: Boolean;
begin
  Result := (EditWidth <> CubxEditItemDefaultEditWidth) and
    ((ActionLink = nil) or not(ActionLink is TCubxEditItemActionLink) or
     not TCubxEditItemActionLink(ActionLink).IsEditWidthLinked);
end;

function TCubxEditItem.IsTextStored: Boolean;
begin
  Result := (ActionLink = nil) or not(ActionLink is TCubxEditItemActionLink) or
    not TCubxEditItemActionLink(ActionLink).IsTextLinked;
end;

procedure TCubxEditItem.SetCharCase(Value: TEditCharCase);
begin
  if FCharCase <> Value then begin
    FCharCase := Value;
    Text := Text;  { update case }
  end;
end;

procedure TCubxEditItem.SetEditOptions(Value: TCubxEditItemOptions);
begin
  if FEditOptions <> Value then begin
    FEditOptions := Value;
    Change(True);
  end;
end;

procedure TCubxEditItem.SetEditCaption(Value: String);
begin
  if FEditCaption <> Value then begin
    FEditCaption := Value;
    Change(True);
  end;
end;

procedure TCubxEditItem.SetEditWidth(Value: Integer);
begin
  if FEditWidth <> Value then begin
    FEditWidth := Value;
    Change(True);
  end;
end;

procedure TCubxEditItem.SetMaxLength(Value: Integer);
begin
  if FMaxLength <> Value then begin
    FMaxLength := Value;
    Change(False);
  end;
end;

procedure TCubxEditItem.SetText(Value: String);
begin
  case FCharCase of
    ecUpperCase: Value := AnsiUpperCase(Value);
    ecLowerCase: Value := AnsiLowerCase(Value);
  end;
  if FText <> Value then begin
    FText := Value;
    Change(False);
  end;
end;

{ TCubxEditItemViewer }

procedure TCubxEditItemViewer.EditWndProc(var Message: TLMessage);
var
  { NOTE: FPC resolves nested-procedure bodies against the declarations
    that precede them, so EItem must be declared before AcceptText. }
  EItem: TCubxEditItem;

  procedure AcceptText;
  var
    S: String;
    Accept: Boolean;
  begin
    S := FEditControl.Text;
    Accept := True;
    if Assigned(EItem.FOnAcceptText) then
      EItem.FOnAcceptText(Self, S, Accept);
    if Accept then
      EItem.Text := S;
  end;

begin
  EItem := TCubxEditItem(Self.Item);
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
  { NOTE: LCL chain — call the saved original WindowProc (the legacy design
    called TEdit's VCL WndProc through an access class instead). }
  FOrgEditWndProc(Message);
  if Message.Msg = WM_KILLFOCUS then begin
    { Someone has stolen the focus from us, so 'cancel mode'. (We have to
      handle WM_KILLFOCUS in addition to the upstream WM_CANCELMODE
      handling since we don't always hold the mouse capture.) }
    View.CancelMode;
    FEditControlStatus := [ecsClose];
  end;
end;

function TCubxEditItemViewer.GetEditMenuMidWidth: Integer;
begin
  Result := PPIScale(CubxEditMenuMidWidth);
end;

function TCubxEditItemViewer.GetEditMenuTextMargin: Integer;
begin
  Result := PPIScale(CubxEditMenuTextMargin);
end;

procedure TCubxEditItemViewer.GetEditRect(var R: TRect);
var
  EItem: TCubxEditItem;
  DC: HDC;
begin
  EItem := TCubxEditItem(Self.Item);
  DC := GetDC(0);
  try
    SelectObject(DC, View.GetFont.Handle);
    R := BoundsRect;
    if not View.IsToolbar and (EItem.EditCaption <> '') then begin
      { NOTE: the legacy design measured through its common-unit text helper;
        CubxGetTextSize is the port's DC-based equivalent. }
      Inc(R.Left, CubxGetTextSize(DC, EItem.EditCaption, True).cx +
        CubxEditMenuMidWidth + CubxEditMenuTextMargin * 2);
    end;
  finally
    ReleaseDC(0, DC);
  end;
end;

procedure TCubxEditItemViewer.CalcSize(const Canvas: TCanvas;
  var AWidth, AHeight: Integer);
var
  EItem: TCubxEditItem;
begin
  EItem := TCubxEditItem(Self.Item);
  AWidth := PPIScale(EItem.FEditWidth);
  { NOTE: the legacy design used the DC's text-metrics height; the port's
    idiom is Canvas.TextHeight (the canvas carries the view's font). }
  AHeight := Canvas.TextHeight('Xg') + (CubxEditMenuTextMargin * 2) +
    PPIScale(1);
  if not IsToolbarStyle and (EItem.EditCaption <> '') then begin
    Inc(AWidth, CubxGetTextWidth(Canvas, EItem.EditCaption, True) +
      CubxEditMenuMidWidth + CubxEditMenuTextMargin * 2);
  end;
  { Review: Should the height include external leading on fonts that use
    it, such as the default menu font on some legacy Windows locales? }
end;

function TCubxEditItemViewer.CaptionShown: Boolean;
begin
  Result := not IsToolbarStyle and inherited CaptionShown;
end;

function TCubxEditItemViewer.GetCaptionText: String;
begin
  Result := TCubxEditItem(Item).EditCaption;
end;

procedure TCubxEditItemViewer.Paint(const Canvas: TCanvas;
  const ClientAreaRect: TRect; IsSelected, IsPushed, UseDisabledShadow: Boolean);
const
  FillColors: array[Boolean] of TColor = (clBtnFace, clWindow);
  TextColors: array[Boolean] of TColor = (clGrayText, clWindowText);
var
  EItem: TCubxEditItem;
  S: String;
  WS: UnicodeString;
  R: TRect;
  W: Integer;
begin
  EItem := TCubxEditItem(Self.Item);
  R := ClientAreaRect;

  { Caption }
  if not IsToolbarStyle and (EItem.EditCaption <> '') then begin
    S := EItem.EditCaption;
    W := CubxGetTextWidth(Canvas, S, True) + CubxEditMenuTextMargin * 2;
    R.Right := R.Left + W;
    if IsSelected then
      Canvas.FillRect(R);
    Inc(R.Left, CubxEditMenuTextMargin);
    DrawItemCaption(Canvas, R, S, UseDisabledShadow, DT_SINGLELINE or
      DT_LEFT or DT_VCENTER);
    R := ClientAreaRect;
    Inc(R.Left, W + CubxEditMenuMidWidth);
  end;

  { Border }
  if IsSelected and EItem.Enabled then
    DrawEdge(Canvas.Handle, R, BDR_SUNKENOUTER, BF_RECT);
  Types.InflateRect(R, -1, -1);
  Canvas.Brush.Color := FillColors[not EItem.Enabled];
  Canvas.FrameRect(R);
  Types.InflateRect(R, -1, -1);

  { Fill }
  Canvas.Brush.Color := FillColors[EItem.Enabled];
  Canvas.FillRect(R);
  Types.InflateRect(R, -1, -1);

  { Text }
  if EItem.Text <> '' then begin
    S := EItem.Text;
    Canvas.Brush.Style := bsClear;  { speed optimization }
    Canvas.Font.Color := TextColors[EItem.Enabled];
    { NOTE: the legacy design drew through its common-unit string helper; the
      port calls the Win32 API directly (same as the rotated-text helper
      in CubxItem). S is UTF-8; the wide API takes UTF-16. }
    WS := UTF8Decode(S);
    DrawTextW(Canvas.Handle, PWideChar(WS), Length(WS), R,
      DT_SINGLELINE or DT_NOPREFIX);
  end;
end;

procedure TCubxEditItemViewer.GetCursor(const Pt: TPoint; var ACursor: HCURSOR);
var
  R: TRect;
begin
  if not Item.Enabled then
    Exit;
  GetEditRect(R);
  Types.OffsetRect(R, -BoundsRect.Left, -BoundsRect.Top);
  Types.InflateRect(R, -PPIScale(2), -PPIScale(2));
  if Types.PtInRect(R, Pt) then
    ACursor := LoadCursor(0, IDC_IBEAM);
end;

function TCubxEditItemViewer.EditLoop(const CapHandle: HWND): Boolean;
var
  { NOTE: FPC resolves nested-procedure bodies against the declarations
    that precede them, so EItem must be declared before ControlMessageLoop. }
  EItem: TCubxEditItem;
  R: TRect;
  ActiveWnd, FocusWnd: HWND;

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
        not View.IsModalEnding and FEditControl.Focused and EItem.Enabled;
      { NOTE: View.IsModalEnding is checked since the view's CancelMode
        doesn't destroy popup windows; it merely hides them and calls
        EndModal. So if IsModalEnding returns True we can infer that
        CancelMode was likely called. }
    end;

  var
    { NOTE: Windows.TMsg is qualified — LCLType re-declares its own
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

begin
  EItem := TCubxEditItem(Self.Item);
  GetEditRect(R);
  if IsRectEmpty(R) then begin
    Result := False;
    Exit;
  end;

  ActiveWnd := GetActiveWindow;
  FocusWnd := GetFocus;

  { Create the edit control }
  Types.InflateRect(R, -PPIScale(3), -PPIScale(3));
  FEditControl := TEdit.Create(nil);
  try
    FEditControl.Visible := False;
    FEditControl.BorderStyle := bsNone;
    FEditControl.AutoSize := False;
    FEditControl.Font.Assign(View.GetFont);
    FEditControl.Text := EItem.Text;
    FEditControl.CharCase := EItem.FCharCase;
    FEditControl.MaxLength := EItem.FMaxLength;
    FEditControl.BoundsRect := R;
    { NOTE: LCL hook — save the original WindowProc, then install the
      intercept handler. }
    FOrgEditWndProc := FEditControl.WindowProc;
    { NOTE: FPC requires the @ operator when taking a method pointer;
      the legacy design assigned the bare method name (Delphi accepts it),
      and LCL itself uses @WndProc the same way (control.inc). }
    FEditControl.WindowProc := @EditWndProc;
    FEditControl.ParentWindow := View.Window.Handle;
    FEditControl.SelectAll;
    EItem.DoBeginEdit(Self);
    FEditControl.Visible := True;
    FEditControl.SetFocus;
    if GetActiveWindow <> ActiveWnd then
      { don't gray out title bar of old active window }
      SendMessage(ActiveWnd, WM_NCACTIVATE, 1, 0)
    else
      ActiveWnd := 0;

    FEditControlStatus := [ecsContinueLoop];
    ControlMessageLoop;
  finally
    { Restore the original window procedure before destroying the control
      so it doesn't see a WM_KILLFOCUS message }
    FEditControl.WindowProc := FOrgEditWndProc;
    FreeAndNil(FEditControl);
  end;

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
  { The SetFocus call above can change the Z order of windows. If the
    parent window is a popup window, reassert its topmostness. }
  if View.Window is TCubxPopupWindow then
    SetWindowPos(View.Window.Handle, HWND_TOPMOST, 0, 0, 0, 0,
      SWP_NOACTIVATE or SWP_NOMOVE or SWP_NOSIZE);
  { Report the focus change back to the regular modal loop }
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

function TCubxEditItemViewer.DoExecute: Boolean;
begin
  { Close any delay-close popup menus before entering the edit loop }
  View.CancelChildPopups;
  Result := False;
  if EditLoop(View.GetCaptureWnd) then begin
    View.EndModal;
    if ecsAccept in FEditControlStatus then
      Result := True;
  end;
end;

procedure TCubxEditItemViewer.MouseBeginEdit;
begin
  if Item.Enabled then
    Execute(True)
  else begin
    if (View.ParentView = nil) and not View.IsPopup then
      View.EndModal;
  end;
end;

procedure TCubxEditItemViewer.MouseDown(Shift: TShiftState; X, Y: Integer;
  var MouseDownOnMenu: Boolean);
begin
  if IsPtInButtonPart(X, Y) then  { for skin-button hit testing }
    MouseBeginEdit
  else
    inherited;
end;

procedure TCubxEditItemViewer.MouseUp(X, Y: Integer; MouseWasDownOnMenu: Boolean);
begin
  if IsPtInButtonPart(X, Y) then  { for skin-button hit testing }
    MouseBeginEdit
  else
    inherited;
end;

function TCubxEditItemViewer.UsesSameWidth: Boolean;
begin
  Result := False;
end;

{ TCubxVisibilityToggleItem }

procedure TCubxVisibilityToggleItem.Click;
begin
  if Assigned(FControl) then
    FControl.Visible := not FControl.Visible;
  inherited;
end;

procedure TCubxVisibilityToggleItem.InitiateAction;
begin
  UpdateProps;
end;

procedure TCubxVisibilityToggleItem.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FControl) then
    Control := nil;
end;

procedure TCubxVisibilityToggleItem.SetControl(Value: TControl);
begin
  if FControl <> Value then begin
    FControl := Value;
    if Assigned(Value) then begin
      Value.FreeNotification(Self);
      { NOTE: LCL's TControl.Caption is public — the legacy design read it
        through a TControl access class (VCL keeps it protected). }
      if (Caption = '') and not(csLoading in ComponentState) then
        Caption := Value.Caption;
    end;
    UpdateProps;
  end;
end;

procedure TCubxVisibilityToggleItem.UpdateProps;
begin
  if (ComponentState * [csDesigning, csLoading, csDestroying] = []) then
    Checked := Assigned(FControl) and FControl.Visible;
end;

end.
