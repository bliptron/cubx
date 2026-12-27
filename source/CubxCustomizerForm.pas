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

unit CubxCustomizerForm;

{$mode objfpc}{$H+}

{ ---------------------------------------------------------------------------
  CubxCustomizerForm - the concrete 3-tab customize form (Toolbars /
  Commands / Shortcuts): the toolbar visibility/display-mode options,
  the drag-and-drop commands list and the shortcut reassignment grid
  (phase 7 - pass 7.2; see the site NOTEs).

  Port notes (details in the architecture notes):
  - The legacy design streams its layout from a dfm resource; the port
    builds the layout in code (the CubxColorPickerForm precedent):
    the dfm geometry/anchors/tab-order are mirrored, the create
    handler is folded into the constructor and the dfm event wiring
    is replaced by explicit method-pointer assignments.
  - The legacy design drops in a hot-key capture control with no port
    counterpart; the unit synthesizes TCubxHotKey (decision 2): key
    capture + shortcut display. The two dfm-streamed properties (the
    shortcut and the modifier set) stay independent.
  - The legacy design wires the form's key handler through the dfm's
    OnKeyDown event; the base class overrides KeyDown without chaining
    to the ancestor implementation (the mirrored KeyUp bug) and the
    LCL fires OnKeyDown only from that virtual - so the dfm wiring is
    dead in the legacy design. The concrete form calls the handler
    explicitly from its KeyDown override so the Ctrl+Tab page cycling
    works.
  - The create handler's virtual-image-list setup and the form-destroy
    cleanup are dropped (decision 4 - the port tree has no virtual
    image list); the show handler keeps the list item-height setup.
  - The skin-engine call sites are ported (pass 8.6): the skins
    combo fills through the manager, the skin-change repaint and the
    skin-apply body dispatch to the manager; the legacy design's style
    branches drop with the style backend.
  - The label FocusControl wirings are dropped (the port label keeps
    FocusControl for API parity only - its consumer handler was
    dropped with pass 4).
  - The legacy design tree is Unicode-string native; the port tree is
    AnsiString based, so the wide caption routine converts explicitly
    and the shortcut-conflict dialog goes through wide intermediates
    before the wide API cast.
  - Mirrored quirks: the hot-key control's negative geometry; the
    page order 0/1/2 with the sheet field names crossing it; the
    plain wrapper panel around the hot-key control; the combo item
    heights (the auto-height mechanism computes them anyway).
  --------------------------------------------------------------------------- }

interface

uses
  SysUtils, Classes, Graphics, Controls, ExtCtrls, ImgList, Types,
  LCLType, CubxCommon, CubxControls, CubxCustomizer, CubxEditors, CubxTabs;

type
  { NOTE (decision 2): the legacy design drops in a hot-key capture control
    with no port-tree counterpart; the unit synthesizes the control
    (key capture + shortcut display). The unit is the sole consumer,
    so the class lives here (the form field needs the type). The base
    is the paintable control base - the plain window control has no
    paint virtual to override. }
  TCubxHotKey = class(TCustomControl)
  private
    FHotKey: TShortCut;
    FModifiers: TShiftState;
    procedure SetHotKey(const Value: TShortCut);
    procedure SetModifiers(const Value: TShiftState);
  protected
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    property HotKey: TShortCut read FHotKey write SetHotKey;
    property Modifiers: TShiftState read FModifiers write SetModifiers;
  end;

  { Concrete customize form: the 3-tab layout, the drag-and-drop
    commands list and the shortcut reassignment. }
  TCubxCustomizeForm = class(TCubxCustomCustomizeForm)
    CubxTabControl1: TCubxTabControl;
    tabCommands: TCubxTabItem;
    CubxTabSheet1: TCubxTabSheet;
    tabToolbars: TCubxTabItem;
    CubxTabSheet2: TCubxTabSheet;
    tabShortcuts: TCubxTabItem;
    CubxTabSheet3: TCubxTabSheet;
    CloseButton: TCubxButton;
    CubxLabel3: TCubxLabel;
    HotKey1: TCubxHotKey;
    ChangeShortcut: TCubxButton;
    CubxPanel5: TCubxPanel;
    Panel1: TPanel;
    cbSkins: TCubxComboBox;
    cbIconLabel: TCubxLabel;
    cbText: TCubxComboBox;
    cbIcon: TCubxComboBox;
    cbTextLabel: TCubxLabel;
    CubxGroupBox1: TCubxGroupBox;
    ResetButton: TCubxButton;
    checkVisible: TCubxCheckBox;
    CubxGroupBox2: TCubxGroupBox;
    lbToolbars: TCubxCheckListBox;
    lbCommands: TCubxListBox;
    lbShortcuts: TCubxListBox;
    ClosePanel: TCubxPanel;
    procedure lbCommandsStartDrag(Sender: TObject;
      var DragObject: TDragObject);
    procedure lbCommandsDragOver(Sender, Source: TObject; X,
      Y: Integer; State: TDragState; var Accept: Boolean);
    procedure lbCommandsDragDrop(Sender, Source: TObject; X,
      Y: Integer);
    procedure lbToolbarsClickCheck(Sender: TObject);
    procedure CloseButtonClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure lbCommandsEndDrag(Sender, Target: TObject; X, Y: Integer);
    procedure lbShortcutsClick(Sender: TObject);
    procedure cbSkinsClick(Sender: TObject);
    procedure checkVisibleClick(Sender: TObject);
    procedure cbTextClick(Sender: TObject);
    procedure lbToolbarsClick(Sender: TObject);
    procedure ChangeShortcutClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure ResetButtonClick(Sender: TObject);
    procedure lbCommandsDrawItem(Sender: TObject; ACanvas: TCanvas;
      var ARect: TRect; Index: Integer; const State: TOwnerDrawState;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
    procedure lbShortcutsDrawItem(Sender: TObject; ACanvas: TCanvas;
      var ARect: TRect; Index: Integer; const State: TOwnerDrawState;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
    procedure FormResize(Sender: TObject);
  public
    { NOTE: the legacy design concrete form carries no constructor (the
      base's non-virtual constructor relies on the dfm resource); the
      port overrides the virtualized base constructor to build the
      layout in code. }
    constructor Create(AOwner: TCubxCustomizer;
      EmbeddedParent: TWinControl); override;
  protected
    { NOTE (decision 4): the legacy design carries an internal virtual image
      list field here (its per-form DPI-scaling mechanism); dropped
      with the mechanism. The legacy design's form-destroy handler only
      freed that list, so it vanishes with it. }
    FCustomizerImages: TCustomImageList;
    procedure DoFillCommands(ToolbarList, ItemList, ShortcutsList:
      TStringList); override;
    procedure DoSkinChange; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  end;

implementation

uses
  Windows, ActnList, StdCtrls, LCLProc, CubxDpi, CubxItem, CubxToolbar,
  CubxSkins;

const
  SCubxCustomizerFormChangeShortcut =
    'The shortcut is already being used by the "%s" command. ' +
    'Do you want to reassign it to the "%s" command?';
  SCubxCustomizerFormChangeShortcutTitle = 'Change Shortcut';
  SCubxCustomizerFormSeparator = '[ Separator ]';
  SCubxCustomizerFormBlankSeparator = '[ Blank Separator ]';

// ===========================================================================
{ Helpers }
// ===========================================================================

procedure CubxDrawListboxItem(L: TCubxListBox; Index: Integer;
  ARect: TRect; State: LCLType.TOwnerDrawState; DrawShortcut: Boolean;
  DefaultImageList: TCustomImageList);
var
  Item: TCubxItem;
  IL: TCustomImageList;
  WS: string;
  TextR, ILRect: TRect;
  Y: Integer;
  ACanvas: TCanvas;
begin
  if (Index < 0) or (Index > L.Count - 1) or
    not (L.Items.Objects[Index] is TCubxItem) then Exit;
  Item := L.Items.Objects[Index] as TCubxItem;
  ACanvas := L.Canvas;

  { Draw the icon image }
  { NOTE: the legacy design scales its margins through the list-box base's
    PPI helper; the port scales through the shared DPI helper. }
  Inc(ARect.Left, CubxPPIScale(2, CubxGetControlDPI(L)));
  if Item.ImageIndex > -1 then begin
    IL := Item.Images;
    if not Assigned(IL) then
      IL := DefaultImageList;
    if Assigned(IL) then begin
      Y := (L.ItemHeight - IL.Height) div 2;
      ILRect := Bounds(ARect.Left, ARect.Top + Y, IL.Width, IL.Height);
      { Draw icon shadow }
      { NOTE: the window unit in the implementation uses clause declares
        its own owner-draw set (unnamed element type) and a deprecated
        rect-offset routine - both are unit-qualified here so the
        LCLType set and the Types unit's routine win. }
      if LCLType.odSelected in State then begin
        Types.OffsetRect(ILRect, CubxPPIScale(1, CubxGetControlDPI(L)),
          CubxPPIScale(1, CubxGetControlDPI(L)));
        CubxDrawVirtualImageList(ACanvas, ILRect, IL, Item.ImageIndex,
          False);
        Types.OffsetRect(ILRect, CubxPPIScale(-2, CubxGetControlDPI(L)),
          CubxPPIScale(-2, CubxGetControlDPI(L)));
      end;
      CubxDrawVirtualImageList(ACanvas, ILRect, IL, Item.ImageIndex,
        True);
    end;
  end;

  { Draw the caption }
  Inc(ARect.Left, L.ItemHeight);
  WS := L.Items[Index];
  TextR := ARect;
  Y := CubxDrawXPText(ACanvas, WS, TextR, DT_CALCRECT);
  ARect.Top := ARect.Top + ((L.ItemHeight - Y) div 2);
  CubxDrawXPText(ACanvas, WS, ARect, 0);

  { Draw the shortcut }
  if DrawShortcut then begin
    WS := Item.GetShortCutText;
    if (WS <> '0') and (WS <> '') then begin
      ARect.Left := L.Width - 120;
      CubxDrawXPText(ACanvas, WS, ARect, 0)
    end;
  end;
end;

// ===========================================================================
{ TCubxHotKey }
// ===========================================================================

constructor TCubxHotKey.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
end;

procedure TCubxHotKey.SetHotKey(const Value: TShortCut);
begin
  if FHotKey <> Value then begin
    FHotKey := Value;
    Invalidate;
  end;
end;

procedure TCubxHotKey.SetModifiers(const Value: TShiftState);
begin
  if FModifiers <> Value then begin
    FModifiers := Value;
    Invalidate;
  end;
end;

procedure TCubxHotKey.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  { Standalone modifier presses are ignored - the capture waits for a
    real key. }
  if (Key <> VK_SHIFT) and (Key <> VK_CONTROL) and (Key <> VK_MENU) then
    HotKey := KeyToShortCut(Key, Shift);
end;

procedure TCubxHotKey.Paint;
var
  S: string;
  R: TRect;
begin
  inherited Paint;
  R := ClientRect;
  Canvas.Brush.Color := clBtnFace;
  Canvas.FillRect(R);
  if FHotKey = 0 then Exit;
  S := ShortCutToTextRaw(FHotKey);
  if S = '' then Exit;
  { NOTE: the legacy design control draws a themed frame around the text;
    the port draws the shortcut text through the shared text helper
    (the synthesized control carries no frame - decision 2). }
  CubxDrawXPText(Canvas, S, R, DT_SINGLELINE or DT_VCENTER or
    DT_CENTER);
end;

// ===========================================================================
{ TCubxCustomizeForm }
// ===========================================================================

constructor TCubxCustomizeForm.Create(AOwner: TCubxCustomizer;
  EmbeddedParent: TWinControl);
begin
  inherited Create(AOwner, EmbeddedParent);

  { NOTE: the legacy design streams its layout from a dfm resource; the
    port builds the layout in code here (the CubxColorPickerForm
    precedent). The create-handler body is folded in at the end and
    the dfm event wiring is replaced by the assignments below. }

  { Form properties (dfm) }
  Caption := 'Customize...';
  ClientWidth := 339;
  ClientHeight := 319;
  Color := clBtnFace;
  Constraints.MinHeight := 355;
  Constraints.MinWidth := 355;
  FormStyle := fsStayOnTop;
  KeyPreview := True;
  { NOTE: the dfm window position is not mirrored - the customizer
    sets the main-form-center position when it shows the form (pass
    7.3). }

  { Events (the legacy design wires them in the dfm; the create handler is
    folded into this constructor - see above) }
  OnShow := @FormShow;
  OnResize := @FormResize;

  { Tab control (fills the client area; the close panel docks to the
    bottom - the dfm creation order keeps the client-area control at
    the bottom of the z-order) }
  CubxTabControl1 := TCubxTabControl.Create(Self);
  CubxTabControl1.Parent := Self;
  CubxTabControl1.Align := alClient;

  { Pages: the tab items create their sheets through the tab-insertion
    mechanism; the page order is Toolbars/Commands/Shortcuts (0/1/2). }
  tabToolbars := CubxTabControl1.Add('Toolbars');
  tabCommands := CubxTabControl1.Add('Commands');
  tabShortcuts := CubxTabControl1.Add('Shortcuts');

  { NOTE (quirk): the dfm sheet field names cross the page order
    (sheet 1 = Toolbars, sheet 2 = Shortcuts, sheet 3 = Commands);
    mirrored. The sheet geometry is not mirrored - the tab-control
    mechanism manages it. }
  CubxTabSheet1 := CubxTabControl1.Pages[0];
  CubxTabSheet2 := CubxTabControl1.Pages[2];
  CubxTabSheet3 := CubxTabControl1.Pages[1];

  { Toolbars page }
  CubxGroupBox1 := TCubxGroupBox.Create(Self);
  CubxGroupBox1.Parent := CubxTabSheet1;
  CubxGroupBox1.Left := 151;
  CubxGroupBox1.Top := 2;
  CubxGroupBox1.Width := 161;
  CubxGroupBox1.Height := 189;
  CubxGroupBox1.Caption := 'Options';
  CubxGroupBox1.Anchors := [akTop, akRight, akBottom];
  CubxGroupBox1.TabOrder := 1;

  cbText := TCubxComboBox.Create(Self);
  cbText.Parent := CubxGroupBox1;
  cbText.Left := 6;
  cbText.Top := 66;
  cbText.Width := 149;
  cbText.Height := 21;
  cbText.Style := csDropDownList;
  { NOTE (quirk): the dfm item height is mirrored; the combo's
    auto-item-height mechanism computes it from the font anyway. }
  cbText.ItemHeight := 13;
  cbText.TabOrder := 1;
  cbText.OnClick := @cbTextClick;
  cbText.Items.Add('Icons + Selective Text');
  cbText.Items.Add('Icons');
  cbText.Items.Add('Icons + Text');
  cbText.Items.Add('Text');

  cbIcon := TCubxComboBox.Create(Self);
  cbIcon.Parent := CubxGroupBox1;
  cbIcon.Left := 6;
  cbIcon.Top := 114;
  cbIcon.Width := 149;
  cbIcon.Height := 21;
  cbIcon.Style := csDropDownList;
  cbIcon.ItemHeight := 13;
  cbIcon.TabOrder := 2;
  cbIcon.Items.Add('Large images');
  cbIcon.Items.Add('Small images');

  cbTextLabel := TCubxLabel.Create(Self);
  cbTextLabel.Parent := CubxGroupBox1;
  cbTextLabel.Left := 6;
  cbTextLabel.Top := 45;
  cbTextLabel.Width := 68;
  cbTextLabel.Height := 23;
  cbTextLabel.Caption := 'T&ext Options';
  { NOTE: the dfm FocusControl wiring is dropped - the port label
    keeps FocusControl for API parity only (its consumer handler was
    dropped with pass 4). }

  cbIconLabel := TCubxLabel.Create(Self);
  cbIconLabel.Parent := CubxGroupBox1;
  cbIconLabel.Left := 6;
  cbIconLabel.Top := 95;
  cbIconLabel.Width := 67;
  cbIconLabel.Height := 23;
  cbIconLabel.Caption := '&Icon Options';

  checkVisible := TCubxCheckBox.Create(Self);
  checkVisible.Parent := CubxGroupBox1;
  checkVisible.Left := 6;
  checkVisible.Top := 21;
  checkVisible.Width := 57;
  checkVisible.Height := 25;
  checkVisible.Caption := '&Visible';
  checkVisible.TabOrder := 0;
  checkVisible.OnClick := @checkVisibleClick;

  CubxGroupBox2 := TCubxGroupBox.Create(Self);
  CubxGroupBox2.Parent := CubxTabSheet1;
  CubxGroupBox2.Left := 151;
  CubxGroupBox2.Top := 198;
  CubxGroupBox2.Width := 161;
  CubxGroupBox2.Height := 49;
  CubxGroupBox2.Caption := '&Skins';
  CubxGroupBox2.Anchors := [akRight, akBottom];
  CubxGroupBox2.TabOrder := 2;

  cbSkins := TCubxComboBox.Create(Self);
  cbSkins.Parent := CubxGroupBox2;
  cbSkins.Left := 6;
  cbSkins.Top := 20;
  cbSkins.Width := 149;
  cbSkins.Height := 21;
  cbSkins.Style := csDropDownList;
  cbSkins.ItemHeight := 13;
  cbSkins.TabOrder := 0;
  cbSkins.OnClick := @cbSkinsClick;

  lbToolbars := TCubxCheckListBox.Create(Self);
  lbToolbars.Parent := CubxTabSheet1;
  lbToolbars.Left := 8;
  lbToolbars.Top := 8;
  lbToolbars.Width := 134;
  lbToolbars.Height := 239;
  lbToolbars.Anchors := [akLeft, akTop, akRight, akBottom];
  lbToolbars.TabOrder := 0;
  lbToolbars.OnClick := @lbToolbarsClick;
  lbToolbars.OnClickCheck := @lbToolbarsClickCheck;

  { Shortcuts page }
  CubxPanel5 := TCubxPanel.Create(Self);
  CubxPanel5.Parent := CubxTabSheet2;
  CubxPanel5.Left := 8;
  CubxPanel5.Top := 225;
  CubxPanel5.Width := 223;
  CubxPanel5.Height := 22;
  CubxPanel5.Anchors := [akLeft, akRight, akBottom];
  CubxPanel5.TabOrder := 1;
  CubxPanel5.HotTrack := True;

  { NOTE (quirk): the dfm wraps the hot-key control in a plain panel
    with no bevel; mirrored. }
  Panel1 := TPanel.Create(Self);
  Panel1.Parent := CubxPanel5;
  Panel1.Left := 2;
  Panel1.Top := 2;
  Panel1.Width := 219;
  Panel1.Height := 18;
  Panel1.Align := alClient;
  Panel1.BevelOuter := bvNone;
  Panel1.TabOrder := 0;

  HotKey1 := TCubxHotKey.Create(Self);
  HotKey1.Parent := Panel1;
  { NOTE (quirk): the dfm geometry is negative (the control overhangs
    the wrapper panel); mirrored. }
  HotKey1.Left := -2;
  HotKey1.Top := -2;
  HotKey1.Width := 225;
  HotKey1.Height := 21;
  HotKey1.Anchors := [akLeft, akTop, akRight, akBottom];
  HotKey1.TabOrder := 0;

  ChangeShortcut := TCubxButton.Create(Self);
  ChangeShortcut.Parent := CubxTabSheet2;
  ChangeShortcut.Left := 237;
  ChangeShortcut.Top := 224;
  ChangeShortcut.Width := 75;
  ChangeShortcut.Height := 25;
  ChangeShortcut.Caption := 'C&hange';
  ChangeShortcut.Anchors := [akRight, akBottom];
  ChangeShortcut.TabOrder := 2;
  ChangeShortcut.OnClick := @ChangeShortcutClick;

  lbShortcuts := TCubxListBox.Create(Self);
  lbShortcuts.Parent := CubxTabSheet2;
  lbShortcuts.Left := 8;
  lbShortcuts.Top := 8;
  lbShortcuts.Width := 306;
  lbShortcuts.Height := 206;
  lbShortcuts.Anchors := [akLeft, akTop, akRight, akBottom];
  lbShortcuts.TabOrder := 0;
  lbShortcuts.OnClick := @lbShortcutsClick;
  lbShortcuts.OnDrawItem := @lbShortcutsDrawItem;

  { Commands page }
  CubxLabel3 := TCubxLabel.Create(Self);
  CubxLabel3.Parent := CubxTabSheet3;
  CubxLabel3.Left := 8;
  CubxLabel3.Top := 211;
  CubxLabel3.Width := 306;
  CubxLabel3.Height := 44;
  CubxLabel3.Caption :=
    'To add command buttons, drag and drop commands onto a toolbar. ' +
    'To remove command buttons, drag them off the toolbar and drop ' +
    'them on the commands list.';
  CubxLabel3.Anchors := [akLeft, akRight, akBottom];
  CubxLabel3.AutoSize := False;
  CubxLabel3.Wrapping := twWrap;

  lbCommands := TCubxListBox.Create(Self);
  lbCommands.Parent := CubxTabSheet3;
  lbCommands.Left := 8;
  lbCommands.Top := 8;
  lbCommands.Width := 306;
  lbCommands.Height := 200;
  lbCommands.Anchors := [akLeft, akTop, akRight, akBottom];
  lbCommands.DragMode := dmAutomatic;
  lbCommands.TabOrder := 0;
  lbCommands.OnDragDrop := @lbCommandsDragDrop;
  lbCommands.OnDragOver := @lbCommandsDragOver;
  lbCommands.OnDrawItem := @lbCommandsDrawItem;
  lbCommands.OnEndDrag := @lbCommandsEndDrag;
  lbCommands.OnStartDrag := @lbCommandsStartDrag;

  { Close panel }
  ClosePanel := TCubxPanel.Create(Self);
  ClosePanel.Parent := Self;
  ClosePanel.Align := alBottom;
  ClosePanel.Height := 35;
  ClosePanel.TabOrder := 1;
  ClosePanel.Borders := False;
  ClosePanel.TBXStyleBackground := True;

  CloseButton := TCubxButton.Create(Self);
  CloseButton.Parent := ClosePanel;
  CloseButton.Left := 240;
  CloseButton.Top := 4;
  CloseButton.Width := 78;
  CloseButton.Height := 25;
  CloseButton.Caption := '&Close';
  CloseButton.Anchors := [akRight, akBottom];
  CloseButton.TabOrder := 0;
  CloseButton.OnClick := @CloseButtonClick;

  ResetButton := TCubxButton.Create(Self);
  ResetButton.Parent := ClosePanel;
  ResetButton.Left := 7;
  ResetButton.Top := 4;
  ResetButton.Width := 130;
  ResetButton.Height := 25;
  ResetButton.Caption := '&Default Options';
  ResetButton.TabOrder := 1;
  ResetButton.OnClick := @ResetButtonClick;

  CubxTabControl1.ActiveTabIndex := 0;

  { Folded create-handler body (the legacy design streams OnCreate from
    the dfm). }
  FCustomizerImages := Customizer.Images;

  ClosePanel.Visible := not Embedded;

  { Hide the Icon Options combobox if necessary }
  if not Assigned(Customizer.OnIconOptionsChange) then begin
    cbIconLabel.Visible := False;
    cbIcon.Visible := False;
  end;

  { NOTE: the legacy design's listing call also carries the Delphi styles;
    the style list stays empty (design decision 2), so the listing is
    the manager's skins only. }
  CubxSkinManager.GetSkinsAndDelphiStyles(cbSkins.Items);
  cbSkins.ItemIndex := cbSkins.Items.IndexOf(
    CubxSkinManager.CurrentSkinName);
end;

procedure TCubxCustomizeForm.FormShow(Sender: TObject);
begin
  CubxTabControl1.ActiveTabIndex := 0;

  if Assigned(FCustomizerImages) then begin
    { NOTE (decision 4): the legacy design copies the customizer image list
      into an internal virtual image list so the glyphs are DPI-scaled
      to this form; the port tree has no virtual image list mechanism,
      so the list is used as-is. }
    lbCommands.ItemHeight := FCustomizerImages.Height +
      CubxPPIScale(4, CubxGetControlDPI(Self));
    lbShortcuts.ItemHeight := lbCommands.ItemHeight;
  end;
end;

procedure TCubxCustomizeForm.FormKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
var
  I: Integer;
begin
  { Allow to change the tab index using Ctrl+Tab and Shift+Ctrl+Tab }
  { NOTE (quirk): the boundary checks wrap the wrong way at the ends
    (the forward wrap lands on the previous page); mirrored. }
  if Key = VK_TAB then
    if Shift = [ssCtrl] then begin
      I := CubxTabControl1.ActiveTabIndex;
      if I + 1 < CubxTabControl1.PagesCount then
        CubxTabControl1.ActiveTabIndex := I + 1
      else
        CubxTabControl1.ActiveTabIndex := I - 1
    end
    else
      if Shift = [ssCtrl, ssShift] then begin
        I := CubxTabControl1.ActiveTabIndex;
        if I - 1 > -1 then
          CubxTabControl1.ActiveTabIndex := I - 1
        else
          CubxTabControl1.ActiveTabIndex := I + 1;
      end;
end;

procedure TCubxCustomizeForm.KeyDown(var Key: Word;
  Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  { NOTE (quirk): the legacy design wires this handler through the dfm's
    OnKeyDown event; the base class overrides KeyDown without chaining
    to the ancestor implementation (the mirrored KeyUp bug) and the
    LCL fires OnKeyDown only from that virtual - so the dfm wiring is
    dead in the legacy design. The port calls the handler explicitly from
    the override so the Ctrl+Tab page cycling works. }
  FormKeyDown(Self, Key, Shift);
end;

procedure TCubxCustomizeForm.FormResize(Sender: TObject);
begin
  if CubxTabControl1.ActiveTabIndex = 2 then
    lbShortcuts.Invalidate;
end;

procedure TCubxCustomizeForm.CloseButtonClick(Sender: TObject);
begin
  Close;
end;

procedure TCubxCustomizeForm.DoFillCommands(ToolbarList, ItemList,
  ShortcutsList: TStringList);
var
  I: Integer;
  TB: TCubxSkinToolbar;
begin
  lbToolbars.Items.Assign(ToolbarList);
  lbCommands.Items.Assign(ItemList);
  lbShortcuts.Items.Assign(ShortcutsList);
  { Setup the Toolbars check list }
  for I := 0 to lbToolbars.Count - 1 do begin
    TB := lbToolbars.Items.Objects[I] as TCubxSkinToolbar;
    if TB.Visible then
      lbToolbars.State[I] := cbChecked;
  end;
  if lbToolbars.Count > 0 then begin
    lbToolbars.ItemIndex := 0;
    lbToolbarsClick(nil);
  end;
end;

procedure TCubxCustomizeForm.DoSkinChange;
begin
  inherited;
  { NOTE: the legacy design resolves the non-skin color through the style
    services; the port synthesizes it through the engine themed
    system-color helper (design decisions 3/4). }
  if CubxSkinManager.GetSkinType(Self) = sknSkin then
    ClosePanel.Color := CubxSkinManager.CurrentSkin.ColorBtnFace
  else
    ClosePanel.Color := CubxThemedGetSystemColor(clBtnFace);
end;

// ===========================================================================
{ Toolbars tab }
// ===========================================================================

procedure TCubxCustomizeForm.lbToolbarsClick(Sender: TObject);
var
  I: Integer;
  TB: TCubxCustomToolbar;
begin
  I := lbToolbars.ItemIndex;
  if I > -1 then begin
    TB := lbToolbars.Items.Objects[I] as TCubxCustomToolbar;
    checkVisible.Checked := TB.Visible;
    if TB is TCubxSkinToolbar then
      cbText.ItemIndex := Ord(TCubxSkinToolbar(TB).DisplayMode)
    else
      cbText.ItemIndex := -1;
  end;
end;

procedure TCubxCustomizeForm.lbToolbarsClickCheck(Sender: TObject);
var
  I: Integer;
  TB: TCubxCustomToolbar;
begin
  I := lbToolbars.ItemIndex;
  if I > -1 then begin
    TB := lbToolbars.Items.Objects[I] as TCubxCustomToolbar;
    TB.Visible := lbToolbars.Checked[I];
  end;
end;

procedure TCubxCustomizeForm.ResetButtonClick(Sender: TObject);
begin
  Customizer.Reset;
  FillCommands;
end;

procedure TCubxCustomizeForm.checkVisibleClick(Sender: TObject);
var
  I: Integer;
begin
  I := lbToolbars.ItemIndex;
  if I > -1 then begin
    lbToolbars.Checked[I] := checkVisible.Checked;
    lbToolbarsClickCheck(nil);
  end;
end;

procedure TCubxCustomizeForm.cbTextClick(Sender: TObject);
var
  I: Integer;
  TB: TCubxSkinToolbar;
begin
  I := lbToolbars.ItemIndex;
  if (I > -1) and (cbText.ItemIndex > -1) then
    if lbToolbars.Items.Objects[I] is TCubxSkinToolbar then begin
      TB := lbToolbars.Items.Objects[I] as TCubxSkinToolbar;
      TB.DisplayMode := TCubxToolbarDisplayMode(cbText.ItemIndex);
    end;
end;

procedure TCubxCustomizeForm.cbSkinsClick(Sender: TObject);
var
  S: string;
begin
  if cbSkins.ItemIndex = -1 then Exit;
  S := cbSkins.Text;
  { NOTE: the legacy design first applies the picked Delphi style; that
    backend drops (design decision 2), so the skin switch stands
    alone. }
  CubxSkinManager.SetSkin(S);
end;

// ===========================================================================
{ Commands tab }
// ===========================================================================

procedure TCubxCustomizeForm.lbCommandsStartDrag(Sender: TObject;
  var DragObject: TDragObject);
var
  L: TCubxListBox;
  I: Integer;
  Item: TCubxItem;
  Sep: TCubxSeparatorItem;
begin
  L := Sender as TCubxListBox;
  I := L.ItemIndex;
  if I > -1 then begin
    if I = 0 then begin
      { When dragging the separator item use the first one available,
        or create one }
      if FSeparatorList.Count = 0 then begin
        Sep := CubxCreateUniqueSeparator(False);
        Customizer.Items.Add(Sep);
        FSeparatorList.AddObject(Sep.Name, Sep);
      end;
      Item := FSeparatorList.Objects[0] as TCubxItem;
    end
    else
      if (I = 1) and Customizer.BlankSeparators then begin
        { When dragging the blank separator item use the first one
          available, or create one }
        if FBlankSeparatorList.Count = 0 then begin
          Sep := CubxCreateUniqueSeparator(True);
          Customizer.Items.Add(Sep);
          FBlankSeparatorList.AddObject(Sep.Name, Sep);
        end;
        Item := FBlankSeparatorList.Objects[0] as TCubxItem;
      end
      else
        Item := L.Items.Objects[I] as TCubxItem;
    DragObject := TCubxItemDragObject.Create(L, Item);
  end;
end;

procedure TCubxCustomizeForm.lbCommandsEndDrag(Sender, Target: TObject;
  X, Y: Integer);
var
  Accepted: Boolean;
  I: Integer;
begin
  { When dropping an item on a toolbar we must remove the item from
    the list }
  Accepted := Assigned(Target) and (Target <> Sender);
  if Accepted then begin
    I := lbCommands.ItemIndex;
    if I > -1 then
      if I = 0 then
        FSeparatorList.Delete(0)
      else
        if (I = 1) and Customizer.BlankSeparators then
          FBlankSeparatorList.Delete(0)
        else
          lbCommands.Items.Delete(I);
  end;
end;

procedure TCubxCustomizeForm.lbCommandsDragOver(Sender, Source: TObject;
  X, Y: Integer; State: TDragState; var Accept: Boolean);
begin
  Accept := Assigned(Source) and (Source is TCubxItemDragObject);
end;

procedure TCubxCustomizeForm.lbCommandsDragDrop(Sender, Source: TObject;
  X, Y: Integer);
var
  OrigItem: TCubxItem;
  WS: string;
begin
  if Assigned(Source) and (Source is TCubxItemDragObject) and
    (TCubxItemDragObject(Source).SourceControl <> Sender) then
  begin
    OrigItem := TCubxItemDragObject(Source).SouceItem;
    { Remove the item from its parent }
    OrigItem.Parent.Remove(OrigItem);
    { Add the item to the Customizer.Items property }
    Customizer.Items.Add(OrigItem);
    WS := string(CubxCustomizerGetWideCaption(OrigItem));
    { Add the item entry in the commands list }
    if OrigItem is TCubxSeparatorItem then begin
      if Customizer.BlankSeparators and
        TCubxSeparatorItem(OrigItem).Blank then
        { Insert the blank separator in the first position }
        FBlankSeparatorList.InsertObject(0, WS, OrigItem)
      else
        { Insert the separator in the first position }
        FSeparatorList.InsertObject(0, WS, OrigItem)
    end
    else
      lbCommands.AddItem(WS, OrigItem);
  end;
end;

procedure TCubxCustomizeForm.lbCommandsDrawItem(Sender: TObject;
  ACanvas: TCanvas; var ARect: TRect; Index: Integer;
  const State: TOwnerDrawState; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  if PaintStage = pstPrePaint then begin
    PaintDefault := False;
    if Index = 0 then begin
      { Draw the separator }
      CubxDrawXPText(ACanvas, SCubxCustomizerFormSeparator, ARect,
        DT_SINGLELINE or DT_CENTER or DT_VCENTER);
    end
    else
      if (Index = 1) and Customizer.BlankSeparators then begin
        { Draw the blank separator }
        CubxDrawXPText(ACanvas, SCubxCustomizerFormBlankSeparator,
          ARect, DT_SINGLELINE or DT_CENTER or DT_VCENTER);
      end
      else
        CubxDrawListboxItem(Sender as TCubxListBox, Index, ARect, State,
          False, FCustomizerImages);
  end;
end;

// ===========================================================================
{ Shortcuts tab }
// ===========================================================================

procedure TCubxCustomizeForm.lbShortcutsClick(Sender: TObject);
var
  Item: TCubxItem;
begin
  if lbShortcuts.ItemIndex > -1 then begin
    Item := lbShortcuts.Items.Objects[lbShortcuts.ItemIndex]
      as TCubxItem;
    HotKey1.HotKey := Item.ShortCut;
  end;
end;

procedure TCubxCustomizeForm.lbShortcutsDrawItem(Sender: TObject;
  ACanvas: TCanvas; var ARect: TRect; Index: Integer;
  const State: TOwnerDrawState; const PaintStage: TCubxPaintStage;
  var PaintDefault: Boolean);
begin
  if PaintStage = pstPrePaint then begin
    PaintDefault := False;
    CubxDrawListboxItem(Sender as TCubxListBox, Index, ARect, State,
      True, FCustomizerImages);
  end;
end;

procedure TCubxCustomizeForm.ChangeShortcutClick(Sender: TObject);
var
  Item, F: TCubxItem;
  { NOTE: the legacy design builds the dialog strings in its native string
    type; the port tree is AnsiString based, so the message goes
    through wide intermediates before the wide API cast. }
  WS, WS2: WideString;
  T: TShortCut;
  I: Integer;
  { NOTE: the legacy design spells this local "ChangeShortCut" - it
    duplicates the button field name (case-insensitive) and the
    compiler rejects the shadow, so the port prefixes it (the
    check-list-box AState precedent). }
  AChangeShortCut: Boolean;
begin
  if lbShortcuts.ItemIndex < 0 then Exit;
  T := HotKey1.HotKey;
  Item := lbShortcuts.Items.Objects[lbShortcuts.ItemIndex] as TCubxItem;

  AChangeShortCut := True;

  if T <> 0 then begin
    { Find if the shortcut is already being used }
    for I := 0 to lbShortcuts.Count - 1 do begin
      F := lbShortcuts.Items.Objects[I] as TCubxItem;
      if F.ShortCut = T then begin
        WS := WideString(Format(SCubxCustomizerFormChangeShortcut,
          [string(CubxCustomizerGetWideCaption(F)),
           string(CubxCustomizerGetWideCaption(Item))]));
        WS2 := SCubxCustomizerFormChangeShortcutTitle;
        AChangeShortCut := MessageBoxW(Handle, PWideChar(WS),
          PWideChar(WS2), MB_APPLMODAL + MB_ICONWARNING + MB_OKCANCEL +
          MB_DEFBUTTON1) = IDOK;
        if AChangeShortCut then
          if Assigned(F.Action) and (F.Action is TAction) then
            TAction(F.Action).ShortCut := 0
          else
            F.ShortCut := 0;

        Break;
      end;
    end;
  end;

  if AChangeShortCut then begin
    if Assigned(Item.Action) and (Item.Action is TAction) then
      TAction(Item.Action).ShortCut := T
    else
      Item.ShortCut := T;
    lbShortcuts.Invalidate;
  end;
end;

end.