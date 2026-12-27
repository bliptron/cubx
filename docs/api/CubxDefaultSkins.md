# CubxDefaultSkins

Built-in default skins and the brushed-fill painter helpers.

**Source:** `source/CubxDefaultSkins.pas`  
**Uses (interface):** Windows, Graphics, Controls, CubxCommon, CubxSkins

**Public types/classes declared:** `TCubxAluminumColors`, `TCubxAluminumSkin`, `TCubxAthenSkin`, `TCubxDreamSkin`, `TCubxEosSkin`, `TCubxHumanSkin`, `TCubxLeopardSkin`, `TCubxXitoSkin`, `TCubxChromeSkin`, `TCubxPastelSkin`, `TCubxOfficeXPSkin`, `TCubxOffice2003Colors`, `TCubxOffice2003Skin`, `TCubxOffice2007Colors`, `TCubxOffice2007Skin`, `TCubxOffice2007BlueSkin`, `TCubxOffice2007BlackSkin`, `TCubxOffice2007SilverSkin`

## Interface declarations

```pascal
uses
  Windows, Graphics, Controls, CubxCommon,
  CubxSkins;

type

  TCubxAluminumColors = array[0..3] of TColor;

  TCubxAluminumSkin = class(TCubxSkinOptions)
  protected
    FColors: TCubxAluminumColors;
    FLightMetalColor: TColor;
    FDarkMetalColor: TColor;
    FRoughness: Integer;
    procedure FillColors; virtual;
    function GetBrushMetalColor(Component: TCubxSkinComponentsType;
      State: TCubxSkinStatesType): TColor; virtual;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure FillOptions; override;
    procedure PaintBackground(ACanvas: TCanvas; ARect: TRect;
      Component: TCubxSkinComponentsType; State: TCubxSkinStatesType;
      Background, Borders: Boolean; Vertical: Boolean = False;
      ForceRectBorders: TAnchors = []); override;
    property LightMetalColor: TColor read FLightMetalColor
      write FLightMetalColor;
    property DarkMetalColor: TColor read FDarkMetalColor
      write FDarkMetalColor;
  end;

  TCubxAthenSkin = class(TCubxSkinOptions)
  public
    procedure FillOptions; override;
  end;

  TCubxDreamSkin = class(TCubxSkinOptions)
  public
    procedure FillOptions; override;
  end;

  TCubxEosSkin = class(TCubxSkinOptions)
  public
    procedure FillOptions; override;
  end;

  TCubxHumanSkin = class(TCubxSkinOptions)
  public
    procedure FillOptions; override;
    procedure PaintBackground(ACanvas: TCanvas; ARect: TRect;
      Component: TCubxSkinComponentsType; State: TCubxSkinStatesType;
      Background, Borders: Boolean; Vertical: Boolean = False;
      ForceRectBorders: TAnchors = []); override;
  end;

  TCubxLeopardSkin = class(TCubxSkinOptions)
  public
    procedure FillOptions; override;
    procedure PaintBackground(ACanvas: TCanvas; ARect: TRect;
      Component: TCubxSkinComponentsType; State: TCubxSkinStatesType;
      Background, Borders: Boolean; Vertical: Boolean = False;
      ForceRectBorders: TAnchors = []); override;
  end;

  TCubxXitoSkin = class(TCubxSkinOptions)
  public
    procedure FillOptions; override;
  end;

  TCubxChromeSkin = class(TCubxXitoSkin)
  public
    procedure FillOptions; override;
  end;

  TCubxPastelSkin = class(TCubxDreamSkin)
  public
    procedure FillOptions; override;
  end;

  TCubxOfficeXPSkin = class(TCubxSkinOptions)
  public
    procedure FillOptions; override;
  end;

  TCubxOffice2003Colors = array[0..22] of TColor;

  TCubxOffice2003Skin = class(TCubxSkinOptions)
  protected
    FColors: TCubxOffice2003Colors;
    procedure FillColors; virtual;
  public
    procedure FillOptions; override;
  end;

  TCubxOffice2007Colors = array[0..17] of TColor;

  TCubxOffice2007Skin = class(TCubxSkinOptions)
  protected
    FColors: TCubxOffice2007Colors;
    procedure FillColors; virtual; abstract;
  public
    procedure FillOptions; override;
  end;

  TCubxOffice2007BlueSkin = class(TCubxOffice2007Skin)
  protected
    procedure FillColors; override;
  end;

  TCubxOffice2007BlackSkin = class(TCubxOffice2007Skin)
  protected
    procedure FillColors; override;
  end;

  TCubxOffice2007SilverSkin = class(TCubxOffice2007Skin)
  protected
    procedure FillColors; override;
  end;
```
