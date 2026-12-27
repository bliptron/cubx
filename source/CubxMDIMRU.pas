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

unit CubxMDIMRU;

{$mode objfpc}{$H+}

{ Most-recently-used (MRU) support for both engine layers, phase 9.

  Scope (the compatibility scope): the MRU halves of the two
  legacy design units merge into this unit — the engine MRU list family
  (list component + list item + list-strings + the file-title helper)
  and the skin-layer MRU item family (list item + skin MRU item).

  The MDI halves drop per the accessibility decision (MRU ships first): the legacy design skin
  unit's MDI handler + MDI buttons/window items and the separate
  engine MDI unit (family + viewers) are not ported. The port's
  nil-returning MDI item factories already mirror the legacy design's own
  view factories, so no rework is needed there.

  Toolchain notes:
  - The common-dialogs platform function used for file titles is not
    exported by the pinned compiler's Windows unit; it is declared
    locally in the implementation section (the legacy design reaches it
    through its common-dialogs uses entry — that entry serves exactly
    this function; no other dialog symbols are used).
  - Conditional-compilation branches for other compilers/targets are
    dropped (FPC-only build); the file-name comparison resolves to
    the RTL's ANSI filename comparison.
}

interface

uses
  SysUtils, Classes,
  IniFiles, Registry, CubxItem, CubxSkinItems;

const
  { Default caption for an MRU list item (both layers). }
  CUBX_MRULIST_ITEM_DEF_CAPTION = '(MRU List)';

type
  TCubxMRUListClickEvent = procedure(Sender: TObject;
    const Filename: String) of object;

  TCubxMRUList = class(TComponent)
  private
    FAddFullPath: Boolean;
    FContainer: TCubxItem;
    FHidePathExtension: Boolean;
    FList: TStrings;
    FMaxItems: Integer;
    FOnChange: TNotifyEvent;
    FOnClick: TCubxMRUListClickEvent;
    FPrefix: String;
    procedure ClickHandler(Sender: TObject);
    procedure SetHidePathExtension(Value: Boolean);
    procedure SetList(Value: TStrings);
    procedure SetMaxItems(Value: Integer);
  protected
    property Container: TCubxItem read FContainer;
    function GetItemClass: TCubxItemClass; virtual;
    procedure SetItemCaptions; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Add(Filename: String);
    procedure Remove(const Filename: String);
    procedure LoadFromIni(Ini: TCustomIniFile; const Section: String);
    procedure LoadFromRegIni(Ini: TRegIniFile; const Section: String);
    procedure SaveToIni(Ini: TCustomIniFile; const Section: String);
    procedure SaveToRegIni(Ini: TRegIniFile; const Section: String);
  published
    { MaxItems must be published before Items }
    property AddFullPath: Boolean read FAddFullPath write FAddFullPath
      default True;
    property HidePathExtension: Boolean read FHidePathExtension
      write SetHidePathExtension default True;
    property MaxItems: Integer read FMaxItems write SetMaxItems default 4;
    property Items: TStrings read FList write SetList;
    property OnClick: TCubxMRUListClickEvent read FOnClick write FOnClick;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property Prefix: String read FPrefix write FPrefix;
  end;

  TCubxMRUListItem = class(TCubxItem)
  private
    FMRUList: TCubxMRUList;
    procedure SetMRUList(Value: TCubxMRUList);
  protected
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property MRUList: TCubxMRUList read FMRUList write SetMRUList;
    //property Caption;
    //property LinkSubitems;
  end;

  { Skin-layer MRU family (the legacy design skin unit's MRU half). }

  TCubxSkinMRUListClickEvent = procedure(Sender: TObject;
    const Filename: string) of object;

  TCubxSkinMRUListItem = class(TCubxItem)
  private
    FMaxItems: Integer;
    FOnClick: TCubxSkinMRUListClickEvent;
    FHidePathExtension: Boolean;
    procedure ClickHandler(Sender: TObject);
    procedure SetHidePathExtension(const Value: Boolean);
    procedure SetMaxItems(const Value: Integer);
  public
    constructor Create(AOwner: TComponent); override;
    procedure GetMRUFilenames(MRUFilenames: TStrings);
    function IndexOfMRU(Filename: string): Integer;
    function MRUAdd(Filename: string): Integer;
    function MRUClick(Filename: string): Boolean;
    procedure MRURemove(Filename: string);
    procedure MRUUpdateCaptions;
    procedure LoadFromIni(Ini: TCustomIniFile; const Section: string);
    procedure SaveToIni(Ini: TCustomIniFile; const Section: string);
  published
    property HidePathExtension: Boolean read FHidePathExtension
      write SetHidePathExtension default True;
    property MaxItems: Integer read FMaxItems write SetMaxItems default 4;
    property OnClick: TCubxSkinMRUListClickEvent read FOnClick
      write FOnClick;
  end;

  { TCubxSkinMRUItem: should only be used by TCubxSkinMRUListItem }

  TCubxSkinMRUItem = class(TCubxSkinCustomItem)
  private
    FMRUString: string;
  public
    property MRUString: string read FMRUString write FMRUString;
  end;

implementation

uses
  CubxCommon;

{ Not declared by the Windows unit on this platform (it lives in the
  common-dialogs library); the legacy design reaches it through that
  library's unit. Declare locally, mirroring the compiler's own ANSI
  mapping. }
function GetFileTitle(lpFileName: PChar; lpszFileTitle: PChar;
  cbFileTitle: Word): Integer; stdcall; external 'comdlg32'
  name 'GetFileTitleA';

{ Copies the file title (name without path) into S when the buffer
  suffices: the platform call returns 0 on success and the required
  size when the buffer is too small (verified empirically; the title
  keeps its extension for every file type). }
procedure CubxChangeFileNameToTitle(var S: String);
var
  Buf: array[0..MAX_PATH-1] of Char;
begin
  if GetFileTitle(PChar(S), Buf, SizeOf(Buf) div SizeOf(Buf[0])) = 0 then
    S := Buf;
end;

{ TCubxMRUListStrings }

type
  TCubxMRUListStrings = class(TStrings)
  private
    FInternalList: TStrings;
    FMRUList: TCubxMRUList;
    procedure Changed;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear; override;
    procedure Delete(Index: Integer); override;
    function Get(Index: Integer): String; override;
    function GetCount: Integer; override;
    function IndexOf(const S: String): Integer; override;
    procedure Insert(Index: Integer; const S: String); override;
    procedure Move(CurIndex, NewIndex: Integer); override;
    procedure Put(Index: Integer; const S: String); override;
  end;

constructor TCubxMRUListStrings.Create;
begin
  inherited;
  FInternalList := TStringList.Create;
end;

destructor TCubxMRUListStrings.Destroy;
begin
  inherited;
  FInternalList.Free;
end;

procedure TCubxMRUListStrings.Changed;
begin
  if Assigned(FMRUList.FOnChange) and
     not (csLoading in FMRUList.ComponentState) then
    FMRUList.FOnChange(FMRUList);
end;

procedure TCubxMRUListStrings.Clear;
var
  I: Integer;
begin
  for I := FInternalList.Count-1 downto 0 do
    Delete(I);
end;

procedure TCubxMRUListStrings.Delete(Index: Integer);
begin
  FMRUList.FContainer[Index].Free;
  FInternalList.Delete(Index);
  FMRUList.SetItemCaptions;
  Changed;
end;

function TCubxMRUListStrings.Get(Index: Integer): String;
begin
  Result := FInternalList[Index];
end;

function TCubxMRUListStrings.GetCount: Integer;
begin
  Result := FInternalList.Count;
end;

function TCubxMRUListStrings.IndexOf(const S: String): Integer;
begin
  { Identical to TStrings.IndexOf except the comparison is
    filename-aware (the RTL's ANSI filename comparison). }
  for Result := 0 to GetCount - 1 do
    if AnsiCompareFileName(Get(Result), S) = 0 then Exit;
  Result := -1;
end;

procedure TCubxMRUListStrings.Insert(Index: Integer; const S: String);
var
  Item: TCubxItem;
begin
  Item := FMRUList.GetItemClass.Create(FMRUList.FContainer);
  Item.OnClick := @FMRUList.ClickHandler;
  FMRUList.FContainer.Insert(Index, Item);
  FInternalList.Insert(Index, S);
  FMRUList.SetItemCaptions;
  Changed;
end;

procedure TCubxMRUListStrings.Move(CurIndex, NewIndex: Integer);
begin
  FInternalList.Move(CurIndex, NewIndex);
  FMRUList.FContainer.Move(CurIndex, NewIndex);
  FMRUList.SetItemCaptions;
  Changed;
end;

procedure TCubxMRUListStrings.Put(Index: Integer; const S: String);
begin
  FInternalList[Index] := S;
  FMRUList.SetItemCaptions;
  Changed;
end;

{ TCubxMRUList }

constructor TCubxMRUList.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FAddFullPath := True;
  FHidePathExtension := True;
  FMaxItems := 4;
  FPrefix := 'MRU';
  FList := TCubxMRUListStrings.Create;
  TCubxMRUListStrings(FList).FMRUList := Self;
  FContainer := TCubxItem.Create(nil);
end;

destructor TCubxMRUList.Destroy;
begin
  FContainer.Free;
  FList.Free;
  inherited;
end;

procedure TCubxMRUList.Add(Filename: String);
var
  I: Integer;
begin
  if AddFullPath then
    Filename := ExpandFileName(Filename);
  { If Filename is already in the MRU list, move it to the top }
  I := FList.IndexOf(Filename);
  if I <> -1 then begin
    if I > 0 then
      FList.Move(I, 0);
    FList[0] := Filename;  { ...in case the capitalization changed }
  end
  else
    FList.Insert(0, Filename);
end;

procedure TCubxMRUList.Remove(const Filename: String);
var
  I: Integer;
begin
  I := FList.IndexOf(Filename);
  if I <> -1 then
    FList.Delete(I);
end;

procedure TCubxMRUList.LoadFromIni(Ini: TCustomIniFile;
  const Section: String);
var
  I: Integer;
  S: String;
begin
  FList.Clear;
  for I := 1 to FMaxItems do begin
    S := Ini.ReadString(Section, FPrefix + IntToStr(I), '');
    if S <> '' then
      FList.Add(S);
  end;
end;

procedure TCubxMRUList.LoadFromRegIni(Ini: TRegIniFile;
  const Section: String);
var
  I: Integer;
  S: String;
begin
  FList.Clear;
  for I := 1 to FMaxItems do begin
    S := Ini.ReadString(Section, FPrefix + IntToStr(I), '');
    if S <> '' then
      FList.Add(S);
  end;
end;

procedure TCubxMRUList.SaveToIni(Ini: TCustomIniFile;
  const Section: String);
var
  I: Integer;
begin
  for I := 1 to FMaxItems do begin
    if I <= FList.Count then
      Ini.WriteString(Section, FPrefix + IntToStr(I), FList[I-1])
    else
      Ini.DeleteKey(Section, FPrefix + IntToStr(I));
  end;
end;

procedure TCubxMRUList.SaveToRegIni(Ini: TRegIniFile;
  const Section: String);
var
  I: Integer;
begin
  for I := 1 to FMaxItems do begin
    if I <= FList.Count then
      Ini.WriteString(Section, FPrefix + IntToStr(I), FList[I-1])
    else
      Ini.DeleteKey(Section, FPrefix + IntToStr(I));
  end;
end;

procedure TCubxMRUList.SetItemCaptions;
var
  I, J: Integer;
  Key: Char;
  S: String;
begin
  while FList.Count > FMaxItems do
    FList.Delete(FList.Count-1);
  for I := 0 to FContainer.Count-1 do begin
    Key := #0;
    if I < 9 then
      Key := Chr(Ord('1') + I)
    else begin
      { No more numbers; try letters }
      J := I - 9;
      if J < 26 then
        Key := Chr(Ord('A') + J);
    end;
    S := FList[I];
    if HidePathExtension then
      CubxChangeFileNameToTitle(S);
    S := CubxEscapeAmpersands(S);
    if Key <> #0 then
      FContainer[I].Caption := Format('&%s %s', [Key, S])
    else
      FContainer[I].Caption := S;
  end;
end;

procedure TCubxMRUList.ClickHandler(Sender: TObject);
var
  I: Integer;
begin
  I := FContainer.IndexOf(TCubxItem(Sender));
  if I <> -1 then begin
    if I > 0 then
      FList.Move(I, 0);
    if Assigned(FOnClick) then
      FOnClick(Self, FList[0]);
  end;
end;

procedure TCubxMRUList.SetHidePathExtension(Value: Boolean);
begin
  if FHidePathExtension <> Value then begin
    FHidePathExtension := Value;
    SetItemCaptions;
  end;
end;

procedure TCubxMRUList.SetList(Value: TStrings);
begin
  FList.Assign(Value);
end;

procedure TCubxMRUList.SetMaxItems(Value: Integer);
begin
  FMaxItems := Value;
  SetItemCaptions;
end;

function TCubxMRUList.GetItemClass: TCubxItemClass;
begin
  Result := TCubxItem;
end;

{ TCubxMRUListItem }

constructor TCubxMRUListItem.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ItemStyle := ItemStyle + [tbisEmbeddedGroup];
  Caption := CUBX_MRULIST_ITEM_DEF_CAPTION;
end;

procedure TCubxMRUListItem.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if (AComponent = FMRUList) and (Operation = opRemove) then
    SetMRUList(nil);
end;

procedure TCubxMRUListItem.SetMRUList(Value: TCubxMRUList);
begin
  if FMRUList <> Value then begin
    FMRUList := Value;
    if Assigned(FMRUList) then begin
      Value.FreeNotification(Self);
      LinkSubitems := FMRUList.FContainer;
    end
    else
      LinkSubitems := nil;
  end;
end;

{ TCubxSkinMRUListItem }

constructor TCubxSkinMRUListItem.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ItemStyle := ItemStyle + [tbisEmbeddedGroup];
  Caption := CUBX_MRULIST_ITEM_DEF_CAPTION;
  Options := Options + [tboShowHint];
  FMaxItems := 4;
  FHidePathExtension := True;
end;

procedure TCubxSkinMRUListItem.ClickHandler(Sender: TObject);
var
  I: Integer;
  A: TCubxSkinMRUItem;
begin
  if Sender is TCubxSkinMRUItem then begin
    A := TCubxSkinMRUItem(Sender);
    I := IndexOf(A);
    if I > 0 then
      Move(I, 0);
    MRUUpdateCaptions;
    if Assigned(FOnClick) then FOnClick(Self, A.MRUString);
  end;
end;

procedure TCubxSkinMRUListItem.GetMRUFilenames(MRUFilenames: TStrings);
var
  I: Integer;
begin
  MRUFilenames.Clear;
  for I := 0 to Count - 1 do
    if Items[I] is TCubxSkinMRUItem then
      MRUFilenames.Add(TCubxSkinMRUItem(Items[I]).MRUString);
end;

function TCubxSkinMRUListItem.IndexOfMRU(Filename: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to Count - 1 do
    if Items[I] is TCubxSkinMRUItem then
      if SameText(TCubxSkinMRUItem(Items[I]).MRUString, Filename) then begin
        Result := I;
        Break;
      end;
end;

function TCubxSkinMRUListItem.MRUAdd(Filename: string): Integer;
var
  A: TCubxSkinMRUItem;
  I: Integer;
begin
  Result := -1;
  I := IndexOfMRU(Filename);
  if I > -1 then begin
    { If Filename is already in the MRU list, move it to the top }
    Move(I, 0);
    MRUUpdateCaptions;
  end
  else begin
    { Add the new Filename; if it exceeds the MaxItems limit delete
      the bottom items }
    A := TCubxSkinMRUItem.Create(Self);
    A.MRUString := Filename;
    A.Hint := Filename;
    A.OnClick := @ClickHandler;
    Insert(0, A);
    while Count > FMaxItems do
      Items[Count - 1].Free;
    MRUUpdateCaptions;
    Result := 0;
  end;
end;

function TCubxSkinMRUListItem.MRUClick(Filename: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  I := IndexOfMRU(Filename);
  if I > -1 then begin
    Items[I].Click;
    Result := True;
  end;
end;

procedure TCubxSkinMRUListItem.MRURemove(Filename: string);
var
  I: Integer;
begin
  I := IndexOfMRU(Filename);
  if I > -1 then begin
    Items[I].Free;
    MRUUpdateCaptions;
  end;
end;

procedure TCubxSkinMRUListItem.MRUUpdateCaptions;
var
  I: Integer;
  A: TCubxSkinMRUItem;
  S: string;
begin
  for I := 0 to Count - 1 do
    if Items[I] is TCubxSkinMRUItem then begin
      A := TCubxSkinMRUItem(Items[I]);
      S := A.MRUString;
      if FHidePathExtension then begin
        S := ExtractFileName(S);
      end;
      { NOTE: the engine-layer counterpart escapes ampersands in the
        title; this layer does not (mirrored from the legacy design). }
      A.Caption := '&' + IntToStr(I + 1) + ' ' + S;
    end;
end;

procedure TCubxSkinMRUListItem.LoadFromIni(Ini: TCustomIniFile;
  const Section: string);
var
  I: Integer;
  S: string;
begin
  Clear;
  for I := FMaxItems downto 1 do begin
    S := Ini.ReadString(Section, IntToStr(I), '');
    if S <> '' then
      MRUAdd(S);
  end;
end;

procedure TCubxSkinMRUListItem.SaveToIni(Ini: TCustomIniFile;
  const Section: string);
var
  I: Integer;
  A: TCubxSkinMRUItem;
  S: string;
  L: TStringList;
begin
  { NOTE: the pinned compiler's INI handling is ANSI-based (no
    Unicode-capable writer); the file-creation trick below is mirrored
    for structural fidelity — keep MRU filenames ANSI-safe. }
  { If the IniFile doesn't exist create it with Unicode encoding
    otherwise we can't write Unicode strings. }
  if (Ini is TIniFile) and not FileExists(Ini.FileName) then begin
    L := TStringList.Create;
    try
      L.SaveToFile(Ini.FileName, TEncoding.Unicode);
    finally
      L.Free;
    end;
  end;
  for I := 1 to FMaxItems do begin
    if I <= Count then begin
      A := TCubxSkinMRUItem(Items[I - 1]);
      S := A.MRUString;
      Ini.WriteString(Section, IntToStr(I), S);
    end
    else
      Ini.DeleteKey(Section, IntToStr(I));
  end;
end;

procedure TCubxSkinMRUListItem.SetHidePathExtension(
  const Value: Boolean);
begin
  if FHidePathExtension <> Value then begin
    FHidePathExtension := Value;
    MRUUpdateCaptions;
  end;
end;

procedure TCubxSkinMRUListItem.SetMaxItems(const Value: Integer);
begin
  if FMaxItems <> Value then begin
    FMaxItems := Value;
    if Count > FMaxItems then begin
      while Count > FMaxItems do
        Items[Count - 1].Free;
      MRUUpdateCaptions;
    end;
  end;
end;

end.