# CubxToolWindow

Dockable tool-window classes, skin tool-window variants and popup/chevron windows.

**Source:** `source/CubxToolWindow.pas`  
**Uses (interface):** Windows, Classes, Graphics, Controls, LMessages, Menus, CubxDpi, CubxCommon, CubxDock, CubxSkins, CubxItem, CubxToolbar, CubxSkinItems

**Public types/classes declared:** `TCubxToolWindow`, `TCubxSkinCustomToolWindow`, `TCubxSkinToolWindow`, `TCubxSkinFloatingWindowParent`, `TCubxSkinChevronItem`, `TCubxSkinChevronItemViewer`, `TCubxSkinChevronPopupWindow`, `ICubxPopupMenu`, `TCubxSkinPopupMenu`

## Interface declarations

```pascal
uses
  Windows, Classes, Graphics, Controls, LMessages, Menus,
  CubxDpi, CubxCommon, CubxDock, CubxSkins, CubxItem, CubxToolbar,
  CubxSkinItems;

type

  TCubxToolWindow = class(TCubxCustomDockableWindow)
  private
    FMinClientWidth, FMinClientHeight, FMaxClientWidth, FMaxClientHeight: Integer;
    FBarWidth, FBarHeight: Integer;
    function CalcSize(ADock: TCubxDock): TPoint;
    function GetClientAreaWidth: Integer;
    procedure SetClientAreaWidth(Value: Integer);
    function GetClientAreaHeight: Integer;
    procedure SetClientAreaHeight(Value: Integer);
    procedure SetClientAreaSize(AWidth, AHeight: Integer);
  protected
    function DoArrange(CanMoveControls: Boolean; PreviousDockType: TCubxDockType;
      NewFloating: Boolean; NewDock: TCubxDock): TPoint; override;
    procedure GetBaseSize(var ASize: TPoint); override;
    procedure GetMinMaxSize(var AMinClientWidth, AMinClientHeight,
      AMaxClientWidth, AMaxClientHeight: Integer); override;
    procedure Paint; override;
    procedure SizeChanging(const AWidth, AHeight: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;

    procedure ReadPositionData(const Data: TCubxReadPositionData); override;
    procedure WritePositionData(const Data: TCubxWritePositionData); override;
  published
    property ActivateParent;
    property Align;
    property Anchors;
    property BorderStyle;
    property Caption;
    property Color;
    property CloseButton;
    property CloseButtonWhenDocked;
    property ClientAreaHeight: Integer read GetClientAreaHeight
      write SetClientAreaHeight;
    property ClientAreaWidth: Integer read GetClientAreaWidth
      write SetClientAreaWidth;
    property CurrentDock;
    property DefaultDock;
    property DockableTo;
    property DockMode;
    property DockPos;
    property DockRow;
    property DragHandleStyle;
    property FloatingMode;
    property Font;
    property FullSize;
    property HideWhenInactive;
    property LastDock;
    property MaxClientHeight: Integer read FMaxClientHeight write FMaxClientHeight
      default 0;
    property MaxClientWidth: Integer read FMaxClientWidth write FMaxClientWidth
      default 0;
    property MinClientHeight: Integer read FMinClientHeight write FMinClientHeight
      default 32;
    property MinClientWidth: Integer read FMinClientWidth write FMinClientWidth
      default 32;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property Resizable;
    property ShowCaption;
    property ShowHint;
    property Stretch;
    property SmoothDrag;
    property TabOrder;
    property UseLastDock;
    property Visible;

    property OnClose;
    property OnCloseQuery;
    property OnContextPopup;
    property OnDragDrop;
    property OnDragOver;
    property OnDockChanged;
    property OnDockChanging;
    property OnDockChangingHidden;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnMove;
    property OnRecreated;
    property OnRecreating;
    property OnResize;
    property OnVisibleChanged;
  end;

  TCubxSkinCustomToolWindow = class(TCubxCustomDockableWindow)
  private
    FMinClientWidth, FMinClientHeight, FMaxClientWidth, FMaxClientHeight: Integer;
    FOnDrawBackground: TCubxDrawEvent;
    function GetClientAreaWidth: Integer;
    procedure SetClientAreaWidth(Value: Integer);
    function GetClientAreaHeight: Integer;
    procedure SetClientAreaHeight(Value: Integer);

    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
    procedure WMSkinChange(var Message: TLMessage); message WM_CUBXSKINCHANGE;
    procedure WMWindowPosChanged(var Message: TLMWindowPosChanged);
      message LM_WINDOWPOSCHANGED;
  protected
    FBarSize: TSize;

    procedure CMTextChanged(var Message: TLMessage); message CM_TEXTCHANGED;
    function GetFloatingWindowParentClass: TCubxFloatingWindowParentClass; override;

    procedure ChangeScale(M, D: Integer); override;
    function CalcSize(ADock: TCubxDock): TPoint; virtual;
    function DoArrange(CanMoveControls: Boolean; PreviousDockType: TCubxDockType;
      NewFloating: Boolean; NewDock: TCubxDock): TPoint; override;
    procedure GetBaseSize(var ASize: TPoint); override;
    procedure GetMinMaxSize(var AMinClientWidth, AMinClientHeight,
      AMaxClientWidth, AMaxClientHeight: Integer); override;
    procedure SetClientAreaSize(AWidth, AHeight: Integer); virtual;
    procedure SizeChanging(const AWidth, AHeight: Integer); override;

    procedure Paint; override;
    procedure DrawNCArea(const DrawToDC: Boolean; const ADC: HDC;
      const Clip: HRGN); override;
    procedure InternalDrawBackground(ACanvas: TCanvas; ARect: TRect;
      PaintOnNCArea: Boolean; PaintBorders: Boolean = True); virtual;
    procedure DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean); virtual;

    property ClientAreaHeight: Integer read GetClientAreaHeight
      write SetClientAreaHeight;
    property ClientAreaWidth: Integer read GetClientAreaWidth
      write SetClientAreaWidth;
    property MaxClientHeight: Integer read FMaxClientHeight write FMaxClientHeight
      default 0;
    property MaxClientWidth: Integer read FMaxClientWidth write FMaxClientWidth
      default 0;
    property MinClientHeight: Integer read FMinClientHeight write FMinClientHeight
      default 32;
    property MinClientWidth: Integer read FMinClientWidth write FMinClientWidth
      default 32;
    property OnDrawBackground: TCubxDrawEvent read FOnDrawBackground
      write FOnDrawBackground;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    procedure InvalidateBackground(InvalidateChildren: Boolean = True); virtual;
    function IsVertical: Boolean;
    procedure ReadPositionData(const Data: TCubxReadPositionData); override;
    procedure WritePositionData(const Data: TCubxWritePositionData); override;
  published
    property Caption;
    property Color default clNone;
  end;

  TCubxSkinToolWindow = class(TCubxSkinCustomToolWindow)
  published
    property ActivateParent;
    property Align;
    property Anchors;
    property BorderStyle;
    property Caption;
    property Color;
    property CloseButton;
    property CloseButtonWhenDocked;
    property CurrentDock;
    property DefaultDock;
    property DockableTo;
    property DockMode;
    property DockPos;
    property DockRow;
    property DragHandleStyle;
    property FloatingMode;
    property Font;
    property FullSize;
    property HideWhenInactive;
    property LastDock;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property Resizable;
    property ShowCaption;
    property ShowHint;
    property Stretch;
    property SmoothDrag;
    property TabOrder;
    property UseLastDock;
    property Visible;
    property OnClose;
    property OnCloseQuery;
    property OnContextPopup;
    property OnDblClick;
    property OnDragDrop;
    property OnDragOver;
    property OnDockChanged;
    property OnDockChanging;
    property OnDockChangingHidden;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnMove;
    property OnRecreated;
    property OnRecreating;
    property OnResize;
    property OnVisibleChanged;

    property ClientAreaHeight;
    property ClientAreaWidth;
    property MaxClientHeight;
    property MaxClientWidth;
    property MinClientHeight;
    property MinClientWidth;
    property OnDrawBackground;
  end;

  TCubxSkinFloatingWindowParent = class(TCubxFloatingWindowParent)
  private
    FCloseOnAltF4: Boolean;
    procedure UpdateDwmNCSize;
    procedure WMActivateApp(var Message: TWMActivateApp);
      message WM_ACTIVATEAPP;
    procedure WMClose(var Message: TLMessage); message LM_CLOSEQUERY;
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message WM_ERASEBkgND;
    procedure WMSkinChange(var Message: TLMessage);
      message WM_CUBXSKINCHANGE;
  public
    constructor CreateNew(AOwner: TComponent; Dummy: Integer = 0); override;
    destructor Destroy; override;

    procedure RedrawCloseButton;
    property CloseOnAltF4: Boolean read FCloseOnAltF4 write FCloseOnAltF4;
  end;

  TCubxSkinChevronItem = class(TCubxChevronItem)
  protected
    function GetPopupWindowClass: TCubxPopupWindowClass; override;
    function GetItemViewerClass(AView: TCubxView): TCubxItemViewerClass;
      override;
  end;

  TCubxSkinChevronItemViewer = class(TCubxChevronItemViewer)
  public
    function GetTextColor(AState: TCubxSkinStatesType): TColor; virtual;
  end;

  TCubxSkinChevronPopupWindow = class(TCubxSkinPopupWindow)
  end;

  ICubxPopupMenu = interface
    ['{3D7F2A48-9C51-4B6E-A0D3-71E5C82B9F64}']
    function InternalPopup(X, Y: Integer; ForceFocus: Boolean;
      PopupControl: TControl = nil): Boolean;
  end;

  TCubxSkinPopupMenu = class(TCubxPopupMenu, ICubxPopupMenu)
  private
    FClickedItem: TCubxItem;
    FReturnClickedItemOnly: Boolean;
    FToolBoxPopup: Boolean;
    function GetOnInitPopup: TCubxSkinPopupEvent;
    procedure SetOnInitPopup(const Value: TCubxSkinPopupEvent);
    function GetOnClosePopup: TNotifyEvent;
    procedure SetOnClosePopup(const Value: TNotifyEvent);
  protected
    function InternalPopup(X, Y: Integer; ForceFocus: Boolean;
      PopupControl: TControl = nil): Boolean; virtual;
    function GetRootItemClass: TCubxRootItemClass; override;
  public
    procedure Popup(X, Y: Integer); override;

    function PopupEx(X, Y: Integer; PopupControl: TControl = nil;
      ReturnClickedItemOnly: Boolean = False): TCubxItem; overload; virtual;
  published
    property ToolBoxPopup: Boolean read FToolBoxPopup write FToolBoxPopup
      default False;
    property OnInitPopup: TCubxSkinPopupEvent read GetOnInitPopup
      write SetOnInitPopup;
    property OnClosePopup: TNotifyEvent read GetOnClosePopup
      write SetOnClosePopup;
  end;
```
