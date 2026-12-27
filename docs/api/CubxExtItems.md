# CubxExtItems

Extended item set: editable text/spin items and the visibility toggle item.

**Source:** `source/CubxExtItems.pas`  
**Uses (interface):** Windows, SysUtils, Classes, Graphics, Controls, StdCtrls, ActnList, Types, LMessages, CubxCommon, CubxItem, CubxSkins

**Public types/classes declared:** `TCubxEditItemOption`, `TCubxEditItemOptions`, `TCubxEditItem`, `TCubxEditItemViewer`, `TCubxAcceptTextEvent`, `TCubxBeginEditEvent`, `TCubxEditAction`, `TCubxEditItemActionLink`, `TCubxVisibilityToggleItem`

## Interface declarations

```pascal
uses
  Windows, SysUtils, Classes, Graphics, Controls, StdCtrls, ActnList,
  Types, LMessages, CubxCommon, CubxItem, CubxSkins;

type
  TCubxEditItemOption = (tboUseEditWhenVertical);
  TCubxEditItemOptions = set of TCubxEditItemOption;

const
  CubxEditItemDefaultEditOptions = [];
  CubxEditItemDefaultEditWidth = 64;

type
  TCubxEditItem = class;
  TCubxEditItemViewer = class;

  TCubxAcceptTextEvent = procedure(Sender: TObject; var NewText: String;
    var Accept: Boolean) of object;
  TCubxBeginEditEvent = procedure(Sender: TCubxEditItem;
    Viewer: TCubxEditItemViewer; EditControl: TEdit) of object;

  TCubxEditAction = class(TAction)
  private
    FEditOptions: TCubxEditItemOptions;
    FEditCaption: String;
    FEditWidth: Integer;
    FOnAcceptText: TCubxAcceptTextEvent;
    FText: String;
    procedure SetEditCaption(Value: String);
    procedure SetEditOptions(Value: TCubxEditItemOptions);
    procedure SetEditWidth(Value: Integer);
    procedure SetOnAcceptText(Value: TCubxAcceptTextEvent);
    procedure SetText(Value: String);
  public
    constructor Create(AOwner: TComponent); override;
  published
    property EditCaption: String read FEditCaption write SetEditCaption;
    property EditOptions: TCubxEditItemOptions read FEditOptions
      write SetEditOptions default CubxEditItemDefaultEditOptions;
    property EditWidth: Integer read FEditWidth write SetEditWidth
      default CubxEditItemDefaultEditWidth;
    property Text: String read FText write SetText;
    property OnAcceptText: TCubxAcceptTextEvent read FOnAcceptText
      write SetOnAcceptText;
  end;

  TCubxEditItemActionLink = class(TCubxItemActionLink)
  protected
    procedure AssignClient(AClient: TObject); override;
    function IsEditCaptionLinked: Boolean; virtual;
    function IsEditOptionsLinked: Boolean; virtual;
    function IsEditWidthLinked: Boolean; virtual;
    function IsOnAcceptTextLinked: Boolean; virtual;
    function IsTextLinked: Boolean; virtual;
    procedure SetEditCaption(const Value: String); virtual;
    procedure SetEditOptions(Value: TCubxEditItemOptions); virtual;
    procedure SetEditWidth(const Value: Integer); virtual;
    procedure SetOnAcceptText(Value: TCubxAcceptTextEvent); virtual;
    procedure SetText(const Value: String); virtual;
  end;

  TCubxEditItem = class(TCubxItem)
  private
    FCharCase: TEditCharCase;
    FEditCaption: String;
    FEditOptions: TCubxEditItemOptions;
    FEditWidth: Integer;
    FMaxLength: Integer;
    FOnAcceptText: TCubxAcceptTextEvent;
    FOnBeginEdit: TCubxBeginEditEvent;
    FText: String;
    function IsEditCaptionStored: Boolean;
    function IsEditOptionsStored: Boolean;
    function IsEditWidthStored: Boolean;
    function IsTextStored: Boolean;
    procedure SetCharCase(Value: TEditCharCase);
    procedure SetEditCaption(Value: String);
    procedure SetEditOptions(Value: TCubxEditItemOptions);
    procedure SetEditWidth(Value: Integer);
    procedure SetMaxLength(Value: Integer);
    procedure SetText(Value: String);
  protected
    procedure ActionChange(Sender: TObject; CheckDefaults: Boolean); override;
    procedure DoBeginEdit(Viewer: TCubxEditItemViewer); virtual;
    function GetActionLinkClass: TCubxItemActionLinkClass; override;
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
      override;
    function NeedToRecreateViewer(AViewer: TCubxItemViewer): Boolean;
      override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Clear;
  published
    property Action;
    property AutoCheck;
    property Caption;
    property CharCase: TEditCharCase read FCharCase write SetCharCase
      default ecNormal;
    property Checked;
    property DisplayMode;
    property EditCaption: String read FEditCaption write SetEditCaption
      stored IsEditCaptionStored;
    property EditOptions: TCubxEditItemOptions read FEditOptions
      write SetEditOptions stored IsEditOptionsStored;
    property EditWidth: Integer read FEditWidth write SetEditWidth
      stored IsEditWidthStored;
    property MaxLength: Integer read FMaxLength write SetMaxLength default 0;
    property Enabled;
    property GroupIndex;
    property HelpContext;
    property Hint;
    property ImageIndex;
    property InheritOptions;
    property MaskOptions;
    property Options;
    property RadioItem;
    property ShortCut;
    property Text: String read FText write SetText stored IsTextStored;
    property Visible;
    property OnAcceptText: TCubxAcceptTextEvent read FOnAcceptText
      write FOnAcceptText;
    property OnBeginEdit: TCubxBeginEditEvent read FOnBeginEdit
      write FOnBeginEdit;
    property OnClick;
    property OnSelect;
  end;

  TCubxEditItemViewer = class(TCubxItemViewer)
  private
    FEditControl: TEdit;
    FEditControlStatus: set of (ecsContinueLoop, ecsAccept, ecsClose);

    FOrgEditWndProc: TWndMethod;
    function EditLoop(const CapHandle: HWND): Boolean;
    procedure EditWndProc(var Message: TLMessage);
    procedure MouseBeginEdit;
    function GetEditMenuTextMargin: Integer;
    function GetEditMenuMidWidth: Integer;
  protected
    procedure CalcSize(const Canvas: TCanvas; var AWidth, AHeight: Integer);
      override;
    function CaptionShown: Boolean; override;
    function DoExecute: Boolean; override;
    function GetCaptionText: String; override;
    procedure GetCursor(const Pt: TPoint; var ACursor: HCURSOR); override;
    procedure GetEditRect(var R: TRect); virtual;
    procedure MouseDown(Shift: TShiftState; X, Y: Integer;
      var MouseDownOnMenu: Boolean); override;
    procedure MouseUp(X, Y: Integer; MouseWasDownOnMenu: Boolean); override;
    procedure Paint(const Canvas: TCanvas; const ClientAreaRect: TRect;
      IsSelected, IsPushed, UseDisabledShadow: Boolean); override;
    function UsesSameWidth: Boolean; override;
    property EditMenuTextMargin: Integer read GetEditMenuTextMargin;
    property EditMenuMidWidth: Integer read GetEditMenuMidWidth;
  public
    property EditControl: TEdit read FEditControl;
  end;

  TCubxVisibilityToggleItem = class(TCubxItem)
  private
    FControl: TControl;
    procedure SetControl(Value: TControl);
    procedure UpdateProps;
  protected
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
  public
    procedure Click; override;
    procedure InitiateAction; override;
  published
    property Caption;
    property Control: TControl read FControl write SetControl;
    property DisplayMode;
    property Enabled;
    property HelpContext;
    property Hint;
    property ImageIndex;
    property Images;
    property InheritOptions;
    property MaskOptions;
    property Options;
    property ShortCut;
    property Visible;
    property OnClick;
    property OnSelect;
  end;
```
