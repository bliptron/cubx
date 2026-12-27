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

unit CubxShowMain;

{ CubxShow demo shell for Cubx validation.

  Architecture only - no explorer functionality. The PoC exercises:
  - showing/hiding toolbars, panels and the status bar (View menu
    toggles, checkmarks follow state),
  - moving toolbars (grip drag) and dockable panels (title-bar drag,
    re-docking between docks, floating),
  - icon display everywhere: toolbars, folder tree and file list, all
    rasterized at one shared size at runtime from demo/cubxshow/assets/icons/<set>/
    via resvg.dll (see CubxShowIcons).

  The layout mirrors CubicAdventurer's Main.dfm: menu-as-toolbar plus
  toolbars on a top dock, a folders dock on the left, a files dock in
  the client area and a status bar at the bottom.

  Everything is built in code (no .lfm, no design-time registration).
  Run with --selftest to dump geometry and icon ink statistics to
  selftest.txt next to the executable. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, ComCtrls, ExtCtrls, Dialogs,
  Menus, LCLType,
  CubxCommon, CubxDpi, CubxDock, CubxToolbar, CubxDockPanels, CubxItem,
  CubxSkinItems, CubxSkins, CubxDefaultSkins, CubxControls, CubxEditors,
  CubxExtEditors, CubxCustomizer, CubxShowIcons;

type

  { Click handler behind a View-menu toggle item. TCubxItem.OnClick is a
    TNotifyEvent (of object), which anonymous methods cannot fill, so
    each toggle gets a small helper instance instead. The form keeps
    them alive and frees them in its destructor. }

  TToggleHandler = class
  private
    FTarget: TControl;
  public
    constructor Create(ATarget: TControl);
    procedure Click(Sender: TObject);
  end;

  { Size/Tint menu-bar item. TCubxItem.ItemStyle is protected (the
    legacy design keeps it protected too), so outside code cannot set it;
    the legacy design's blessed path is an item subclass that configures the
    style from inside - the MDI button/separator items do exactly that in
    their constructors - so CubxShow mirrors it. }

  TCubxShowOptionItem = class(TCubxSkinItem)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  { TCubxShowForm }

  TCubxShowForm = class(TForm)
  private
    FSelfTest: Boolean;
    FTestDone: Boolean;
    FTestTimer: TTimer;
    FInkReport: TStringList;
    FToggleHandlers: TList;
    FIconsDir: string;
    FIconSetIndex: Integer;
    { Icon options (Option-A hot rebuild): the source lists feed the
      image lists; FIconSize is the shared raster size in pixels and
      FTintHex is the ink colour. Changing either re-rasterizes into the
      existing lists - no restart, no control rewiring. FLogging suppresses
      the per-icon ink-report lines during the self-test rebuild exercise. }
    FToolbarSources, FTreeSources, FFilesSources: TStringList;
    FIconSize: Integer;
    FTintHex: string;
    FLogging: Boolean;
    SizePopup, IconSetPopup, SkinPopup: TPopupMenu;
    TintMenuItem: TCubxItem;
    Customizer: TCubxCustomizer;
    WidgetsForm: TForm;
    { Docks }
    TopDock: TCubxDock;
    LeftDock: TCubxMultiDock;
    FilesDock: TCubxMultiDock;
    { Toolbars }
    MenuToolbar: TCubxSkinToolbar;
    StdToolbar: TCubxSkinToolbar;
    NavToolbar: TCubxSkinToolbar;
    ViewToolbar: TCubxSkinToolbar;
    { Dockable panels and their content }
    FoldersPanel: TCubxDockablePanel;
    FilesPanel: TCubxDockablePanel;
    DockSplitter: TSplitter;
    Tree: TTreeView;
    Files: TListView;
    StatusBar: TStatusBar;
    { Image lists }
    ILToolbar: TImageList;
    ILTree: TImageList;
    ILFiles: TImageList;
    procedure BuildImageLists;
    procedure BuildIconSources;
    procedure RebuildImageLists;
    procedure FillImageList(AList: TImageList; const ALabel: string;
      ASources: TStrings; ASize: Integer; APadding: Integer = 0);
    procedure BuildDocks;
    procedure BuildToolbars;
    procedure BuildIconOptions;
    function IconStyleDir: string;
    procedure SizeItemClick(Sender: TObject);
    procedure TintItemClick(Sender: TObject);
    procedure IconSetItemClick(Sender: TObject);
    procedure SkinItemClick(Sender: TObject);
    procedure FontItemClick(Sender: TObject);
    procedure SizePicked(Sender: TObject);
    procedure IconSetPicked(Sender: TObject);
    procedure SkinPicked(Sender: TObject);
    procedure ExerciseRebuild;
    procedure ExerciseLayout;
    procedure BuildPanels;
    procedure AddToggle(ASubmenu: TCubxItem; const ACaption: string;
      ATarget: TControl);
    procedure SetPanelCaption(APanel: TCubxDockablePanel;
      const ACaption: string);
    procedure ItemNoOp(Sender: TObject);
    procedure LockLayoutClick(Sender: TObject);
    procedure ResetLayoutClick(Sender: TObject);
    procedure ExitClick(Sender: TObject);
    procedure AboutClick(Sender: TObject);
    procedure CustomizerClick(Sender: TObject);
    procedure WidgetsClick(Sender: TObject);
    procedure SelfTestTick(Sender: TObject);
    procedure WriteSelfTest;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

var
  CubxShowForm: TCubxShowForm;

implementation

{ ---- Font-chain probe (self-test diagnostics) ----
  The panel caption bars were reported to render plain-ASCII captions
  ('Folders'/'Files') as fullwidth, CJK-looking glyphs. These helpers
  dump every font the caption painter can reach: the TFont state of
  each control, the LOGFONT GDI actually built for
  CubxToolbarFont.Handle, the face name GDI resolves when that handle
  is selected into a DC (font-substitution detector), and direct
  render metrics of 'Folders' through the same LCL canvas path that
  TCubxItemViewer.DrawItemCaption uses (Canvas.TextOut). }

type
  { FontSettings is protected on TCubxSkinCustomItem; a descendant
    accessor lets the probe read it without touching the library. }
  TCubxShowSkinItemAccess = class(TCubxSkinCustomItem);

  { Protected measurement hooks of the skin viewer, exposed for the
    caption-size probe. }
  TCubxShowSkinViewerAccess = class(TCubxSkinItemViewer)
  public
    procedure AccessGetTextInfo(ACanvas: TCanvas; AState: TCubxSkinStatesType;
      out TextInfo: TCubxTextInfo);
    procedure AccessCalcSize(const ACanvas: TCanvas; var W, H: Integer);
    function AccessIsToolbarStyle: Boolean;
  end;

  { ANSI LOGFONT layout - read via GetObjectA to see what GDI built. }
  TCubxShowLogFontA = record
    lfHeight: Integer;
    lfWidth: Integer;
    lfEscapement: Integer;
    lfOrientation: Integer;
    lfWeight: Integer;
    lfItalic: Byte;
    lfUnderline: Byte;
    lfStrikeOut: Byte;
    lfCharSet: Byte;
    lfOutPrecision: Byte;
    lfClipPrecision: Byte;
    lfQuality: Byte;
    lfPitchAndFamily: Byte;
    lfFaceName: array[0..31] of AnsiChar;
  end;

function GdiGetObjectA(H: NativeUInt; C: Integer; pv: Pointer): Integer;
  external 'gdi32' name 'GetObjectA';
function GdiGetTextFaceA(DC: NativeUInt; C: Integer; Face: PAnsiChar): Integer;
  external 'gdi32' name 'GetTextFaceA';
function GdiGetStockObject(FN: Integer): NativeUInt;
  external 'gdi32' name 'GetStockObject';
function GdiSelectObject(DC: NativeUInt; Obj: NativeUInt): NativeUInt;
  external 'gdi32' name 'SelectObject';
function UserGetDC(H: NativeUInt): NativeUInt;
  external 'user32' name 'GetDC';
function UserReleaseDC(H: NativeUInt; DC: NativeUInt): Integer;
  external 'user32' name 'ReleaseDC';

const
  StockDefaultGuiFont = 17; { DEFAULT_GUI_FONT }

function AnsiCharsToStr(const ABuf: array of AnsiChar): string;
var
  N: Integer;
begin
  N := 0;
  while (N < Length(ABuf)) and (ABuf[N] <> #0) do
    Inc(N);
  SetString(Result, @ABuf[0], N);
end;

procedure LogFontInfo(SL: TStringList; const ALabel: string; AF: TFont);
var
  S: string;
begin
  if AF = nil then begin
    SL.Add(ALabel + ': <nil>');
    Exit;
  end;
  S := '';
  if fsBold in AF.Style then S := S + 'B';
  if fsItalic in AF.Style then S := S + 'I';
  if fsUnderline in AF.Style then S := S + 'U';
  if fsStrikeOut in AF.Style then S := S + 'S';
  SL.Add(ALabel + ': name=[' + AF.Name + '] size=' + IntToStr(AF.Size) +
    ' h=' + IntToStr(AF.Height) + ' ppi=' + IntToStr(AF.PixelsPerInch) +
    ' charset=' + IntToStr(Ord(AF.CharSet)) +
    ' pitch=' + IntToStr(Ord(AF.Pitch)) +
    ' quality=' + IntToStr(Ord(AF.Quality)) +
    ' style=[' + S + ']');
end;

procedure LogGdiHandle(SL: TStringList; const ALabel: string;
  H: NativeUInt);
var
  LF: TCubxShowLogFontA;
  Face: array[0..63] of AnsiChar;
  DC: NativeUInt;
  OldObj: NativeUInt;
  N: Integer;
begin
  if H = 0 then begin
    SL.Add(ALabel + ': <null handle>');
    Exit;
  end;
  FillChar(LF, SizeOf(LF), 0);
  N := GdiGetObjectA(H, SizeOf(LF), @LF);
  if N = 0 then
    SL.Add(ALabel + ': GetObjectA failed')
  else
    SL.Add(ALabel + ': built face=[' + AnsiCharsToStr(LF.lfFaceName) +
      '] h=' + IntToStr(LF.lfHeight) +
      ' weight=' + IntToStr(LF.lfWeight) +
      ' charset=' + IntToStr(LF.lfCharSet) +
      ' pitch=' + IntToStr(LF.lfPitchAndFamily) +
      ' quality=' + IntToStr(LF.lfQuality) +
      ' italic=' + IntToStr(LF.lfItalic) +
      ' underline=' + IntToStr(LF.lfUnderline));
  DC := UserGetDC(0);
  if DC <> 0 then begin
    OldObj := GdiSelectObject(DC, H);
    FillChar(Face, SizeOf(Face), 0);
    N := GdiGetTextFaceA(DC, 63, @Face[0]);
    SL.Add(ALabel + ': resolved face=[' + AnsiCharsToStr(Face) + ']');
    GdiSelectObject(DC, OldObj);
    UserReleaseDC(0, DC);
  end;
end;

procedure RenderProbe(SL: TStringList; const ALabel: string; AF: TFont;
  const S: string);
var
  Bmp: TBitmap;
  X, Y: Integer;
  TW, TH, Ink, MinX, MaxX, MinY, MaxY: Integer;
  C: TColor;
  L, R, G, B: Integer;
begin
  Bmp := TBitmap.Create;
  try
    Bmp.Width := 400;
    Bmp.Height := 80;
    Bmp.Canvas.Brush.Color := clWhite;
    Bmp.Canvas.FillRect(Bmp.Canvas.ClipRect);
    Bmp.Canvas.Font.Assign(AF);
    Bmp.Canvas.Brush.Style := bsClear;
    Bmp.Canvas.TextOut(5, 5, S);
    TW := Bmp.Canvas.TextWidth(S);
    TH := Bmp.Canvas.TextHeight(S);
    Ink := 0;
    MinX := Bmp.Width; MaxX := -1; MinY := Bmp.Height; MaxY := -1;
    for Y := 0 to Bmp.Height - 1 do
      for X := 0 to Bmp.Width - 1 do begin
        C := Bmp.Canvas.Pixels[X, Y];
        { LCL TColor layout is $00BBGGRR (no GetRValue in LCL). }
        R := (C shr 16) and $FF;
        G := (C shr 8) and $FF;
        B := C and $FF;
        L := (R * 299 + G * 587 + B * 114) div 1000;
        if L < 128 then begin
          Inc(Ink);
          if X < MinX then MinX := X;
          if X > MaxX then MaxX := X;
          if Y < MinY then MinY := Y;
          if Y > MaxY then MaxY := Y;
        end;
      end;
    if Ink > 0 then
      SL.Add(ALabel + ' "' + S + '": TextW=' + IntToStr(TW) +
        ' TextH=' + IntToStr(TH) + ' ink=' + IntToStr(Ink) +
        ' bbox=' + IntToStr(MaxX - MinX + 1) + 'x' +
        IntToStr(MaxY - MinY + 1) + ' @(' + IntToStr(MinX) + ',' +
        IntToStr(MinY) + ')')
    else
      SL.Add(ALabel + ' "' + S + '": TextW=' + IntToStr(TW) +
        ' TextH=' + IntToStr(TH) + ' NO INK');
  finally
    Bmp.Free;
  end;
end;

procedure TCubxShowSkinViewerAccess.AccessGetTextInfo(ACanvas: TCanvas;
  AState: TCubxSkinStatesType; out TextInfo: TCubxTextInfo);
begin
  GetTextInfo(ACanvas, AState, TextInfo);
end;

procedure TCubxShowSkinViewerAccess.AccessCalcSize(const ACanvas: TCanvas;
  var W, H: Integer);
begin
  CalcSize(ACanvas, W, H);
end;

function TCubxShowSkinViewerAccess.AccessIsToolbarStyle: Boolean;
begin
  Result := IsToolbarStyle;
end;

function MulDivInt(Value, Num, Den: Integer): Integer;
begin
  Result := Integer(Int64(Value) * Num div Den);
end;

{ Probe the caption spacer viewer the way TCubxView.CalculatePositions
  measures items: a TCanvas on the screen DC, font from the view, then
  GetTextInfo and CalcSize. Also does the same on a plain bitmap canvas. }
procedure ProbeCaptionViewer(SL: TStringList; const ALabel: string;
  AToolbar: TCubxCustomToolbar);
var
  V: TCubxItemViewer;
  Bmp: TBitmap;
  TC: TCanvas;
  DC: NativeUInt;
  TI: TCubxTextInfo;
  W, H: Integer;
begin
  if (AToolbar = nil) or (AToolbar.View.ViewerCount = 0) then Exit;
  V := AToolbar.View.Viewers[0];
  if not (V is TCubxSkinItemViewer) then Exit;
  SL.Add('  ' + ALabel + ' caption viewer: ' + V.Item.ClassName +
    ' toolbarStyle=' +
    BoolToStr(TCubxShowSkinViewerAccess(V).AccessIsToolbarStyle, True));

  Bmp := TBitmap.Create;
  try
    Bmp.Width := 400;
    Bmp.Height := 80;
    TCubxShowSkinViewerAccess(V).AccessGetTextInfo(Bmp.Canvas, sknsNormal, TI);
    SL.Add('    GetTextInfo(bitmap canvas): shown=' +
      BoolToStr(TI.IsCaptionShown, True) + ' text=[' + TI.Text + '] size=' +
      IntToStr(TI.TextSize.cx) + 'x' + IntToStr(TI.TextSize.cy) +
      ' flags=$' + IntToHex(TI.TextFlags, 8) +
      ' angle=' + IntToStr(Ord(TI.TextAngle)));
    LogFontInfo(SL, '      canvas font after GetTextInfo', Bmp.Canvas.Font);
    W := 0;
    H := 0;
    TCubxShowSkinViewerAccess(V).AccessCalcSize(Bmp.Canvas, W, H);
    SL.Add('    CalcSize(bitmap canvas)=' + IntToStr(W) + 'x' + IntToStr(H));
  finally
    Bmp.Free;
  end;

  TC := TCanvas.Create;
  DC := UserGetDC(0);
  try
    TC.Handle := DC;
    TC.Font.Assign(CubxToolbarFont);
    TC.Font.Height := MulDivInt(TC.Font.Height,
      CubxGetMonitorDPI(AToolbar.Handle), TC.Font.PixelsPerInch);
    W := 0;
    H := 0;
    TCubxShowSkinViewerAccess(V).AccessCalcSize(TC, W, H);
    SL.Add('    CalcSize(screen-DC canvas)=' + IntToStr(W) + 'x' +
      IntToStr(H));
    LogFontInfo(SL, '      canvas font after CalcSize', TC.Font);
    LogGdiHandle(SL, '      canvas font handle', NativeUInt(TC.Font.Handle));
  finally
    TC.Handle := 0;
    TC.Free;
    UserReleaseDC(0, DC);
  end;
end;

{ Log the viewers of a toolbar: item class, caption (raw bytes as
  hex, to spot encoding surprises), bounds, visibility and the skin
  item's FontSettings. }
procedure LogToolbarContents(SL: TStringList; const ALabel: string;
  AToolbar: TCubxCustomToolbar);
var
  I, J: Integer;
  V: TCubxItemViewer;
  Item: TCubxItem;
  R: TRect;
  FS: TCubxFontSettings;
  StyleS, HexS: string;
begin
  SL.Add('  ' + ALabel + ' content: ' + IntToStr(AToolbar.Width) + 'x' +
    IntToStr(AToolbar.Height) + ' base=' +
    IntToStr(AToolbar.View.BaseSize.X) + 'x' +
    IntToStr(AToolbar.View.BaseSize.Y) + ' viewers=' +
    IntToStr(AToolbar.View.ViewerCount));
  for I := 0 to AToolbar.View.ViewerCount - 1 do begin
    V := AToolbar.View.Viewers[I];
    Item := V.Item;
    R := V.BoundsRect;
    StyleS := '';
    HexS := '';
    if Item is TCubxSkinCustomItem then begin
      FS := TCubxShowSkinItemAccess(Item).FontSettings;
      if fsBold in FS.Style then StyleS := StyleS + 'B';
      if fsItalic in FS.Style then StyleS := StyleS + 'I';
      if fsUnderline in FS.Style then StyleS := StyleS + 'U';
      HexS := ' fsName=[' + FS.Name + '] fsSize=' + IntToStr(FS.Size) +
        ' fsStyle=[' + StyleS + ']' +
        ' cw=' + IntToStr(TCubxShowSkinItemAccess(Item).CustomWidth) +
        ' ch=' + IntToStr(TCubxShowSkinItemAccess(Item).CustomHeight) +
        ' anc=' + BoolToStr(TCubxShowSkinItemAccess(Item).Anchored, True);
    end;
    for J := 1 to Length(Item.Caption) do
      HexS := HexS + ' ' + IntToHex(Ord(Item.Caption[J]), 2);
    SL.Add('    v[' + IntToStr(I) + '] ' + Item.ClassName +
      ' show=' + BoolToStr(V.Show, True) +
      ' rect=' + IntToStr(R.Left) + ',' + IntToStr(R.Top) + ',' +
      IntToStr(R.Right) + ',' + IntToStr(R.Bottom) +
      ' size=' + IntToStr(R.Right - R.Left) + 'x' +
      IntToStr(R.Bottom - R.Top) +
      ' vis=' + BoolToStr(Item.Visible, True) +
      ' en=' + BoolToStr(Item.Enabled, True) +
      ' cap=[' + Item.Caption + ']' + HexS);
  end;
end;

{ Recursively log every Cubx toolbar inside a control (the dockable
  panels keep their caption toolbar two levels deep) plus its font. }
procedure ProbeToolbars(SL: TStringList; const ALabel: string;
  ARoot: TWinControl);
var
  I: Integer;
  C: TControl;
  MS: string;
begin
  for I := 0 to ARoot.ControlCount - 1 do begin
    C := ARoot.Controls[I];
    if C is TCubxCustomToolbar then begin
      MS := 'maxsize=<n/a>';
      if C is TCubxSkinToolbar then
        MS := 'maxsize=' + IntToStr(TCubxSkinToolbar(C).MaxSize);
      SL.Add('  ' + ALabel + ' internal toolbar [' + C.Name + '] ' +
        IntToStr(C.Width) + 'x' + IntToStr(C.Height) + ' top=' +
        IntToStr(C.Top) + ' left=' + IntToStr(C.Left) + ' ' + MS +
        ' nc=' + IntToStr(TCubxCustomDockableWindow(C).NonClientWidth) +
        'x' + IntToStr(TCubxCustomDockableWindow(C).NonClientHeight));
      LogFontInfo(SL, '    font', C.Font);
      LogGdiHandle(SL, '    handle', NativeUInt(C.Font.Handle));
      LogToolbarContents(SL, '    ', TCubxCustomToolbar(C));
      ProbeCaptionViewer(SL, ALabel, TCubxCustomToolbar(C));
    end;
    if C is TWinControl then
      ProbeToolbars(SL, ALabel, TWinControl(C));
  end;
end;

{ Icon option presets. Sizes are multipliers x 100 (stored in the menu
  item Tag); tints are the hex ink colours substituted for
  'currentColor' at rasterize time. The Yellow tint (#F7D673) is the
  dominant body colour sampled from this machine's actual Windows shell
  folder icon (SHGetFileInfo, Win10 22H2, 32px): the shell's folder
  yellow is a soft gold, not a saturated one. }
const
  { One raster size for every image list (toolbar, tree, file list) so
    all icons read the same size; the Size option picks it uniformly. }
  DefaultIconSize = 36;
  FileIconPadding = 8;
  IconSizes: array[0..4] of Integer = (16, 24, 36, 48, 64);
  IconSizeNames: array[0..4] of string =
    ('Extra small', 'Small', 'Medium', 'Large', 'Extra large');
  IconSetNames: array[0..2] of string =
    ('Outline', 'Solid', 'Colour');
  IconSetDirs: array[0..2] of string =
    ('outline', 'solid', 'colour');
  DefaultIconSetIndex = 2;
  SkinNames: array[0..2] of string =
    ('Default', 'Chrome', 'Pastel');

{ First existing 'assets/icons' folder walking up from the executable's
  directory (the exe lives in demo/cubxshow/, icon sets in
  demo/cubxshow/assets/icons/). '' when not found.
  Note: ExtractFilePath on a trailing-separator path returns the same
  string, so trailing separators are stripped first and the walk-up
  cuts at the last separator manually. }
function FindIconsDir: string;
var
  Dir: string;
  I: Integer;
begin
  Result := '';
  Dir := ExtractFilePath(ParamStr(0));
  while (Dir <> '') and (Dir[Length(Dir)] in ['\', '/']) do
    SetLength(Dir, Length(Dir) - 1);
  while Dir <> '' do
  begin
    if DirectoryExists(Dir + '\assets\icons') then
      Exit(Dir + '\assets\icons');
    I := Length(Dir);
    while (I > 0) and not (Dir[I] in ['\', '/']) do
      Dec(I);
    if I = 0 then
      Break;
    SetLength(Dir, I - 1);
  end;
end;

{ TToggleHandler }

constructor TToggleHandler.Create(ATarget: TControl);
begin
  inherited Create;
  FTarget := ATarget;
end;

procedure TToggleHandler.Click(Sender: TObject);
begin
  FTarget.Visible := not FTarget.Visible;
  TCubxItem(Sender).Checked := FTarget.Visible;
  { Re-arrange after show/hide: a dock re-arranges its toolbars, and so
    does a dock when a toolbar inside it changed visibility. }
  if FTarget is TCubxDock then
    TCubxDock(FTarget).ArrangeToolbars
  else if (FTarget is TCubxCustomToolbar) and (FTarget.Parent is TCubxDock) then
    TCubxDock(FTarget.Parent).ArrangeToolbars;
end;

{ TCubxShowForm }

constructor TCubxShowForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Caption := 'CubxShow - Cubx demo';
  Width := 1080;
  Height := 640;
  Position := poScreenCenter;

  FSelfTest := (ParamCount > 0) and
    ((ParamStr(1) = '--selftest') or (ParamStr(1) = '-selftest'));
  FInkReport := TStringList.Create;
  FToolbarSources := TStringList.Create;
  FTreeSources := TStringList.Create;
  FFilesSources := TStringList.Create;
  FIconSize := DefaultIconSize;
  FIconSetIndex := DefaultIconSetIndex;
  FTintHex := SvgInkColor;
  FLogging := True;
  FToggleHandlers := TList.Create;
  FIconsDir := FindIconsDir;

  BuildImageLists;
  BuildDocks;
  BuildToolbars;
  BuildPanels;
  Customizer := TCubxCustomizer.Create(Self);
  Customizer.Images := ILToolbar;
  Customizer.MenuBar := MenuToolbar;

  if FSelfTest then
  begin
    FTestTimer := TTimer.Create(Self);
    FTestTimer.Interval := 600;
    FTestTimer.OnTimer := @SelfTestTick;
    FTestTimer.Enabled := True;
  end;
end;

destructor TCubxShowForm.Destroy;
var
  I: Integer;
begin
  for I := 0 to FToggleHandlers.Count - 1 do
    TToggleHandler(FToggleHandlers[I]).Free;
  FToggleHandlers.Free;
  FInkReport.Free;
  FToolbarSources.Free;
  FTreeSources.Free;
  FFilesSources.Free;
  inherited Destroy;
end;

procedure TCubxShowForm.FillImageList(AList: TImageList; const ALabel: string;
  ASources: TStrings; ASize: Integer; APadding: Integer = 0);
var
  I: Integer;
  Bmp: TBitmap;
begin
  { Refill in place: Clear first, so the controls keep referencing the
    same TImageList object, and the source order (hence every item's
    ImageIndex) stays unchanged across rebuilds. }
  AList.Clear;
  AList.Width := ASize + 2 * APadding;
  AList.Height := ASize;
  for I := 0 to ASources.Count - 1 do
  begin
    Bmp := nil;
    try
      Bmp := SvgBitmap(IconStyleDir + '/' + ASources[I], ASize, FTintHex,
        APadding);
      { nil mask: TImageList reads the bitmap's alpha channel. }
      AList.Add(Bmp, nil);
      if FLogging then
        FInkReport.Add(ALabel + '[' + IntToStr(I) + '] ' + ASources[I] +
          ': ' + IntToStr(InkCount(Bmp)) + ' ink px');
    except
      on E: Exception do
      begin
        FreeAndNil(Bmp);
        { Keep index alignment: a blank placeholder holds the slot. }
        Bmp := BlankBitmap(ASize, APadding);
        AList.Add(Bmp, nil);
        if FLogging then
          FInkReport.Add(ALabel + '[' + IntToStr(I) + '] ' + ASources[I] +
            ': FAILED - ' + E.Message);
      end;
    end;
    Bmp.Free;
  end;
end;

procedure TCubxShowForm.BuildImageLists;
begin
  ILToolbar := TImageList.Create(Self);
  ILTree := TImageList.Create(Self);
  ILFiles := TImageList.Create(Self);

  if FIconsDir = '' then
  begin
    FInkReport.Add('WARNING: icons directory not found - lists left empty');
    Exit;
  end;

  BuildIconSources;
  RebuildImageLists;
end;

procedure TCubxShowForm.BuildIconSources;

  procedure AddAll(AList: TStringList; const ASources: array of string);
  var
    I: Integer;
  begin
    for I := Low(ASources) to High(ASources) do
      AList.Add(ASources[I]);
  end;

begin
  { Source order = image-list index order. The toolbar list also feeds
    the ImageIndex lookups in AddToolItem/AddLeaf. }
  AddAll(FToolbarSources, [
    'new.svg', 'folder-open.svg', 'save.svg',
    'cut.svg', 'copy.svg', 'paste.svg',
    'refresh-ccw.svg', 'exit.svg',
    'new-window.svg', 'tab-close.svg',
    'tab-undo.svg', 'select-all.svg',
    'options.svg', 'properties.svg',
    'about.svg', 'terminal.svg',
    'circle-arrow-left.svg', 'circle-arrow-right.svg',
    'circle-arrow-up.svg', 'folder-plus.svg',
    'trash.svg', 'view-large.svg',
    'view-small.svg', 'view-list.svg',
    'view-details.svg', 'view-tiles.svg',
    'sort.svg', 'filter.svg', 'group.svg']);

  { Tree icons. Every image list is rasterized at the same IconSize
    (see RebuildImageLists); the SVGs rasterize natively at whatever size
    is asked for, so there is no upscaling blur. }
  AddAll(FTreeSources, [
    'disk-drive.svg', 'network.svg', 'folder.svg',
    'folder-open.svg', 'category.svg',
    'image.svg', 'node-tree.svg']);

  AddAll(FFilesSources, [
    'node-tree.svg', 'image.svg',
    'playlist.svg', 'terminal.svg',
    'stack.svg', 'options.svg',
    'duplicate.svg', 'file-search.svg',
    'language.svg', 'info-bar.svg',
    'folder.svg', 'folder-open.svg',
    'trash.svg', 'category.svg']);
end;

procedure TCubxShowForm.RebuildImageLists;
begin
  { All three lists share FIconSize so icons are consistent in size
    across toolbar, tree and file list; the Size option picks it.
    Icons render in-process through resvg.dll. }
  FillImageList(ILToolbar, 'ILToolbar', FToolbarSources, FIconSize);
  FillImageList(ILTree, 'ILTree', FTreeSources, FIconSize);
  FillImageList(ILFiles, 'ILFiles', FFilesSources, FIconSize,
    FileIconPadding);

  { Controls repaint from the lists on their next paint pass. The
    initial build runs before the controls exist, hence the guards. }
  if Assigned(MenuToolbar) then
    MenuToolbar.Invalidate;
  if Assigned(StdToolbar) then
    StdToolbar.Invalidate;
  if Assigned(NavToolbar) then
    NavToolbar.Invalidate;
  if Assigned(ViewToolbar) then
    ViewToolbar.Invalidate;
  if Assigned(Tree) then
    Tree.Invalidate;
  if Assigned(Files) then
    Files.Invalidate;
end;

procedure TCubxShowForm.BuildDocks;
begin
  { Top dock: menu bar plus toolbars. Position must be set while empty;
    it also assigns Align := alTop. }
  TopDock := TCubxDock.Create(Self);
  TopDock.Position := dpTop;
  TopDock.AllowDrag := True;
  { Allow multiple toolbar rows: toolbars sit side by side within a
    DockRow, and DockRow > 0 stacks rows (the dock grows to fit). }
  TopDock.LimitToOneRow := False;
  TopDock.Parent := Self;

  { Left dock: folder tree panel. Width is re-asserted in BuildPanels
    via the dockable panel (the MultiDock follows the panel's width). }
  LeftDock := TCubxMultiDock.Create(Self);
  LeftDock.Parent := Self;
  LeftDock.Align := alLeft;
  LeftDock.Width := 400;
  LeftDock.Position := dpxLeft;

  { Draggable border between the folders dock and the files dock. }
  DockSplitter := TSplitter.Create(Self);
  DockSplitter.Parent := Self;
  DockSplitter.Align := alLeft;
  DockSplitter.Width := 1;
  DockSplitter.MinSize := 180;
  DockSplitter.ResizeStyle := rsLine;

  { Status bar. }
  StatusBar := TStatusBar.Create(Self);
  StatusBar.Parent := Self;
  StatusBar.Align := alBottom;
  StatusBar.SimpleText :=
    'CubxShow - Cubx demo shell (architecture only)';

  { Client dock: file panel. Created last so alClient fills the rest. }
  FilesDock := TCubxMultiDock.Create(Self);
  FilesDock.Parent := Self;
  FilesDock.Align := alClient;
  FilesDock.Position := dpxClient;
end;

procedure TCubxShowForm.BuildToolbars;

  procedure AddToolItem(AToolbar: TCubxSkinToolbar; const AIconSrc: string);
  var
    Item: TCubxItem;
    Idx: Integer;
  begin
    Item := TCubxSkinItem.Create(nil);
    Idx := FToolbarSources.IndexOf(AIconSrc);
    if Idx >= 0 then
    begin
      Item.Images := ILToolbar;
      Item.ImageIndex := Idx;
    end;
    Item.OnClick := @ItemNoOp;
    AToolbar.Items.Add(Item);
  end;

  procedure AddSep(AToolbar: TCubxSkinToolbar);
  begin
    AToolbar.Items.Add(TCubxSkinSeparatorItem.Create(nil));
  end;

  function AddMenu(const ACaption: string): TCubxItem;
  var
    Item: TCubxItem;
  begin
    Item := TCubxSkinSubmenuItem.Create(nil);
    Item.Caption := ACaption;
    { CA's menu items are text-only; the default display mode would
      reserve image space the menus never use. }
    Item.DisplayMode := nbdmTextOnly;
    MenuToolbar.Items.Add(Item);
    Result := Item;
  end;

  function AddLeaf(ASubmenu: TCubxItem; const ACaption: string;
    const AIconSrc: string): TCubxItem;
  var
    Item: TCubxItem;
    Idx: Integer;
  begin
    Item := TCubxSkinItem.Create(nil);
    Item.Caption := ACaption;
    Idx := FToolbarSources.IndexOf(AIconSrc);
    if Idx >= 0 then
    begin
      Item.Images := ILToolbar;
      Item.ImageIndex := Idx;
    end;
    Item.OnClick := @ItemNoOp;
    ASubmenu.Add(Item);
    Result := Item;
  end;

  procedure AddSubSep(ASubmenu: TCubxItem);
  begin
    ASubmenu.Add(TCubxSkinSeparatorItem.Create(nil));
  end;

var
  FileMenu, EditMenu, ViewMenu, ToolsMenu, HelpMenu: TCubxItem;
  ExitItem, AboutItem, LockItem, ResetItem: TCubxItem;
begin
  { ---- Toolbars first: the View menu toggles target them. ---- }

  StdToolbar := TCubxSkinToolbar.Create(Self);
  StdToolbar.Name := 'StdToolbar';
  StdToolbar.Caption := 'Standard';
  StdToolbar.Images := ILToolbar;
  StdToolbar.DockMode := dmCannotFloat;
  StdToolbar.Parent := TopDock;
  { First toolbar in its row: DockPos 0 keeps the row flush left. }
  StdToolbar.DockPos := 0;

  NavToolbar := TCubxSkinToolbar.Create(Self);
  NavToolbar.Name := 'NavToolbar';
  NavToolbar.Caption := 'Navigation';
  NavToolbar.Images := ILToolbar;
  NavToolbar.DockMode := dmCannotFloat;
  NavToolbar.Parent := TopDock;
  NavToolbar.DockPos := 10;

  ViewToolbar := TCubxSkinToolbar.Create(Self);
  ViewToolbar.Name := 'ViewToolbar';
  ViewToolbar.Caption := 'View';
  ViewToolbar.Images := ILToolbar;
  ViewToolbar.DockMode := dmCannotFloat;
  ViewToolbar.Parent := TopDock;
  ViewToolbar.DockPos := 0;
  { Second toolbar row: the top dock stacks DockRows and grows to fit. }
  ViewToolbar.DockRow := 1;

  { dmCannotFloat: toolbars can still be dragged/re-docked inside the
    window's docks, but never undocked into floating windows. }
  MenuToolbar := TCubxSkinToolbar.Create(Self);
  MenuToolbar.Name := 'MenuToolbar';
  MenuToolbar.Caption := 'Menu Bar';
  MenuToolbar.MenuBar := True;
  MenuToolbar.DockMode := dmCannotFloat;
  { Stretched, wrap shrink mode (SetMenuBar(True) already selects
    tbsmWrap). Default dhSingle grip, so the menu bar is draggable too. }
  MenuToolbar.Stretch := True;
  MenuToolbar.Images := ILToolbar;
  MenuToolbar.Parent := TopDock;
  MenuToolbar.DockPos := 0;

  { Standard toolbar }
  AddToolItem(StdToolbar, 'new.svg');
  AddToolItem(StdToolbar, 'folder-open.svg');
  AddToolItem(StdToolbar, 'save.svg');
  AddSep(StdToolbar);
  AddToolItem(StdToolbar, 'cut.svg');
  AddToolItem(StdToolbar, 'copy.svg');
  AddToolItem(StdToolbar, 'paste.svg');
  AddSep(StdToolbar);
  AddToolItem(StdToolbar, 'refresh-ccw.svg');
  AddSep(StdToolbar);
  AddToolItem(StdToolbar, 'exit.svg');

  { Navigation toolbar }
  AddToolItem(NavToolbar, 'circle-arrow-left.svg');
  AddToolItem(NavToolbar, 'circle-arrow-right.svg');
  AddToolItem(NavToolbar, 'circle-arrow-up.svg');
  AddSep(NavToolbar);
  AddToolItem(NavToolbar, 'folder-plus.svg');
  AddToolItem(NavToolbar, 'trash.svg');

  { View toolbar }
  AddToolItem(ViewToolbar, 'view-large.svg');
  AddToolItem(ViewToolbar, 'view-small.svg');
  AddToolItem(ViewToolbar, 'view-list.svg');
  AddToolItem(ViewToolbar, 'view-details.svg');
  AddToolItem(ViewToolbar, 'view-tiles.svg');
  AddSep(ViewToolbar);
  AddToolItem(ViewToolbar, 'sort.svg');
  AddToolItem(ViewToolbar, 'filter.svg');
  AddToolItem(ViewToolbar, 'group.svg');

  { ---- Menu bar: menus as toolbar items, like CA's MainToolbar. ---- }

  FileMenu := AddMenu('File');
  AddLeaf(FileMenu, 'New Window', 'new-window.svg');
  AddLeaf(FileMenu, 'Open...', 'folder-open.svg');
  AddLeaf(FileMenu, 'Close', 'tab-close.svg');
  AddSubSep(FileMenu);
  ExitItem := AddLeaf(FileMenu, 'Exit', 'exit.svg');
  ExitItem.OnClick := @ExitClick;

  EditMenu := AddMenu('Edit');
  AddLeaf(EditMenu, 'Undo', 'tab-undo.svg');
  AddSubSep(EditMenu);
  AddLeaf(EditMenu, 'Cut', 'cut.svg');
  AddLeaf(EditMenu, 'Copy', 'copy.svg');
  AddLeaf(EditMenu, 'Paste', 'paste.svg');
  AddLeaf(EditMenu, 'Select All', 'select-all.svg');

  ViewMenu := AddMenu('View');
  AddToggle(ViewMenu, 'Menu Bar', MenuToolbar);
  AddToggle(ViewMenu, 'Standard Toolbar', StdToolbar);
  AddToggle(ViewMenu, 'Navigation Toolbar', NavToolbar);
  AddToggle(ViewMenu, 'View Toolbar', ViewToolbar);
  AddSubSep(ViewMenu);
  AddToggle(ViewMenu, 'Folders', LeftDock);
  AddToggle(ViewMenu, 'Files', FilesDock);
  AddToggle(ViewMenu, 'Status Bar', StatusBar);
  AddSubSep(ViewMenu);
  LockItem := AddLeaf(ViewMenu, 'Lock layout', '');
  LockItem.OnClick := @LockLayoutClick;
  ResetItem := AddLeaf(ViewMenu, 'Reset layout', '');
  ResetItem.OnClick := @ResetLayoutClick;

  ToolsMenu := AddMenu('Tools');
  AddLeaf(ToolsMenu, 'Customize...', 'options.svg').OnClick :=
    @CustomizerClick;
  AddLeaf(ToolsMenu, 'Widgets...', 'properties.svg').OnClick :=
    @WidgetsClick;
  AddSubSep(ToolsMenu);
  AddLeaf(ToolsMenu, 'Options', 'options.svg');
  AddLeaf(ToolsMenu, 'Properties', 'properties.svg');
  AddSubSep(ToolsMenu);
  AddLeaf(ToolsMenu, 'Terminal', 'terminal.svg');

  HelpMenu := AddMenu('Help');
  AboutItem := AddLeaf(HelpMenu, 'About', 'about.svg');
  AboutItem.OnClick := @AboutClick;

  BuildIconOptions;

  TopDock.ArrangeToolbars;
end;

{ Size/Tint pickers at the right edge of the menu bar. TCubxShowOptionItem
  instances carry tbisRightAlign (+ tbisNoLineBreak, the same combination
  the legacy design's MDI buttons use), which makes the layout shift them to
  the right edge of the menu row. Clicking pops a standard TPopupMenu
  with radio-checked choices; picking re-rasterizes the image lists in
  place (Option A) - no restart, no control rewiring. }
procedure TCubxShowForm.BuildIconOptions;
var
  Item: TCubxItem;
  MI: TMenuItem;
  I: Integer;

  procedure AddOption(APopup: TPopupMenu; const ACaption: string;
    ATag: Integer; AOnClick: TNotifyEvent; AChecked: Boolean);
  begin
    MI := TMenuItem.Create(APopup);
    MI.Caption := ACaption;
    MI.RadioItem := True;
    MI.Tag := ATag;
    MI.Checked := AChecked;
    MI.OnClick := AOnClick;
    APopup.Items.Add(MI);
  end;

begin
  SizePopup := TPopupMenu.Create(Self);
  for I := Low(IconSizes) to High(IconSizes) do
    AddOption(SizePopup, IconSizeNames[I], IconSizes[I],
      @SizePicked, IconSizes[I] = FIconSize);

  IconSetPopup := TPopupMenu.Create(Self);
  for I := Low(IconSetNames) to High(IconSetNames) do
    AddOption(IconSetPopup, IconSetNames[I], I, @IconSetPicked,
      I = FIconSetIndex);

  SkinPopup := TPopupMenu.Create(Self);
  for I := Low(SkinNames) to High(SkinNames) do
    AddOption(SkinPopup, SkinNames[I], I, @SkinPicked,
      SameText(SkinNames[I], CubxSkinManager.CurrentSkinName));

  Item := TCubxShowOptionItem.Create(nil);
  Item.Caption := 'Size';
  Item.DisplayMode := nbdmTextOnly;
  Item.OnClick := @SizeItemClick;
  MenuToolbar.Items.Add(Item);

  Item := TCubxShowOptionItem.Create(nil);
  Item.Caption := 'Icons';
  Item.DisplayMode := nbdmTextOnly;
  Item.OnClick := @IconSetItemClick;
  MenuToolbar.Items.Add(Item);

  Item := TCubxShowOptionItem.Create(nil);
  Item.Caption := 'Tint';
  Item.DisplayMode := nbdmTextOnly;
  Item.OnClick := @TintItemClick;
  MenuToolbar.Items.Add(Item);
  TintMenuItem := Item;
  TintMenuItem.Enabled := IconSetDirs[FIconSetIndex] <> 'colour';

  Item := TCubxShowOptionItem.Create(nil);
  Item.Caption := 'Skin';
  Item.DisplayMode := nbdmTextOnly;
  Item.OnClick := @SkinItemClick;
  MenuToolbar.Items.Add(Item);

  Item := TCubxShowOptionItem.Create(nil);
  Item.Caption := 'Font';
  Item.DisplayMode := nbdmTextOnly;
  Item.OnClick := @FontItemClick;
  MenuToolbar.Items.Add(Item);
end;

constructor TCubxShowOptionItem.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ItemStyle := ItemStyle + [tbisRightAlign, tbisNoLineBreak];
end;

procedure TCubxShowForm.SizeItemClick(Sender: TObject);
begin
  SizePopup.PopUp(Mouse.CursorPos.X, Mouse.CursorPos.Y);
end;

procedure TCubxShowForm.TintItemClick(Sender: TObject);
var
  CD: TColorDialog;
  C: TColor;
begin
  if not TintMenuItem.Enabled then
    Exit;
  CD := TColorDialog.Create(Self);
  try
    if CubxStringToColor(FTintHex, C) then
      CD.Color := ColorToRGB(C);
    CD.Options := CD.Options + [cdFullOpen];
    if CD.Execute then
    begin
      FTintHex := CubxColorToHTML(CD.Color);
      RebuildImageLists;
    end;
  finally
    CD.Free;
  end;
end;

function TCubxShowForm.IconStyleDir: string;
begin
  if FIconsDir = '' then
    Result := ''
  else
    Result := FIconsDir + '/' + IconSetDirs[FIconSetIndex];
end;

procedure TCubxShowForm.IconSetItemClick(Sender: TObject);
begin
  IconSetPopup.PopUp(Mouse.CursorPos.X, Mouse.CursorPos.Y);
end;

procedure TCubxShowForm.SkinItemClick(Sender: TObject);
begin
  SkinPopup.PopUp(Mouse.CursorPos.X, Mouse.CursorPos.Y);
end;

procedure TCubxShowForm.FontItemClick(Sender: TObject);
var
  FD: TFontDialog;

  procedure ApplyFont(AFont: TFont);
  begin
    FoldersPanel.Toolbar.SystemFont := False;
    FoldersPanel.Toolbar.Font.Assign(AFont);
    FilesPanel.Toolbar.SystemFont := False;
    FilesPanel.Toolbar.Font.Assign(AFont);
    MenuToolbar.SystemFont := False;
    MenuToolbar.Font.Assign(AFont);
    StdToolbar.SystemFont := False;
    StdToolbar.Font.Assign(AFont);
    NavToolbar.SystemFont := False;
    NavToolbar.Font.Assign(AFont);
    ViewToolbar.SystemFont := False;
    ViewToolbar.Font.Assign(AFont);
    Tree.Font.Assign(AFont);
    Files.Font.Assign(AFont);
    StatusBar.Font.Assign(AFont);
  end;

begin
  FD := TFontDialog.Create(Self);
  try
    FD.Font.Assign(Tree.Font);
    FD.Options := FD.Options + [fdEffects];
    if FD.Execute then
      ApplyFont(FD.Font);
  finally
    FD.Free;
  end;
end;

procedure TCubxShowForm.SizePicked(Sender: TObject);
var
  MI: TMenuItem;
  I: Integer;
begin
  MI := Sender as TMenuItem;
  FIconSize := MI.Tag;
  { Mirror the choice back into the radio checks. }
  for I := 0 to SizePopup.Items.Count - 1 do
    SizePopup.Items[I].Checked := SizePopup.Items[I].Tag = MI.Tag;
  RebuildImageLists;
end;

procedure TCubxShowForm.IconSetPicked(Sender: TObject);
var
  MI: TMenuItem;
  I: Integer;
begin
  MI := Sender as TMenuItem;
  FIconSetIndex := MI.Tag;
  for I := 0 to IconSetPopup.Items.Count - 1 do
    IconSetPopup.Items[I].Checked := IconSetPopup.Items[I].Tag = MI.Tag;
  if IconSetDirs[FIconSetIndex] = 'colour' then
    FTintHex := SvgInkColor;
  TintMenuItem.Enabled := IconSetDirs[FIconSetIndex] <> 'colour';
  RebuildImageLists;
end;

procedure TCubxShowForm.SkinPicked(Sender: TObject);
var
  MI: TMenuItem;
  I: Integer;
begin
  MI := Sender as TMenuItem;
  CubxSkinManager.SetSkin(SkinNames[MI.Tag]);
  for I := 0 to SkinPopup.Items.Count - 1 do
    SkinPopup.Items[I].Checked := SkinPopup.Items[I].Tag = MI.Tag;
  Invalidate;
end;

procedure TCubxShowForm.BuildPanels;

  function AddNode(AParent: TTreeNode; const ACaption: string;
    AImageIndex: Integer): TTreeNode;
  begin
    if AParent = nil then
      Result := Tree.Items.Add(nil, ACaption)
    else
      Result := Tree.Items.AddChild(AParent, ACaption);
    Result.ImageIndex := AImageIndex;
    Result.SelectedIndex := AImageIndex;
  end;

  function AddFile(const ACaption, ASize, AType, AModified: string;
    AImageIndex: Integer): TListItem;
  begin
    Result := Files.Items.Add;
    Result.Caption := ACaption;
    Result.ImageIndex := AImageIndex;
    Result.SubItems.Add(ASize);
    Result.SubItems.Add(AType);
    Result.SubItems.Add(AModified);
  end;

var
  PC, CDrive, Users, User, DDrive, Projects, Network: TTreeNode;
  Col: TListColumn;
begin
  { ---- Folders panel (left dock) ---- }
  FoldersPanel := TCubxDockablePanel.Create(Self);
  SetPanelCaption(FoldersPanel, 'C: D:');
  { dmCannotFloat: the panel can be re-docked inside the window's
    MultiDocks, but cannot be dragged out to a floating window. }
  FoldersPanel.DockMode := dmCannotFloat;
  FoldersPanel.Parent := LeftDock;
  { Cubx chrome does not auto-scale with the form's x2.5 DPI scaling, so
    the panel's 160px constructor default would stay tiny on the 240-DPI
    monitor; pick a width that works in runtime pixels. The MultiDock
    follows the dockable panel's width. }
  FoldersPanel.Width := 528;

  Tree := TTreeView.Create(FoldersPanel);
  Tree.Parent := FoldersPanel;
  Tree.Align := alClient;
  Tree.Images := ILTree;
  { Panel title uses the same font as the tree items: no bold, same size. }
  FoldersPanel.Toolbar.SystemFont := False;
  FoldersPanel.Toolbar.Font.Assign(Tree.Font);
  FoldersPanel.Options.RightAlignSpacer.FontSettings.Style := [];

  PC := AddNode(nil, 'This PC', 0);
  CDrive := AddNode(PC, 'Local Disk (C:)', 0);
  Users := AddNode(CDrive, 'Users', 2);
  User := AddNode(Users, 'User', 3);
  AddNode(User, 'Documents', 2);
  AddNode(User, 'Pictures', 2);
  AddNode(User, 'Music', 2);
  AddNode(User, 'Downloads', 2);
  AddNode(CDrive, 'Program Files', 2);
  AddNode(CDrive, 'Windows', 2);
  DDrive := AddNode(PC, 'Data (D:)', 0);
  Projects := AddNode(DDrive, 'Projects', 2);
  Network := AddNode(PC, 'Network', 1);
  AddNode(Network, 'WebDav', 1);
  AddNode(Network, 'Shared', 3);
  Tree.FullExpand;
  Tree.Selected := Projects;
  Projects.MakeVisible;

  { ---- Files panel (client dock) ---- }
  FilesPanel := TCubxDockablePanel.Create(Self);
  SetPanelCaption(FilesPanel, 'D:\Projects');
  FilesPanel.DockMode := dmCannotFloat;
  FilesPanel.Parent := FilesDock;

  Files := TListView.Create(FilesPanel);
  Files.Parent := FilesPanel;
  Files.Align := alClient;
  Files.ViewStyle := vsReport;
  Files.SmallImages := ILFiles;
  Files.Font.Assign(Tree.Font);

  Col := Files.Columns.Add;
  Col.Caption := 'Name';
  Col.Width := 250;
  Col := Files.Columns.Add;
  Col.Caption := 'Size';
  Col.Width := 100;
  Col.Alignment := taRightJustify;
  Col := Files.Columns.Add;
  Col.Caption := 'Type';
  Col.Width := 170;
  Col := Files.Columns.Add;
  Col.Caption := 'Date modified';
  Col.Width := 170;

  { Panel title uses the same font as the file items: no bold, same size. }
  FilesPanel.Toolbar.SystemFont := False;
  FilesPanel.Toolbar.Font.Assign(Files.Font);
  FilesPanel.Options.RightAlignSpacer.FontSettings.Style := [];

  AddFile('src', '', 'File folder', '2026-12-18 14:22', 10);
  AddFile('dist', '', 'File folder', '2026-12-24 09:05', 10);
  AddFile('docs', '', 'File folder', '2026-12-20 11:40', 11);
  AddFile('assets', '', 'File folder', '2026-12-19 16:10', 10);
  AddFile('readme.txt', '4 KB', 'Text Document', '2026-12-23 10:15', 0);
  AddFile('notes.txt', '2 KB', 'Text Document', '2026-12-22 17:48', 0);
  AddFile('CHANGELOG', '8 KB', 'File', '2026-12-24 08:30', 9);
  AddFile('main.pas', '46 KB', 'Pascal Source', '2026-12-26 18:21', 3);
  AddFile('utils.pas', '12 KB', 'Pascal Source', '2026-12-21 13:05', 3);
  AddFile('cubxshow.lpi', '3 KB', 'Lazarus Project', '2026-12-26 19:02', 5);
  AddFile('package.json', '2 KB', 'JSON File', '2026-12-20 09:12', 8);
  AddFile('config.ini', '1 KB', 'Configuration Settings', '2026-12-18 22:40', 5);
  AddFile('query.sql', '6 KB', 'SQL Script', '2026-12-15 15:33', 7);
  AddFile('po.po', '18 KB', 'PO File', '2026-12-17 12:08', 8);
  AddFile('build.ps1', '5 KB', 'PowerShell Script', '2026-12-24 07:55', 3);
  AddFile('holiday.png', '1,248 KB', 'PNG Image', '2026-12-10 14:27', 1);
  AddFile('banner.jpg', '842 KB', 'JPEG Image', '2026-12-11 16:04', 1);
  AddFile('photo_2026.png', '2,310 KB', 'PNG Image', '2026-12-25 20:18', 1);
  AddFile('logo.svg', '7 KB', 'SVG Image', '2026-12-19 16:11', 1);
  AddFile('track01.mp3', '4,520 KB', 'MP3 Audio', '2026-12-05 11:50', 2);
  AddFile('backup.zip', '15,360 KB', 'ZIP Archive', '2026-12-24 09:10', 4);
  AddFile('setup.exe', '28,640 KB', 'Application', '2026-12-24 09:08', 6);
  AddFile('shortcut.lnk', '1 KB', 'Shortcut', '2026-12-19 08:45', 6);
  AddFile('old.dat', '512 KB', 'DAT File', '2026-11-30 18:02', 12);
  AddFile('app.log', '34 KB', 'Log File', '2026-12-26 21:14', 9);
end;

procedure TCubxShowForm.AddToggle(ASubmenu: TCubxItem; const ACaption: string;
  ATarget: TControl);
var
  Item: TCubxItem;
  H: TToggleHandler;
begin
  Item := TCubxSkinItem.Create(nil);
  Item.Caption := ACaption;
  Item.Checked := ATarget.Visible;
  H := TToggleHandler.Create(ATarget);
  FToggleHandlers.Add(H);
  Item.OnClick := @H.Click;
  ASubmenu.Add(Item);
end;

procedure TCubxShowForm.SetPanelCaption(APanel: TCubxDockablePanel;
  const ACaption: string);
begin
  APanel.Caption := ACaption;
  { The base Caption setter is a plain field write; CM_TEXTCHANGED is
    what syncs the caption title label (FOptions.CaptionLabel). }
  APanel.Perform(CM_TEXTCHANGED, 0, 0);
end;

procedure TCubxShowForm.ItemNoOp(Sender: TObject);
begin
  { Demo: no functionality by design. }
end;

procedure TCubxShowForm.LockLayoutClick(Sender: TObject);
var
  Locked: Boolean;
begin
  Locked := not TCubxItem(Sender).Checked;
  TCubxItem(Sender).Checked := Locked;
  { Disable drag handling on every dock (removes the toolbar grips and
    blocks panel moves) and freeze the folder/files splitter. }
  TopDock.AllowDrag := not Locked;
  LeftDock.AllowDrag := not Locked;
  FilesDock.AllowDrag := not Locked;
  if Assigned(DockSplitter) then
    DockSplitter.Enabled := not Locked;
end;

procedure TCubxShowForm.ResetLayoutClick(Sender: TObject);
begin
  { Restore the default arrangement after dragging toolbars/panels
    around (docking is layout-only state: CurrentDock + DockRow/DockPos). }
  TopDock.LimitToOneRow := False;
  MenuToolbar.CurrentDock := TopDock;
  MenuToolbar.DockRow := 0;
  MenuToolbar.DockPos := 0;
  StdToolbar.CurrentDock := TopDock;
  StdToolbar.DockRow := 0;
  StdToolbar.DockPos := 0;
  NavToolbar.CurrentDock := TopDock;
  NavToolbar.DockRow := 0;
  NavToolbar.DockPos := 10;
  ViewToolbar.CurrentDock := TopDock;
  ViewToolbar.DockRow := 1;
  ViewToolbar.DockPos := 0;
  TopDock.ArrangeToolbars;

  FoldersPanel.CurrentDock := LeftDock;
  FoldersPanel.DockPos := 0;
  FoldersPanel.DockRow := 0;
  FilesPanel.CurrentDock := FilesDock;
  FilesPanel.DockPos := 0;
  FilesPanel.DockRow := 0;
  LeftDock.ArrangeToolbars;
  FilesDock.ArrangeToolbars;
end;

procedure TCubxShowForm.ExitClick(Sender: TObject);
begin
  Close;
end;

procedure TCubxShowForm.AboutClick(Sender: TObject);
begin
  ShowMessage('CubxShow - Cubx demo' + #13#10 +
    'Cubx architecture PoC: toolbars, docks, panels, icons.');
end;

procedure TCubxShowForm.CustomizerClick(Sender: TObject);
begin
  if Assigned(Customizer) then
    Customizer.Show;
end;

{ Standalone widgets showcase form. The layout is built in the constructor
  (at 96-DPI design coordinates) so the LCL scales the form and every child
  together after construction, exactly like the Customizer form. }
type
  TWidgetsForm = class(TForm)
  public
    constructor Create(AOwner: TComponent); override;
  end;

constructor TWidgetsForm.Create(AOwner: TComponent);
var
  B: TCubxButton;
  CB: TCubxCheckBox;
  RB: TCubxRadioButton;
  RG: TCubxRadioGroup;
  E: TCubxEdit;
  Combo: TCubxComboBox;
  Spin: TCubxSpinEdit;
  CE: TCubxColorEdit;
  FC: TCubxFontComboBox;
  PB: TCubxProgressBar;
  TB: TCubxTrackBar;
begin
  inherited Create(AOwner);
  Caption := 'CubxShow - Widgets';
  ClientWidth := 450;
  ClientHeight := 390;
  Position := poMainFormCenter;

  B := TCubxButton.Create(Self);
  B.Parent := Self;
  B.Caption := 'Cubx Button';
  B.SetBounds(20, 20, 140, 32);

  CB := TCubxCheckBox.Create(Self);
  CB.Parent := Self;
  CB.Caption := 'Cubx CheckBox';
  CB.Checked := True;
  CB.SetBounds(190, 24, 200, 24);

  RB := TCubxRadioButton.Create(Self);
  RB.Parent := Self;
  RB.Caption := 'Option A';
  RB.Checked := True;
  RB.SetBounds(190, 56, 200, 24);

  RB := TCubxRadioButton.Create(Self);
  RB.Parent := Self;
  RB.Caption := 'Option B';
  RB.SetBounds(190, 82, 200, 24);

  RG := TCubxRadioGroup.Create(Self);
  RG.Parent := Self;
  RG.SetBounds(20, 70, 140, 88);
  RG.Items.Add('Small');
  RG.Items.Add('Medium');
  RG.Items.Add('Large');
  RG.ItemIndex := 1;

  E := TCubxEdit.Create(Self);
  E.Parent := Self;
  E.AutoSize := False;
  E.Text := 'CubxEdit';
  E.SetBounds(20, 180, 160, 26);

  Combo := TCubxComboBox.Create(Self);
  Combo.Parent := Self;
  Combo.Items.Add('Alpha');
  Combo.Items.Add('Beta');
  Combo.Items.Add('Gamma');
  Combo.ItemIndex := 0;
  Combo.SetBounds(200, 180, 180, 26);

  Spin := TCubxSpinEdit.Create(Self);
  Spin.Parent := Self;
  Spin.AutoSize := False;
  Spin.Value := 42;
  Spin.SetBounds(20, 220, 160, 26);

  CE := TCubxColorEdit.Create(Self);
  CE.Parent := Self;
  CE.AutoSize := False;
  CE.SelectedColor := clRed;
  CE.SetBounds(200, 220, 180, 26);

  FC := TCubxFontComboBox.Create(Self);
  FC.Parent := Self;
  FC.SetBounds(20, 260, 200, 26);

  PB := TCubxProgressBar.Create(Self);
  PB.Parent := Self;
  PB.SetBounds(20, 305, 360, 24);
  PB.Position := 65;

  TB := TCubxTrackBar.Create(Self);
  TB.Parent := Self;
  TB.SetBounds(20, 340, 360, 36);
  TB.Min := 0;
  TB.Max := 100;
  TB.Position := 65;
end;

procedure TCubxShowForm.WidgetsClick(Sender: TObject);
begin
  if Assigned(WidgetsForm) then
  begin
    WidgetsForm.Show;
    WidgetsForm.BringToFront;
    Exit;
  end;

  WidgetsForm := TWidgetsForm.Create(Self);
  WidgetsForm.Show;
end;

{ Headless proof of the Option-A rebuild path (self-test only): rebuild
  at 48px with a red tint, verify one icon's ink is actually red, then
  restore the defaults. Per-icon ink logging is suppressed so the
  report keeps one line block per list. }
procedure TCubxShowForm.ExerciseRebuild;
var
  Bmp: TBitmap;
begin
  FLogging := False;
  try
    FIconSize := 48;
    FTintHex := '#cc0000'; { Red }
    RebuildImageLists;
    FInkReport.Add('rebuild probe: 48px/red -> ILToolbar ' +
      IntToStr(ILToolbar.Width) + 'px ILTree ' + IntToStr(ILTree.Width) +
      'px ILFiles ' + IntToStr(ILFiles.Width) + 'px');
    Bmp := SvgBitmap(IconStyleDir + '/folder.svg', 40, FTintHex);
    try
      FInkReport.Add('rebuild probe: red-tinted folder.svg ink px=' +
        IntToStr(InkCount(Bmp)) + ' reddish=' +
        IntToStr(TintInkCount(Bmp, 204, 0, 0, 40)));
    finally
      Bmp.Free;
    end;
    { The Yellow preset is data rather than a new code path, but one line
      proves the sampled shell-yellow hex rasterizes into actual yellow
      ink - it is the palest tint in the set. }
    Bmp := SvgBitmap(IconStyleDir + '/folder.svg', 40, '#F7D673');
    try
      FInkReport.Add('rebuild probe: yellow-tinted folder.svg ink px=' +
        IntToStr(InkCount(Bmp)) + ' yellowish=' +
        IntToStr(TintInkCount(Bmp, 247, 214, 115, 40)));
    finally
      Bmp.Free;
    end;
    FIconSize := DefaultIconSize;
    FTintHex := SvgInkColor;
    RebuildImageLists;
    FInkReport.Add('rebuild probe: restored -> ILToolbar ' +
      IntToStr(ILToolbar.Width) + 'px ILTree ' + IntToStr(ILTree.Width) +
      'px ILFiles ' + IntToStr(ILFiles.Width) + 'px');
  finally
    FLogging := True;
  end;
end;

procedure TCubxShowForm.ExerciseLayout;
begin
  { Selftest: simulate a toolbar move, then verify Reset layout restores
    the default arrangement (geometry logged afterwards must match). }
  ViewToolbar.DockRow := 0;
  ViewToolbar.DockPos := 200;
  StdToolbar.DockPos := 300;
  TopDock.ArrangeToolbars;
  ResetLayoutClick(nil);
end;

procedure TCubxShowForm.SelfTestTick(Sender: TObject);
begin
  FTestTimer.Enabled := False;
  if not FTestDone then
  begin
    FTestDone := True;
    if FIconsDir <> '' then
      ExerciseRebuild;
    ExerciseLayout;
    WriteSelfTest;
  end;
end;

procedure TCubxShowForm.WriteSelfTest;
var
  SL: TStringList;
  F: TFont;

  function Bool2Str(B: Boolean): string;
  begin
    if B then
      Result := 'yes'
    else
      Result := 'no';
  end;

  procedure Log(const S: string);
  begin
    SL.Add(S);
  end;

  procedure LogCtl(const ALabel: string; AC: TControl);
  begin
    Log(ALabel + ': ' + IntToStr(AC.Width) + 'x' + IntToStr(AC.Height) +
      ' @(' + IntToStr(AC.Left) + ',' + IntToStr(AC.Top) + ') vis=' +
      Bool2Str(AC.Visible));
  end;

  procedure LogTB(const ALabel: string; ATB: TCubxSkinToolbar);
  begin
    LogCtl(ALabel, ATB);
    Log('  items=' + IntToStr(ATB.Items.Count) + ' dockPos=' +
      IntToStr(ATB.DockPos) + ' dockMode=' + IntToStr(Ord(ATB.DockMode)));
  end;

begin
  SL := TStringList.Create;
  try
    Log('CubxShow self-test ' + FormatDateTime('yyyy-mm-dd hh:nn:ss', Now));
    Log('exe: ' + ParamStr(0));
    if FIconsDir <> '' then
      Log('icons dir: ' + IconStyleDir)
    else
      Log('icons dir: NOT FOUND');
    Log('form: ' + IntToStr(Width) + 'x' + IntToStr(Height) +
      ' client ' + IntToStr(ClientWidth) + 'x' + IntToStr(ClientHeight) +
      ' PPI=' + IntToStr(PixelsPerInch) +
      ' designPPI=' + IntToStr(DesignTimePPI) +
      ' scaled=' + Bool2Str(Scaled));
    Log('--- docks ---');
    LogCtl('TopDock', TopDock);
    Log('  toolbarCount=' + IntToStr(TopDock.ToolbarCount) +
      ' position=' + IntToStr(Ord(TopDock.Position)));
    LogCtl('LeftDock', LeftDock);
    Log('  position=' + IntToStr(Ord(LeftDock.Position)));
    LogCtl('FilesDock', FilesDock);
    Log('  position=' + IntToStr(Ord(FilesDock.Position)));
    Log('--- toolbars ---');
    LogTB('MenuToolbar', MenuToolbar);
    LogTB('StdToolbar', StdToolbar);
    LogTB('NavToolbar', NavToolbar);
    LogTB('ViewToolbar', ViewToolbar);
    Log('--- panels ---');
    LogCtl('FoldersPanel', FoldersPanel);
    Log('  captionPanel=' + IntToStr(FoldersPanel.CaptionPanelSize.X) +
      'x' + IntToStr(FoldersPanel.CaptionPanelSize.Y) + ' dockMode=' +
      IntToStr(Ord(FoldersPanel.DockMode)));
    LogCtl('Tree', Tree);
    Log('  nodes=' + IntToStr(Tree.Items.Count));
    LogCtl('FilesPanel', FilesPanel);
    Log('  dockMode=' + IntToStr(Ord(FilesPanel.DockMode)));
    LogCtl('Files', Files);
    Log('  items=' + IntToStr(Files.Items.Count) + ' viewStyle=' +
      IntToStr(Ord(Files.ViewStyle)));
    LogCtl('StatusBar', StatusBar);
    Log('--- image lists ---');
    Log('ILToolbar: ' + IntToStr(ILToolbar.Count) + ' @ ' +
      IntToStr(ILToolbar.Width) + 'px');
    Log('ILTree: ' + IntToStr(ILTree.Count) + ' @ ' +
      IntToStr(ILTree.Width) + 'px');
    Log('ILFiles: ' + IntToStr(ILFiles.Count) + ' @ ' +
      IntToStr(ILFiles.Width) + 'px');
    Log('--- font probe ---');
    LogFontInfo(SL, 'Form.Font', Font);
    F := TFont.Create;
    try
      LogFontInfo(SL, 'FreshTFont (LCL defaults)', F);
    finally
      F.Free;
    end;
    LogFontInfo(SL, 'CubxToolbarFont', CubxToolbarFont);
    if CubxToolbarFont <> nil then
      LogGdiHandle(SL, 'CubxToolbarFont.Handle',
        NativeUInt(CubxToolbarFont.Handle));
    LogGdiHandle(SL, 'DEFAULT_GUI_FONT',
      GdiGetStockObject(StockDefaultGuiFont));
    LogFontInfo(SL, 'MenuToolbar.Font', MenuToolbar.Font);
    LogFontInfo(SL, 'FoldersPanel.Font', FoldersPanel.Font);
    ProbeToolbars(SL, 'FoldersPanel', FoldersPanel);
    LogFontInfo(SL, 'FilesPanel.Font', FilesPanel.Font);
    ProbeToolbars(SL, 'FilesPanel', FilesPanel);
    LogFontInfo(SL, 'Tree.Font', Tree.Font);
    LogFontInfo(SL, 'Files.Font', Files.Font);
    LogFontInfo(SL, 'StatusBar.Font', StatusBar.Font);
    SL.Add('CubxGetScreenDPI=' + IntToStr(CubxGetScreenDPI));
    if FoldersPanel.HandleAllocated then
      SL.Add('CubxGetMonitorDPI(FoldersPanel.Handle)=' +
        IntToStr(CubxGetMonitorDPI(HWND(FoldersPanel.Handle))))
    else
      SL.Add('CubxGetMonitorDPI: FoldersPanel handle not allocated');
    if CubxToolbarFont <> nil then
      RenderProbe(SL, 'CubxToolbarFont', CubxToolbarFont, 'Folders');
    F := TFont.Create;
    try
      F.Name := 'Segoe UI';
      F.Size := 9;
      F.PixelsPerInch := 240;
      RenderProbe(SL, 'SegoeUI-9@240-explicit', F, 'Folders');
    finally
      F.Free;
    end;
    Log('--- ink report ---');
    SL.AddStrings(FInkReport);
    SL.SaveToFile(IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) +
      'selftest.txt');
  finally
    SL.Free;
  end;
end;

end.