# CubxCustomizerForm

Concrete three-tab customize form (toolbars, commands, shortcuts).

**Source:** `source/CubxCustomizerForm.pas`  
**Uses (interface):** SysUtils, Classes, Graphics, Controls, ExtCtrls, ImgList, Types, LCLType, CubxCommon, CubxControls, CubxCustomizer, CubxEditors, CubxTabs

**Public types/classes declared:** `TCubxHotKey`, `TCubxCustomizeForm`

## Interface declarations

```pascal
uses
  SysUtils, Classes, Graphics, Controls, ExtCtrls, ImgList, Types,
  LCLType, CubxCommon, CubxControls, CubxCustomizer, CubxEditors, CubxTabs;

type

  TCubxHotKey = class(TCustomControl)
  private
    FHotKey: TShortCut;
    FModifiers: TShiftState;
    procedure SetHotKey(const Value: TShortCut);
    procedure SetModifiers(const Value: TShiftState);
  protected
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    property HotKey: TShortCut read FHotKey write SetHotKey;
    property Modifiers: TShiftState read FModifiers write SetModifiers;
  end;

  TCubxCustomizeForm = class(TCubxCustomCustomizeForm)
    CubxTabControl1: TCubxTabControl;
    tabCommands: TCubxTabItem;
    CubxTabSheet1: TCubxTabSheet;
    tabToolbars: TCubxTabItem;
    CubxTabSheet2: TCubxTabSheet;
    tabShortcuts: TCubxTabItem;
    CubxTabSheet3: TCubxTabSheet;
    CloseButton: TCubxButton;
    CubxLabel3: TCubxLabel;
    HotKey1: TCubxHotKey;
    ChangeShortcut: TCubxButton;
    CubxPanel5: TCubxPanel;
    Panel1: TPanel;
    cbSkins: TCubxComboBox;
    cbIconLabel: TCubxLabel;
    cbText: TCubxComboBox;
    cbIcon: TCubxComboBox;
    cbTextLabel: TCubxLabel;
    CubxGroupBox1: TCubxGroupBox;
    ResetButton: TCubxButton;
    checkVisible: TCubxCheckBox;
    CubxGroupBox2: TCubxGroupBox;
    lbToolbars: TCubxCheckListBox;
    lbCommands: TCubxListBox;
    lbShortcuts: TCubxListBox;
    ClosePanel: TCubxPanel;
    procedure lbCommandsStartDrag(Sender: TObject;
      var DragObject: TDragObject);
    procedure lbCommandsDragOver(Sender, Source: TObject; X,
      Y: Integer; State: TDragState; var Accept: Boolean);
    procedure lbCommandsDragDrop(Sender, Source: TObject; X,
      Y: Integer);
    procedure lbToolbarsClickCheck(Sender: TObject);
    procedure CloseButtonClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure lbCommandsEndDrag(Sender, Target: TObject; X, Y: Integer);
    procedure lbShortcutsClick(Sender: TObject);
    procedure cbSkinsClick(Sender: TObject);
    procedure checkVisibleClick(Sender: TObject);
    procedure cbTextClick(Sender: TObject);
    procedure lbToolbarsClick(Sender: TObject);
    procedure ChangeShortcutClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure ResetButtonClick(Sender: TObject);
    procedure lbCommandsDrawItem(Sender: TObject; ACanvas: TCanvas;
      var ARect: TRect; Index: Integer; const State: TOwnerDrawState;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
    procedure lbShortcutsDrawItem(Sender: TObject; ACanvas: TCanvas;
      var ARect: TRect; Index: Integer; const State: TOwnerDrawState;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
    procedure FormResize(Sender: TObject);
  public

    constructor Create(AOwner: TCubxCustomizer;
      EmbeddedParent: TWinControl); override;
  protected

    FCustomizerImages: TCustomImageList;
    procedure DoFillCommands(ToolbarList, ItemList, ShortcutsList:
      TStringList); override;
    procedure DoSkinChange; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  end;
```
