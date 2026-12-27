# CubxReg

Lazarus design-time registration (palette components, item classes and the image-index property editor).

**Source:** `source/CubxReg.pas`  
**Uses (interface):** Classes, Graphics, ImgList, PropEdits, CubxControls, CubxDock, CubxDockPanels, CubxCustomizer, CubxEditors, CubxExtEditors, CubxExtItems, CubxFormPopupMenu, CubxItem, CubxMDIMRU, CubxPageScroller, CubxSkinItems, CubxTabs, CubxToolbar, CubxToolWindow

**Public types/classes declared:** `TCubxImageIndexEditor`

**Unit routines:** `Register`

## Interface declarations

```pascal
uses
  Classes, Graphics, ImgList, PropEdits,
  CubxControls, CubxDock, CubxDockPanels, CubxCustomizer, CubxEditors,
  CubxExtEditors, CubxExtItems, CubxFormPopupMenu, CubxItem, CubxMDIMRU,
  CubxPageScroller, CubxSkinItems, CubxTabs, CubxToolbar, CubxToolWindow;

type

  TCubxImageIndexEditor = class(TIntegerPropertyEditor)
  public
    function GetAttributes: TPropertyAttributes; override;
    procedure GetValues(Proc: TGetStrProc); override;
    function GetImageListAt(Index: Integer): TCustomImageList; virtual;

    procedure ListMeasureHeight(const AValue: ansistring; Index: Integer;
      ACanvas: TCanvas; var AHeight: Integer); override;
    procedure ListMeasureWidth(const AValue: ansistring; Index: Integer;
      ACanvas: TCanvas; var AWidth: Integer); override;
    procedure ListDrawValue(const AValue: ansistring; Index: Integer;
      ACanvas: TCanvas; const ARect: TRect;
      AState: TPropEditDrawState); override;
  end;

procedure Register;
```
