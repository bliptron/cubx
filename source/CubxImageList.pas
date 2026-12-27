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

unit CubxImageList;

{$mode objfpc}{$H+}

{ Glyph-list support, phase 9.

  Scope (the compatibility scope): the legacy design's demo-only glyph-list
  helper ports onto the plain LCL image-list surface - the wrapper
  class + the glyph-scan utility. The legacy design unit's own header
  marks it as not part of the library (demos only); the pass plan
  ships it as a unit of its own.

  Drops/shifts (the locked pass-plan decisions):
  - The virtual-image-list branch (the image-collection wiring, the
    multi-size add, the auto-fill tail) drops - LCL has no virtual
    image list anywhere (the repository search: zero hits; the compatibility notes'
    virtual-list claim is wrong). The size-filtered plain branch is
    the ported surface.
  - The legacy design's VCL PNG unit has no counterpart - decoding goes
    through the fcl-image PNG reader (the reader registers itself
    with the global handler manager on init; the port passes the
    reader instance explicitly).
  - The image list's color-depth assignment drops - no LCL property.
  - The legacy design's IOUtils directory scan + generics sort map onto
    TSearchRec + a hand-rolled ordinal sort (FPC 3.2.2 lacks both);
    a missing scan path yields an empty scan (the legacy design raised).
  - LCL bitmaps carry no per-pixel alpha - the port masks the first
    non-opaque color; partial-alpha gradients degrade to the mask.
  - The compiler-directive pragmas (boolean evaluation + legacy
    if-end) drop per the phase-8 lock; the unit carries no
    conditional-compilation directives anyway.
  - The legacy design's VCL-only uses entries drop with their surfaces.
}

interface

uses
  SysUtils, Classes, Graphics, ImgList;

type
  { TCubxImageList }

  TCubxImageList = class
  public
    ImageList: TCustomImageList;
    constructor Create(AOwner: TComponent); virtual;
    destructor Destroy; override;
    procedure LoadGlyphs(GlyphPath: string);
  end;

{ Utilities }
procedure CubxLoadGlyphs(IL: TCustomImageList; GlyphPath: string);

implementation

uses
  Controls, FPImage, FPReadPNG;

{ Hand-rolled ordinal sort - the legacy design used the generics
  collection's ordinal string comparer (FPC 3.2.2 has no generics).
  CompareStr compares code units (ordinal for the ASCII filenames in
  scope). }
procedure CubxOrdinalSort(Filenames: array of string);
var
  I, J: Integer;
  Key: string;
begin
  for I := 1 to High(Filenames) do begin
    Key := Filenames[I];
    J := I - 1;
    while (J >= 0) and (CompareStr(Filenames[J], Key) > 0) do begin
      Filenames[J + 1] := Filenames[J];
      Dec(J);
    end;
    Filenames[J + 1] := Key;
  end;
end;

{ Utilities }

procedure CubxLoadGlyphs(IL: TCustomImageList; GlyphPath: string);
// Finds png files on GlyphPath and adds them to IL
// Only the PNGs matching the IL's size are added (the virtual-list
// multi-size branch drops - no LCL counterpart)
// Notation of files must be filename-16x16.png
var
  SR: TSearchRec;
  Files: array of string;
  ScanPath, FilenameS, S, ILSize: string;
  I, X, Y: Integer;
  C: TFPColor;
  P: TFPMemoryImage;
  B: TBitmap;
  Reader: TFPCustomImageReader;
  HasTrans: Boolean;
  TransColor: TColor;
begin
  ILSize := Format('%dX%d', [IL.Width, IL.Height]);

  // TSearchRec scan (the legacy design's IOUtils GetFiles has no FPC
  // 3.2.2 counterpart; a missing path yields an empty scan). The
  // scan stores full paths (the legacy design's GetFiles returned them
  // too; SR.Name carries the bare name).
  ScanPath := IncludeTrailingPathDelimiter(GlyphPath);
  SetLength(Files, 0);
  if FindFirst(ScanPath + '*.png', faAnyFile, SR) = 0 then begin
    repeat
      if (SR.Name <> '.') and (SR.Name <> '..') then begin
        I := Length(Files);
        SetLength(Files, I + 1);
        Files[I] := ScanPath + SR.Name;
      end;
    until FindNext(SR) <> 0;
    FindClose(SR);
  end;
  CubxOrdinalSort(Files);

  Reader := TFPReaderPNG.Create;
  try
    for S in Files do begin
      // Try to add only PNGs with the same size as the image list
      // Notation of files must be filename-16x16.png
      // (the legacy design's path-without-extension helper maps onto
      // ExtractFileName + ChangeFileExt).
      FilenameS := ChangeFileExt(ExtractFileName(S), '');
      I := LastDelimiter('-_', FilenameS) + 1;
      if I > 2 then begin
        FilenameS := Copy(FilenameS, I, Length(ILSize));
        if UpperCase(FilenameS) <> ILSize then
          FilenameS := '';
      end;
      if FilenameS <> '' then begin
        // The 0x0 create + load-with-handler is the fcl-image
        // library's own canonical shape (the reader resizes).
        P := TFPMemoryImage.Create(0, 0);
        B := TBitmap.Create;
        try
          P.LoadFromFile(S, Reader);
          // The legacy design's bitmap-assign had no counterpart - the
          // port hand-rolls the pixel copy (the 16-bit color
          // channels down-shift to the bitmap's 8-bit) and masks
          // the first non-opaque color (LCL bitmaps carry no
          // per-pixel alpha).
          B.Width := P.Width;
          B.Height := P.Height;
          HasTrans := False;
          TransColor := 0;
          for Y := 0 to P.Height - 1 do
            for X := 0 to P.Width - 1 do begin
              C := P.Colors[X, Y];
              B.Canvas.Pixels[X, Y] := RGBToColor(C.Red shr 8,
                C.Green shr 8, C.Blue shr 8);
              if (not HasTrans) and (C.Alpha < alphaOpaque) then
                begin
                  HasTrans := True;
                  TransColor := RGBToColor(C.Red shr 8,
                    C.Green shr 8, C.Blue shr 8);
                end;
            end;
          if HasTrans then begin
            B.TransparentColor := TransColor;
            B.Transparent := True;
          end;
          // The legacy design's color-depth assignment drops (no LCL
          // property); the nil mask = "no transparent parts" per
          // the LCL contract (the mask carries the alpha instead).
          IL.Add(B, nil);
        finally
          B.Free;
          P.Free;
        end;
      end;
    end;
  finally
    Reader.Free;
  end;
  // The legacy design's virtual-list auto-fill tail drops with the branch.
end;

{ TCubxImageList }

constructor TCubxImageList.Create(AOwner: TComponent);
begin
  // The legacy design also created the image collection here (the
  // virtual-list wiring drops - no LCL counterpart). NOTE: the
  // legacy design passes the owner to the created list AND frees it in
  // the destructor, so an owner-owned list would be freed twice;
  // mirrored as-is.
  ImageList := TImageList.Create(AOwner);
end;

destructor TCubxImageList.Destroy;
begin
  ImageList.Free;
  inherited;
end;

procedure TCubxImageList.LoadGlyphs(GlyphPath: string);
begin
  CubxLoadGlyphs(ImageList, GlyphPath);
end;

end.
