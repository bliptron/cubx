# CubxImageList

Image-list helper and glyph-scan utility for loading PNG glyph files.

**Source:** `source/CubxImageList.pas`  
**Uses (interface):** SysUtils, Classes, Graphics, ImgList

**Public types/classes declared:** `TCubxImageList`

**Unit routines:** `CubxLoadGlyphs`

## Interface declarations

```pascal
uses
  SysUtils, Classes, Graphics, ImgList;

type

  TCubxImageList = class
  public
    ImageList: TCustomImageList;
    constructor Create(AOwner: TComponent); virtual;
    destructor Destroy; override;
    procedure LoadGlyphs(GlyphPath: string);
  end;

procedure CubxLoadGlyphs(IL: TCustomImageList; GlyphPath: string);
```
