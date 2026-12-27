# CubxPageScroller

Page-scroller control with scroll buttons and auto-scroll behaviour.

**Source:** `source/CubxPageScroller.pas`  
**Uses (interface):** Windows, SysUtils, Classes, Graphics, Controls, ExtCtrls, Types, LCLType, LMessages, CubxSkins

**Public types/classes declared:** `TCubxPageScrollerOrientation`, `TCubxPageScrollerButtons`, `TCubxPageScrollerButtonType`, `TCubxCustomPageScroller`, `TCubxPageScroller`

**Unit routines:** `CubxPaintPageScrollButton`

## Interface declarations

```pascal
uses
  Windows, SysUtils, Classes, Graphics, Controls, ExtCtrls, Types, LCLType,
  LMessages, CubxSkins;

const

  HTSCROLLPREV = 30;
  HTSCROLLNEXT = 31;

type
  TCubxPageScrollerOrientation = (tpsoVertical, tpsoHorizontal);
  TCubxPageScrollerButtons = set of (tpsbPrev, tpsbNext);
  TCubxPageScrollerButtonType = (tpsbtUp, tpsbtDown, tpsbtLeft, tpsbtRight);

  TCubxCustomPageScroller = class(TWinControl)
  private
    FAutoRangeCount: Integer;
    FAutoRange: Boolean;
    FAutoScroll: Boolean;
    FButtonSize: Integer;
    FMargin: Integer;
    FOrientation: TCubxPageScrollerOrientation;
    FPosition: Integer;
    FPosRange: Integer;
    FRange: Integer;
    FScrollDirection: Integer;
    FScrollCounter: Integer;
    FScrollPending: Boolean;
    FScrollTimer: TTimer;
    FUpdatingButtons: Boolean;
    FVisibleButtons: TCubxPageScrollerButtons;
    procedure CalcAutoRange;
    function IsRangeStored: Boolean;
    procedure ScrollTimerTimer(Sender: TObject);
    procedure SetButtonSize(Value: Integer);
    procedure SetAutoRange(Value: Boolean);
    procedure SetOrientation(Value: TCubxPageScrollerOrientation);
    procedure SetPosition(Value: Integer);
    procedure SetRange(Value: Integer);
    procedure StopScrolling;
    procedure ValidatePosition(var NewPos: Integer);

    procedure WMMouseMove(var Message: TLMMouseMove);
      message LM_MOUSEMOVE;

    procedure WMNCCalcSize(var Message: TLMessage);
      message WM_NCCALCSIZE;

    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;

    procedure WMNCHitTest(var Message: TLMessage);
      message LM_NCHITTEST;

    procedure WMNCLButtonDown(var Message: TLMessage);
      message WM_NCLBUTTONDOWN;

    procedure WMNCMouseLeave(var Message: TLMessage);
      message WM_NCMOUSELEAVE;

    procedure WMNCMouseMove(var Message: TLMessage);
      message WM_NCMOUSEMOVE;

    procedure WMNCPaint(var Message: TLMessage);
      message WM_NCPAINT;

    procedure WMSize(var Message: TLMSize);
      message LM_SIZE;
    procedure WMSkinChange(var Message: TLMessage);
      message WM_CUBXSKINCHANGE;
  protected
    procedure AdjustClientRect(var Rect: TRect); override;
    procedure AlignControls(AControl: TControl; var ARect: TRect); override;
    function AutoScrollEnabled: Boolean; virtual;
    procedure BeginScrolling(HitTest: Integer);
    function CalcClientArea: TRect;
    function CanAutoSize(var NewWidth, NewHeight: Integer): Boolean; override;
    procedure ChangeScale(M, D: Integer); override;
    procedure ConstrainedResize(var MinWidth, MinHeight, MaxWidth,
      MaxHeight: Integer); override;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure DoSetRange(Value: Integer); virtual;
    procedure DrawNCArea(const DrawToDC: Boolean; const ADC: HDC;
      const Clip: HRGN); virtual;
    procedure HandleScrollTimer; virtual;
    procedure Loaded; override;
    procedure Resizing; virtual;
    procedure UpdateButtons;
    property AutoRange: Boolean read FAutoRange write SetAutoRange
      default True;
    property AutoScroll: Boolean read FAutoScroll write FAutoScroll
      default True;
    property ButtonSize: Integer read FButtonSize write SetButtonSize
      default 10;
    property Margin: Integer read FMargin write FMargin default 0;
    property Orientation: TCubxPageScrollerOrientation read FOrientation
      write SetOrientation default tpsoVertical;
    property Range: Integer read FRange write SetRange stored IsRangeStored;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DisableAutoRange;
    procedure EnableAutoRange;
    procedure ScrollToCenter(ARect: TRect); overload;
    procedure ScrollToCenter(AControl: TControl); overload;
    property Position: Integer read FPosition write SetPosition default 0;
  end;

  TCubxPageScroller = class(TCubxCustomPageScroller)
  published

    property Align;
    property Anchors;
    property AutoRange;
    property AutoScroll;
    property ButtonSize;
    property Color;
    property Constraints;
    property DockSite;
    property DragCursor;
    property DragKind;
    property DragMode;
    property DoubleBuffered;
    property Enabled;
    property Font;
    property Margin;
    property Orientation;
    property ParentBiDiMode;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property Range;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property Visible;
    property OnClick;
    property OnConstrainedResize;
    property OnContextPopup;
    property OnDblClick;
    property OnDockDrop;
    property OnDockOver;
    property OnDragDrop;
    property OnDragOver;
    property OnEndDock;
    property OnEndDrag;
    property OnEnter;
    property OnExit;
    property OnGetSiteInfo;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnMouseWheel;
    property OnMouseWheelDown;
    property OnMouseWheelUp;
    property OnResize;
    property OnStartDock;
    property OnStartDrag;
    property OnUnDock;
  end;

procedure CubxPaintPageScrollButton(AControl: TControl; ACanvas: TCanvas;
  const ARect: TRect; ButtonType: TCubxPageScrollerButtonType; Hot: Boolean;
  DPI: Integer);
```
