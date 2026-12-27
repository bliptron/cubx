# CubxCustomizer

Customization engine: layout/item/shortcut persistence and the customize-form base.

**Source:** `source/CubxCustomizer.pas`  
**Uses (interface):** Windows, SysUtils, Classes, Controls, Forms, IniFiles, ImgList, LMessages, CubxCommon, CubxItem, CubxSkins, CubxToolbar

**Public types/classes declared:** `TCubxCustomizer`, `TCubxMenuBarShortcuts`, `TCubxCustomCustomizeForm`, `TCubxCustomizeFormClass`, `TCubxGetCustomizeFormClassEvent`, `TCubxExtraOptionsEvent`, `TCubxLayoutExtraOptionsEvent`, `TCubxIconOptionsChangeEvent`, `TCubxAcceptItemEvent`

**Unit routines:** `CubxIniEraseSection`, `CubxIniSaveStringList`, `CubxIniLoadStringList`, `CubxRegSaveStringList`, `CubxRegLoadStringList`, `CubxLoadFormState`, `CubxSaveFormState`, `CubxLoadLayoutList`, `CubxLoadLayout`, `CubxSaveLayout`, `CubxLoadItems`, `CubxSaveItems`, `CubxCustomizerGetWideCaption`, `CubxCreateUniqueSeparator`

## Interface declarations

```pascal
uses
  Windows, SysUtils, Classes, Controls, Forms, IniFiles, ImgList,
  LMessages, CubxCommon, CubxItem, CubxSkins, CubxToolbar;

type
  TCubxCustomizer = class;

  TCubxMenuBarShortcuts = class(TStringList)
  private
    FMenuBarName: string;
  public
    property MenuBarName: string read FMenuBarName write FMenuBarName;
  end;

  TCubxCustomCustomizeForm = class(TForm)
  private
    FEmbedded: Boolean;
  protected
    FCustomizer: TCubxCustomizer;
    FToolbarList: TStringList;
    FItemList: TStringList;
    FShortcutList: TStringList;
    FSeparatorList: TStringList;
    FBlankSeparatorList: TStringList;
    procedure DoFillCommands(ToolbarList, ItemList, ShortcutsList:
      TStringList); virtual; abstract;
    procedure DoShow; override;
    procedure DoClose(var CloseAction: TCloseAction); override;
    procedure DoIconOptionsChange(UseSmallImages: Boolean); virtual;
    procedure DoSkinChange; virtual;
    procedure FillCommands;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public

    constructor Create(AOwner: TCubxCustomizer;
      EmbeddedParent: TWinControl); reintroduce; virtual;
    destructor Destroy; override;
    property Customizer: TCubxCustomizer read FCustomizer;
    property Embedded: Boolean read FEmbedded;
  end;

  TCubxCustomizeFormClass = class of TCubxCustomCustomizeForm;

  TCubxGetCustomizeFormClassEvent = procedure(Sender: TObject;
    var CustomizeFormClass: TCubxCustomizeFormClass) of object;
  TCubxExtraOptionsEvent = procedure(Sender: TObject;
    ExtraOptions: TStringList) of object;
  TCubxLayoutExtraOptionsEvent = procedure(Sender: TObject;
    LayoutName: string; ExtraOptions: TStringList) of object;
  TCubxIconOptionsChangeEvent = procedure(Sender: TObject;
    Toolbar: TCubxCustomToolbar; UseSmallImages: Boolean) of object;
  TCubxAcceptItemEvent = procedure(Sender: TObject; AItem: TCubxItem;
    var Accept: Boolean) of object;

  TCubxCustomizer = class(TComponent, ICubxItems)
  private
    FLayouts: TStringList;
    FResetState: TStringList;
    FBlankSeparators: Boolean;
    FItems: TCubxRootItem;
    FCustomizeForm: TCubxCustomCustomizeForm;
    FMenuBar: TCubxCustomToolbar;
    FShowing: Boolean;
    FSaveFormState: Boolean;
    FOnShow: TNotifyEvent;
    FOnClose: TNotifyEvent;
    FOnCreateCustomizeForm: TNotifyEvent;
    FOnGetCustomizeForm: TCubxGetCustomizeFormClassEvent;
    FOnLoad: TCubxExtraOptionsEvent;
    FOnSave: TCubxExtraOptionsEvent;
    FOnLayoutLoad: TCubxLayoutExtraOptionsEvent;
    FOnLayoutSave: TCubxLayoutExtraOptionsEvent;
    FOnGetShortcutsList: TCubxAcceptItemEvent;
    FOnIconOptionsChange: TCubxIconOptionsChangeEvent;
    FOnSkinChange: TNotifyEvent;
    function GetItems: TCubxItem;
    function GetImages: TCustomImageList;
    procedure SetImages(Value: TCustomImageList);
    procedure SetMenuBar(const Value: TCubxCustomToolbar);
    procedure SaveResetState(ShortcutsList: TCubxMenuBarShortcuts);
    procedure WMSkinChange(var Message: TLMessage);
      message WM_CUBXSKINCHANGE;
  protected
    function DoGetShortcutsList(AItem: TCubxItem): Boolean; virtual;
    procedure DoIconOptionsChange(Toolbar: TCubxCustomToolbar;
      UseSmallImages: Boolean); virtual;
    procedure DoLoad(ExtraOptions: TStringList); virtual;
    procedure DoSave(ExtraOptions: TStringList); virtual;
    procedure DoLayoutLoad(LayoutName: string;
      ExtraOptions: TStringList); virtual;
    procedure DoLayoutSave(LayoutName: string;
      ExtraOptions: TStringList); virtual;
    procedure DoSkinChange; virtual;
    procedure GetChildren(Proc: TGetChildProc; Root: TComponent); override;
    function GetCustomizeFormClass: TCubxCustomizeFormClass; virtual;
    procedure GetShortcutList(ShortcutsList: TStringList);
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
    procedure SetupForm; virtual;
    procedure ValidateContainer(AComponent: TComponent); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Show;
    procedure ShowEmbedded(AParent: TWinControl = nil);
    procedure Close;

    procedure Load(IniFile: TCustomIniFile;
      LoadLastLayout: Boolean = True); overload;
    procedure Load(OptionsList: TStrings;
      LoadLastLayout: Boolean = True); overload;
    procedure Load(const Filename: string;
      LoadLastLayout: Boolean = True); overload;
    procedure Save(IniFile: TCustomIniFile;
      SaveLastLayout: Boolean = True); overload;
    procedure Save(OptionsList: TStrings;
      SaveLastLayout: Boolean = True); overload;
    procedure Save(const Filename: string;
      SaveLastLayout: Boolean = True); overload;
    procedure Reset;
    procedure LoadLayout(IniFile: TCustomIniFile;
      LayoutName: string); overload;
    procedure LoadLayout(OptionsList: TStrings;
      LayoutName: string); overload;
    procedure LoadLayout(const Filename, LayoutName: string); overload;
    procedure SaveLayout(IniFile: TCustomIniFile;
      LayoutName: string); overload;
    procedure SaveLayout(OptionsList: TStrings;
      LayoutName: string); overload;
    procedure SaveLayout(const Filename, LayoutName: string); overload;
    function DeleteLayout(IniFile: TCustomIniFile;
      LayoutName: string): Boolean; overload;
    function DeleteLayout(OptionsList: TStrings;
      LayoutName: string): Boolean; overload;
    function DeleteLayout(const Filename, LayoutName: string): Boolean;
      overload;
    property CustomizeForm: TCubxCustomCustomizeForm read FCustomizeForm;
    property Layouts: TStringList read FLayouts;
    property Showing: Boolean read FShowing;
  published
    property BlankSeparators: Boolean read FBlankSeparators
      write FBlankSeparators default False;
    property Images: TCustomImageList read GetImages write SetImages;
    property Items: TCubxRootItem read FItems;
    property MenuBar: TCubxCustomToolbar read FMenuBar write SetMenuBar;
    property SaveFormState: Boolean read FSaveFormState
      write FSaveFormState default True;
    property OnShow: TNotifyEvent read FOnShow write FOnShow;
    property OnClose: TNotifyEvent read FOnClose write FOnClose;
    property OnCreateCustomizeForm: TNotifyEvent
      read FOnCreateCustomizeForm write FOnCreateCustomizeForm;
    property OnGetCustomizeForm: TCubxGetCustomizeFormClassEvent
      read FOnGetCustomizeForm write FOnGetCustomizeForm;
    property OnGetShortcutsList: TCubxAcceptItemEvent
      read FOnGetShortcutsList write FOnGetShortcutsList;
    property OnLoad: TCubxExtraOptionsEvent read FOnLoad write FOnLoad;
    property OnSave: TCubxExtraOptionsEvent read FOnSave write FOnSave;
    property OnLayoutLoad: TCubxLayoutExtraOptionsEvent
      read FOnLayoutLoad write FOnLayoutLoad;
    property OnLayoutSave: TCubxLayoutExtraOptionsEvent
      read FOnLayoutSave write FOnLayoutSave;
    property OnIconOptionsChange: TCubxIconOptionsChangeEvent
      read FOnIconOptionsChange write FOnIconOptionsChange;
    property OnSkinChange: TNotifyEvent read FOnSkinChange write
      FOnSkinChange;
  end;

procedure CubxIniEraseSection(IniFile: TCustomIniFile; Section: string;
  EraseKeysOnly: Boolean);
procedure CubxIniSaveStringList(IniFile: TCustomIniFile; Section: string;
  L: TStringList);
procedure CubxIniLoadStringList(IniFile: TCustomIniFile; Section: string;
  L: TStringList);
procedure CubxRegSaveStringList(L: TStringList; const RootKey: HKEY;
  const BaseRegistryKey: string);
procedure CubxRegLoadStringList(L: TStringList; const RootKey: HKEY;
  const BaseRegistryKey: string);

procedure CubxLoadFormState(Form: TCustomForm; OptionsList: TStrings);
procedure CubxSaveFormState(Form: TCustomForm; OptionsList: TStrings);
procedure CubxLoadLayoutList(IniFile: TCustomIniFile; L: TStringList);
procedure CubxLoadLayout(const OwnerComponent: TComponent;
  IniFile: TCustomIniFile; LayoutName: string;
  ExtraOptions: TStringList = nil);
procedure CubxSaveLayout(const OwnerComponent: TComponent;
  IniFile: TCustomIniFile; LayoutName: string;
  ExtraOptions: TStringList = nil);

procedure CubxLoadItems(const OwnerComponent: TComponent;
  IniFile: TCustomIniFile;
  ShortcutsList: TCubxMenuBarShortcuts = nil;
  ExtraOptions: TStringList = nil);
procedure CubxSaveItems(const OwnerComponent: TComponent;
  IniFile: TCustomIniFile;
  ShortcutsList: TCubxMenuBarShortcuts = nil;
  ExtraOptions: TStringList = nil);

function CubxCustomizerGetWideCaption(Item: TCubxItem): WideString;
function CubxCreateUniqueSeparator(Blank: Boolean): TCubxSeparatorItem;
```
