# CubxFormPopupMenu

Form-linked popup menu: wrapper popup form, size grip, roll-down/roll-up geometry and popup menu integration.

**Source:** `source/CubxFormPopupMenu.pas`  
**Uses (interface):** Windows, Classes, SysUtils, Controls, Graphics, Forms, Menus, LCLType, LMessages, Types, CubxCommon, CubxDpi, CubxDock, CubxSkins, CubxSkinItems, CubxToolWindow

**Public types/classes declared:** `TCubxFormPopupMenu`, `TCubxCustomWrapperPopupForm`, `TCubxPopupAnimationType`, `TCubxPopupBorderStyleType`, `TCubxPopupFormState`, `TCubxRollDownEvent`, `TCubxRollUpEvent`, `TCubxGetFormClassEvent`, `TCubxAnimateWindowProc`, `TCubxPopupSizeGrip`, `TCubxWrapperPopupForm`

## Interface declarations

```pascal
uses

  Windows, Classes, SysUtils, Controls, Graphics, Forms, Menus,
  LCLType, LMessages, Types,
  CubxCommon, CubxDpi, CubxDock, CubxSkins, CubxSkinItems,
  CubxToolWindow;

const

  WM_CUBXPOPUPINVALIDATE = WM_APP + 2008;
  WM_CUBXPOPUPROLLUP = WM_APP + 2009;

type
  TCubxFormPopupMenu = class;
  TCubxCustomWrapperPopupForm = class;

  TCubxPopupAnimationType = (
    patNone,
    patSlide,
    patFade
  );

  TCubxPopupBorderStyleType = (
    pbsFrame,
    pbsSizeable,
    pbsSizeableBottom,
    pbsSizeableRightBottom
  );

  TCubxPopupFormState = record
    PopupForm: TCustomForm;
    BorderStyle: TFormBorderStyle;
    BoundsRect: TRect;
  end;

  TCubxRollDownEvent = procedure(Sender: TObject;
    var FormWidth, FormHeight: Integer) of object;
  TCubxRollUpEvent = procedure(Sender: TObject; Selected: Boolean) of
    object;
  TCubxGetFormClassEvent = procedure(Sender: TObject;
    var AFormClass: TCustomFormClass) of object;

  TCubxAnimateWindowProc = procedure(Wnd: HWND; Duration: Cardinal;
    Flags: Cardinal);

  TCubxPopupSizeGrip = class(TWinControl)
  private
    FOnDrawBackground: TCubxDrawEvent;
    procedure WMMouseMove(var Message: TLMMouseMove);
      message LM_MOUSEMOVE;
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
    procedure UpdateGripCursor(const APoint: TPoint);
  protected
    FPopupForm: TCubxCustomWrapperPopupForm;
    procedure DoDrawBackground(ACanvas: TCanvas; ARect: TRect;
      const PaintStage: TCubxPaintStage; var PaintDefault: Boolean);
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    function GetGripRect: TRect;
    function GetGripSizerRect: TRect;
    function IsScreenPointInGrip(P: TPoint): Boolean;
  published
    property OnDrawBackground: TCubxDrawEvent
      read FOnDrawBackground write FOnDrawBackground;
  end;

  TCubxCustomWrapperPopupForm = class(TCustomForm)
  private
    FHooksInstalled: Boolean;
    FOldPopupControlWndProc: TWndMethod;
    FShowShadows: Boolean;
    FAnimation: TCubxPopupAnimationType;
    FBorderStyle: TCubxPopupBorderStyleType;
    FOnRollDown: TNotifyEvent;
    FOnRollUp: TCubxRollUpEvent;

    procedure SetPopupBorderStyle(const Value: TCubxPopupBorderStyleType);
    procedure InstallHooks;
    procedure UninstallHooks;
    procedure CMDeactivate(var Message: TLMessage); message CM_DEACTIVATE;
    procedure WMCancelMode(var Message: TLMessage);
      message LM_CANCELMODE;
    procedure WMActivate(var Message: TLMActivate); message LM_ACTIVATE;
    procedure WMEraseBkgnd(var Message: TLMEraseBkgnd);
      message LM_ERASEBKGND;
    procedure WMNCCalcSize(var Message: TLMessage);
      message WM_NCCALCSIZE;
    procedure WMNCHitTest(var Message: TLMessage); message LM_NCHITTEST;
    procedure WMNCPaint(var Message: TLMessage); message WM_NCPAINT;
    procedure WMPrint(var Message: TLMessage); message WM_PRINT;
    procedure WMPopupInvalidate(var Message: TLMessage);
      message WM_CUBXPOPUPINVALIDATE;
    procedure WMPopupRollUp(var Message: TLMessage);
      message WM_CUBXPOPUPROLLUP;
  protected
    FPopupControl: TControl;
    FFormPopupMenu: TCubxFormPopupMenu;
    FPaintingClientArea: Boolean;
    FSizeGrip: TCubxPopupSizeGrip;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    procedure PaintBackground(ACanvas: TCanvas; ARect: TRect);
      virtual; abstract;
    function GetSysAnimation: TCubxPopupAnimationType;
    procedure PopupControlWindowProc(var Message: TLMessage); virtual;
    procedure DoRollDown; virtual;
    procedure DoRollUp(Selected: Boolean); virtual;
    property Animation: TCubxPopupAnimationType
      read FAnimation write FAnimation;
    property BorderStyle: TCubxPopupBorderStyleType
      read FBorderStyle write SetPopupBorderStyle default pbsFrame;

    property ShowShadows: Boolean read FShowShadows write FShowShadows
      default True;
    property OnRollDown: TNotifyEvent read FOnRollDown
      write FOnRollDown;
    property OnRollUp: TCubxRollUpEvent read FOnRollUp write FOnRollUp;
  public
    constructor Create(AFormPopupMenu: TCubxFormPopupMenu);
      reintroduce; virtual;
    destructor Destroy; override;
    procedure RollDown(X, Y, AWidth, AHeight: Integer;
      FocusPopup: Boolean = True); overload; virtual;
    procedure RollDown(APopupControl: TControl; AWidth, AHeight: Integer;
      IsVertical: Boolean = False; FocusPopup: Boolean = True); overload;
      virtual;
    procedure RollUp(Selected: Boolean;
      FocusParentControl: Boolean = True); virtual;

    function WantChildKey(Child: TControl;
      var Message: TLMessage): Boolean; override;
    property FormPopupMenu: TCubxFormPopupMenu read FFormPopupMenu;
  end;

  TCubxWrapperPopupForm = class(TCubxCustomWrapperPopupForm)
  private
    procedure CMShowingChanged(var Message: TLMessage);
      message CM_SHOWINGCHANGED;
  protected
    procedure PaintBackground(ACanvas: TCanvas; ARect: TRect); override;
  public
    destructor Destroy; override;
  published
    property Height;
    property Width;
    property BorderStyle;
    property ShowShadows;
    property OnRollDown;
    property OnRollUp;
  end;

  TCubxFormPopupMenu = class(TPopupMenu, ICubxPopupMenu)
  private
    FAutoSize: Boolean;
    FItems: Boolean;
    FNotifies: TList;
    FPopupFocus: Boolean;
    FPopupFormState: TCubxPopupFormState;
    FPopupFormPrevSize: TSize;
    FOnClosePopup: TCubxRollUpEvent;
    FOnBeforeClosePopup: TCubxRollUpEvent;
    FOnBeforePopup: TCubxRollDownEvent;
    FOnGetPopupFormClass: TCubxGetFormClassEvent;
    function GetBorderStyle: TCubxPopupBorderStyleType;
    function GetShowShadows: Boolean;
    procedure SetBorderStyle(const Value: TCubxPopupBorderStyleType);
    procedure SetShowShadows(const Value: Boolean);
    procedure SetPopupForm(const Value: TCustomForm);
  protected
    FPopupForm: TCustomForm;

    FWrapperForm: TCubxWrapperPopupForm;
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
    procedure BroadcastCloseMessage(Selected: Boolean);
    procedure DoGetPopupFormClass(var AFormClass: TCustomFormClass);
      virtual;
    function InternalPopup(X, Y: Integer; ForceFocus: Boolean;
      PopupControl: TControl = nil): Boolean; virtual;
    procedure InternalClosePopup(Sender: TObject;
      Selected: Boolean); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    procedure PopUp(X, Y: Integer); override;
    procedure PopupEx(X, Y: Integer; ForceFocus: Boolean); overload;
    procedure PopupEx(PopupControl: TControl; ForceFocus: Boolean);
      overload;
    procedure AddCloseNotification(AObject: TObject);
    procedure RemoveCloseNotification(AObject: TObject);
    procedure ClosePopup(Selected: Boolean);
    property PopupForm: TCustomForm read FPopupForm write SetPopupForm;
  published

    property Items: Boolean read FItems;
    property AutoSize: Boolean read FAutoSize write FAutoSize
      default False;
    property BorderStyle: TCubxPopupBorderStyleType read GetBorderStyle
      write SetBorderStyle default pbsFrame;
    property PopupFocus: Boolean read FPopupFocus write FPopupFocus
      default False;
    property ShowShadows: Boolean read GetShowShadows write SetShowShadows
      default True;
    property OnClosePopup: TCubxRollUpEvent read FOnClosePopup
      write FOnClosePopup;
    property OnBeforeClosePopup: TCubxRollUpEvent read FOnBeforeClosePopup
      write FOnBeforeClosePopup;
    property OnBeforePopup: TCubxRollDownEvent read FOnBeforePopup
      write FOnBeforePopup;
    property OnGetPopupFormClass: TCubxGetFormClassEvent
      read FOnGetPopupFormClass write FOnGetPopupFormClass;
  end;

var
  CubxActiveFormPopupMenu: TCubxFormPopupMenu = nil;

  CubxAnimateWindowProc: TCubxAnimateWindowProc = nil;
```
