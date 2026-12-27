# CubxMDIMRU

Most-recently-used (MRU) items and lists.

**Source:** `source/CubxMDIMRU.pas`  
**Uses (interface):** SysUtils, Classes, IniFiles, Registry, CubxItem, CubxSkinItems

**Public types/classes declared:** `TCubxMRUListClickEvent`, `TCubxMRUList`, `TCubxMRUListItem`, `TCubxSkinMRUListClickEvent`, `TCubxSkinMRUListItem`, `TCubxSkinMRUItem`

## Interface declarations

```pascal
uses
  SysUtils, Classes,
  IniFiles, Registry, CubxItem, CubxSkinItems;

const

  CUBX_MRULIST_ITEM_DEF_CAPTION = '(MRU List)';

type
  TCubxMRUListClickEvent = procedure(Sender: TObject;
    const Filename: String) of object;

  TCubxMRUList = class(TComponent)
  private
    FAddFullPath: Boolean;
    FContainer: TCubxItem;
    FHidePathExtension: Boolean;
    FList: TStrings;
    FMaxItems: Integer;
    FOnChange: TNotifyEvent;
    FOnClick: TCubxMRUListClickEvent;
    FPrefix: String;
    procedure ClickHandler(Sender: TObject);
    procedure SetHidePathExtension(Value: Boolean);
    procedure SetList(Value: TStrings);
    procedure SetMaxItems(Value: Integer);
  protected
    property Container: TCubxItem read FContainer;
    function GetItemClass: TCubxItemClass; virtual;
    procedure SetItemCaptions; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Add(Filename: String);
    procedure Remove(const Filename: String);
    procedure LoadFromIni(Ini: TCustomIniFile; const Section: String);
    procedure LoadFromRegIni(Ini: TRegIniFile; const Section: String);
    procedure SaveToIni(Ini: TCustomIniFile; const Section: String);
    procedure SaveToRegIni(Ini: TRegIniFile; const Section: String);
  published

    property AddFullPath: Boolean read FAddFullPath write FAddFullPath
      default True;
    property HidePathExtension: Boolean read FHidePathExtension
      write SetHidePathExtension default True;
    property MaxItems: Integer read FMaxItems write SetMaxItems default 4;
    property Items: TStrings read FList write SetList;
    property OnClick: TCubxMRUListClickEvent read FOnClick write FOnClick;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property Prefix: String read FPrefix write FPrefix;
  end;

  TCubxMRUListItem = class(TCubxItem)
  private
    FMRUList: TCubxMRUList;
    procedure SetMRUList(Value: TCubxMRUList);
  protected
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property MRUList: TCubxMRUList read FMRUList write SetMRUList;

  end;

  TCubxSkinMRUListClickEvent = procedure(Sender: TObject;
    const Filename: string) of object;

  TCubxSkinMRUListItem = class(TCubxItem)
  private
    FMaxItems: Integer;
    FOnClick: TCubxSkinMRUListClickEvent;
    FHidePathExtension: Boolean;
    procedure ClickHandler(Sender: TObject);
    procedure SetHidePathExtension(const Value: Boolean);
    procedure SetMaxItems(const Value: Integer);
  public
    constructor Create(AOwner: TComponent); override;
    procedure GetMRUFilenames(MRUFilenames: TStrings);
    function IndexOfMRU(Filename: string): Integer;
    function MRUAdd(Filename: string): Integer;
    function MRUClick(Filename: string): Boolean;
    procedure MRURemove(Filename: string);
    procedure MRUUpdateCaptions;
    procedure LoadFromIni(Ini: TCustomIniFile; const Section: string);
    procedure SaveToIni(Ini: TCustomIniFile; const Section: string);
  published
    property HidePathExtension: Boolean read FHidePathExtension
      write SetHidePathExtension default True;
    property MaxItems: Integer read FMaxItems write SetMaxItems default 4;
    property OnClick: TCubxSkinMRUListClickEvent read FOnClick
      write FOnClick;
  end;

  TCubxSkinMRUItem = class(TCubxSkinCustomItem)
  private
    FMRUString: string;
  public
    property MRUString: string read FMRUString write FMRUString;
  end;
```
