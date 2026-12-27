# CubxColorPickerForm

Color picker form used by the color-edit drop-down menu.

**Source:** `source/CubxColorPickerForm.pas`  
**Uses (interface):** Windows, Classes, SysUtils, Controls, Graphics, Forms, ExtCtrls, Dialogs, ComCtrls, CubxCommon, CubxDpi, CubxControls, CubxSkinItems, CubxSkins, CubxExtEditors, CubxFormPopupMenu

**Public types/classes declared:** `TCubxColorPickerDragObject`, `TCubxColorEditPopupMenu`, `TCubxColorPickerForm`

**Unit routines:** `CubxScreenShot`, `CubxScreenShotMagnify`

## Interface declarations

```pascal
uses
  Windows, Classes, SysUtils, Controls, Graphics, Forms,
  ExtCtrls, Dialogs, ComCtrls,
  CubxCommon, CubxDpi, CubxControls, CubxSkinItems, CubxSkins,
  CubxExtEditors, CubxFormPopupMenu;

type

  TCubxColorPickerDragObject = class(TDragControlObject)
  protected
    function GetDragCursor(Accepted: Boolean; X, Y: Integer): TCursor; override;
  end;

  TCubxColorEditPopupMenu = class(TCubxFormPopupMenu)
  protected
    procedure DoGetPopupFormClass(var AFormClass: TCustomFormClass); override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TCubxColorPickerForm = class(TForm)

    Timer1: TTimer;
    imgColorPicker: TImage;
    TabControl: TPageControl;
    TabSheet1: TTabSheet;
    TabSheet2: TTabSheet;
    imgPalette: TImage;
    btnColorPicker: TCubxSpeedButton;
    TabSheet3: TTabSheet;
    ColorListBox: TCubxColorListBox;
    ColorDialog1: TColorDialog;
    Panel1: TCubxPanel;
    btnColorNone: TCubxSpeedButton;
    btnColorDialog: TCubxSpeedButton;
    btnColor: TCubxSpeedButton;
    btnLabel: TCubxLabel;
    procedure Timer1Timer(Sender: TObject);
    procedure imgPaletteMouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure btnColorPickerStartDrag(Sender: TObject;
      var DragObject: TDragObject);
    procedure btnColorPickerEndDrag(Sender, Target: TObject; X, Y: Integer);
    procedure FormResize(Sender: TObject);
    procedure ColorListBoxClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure btnColorDraw(Sender: TObject; ACanvas: TCanvas;
      ARect: TRect; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean);
    procedure btnColorNoneClick(Sender: TObject);
    procedure btnColorNoneMouseEnter(Sender: TObject);
    procedure btnColorDialogClick(Sender: TObject);
    procedure btnColorDialogMouseEnter(Sender: TObject);
    procedure btnColorDialogDraw(Sender: TObject; ACanvas: TCanvas;
      ARect: TRect; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean);
    procedure Panel1DrawBackground(Sender: TObject; ACanvas: TCanvas;
      ARect: TRect; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean);
    procedure btnColorDialogMouseLeave(Sender: TObject);
    procedure btnColorNoneMouseLeave(Sender: TObject);
    procedure imgPaletteMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
  protected
    FSelectedColor: TColor;
    FPrevLabelColor: TColor;
    FColorPickerDragObject: TCubxColorPickerDragObject;
    procedure CenterImages;
  public
    constructor Create(AOwner: TComponent); override;
    function GetSelectedColor: TColor;
    procedure SetSelectedColor(AColor: TColor);
    procedure UpdateColorLabel(AColor: TColor; AButtonType: Integer = -1);
    property SelectedColor: TColor read FSelectedColor write FSelectedColor;
  end;

procedure CubxScreenShot(SourceR: TRect; DestCanvas: TCanvas; DestR: TRect);
procedure CubxScreenShotMagnify(DestCanvas: TCanvas; DestR: TRect;
  Crosshair: TColor; out CenterColor: TColor; ZoomFactor: Double = 200);

const

  CubxColorPicker = 'Color Picker';
  CubxClickAndDrag = 'Drag && Drop';
```
