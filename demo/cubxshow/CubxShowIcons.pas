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

unit CubxShowIcons;

{ Rasterizer for CubxShow's SVG icons.

  Rendering is delegated to resvg's C API (vendor/resvg/resvg.dll, built
  from the resvg 0.51 crates/c-api crate): the DLL is loaded at runtime
  from CubxShow's vendor folder and driven in-process. For each icon the
  SVG text is patched ('currentColor' -> AInkColor), parsed, scaled to
  ASize x ASize and rendered into a premultiplied RGBA8888 buffer; the
  buffer is converted to a 32-bit TBitmap with straight alpha, which
  TImageList.Add(Image, nil) honours. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics;

const
  { Ink color substituted for 'currentColor' in the icon sources. }
  SvgInkColor = '#000000';

{ Renders the SVG in AFilename into an ASize x ASize transparent RGBA
  bitmap. The 'currentColor' ink of the source is rendered in AInkColor.
  The caller owns the result and must free it. Raises when the file is
  missing, resvg.dll cannot be located or the render fails. }
function SvgBitmap(const AFilename: string; ASize: Integer;
  const AInkColor: string = SvgInkColor; APadX: Integer = 0): TBitmap;

{ Fully transparent ASize x ASize bitmap: placeholder that keeps image-list
  index alignment when an icon fails to load. }
function BlankBitmap(ASize: Integer; APadX: Integer = 0): TBitmap;

{ Number of non-transparent ("ink") pixels in ABmp. }
function InkCount(ABmp: TBitmap): Integer;

{ Number of visible ink pixels within ATolerance per channel of the RGB
  colour (AR, AG, AB). Used by the self-test to verify a tint really
  reached the rasterized bitmap. }
function TintInkCount(ABmp: TBitmap; AR, AG, AB, ATolerance: Integer): Integer;

{ Path of the resvg C API library: 'vendor/resvg/resvg.dll' found by walking
  up from the executable's folder; '' when not found. }
function ResvgLibraryPath: string;

implementation

uses
  Windows, GraphType, FPImage, IntfGraphics;

type
  { FPC's Windows unit defines TBITMAP = BITMAP (the GDI record), which
    shadows LCL's TBitmap in this implementation scope. }
  TBmp = Graphics.TBitmap;

  TResvgTransform = record
    a, b, c, d, e, f: Single;
  end;
  TResvgSize = record
    width, height: Single;
  end;

  { resvg C API entry points. }
  TResvgOptionsCreate = function: Pointer; cdecl;
  TResvgOptionsDestroy = procedure(AOptions: Pointer); cdecl;
  TResvgParseTreeFromData = function(AData: PAnsiChar; ALen: NativeUInt;
    AOptions: Pointer; out ATree: Pointer): Integer; cdecl;
  TResvgGetImageSize = function(ATree: Pointer): TResvgSize; cdecl;
  TResvgRender = procedure(ATree: Pointer; ATransform: TResvgTransform;
    AWidth, AHeight: Cardinal; APixmap: Pointer); cdecl;
  TResvgTreeDestroy = procedure(ATree: Pointer); cdecl;

var
  GResvgModule: HMODULE = 0;
  GResvgSearched: Boolean = False;
  GResvgLibPath: string = '';
  GOptionsCreate: TResvgOptionsCreate = nil;
  GOptionsDestroy: TResvgOptionsDestroy = nil;
  GParseTreeFromData: TResvgParseTreeFromData = nil;
  GGetImageSize: TResvgGetImageSize = nil;
  GRender: TResvgRender = nil;
  GTreeDestroy: TResvgTreeDestroy = nil;

function ResvgLibraryPath: string;
var
  Dir, Candidate: string;
  I: Integer;
begin
  if GResvgSearched then
    Exit(GResvgLibPath);
  GResvgSearched := True;
  GResvgLibPath := '';
  Dir := ExtractFilePath(ParamStr(0));
  while Dir <> '' do
  begin
    if Dir[Length(Dir)] in ['\', '/'] then
      SetLength(Dir, Length(Dir) - 1);
    Candidate := Dir + PathDelim + 'vendor' + PathDelim + 'resvg' +
      PathDelim + 'resvg.dll';
    if FileExists(Candidate) then
    begin
      GResvgLibPath := Candidate;
      Exit(Candidate);
    end;
    I := Length(Dir);
    while (I > 0) and not (Dir[I] in ['\', '/']) do
      Dec(I);
    if I = 0 then
      Break;
    SetLength(Dir, I - 1);
  end;
end;

function LoadResvg: Boolean;
var
  LibPath: string;

  function Proc(const AName: AnsiString): Pointer;
  begin
    Result := GetProcAddress(GResvgModule, PAnsiChar(AName));
  end;

begin
  if GResvgModule <> 0 then
    Exit(True);
  if GResvgSearched and (GResvgLibPath = '') then
    Exit(False);
  LibPath := ResvgLibraryPath;
  if LibPath = '' then
    Exit(False);
  GResvgModule := LoadLibraryA(PAnsiChar(AnsiString(LibPath)));
  if GResvgModule = 0 then
  begin
    GResvgLibPath := '';
    Exit(False);
  end;
  GOptionsCreate := TResvgOptionsCreate(Proc('resvg_options_create'));
  GOptionsDestroy := TResvgOptionsDestroy(Proc('resvg_options_destroy'));
  GParseTreeFromData :=
    TResvgParseTreeFromData(Proc('resvg_parse_tree_from_data'));
  GGetImageSize := TResvgGetImageSize(Proc('resvg_get_image_size'));
  GRender := TResvgRender(Proc('resvg_render'));
  GTreeDestroy := TResvgTreeDestroy(Proc('resvg_tree_destroy'));
  Result := Assigned(GOptionsCreate) and Assigned(GOptionsDestroy) and
    Assigned(GParseTreeFromData) and Assigned(GGetImageSize) and
    Assigned(GRender) and Assigned(GTreeDestroy);
  if not Result then
  begin
    FreeLibrary(GResvgModule);
    GResvgModule := 0;
    GResvgLibPath := '';
  end;
end;

function SvgBitmap(const AFilename: string; ASize: Integer;
  const AInkColor: string; APadX: Integer): TBmp;
var
  SL: TStringList;
  Svg: AnsiString;
  Opt, Tree: Pointer;
  Size: TResvgSize;
  Scale: Single;
  Tr: TResvgTransform;
  Pix: array of Byte;
  Err, X, Y, I, A, R, G, B, W: Integer;
  Img: TLazIntfImage;
  Desc: TRawImageDescription;
  C: TFPColor;
  SavedCW: Word;
  SavedMXCSR: DWord;
begin
  Result := nil;
  if ASize <= 2 then
    Exit;
  if not FileExists(AFilename) then
    raise Exception.Create('icon not found: ' + AFilename);
  if not LoadResvg then
    raise Exception.Create('resvg.dll not found (vendor/resvg/resvg.dll)');

  SL := TStringList.Create;
  try
    SL.LoadFromFile(AFilename);
    Svg := AnsiString(StringReplace(SL.Text, 'currentColor', AInkColor,
      [rfReplaceAll, rfIgnoreCase]));
    Svg := AnsiString(StringReplace(string(Svg), 'fill="black"',
      'fill="' + AInkColor + '"', [rfReplaceAll, rfIgnoreCase]));
  finally
    SL.Free;
  end;

  { FPC leaves FP exceptions unmasked (MXCSR $1900); resvg performs float
    operations that raise them. Mask all FP exceptions across the DLL
    calls and restore the caller's state afterwards. }
  SavedCW := Get8087CW;
  SavedMXCSR := GetMXCSR;
  Set8087CW(SavedCW or $3F);
  SetMXCSR(SavedMXCSR or $1F80);
  try
    Opt := GOptionsCreate();
    Tree := nil;
    try
      Err := GParseTreeFromData(PAnsiChar(Svg), Length(Svg), Opt, Tree);
      if (Err <> 0) or (Tree = nil) then
        raise Exception.CreateFmt('resvg parse failed (error %d): %s',
          [Err, AFilename]);
      Size := GGetImageSize(Tree);
      if (Size.width <= 0) or (Size.height <= 0) then
        raise Exception.Create('invalid SVG size: ' + AFilename);
      { Fit the image into ASize x ASize (like the resvg CLI's -w/-h). }
      Scale := ASize / Size.width;
      if ASize / Size.height < Scale then
        Scale := ASize / Size.height;

      SetLength(Pix, ASize * ASize * 4);
      FillChar(Pix[0], Length(Pix), 0);
      Tr.a := Scale;
      Tr.b := 0;
      Tr.c := 0;
      Tr.d := Scale;
      Tr.e := 0;
      Tr.f := 0;
      GRender(Tree, Tr, ASize, ASize, @Pix[0]);
    finally
      if Tree <> nil then
        GTreeDestroy(Tree);
      GOptionsDestroy(Opt);
    end;
  finally
    SetMXCSR(SavedMXCSR);
    Set8087CW(SavedCW);
  end;

  { Premultiplied RGBA8888 -> straight-alpha TLazIntfImage -> TBitmap. }
  W := ASize + 2 * APadX;
  Img := TLazIntfImage.Create(0, 0);
  try
    Desc := Img.DataDescription;
    Desc.Init_BPP32_B8G8R8A8_BIO_TTB(W, ASize);
    Img.DataDescription := Desc;
    Img.FillPixels(colTransparent);
    for Y := 0 to ASize - 1 do
      for X := 0 to ASize - 1 do
      begin
        I := (Y * ASize + X) * 4;
        A := Pix[I + 3];
        if A = 0 then
          C := colTransparent
        else
        begin
          R := Pix[I];
          G := Pix[I + 1];
          B := Pix[I + 2];
          if R > A then R := A;
          if G > A then G := A;
          if B > A then B := A;
          C := colTransparent;
          C.Alpha := A * $0101;
          C.Red := (R * 255 div A) * $0101;
          C.Green := (G * 255 div A) * $0101;
          C.Blue := (B * 255 div A) * $0101;
        end;
        Img.Colors[X + APadX, Y] := C;
      end;
    Result := TBmp.Create;
    try
      Result.LoadFromIntfImage(Img);
    except
      Result.Free;
      raise;
    end;
  finally
    Img.Free;
  end;
end;

function BlankBitmap(ASize: Integer; APadX: Integer): TBmp;
var
  Img: TLazIntfImage;
  Desc: TRawImageDescription;
begin
  Img := TLazIntfImage.Create(0, 0);
  try
    Desc := Img.DataDescription;
    Desc.Init_BPP32_B8G8R8A8_BIO_TTB(ASize + 2 * APadX, ASize);
    Img.DataDescription := Desc;
    Img.FillPixels(colTransparent);
    Result := TBmp.Create;
    try
      Result.LoadFromIntfImage(Img);
    except
      Result.Free;
      raise;
    end;
  finally
    Img.Free;
  end;
end;

function InkCount(ABmp: TBmp): Integer;
var
  Img: TLazIntfImage;
  X, Y: Integer;
begin
  Result := 0;
  Img := ABmp.CreateIntfImage;
  try
    for Y := 0 to Img.Height - 1 do
      for X := 0 to Img.Width - 1 do
        if Img.Colors[X, Y].Alpha > 0 then
          Inc(Result);
  finally
    Img.Free;
  end;
end;

function TintInkCount(ABmp: TBmp; AR, AG, AB, ATolerance: Integer): Integer;
var
  Img: TLazIntfImage;
  X, Y: Integer;
  C: TFPColor;
begin
  Result := 0;
  Img := ABmp.CreateIntfImage;
  try
    for Y := 0 to Img.Height - 1 do
      for X := 0 to Img.Width - 1 do
      begin
        C := Img.Colors[X, Y];
        if C.Alpha = 0 then
          Continue;
        if (Abs((C.Red shr 8) - AR) <= ATolerance) and
           (Abs((C.Green shr 8) - AG) <= ATolerance) and
           (Abs((C.Blue shr 8) - AB) <= ATolerance) then
          Inc(Result);
      end;
  finally
    Img.Free;
  end;
end;

end.
