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

unit CubxCustomizer;

{$mode objfpc}{$H+}

{ ---------------------------------------------------------------------------
  CubxCustomizer - the customization engine: the customizer component (the
  items root + the layout/shortcut/reset-state persistence + the customize
  form lifecycle), the abstract customize-form base and the ini/registry
  string-list + layout/item persistence routines (phase 7 - pass 7.1
  ships the interface, the support routines and the form base; see the
  site NOTEs).

  Port notes (details in the architecture notes):
  - Pass split: pass 7.1 ships the full interface, the support
    routines and the customize-form base bodies; pass 7.2 ships the
    concrete 3-tab customize form (its own unit); pass 7.3 ships the
    customizer bodies (form lifecycle, persistence overload families,
    Reset).
  - Registry persistence (decision-3 fallback): the legacy design funnels
    its registry overloads through a registry-backed ini file whose key
    navigation (current-path capture + subkey open + restore) has no
    FCL counterpart - FCL's TRegistry resolves relative keys against
    the current path and closing a key clears it - so the five registry
    overloads and the registry branches of the layout routines are
    dropped; the standalone Reg string-list routines stay (TRegistry
    direct). The CubxDock precedent replaced the same pattern with
    direct registry access.
  - The legacy design's application main-window shortcuts processor is
    dropped: LCL has no main-window hook and neither target message is
    ever dispatched by LCL (semantic no-op).
  - The skin-engine call sites are ported (pass 8.6): the save/load
    sites carry the skin name through the manager; the legacy design's
    style branch drops with the style backend. The skin notification
    plumbing stays.
  - The legacy design's tree is Unicode-string native; the port tree is
    AnsiString based, so the wide caption routine converts explicitly
    (its signature stays wide).
  - Mirrored quirks: the customize-form KeyDown handler calls the
    inherited KeyUp (legacy design bug); the owner casts are unguarded; the
    shortcut quoting branches are dead code in both trees.
  --------------------------------------------------------------------------- }

interface

{ NOTE (gap decision 10): the legacy design's Delphi-era evaluation/if-end
  directives are dropped; the port relies on the compiler defaults. }

uses
  Windows, SysUtils, Classes, Controls, Forms, IniFiles, ImgList,
  LMessages, CubxCommon, CubxItem, CubxSkins, CubxToolbar;

type
  TCubxCustomizer = class;

  { Menu bar shortcuts: a plain string list carrying the menu bar name
    (the list objects hold the menu bar items). }
  TCubxMenuBarShortcuts = class(TStringList)
  private
    FMenuBarName: string;
  public
    property MenuBarName: string read FMenuBarName write FMenuBarName;
  end;

  { Abstract customize-form base: the working sets, the fill pipeline
    and the embedded-mode flag. The concrete form lands with pass 7.2
    (a separate unit). }
  TCubxCustomCustomizeForm = class(TForm)
  private
    FEmbedded: Boolean;
  protected
    FCustomizer: TCubxCustomizer;
    FToolbarList: TStringList;
    FItemList: TStringList;
    FShortcutList: TStringList;
    FSeparatorList: TStringList;
    FBlankSeparatorList: TStringList;
    procedure DoFillCommands(ToolbarList, ItemList, ShortcutsList:
      TStringList); virtual; abstract;
    procedure DoShow; override;
    procedure DoClose(var CloseAction: TCloseAction); override;
    procedure DoIconOptionsChange(UseSmallImages: Boolean); virtual;
    procedure DoSkinChange; virtual;
    procedure FillCommands;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    { NOTE: the legacy design keeps this constructor non-virtual (the
      concrete form relies on the dfm resource loading); the port
      builds the layout in code and the concrete form lands in its
      own unit (pass 7.2), so the constructor is virtual and the
      concrete form overrides it. }
    constructor Create(AOwner: TCubxCustomizer;
      EmbeddedParent: TWinControl); reintroduce; virtual;
    destructor Destroy; override;
    property Customizer: TCubxCustomizer read FCustomizer;
    property Embedded: Boolean read FEmbedded;
  end;

  TCubxCustomizeFormClass = class of TCubxCustomCustomizeForm;

  TCubxGetCustomizeFormClassEvent = procedure(Sender: TObject;
    var CustomizeFormClass: TCubxCustomizeFormClass) of object;
  TCubxExtraOptionsEvent = procedure(Sender: TObject;
    ExtraOptions: TStringList) of object;
  TCubxLayoutExtraOptionsEvent = procedure(Sender: TObject;
    LayoutName: string; ExtraOptions: TStringList) of object;
  TCubxIconOptionsChangeEvent = procedure(Sender: TObject;
    Toolbar: TCubxCustomToolbar; UseSmallImages: Boolean) of object;
  TCubxAcceptItemEvent = procedure(Sender: TObject; AItem: TCubxItem;
    var Accept: Boolean) of object;

  { Customizer component: owns the items root, the optional menu bar
    legacy design, the customize form and the layout/shortcut/reset-state
    lists. }
  TCubxCustomizer = class(TComponent, ICubxItems)
  private
    FLayouts: TStringList;
    FResetState: TStringList;
    FBlankSeparators: Boolean;
    FItems: TCubxRootItem;
    FCustomizeForm: TCubxCustomCustomizeForm;
    FMenuBar: TCubxCustomToolbar;
    FShowing: Boolean;
    FSaveFormState: Boolean;
    FOnShow: TNotifyEvent;
    FOnClose: TNotifyEvent;
    FOnCreateCustomizeForm: TNotifyEvent;
    FOnGetCustomizeForm: TCubxGetCustomizeFormClassEvent;
    FOnLoad: TCubxExtraOptionsEvent;
    FOnSave: TCubxExtraOptionsEvent;
    FOnLayoutLoad: TCubxLayoutExtraOptionsEvent;
    FOnLayoutSave: TCubxLayoutExtraOptionsEvent;
    FOnGetShortcutsList: TCubxAcceptItemEvent;
    FOnIconOptionsChange: TCubxIconOptionsChangeEvent;
    FOnSkinChange: TNotifyEvent;
    function GetItems: TCubxItem;  // For the ICubxItems interface
    function GetImages: TCustomImageList;
    procedure SetImages(Value: TCustomImageList);
    procedure SetMenuBar(const Value: TCubxCustomToolbar);
    procedure SaveResetState(ShortcutsList: TCubxMenuBarShortcuts);
    procedure WMSkinChange(var Message: TLMessage);
      message WM_CUBXSKINCHANGE;
  protected
    function DoGetShortcutsList(AItem: TCubxItem): Boolean; virtual;
    procedure DoIconOptionsChange(Toolbar: TCubxCustomToolbar;
      UseSmallImages: Boolean); virtual;
    procedure DoLoad(ExtraOptions: TStringList); virtual;
    procedure DoSave(ExtraOptions: TStringList); virtual;
    procedure DoLayoutLoad(LayoutName: string;
      ExtraOptions: TStringList); virtual;
    procedure DoLayoutSave(LayoutName: string;
      ExtraOptions: TStringList); virtual;
    procedure DoSkinChange; virtual;
    procedure GetChildren(Proc: TGetChildProc; Root: TComponent); override;
    function GetCustomizeFormClass: TCubxCustomizeFormClass; virtual;
    procedure GetShortcutList(ShortcutsList: TStringList);
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
    procedure SetupForm; virtual;
    procedure ValidateContainer(AComponent: TComponent); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Show;
    procedure ShowEmbedded(AParent: TWinControl = nil);
    procedure Close;
    { NOTE (gap decision 3 fallback): the legacy design also carries a
      registry overload for each family below (RootKey + base key);
      dropped together with the registry branches - see the unit header. }
    procedure Load(IniFile: TCustomIniFile;
      LoadLastLayout: Boolean = True); overload;
    procedure Load(OptionsList: TStrings;
      LoadLastLayout: Boolean = True); overload;
    procedure Load(const Filename: string;
      LoadLastLayout: Boolean = True); overload;
    procedure Save(IniFile: TCustomIniFile;
      SaveLastLayout: Boolean = True); overload;
    procedure Save(OptionsList: TStrings;
      SaveLastLayout: Boolean = True); overload;
    procedure Save(const Filename: string;
      SaveLastLayout: Boolean = True); overload;
    procedure Reset;
    procedure LoadLayout(IniFile: TCustomIniFile;
      LayoutName: string); overload;
    procedure LoadLayout(OptionsList: TStrings;
      LayoutName: string); overload;
    procedure LoadLayout(const Filename, LayoutName: string); overload;
    procedure SaveLayout(IniFile: TCustomIniFile;
      LayoutName: string); overload;
    procedure SaveLayout(OptionsList: TStrings;
      LayoutName: string); overload;
    procedure SaveLayout(const Filename, LayoutName: string); overload;
    function DeleteLayout(IniFile: TCustomIniFile;
      LayoutName: string): Boolean; overload;
    function DeleteLayout(OptionsList: TStrings;
      LayoutName: string): Boolean; overload;
    function DeleteLayout(const Filename, LayoutName: string): Boolean;
      overload;
    property CustomizeForm: TCubxCustomCustomizeForm read FCustomizeForm;
    property Layouts: TStringList read FLayouts;
    property Showing: Boolean read FShowing;
  published
    property BlankSeparators: Boolean read FBlankSeparators
      write FBlankSeparators default False;
    property Images: TCustomImageList read GetImages write SetImages;
    property Items: TCubxRootItem read FItems;
    property MenuBar: TCubxCustomToolbar read FMenuBar write SetMenuBar;
    property SaveFormState: Boolean read FSaveFormState
      write FSaveFormState default True;
    property OnShow: TNotifyEvent read FOnShow write FOnShow;
    property OnClose: TNotifyEvent read FOnClose write FOnClose;
    property OnCreateCustomizeForm: TNotifyEvent
      read FOnCreateCustomizeForm write FOnCreateCustomizeForm;
    property OnGetCustomizeForm: TCubxGetCustomizeFormClassEvent
      read FOnGetCustomizeForm write FOnGetCustomizeForm;
    property OnGetShortcutsList: TCubxAcceptItemEvent
      read FOnGetShortcutsList write FOnGetShortcutsList;
    property OnLoad: TCubxExtraOptionsEvent read FOnLoad write FOnLoad;
    property OnSave: TCubxExtraOptionsEvent read FOnSave write FOnSave;
    property OnLayoutLoad: TCubxLayoutExtraOptionsEvent
      read FOnLayoutLoad write FOnLayoutLoad;
    property OnLayoutSave: TCubxLayoutExtraOptionsEvent
      read FOnLayoutSave write FOnLayoutSave;
    property OnIconOptionsChange: TCubxIconOptionsChangeEvent
      read FOnIconOptionsChange write FOnIconOptionsChange;
    property OnSkinChange: TNotifyEvent read FOnSkinChange write
      FOnSkinChange;
  end;

{ Ini/Reg }
procedure CubxIniEraseSection(IniFile: TCustomIniFile; Section: string;
  EraseKeysOnly: Boolean);
procedure CubxIniSaveStringList(IniFile: TCustomIniFile; Section: string;
  L: TStringList);
procedure CubxIniLoadStringList(IniFile: TCustomIniFile; Section: string;
  L: TStringList);
procedure CubxRegSaveStringList(L: TStringList; const RootKey: HKEY;
  const BaseRegistryKey: string);
procedure CubxRegLoadStringList(L: TStringList; const RootKey: HKEY;
  const BaseRegistryKey: string);

{ Layouts }
procedure CubxLoadFormState(Form: TCustomForm; OptionsList: TStrings);
procedure CubxSaveFormState(Form: TCustomForm; OptionsList: TStrings);
procedure CubxLoadLayoutList(IniFile: TCustomIniFile; L: TStringList);
procedure CubxLoadLayout(const OwnerComponent: TComponent;
  IniFile: TCustomIniFile; LayoutName: string;
  ExtraOptions: TStringList = nil);
procedure CubxSaveLayout(const OwnerComponent: TComponent;
  IniFile: TCustomIniFile; LayoutName: string;
  ExtraOptions: TStringList = nil);

{ Items }
procedure CubxLoadItems(const OwnerComponent: TComponent;
  IniFile: TCustomIniFile;
  ShortcutsList: TCubxMenuBarShortcuts = nil;
  ExtraOptions: TStringList = nil);
procedure CubxSaveItems(const OwnerComponent: TComponent;
  IniFile: TCustomIniFile;
  ShortcutsList: TCubxMenuBarShortcuts = nil;
  ExtraOptions: TStringList = nil);

{ Misc }
function CubxCustomizerGetWideCaption(Item: TCubxItem): WideString;
function CubxCreateUniqueSeparator(Blank: Boolean): TCubxSeparatorItem;

implementation

uses
  TypInfo, Registry, ActnList, LCLProc,
  CubxDpi, CubxDock, CubxTabs, CubxSkinItems, CubxEditors,
  { NOTE: the concrete customize form is consumed implementation-only
    (the GetCustomizeFormClass wiring) - the interface section stays
    free of it. }
  CubxCustomizerForm;

type
  { Cross-unit protected access helpers (the cross-unit access rule): the root
    item's child enumeration and the item style flag are protected on
    the item base, and the tab toolbar's active-index field is
    protected there. The first two helpers are consumed by the
    customizer bodies below; they were declared with the interface so
    the access surface ships with the unit. }
  TCubxRootItemAccess = class(TCubxRootItem);
  TCubxItemAccess = class(TCubxItem);
  TCubxTabToolbarAccess = class(TCubxTabToolbar);

{ Constants for the customizer-specific ini/registry values. Do not
  localize! NOTE (pass split): the legacy design keeps some of these in
  its item unit's interface section; the port keeps them all
  implementation-local (no other consumer exists in the port tree). }
const
  SCubxCustomizerRepeatedInstance =
    'There''s already another instance of TCubxCustomizer';
  SCubxCustomizerInvalidParent =
    'TCubxCustomizer must be dropped only on a Form or on a Frame';
  rvLastLayout = 'LastLayout';
  rvExtraOptions = 'ExtraOptions';
  rvLayoutList = 'Layouts';
  rvItemsList = 'Items';
  rvCount = 'Count';
  { NOTE: the skin constant pairs with the save/load call sites (pass
    8.6): rvSkin carries the skin name. }
  rvSkin = 'Skin';
  rvMainFormWindowState = 'MainForm.WindowState';
  rvMainFormBounds = 'MainForm.Bounds';
  rvMainFormRestoreBounds = 'MainForm.RestoreBounds';
  rvSeparator = '--[Separator]--';
  rvBlankSeparator = '--[Blank Separator]--';
  rvUniqueSeparatorPrefix = 'CustomizerUniqueSeparator';
  rvUniqueBlankSeparatorPrefix = 'CustomizerUniqueBlankSeparator';
  { NOTE (gap decision 11): the legacy design reads this constant from its
    item unit; the port mirrors it as a local constant (the same value
    the toolbar unit already carries locally). }
  rvDPI = 'DPI';

{ ---------------------------------------------------------------- }
{ Helpers                                                          }
{ ---------------------------------------------------------------- }

{ NOTE (gap decision 8): the five routines below were never ported from
  the legacy design tree (they live in the legacy design's item/skins units and
  had no consumer before this phase); the port synthesizes equivalents
  here, implementation-local - no other consumer exists in the port
  tree. The legacy design's accelerator-stripping helper already exists in
  the port and is reused. }

procedure CubxGetAllItems(AParentItem: TCubxItem; ItemsList: TStringList;
  ClearFirst: Boolean = True);
{ Returns the items, subitems and linked items of AParentItem: the list
  Strings hold the item names, the list Objects the item references. }

  procedure Iterate(AParentItem: TCubxItem; LinkDepth: Integer);
  var
    I: Integer;
    NewParentItem, Item: TCubxItem;
  begin
    NewParentItem := AParentItem;
    if Assigned(NewParentItem.LinkSubitems) then begin
      NewParentItem := NewParentItem.LinkSubitems;
      Inc(LinkDepth);
      if LinkDepth > 25 then
        Exit;  { Prevent infinite link recursion }
    end;
    for I := 0 to NewParentItem.Count - 1 do begin
      Item := NewParentItem.Items[I];
      ItemsList.AddObject(Item.Name, Item);
      Iterate(Item, LinkDepth);
    end;
  end;

begin
  if ClearFirst then
    ItemsList.Clear;
  Iterate(AParentItem, 0);
end;

procedure CubxCustomizeAllToolbars(AParentComponent: TComponent;
  Reset: Boolean);
var
  I: Integer;
  TB: TCubxSkinToolbar;
begin
  if Assigned(AParentComponent) then begin
    for I := 0 to AParentComponent.ComponentCount - 1 do
      if AParentComponent.Components[I] is TCubxSkinToolbar then begin
        TB := AParentComponent.Components[I] as TCubxSkinToolbar;
        if Reset then
          TB.EndCustomize
        else
          TB.BeginCustomize;
      end;
  end;
end;

function CubxStripShortcut(S: string): string;
var
  P: Integer;
begin
  Result := S;
  P := Pos(#9, Result);
  if P <> 0 then
    SetLength(Result, P - 1);
end;

function CubxRectToString(R: TRect): string;
begin
  Result := Format('%d, %d, %d, %d', [R.Left, R.Top, R.Right, R.Bottom]);
end;

function CubxStringToRect(S: string; out R: TRect): Boolean;
var
  L: TStringList;
begin
  Result := False;
  R := Rect(0, 0, 0, 0);
  L := TStringList.Create;
  try
    L.CommaText := S;
    if L.Count = 4 then begin
      R.Left := StrToIntDef(L[0], 0);
      R.Top := StrToIntDef(L[1], 0);
      R.Right := StrToIntDef(L[2], 0);
      R.Bottom := StrToIntDef(L[3], 0);
      Result := True;
    end;
  finally
    L.Free;
  end;
end;

function CubxParseItemEntry(RootItemsList, ItemsList: TStringList;
  const ItemEntry: string; out ParentItem: TCubxItem;
  out ItemName: string; out ShortCut: TShortCut): TCubxItem;
var
  L: TStringList;
  I: Integer;
  TBName: string;
begin
  Result := nil;
  ParentItem := nil;
  ShortCut := 0;

  L := TStringList.Create;
  try
    L.CommaText := ItemEntry;
    if L.Count <= 1 then
      Exit;
    TBName := L[0];
    ItemName := L[1];

    { Keyboard-layout fix: the shortcut is stored as an integer so it
      survives a different active keyboard layout; if the stored text
      is not an integer, try to parse it as shortcut text. }
    if L.Count > 2 then begin
      if TryStrToInt(L[2], I) then
        ShortCut := I
      else begin
        { If the shortcut was saved as text, try to load it }
        if (L[2] <> '0') then
          ShortCut := TextToShortCut(L[2]);
      end;
    end;

    I := RootItemsList.IndexOf(TBName);
    if I > -1 then begin
      ParentItem := RootItemsList.Objects[I] as TCubxItem;
      if Pos(rvUniqueSeparatorPrefix, ItemName) > 0 then begin
        { If it's a cloned separator, create it }
        Result := TCubxSeparatorItem.Create(nil);
        Result.Name := ItemName;
      end
      else
        if Pos(rvUniqueBlankSeparatorPrefix, ItemName) > 0 then begin
          { If it's a cloned blank separator, create it }
          Result := TCubxSeparatorItem.Create(nil);
          Result.Name := ItemName;
          TCubxSeparatorItem(Result).Blank := True;
        end
        else begin
          I := ItemsList.IndexOf(ItemName);
          if I > -1 then
            Result := ItemsList.Objects[I] as TCubxItem;
        end;
    end;
  finally
    L.Free;
  end;
end;

procedure CubxGetRootItemsList(OwnerComponent: TComponent;
  RootItemsList: TStringList);
{ Creates a list with all the toolbars' root items. The frames'
  toolbars are excluded (name-collision problems). }
var
  I: Integer;
  C: TComponent;
begin
  for I := 0 to OwnerComponent.ComponentCount - 1 do begin
    C := OwnerComponent.Components[I];
    if C is TFrame then
      Continue
    else
      if C is TCubxSkinToolbar then begin
        if TCubxSkinToolbar(C).Customizable then
          RootItemsList.AddObject(C.Name, TCubxSkinToolbar(C).Items);
      end
      else
        if C is TCubxCustomizer then
          RootItemsList.AddObject(C.Name, TCubxCustomizer(C).Items)
        else
          if (C is TWinControl) and not (C is TFrame) and
            not (C is TForm) then
            CubxGetRootItemsList(C, RootItemsList);
  end;
end;

procedure CubxSaveItemOptions(OwnerComponent: TComponent;
  ShortcutsList: TCubxMenuBarShortcuts; OptionsList: TStringList);

  procedure SaveOption(ComponentName: string; AItem: TCubxItem);
  var
    ShortCut: string;
  begin
    { Keyboard-layout fix: the shortcut is stored as an integer text -
      the localized shortcut text would be misread under a different
      keyboard layout. }
    ShortCut := IntToStr(AItem.ShortCut);
    if ShortCut = '' then ShortCut := '0'
    else if Pos(' ', ShortCut) > 0 then ShortCut := '"' + ShortCut + '"';
    OptionsList.Add(ComponentName + ', ' + AItem.Name + ', ' + ShortCut);
  end;

var
  I, J: Integer;
  ParentItem: TCubxItem;
  RootItemsList: TStringList;
begin
  OptionsList.Clear;

  RootItemsList := TStringList.Create;
  try
    CubxGetRootItemsList(OwnerComponent, RootItemsList);
    for I := 0 to RootItemsList.Count - 1 do begin
      ParentItem := TCubxItem(RootItemsList.Objects[I]);
      for J := 0 to ParentItem.Count - 1 do
        SaveOption(RootItemsList.Strings[I], ParentItem[J]);
    end;
  finally
    RootItemsList.Free;
  end;

  { Save the menu bar shortcuts }
  if Assigned(ShortcutsList) then begin
    for J := 0 to ShortcutsList.Count - 1 do
      SaveOption(ShortcutsList.MenuBarName,
        ShortcutsList.Objects[J] as TCubxItem);
  end;
end;

procedure CubxApplyItemOptions(OwnerComponent: TComponent;
  ShortcutsList: TCubxMenuBarShortcuts; OptionsList: TStringList);
var
  RootItemsList, ItemsList: TStringList;
  I, J, OrigPos, InsertPoint: Integer;
  Item, ParentItem, AuxParentItem: TCubxItem;
  ParentToolbar: TCubxTabToolbarAccess;
  ItemName: string;
  ShortCut: TShortCut;
begin
  RootItemsList := TStringList.Create;
  ItemsList := TStringList.Create;
  try
    CubxGetRootItemsList(OwnerComponent, RootItemsList);
    for I := 0 to RootItemsList.Count - 1 do begin
      ParentItem := TCubxItem(RootItemsList.Objects[I]);
      for J := 0 to ParentItem.Count - 1 do
        ItemsList.AddObject(ParentItem[J].Name, ParentItem[J]);
    end;

    InsertPoint := 0;
    AuxParentItem := nil;
    for I := 0 to OptionsList.Count - 1 do begin
      Item := CubxParseItemEntry(RootItemsList, ItemsList, OptionsList[I],
        ParentItem, ItemName, ShortCut);
      if Assigned(Item) then begin
        if AuxParentItem <> ParentItem then begin
          AuxParentItem := ParentItem;
          InsertPoint := 0;
        end;
        { Move the item if the parent or index differ }
        if not Assigned(Item.Parent) then
          ParentItem.Insert(InsertPoint, Item)
        else
          if Item.Parent <> ParentItem then begin
            Item.Parent.Remove(Item);
            ParentItem.Insert(InsertPoint, Item);
          end
          else begin
            OrigPos := Item.Parent.IndexOf(Item);
            if OrigPos <> InsertPoint then begin
              if Item.Parent.ParentComponent is TCubxTabToolbar then begin
                ParentToolbar := TCubxTabToolbarAccess(
                  Item.Parent.ParentComponent);
                ParentToolbar.BeginItemMove;
                ParentToolbar.View.BeginUpdate;
                try
                  { The item is the active tab: update the active-index
                    field directly because the page didn't change }
                  if ParentToolbar.FActiveTabIndex = OrigPos then
                    ParentToolbar.FActiveTabIndex := InsertPoint;
                  Item.Parent.Move(OrigPos, InsertPoint);
                finally
                  ParentToolbar.View.EndUpdate;
                  ParentToolbar.EndItemMove;
                end;
              end
              else
                Item.Parent.Move(OrigPos, InsertPoint);
            end;
          end;

        if Assigned(Item.Action) and (Item.Action is TAction) then
          TAction(Item.Action).ShortCut := ShortCut
        else
          Item.ShortCut := ShortCut;
        Inc(InsertPoint);
      end
      else begin
        { Item not found: try to change the shortcut instead }
        if Assigned(ShortcutsList) then
          for J := 0 to ShortcutsList.Count - 1 do begin
            Item := ShortcutsList.Objects[J] as TCubxItem;
            if Item.Name = ItemName then begin
              if Assigned(Item.Action) and (Item.Action is TAction) then
                TAction(Item.Action).ShortCut := ShortCut
              else
                Item.ShortCut := ShortCut;
              Break;
            end;
          end;
      end;
    end;

  finally
    RootItemsList.Free;
    ItemsList.Free;
  end;
end;

{ ---------------------------------------------------------------- }
{ Ini/Reg                                                          }
{ ---------------------------------------------------------------- }

{ NOTE (gap decision 12): the legacy design exports these two registry
  string-list routines but has no in-tree caller; the port mirrors them
  as public API (TRegistry direct - the fcl-registry package). }

procedure CubxRegSaveStringList(L: TStringList; const RootKey: HKEY;
  const BaseRegistryKey: string);
var
  Reg: TRegistry;
  I: Integer;
begin
  if not Assigned(L) then Exit;
  Reg := TRegistry.Create;
  try
    Reg.RootKey := RootKey;
    Reg.DeleteKey(BaseRegistryKey);
    if Reg.OpenKey(BaseRegistryKey, True) and (L.Count > 0) then begin
      Reg.WriteInteger(rvCount, L.Count);
      for I := 0 to L.Count - 1 do
        Reg.WriteString(IntToStr(I), L[I]);
      Reg.CloseKey;
    end;
  finally
    Reg.Free;
  end;
end;

procedure CubxRegLoadStringList(L: TStringList; const RootKey: HKEY;
  const BaseRegistryKey: string);
var
  Reg: TRegistry;
  I, C: Integer;
begin
  if not Assigned(L) then Exit;
  Reg := TRegistry.Create;
  try
    L.Clear;
    Reg.RootKey := RootKey;
    if Reg.OpenKey(BaseRegistryKey, True) then begin
      if Reg.ValueExists(rvCount) then begin
        C := Reg.ReadInteger(rvCount);
        for I := 0 to C - 1 do
          if Reg.ValueExists(IntToStr(I)) then
            L.Add(Reg.ReadString(IntToStr(I)));
      end;
      Reg.CloseKey;
    end;
  finally
    Reg.Free;
  end;
end;

procedure CubxIniEraseSection(IniFile: TCustomIniFile; Section: string;
  EraseKeysOnly: Boolean);
var
  I: Integer;
  Keys: TStringList;
begin
  if EraseKeysOnly then begin
    Keys := TStringList.Create;
    try
      IniFile.ReadSection(Section, Keys);
      for I := 0 to Keys.Count - 1 do
        IniFile.DeleteKey(Section, Keys[I]);
    finally
      Keys.Free;
    end;
  end
  else
    IniFile.EraseSection(Section);
end;

procedure CubxIniSaveStringList(IniFile: TCustomIniFile; Section: string;
  L: TStringList);
var
  I: Integer;
begin
  if not Assigned(L) then Exit;
  CubxIniEraseSection(IniFile, Section, True);
  if L.Count > 0 then begin
    IniFile.WriteInteger(Section, rvCount, L.Count);
    for I := 0 to L.Count - 1 do
      IniFile.WriteString(Section, IntToStr(I), L[I]);
  end;
end;

procedure CubxIniLoadStringList(IniFile: TCustomIniFile; Section: string;
  L: TStringList);
var
  I, C: Integer;
begin
  if not Assigned(L) then Exit;
  L.Clear;
  C := IniFile.ReadInteger(Section, rvCount, -1);
  for I := 0 to C - 1 do
    L.Add(IniFile.ReadString(Section, IntToStr(I), ''));
end;

{ ---------------------------------------------------------------- }
{ Layouts                                                          }
{ ---------------------------------------------------------------- }

{ NOTE (gap decision 3 fallback): the legacy design scales the saved bounds
  by the toolbar engine's per-control PPI class helper; the port maps
  that to CubxGetControlDPI (the pass 6.3 precedent). }
procedure CubxLoadFormState(Form: TCustomForm; OptionsList: TStrings);
var
  WState: TWindowState;
  R: TRect;
  DPI: Integer;
begin
  if Assigned(Form) then begin
    WState := TWindowState(GetEnumValue(TypeInfo(TWindowState),
      OptionsList.Values[rvMainFormWindowState]));
    if (WState < Low(WState)) or (WState > High(WState)) then
      WState := Form.WindowState;  { Reading failed: keep the value }

    { Read the saved DPI }
    DPI := StrToIntDef(OptionsList.Values[rvDPI], 96);
    if CubxStringToRect(OptionsList.Values[rvMainFormBounds], R) then begin
      Form.SetBounds(
        MulDiv(R.Left, CubxGetControlDPI(Form), DPI),
        MulDiv(R.Top, CubxGetControlDPI(Form), DPI),
        MulDiv(R.Right, CubxGetControlDPI(Form), DPI),
        MulDiv(R.Bottom, CubxGetControlDPI(Form), DPI));
    end;

    if CubxStringToRect(OptionsList.Values[rvMainFormRestoreBounds],
      R) then begin
      R := Rect(
        MulDiv(R.Left, CubxGetControlDPI(Form), DPI),
        MulDiv(R.Top, CubxGetControlDPI(Form), DPI),
        MulDiv(R.Right, CubxGetControlDPI(Form), DPI),
        MulDiv(R.Bottom, CubxGetControlDPI(Form), DPI));
    end
    else
      { Reading failed: keep the value }
      R := Rect(Form.Left, Form.Top, Form.Width, Form.Height);

    CubxSetFormWindowState(Form, WState, R);
  end;
end;

procedure CubxSaveFormState(Form: TCustomForm; OptionsList: TStrings);
var
  WState: TWindowState;
  RestoreBounds: TRect;
begin
  if Assigned(Form) then begin
    WState := CubxGetFormWindowState(Form, RestoreBounds);
    OptionsList.Values[rvMainFormWindowState] :=
      GetEnumName(TypeInfo(TWindowState), Ord(WState));
    OptionsList.Values[rvMainFormBounds] :=
      CubxRectToString(Rect(Form.Left, Form.Top, Form.Width,
        Form.Height));
    OptionsList.Values[rvMainFormRestoreBounds] :=
      CubxRectToString(RestoreBounds);
  end;
end;

procedure CubxLoadLayoutList(IniFile: TCustomIniFile; L: TStringList);
begin
  CubxIniLoadStringList(IniFile, rvLayoutList, L);
end;

procedure CubxSaveLayout(const OwnerComponent: TComponent;
  IniFile: TCustomIniFile; LayoutName: string;
  ExtraOptions: TStringList);
var
  L: TStringList;
  Prefix: string;
begin
  { Add the layout to the layout list }
  L := TStringList.Create;
  try
    CubxIniLoadStringList(IniFile, rvLayoutList, L);
    if L.IndexOf(LayoutName) = -1 then
      L.Add(LayoutName);
    CubxIniSaveStringList(IniFile, rvLayoutList, L);
  finally
    L.Free;
  end;

  Prefix := LayoutName + ' @ ';
  { NOTE (gap decision 3 fallback): the legacy design navigates into a
    registry subkey when the ini file is registry-backed (capturing the
    previous path first, then restoring it). FCL's TRegistry resolves
    relative keys against the current path and closing a key clears it,
    so the legacy design's navigation pattern has no matching counterpart;
    the registry branch is dropped (see the unit header). }

  { Save the layout and the extra options }
  CubxIniSavePositions(OwnerComponent, IniFile, Prefix);
  if Assigned(ExtraOptions) then
    CubxIniSaveStringList(IniFile, Prefix + rvExtraOptions, ExtraOptions);
end;

procedure CubxLoadLayout(const OwnerComponent: TComponent;
  IniFile: TCustomIniFile; LayoutName: string;
  ExtraOptions: TStringList);
var
  L: TStringList;
  Prefix: string;
begin
  { Check if the layout exists in the layout list }
  L := TStringList.Create;
  try
    CubxIniLoadStringList(IniFile, rvLayoutList, L);
    if L.IndexOf(LayoutName) < 0 then
      Exit;
  finally
    L.Free;
  end;

  Prefix := LayoutName + ' @ ';
  { NOTE (gap decision 3 fallback): see CubxSaveLayout - the legacy design's
    registry-subkey navigation is dropped. }

  { Load the layout and the extra options }
  CubxIniLoadPositions(OwnerComponent, IniFile, Prefix);
  if Assigned(ExtraOptions) then
    CubxIniLoadStringList(IniFile, Prefix + rvExtraOptions, ExtraOptions);
end;

{ ---------------------------------------------------------------- }
{ Items                                                            }
{ ---------------------------------------------------------------- }

procedure CubxSaveItems(const OwnerComponent: TComponent;
  IniFile: TCustomIniFile; ShortcutsList: TCubxMenuBarShortcuts;
  ExtraOptions: TStringList);
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    CubxSaveItemOptions(OwnerComponent, ShortcutsList, L);
    CubxIniSaveStringList(IniFile, rvItemsList, L);
    CubxIniSaveStringList(IniFile, rvExtraOptions, ExtraOptions);
  finally
    L.Free;
  end;
end;

procedure CubxLoadItems(const OwnerComponent: TComponent;
  IniFile: TCustomIniFile; ShortcutsList: TCubxMenuBarShortcuts;
  ExtraOptions: TStringList);
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    CubxIniLoadStringList(IniFile, rvItemsList, L);
    CubxApplyItemOptions(OwnerComponent, ShortcutsList, L);
    CubxIniLoadStringList(IniFile, rvExtraOptions, ExtraOptions);
  finally
    L.Free;
  end;
end;

{ ---------------------------------------------------------------- }
{ Misc                                                             }
{ ---------------------------------------------------------------- }

{ NOTE: the legacy design's tree is Unicode-string native so its wide
  caption flows without conversions; the port tree is AnsiString
  based, so the caption is collected and stripped as the native string
  and converted explicitly for the return shape. }
function CubxCustomizerGetWideCaption(Item: TCubxItem): WideString;
var
  S: string;
begin
  if Item is TCubxSkinCustomItem then
    S := TCubxSkinCustomItem(Item).Caption
  else if Item is TCubxSkinEditItem then
    S := TCubxSkinEditItem(Item).Caption
  else if Item is TCubxSeparatorItem then
    S := Item.Name
  else if Item is TCubxGroupItem then
    S := Item.Name
  else
    S := Item.Caption;
  S := CubxStripShortcut(S);
  S := CubxStripAccelChars(S);
  Result := WideString(S);
end;

function CubxCreateUniqueSeparator(Blank: Boolean): TCubxSeparatorItem;
var
  S: string;
begin
  S := IntToStr(DateTimeToFileDate(Now));
  Result := TCubxSeparatorItem.Create(nil);
  if Blank then begin
    Result.Name := rvUniqueBlankSeparatorPrefix + S;
    TCubxSeparatorItem(Result).Blank := True;
  end
  else
    Result.Name := rvUniqueSeparatorPrefix + S;
end;

{ ---------------------------------------------------------------- }
{ TCubxCustomizer                                                  }
{ ---------------------------------------------------------------- }

{ NOTE (pass split): pass 7.1 shipped the interface, the support
  routines and the customize-form base; pass 7.2 shipped the concrete
  form (its own unit); this pass ships the customizer bodies - the
  form lifecycle, the persistence overload families and Reset - plus
  the skin-branch and registry-branch drops recorded in the unit
  header. }

constructor TCubxCustomizer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems := TCubxRootItem.Create(Self);
  FItems.ParentComponent := Self;
  FLayouts := TStringList.Create;
  FResetState := TStringList.Create;
  FSaveFormState := True;
  CubxSkinManager.AddSkinNotification(Self);
end;

destructor TCubxCustomizer.Destroy;
begin
  CubxSkinManager.RemoveSkinNotification(Self);
  FItems.Free;
  FLayouts.Free;
  FResetState.Free;
  inherited;
end;

procedure TCubxCustomizer.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation = opRemove then begin
    if AComponent = FCustomizeForm then FCustomizeForm := nil;
    if AComponent = FMenuBar then FMenuBar := nil;
  end;
end;

procedure TCubxCustomizer.GetChildren(Proc: TGetChildProc;
  Root: TComponent);
begin
  { Delegate the child enumeration to the items root (rule 34: the
    enumeration is protected on the item base - the access class). }
  TCubxRootItemAccess(FItems).GetChildren(Proc, Root);
end;

function TCubxCustomizer.GetCustomizeFormClass: TCubxCustomizeFormClass;
begin
  Result := TCubxCustomizeForm;
  if Assigned(FOnGetCustomizeForm) then
    FOnGetCustomizeForm(Self, Result);
  if not Assigned(Result) then
    Result := TCubxCustomizeForm;
end;

procedure TCubxCustomizer.GetShortcutList(ShortcutsList: TStringList);
var
  I: Integer;
  Item: TCubxItem;
  ItemStyle: TCubxItemStyle;
  L: TStringList;
begin
  ShortcutsList.Clear;

  if Assigned(MenuBar) then begin
    if ShortcutsList is TCubxMenuBarShortcuts then
      TCubxMenuBarShortcuts(ShortcutsList).MenuBarName := MenuBar.Name;

    L := TStringList.Create;
    try
      CubxGetAllItems(MenuBar.Items, L);
      for I := 0 to L.Count - 1 do begin
        Item := L.Objects[I] as TCubxItem;
        ItemStyle := TCubxItemAccess(Item).ItemStyle;
        { Exclude the submenus, separators, embedded groups and the
          clicks-transparent items, the edit items, the tool palettes
          and the control items. NOTE (gap decision 6): the legacy design
          also excludes its base edit-item class here; that check is
          dropped - the port tree has no such class. }
        if (ItemStyle * [tbisSubmenu, tbisSeparator, tbisEmbeddedGroup,
          tbisClicksTransparent] = []) and
          not (Item is TCubxSkinEditItem) and
          not (Item is TCubxSkinCustomToolPalette) and
          not (Item is TCubxControlItem) then
        begin
          if DoGetShortcutsList(Item) then
            ShortcutsList.AddObject(
              string(CubxCustomizerGetWideCaption(Item)), Item);
        end;
      end;
    finally
      L.Free;
    end;
  end;
end;

function TCubxCustomizer.DoGetShortcutsList(AItem: TCubxItem): Boolean;
begin
  if AItem.Parent is TCubxSkinGroupItem then
    Result := False
  else
    Result := True;
  if Assigned(FOnGetShortcutsList) then
    FOnGetShortcutsList(Self, AItem, Result);
end;

procedure TCubxCustomizer.DoIconOptionsChange(Toolbar: TCubxCustomToolbar;
  UseSmallImages: Boolean);
begin
  if Assigned(FOnIconOptionsChange) then
    FOnIconOptionsChange(Self, Toolbar, UseSmallImages);
end;

procedure TCubxCustomizer.DoLoad(ExtraOptions: TStringList);
begin
  if Assigned(FOnLoad) then FOnLoad(Self, ExtraOptions);
end;

procedure TCubxCustomizer.DoSave(ExtraOptions: TStringList);
begin
  if Assigned(FOnSave) then FOnSave(Self, ExtraOptions);
end;

procedure TCubxCustomizer.DoLayoutLoad(LayoutName: string;
  ExtraOptions: TStringList);
begin
  if Assigned(FOnLayoutLoad) then
    FOnLayoutLoad(Self, LayoutName, ExtraOptions);
end;

procedure TCubxCustomizer.DoLayoutSave(LayoutName: string;
  ExtraOptions: TStringList);
begin
  if Assigned(FOnLayoutSave) then
    FOnLayoutSave(Self, LayoutName, ExtraOptions);
end;

procedure TCubxCustomizer.DoSkinChange;
begin
  if FShowing and Assigned(FCustomizeForm) then
    FCustomizeForm.DoSkinChange;
  if Assigned(FOnSkinChange) then FOnSkinChange(Self);
end;

procedure TCubxCustomizer.WMSkinChange(var Message: TLMessage);
begin
  DoSkinChange;
end;

procedure TCubxCustomizer.SetMenuBar(const Value: TCubxCustomToolbar);
begin
  if FMenuBar <> Value then begin
    FMenuBar := Value;
    { NOTE: the legacy design registers the free notification only for an
      assigned value - clearing the menu bar leaves the stale
      notification registered; mirrored. }
    if Assigned(Value) then
      Value.FreeNotification(Self);
  end;
end;

function TCubxCustomizer.GetImages: TCustomImageList;
begin
  Result := FItems.SubMenuImages;
end;

function TCubxCustomizer.GetItems: TCubxItem;
begin
  { The ICubxItems implementation. }
  Result := FItems;
end;

procedure TCubxCustomizer.SetImages(Value: TCustomImageList);
begin
  FItems.SubMenuImages := Value;
end;

procedure TCubxCustomizer.SetupForm;
begin
  FCustomizeForm.FormStyle := fsStayOnTop;
  FCustomizeForm.BorderIcons := [biSystemMenu];
  FCustomizeForm.Position := poMainFormCenter;
  { NOTE: the legacy design casts the owner unguarded (the customizer is
    expected to live on a window control); mirrored - see the unit
    header. }
  CubxCustomizeAllToolbars(Owner as TWinControl, False);
  CubxCustomizeAllToolbars(FCustomizeForm, False);
end;

procedure TCubxCustomizer.Close;
begin
  if FShowing and Assigned(FCustomizeForm) then begin
    FCustomizeForm.Close;
    CubxCustomizeAllToolbars(Owner as TWinControl, True);
    CubxCustomizeAllToolbars(FCustomizeForm, True);
    FShowing := False;
    if Assigned(FOnClose) then FOnClose(Self);
  end;
end;

procedure TCubxCustomizer.Show;
begin
  ShowEmbedded;
end;

procedure TCubxCustomizer.ShowEmbedded(AParent: TWinControl);
begin
  if FShowing then Exit;

  if not Assigned(FCustomizeForm) then
    FCustomizeForm := GetCustomizeFormClass.Create(Self, AParent);

  if Assigned(FCustomizeForm) then begin
    if Assigned(FOnCreateCustomizeForm) then
      FOnCreateCustomizeForm(FCustomizeForm);
    FShowing := True;
    SetupForm;
    FCustomizeForm.Show;
    FCustomizeForm.DoSkinChange;
    if Assigned(FOnShow) then FOnShow(Self);
  end;
end;

procedure TCubxCustomizer.ValidateContainer(AComponent: TComponent);
var
  I: Integer;
begin
  if Assigned(AComponent) then begin
    if not (AComponent is TCustomForm) and
      not (AComponent is TCustomFrame) then
      raise EInvalidOperation.Create(SCubxCustomizerInvalidParent);
    for I := 0 to AComponent.ComponentCount - 1 do
      if AComponent.Components[I] is TCubxCustomizer then
        raise EInvalidOperation.Create(
          SCubxCustomizerRepeatedInstance);
  end
  else
    raise EInvalidOperation.Create(SCubxCustomizerInvalidParent);

  inherited ValidateContainer(AComponent);
end;

procedure TCubxCustomizer.SaveResetState(
  ShortcutsList: TCubxMenuBarShortcuts);
var
  TempIni: TMemIniFile;
begin
  { Save the reset state - only the items and the toolbar state; the
    capture happens once (the legacy design guard). }
  if FResetState.Count = 0 then begin
    TempIni := TMemIniFile.Create('');
    try
      CubxSaveItemOptions(Owner, ShortcutsList, FResetState);
      CubxIniSaveStringList(TempIni, rvItemsList, FResetState);
      CubxSaveLayout(Owner, TempIni, rvLastLayout, nil);
      FResetState.Clear;
      TempIni.GetStrings(FResetState);
    finally
      TempIni.Free;
    end;
  end;
end;

procedure TCubxCustomizer.Reset;
var
  MemIni: TMemIniFile;
  ShortcutsL: TCubxMenuBarShortcuts;
begin
  { Load the reset state }
  if FResetState.Count > 0 then begin
    MemIni := TMemIniFile.Create('');
    ShortcutsL := TCubxMenuBarShortcuts.Create;
    try
      MemIni.SetStrings(FResetState);
      { Load shortcuts }
      if Assigned(MenuBar) then
        GetShortcutList(ShortcutsL);
      { Load items }
      CubxLoadItems(Owner, MemIni, ShortcutsL, nil);
      { Load the last layout }
      CubxLoadLayout(Owner, MemIni, rvLastLayout, nil);
    finally
      MemIni.Free;
      ShortcutsL.Free;
    end;
  end;
end;

procedure TCubxCustomizer.Load(IniFile: TCustomIniFile;
  LoadLastLayout: Boolean);
var
  ExtraL: TStringList;
  ShortcutsL: TCubxMenuBarShortcuts;
begin
  ExtraL := TStringList.Create;
  ShortcutsL := TCubxMenuBarShortcuts.Create;
  try
    { Load shortcuts }
    if Assigned(MenuBar) then
      GetShortcutList(ShortcutsL);

    { Save the reset state - only the items and the toolbar state }
    SaveResetState(ShortcutsL);

    { Load items }
    CubxLoadItems(Owner, IniFile, ShortcutsL, ExtraL);

    { Fill the extra options }
    DoLoad(ExtraL);
    if FSaveFormState then
      CubxLoadFormState(Application.MainForm, ExtraL);
    { NOTE: the legacy design first applies the saved Delphi style; that
      backend drops (design decision 2), so the skin switch stands
      alone. }
    CubxSkinManager.SetSkin(ExtraL.Values[rvSkin]);

    { Load layouts }
    CubxLoadLayoutList(IniFile, FLayouts);
    if LoadLastLayout then
      LoadLayout(IniFile, rvLastLayout);
  finally
    ExtraL.Free;
    ShortcutsL.Free;
  end;
end;

procedure TCubxCustomizer.Load(OptionsList: TStrings;
  LoadLastLayout: Boolean);
var
  MemIni: TMemIniFile;
begin
  MemIni := TMemIniFile.Create('');
  try
    { Transfer the options list contents to the memory ini file }
    MemIni.SetStrings(OptionsList);
    Load(MemIni, LoadLastLayout);
  finally
    MemIni.Free;
  end;
end;

procedure TCubxCustomizer.Load(const Filename: string;
  LoadLastLayout: Boolean);
var
  MemIni: TMemIniFile;
begin
  MemIni := TMemIniFile.Create(Filename);
  try
    Load(MemIni, LoadLastLayout);
  finally
    MemIni.Free;
  end;
end;

procedure TCubxCustomizer.Save(IniFile: TCustomIniFile;
  SaveLastLayout: Boolean);
var
  ExtraL: TStringList;
  ShortcutsL: TCubxMenuBarShortcuts;
begin
  ExtraL := TStringList.Create;
  ShortcutsL := TCubxMenuBarShortcuts.Create;
  try
    { Fill the extra options - CubxSaveItems saves them. NOTE: the
      legacy design also stores the active Delphi style name after the
      skin name; that backend drops (design decision 2). NOTE: the
      legacy design reads the main form's current PPI unguarded; LCL has
      no such property, so the port reads the DPI through the control
      DPI helper and guards the main form (it may be absent). }
    ExtraL.Values[rvSkin] := CubxSkinManager.CurrentSkinName;
    if Assigned(Application.MainForm) then
      ExtraL.Values[rvDPI] :=
        IntToStr(CubxGetControlDPI(Application.MainForm));
    if FSaveFormState then
      CubxSaveFormState(Application.MainForm, ExtraL);
    DoSave(ExtraL);

    { Save items }
    if Assigned(MenuBar) then
      GetShortcutList(ShortcutsL);
    CubxSaveItems(Owner, IniFile, ShortcutsL, ExtraL);

    { Save the last layout }
    if SaveLastLayout then
      SaveLayout(IniFile, rvLastLayout)
    else
      DeleteLayout(IniFile, rvLastLayout);
  finally
    ExtraL.Free;
    ShortcutsL.Free;
  end;
end;

procedure TCubxCustomizer.Save(OptionsList: TStrings;
  SaveLastLayout: Boolean);
var
  MemIni: TMemIniFile;
begin
  MemIni := TMemIniFile.Create('');
  try
    { Transfer the options list contents to the memory ini file }
    MemIni.SetStrings(OptionsList);
    Save(MemIni, SaveLastLayout);
    OptionsList.Clear;
    { Transfer the memory ini file contents back }
    MemIni.GetStrings(OptionsList);
  finally
    MemIni.Free;
  end;
end;

procedure TCubxCustomizer.Save(const Filename: string;
  SaveLastLayout: Boolean);
var
  MemIni: TMemIniFile;
begin
  MemIni := TMemIniFile.Create(Filename);
  try
    Save(MemIni, SaveLastLayout);
    MemIni.UpdateFile;
  finally
    MemIni.Free;
  end;
end;

procedure TCubxCustomizer.LoadLayout(IniFile: TCustomIniFile;
  LayoutName: string);
var
  ExtraL: TStringList;
begin
  ExtraL := TStringList.Create;
  try
    CubxLoadLayout(Owner, IniFile, LayoutName, ExtraL);
    DoLayoutLoad(LayoutName, ExtraL);
  finally
    ExtraL.Free;
  end;
end;

procedure TCubxCustomizer.LoadLayout(OptionsList: TStrings;
  LayoutName: string);
var
  MemIni: TMemIniFile;
begin
  MemIni := TMemIniFile.Create('');
  try
    { Transfer the options list contents to the memory ini file }
    MemIni.SetStrings(OptionsList);
    LoadLayout(MemIni, LayoutName);
  finally
    MemIni.Free;
  end;
end;

procedure TCubxCustomizer.LoadLayout(const Filename, LayoutName: string);
var
  MemIni: TMemIniFile;
begin
  MemIni := TMemIniFile.Create(Filename);
  try
    LoadLayout(MemIni, LayoutName);
  finally
    MemIni.Free;
  end;
end;

procedure TCubxCustomizer.SaveLayout(IniFile: TCustomIniFile;
  LayoutName: string);
var
  ExtraL: TStringList;
begin
  if LayoutName = '' then Exit;
  ExtraL := TStringList.Create;
  try
    DoLayoutSave(LayoutName, ExtraL);
    CubxSaveLayout(Owner, IniFile, LayoutName, ExtraL);
    CubxLoadLayoutList(IniFile, FLayouts);
  finally
    ExtraL.Free;
  end;
end;

procedure TCubxCustomizer.SaveLayout(OptionsList: TStrings;
  LayoutName: string);
var
  MemIni: TMemIniFile;
begin
  if LayoutName = '' then Exit;
  MemIni := TMemIniFile.Create('');
  try
    { Transfer the options list contents to the memory ini file }
    MemIni.SetStrings(OptionsList);
    SaveLayout(MemIni, LayoutName);

    { Reload the options list }
    OptionsList.Clear;
    MemIni.GetStrings(OptionsList);
  finally
    MemIni.Free;
  end;
end;

procedure TCubxCustomizer.SaveLayout(const Filename, LayoutName: string);
var
  MemIni: TMemIniFile;
begin
  if LayoutName = '' then Exit;
  MemIni := TMemIniFile.Create(Filename);
  try
    SaveLayout(MemIni, LayoutName);
    MemIni.UpdateFile;
  finally
    MemIni.Free;
  end;
end;

function TCubxCustomizer.DeleteLayout(IniFile: TCustomIniFile;
  LayoutName: string): Boolean;
var
  L: TStringList;
  I, P: Integer;
  S: string;
begin
  Result := False;
  L := TStringList.Create;
  try
    CubxIniLoadStringList(IniFile, rvLayoutList, L);
    I := L.IndexOf(LayoutName);
    if I > -1 then begin
      Result := True;
      L.Delete(I);
      CubxIniSaveStringList(IniFile, rvLayoutList, L);

      { NOTE (decision 3): the legacy design erases the registry layout
        section through the registry-backed ini file here; the
        registry branches are dropped - the ini-file branch below is
        the only one left. }

      { Delete all the layout sections }
      IniFile.ReadSections(L);
      for I := 0 to L.Count - 1 do begin
        P := Pos(' @ ', L[I]);
        if P > 0 then begin
          S := Copy(L[I], 1, P - 1);
          if SameText(LayoutName, S) then
            IniFile.EraseSection(L[I]);
        end;
      end;

      CubxLoadLayoutList(IniFile, FLayouts);
    end;
  finally
    L.Free;
  end;
end;

function TCubxCustomizer.DeleteLayout(OptionsList: TStrings;
  LayoutName: string): Boolean;
var
  MemIni: TMemIniFile;
begin
  Result := False;
  MemIni := TMemIniFile.Create('');
  try
    { Transfer the options list contents to the memory ini file }
    MemIni.SetStrings(OptionsList);
    if DeleteLayout(MemIni, LayoutName) then begin
      Result := True;
      { Reload the options list }
      OptionsList.Clear;
      MemIni.GetStrings(OptionsList);
    end;
  finally
    MemIni.Free;
  end;
end;

function TCubxCustomizer.DeleteLayout(const Filename,
  LayoutName: string): Boolean;
var
  MemIni: TMemIniFile;
begin
  Result := False;
  MemIni := TMemIniFile.Create(Filename);
  try
    if DeleteLayout(MemIni, LayoutName) then begin
      Result := True;
      MemIni.UpdateFile;
    end;
  finally
    MemIni.Free;
  end;
end;

{ ---------------------------------------------------------------- }
{ TCubxCustomCustomizeForm                                         }
{ ---------------------------------------------------------------- }

constructor TCubxCustomCustomizeForm.Create(AOwner: TCubxCustomizer;
  EmbeddedParent: TWinControl);
begin
  FCustomizer := AOwner;
  FEmbedded := Assigned(EmbeddedParent);

  inherited Create(AOwner);

  FToolbarList := TStringList.Create;
  FItemList := TStringList.Create;
  FShortcutList := TStringList.Create;
  FSeparatorList := TStringList.Create;
  FBlankSeparatorList := TStringList.Create;

  { NOTE (gap decision 1): the legacy design activates a unit-global
    shortcuts processor here (an application main-window hook that
    suppresses the app-level shortcut messages while the form is
    open). LCL has no main-window hook and neither target message is
    ever dispatched by LCL, so the suppression mechanism is a semantic
    no-op here and is dropped. }

  if Assigned(EmbeddedParent) then begin
    Parent := EmbeddedParent;
    BorderStyle := bsNone;
    Align := alClient;
  end;
end;

destructor TCubxCustomCustomizeForm.Destroy;
begin
  Customizer.Close;
  { NOTE (gap decision 1): the legacy design deactivates the shortcuts
    processor here - dropped with it (see the constructor). }
  FreeAndNil(FToolbarList);
  FreeAndNil(FItemList);
  FreeAndNil(FShortcutList);
  FreeAndNil(FSeparatorList);
  FreeAndNil(FBlankSeparatorList);
  inherited;
end;

procedure TCubxCustomCustomizeForm.FillCommands;
var
  I: Integer;
  W: TWinControl;
  TB: TCubxSkinToolbar;
  Item: TCubxItem;
  WS: string;
  UseBlankSeparators: Boolean;
begin
  { Get the main form }
  { NOTE (quirk): the legacy design casts the customizer's owner without
    an Assigned check - the customizer is expected to live on a form
    or a frame; mirrored as-is. }
  W := Customizer.Owner as TWinControl;

  FToolbarList.Clear;
  FSeparatorList.Clear;
  FBlankSeparatorList.Clear;
  FItemList.Clear;

  { Fill the toolbars }
  for I := 0 to W.ComponentCount - 1 do
    if W.Components[I] is TCubxSkinToolbar then begin
      TB := W.Components[I] as TCubxSkinToolbar;
      if TB.Customizable then
        FToolbarList.AddObject(TB.Caption, TB);
    end;

  { Add the separator items }
  FItemList.Add(rvSeparator);
  UseBlankSeparators := Customizer.BlankSeparators;
  if UseBlankSeparators then
    FItemList.Add(rvBlankSeparator);

  { Add the customizer items }
  for I := 0 to Customizer.Items.Count - 1 do begin
    Item := Customizer.Items[I];
    { The wide caption converts back to the native string for the
      lists (see CubxCustomizerGetWideCaption). }
    WS := string(CubxCustomizerGetWideCaption(Item));
    if Item is TCubxSeparatorItem then begin
      if UseBlankSeparators and TCubxSeparatorItem(Item).Blank then
        FBlankSeparatorList.AddObject(WS, Item)
      else
        FSeparatorList.AddObject(WS, Item);
    end
    else
      FItemList.AddObject(WS, Item);
  end;

  { Add the shortcuts items }
  Customizer.GetShortcutList(FShortcutList);

  DoFillCommands(FToolbarList, FItemList, FShortcutList);
end;

procedure TCubxCustomCustomizeForm.KeyDown(var Key: Word;
  Shift: TShiftState);
begin
  { NOTE (quirk): the legacy design calls the inherited KeyUp here (the
    handler is KeyDown - a legacy design bug); mirrored as-is. }
  inherited KeyUp(Key, Shift);
  if Key = VK_ESCAPE then Close;
end;

{ NOTE: the legacy design names this parameter Action; the port uses the
  ancestor's own name because the form class publishes an Action
  property (name collision). }
procedure TCubxCustomCustomizeForm.DoClose(var CloseAction: TCloseAction);
begin
  CloseAction := caFree;
  inherited DoClose(CloseAction);
end;

procedure TCubxCustomCustomizeForm.DoShow;
begin
  if Assigned(Customizer) then
    FillCommands;
  inherited;
end;

procedure TCubxCustomCustomizeForm.DoIconOptionsChange(
  UseSmallImages: Boolean);
var
  I: Integer;
  TB: TCubxCustomToolbar;
begin
  if Assigned(Customizer) then
    for I := 0 to FToolbarList.Count - 1 do
      if FToolbarList.Objects[I] is TCubxCustomToolbar then begin
        TB := FToolbarList.Objects[I] as TCubxCustomToolbar;
        Customizer.DoIconOptionsChange(TB, UseSmallImages);
      end;
end;

procedure TCubxCustomCustomizeForm.DoSkinChange;
begin
  { The skin has changed - the base form has nothing to refresh. }
end;

end.