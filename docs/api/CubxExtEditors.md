# CubxExtEditors

Extended editors: color edit, font combo box, color list box and their supporting controls.

**Source:** `source/CubxExtEditors.pas`  
**Uses (interface):** Windows, SysUtils, Classes, Graphics, Controls, Forms, Menus, LCLType, LMessages, CubxCommon, CubxSkins, CubxEditors

**Public types/classes declared:** `TCubxColorListBoxStyle`, `TCubxColorListBoxStyles`, `TCubxColorEditButton`, `TCubxColorEdit`, `TCubxFontPitch`, `TCubxFontPitchSet`, `TCubxFontType`, `TCubxFontTypeSet`, `TCubxFontComboBoxPreview`, `TCubxFontComboBox`, `TCubxColorListBox`

**Unit routines:** `CubxFillFontNames`, `CubxDrawCheckeredBackground`, `CubxDrawColorDropDownButton`

## Interface declarations

```pascal
uses
  Windows, SysUtils, Classes, Graphics, Controls, Forms,
  Menus, LCLType, LMessages,
  CubxCommon, CubxSkins, CubxEditors;

type
  TCubxColorListBoxStyle = (
    clbsStandardColors,
    clbsSystemColors,
    clbsIncludeNone,
    clbsIncludeDefault,
    clbsCustomColor,
    clbsPrettyNames,
    clbsNoneAsTransparent
  );
  TCubxColorListBoxStyles = set of TCubxColorListBoxStyle;

  TCubxColorEditButton = class(TCubxEditButton)
  private
    FSelectedColor: TColor;
    procedure SetSelectedColor(const Value: TColor);
  protected
    function DoDrawItem(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage): Boolean; override;
    function GetInternalDropDownMenu: TPopupMenu; override;
  public
    property SelectedColor: TColor read FSelectedColor write SetSelectedColor;
  end;

  TCubxColorEdit = class(TCubxEdit)
  private
    FColorButton: TCubxColorEditButton;
    FSelectedFormat: TCubxColorTextType;
    FOnSelectedColorChanged: TNotifyEvent;
    function GetSelectedColor: TColor;
    procedure SetSelectedColor(const Value: TColor);
    procedure SetSelectedFormat(const Value: TCubxColorTextType);

    procedure WMKillFocus(var Message: TWMKillFocus); message LM_KILLFOCUS;
  protected
    procedure KeyPress(var Key: Char); override;
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
    procedure DoSelectedColorChanged; virtual;
    procedure UpdateTextFromValue;
    procedure UpdateValueFromText(RevertWhenInvalid: Boolean = True);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property ColorButton: TCubxColorEditButton read FColorButton;
  published
    property Text stored False;
    property SelectedColor: TColor read GetSelectedColor write SetSelectedColor;
    property SelectedFormat: TCubxColorTextType read FSelectedFormat
      write SetSelectedFormat default cttIdentAndHTML;
    property OnSelectedColorChanged: TNotifyEvent read FOnSelectedColorChanged
      write FOnSelectedColorChanged;
  end;

  TCubxFontPitch = (ffScalable, ffMonospaced);
  TCubxFontPitchSet = set of TCubxFontPitch;
  TCubxFontType = (ffRaster, ffTrueType, ffOpenType);
  TCubxFontTypeSet = set of TCubxFontType;

  TCubxFontComboBoxPreview = class(TCustomControl)
  private

    FCaption: string;
    procedure SetCaption(const Value: string);
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Caption: string read FCaption write SetCaption;
    property Font;
  end;

  TCubxFontComboBox = class(TCubxComboBox)
  private
    FFontPreview: Boolean;
    FFontNamePreview: Boolean;
    FMaxMRUItems: Integer;
    FMRUCount: Integer;
    FFilterFontPitch: TCubxFontPitchSet;
    FFilterFontType: TCubxFontTypeSet;
    FPreviewWindow: TCubxFontComboBoxPreview;

    FSelectedFont: string;
    FOnFontPreview: TCubxEditGetTextEvent;
    FScaledFontGlyphImgList: TImageList;
    procedure UpdateSelectedFont(AddMRU: Boolean);
    procedure SetFontNamePreview(const Value: Boolean);
    procedure SetSelectedFont(const Value: string);
    procedure SetMaxMRUItems(Value: Integer);
    procedure SetFontPreview(const Value: Boolean);
    procedure SetFilterFontPitch(const Value: TCubxFontPitchSet);
    procedure SetFilterFontType(const Value: TCubxFontTypeSet);
  protected
    procedure Click; override;
    procedure CloseUp; override;
    procedure DoDrawItem(ACanvas: TCanvas; var ARect: TRect; Index: Integer;
      const State: TOwnerDrawState; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); override;
    procedure DropDown; override;

  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure MRUAdd(AFontName: string);
    function MRUDelete(AFontName: string): Boolean;
    property MRUCount: Integer read FMRUCount;
  published
    property Items stored False;

    property AutoItemHeight default False;
    property FontPreview: Boolean read FFontPreview write SetFontPreview
      default True;
    property FontNamePreview: Boolean read FFontNamePreview
      write SetFontNamePreview default True;
    property MaxMRUItems: Integer read FMaxMRUItems write SetMaxMRUItems
      default 5;
    property SelectedFont: string read FSelectedFont write SetSelectedFont;
    property FilterFontPitch: TCubxFontPitchSet read FFilterFontPitch
      write SetFilterFontPitch default [ffScalable, ffMonospaced];
    property FilterFontType: TCubxFontTypeSet read FFilterFontType
      write SetFilterFontType default [ffRaster, ffTrueType, ffOpenType];
    property OnFontPreview: TCubxEditGetTextEvent read FOnFontPreview
      write FOnFontPreview;
  end;

  TCubxColorListBox = class(TCubxListBox)
  private
    FItems: Boolean;
    FNeedToPopulate: Boolean;
    FSelectedColor: TColor;
    FStyle: TCubxColorListBoxStyles;
    procedure ColorCallBack(const AName: string);
    function GetColorName(Index: Integer): string;
    function GetColor(Index: Integer): TColor;
    function GetSelected: TColor;
    procedure SetSelected(const Value: TColor);

    procedure SetColorListBoxStyle(const Value: TCubxColorListBoxStyles);
  protected
    procedure CreateWnd; override;
    procedure Loaded; override;
    procedure DblClick; override;
    procedure KeyPress(var Key: Char); override;
    procedure DoDrawItem(ACanvas: TCanvas; var ARect: TRect; Index: Integer;
      const State: TOwnerDrawState; const PaintStage: TCubxPaintStage;
      var PaintDefault: Boolean); override;
    function PickCustomColor: Boolean;
    procedure PopulateList;
  public
    constructor Create(AOwner: TComponent); override;
    procedure AddColor(AColor: TColor; AColorName: string);
    function ColorCount: Integer;
    property Colors[Index: Integer]: TColor read GetColor;
    property ColorNames[Index: Integer]: string read GetColorName;
  published
    property Items: Boolean read FItems;
    property Selected: TColor read GetSelected write SetSelected default clBlack;
    property Style: TCubxColorListBoxStyles read FStyle write SetColorListBoxStyle
      default [clbsStandardColors, clbsSystemColors,
      clbsNoneAsTransparent];
  end;

procedure CubxFillFontNames(ADest: TStrings; FilterFontPitch: TCubxFontPitchSet;
  FilterFontType: TCubxFontTypeSet);

procedure CubxDrawCheckeredBackground(ACanvas: TCanvas; ARect: TRect);

procedure CubxDrawColorDropDownButton(ACanvas: TCanvas; ARect: TRect;
  Pushed: Boolean; AColor: TColor; ADPI: Integer;
  CheckeredBkgndWhenTransparent: Boolean = True);
```
